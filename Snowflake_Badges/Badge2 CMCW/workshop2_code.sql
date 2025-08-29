SELECT distinct c_mktsegment
FROM SNOWFLAKE_SAMPLE_DATA.tpch_sf1.customer;

SELECT c_mktsegment, COUNT(*) 
FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.CUSTOMER
GROUP BY c_mktsegment 
ORDER BY COUNT(*);


-- List objects (functions here) in account / schema.
SHOW USER FUNCTIONS IN ACCOUNT;

-- Granting privileges on objects to roles
GRANT USAGE ON FUNCTION UTIL_DB.PUBLIC.GRADER(VARCHAR , BOOLEAN , NUMBER , NUMBER , VARCHAR)
TO ROLE SYSADMIN;

-- Revoking privileges on objects to roles
-- REVOKE USAGE ON FUNCTION UTIL_DB.PUBLIC.GRADER(VARCHAR , BOOLEAN , NUMBER , NUMBER , VARCHAR)
-- FROM ROLE SYSADMIN;


USE ROLE SYSADMIN;

CREATE DATABASE INTL_DB;

USE SCHEMA INTL_DB.PUBLIC;

-- Create a warehouse with preferred settings
CREATE OR REPLACE WAREHOUSE INTL_WH
WITH
    WAREHOUSE_SIZE = 'XSMALL'
    WAREHOUSE_TYPE = 'STANDARD'
    AUTO_SUSPEND = 600
    AUTO_RESUME = TRUE
    INITIALLY_SUSPENDED = TRUE;

USE warehouse INTL_WH;


CREATE OR REPLACE TABLE INTL_DB.PUBLIC.INT_STDS_ORG_3166 (
    iso_country_name VARCHAR(100) ,
    country_name_official VARCHAR(200) ,
    soveriegnty VARCHAR(40) ,
    alpha_code_2digit VARCHAR(2) ,
    alpha_code_3digit VARCHAR(3) , 
    numeric_country_code INTEGER, 
    iso_subdivision VARCHAR(15) , 
    internet_domain_code VARCHAR(10)
);


CREATE OR REPLACE FILE FORMAT UTIL_DB.PUBLIC.PIPE_DBLQUOTE_HEADER_CR
    TYPE = 'CSV'
    COMPRESSION = 'AUTO'
    FIELD_DELIMITER = '|'
    RECORD_DELIMITER = '\r' 
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '\042'
    TRIM_SPACE = FALSE;

-- Example of an external stage
CREATE OR REPLACE STAGE UTIL_DB.PUBLIC.aws_s3_bucket
    URL = 's3://uni-cmcw';


LIST @UTIL_DB.PUBLIC.aws_s3_bucket;

-- Can specify files to COPY using FILES attribute
-- or for e file, changing FROM @UTIL_DB.PUBLIC.aws_s3_bucket/{file_name}
-- or by using PATTERN attribute.

COPY INTO INTL_DB.PUBLIC.INT_STDS_ORG_3166
FROM @UTIL_DB.PUBLIC.aws_s3_bucket
FILES = ('ISO_Countries_UTF8_pipe.csv')
FILE_FORMAT = (FORMAT_NAME = 'UTIL_DB.PUBLIC.PIPE_DBLQUOTE_HEADER_CR');

-- Use information_schema default view for metadata about snowflake objects.
select count(*) as OBJECTS_FOUND
from INTL_DB.INFORMATION_SCHEMA.TABLES 
where table_schema='PUBLIC'
and table_name= 'INT_STDS_ORG_3166';

select row_count
from INTL_DB.INFORMATION_SCHEMA.TABLES 
where table_schema='PUBLIC'
and table_name= 'INT_STDS_ORG_3166';


CREATE VIEW INTL_DB.PUBLIC.NATIONS_SAMPLE_PLUS_ISO AS
SELECT 
iso_country_name ,
country_name_official ,
alpha_code_2digit,
r_name as region 
FROM INTL_DB.PUBLIC.INT_STDS_ORG_3166 i
LEFT JOIN SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.NATION n 
    ON UPPER(i.iso_country_name) = n.n_name 
LEFT JOIN SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.REGION r
    ON n_regionkey = r_regionkey;


SELECT *
FROM INTL_DB.PUBLIC.NATIONS_SAMPLE_PLUS_ISO;


CREATE OR REPLACE TABLE INTL_DB.PUBLIC.CURRENCIES (
    currency_id INTEGER ,
    currency_char_code VARCHAR(3) ,
    currency_symbol VARCHAR(4) ,
    currency_digital_code VARCHAR(3) , 
    currency_digital_name VARCHAR(30)
)
COMMENT = 'Information about currencies including character codes, sumbols, digital codes, etc.';


