-- Live preview for teaching HTML/CSS/JS.
-- <leader>oo : serves the current file's folder and opens its HTML in the browser
--              (auto-reloads on save, so alert(), DOM changes, etc. show up instantly)
-- <leader>oq : stops the server

local M = {}

local state = { job = nil, dir = nil, url = nil, file = nil }

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "Live Server" })
end

local function current_dir()
    local name = vim.api.nvim_buf_get_name(0)
    if name ~= "" and vim.bo.buftype == "" then
        return vim.fn.fnamemodify(name, ":p:h")
    end
    return vim.fn.getcwd()
end

local function find_html(dir)
    if vim.fn.filereadable(dir .. "/index.html") == 1 then
        return "index.html"
    end
    local files = vim.fn.globpath(dir, "*.html", false, true)
    if #files > 0 then
        return vim.fn.fnamemodify(files[1], ":t")
    end
end

local function open_browser(url)
    vim.ui.open(url)
end

function M.stop(silent)
    if state.job then
        vim.fn.jobstop(state.job)
        if not silent then
            notify("Server stopped")
        end
    end
    state = { job = nil, dir = nil, url = nil, file = nil }
end

function M.open()
    local dir = current_dir()
    local html = find_html(dir)
    if not html then
        notify("No .html file in " .. dir, vim.log.levels.WARN)
        return
    end

    -- Already serving this folder: just show the page again.
    if state.job and state.dir == dir and state.url then
        open_browser(state.url .. "/" .. html)
        return
    end

    M.stop(true)

    local cmd
    if vim.fn.executable("live-server") == 1 then
        cmd = { "live-server" }
    else
        cmd = { "npx", "--yes", "live-server" }
    end
    vim.list_extend(cmd, { "--port=5500", "--no-browser", "--wait=200" })

    state.dir, state.file = dir, html
    notify("Starting server in " .. dir .. " ...")

    state.job = vim.fn.jobstart(cmd, {
        cwd = dir,
        stdout_buffered = false,
        on_stdout = function(_, data)
            for _, line in ipairs(data or {}) do
                local url = line:match("(https?://[%w%.%-]+:%d+)")
                if url and not state.url then
                    state.url = url
                    vim.schedule(function()
                        notify("Serving " .. html .. " at " .. url)
                        open_browser(url .. "/" .. html)
                    end)
                end
            end
        end,
        on_exit = function(job_id, code)
            if state.job == job_id then
                state = { job = nil, dir = nil, url = nil, file = nil }
                if code ~= 0 and code ~= 143 then
                    vim.schedule(function()
                        notify("live-server exited (code " .. code .. ")", vim.log.levels.ERROR)
                    end)
                end
            end
        end,
    })

    if state.job <= 0 then
        notify("Could not start live-server (is Node/npm installed?)", vim.log.levels.ERROR)
        state = { job = nil, dir = nil, url = nil, file = nil }
    end
end

vim.api.nvim_create_user_command("LiveOpen", M.open, { desc = "Serve folder and open HTML in browser" })
vim.api.nvim_create_user_command("LiveStop", function() M.stop() end, { desc = "Stop live server" })

vim.keymap.set("n", "<leader>oo", M.open, { desc = "Live Server: open HTML in browser" })
vim.keymap.set("n", "<leader>oq", function() M.stop() end, { desc = "Live Server: stop" })

vim.api.nvim_create_autocmd("VimLeavePre", {
    callback = function() M.stop(true) end,
})

return M
