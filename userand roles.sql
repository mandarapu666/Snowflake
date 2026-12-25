USE ROLE ACCOUNTADMIN; -- or SYSADMIN
USE DATABASE TEST_DB;
USE SCHEMA TEST_SAMPLE;

TEST_DB.TEST_SAMPLE.SAMPLE_2CREATE TABLE IF NOT EXISTS TEST_DB.TEST_SAMPLE.TEST_TABLE (
  ID NUMBER,
  NAME VARCHAR,
  DEPARTMENT VARCHAR,
  SALARY NUMBER(10, 2),
  CREATED_AT DATE
);
CREATE OR REPLACE FILE FORMAT TEST_DB.TEST_SAMPLE.MY_CSV_FF
  TYPE = 'CSV'
  FIELD_DELIMITER = ','
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('NULL', 'null')
  EMPTY_FIELD_AS_NULL = TRUE;

  SELECT * 
FROM TEST_DB.TEST_SAMPLE.TEST_TABLE;

CREATE OR REPLACE STAGE TEST_DB.TEST_SAMPLE.SAMPLE_2
  FILE_FORMAT = TEST_DB.TEST_SAMPLE.MY_CSV_FF;

LIST @TEST_DB.TEST_SAMPLE.SAMPLE_2;

LIST @TEST_DB.TEST_SAMPLE.SAMPLE_2;
SELECT $1, $2, $3, $4, $5
FROM @TEST_DB.TEST_SAMPLE.SAMPLE_2/sample_2/test_table_data.csv
(FILE_FORMAT => TEST_DB.TEST_SAMPLE.MY_CSV_FF);


COPY INTO TEST_DB.TEST_SAMPLE.TEST_TABLE
FROM @TEST_DB.TEST_SAMPLE.SAMPLE_2
FILE_FORMAT = (
    FORMAT_NAME = 'TEST_DB.TEST_SAMPLE.MY_CSV_FF'
);

PUT 'file://C:/Users/dell/Downloads/test_table_data.csv' @%TEST_TABLE AUTO_COMPRESS=FALSE;

LIST @TEST_DB.TEST_SAMPLE.SAMPLE;

REMOVE @TEST_DB.TEST_SAMPLE.SAMPLE_2/sample_2/customer.csv

USE ROLE ACCOUNTADMIN;
USE DATABASE TEST_DB;
USE SCHEMA TEST_SAMPLE;

-- Example A: Selected columns (basic Standard View on TEST_TABLE)
CREATE OR REPLACE VIEW TEST_DB.TEST_SAMPLE.VW_EMPLOYEE_DIRECTORY AS
SELECT
    ID,
    NAME,
    DEPARTMENT
FROM TEST_DB.TEST_SAMPLE.TEST_TABLE;

CREATE OR REPLACE VIEW TEST_DB.TEST_SAMPLE.VW_DEPT_SALARY_SUMMARY AS
SELECT
    DEPARTMENT,
    COUNT(*)          AS EMPLOYEE_COUNT,
    SUM(SALARY)       AS TOTAL_SALARY,
    ROUND(AVG(SALARY), 2) AS AVG_SALARY
FROM TEST_DB.TEST_SAMPLE.TEST_TABLE
GROUP BY DEPARTMENT;

SELECT * FROM TEST_DB.TEST_SAMPLE.VW_EMPLOYEE_DIRECTORY ORDER BY ID;
SELECT * FROM TEST_DB.TEST_SAMPLE.VW_DEPT_SALARY_SUMMARY ORDER BY TOTAL_SALARY DESC;

CREATE OR REPLACE VIEW LA_DB.LA_SCHEMA.VW_PERMANENT_RECORDS AS
SELECT ID, NAME, DATE
FROM LA_DB.LA_SCHEMA.PERMANENT_TABLE
WHERE DATE >= '2022-01-01';

SELECT * FROM LA_DB.LA_SCHEMA.VW_PERMANENT_RECORDS;


USE ROLE ACCOUNTADMIN;
USE DATABASE TEST_DB;
USE SCHEMA TEST_SAMPLE;

-- Materialized View for fast repeated department aggregations
CREATE OR REPLACE MATERIALIZED VIEW TEST_DB.TEST_SAMPLE.MV_DEPT_SALARY_STATS AS
SELECT
    DEPARTMENT,
    COUNT(*)     AS EMPLOYEE_COUNT,
    SUM(SALARY)  AS TOTAL_SALARY,
    MIN(SALARY)  AS MIN_SALARY,
    MAX(SALARY)  AS MAX_SALARY