CREATE OR REPLACE TABLE INTL_DB.PUBLIC.COUNTRY_CODE_TO_CURRENCY_CODE (
    country_char_code VARCHAR(3) ,
    country_numeric_code INTEGER ,
    country_name VARCHAR(100) ,
    currency_name VARCHAR(100) ,
    currency_char_code VARCHAR(3) ,
    currency_numeric_code INTEGER
)
COMMENT = 'Mapping table currencies to countries';


CREATE OR REPLACE FILE FORMAT INTL_DB.PUBLIC.CSV_COMMNA_LF_HEADER
    TYPE = 'CSV'
    COMPRESSION = 'AUTO'
    FIELD_DELIMITER = ','
    RECORD_DELIMITER = '\n'
    SKIP_HEADER = 1;


SHOW STAGES IN ACCOUNT;

LIST @UTIL_DB.PUBLIC.AWS_S3_BUCKET;

COPY INTO INTL_DB.PUBLIC.COUNTRY_CODE_TO_CURRENCY_CODE
FROM @UTIL_DB.PUBLIC.AWS_S3_BUCKET/country_code_to_currency_code.csv
FILE_FORMAT = (FORMAT_NAME = INTL_DB.PUBLIC.CSV_COMMNA_LF_HEADER);

COPY INTO INTL_DB.PUBLIC.CURRENCIES
FROM @UTIL_DB.PUBLIC.AWS_S3_BUCKET/currencies.csv
FILE_FORMAT = (FORMAT_NAME = INTL_DB.PUBLIC.CSV_COMMNA_LF_HEADER);


CREATE OR REPLACE VIEW INTL_DB.PUBLIC.SIMPLE_CURRENCY AS
SELECT 
country_char_code as cty_code ,
currency_char_code as cur_code
FROM INTL_DB.PUBLIC.COUNTRY_CODE_TO_CURRENCY_CODE


-- To share a view or function, they need to be SECURE objects.
ALTER VIEW INTL_DB.PUBLIC.NATIONS_SAMPLE_PLUS_ISO
SET SECURE;

ALTER VIEW INTL_DB.PUBLIC.SIMPLE_CURRENCY
SET SECURE;

-- #######################################################
-- ACME worksheet


CREATE DATABASE IF NOT EXISTS STOCK;

DROP SCHEMA STOCK.PUBLIC;

CREATE SCHEMA IF NOT EXISTS UNSOLD;

CREATE OR REPLACE WAREHOUSE ACME_WH 
WITH 
WAREHOUSE_SIZE = XSMALL
AUTO_SUSPEND = 240
AUTO_RESUME = TRUE
INITIALLY_SUSPENDED = TRUE;

USE WAREHOUSE ACME_WH;


CREATE DATABASE IF NOT EXISTS STOCK;

DROP SCHEMA STOCK.PUBLIC;

CREATE SCHEMA IF NOT EXISTS UNSOLD;

create or replace table stock.unsold.lotstock
(
  vin varchar(25)
, exterior varchar(50)	
, interior varchar(50)
, manuf_name varchar(25)
, vehicle_type varchar(25)
, make_name varchar(25)
, plant_name varchar(25)
, model_year varchar(25)
, model_name varchar(25)
, desc1 varchar(25)
, desc2 varchar(25)
, desc3 varchar(25)
, desc4 varchar(25)
, desc5 varchar(25)
, engine varchar(25)
, drive_type varchar(25)
, transmission varchar(25)
, mpg varchar(25)
);


SHOW STAGES IN ACCOUNT;

CREATE STAGE IF NOT EXISTS aws_s3_bucket 
 URL = 's3://uni-cmcw/';

LIST @aws_s3_bucket ;

select $1, $2, $3 
from @stock.unsold.aws_s3_bucket/Lotties_LotStock_Data.csv
(file_format => UTIL_DB.PUBLIC.CSV_COMMA_LF_HEADER);
;

USE SCHEMA UTIL_DB.PUBLIC;

CREATE OR REPLACE FILE FORMAT CSV_COMMA_LF_HEADER
    type = 'CSV' 
    field_delimiter = ',' 
    record_delimiter = '\n' 
    skip_header = 1 ;



CREATE FILE FORMAT util_db.public.CSV_COL_COUNT_DIFF 
type = 'CSV' 
field_delimiter = ',' 
record_delimiter = '\n' 
field_optionally_enclosed_by = '"'
trim_space = TRUE
error_on_column_count_mismatch = FALSE
parse_header = TRUE;
    
-- parse_header = look and use first row for column names
-- error_on_column_count_mismatch =  FALSE : its ok if file has 3 cols and table has different amount


-- with a parsed header, snowflake can MATCH BY COLUMN NAME during COPY INTO.
COPY INTO STOCK.UNSOLD.LOTSTOCK
FROM @STOCK.UNSOLD.AWS_S3_BUCKET/Lotties_LotStock_Data.csv
FILE_FORMAT = (format_name = util_db.public.csv_col_count_diff)
match_by_column_name = 'CASE_INSENSITIVE';

SELECT * 
FROM STOCK.UNSOLD.LOTSTOCK;


