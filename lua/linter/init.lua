-- nvim-lint: diagnostics while you edit.
--   sql/plsql -> sqlfluff (Oracle dialect) through tools/sqlfluff-plsql, which
--   hides SQL*Plus commands. Syntax errors show as ERROR (code PRS), style as WARN.
local lint = require("lint")

local plsqlfluff = vim.deepcopy(require("lint.linters.sqlfluff"))
plsqlfluff.cmd = vim.fn.stdpath("config") .. "/tools/sqlfluff-plsql"
plsqlfluff.args = { "lint" }
lint.linters.plsqlfluff = plsqlfluff

lint.linters_by_ft = {
    sql = { "plsqlfluff" },
    plsql = { "plsqlfluff" },
}

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
    group = vim.api.nvim_create_augroup("user_lint", { clear = true }),
    callback = function() lint.try_lint() end,
})
