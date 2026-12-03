-----------------------------------------------------------
-- Static Oracle SQL / PL/SQL vocabulary for the plsql cmp source.
-- Functions are inserted as snippets: NVL(|) with the cursor inside.
-----------------------------------------------------------

local M = {}

M.keywords = {
    -- SQL
    "SELECT", "FROM", "WHERE", "AND", "OR", "NOT", "IN", "EXISTS", "BETWEEN",
    "LIKE", "IS NULL", "IS NOT NULL", "NULL", "DISTINCT", "ALL", "ANY", "AS",
    "ORDER BY", "GROUP BY", "HAVING", "ASC", "DESC", "NULLS FIRST", "NULLS LAST",
    "JOIN", "INNER JOIN", "LEFT JOIN", "RIGHT JOIN", "FULL OUTER JOIN",
    "CROSS JOIN", "NATURAL JOIN", "ON", "USING", "UNION", "UNION ALL",
    "INTERSECT", "MINUS", "CASE", "WHEN", "THEN", "ELSE", "END",
    "INSERT INTO", "VALUES", "UPDATE", "SET", "DELETE FROM", "MERGE INTO",
    "COMMIT", "ROLLBACK", "SAVEPOINT", "ROLLBACK TO",
    "CREATE TABLE", "ALTER TABLE", "DROP TABLE", "TRUNCATE TABLE",
    "CREATE OR REPLACE", "CREATE SEQUENCE", "CREATE VIEW", "CREATE INDEX",
    "PRIMARY KEY", "FOREIGN KEY", "REFERENCES", "CONSTRAINT", "UNIQUE",
    "CHECK", "DEFAULT", "ADD", "MODIFY", "DROP", "RENAME", "COLUMN",
    "FETCH FIRST", "ROWS ONLY", "OFFSET", "WITH", "ROWNUM", "ROWID",
    "SYSDATE", "SYSTIMESTAMP", "USER", "DUAL", "LEVEL", "CONNECT BY",
    "START WITH", "PRIOR", "FOR UPDATE", "NOWAIT",
    -- PL/SQL
    "DECLARE", "BEGIN", "EXCEPTION", "END;", "IF", "ELSIF", "END IF;",
    "LOOP", "END LOOP;", "WHILE", "FOR", "REVERSE", "EXIT", "EXIT WHEN",
    "CONTINUE", "CONTINUE WHEN", "RETURN", "RETURNING", "INTO",
    "BULK COLLECT INTO", "FORALL",
    "CURSOR", "OPEN", "FETCH", "CLOSE", "IS", "OF",
    "CONSTANT", "TYPE", "RECORD", "TABLE OF", "INDEX BY", "VARRAY",
    "PROCEDURE", "FUNCTION", "PACKAGE", "PACKAGE BODY", "TRIGGER",
    "CREATE OR REPLACE PROCEDURE", "CREATE OR REPLACE FUNCTION",
    "CREATE OR REPLACE PACKAGE", "CREATE OR REPLACE PACKAGE BODY",
    "CREATE OR REPLACE TRIGGER",
    "IN OUT", "OUT", "NOCOPY", "DETERMINISTIC",
    "BEFORE", "AFTER", "INSTEAD OF", "FOR EACH ROW", "REFERENCING",
    "INSERTING", "UPDATING", "DELETING", ":NEW", ":OLD",
    "RAISE", "PRAGMA EXCEPTION_INIT", "PRAGMA AUTONOMOUS_TRANSACTION",
    "EXECUTE IMMEDIATE", "EXEC", "EXECUTE",
    "SET SERVEROUTPUT ON", "SHOW ERRORS", "DESC",
    "TRUE", "FALSE",
}

M.types = {
    "NUMBER", "INTEGER", "PLS_INTEGER", "BINARY_INTEGER", "VARCHAR2", "CHAR",
    "NVARCHAR2", "DATE", "TIMESTAMP", "BOOLEAN", "CLOB", "BLOB", "FLOAT",
    "SYS_REFCURSOR",
}

