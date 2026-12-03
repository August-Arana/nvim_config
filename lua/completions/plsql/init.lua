-----------------------------------------------------------
-- Oracle SQL / PL/SQL completion (Labo II).
--
--   * cmp source "plsql": keywords, functions, exceptions, and the real
--     tables / columns / procedures / packages read from the labo2 Oracle
--     container (see schema.lua). Cached, so it also works with Oracle down.
--   * LuaSnip snippets: bloque, proc, func, pkg, pkgb, trg, cursor, fetch,
--     fors, exc, rae... (see snippets.lua)
--
--   :PlsqlRefresh   re-read the schema now (it also refreshes by itself
--                   on InsertEnter, at most every 30 s)
-----------------------------------------------------------

local M = {}

function M.setup(cmp, opts)
    local schema = require("completions.plsql.schema")
    schema.opts = vim.tbl_extend("force", schema.opts, opts or {})

    -- Vim's built-in sqlcomplete maps <C-c>{a,k,t,...} in insert mode, which
    -- makes <C-c> lag when leaving insert mode. We don't need it.
    vim.g.omni_sql_no_default_maps = 1

    cmp.register_source("plsql", require("completions.plsql.source").new())
    require("completions.plsql.snippets")

    cmp.setup.filetype({ "sql", "plsql" }, {
        sources = cmp.config.sources(
            {
                { name = "plsql", priority = 1000 },
                { name = "luasnip", priority = 750 },
                { name = "path", priority = 500 },
            },
            {
                -- your own variables (v_total, r_emp...) from the buffer
                { name = "buffer", priority = 250, keyword_length = 2 },
            }
        ),
    })

    schema.load_cache()

    local group = vim.api.nvim_create_augroup("PlsqlCompletion", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "sql", "plsql" },
        callback = function()
            schema.maybe_refresh()
        end,
    })
    vim.api.nvim_create_autocmd("InsertEnter", {
        group = group,
        callback = function()
            local ft = vim.bo.filetype
            if ft == "sql" or ft == "plsql" then
                schema.maybe_refresh()
            end
        end,
    })

    vim.api.nvim_create_user_command("PlsqlRefresh", function()
        schema.refresh(true)
    end, { desc = "Re-read the Oracle schema for PL/SQL completion" })
end

return M
