-----------------------------------------------------------
-- Oracle schema metadata (tables, columns, procedures, packages...)
-- read from the Labo II container with sqlplus. The raw result is cached
-- on disk, so completion still knows the schema when Oracle is down.
-----------------------------------------------------------

local M = {}

M.opts = {
    container = "labo2-oracle",
    connection = "labo/labo@//localhost:1521/FREEPDB1",
    -- Re-read the schema at most this often (seconds) on InsertEnter,
    -- so procedures you just created show up without doing anything.
    refresh_interval = 30,
}

local cache_file = vim.fn.stdpath("cache") .. "/plsql-cmp-schema.txt"

-- Parsed data, everything upper-case
M.data = {
    tables = {},    -- NAME = "TABLE" | "VIEW"
    columns = {},   -- TABLE = { { name, type, nullable }, ... }
    objects = {},   -- NAME = "PROCEDURE" | "FUNCTION" | "PACKAGE" | "SEQUENCE" | "TRIGGER"
    members = {},   -- PACKAGE = { MEMBER = true }
    args = {},      -- "PKG.NAME" or "NAME" = { "p_id IN NUMBER", ..., ret = "NUMBER" }
}

M.loaded = false
local last_refresh = 0
local running = false

local query = [[
set pagesize 0 linesize 32767 feedback off heading off verify off echo off trimout on tab off
select 'T|' || object_name || '|' || object_type from user_objects
 where object_type in ('TABLE', 'VIEW');
select 'C|' || table_name || '|' || column_name || '|' || data_type ||
       case
         when data_type in ('VARCHAR2', 'CHAR', 'NVARCHAR2') then '(' || char_length || ')'
         when data_type = 'NUMBER' and data_precision is not null
           then '(' || data_precision || case when data_scale > 0 then ',' || data_scale end || ')'
       end || '|' || nullable
  from user_tab_columns order by table_name, column_id;
select 'O|' || object_name || '|' || object_type from user_objects
 where object_type in ('PROCEDURE', 'FUNCTION', 'PACKAGE', 'SEQUENCE', 'TRIGGER');
select 'M|' || object_name || '|' || procedure_name from user_procedures
 where object_type = 'PACKAGE' and procedure_name is not null;
select 'A|' || package_name || '|' || object_name || '|' || argument_name || '|' ||
       in_out || '|' || data_type
  from user_arguments where data_level = 0 and nvl(overload, '1') = '1'
 order by package_name, object_name, position;
exit
]]

local function parse(text)
    local d = { tables = {}, columns = {}, objects = {}, members = {}, args = {} }

    for line in text:gmatch("[^\r\n]+") do
        local f = vim.split(vim.trim(line), "|", { plain = true })
        local tag = f[1]

        if tag == "T" and f[3] then
            d.tables[f[2]] = f[3]
        elseif tag == "C" and f[4] then
            d.columns[f[2]] = d.columns[f[2]] or {}
            table.insert(d.columns[f[2]], { name = f[3], type = f[4], nullable = f[5] ~= "N" })
        elseif tag == "O" and f[3] then
            d.objects[f[2]] = f[3]
        elseif tag == "M" and f[3] then
            d.members[f[2]] = d.members[f[2]] or {}
            d.members[f[2]][f[3]] = true
        elseif tag == "A" and f[6] then
            local key = (f[2] ~= "" and (f[2] .. ".") or "") .. f[3]
            d.args[key] = d.args[key] or {}
            if f[4] == "" then
                d.args[key].ret = f[6]
            else
                table.insert(d.args[key], string.format("%s %s %s", f[4]:lower(), f[5], f[6]))
            end
        end
    end

    return d
end

local function apply(text)
    local d = parse(text)
    if next(d.tables) == nil then
        return false
    end
    M.data = d
    M.loaded = true
    return true
end

function M.load_cache()
    local fh = io.open(cache_file, "r")
    if not fh then
        return
    end
    apply(fh:read("*a"))
    fh:close()
end

-- Query Oracle asynchronously. `notify` reports the result (manual refresh).
function M.refresh(notify)
    if running then
        return
    end
    running = true
    last_refresh = os.time()

    local ok = pcall(vim.system,
        { "docker", "exec", "-i", M.opts.container, "sqlplus", "-s", "-L", M.opts.connection },
        { stdin = query, text = true, timeout = 15000 },
        function(res)
            vim.schedule(function()
                running = false
                local out = res.stdout or ""
                if res.code == 0 and apply(out) then
                    local fh = io.open(cache_file, "w")
                    if fh then
                        fh:write(out)
                        fh:close()
                    end
                    if notify then
                        local n = vim.tbl_count(M.data.tables)
                        vim.notify(("PL/SQL: schema loaded (%d tables/views)"):format(n))
                    end
                elseif notify then
                    vim.notify(
                        "PL/SQL: could not read the schema. Is Oracle up? (lab up)\n"
                            .. vim.trim((res.stderr or "") .. "\n" .. out):sub(1, 300),
                        vim.log.levels.WARN
                    )
                end
            end)
        end
    )

    if not ok then
        running = false
    end
end

function M.maybe_refresh()
    if os.time() - last_refresh >= M.opts.refresh_interval then
        M.refresh(false)
    end
end

return M