FROM TEST_DB.TEST_SAMPLE.TEST_TABLE
GROUP BY DEPARTMENT;

SELECT * FROM TEST_DB.TEST_SAMPLE.MV_DEPT_SALARY_STATS ORDER BY DEPARTMENT;

SHOW MATERIALIZED VIEWS IN SCHEMA TEST_DB.TEST_SAMPLE;

INSERT INTO TEST_DB.TEST_SAMPLE.TEST_TABLE (ID, NAME, DEPARTMENT, SALARY, CREATED_AT)
VALUES (4, 'Meera Iyer', 'Analytics', 91000.00, '2026-12-15');

SELECT * FROM TEST_DB.TEST_SAMPLE.MV_DEPT_SALARY_STATS ORDER BY DEPARTMENT;

SELECT
    ID,
    NAME,
    DEPARTMENT,
    CASE
        WHEN SALARY >= 90000 THEN 'Senior Band'
        ELSE 'Standard Band'
    END AS COMPENSATION_BAND,
    CREATED_AT
FROM TEST_DB.TEST_SAMPLE.TEST_TABLE;

CREATE OR REPLACE SECURE VIEW LA_DB.LA_SCHEMA.SVW_CUSTOMER_MASKED AS
SELECT
    ID,
    LEFT(NAME, 1) || REPEAT('*', GREATEST(LENGTH(NAME) - 1, 0)) AS MASKED_NAME
FROM LA_DB.LA_SCHEMA.CUST_DET;

USE ROLE SECURITYADMIN;
GRANT USAGE ON DATABASE TEST_DB TO ROLE SALES_READER;
GRANT USAGE ON SCHEMA TEST_DB.TEST_SAMPLE TO ROLE SALES_READER;
GRANT SELECT ON VIEW TEST_DB.TEST_SAMPLE.SVW_EMPLOYEE_PUBLIC TO ROLE SALES_READER;
GRANT SELECT ON VIEW LA_DB.LA_SCHEMA.SVW_CUSTOMER_MASKED TO ROLE SALES_READER;

USE ROLE SALES_READER;
SELECT * FROM TEST_DB.TEST_SAMPLE.SVW_EMPLOYEE_PUBLIC ORDER BY ID;
SELECT * FROM LA_DB.LA_SCHEMA.SVW_CUSTOMER_MASKED ORDER BY ID;

SELECT GET_DDL('VIEW', 'TEST_DB.TEST_SAMPLE.SVW_EMPLOYEE_PUBLIC');
USE ROLE ACCOUNTADMIN;
SELECT GET_DDL('VIEW', 'LA_DB.LA_SCHEMA.SVW_CUSTOMER_MASKED');

SELECT CURRENT_USER();

CREATE OR REPLACE FILE FORMAT my_json_fmt   TYPE = 'JSON'    STRIP_OUTER_ARRAY = FALSE;
CREATE OR REPLACE FILE FORMAT my_avro_fmt   TYPE = 'AVRO';
CREATE OR REPLACE FILE FORMAT my_parquet_fmt TYPE = 'PARQUET';
CREATE OR REPLACE TABLE customers_json_raw (raw_data VARIANT);

COPY INTO customers_json_raw
FROM @customer_stage/customers_1000.json
FILE_FORMAT = (FORMAT_NAME = 'my_json_fmt');

SELECT
  raw_data:customer_id::INT          AS customer_id,
  raw_data:first_name::STRING        AS first_name,
  raw_data:last_name::STRING         AS last_name,
  raw_data:country::STRING           AS country,
  raw_data:customer_tier::STRING     AS customer_tier,
  raw_data:total_spend::NUMBER(12,2) AS total_spend,
  raw_data:is_active::BOOLEAN        AS is_active
FROM customers_json_raw
WHERE raw_data:country::STRING = 'India'
LIMIT 10;

CREATE OR REPLACE TABLE customers_avro_raw (raw_data VARIANT);

COPY INTO customers_avro_raw
FROM @customer_stage/customers_1000_1.avro
FILE_FORMAT = (FORMAT_NAME = 'my_avro_fmt');

SELECT
  raw_data:customer_tier::STRING AS tier,
  COUNT(*)                       AS customer_count,
  ROUND(AVG(raw_data:total_spend::FLOAT), 2) AS avg_spend
