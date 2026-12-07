-- Oracle PL/SQL: sqlfluff through a wrapper that hides SQL*Plus commands
-- (SET SERVEROUTPUT ON, PROMPT, &vars...). Rules: tools/plsql.sqlfluff
local plsqlfluff = vim.fn.stdpath("config") .. "/tools/sqlfluff-plsql"

require("conform").setup({
    formatters = {
        plsqlfluff = {
            command = plsqlfluff,
            args = { "fix" },
            stdin = true,
        },
    },
    formatters_by_ft = {
        lua = { "stylua" },
        sql = { "plsqlfluff" },
        plsql = { "plsqlfluff" },
        php = { "pretty-php" },
        json = { "fixjson" },
        -- Conform will run multiple formatters sequentially
        python = { "isort", "black" },
        -- Conform will run the first available formatter
        javascript = { "prettierd", "prettier", stop_after_first = true },
    },
})


vim.api.nvim_create_autocmd("BufWritePre", {
    pattern = { "*.php" },
    callback = function()
        require("conform").format({ async = false, lsp_fallback = true })
    end,
})

vim.keymap.set({ "n", "v" }, "<leader>cf", function()
    require("conform").format({ async = true, lsp_fallback = true })
end, { desc = "Format buffer (conform)" })
