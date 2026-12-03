-----------------------------------------------------------
-- nvim-cmp source for Oracle SQL / PL/SQL.
--
--   word         keywords, functions, exceptions, types, and the
--                tables / columns / procedures / packages of the DB
--   x.           columns of x, where x is a table, an alias (FROM employee e),
--                a record (r employee%ROWTYPE), a cursor record
--                (FOR r IN c_emp / FOR r IN (SELECT ... FROM t)), :NEW / :OLD,
--                or members of a package (DBMS_OUTPUT., your own packages)
--   x%           TYPE, ROWTYPE, FOUND, NOTFOUND, ROWCOUNT, ISOPEN
--
-- Case follows what you type: "sel" -> select, "SEL" -> SELECT.
-----------------------------------------------------------

local dict = require("completions.plsql.dictionary")
local schema = require("completions.plsql.schema")
local Kind = require("cmp.types").lsp.CompletionItemKind

local SNIPPET = 2

local source = {}

function source.new()
    return setmetatable({}, { __index = source })
end

function source:get_debug_name()
    return "plsql"
end

function source:is_available()
    local ft = vim.bo.filetype
    return ft == "sql" or ft == "plsql"
end

function source:get_trigger_characters()
    return { ".", "%" }
end

-----------------------------------------------------------
-- Helpers
-----------------------------------------------------------

-- Upper-case unless the typed word has lower-case letters.
local function use_upper(word, default)
    if not word or not word:match("%a") then
        return default
    end
    return not word:match("%l")
end

local function cased(s, upper)
    return upper and s:upper() or s:lower()
end

local function md(code, text)
    local doc = "```sql\n" .. code .. "\n```"
    if text and text ~= "" then
        doc = doc .. "\n" .. text
    end
    return { kind = "markdown", value = doc }
end

local function item(label, kind, menu, doc, insert)
    return {
        label = label,
        kind = kind,
        insertText = insert,
        insertTextFormat = insert and insert:find("%$") and SNIPPET or nil,
        documentation = doc,
        data = { menu = menu },
    }
end

local function call_snippet(name)
    return name .. "($1)$0"
end

local function proc_doc(key, name)
    local a = schema.data.args[key]
    local sig = name .. "(" .. (a and table.concat(a, ", ") or "") .. ")"
    if a and a.ret then
        sig = sig .. " RETURN " .. a.ret
    end
    return sig, a and #a > 0
end

-----------------------------------------------------------
-- Resolve "x" in "x." to a table name
-----------------------------------------------------------