-- name = { signature, description }
M.functions = {
    -- strings
    UPPER = { "UPPER(texto)", "Pasa el texto a mayúsculas." },
    LOWER = { "LOWER(texto)", "Pasa el texto a minúsculas." },
    INITCAP = { "INITCAP(texto)", "Primera letra de cada palabra en mayúscula." },
    CONCAT = { "CONCAT(a, b)", "Concatena dos textos (igual que a || b)." },
    SUBSTR = { "SUBSTR(texto, inicio [, largo])", "Subcadena; inicio arranca en 1." },
    INSTR = { "INSTR(texto, buscado [, inicio [, ocurrencia]])", "Posición de 'buscado' (0 si no está)." },
    LENGTH = { "LENGTH(texto)", "Cantidad de caracteres." },
    TRIM = { "TRIM([LEADING|TRAILING|BOTH c FROM] texto)", "Saca espacios (o el caracter c) de los extremos." },
    LTRIM = { "LTRIM(texto [, chars])", "Saca caracteres por izquierda." },
    RTRIM = { "RTRIM(texto [, chars])", "Saca caracteres por derecha." },
    LPAD = { "LPAD(texto, largo [, relleno])", "Rellena por izquierda hasta 'largo'." },
    RPAD = { "RPAD(texto, largo [, relleno])", "Rellena por derecha hasta 'largo'." },
    REPLACE = { "REPLACE(texto, buscar [, reemplazo])", "Reemplaza todas las ocurrencias." },
    TRANSLATE = { "TRANSLATE(texto, desde, hacia)", "Reemplaza caracter por caracter." },
    REGEXP_LIKE = { "REGEXP_LIKE(texto, patron [, flags])", "Condición: el texto matchea la regex." },
    REGEXP_SUBSTR = { "REGEXP_SUBSTR(texto, patron)", "Subcadena que matchea la regex." },
    REGEXP_REPLACE = { "REGEXP_REPLACE(texto, patron, reemplazo)", "Reemplazo con regex." },
    -- numbers
    ROUND = { "ROUND(n [, decimales]) | ROUND(fecha [, fmt])", "Redondea un número o una fecha." },
    TRUNC = { "TRUNC(n [, decimales]) | TRUNC(fecha [, fmt])", "Trunca un número o una fecha." },
    MOD = { "MOD(a, b)", "Resto de a / b." },
    ABS = { "ABS(n)", "Valor absoluto." },
    CEIL = { "CEIL(n)", "Redondea hacia arriba." },
    FLOOR = { "FLOOR(n)", "Redondea hacia abajo." },
    POWER = { "POWER(base, exp)", "Potencia." },
    SQRT = { "SQRT(n)", "Raíz cuadrada." },
    SIGN = { "SIGN(n)", "-1, 0 o 1 según el signo." },
    -- dates
    ADD_MONTHS = { "ADD_MONTHS(fecha, n)", "Suma n meses a la fecha." },
    MONTHS_BETWEEN = { "MONTHS_BETWEEN(f1, f2)", "Meses entre f1 y f2 (f1 - f2)." },
    LAST_DAY = { "LAST_DAY(fecha)", "Último día del mes de la fecha." },
    NEXT_DAY = { "NEXT_DAY(fecha, 'LUNES')", "Próximo día de la semana indicado." },
    EXTRACT = { "EXTRACT(YEAR|MONTH|DAY FROM fecha)", "Extrae una parte de la fecha." },
    -- conversion
    TO_CHAR = { "TO_CHAR(valor [, fmt])", "Número/fecha a texto. Ej: TO_CHAR(hire_date, 'DD/MM/YYYY')." },
    TO_DATE = { "TO_DATE(texto [, fmt])", "Texto a fecha. Ej: TO_DATE('01/01/2005', 'DD/MM/YYYY')." },
    TO_NUMBER = { "TO_NUMBER(texto [, fmt])", "Texto a número." },
    CAST = { "CAST(expr AS tipo)", "Convierte expr al tipo indicado." },
    -- nulls / conditionals
    NVL = { "NVL(expr, si_null)", "Devuelve si_null cuando expr es NULL." },
    NVL2 = { "NVL2(expr, si_no_null, si_null)", "Elige según expr sea NULL o no." },
    NULLIF = { "NULLIF(a, b)", "NULL si a = b, si no a." },
    COALESCE = { "COALESCE(e1, e2, ...)", "Primer valor no NULL." },
    DECODE = { "DECODE(expr, v1, r1 [, v2, r2 ...] [, default])", "IF/ELSE en línea al estilo Oracle." },
    GREATEST = { "GREATEST(a, b, ...)", "El mayor de la lista." },
    LEAST = { "LEAST(a, b, ...)", "El menor de la lista." },
    -- aggregates
    COUNT = { "COUNT(* | [DISTINCT] expr)", "Cantidad de filas / valores no NULL." },
    SUM = { "SUM([DISTINCT] expr)", "Suma." },
    AVG = { "AVG([DISTINCT] expr)", "Promedio (ignora NULL)." },
    MIN = { "MIN(expr)", "Mínimo." },
    MAX = { "MAX(expr)", "Máximo." },
    LISTAGG = { "LISTAGG(expr, ', ') WITHIN GROUP (ORDER BY ...)", "Concatena valores de un grupo." },
    -- analytic
    ROW_NUMBER = { "ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)", "Numera las filas." },
    RANK = { "RANK() OVER (ORDER BY ...)", "Ranking con saltos en empates." },
    DENSE_RANK = { "DENSE_RANK() OVER (ORDER BY ...)", "Ranking sin saltos." },
    -- PL/SQL
    SQLCODE = { "SQLCODE", "Código numérico del último error (usar en EXCEPTION).", noparens = true },
    SQLERRM = { "SQLERRM", "Mensaje del último error (usar en EXCEPTION).", noparens = true },
    RAISE_APPLICATION_ERROR = {
        "RAISE_APPLICATION_ERROR(-20000..-20999, 'mensaje')",
        "Lanza un error propio con código entre -20000 y -20999.",
        snippet = "RAISE_APPLICATION_ERROR(-20${1:001}, '${2:mensaje}');",
    },
}

