-- Modo foco: esconde las barras horizontales de abajo para usar toda la
-- pantalla (pensado para leer PDF, sirve para cualquier buffer):
--   * statusline (lualine)
--   * línea de comandos (cmdheight=0; al escribir ":" vuelve a aparecer)
--   * barra de estado de tmux (solo en esta sesión, se restaura al salir)
--
--   <leader>z   o   :Focus   alterna el modo foco
--   f                        dentro de un PDF, lo mismo
--
-- Si Neovim pierde el foco (otro panel/ventana de tmux) la barra de tmux vuelve
-- a aparecer, y se esconde de nuevo al volver. Requiere `focus-events on` en
-- tmux; si no está, simplemente queda escondida hasta salir del modo foco.

local M = { active = false }

---@type { laststatus: integer, cmdheight: integer, tmux?: string }
local saved

local function tmux(args)
    if not vim.env.TMUX then
        return ""
    end
    local res = vim.system(vim.list_extend({ "tmux" }, args), { text = true }):wait()
    return res.code == 0 and vim.trim(res.stdout or "") or ""
end

local function tmux_hide()
    if saved and saved.tmux then
        tmux({ "set-option", "status", "off" })
    end
end

local function tmux_restore()
    if not (saved and saved.tmux) then
        return
    end
    -- "" = la sesión no tenía valor propio: quitar el nuestro y heredar el global
    if saved.tmux == "" then
        tmux({ "set-option", "-u", "status" })
    else
        tmux({ "set-option", "status", saved.tmux })
    end
end

local function lualine_hide(hide)
    local ok, lualine = pcall(require, "lualine")
    if ok then
        lualine.hide({ place = { "statusline" }, unhide = not hide })
    end
end

function M.enable()
    if M.active then
        return
    end
    M.active = true
    saved = { laststatus = vim.o.laststatus, cmdheight = vim.o.cmdheight }
    if vim.env.TMUX then
        saved.tmux = tmux({ "show-options", "-v", "status" })
    end
    lualine_hide(true)
    vim.o.laststatus = 0
    vim.o.cmdheight = 0
    tmux_hide()

    local group = vim.api.nvim_create_augroup("user.focus", { clear = true })
    vim.api.nvim_create_autocmd("FocusLost", { group = group, callback = tmux_restore })
    vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = tmux_hide })
    vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = tmux_restore })
end

function M.disable()
    if not M.active then
        return
    end
    M.active = false
    pcall(vim.api.nvim_del_augroup_by_name, "user.focus")
    tmux_restore()
    vim.o.cmdheight = saved.cmdheight
    vim.o.laststatus = saved.laststatus
    lualine_hide(false)
    saved = nil
end

function M.toggle()
    if M.active then
        M.disable()
    else
        M.enable()
    end
end

vim.api.nvim_create_user_command("Focus", M.toggle, { desc = "Modo foco: esconder barras de abajo" })
vim.keymap.set("n", "<leader>z", M.toggle, { silent = true, desc = "Modo foco (esconder barras)" })

return M