local function tokenize(bufnr)
    local toks = {}
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    for row, line in ipairs(lines) do
        line = line:gsub("%-%-.*$", ""):upper():gsub("([%(%)%.,;=<>+*/|'])", " %1 ")
        for w in line:gmatch("%S+") do
            toks[#toks + 1] = { w = w, row = row }
        end
    end
    return toks
end

local function table_after_from(toks, i)
    for j = i, math.min(#toks - 1, i + 80) do
        if toks[j].w == "FROM" then
            local w = toks[j + 1].w
            return schema.data.tables[w] and w or nil
        end
    end
end

local function resolve(name, toks, row, depth)
    if schema.data.tables[name] then
        return name
    end
    if depth > 3 then
        return nil
    end

    local best, best_dist
    for i, t in ipairs(toks) do
        if t.w == name and i > 1 then
            local prev, nxt = toks[i - 1].w, toks[i + 1] and toks[i + 1].w
            local cand

            if schema.data.tables[prev] then
                -- FROM employee e
                cand = prev
            elseif prev == "AS" and i > 2 and schema.data.tables[toks[i - 2].w] then
                -- FROM employee AS e
                cand = toks[i - 2].w
            elseif prev == "FOR" and nxt == "IN" and toks[i + 2] then
                -- FOR r IN (SELECT ... FROM t)  /  FOR r IN c_emp
                if toks[i + 2].w == "(" then
                    cand = table_after_from(toks, i + 3)
                else
                    cand = resolve(toks[i + 2].w, toks, row, depth + 1)
                end
            elseif prev == "CURSOR" then
                -- CURSOR c_emp IS SELECT ... FROM t
                cand = table_after_from(toks, i + 1)
            end

            if not cand and nxt then
                -- r_emp employee%ROWTYPE  /  r c_emp%ROWTYPE
                local rt = nxt:match("^(.-)%%ROWTYPE$")
                if rt then
                    cand = resolve(rt, toks, row, depth + 1)
                end
            end

            if cand then
                local dist = math.abs(t.row - row)
                if not best_dist or dist < best_dist then
                    best, best_dist = cand, dist
                end
            end
        end
    end
    return best
end

-- Table of the trigger around the cursor: "... ON employee FOR EACH ROW"
local function trigger_table(toks, row)
    local best
    for i = 1, #toks - 1 do
        if toks[i].row > row then
            break
        end
        if toks[i].w == "ON" and schema.data.tables[toks[i + 1].w] then
            best = toks[i + 1].w
        end
    end
    return best
end

-----------------------------------------------------------
-- Item lists
-----------------------------------------------------------

local function column_items(tbl, upper)
    local items = {}
    for _, c in ipairs(schema.data.columns[tbl] or {}) do
        local doc = md(
            ("%s.%s %s%s"):format(tbl:lower(), c.name:lower(), c.type, c.nullable and "" or " NOT NULL")
        )
        table.insert(items, item(cased(c.name, upper), Kind.Field, c.type, doc))
    end
    return items
end

local function member_items(pkg, upper)
    local items = {}
    local builtin = dict.packages[pkg]

    if builtin then
        for name, f in pairs(builtin) do
            local label = cased(name, upper)
            local insert = (not f.noparens) and call_snippet(label) or nil
            table.insert(items, item(label, Kind.Method, pkg:lower(), md(pkg .. "." .. f[1], f[2]), insert))
        end
    end

    for name in pairs(schema.data.members[pkg] or {}) do
        local label = cased(name, upper)
        local sig, has_args = proc_doc(pkg .. "." .. name, pkg .. "." .. name)
        local insert = has_args and call_snippet(label) or nil
        table.insert(items, item(label, Kind.Method, pkg:lower(), md(sig), insert))
    end

    if schema.data.objects[pkg] == "SEQUENCE" then
        for _, name in ipairs({ "NEXTVAL", "CURRVAL" }) do
            table.insert(items, item(cased(name, upper), Kind.Property, "secuencia"))
        end
    end

    return items
end

local function attribute_items()
    local items = {}
    for name, desc in pairs(dict.attributes) do
        table.insert(items, item(name, Kind.Property, "atributo", md("%" .. name, desc)))
    end
    return items
end

local function general_items(word)
    local items = {}
    local kw_upper = use_upper(word, true)    -- keywords default to UPPER
    local id_upper = use_upper(word, false)   -- identifiers default to lower

    for _, kw in ipairs(dict.keywords) do
        table.insert(items, item(cased(kw, kw_upper), Kind.Keyword, "keyword"))
    end

    for _, ty in ipairs(dict.types) do
        table.insert(items, item(cased(ty, kw_upper), Kind.TypeParameter, "tipo"))
    end

    for name, f in pairs(dict.functions) do
        local label = cased(name, kw_upper)
        local insert
        if f.snippet then
            insert = kw_upper and f.snippet or f.snippet:gsub(name, label)
        elseif not f.noparens then
            insert = call_snippet(label)
        end
        table.insert(items, item(label, Kind.Function, "función", md(f[1], f[2]), insert))
    end

    for name, desc in pairs(dict.exceptions) do
        table.insert(items, item(cased(name, kw_upper), Kind.Event, "excepción", md(name, desc)))
    end

    for name in pairs(dict.packages) do
        table.insert(items, item(cased(name, kw_upper), Kind.Module, "paquete"))
    end
    local put = cased("DBMS_OUTPUT.PUT_LINE", kw_upper)
    table.insert(items, item(put, Kind.Function, "imprimir",
        md("DBMS_OUTPUT.PUT_LINE(texto);", "Imprime una línea."), put .. "($1);$0"))

    -- Database objects
    local col_tables = {}
    for tbl, cols in pairs(schema.data.columns) do
        for _, c in ipairs(cols) do
            col_tables[c.name] = col_tables[c.name] or {}
            table.insert(col_tables[c.name], ("%s.%s %s"):format(tbl:lower(), c.name:lower(), c.type))
        end
    end

    for tbl, kind in pairs(schema.data.tables) do
        local cols = {}
        for _, c in ipairs(schema.data.columns[tbl] or {}) do
            table.insert(cols, ("  %-20s %s"):format(c.name:lower(), c.type))
        end
        table.insert(items, item(cased(tbl, id_upper), kind == "VIEW" and Kind.Interface or Kind.Class,
            kind == "VIEW" and "vista" or "tabla", md(tbl:lower() .. "\n" .. table.concat(cols, "\n"))))
    end

    for col, where in pairs(col_tables) do
        local menu = #where == 1 and where[1]:match("^(%S+)%.") or (#where .. " tablas")
        table.insert(items, item(cased(col, id_upper), Kind.Field, menu, md(table.concat(where, "\n"))))
    end

    for name, kind in pairs(schema.data.objects) do
        local label = cased(name, id_upper)
        if kind == "PROCEDURE" or kind == "FUNCTION" then
            local sig, has_args = proc_doc(name, name:lower())
            table.insert(items, item(label, Kind.Function, kind:lower(), md(sig),
                (has_args or kind == "PROCEDURE") and call_snippet(label) or nil))
        elseif kind == "PACKAGE" then
            local m = vim.tbl_keys(schema.data.members[name] or {})
            table.sort(m)
            table.insert(items, item(label, Kind.Module, "paquete",
                md(name:lower() .. "\n  " .. table.concat(m, "\n  "):lower())))
        elseif kind == "SEQUENCE" then
            table.insert(items, item(label, Kind.Constant, "secuencia", md(name:lower() .. ".NEXTVAL")))
        end
    end

    return items
end

-----------------------------------------------------------
-- Entry point
-----------------------------------------------------------

function source:complete(params, callback)
    local ctx = params.context
    local before = ctx.cursor_before_line

    -- Nothing inside comments or string literals
    local _, quotes = before:gsub("'", "")
    if before:find("%-%-") or quotes % 2 == 1 then
        return callback({ items = {}, isIncomplete = false })
    end

    -- x%TYPE, cursor%NOTFOUND, SQL%ROWCOUNT ...
    if before:match("[%w_$#%)]%%[%w_]*$") then
        return callback({ items = attribute_items(), isIncomplete = false })
    end

    -- x.something
    local colon, name = before:match("(:?)([%w_$#]+)%.[%w_$#]*$")
    if name then
        if name:match("^%d+$") then
            return callback({ items = {}, isIncomplete = false })
        end

        local key = name:upper()
        local upper = use_upper(name, false)

        if dict.packages[key] or schema.data.members[key] or schema.data.objects[key] == "SEQUENCE" then
            return callback({ items = member_items(key, use_upper(name, true)), isIncomplete = false })
        end

        local toks = tokenize(ctx.bufnr)
        local tbl
        if colon == ":" and (key == "NEW" or key == "OLD") then
            tbl = trigger_table(toks, ctx.cursor.row)
            upper = false -- :NEW.salary, not :NEW.SALARY
        else
            tbl = resolve(key, toks, ctx.cursor.row, 0)
        end

        return callback({ items = tbl and column_items(tbl, upper) or {}, isIncomplete = false })
    end

    local word = before:match("[%w_$#]*$")
    callback({ items = general_items(word), isIncomplete = false })
end

return source