ALTER DATABASE VIN_PARSE__ENHANCE RENAME TO ADU_VIN;

select * 
from table(ADU_VIN.DECODE.PARSE_AND_ENHANCE_VIN('5UXCR6C0XL9C77256'));


select ls.vin, ls.exterior, ls.interior, pf.*
from
(select * 
from table(ADU_VIN.DECODE.PARSE_AND_ENHANCE_VIN('5J8YD4H86LL013641'))
) pf
join stock.unsold.lotstock ls
where pf.vin = ls.vin;
;



select $my_vin;

select ls.vin, pf.manuf_name, pf.vehicle_type
        , pf.make_name, pf.plant_name, pf.model_year
        , pf.desc1, pf.desc2, pf.desc3, pf.desc4, pf.desc5
        , pf.engine, pf.drive_type, pf.transmission, pf.mpg
from stock.unsold.lotstock ls
join 
    (   select 
          vin, manuf_name, vehicle_type
        , make_name, plant_name, model_year
        , desc1, desc2, desc3, desc4, desc5
        , engine, drive_type, transmission, mpg
        from table(ADU_VIN.DECODE.PARSE_AND_ENHANCE_VIN($my_vin))
    ) pf
on pf.vin = ls.vin;


set my_vin = 'SADCJ2FX2LA651904';

update stock.unsold.lotstock t
set manuf_name = s.manuf_name
, vehicle_type = s.vehicle_type
, make_name = s.make_name
, plant_name = s.plant_name
, model_year = s.model_year
, desc1 = s.desc1
, desc2 = s.desc2
, desc3 = s.desc3
, desc4 = s.desc4
, desc5 = s.desc5
, engine = s.engine
, drive_type = s.drive_type
, transmission = s.transmission
, mpg = s.mpg
from 
(
    select ls.vin, pf.manuf_name, pf.vehicle_type
        , pf.make_name, pf.plant_name, pf.model_year
        , pf.desc1, pf.desc2, pf.desc3, pf.desc4, pf.desc5
        , pf.engine, pf.drive_type, pf.transmission, pf.mpg
    from stock.unsold.lotstock ls
    join 
    (   select 
          vin, manuf_name, vehicle_type
        , make_name, plant_name, model_year
        , desc1, desc2, desc3, desc4, desc5
        , engine, drive_type, transmission, mpg
        from table(ADU_VIN.DECODE.PARSE_AND_ENHANCE_VIN($my_vin))
    ) pf
    on pf.vin = ls.vin
) s
where t.vin = s.vin;


select *
from stock.unsold.lotstock;


set row_count = (select count(*) 
                from stock.unsold.lotstock
                where manuf_name is null);

select $row_count;

-- Complex SQL to update a table with extra data from the VIN parsing function
-- each_row = iterator from each cursor loop
DECLARE
    update_stmt varchar(2000);
    res RESULTSET;
    cur CURSOR FOR select vin from stock.unsold.lotstock where manuf_name is null;
BEGIN
    OPEN cur;
    FOR each_row IN cur DO
        update_stmt := 'update stock.unsold.lotstock t '||
            'set manuf_name = s.manuf_name ' ||
            ', vehicle_type = s.vehicle_type ' ||
            ', make_name = s.make_name ' ||
            ', plant_name = s.plant_name ' ||
            ', model_year = s.model_year ' ||
            ', desc1 = s.desc1 ' ||
            ', desc2 = s.desc2 ' ||
            ', desc3 = s.desc3 ' ||
            ', desc4 = s.desc4 ' ||
            ', desc5 = s.desc5 ' ||
            ', engine = s.engine ' ||
            ', drive_type = s.drive_type ' ||
            ', transmission = s.transmission ' ||
            ', mpg = s.mpg ' ||
            'from ' ||
            '(       select ls.vin, pf.manuf_name, pf.vehicle_type ' ||
                    ', pf.make_name, pf.plant_name, pf.model_year ' ||
                    ', pf.desc1, pf.desc2, pf.desc3, pf.desc4, pf.desc5 ' ||
                    ', pf.engine, pf.drive_type, pf.transmission, pf.mpg ' ||
                'from stock.unsold.lotstock ls ' ||
                'join ' ||
                '(   select' || 
                '     vin, manuf_name, vehicle_type' ||
                '    , make_name, plant_name, model_year ' ||
                '    , desc1, desc2, desc3, desc4, desc5 ' ||
                '    , engine, drive_type, transmission, mpg ' ||
                '    from table(ADU_VIN.DECODE.PARSE_AND_ENHANCE_VIN(\'' ||
                  each_row.vin || '\')) ' ||
                ') pf ' ||
                'on pf.vin = ls.vin ' ||
            ') s ' ||
            'where t.vin = s.vin;';
        res := (EXECUTE IMMEDIATE :update_stmt);
    END FOR;
    CLOSE cur;   
END;
