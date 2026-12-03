-----------------------------------------------------------
-- LuaSnip snippets for Oracle PL/SQL (filetypes sql and plsql).
-- Type the trigger, pick it in the menu, then <Tab>/<S-Tab> between fields.
-----------------------------------------------------------

local ls = require("luasnip")

local defs = {
    -- trigger, description, body (LSP snippet syntax)
    { "ser", "SET SERVEROUTPUT ON", "SET SERVEROUTPUT ON\n$0" },

    { "bloque", "Anonymous block with DECLARE / EXCEPTION", [[
SET SERVEROUTPUT ON
DECLARE
  ${1:v_nombre} ${2:tabla.columna%TYPE};
BEGIN
  ${0}
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE(SQLCODE || ' ' || SQLERRM);
END;
/]] },

    { "begin", "BEGIN ... END; /", "BEGIN\n  ${0}\nEND;\n/" },

    { "put", "DBMS_OUTPUT.PUT_LINE", "DBMS_OUTPUT.PUT_LINE(${1});$0" },

    { "selinto", "SELECT ... INTO ... FROM ... WHERE", [[
SELECT ${1:columna}
  INTO ${2:v_variable}
  FROM ${3:tabla}
 WHERE ${4:condicion};$0]] },

    -- Control flow
    { "if", "IF ... END IF;", "IF ${1:condicion} THEN\n  ${0}\nEND IF;" },
    { "ife", "IF ... ELSE ... END IF;", "IF ${1:condicion} THEN\n  ${2}\nELSE\n  ${0}\nEND IF;" },
    { "elsif", "ELSIF ... THEN", "ELSIF ${1:condicion} THEN\n  ${0}" },
    { "case", "CASE WHEN ... END CASE;", [[
CASE
  WHEN ${1:condicion} THEN
    ${2}
  ELSE
    ${0}
END CASE;]] },

    -- Loops
    { "loop", "LOOP ... EXIT WHEN ... END LOOP;", "LOOP\n  ${0}\n  EXIT WHEN ${1:condicion};\nEND LOOP;" },
    { "while", "WHILE ... LOOP", "WHILE ${1:condicion} LOOP\n  ${0}\nEND LOOP;" },
    { "for", "FOR i IN 1..n LOOP", "FOR ${1:i} IN ${2:1}..${3:10} LOOP\n  ${0}\nEND LOOP;" },
    { "forr", "FOR i IN REVERSE 1..n LOOP", "FOR ${1:i} IN REVERSE ${2:1}..${3:10} LOOP\n  ${0}\nEND LOOP;" },
    { "forc", "Cursor FOR loop (declared cursor)", "FOR ${1:r} IN ${2:c_cursor} LOOP\n  ${0}\nEND LOOP;" },
    { "fors", "FOR r IN (SELECT ...) LOOP", [[
FOR ${1:r} IN (SELECT ${2:*} FROM ${3:tabla}${4: WHERE condicion}) LOOP
  DBMS_OUTPUT.PUT_LINE(${1}.${5:columna});$0
END LOOP;]] },

    -- Cursors
    { "cursor", "CURSOR c IS SELECT ...;", "CURSOR ${1:c_cursor} IS\n  SELECT ${2:*}\n    FROM ${3:tabla}${4:\n   WHERE condicion};$0" },
    { "cursorp", "Cursor with parameters", [[
CURSOR ${1:c_cursor} (${2:p_id} ${3:NUMBER}) IS
  SELECT ${4:*}
    FROM ${5:tabla}
   WHERE ${6:columna} = ${2};$0]] },
    { "fetch", "OPEN / LOOP FETCH / EXIT WHEN %NOTFOUND / CLOSE", [[
OPEN ${1:c_cursor};
LOOP
  FETCH ${1} INTO ${2:r};
  EXIT WHEN ${1}%NOTFOUND;
  ${0}
END LOOP;
CLOSE ${1};]] },

    -- Exceptions
    { "exc", "EXCEPTION block", [[
EXCEPTION
  WHEN ${1:NO_DATA_FOUND} THEN
    DBMS_OUTPUT.PUT_LINE('${2:No se encontraron datos}');
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE(SQLCODE || ' ' || SQLERRM);$0]] },
    { "when", "WHEN exception THEN", "WHEN ${1:NO_DATA_FOUND} THEN\n  ${0}" },
    { "rae", "RAISE_APPLICATION_ERROR", "RAISE_APPLICATION_ERROR(-20${1:001}, '${2:mensaje}');$0" },
    { "excp", "User exception declaration", "${1:e_propia} EXCEPTION;$0" },
    { "pragma", "Exception tied to an ORA- code", "${1:e_propia} EXCEPTION;\nPRAGMA EXCEPTION_INIT(${1}, -${2:2292});$0" },

    -- Stored program units
    { "proc", "CREATE OR REPLACE PROCEDURE", [[
CREATE OR REPLACE PROCEDURE ${1:nombre} (
  ${2:p_id} IN ${3:NUMBER}
) IS
  ${4:-- variables}
BEGIN
  ${0}
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE(SQLCODE || ' ' || SQLERRM);
END ${1};
/]] },
    { "func", "CREATE OR REPLACE FUNCTION", [[
CREATE OR REPLACE FUNCTION ${1:nombre} (
  ${2:p_id} IN ${3:NUMBER}
) RETURN ${4:NUMBER} IS
  ${5:v_resultado} ${4};
BEGIN
  ${0}
  RETURN ${5};
END ${1};
/]] },
    { "pkg", "Package specification", [[
CREATE OR REPLACE PACKAGE ${1:pkg_nombre} IS
  PROCEDURE ${2:proc} (${3:p_id} IN NUMBER);
  FUNCTION ${4:func} (${5:p_id} IN NUMBER) RETURN ${6:NUMBER};$0
END ${1};
/]] },
    { "pkgb", "Package body", [[
CREATE OR REPLACE PACKAGE BODY ${1:pkg_nombre} IS

  PROCEDURE ${2:proc} (${3:p_id} IN NUMBER) IS
  BEGIN
    ${0}
  END ${2};

END ${1};
/]] },
    { "trg", "Row-level trigger", [[
CREATE OR REPLACE TRIGGER ${1:trg_nombre}
  ${2:BEFORE} ${3:INSERT OR UPDATE OR DELETE} ON ${4:tabla}
  FOR EACH ROW
BEGIN
  IF INSERTING THEN
    ${0}
  ELSIF UPDATING THEN
    NULL;
  ELSIF DELETING THEN
    NULL;
  END IF;
END;
/]] },
    { "exec", "EXEC procedure", "EXEC ${1:procedimiento}(${2});$0" },
    { "type", "Variable of a column type", "${1:v_nombre} ${2:tabla}.${3:columna}%TYPE;$0" },
    { "rowtype", "Record of a table row", "${1:r_nombre} ${2:tabla}%ROWTYPE;$0" },
}

local snippets = {}
for _, d in ipairs(defs) do
    table.insert(snippets, ls.parser.parse_snippet({ trig = d[1], name = d[2], dscr = d[2] }, d[3]))
end

ls.add_snippets("sql", snippets)
ls.filetype_extend("plsql", { "sql" })
