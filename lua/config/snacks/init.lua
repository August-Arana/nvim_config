-------------------------------------------------------------------------------
-- Snacks
-- Plugin: folke/snacks.nvim
-- Docs:   https://github.com/folke/snacks.nvim
--
-- Returns the opts table consumed by the spec in lua/plugins.lua.
-- This lives under config/ on purpose: a lua/snacks/ folder would shadow the
-- plugin's own `snacks` module, because the config dir is first in runtimepath.
-------------------------------------------------------------------------------

-- Dentro de tmux, Snacks no puede saber qué terminal hay detrás (TERM es
-- tmux-256color). Le preguntamos a tmux por el cliente y, si es una terminal
-- con protocolo de imágenes de kitty, se lo indicamos a Snacks.
if vim.env.TMUX then
    local function tmux(args)
        local ok, out = pcall(vim.fn.system, vim.list_extend({ "tmux" }, args))
        return ok and vim.v.shell_error == 0 and vim.trim(out) or ""
    end
    local termtype = tmux({ "display-message", "-p", "#{client_termtype}" }):lower()
    local function has_env(name)
        return tmux({ "show-environment", name }):find("^" .. name .. "=") ~= nil
    end
    if termtype:find("ghostty") or has_env("GHOSTTY_RESOURCES_DIR") then
        vim.env.SNACKS_GHOSTTY = vim.env.SNACKS_GHOSTTY or "1"
    elseif termtype:find("kitty") or has_env("KITTY_WINDOW_ID") then
        vim.env.SNACKS_KITTY = vim.env.SNACKS_KITTY or "1"
    end
end

---@type snacks.Config
return {
    -- Performance
    bigfile = { enabled = true },
    quickfile = { enabled = true },

    -- Startup screen
    dashboard = {
        enabled = true,
        preset = {
            header = table.concat({
                "███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗",
                "████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║",
                "██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║",
                "██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║",
                "██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║",
                "╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝",
            }, "\n"),
            keys = {
                { icon = "󰈞 ", key = "f", desc = "Find File", action = ":lua Snacks.picker.files()" },
                { icon = "󰈔 ", key = "n", desc = "New File", action = ":ene | startinsert" },
                { icon = "󰱼 ", key = "g", desc = "Grep Text", action = ":lua Snacks.picker.grep()" },
                { icon = "󰄉 ", key = "r", desc = "Recent Files", action = ":lua Snacks.picker.recent()" },
                { icon = " ", key = "c", desc = "Config", action = ":lua Snacks.picker.files({ cwd = vim.fn.stdpath('config') })" },
                { icon = "󰦛 ", key = "s", desc = "Restore Session", section = "session" },
                { icon = "󰋚 ", key = "l", desc = "Lazy", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
                { icon = "󰗼 ", key = "q", desc = "Quit", action = ":qa" },
            },
        },
        sections = {
            { section = "header" },
            { section = "keys", gap = 1, padding = 2 },
            { icon = " ", title = "Recent Files", section = "recent_files", cwd = true, indent = 2, padding = 1 },
            { icon = " ", title = "Projects", section = "projects", indent = 2, padding = 1 },
            { section = "startup" },
        },
    },

    -- UI
    notifier = {
        enabled = true,
        timeout = 3000,
        style = "compact",
        top_down = false, -- stack notifications from the bottom
    },
    input = { enabled = true },
    picker = { enabled = true },
    -- Imágenes en la terminal (Ghostty/kitty). Sin "pdf": los PDF los abre
    -- lua/user/pdf.lua, que permite pasar de página y tiene modo texto.
    image = {
        enabled = true,
        formats = {
            "png", "jpg", "jpeg", "gif", "bmp", "webp", "tiff", "heic", "avif",
            "mp4", "mov", "avi", "mkv", "webm", "icns",
        },
    },
    statuscolumn = { enabled = true },
    scroll = { enabled = true },
    words = { enabled = true },

    styles = {
        notification = { border = "rounded", wo = { wrap = true } },
        input = { relative = "cursor", border = "rounded" },
    },
}
