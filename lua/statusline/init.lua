-- Statusline estilo "pills" con la paleta Catppuccin Mocha.
-- Hace juego con la barra de tmux (~/.config/my-tmux-conf/.tmux.conf).
-- Vive en lua/statusline/ (y no en lua/lualine/) para no tapar el módulo del plugin.

local C = require("catppuccin.palettes").get_palette("mocha")

local bar = C.mantle -- fondo de la barra
local pill = C.surface0 -- fondo de las pills neutras

-- Color de la pill de modo según el modo actual
local mode_colors = {
    normal = C.blue,
    insert = C.green,
    visual = C.mauve,
    replace = C.red,
    command = C.peach,
    terminal = C.teal,
}

local function mode_section(color)
    return {
        a = { fg = C.crust, bg = color, gui = "bold" },
        b = { fg = C.text, bg = bar },
        c = { fg = C.subtext0, bg = bar },
    }
end

local theme = {}
for mode, color in pairs(mode_colors) do
    theme[mode] = mode_section(color)
end
theme.inactive = mode_section(C.overlay0)

-- Piezas reutilizables ------------------------------------------------------

local caps = { left = "", right = "" }
local space = { function() return " " end, padding = 0, color = { bg = bar } }

local mode_icons = {
    NORMAL = "",
    INSERT = "",
    VISUAL = "󰒉",
    ["V-LINE"] = "󰒉",
    ["V-BLOCK"] = "󰒉",
    REPLACE = "",
    COMMAND = "",
    TERMINAL = "",
}

-- Clientes LSP del buffer actual (sin copilot/null-ls)
local function lsp_clients()
    local names = {}
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
        if client.name ~= "copilot" and client.name ~= "null-ls" then
            table.insert(names, client.name)
        end
    end
    return table.concat(names, " ")
end

-- "● REC @q" mientras se graba una macro
local function macro_recording()
    local reg = vim.fn.reg_recording()
    return reg ~= "" and ("REC @" .. reg) or ""
end

-- Encoding/formato sólo cuando NO son los habituales (utf-8 / unix)
local function unusual_encoding()
    local enc = vim.bo.fileencoding
    local fmt = vim.bo.fileformat
    local parts = {}
    if enc ~= "" and enc ~= "utf-8" then table.insert(parts, enc) end
    if fmt ~= "unix" then table.insert(parts, fmt) end
    return table.concat(parts, " ")
end

-- Refrescar la barra al empezar/terminar una macro
vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, {
    group = vim.api.nvim_create_augroup("StatuslineMacro", { clear = true }),
    callback = function()
        vim.schedule(function() require("lualine").refresh({ place = { "statusline" } }) end)
    end,
})

require("lualine").setup({
    options = {
        theme = theme,
        globalstatus = true,
        component_separators = "",
        section_separators = "",
    },
    sections = {
        lualine_a = {
            {
                "mode",
                fmt = function(m) return (mode_icons[m] or "") .. " " .. m end,
                separator = caps,
            },
        },
        lualine_b = {
            space,
            {
                "branch",
                icon = "",
                color = { fg = C.mauve, bg = pill, gui = "bold" },
                separator = caps,
            },
            {
                "diff",
                symbols = { added = " ", modified = " ", removed = " " },
                diff_color = {
                    added = { fg = C.green },
                    modified = { fg = C.yellow },
                    removed = { fg = C.red },
                },
            },
        },
        lualine_c = {
            space,
            {
                "filetype",
                icon_only = true,
                color = { bg = pill },
                separator = { left = "" },
                padding = { left = 1, right = 0 },
            },
            {
                "filename",
                path = 1,
                symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[Sin nombre]", newfile = " [nuevo]" },
                color = { fg = C.text, bg = pill },
                separator = { right = "" },
            },
            {
                "diagnostics",
                sources = { "nvim_diagnostic" },
                symbols = { error = " ", warn = " ", info = " ", hint = "󰌵 " },
                diagnostics_color = {
                    error = { fg = C.red },
                    warn = { fg = C.yellow },
                    info = { fg = C.sky },
                    hint = { fg = C.teal },
                },
            },
        },
        lualine_x = {
            {
                macro_recording,
                icon = "●",
                color = { fg = C.red, gui = "bold" },
            },
            {
                "searchcount",
                icon = "",
                color = { fg = C.yellow },
            },
            { unusual_encoding, color = { fg = C.peach } },
            {
                lsp_clients,
                icon = "",
                color = { fg = C.lavender, bg = pill },
                separator = caps,
            },
            space,
        },
        lualine_y = {
            {
                "progress",
                color = { fg = C.text, bg = pill },
                separator = caps,
            },
            space,
        },
        lualine_z = {
            {
                "location",
                icon = "",
                separator = caps,
            },
        },
    },
    inactive_sections = {
        lualine_c = { "filename" },
        lualine_x = { "location" },
    },
})
