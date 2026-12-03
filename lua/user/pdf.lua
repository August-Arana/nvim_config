-- Lector de PDF dentro de Neovim.
--
-- Abrir un .pdf (:e, picker, neo-tree) lo muestra página por página como imagen
-- (Ghostty/kitty, vía Snacks.image + pdftoppm). Si la terminal no soporta
-- imágenes (Alacritty), lo muestra como texto (pdftotext).
--
-- Modo imagen:
--   j / l / n / <Right> / <Down> / <PageDown> : página siguiente
--   k / h / p / <BS>    / <Left>  / <Up>   / <PageUp>   : página anterior
--   (<Space> no pasa de página: queda libre como tecla leader, p. ej. <leader>z)
--   gg : primera página        G : última      {N}G : ir a la página N
-- Modo texto (navegación normal de vim, / para buscar):
--   ]p / [p : página siguiente / anterior
-- Siempre:
--   t : alternar imagen <-> texto (mantiene la página)
--   i : modo nocturno on/off (se recuerda entre sesiones)
--   o : abrir en el visor externo del sistema
--   f : modo foco (esconde las barras de abajo, ver lua/user/focus.lua)
--   q : cerrar el PDF

local M = {}

local uv = vim.uv
local cache_root = vim.fn.stdpath("cache") .. "/pdf"
local DPI = "150"

-- Modo nocturno: invierte la luminosidad, rota el tono 180° para que los colores
-- conserven su matiz (rojo sigue rojo) y mapea negro/blanco a los colores de
-- Catppuccin Mocha (fondo #1e1e2e, texto #cdd6f4).
local NIGHT = { bg = "#1e1e2e", fg = "#cdd6f4" }
local theme_file = vim.fn.stdpath("state") .. "/pdf-theme"
M.night = vim.fn.filereadable(theme_file) == 1 and vim.fn.readfile(theme_file)[1] == "night"
local magick = vim.fn.executable("magick") == 1 and "magick" or "convert"

---@class user.pdf.State
---@field file string
---@field dir string     carpeta de caché con los PNG de cada página
---@field page integer
---@field pages integer
---@field mode "image"|"text"
---@field page_lines? integer[]  línea donde empieza cada página en modo texto
---@field maps string[]
---@field shown? "image"|"text"  lo que hay dibujado ahora en el buffer

---@type table<integer, user.pdf.State>
local state = {}

local ns = vim.api.nvim_create_namespace("user.pdf")

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "PDF" })
end

local function can_show_images()
    local ok, supported = pcall(function()
        return Snacks.image.supports_terminal()
    end)
    return ok and supported == true
end

local function page_count(file)
    local out = vim.fn.system({ "pdfinfo", file })
    return tonumber(out:match("Pages:%s+(%d+)")) or 1
end

local function cache_dir(file)
    local st = uv.fs_stat(file)
    local key = file .. (st and (st.size .. ":" .. st.mtime.sec) or "")
    return cache_root .. "/" .. vim.fn.sha256(key):sub(1, 16)
end

local function set_lines(buf, lines)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].modified = false
end

