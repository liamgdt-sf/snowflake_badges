USE ROLE SYSADMIN;

CREATE DATABASE IF NOT EXISTS SMOOTHIES;

USE DATABASE SMOOTHIES;


-- Create a Streamlit App from [Projects] dropdown.
-- Cannot easily change ownership of Streamlit App AFTER creation
-- Snowflake creates a simple SiS App, and a corresponding Stage with a guid-name. Sis files stored here.
        -- enviornment.yml
        -- streamlit_app.py


CREATE OR REPLACE TABLE SMOOTHIES.PUBLIC.FRUIT_OPTIONS (
  FRUIT_ID INTEGER , 
  FRUIT_NAME VARCHAR(25) 
);

CREATE OR REPLACE FILE FORMAT SMOOTHIES.PUBLIC.two_headerrow_pct_delim
    TYPE = 'CSV'
    SKIP_HEADER = 2
    FIELD_DELIMITER = '%'
    TRIM_SPACE = TRUE
    ;

-- ALTER FILE FORMAT SMOOTHIES.PUBLIC.PERC_SEP_HEADER_FF RENAME TO SMOOTHIES.PUBLIC.two_headerrow_pct_delim;


DROP STAGE IF EXISTS SMOOTHIES.PUBLIC.mY_uploaded_files;

-- Directory tables useful for snowsight visualisation, and for unstructured data.
CREATE OR REPLACE STAGE SMOOTHIES.PUBLIC.mY_uploaded_files
    ENCRYPTION = (TYPE = 'SNOWFLAKE_FULL')
    DIRECTORY = (ENABLE = TRUE);

-- ALTER stage SMOOTHIES.PUBLIC.mu_uploaded_files RENAME TO SMOOTHIES.PUBLIC.my_uploaded_files;

LIST @SMOOTHIES.PUBLIC.mY_uploaded_files;

SELECT $1, $2, $3, $4, $5
FROM @SMOOTHIES.PUBLIC.my_uploaded_files/fruits_available_for_smoothies.txt
(FILE_FORMAT => SMOOTHIES.PUBLIC.two_headerrow_pct_delim);


COPY INTO SMOOTHIES.PUBLIC.FRUIT_OPTIONS
FROM (SELECT $2 AS FRUIT_ID , $1 AS FRUIT_NAME 
        FROM @SMOOTHIES.PUBLIC.mY_uploaded_files)
FILES = ('fruits_available_for_smoothies.txt')
FILE_FORMAT = (format_name = smoothies.public.two_headerrow_pct_delim)
ON_ERROR = abort_statement
-- validation_mode = return_errors  -- not supported when transformin in Copy statement.
purge =true;
-- purge : forces the stage to remove file from stage once it is loaded.


CREATE OR REPLACE TABLE SMOOTHIES.PUBLIC.ORDERS (
    INGREDIENTS VARCHAR(200)
);

ALTER TABLE SMOOTHIES.PUBLIC.ORDERS ADD COLUMN name_on_order VARCHAR(100);
ALTER TABLE SMOOTHIES.PUBLIC.ORDERS ADD COLUMN order_filled BOOLEAN DEFAULT FALSE;
-- Adds new column to table, existing rows in table have NULL in as value

SELECT * 
FROM SMOOTHIES.PUBLIC.ORDERS;

UPDATE SMOOTHIES.PUBLIC.ORDERS 
SET order_filled = True
WHERE name_on_order is NULL;

-- TRUNCATE TABLE SMOOTHIES.PUBLIC.ORDERS;


CREATE SEQUENCE order_seq
    start = 1
    increment = 2
    ORDER comment = 'Provide a unique id for each smoothie order';

-- Need to Truncate table , can't add unique column to table with existing rows
-- TRUNCATE TABLE SMOOTHIES.PUBLIC.ORDERS;

ALTER TABLE SMOOTHIES.PUBLIC.ORDERS
ADD COLUMN order_uid INTEGER DEFAULT smoothies.public.order_seq.nextval
    CONSTRAINT order_uid UNIQUE ENFORCED;


create or replace table smoothies.public.orders (
       order_uid integer default smoothies.public.order_seq.nextval,
       order_filled boolean default false,
       name_on_order varchar(100),
       ingredients varchar(200),
       constraint order_uid unique (order_uid),
       order_ts timestamp_ltz default current_timestamp()
);

SELECT * 
FROM SMOOTHIES.PUBLIC.ORDERS;


-- Debug 
UPDATE SMOOTHIES.PUBLIC.ORDERS 
SET order_filled = False;

-- By default, snowflake statements / transactions are typically commited automatically
--      Account (global) -> alter account set autocommit = false;
--      User -> alter user <username> set autocommit = false;
--      Session -> alter session set autocommit = false;


USE SCHEMA UTIL_DB.PUBLIC;

CREATE OR REPLACE FUNCTION sum_mystery_bag_vars (var1 number, var2 number , var3 number)
    RETURNS number 
    AS
    'SELECT var1 + var2 + var3';


SELECT sum_mystery_bag_vars(12, 36, 204);



CREATE OR REPLACE FUNCTION neutralize_whining (whining TEXT)
    RETURNS TEXT
    AS
    'SELECT INITCAP(whining)';


SELECT neutralize_whining('wHy ArE yOU lIkE tHIs!');
-- Snowflake comes with lots of built in functions
-- These functions can be used in the definition of the User Defined Function (UDF)


-- Difference between SiS vs SniS (Streamlit in | not in Snowflake)
--      How users connect to your app
--      How you connect your app to Snowflake.

-- With SniS, users can connect more easily, they don't require to log in or have a USER in your Snowflake account.
--      Hosted for free by Snowflake if public.

-- In SiS , connection to Snowflake was implicit, needs to be defined in SniS (outside Snowflake)


ALTER TABLE SMOOTHIES.PUBLIC.FRUIT_OPTIONS ADD COLUMN search_on VARCHAR(30);

UPDATE SMOOTHIES.PUBLIC.FRUIT_OPTIONS
SET search_on = fruit_name;

UPDATE SMOOTHIES.PUBLIC.FRUIT_OPTIONS
SET search_on = 'Apple'
WHERE fruit_name = 'Apples';


SELECT * FROM SMOOTHIES.PUBLIC.FRUIT_OPTIONS;
-- Apples -> Apple
-- Blueberries -> Blueberry
-- Dragon Fruit -> Dragonfruit
-- Elderberries -> Elderberry
-- Raspberries -> Raspberry
-- Strawberries -> Strawberry
-- Ximenia -> Ximenia (Hog Plum)
;