FROM customers_avro_raw
GROUP BY 1
ORDER BY avg_spend DESC;

TEST_DB.TEST_SAMPLE.CUSTOMER_STAGECREATE OR REPLACE TABLE CUSTOMERS_parquet_raw (
    CUSTOMER_ID      NUMBER,
    FIRST_NAME       VARCHAR,
    LAST_NAME        VARCHAR,
    EMAIL            VARCHAR,
    PHONE            VARCHAR,
    CITY             VARCHAR,
    STATE            VARCHAR,
    COUNTRY          VARCHAR,
    SIGNUP_DATE      DATE,
    CUSTOMER_TIER    VARCHAR,
    TOTAL_SPEND      NUMBER(12,2),
    IS_ACTIVE        BOOLEAN
);
LIST @CUSTOMER_STAGE
SELECT
    $1:customer_id::NUMBER              AS customer_id,
    $1:first_name::VARCHAR              AS first_name,
    $1:last_name::VARCHAR               AS last_name,
    $1:email::VARCHAR                   AS email,
    $1:phone::VARCHAR                   AS phone,
    $1:city::VARCHAR                    AS city,
    $1:state::VARCHAR                   AS state,
    $1:country::VARCHAR                 AS country,
    $1:signup_date::DATE                AS signup_date,
    $1:customer_tier::VARCHAR           AS customer_tier,
    $1:total_spend::NUMBER(12,2)        AS total_spend,
    $1:is_active::BOOLEAN               AS is_active
FROM @customer_stage/customers_1000.parquet
(
    FILE_FORMAT => 'TEST_DB.TEST_SAMPLE.MY_PARQUET_FMT'
);

-- 1. Confirm exact staged path and verify rows first
LIST @CUSTOMER_STAGE;

SELECT
    $1:customer_id::NUMBER              AS customer_id,
    $1:first_name::VARCHAR              AS first_name,
    $1:last_name::VARCHAR               AS last_name,
    $1:email::VARCHAR                   AS email,
    $1:phone::VARCHAR                   AS phone,
    $1:city::VARCHAR                    AS city,
    $1:state::VARCHAR                   AS state,
    $1:country::VARCHAR                 AS country,
    $1:signup_date::DATE                AS signup_date,
    $1:customer_tier::VARCHAR           AS customer_tier,
    $1:total_spend::NUMBER(12,2)        AS total_spend,
    $1:is_active::BOOLEAN               AS is_active
FROM @CUSTOMER_STAGE/customers_1000.parquet
    (FILE_FORMAT => 'TEST_DB.TEST_SAMPLE.MY_PARQUET_FMT')
LIMIT 10;

-- 2. Run COPY INTO with matching path, file format, and column count
COPY INTO CUSTOMERS_PARQUET_RAW (
    customer_id,
    first_name,
    last_name,
    email,
    phone,
    city,
    state,
    country,
    signup_date,
    customer_tier,
    total_spend,
    is_active
)
FROM (
    SELECT
        $1:customer_id::NUMBER,
        $1:first_name::VARCHAR,
        $1:last_name::VARCHAR,
        $1:email::VARCHAR,
        $1:phone::VARCHAR,
        $1:city::VARCHAR,
        $1:state::VARCHAR,
        $1:country::VARCHAR,
        $1:signup_date::DATE,
        $1:customer_tier::VARCHAR,
        $1:total_spend::NUMBER(12,2),
        $1:is_active::BOOLEAN
    FROM @CUSTOMER_STAGE/customers_1000.parquet
        (FILE_FORMAT => 'TEST_DB.TEST_SAMPLE.MY_PARQUET_FMT')
)
FILE_FORMAT = (FORMAT_NAME = 'TEST_DB.TEST_SAMPLE.MY_PARQUET_FMT')
ON_ERROR = 'ABORT_STATEMENT';

SELECT 'JSON'    AS SOURCE_FORMAT, COUNT(*) AS ROW_COUNT FROM TEST_DB.TEST_SAMPLE.CUSTOMERS_JSON_RAW
UNION ALL
SELECT 'PARQUET',                  COUNT(*) AS ROW_COUNT FROM TEST_DB.TEST_SAMPLE.CUSTOMERS_PARQUET_RAW
UNION ALL
SELECT 'AVRO',                     COUNT(*) AS ROW_COUNT FROM TEST_DB.TEST_SAMPLE.CUSTOMERS_AVRO_RAW;



