-- Aviso de "quedan líneas abajo", en lugar de los "~" de fin de archivo.
--
-- Cuando el archivo sigue más allá de lo que se ve, aparece un texto tenue en la
-- esquina inferior derecha de la ventana con cuántas líneas faltan: "↓ 120".
-- Cuando estás viendo el final del archivo no aparece nada. Los "~" se quitan
-- en lua/user/options.lua (fillchars eob).
--
-- El color es el grupo MoreLines (por defecto, el de NonText).

local M = {}

---@type table<integer, { win: integer, buf: integer }>  ventana -> aviso
local hints = {}

vim.api.nvim_set_hl(0, "MoreLines", { default = true, link = "NonText" })

local function hide(win)
    local h = hints[win]
    hints[win] = nil
    if h then
        if vim.api.nvim_win_is_valid(h.win) then
            pcall(vim.api.nvim_win_close, h.win, true)
        end
        if vim.api.nvim_buf_is_valid(h.buf) then
            pcall(vim.api.nvim_buf_delete, h.buf, { force = true })
        end
    end
end

--- Solo en ventanas normales con archivos o ayuda (no neo-tree, terminales,
--- flotantes; los propios avisos son flotantes, así que quedan afuera).
local function wanted(win)
    if vim.api.nvim_win_get_config(win).relative ~= "" then
        return false
    end
    local bt = vim.bo[vim.api.nvim_win_get_buf(win)].buftype
    return bt == "" or bt == "help"
end

local function update(win)
    if not vim.api.nvim_win_is_valid(win) or not wanted(win) then
        return hide(win)
    end
    local info = vim.fn.getwininfo(win)[1]
    local below = vim.api.nvim_buf_line_count(info.bufnr) - info.botline
    if below <= 0 or info.height < 2 then
        return hide(win)
    end

    local text = (" ↓ %d "):format(below)
    local width = vim.api.nvim_strwidth(text)
    if info.width < width + 10 then
        return hide(win)
    end
    local cfg = {
        relative = "win",
        win = win,
        row = info.height - 1 + (info.winbar or 0),
        col = info.width - width,
        width = width,
        height = 1,
        focusable = false,
        zindex = 10,
    }

    local h = hints[win]
    if not (h and vim.api.nvim_win_is_valid(h.win) and vim.api.nvim_buf_is_valid(h.buf)) then
        hide(win)
        local buf = vim.api.nvim_create_buf(false, true)
        vim.bo[buf].bufhidden = "wipe"
        cfg.style = "minimal"
        cfg.noautocmd = true
        local hw = vim.api.nvim_open_win(buf, false, cfg)
        vim.wo[hw].winhighlight = "Normal:MoreLines,NormalFloat:MoreLines"
        h = { win = hw, buf = buf }
        hints[win] = h
    else
        vim.api.nvim_win_set_config(h.win, cfg)
    end
    if vim.api.nvim_buf_get_lines(h.buf, 0, 1, false)[1] ~= text then
        vim.api.nvim_buf_set_lines(h.buf, 0, -1, false, { text })
    end
end

local pending = false

function M.refresh()
    if pending then
        return
    end
    pending = true
    vim.schedule(function()
        pending = false
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            update(win)
        end
        for win in pairs(hints) do
            if not vim.api.nvim_win_is_valid(win) then
                hide(win)
            end
        end
    end)
end

local group = vim.api.nvim_create_augroup("user.morelines", { clear = true })
vim.api.nvim_create_autocmd({
    "WinScrolled", "WinResized", "VimResized", "BufWinEnter", "WinEnter", "TabEnter",
    "TextChanged", "TextChangedI", "FileType",
}, { group = group, callback = M.refresh })
vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(ev)
        hide(tonumber(ev.match))
    end,
})

M.refresh()

return M