---@param extra? string
local function status(buf, extra)
    local st = state[buf]
    -- con cmdheight=0 (modo foco) el mensaje taparía la página
    if not st or vim.api.nvim_get_current_buf() ~= buf or vim.o.cmdheight == 0 then
        return
    end
    local tags = {}
    if st.mode == "text" then
        tags[#tags + 1] = "texto"
    elseif M.night then
        tags[#tags + 1] = "noche"
    end
    vim.api.nvim_echo({
        { " " .. vim.fn.fnamemodify(st.file, ":t"), "Title" },
        { ("  página %d/%d"):format(st.page, st.pages), "Normal" },
        { #tags > 0 and ("  [" .. table.concat(tags, ", ") .. "]") or "", "Comment" },
        { extra and ("  " .. extra) or "", "NonText" },
    }, false, {})
end

-- Generación de PNG -----------------------------------------------------------

---@type table<string, fun(path?: string)[]>  salida -> callbacks esperando
local inflight = {}

--- Ejecuta cmd para producir `out` (escribiendo primero a un temporal, así nadie
--- lee un archivo a medio escribir). Une pedidos simultáneos del mismo archivo.
local function produce(out, cmd, tmp, cb)
    if uv.fs_stat(out) then
        return cb(out)
    end
    if inflight[out] then
        table.insert(inflight[out], cb)
        return
    end
    inflight[out] = { cb }
    vim.system(cmd, {}, vim.schedule_wrap(function(res)
        local ok = res.code == 0 and uv.fs_rename(tmp, out)
        if not ok then
            pcall(uv.fs_unlink, tmp)
            notify(("Falló %s:\n%s"):format(cmd[1], res.stderr or ""), vim.log.levels.ERROR)
        end
        local cbs = inflight[out]
        inflight[out] = nil
        for _, f in ipairs(cbs) do
            f(ok and out or nil)
        end
    end))
end

--- PNG de una página (normal o nocturno, según M.night), con caché.
---@param cb? fun(png?: string)
local function page_png(st, page, cb)
    cb = cb or function() end
    vim.fn.mkdir(st.dir, "p")
    local base = ("%s/p%d"):format(st.dir, page)
    local night = M.night
    produce(base .. ".png", {
        "pdftoppm", "-f", tostring(page), "-l", tostring(page),
        "-png", "-r", DPI, "-singlefile", st.file, base .. ".tmp",
    }, base .. ".tmp.png", function(png)
        if not png or not night then
            return cb(png)
        end
        local dark, tmp = base .. "-night.png", base .. "-night.tmp.png"
        produce(dark, {
            magick, png, "-negate", "-modulate", "100,100,0",
            "+level-colors", NIGHT.bg .. "," .. NIGHT.fg, tmp,
        }, tmp, cb)
    end)
end

--- Deja la página lista también en Snacks (identify, envío a la terminal), para
--- que al pasar de página no aparezca el "identify loading".
local function warm(st, page)
    if page < 1 or page > st.pages then
        return
    end
    page_png(st, page, function(png)
        if png then
            pcall(Snacks.image.image.new, png)
        end
    end)
end

-- Mapas por modo -------------------------------------------------------------

local function map(buf, st, lhs, fn)
    vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true })
    table.insert(st.maps, lhs)
end

local function clear_maps(buf, st)
    for _, lhs in ipairs(st.maps) do
        pcall(vim.keymap.del, "n", lhs, { buffer = buf })
    end
    st.maps = {}
end

local render -- forward decl

local function goto_page(buf, page)
    local st = state[buf]
    page = math.max(1, math.min(st.pages, page))
    if st.mode == "text" then
        st.page = page
        vim.api.nvim_win_set_cursor(0, { st.page_lines[page], 0 })
        vim.cmd("normal! zt")
        return status(buf)
    end
    if page == st.page then
        return status(buf)
    end
    st.page = page
    render(buf)
end

local function text_page_at_cursor(st)
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local page = 1
    for i, l in ipairs(st.page_lines or {}) do
        if l <= row then
            page = i
        end
    end
    return page
end

local function common_maps(buf, st)
    map(buf, st, "t", function()
        M.toggle(buf)
    end)
    map(buf, st, "i", M.toggle_night)
    map(buf, st, "o", function()
        vim.ui.open(st.file)
    end)
    map(buf, st, "f", function()
        require("user.focus").toggle()
        vim.schedule(function()
            status(buf) -- al salir del modo foco, volver a mostrar la página
        end)
    end)
    map(buf, st, "q", function()
        if Snacks and Snacks.bufdelete then
            Snacks.bufdelete(buf)
        else
            vim.cmd("bdelete " .. buf)
        end
    end)
end

local function image_maps(buf, st)
    local go_next = function()
        goto_page(buf, st.page + 1)
    end
    local go_prev = function()
        goto_page(buf, st.page - 1)
    end
    for _, k in ipairs({ "j", "l", "n", "<Right>", "<Down>", "<PageDown>" }) do
        map(buf, st, k, go_next)
    end
    for _, k in ipairs({ "k", "h", "p", "<BS>", "<Left>", "<Up>", "<PageUp>" }) do
        map(buf, st, k, go_prev)
    end
    map(buf, st, "gg", function()
        goto_page(buf, 1)
    end)
    map(buf, st, "G", function()
        goto_page(buf, vim.v.count > 0 and vim.v.count or st.pages)
    end)
end

local function text_maps(buf, st)
    map(buf, st, "]p", function()
        goto_page(buf, text_page_at_cursor(st) + 1)
    end)
    map(buf, st, "[p", function()
        goto_page(buf, text_page_at_cursor(st) - 1)
    end)
end

-- Render ---------------------------------------------------------------------

local function render_text(buf, st)
    Snacks.image.placement.clean(buf)
    st.shown = "text"
    if not st.page_lines then
        local res = vim.system({ "pdftotext", "-layout", st.file, "-" }, { text = true }):wait()
        if res.code ~= 0 then
            return notify("pdftotext falló:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
        end
        local pages = vim.split(res.stdout or "", "\f", { plain = true })
        if pages[#pages] == "" then
            table.remove(pages)
        end
        local lines, starts = {}, {}
        for i, text in ipairs(pages) do
            starts[i] = #lines + 1
            lines[#lines + 1] = ("── página %d/%d ──"):format(i, #pages)
            vim.list_extend(lines, vim.split(text, "\n", { plain = true }))
        end
        st.page_lines = starts
        st.text_lines = lines
    end
    set_lines(buf, st.text_lines)
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for _, l in ipairs(st.page_lines) do
        vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, { line_hl_group = "Title" })
    end
    local page = math.min(st.page, #st.page_lines)
    if page >= 1 and vim.api.nvim_get_current_buf() == buf then
        vim.api.nvim_win_set_cursor(0, { st.page_lines[page], 0 })
        vim.cmd("normal! zt")
    end
end

--- Snacks dibuja la imagen anclada arriba a la izquierda, en `pos`. Antes de
--- cada dibujado (también cuando cambia el tamaño de la ventana) calculamos el
--- tamaño que va a tener y la llevamos al centro: líneas vacías arriba, espacios
--- a la izquierda y `pos` apuntando a donde empieza.
---@param buf integer
---@param p snacks.image.Placement
local function center(buf, p)
    local wins = p:wins()
    if #wins == 0 then
        return
    end
    local w, h = vim.o.columns, vim.o.lines
    for _, win in ipairs(wins) do
        w = math.min(w, vim.api.nvim_win_get_width(win))
        h = math.min(h, vim.api.nvim_win_get_height(win))
    end
    local size = Snacks.image.util.fit(p.img.file, { width = w, height = h }, { info = p.img.info })
    local top = math.max(0, math.floor((h - size.height) / 2))
    local left = math.max(0, math.floor((w - size.width) / 2))
    local lines = {}
    for i = 1, top do
        lines[i] = ""
    end
    lines[top + 1] = string.rep(" ", left)
    if not vim.deep_equal(vim.api.nvim_buf_get_lines(buf, 0, -1, false), lines) then
        set_lines(buf, lines)
    end
    p.opts.pos = { top + 1, left }
end

local function render_image(buf, st)
    if st.shown == "text" then
        Snacks.image.placement.clean(buf)
        set_lines(buf, {})
    end
    st.shown = "image"
    local want, night = st.page, M.night
    local function stale()
        return not vim.api.nvim_buf_is_valid(buf) or st.mode ~= "image" or st.page ~= want or M.night ~= night
    end
    status(buf, "cargando…")
    page_png(st, want, function(png)
        if stale() or not png then
            return
        end
        -- Esperar a que Snacks tenga la imagen lista antes de colocarla: así no
        -- dibuja su "identify loading" arriba y la página anterior queda visible
        -- hasta que la nueva está lista (sin parpadeo).
        local img = Snacks.image.image.new(png)
        local timer = assert(uv.new_timer())
        local function show()
            if not timer:is_closing() then
                timer:stop()
                timer:close()
            end
            if stale() then
                return
            end
            Snacks.image.placement.clean(buf)
            Snacks.image.placement.new(buf, png, {
                conceal = true,
                auto_resize = true,
                on_update_pre = function(p)
                    center(buf, p)
                end,
            })
            status(buf)
            -- preparar las vecinas para que pasar página sea instantáneo
            warm(st, want + 1)
            warm(st, want - 1)
        end
        if img:ready() or img:failed() then
            return show()
        end
        timer:start(20, 20, vim.schedule_wrap(function()
            if stale() or img:ready() or img:failed() then
                show()
            end
        end))
    end)
end

function M.toggle_night()
    M.night = not M.night
    vim.fn.mkdir(vim.fn.fnamemodify(theme_file, ":h"), "p")
    vim.fn.writefile({ M.night and "night" or "day" }, theme_file)
    for buf, st in pairs(state) do
        if vim.api.nvim_buf_is_valid(buf) and st.mode == "image" then
            render_image(buf, st)
        end
    end
    local cur = state[vim.api.nvim_get_current_buf()]
    if not cur or cur.mode == "text" then
        notify("Modo nocturno " .. (M.night and "activado" or "desactivado"))
    end
end

render = function(buf)
    local st = state[buf]
    clear_maps(buf, st)
    common_maps(buf, st)
    if st.mode == "image" then
        image_maps(buf, st)
        render_image(buf, st)
    else
        text_maps(buf, st)
        render_text(buf, st)
    end
    status(buf)
end

function M.toggle(buf)
    buf = buf or vim.api.nvim_get_current_buf()
    local st = state[buf]
    if not st then
        return
    end
    if st.mode == "text" then
        if not can_show_images() then
            return notify("Esta terminal no soporta imágenes (usa Ghostty o kitty)", vim.log.levels.WARN)
        end
        st.page = text_page_at_cursor(st)
        st.mode = "image"
    else
        st.mode = "text"
    end
    render(buf)
end

function M.open(buf, file)
    file = vim.fn.fnamemodify(file, ":p")
    local prev = state[buf]
    state[buf] = {
        file = file,
        dir = cache_dir(file),
        page = prev and prev.page or 1,
        pages = page_count(file),
        mode = prev and prev.mode or (can_show_images() and "image" or "text"),
        maps = prev and prev.maps or {},
    }
    vim.bo[buf].buftype = ""
    vim.bo[buf].swapfile = false
    vim.bo[buf].undolevels = -1
    vim.bo[buf].filetype = "pdf"
    render(buf)
end

function M.setup()
    if vim.fn.executable("pdftoppm") == 0 or vim.fn.executable("pdftotext") == 0 then
        return notify("Falta poppler-utils (pdftoppm/pdftotext)", vim.log.levels.WARN)
    end
    local group = vim.api.nvim_create_augroup("user.pdf", { clear = true })
    vim.api.nvim_create_autocmd("BufReadCmd", {
        group = group,
        pattern = "*.pdf",
        callback = function(ev)
            M.open(ev.buf, ev.match)
        end,
    })
    -- nunca escribir sobre el PDF original
    vim.api.nvim_create_autocmd("BufWriteCmd", {
        group = group,
        pattern = "*.pdf",
        callback = function(ev)
            vim.bo[ev.buf].modified = false
        end,
    })
    vim.api.nvim_create_autocmd("BufEnter", {
        group = group,
        pattern = "*.pdf",
        callback = function(ev)
            vim.schedule(function()
                status(ev.buf)
            end)
        end,
    })
    vim.api.nvim_create_autocmd("BufWipeout", {
        group = group,
        pattern = "*.pdf",
        callback = function(ev)
            state[ev.buf] = nil
        end,
    })
end

M.setup()

return M