-- Predefined exceptions: name = description
M.exceptions = {
    NO_DATA_FOUND = "SELECT INTO no devolvió filas (ORA-01403).",
    TOO_MANY_ROWS = "SELECT INTO devolvió más de una fila (ORA-01422).",
    DUP_VAL_ON_INDEX = "INSERT/UPDATE viola una PK o UNIQUE (ORA-00001).",
    ZERO_DIVIDE = "División por cero (ORA-01476).",
    VALUE_ERROR = "Error de conversión o tamaño (ORA-06502).",
    INVALID_NUMBER = "Texto que no se puede convertir a número en SQL (ORA-01722).",
    INVALID_CURSOR = "Operación inválida sobre un cursor (ORA-01001).",
    CURSOR_ALREADY_OPEN = "OPEN sobre un cursor ya abierto (ORA-06511).",
    CASE_NOT_FOUND = "Ningún WHEN del CASE coincidió y no hay ELSE (ORA-06592).",
    LOGIN_DENIED = "Usuario o contraseña inválidos (ORA-01017).",
    NOT_LOGGED_ON = "Sin conexión a la base (ORA-01012).",
    STORAGE_ERROR = "Sin memoria (ORA-06500).",
    PROGRAM_ERROR = "Error interno de PL/SQL (ORA-06501).",
    ROWTYPE_MISMATCH = "Tipos incompatibles entre cursor y variable (ORA-06504).",
    COLLECTION_IS_NULL = "Uso de una colección no inicializada (ORA-06531).",
    SUBSCRIPT_BEYOND_COUNT = "Índice mayor que la cantidad de elementos (ORA-06533).",
    OTHERS = "Atrapa cualquier excepción no manejada antes. Va siempre última.",
}

-- Attributes after "%": name = description
M.attributes = {
    TYPE = "Mismo tipo que la columna/variable: v_sal employee.salary%TYPE",
    ROWTYPE = "Registro con todas las columnas: r_emp employee%ROWTYPE",
    FOUND = "TRUE si el último FETCH / DML afectó filas.",
    NOTFOUND = "TRUE si el último FETCH no trajo fila (usar en EXIT WHEN).",
    ROWCOUNT = "Filas traídas / afectadas hasta ahora.",
    ISOPEN = "TRUE si el cursor está abierto (SQL%ISOPEN siempre FALSE).",
}

-- Built-in packages: package = { member = { signature, description, snippet? } }
M.packages = {
    DBMS_OUTPUT = {
        PUT_LINE = { "PUT_LINE(texto)", "Imprime una línea (requiere SET SERVEROUTPUT ON)." },
        PUT = { "PUT(texto)", "Imprime sin salto de línea." },
        NEW_LINE = { "NEW_LINE", "Imprime un salto de línea.", noparens = true },
        ENABLE = { "ENABLE([buffer_size])", "Habilita la salida." },
        DISABLE = { "DISABLE", "Deshabilita la salida.", noparens = true },
    },
    DBMS_RANDOM = {
        VALUE = { "VALUE([low, high])", "Número aleatorio en [low, high)." },
        STRING = { "STRING('U'|'L'|'A'|'X', largo)", "Texto aleatorio." },
    },
    DBMS_UTILITY = {
        FORMAT_ERROR_STACK = { "FORMAT_ERROR_STACK", "Pila del error actual.", noparens = true },
        FORMAT_ERROR_BACKTRACE = { "FORMAT_ERROR_BACKTRACE", "Línea donde se originó el error.", noparens = true },
    },
}

return M
