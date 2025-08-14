CREATE DATABASE IF NOT EXISTS GARDEN_PLANTS;

USE DATABASE GARDEN_PLANTS;

DROP SCHEMA IF EXISTS PUBLIC;

CREATE SCHEMA IF NOT EXISTS VEGGIES;
CREATE SCHEMA IF NOT EXISTS FRUITS;
CREATE SCHEMA IF NOT EXISTS FLOWERS;

SHOW DATABASES;
SHOW SCHEMAS;

-- 

USE SCHEMA VEGGIES;

CREATE OR REPLACE TABLE ROOT_DEPTH(
    ROOT_DEPTH_ID NUMBER(1),
    ROOT_DEPTH_CODE TEXT(1),
    ROOT_DEPTH_NAME TEXT(7),
    UNIT_OF_MEASURE TEXT(2),
    RANGE_MIN NUMBER(2),
    RANGE_MAX NUMBER(2)
);

-- ALTER TABLE GARDEN_PLANTS.FLOWERS.ROOT_DEPTH RENAME TO GARDEN_PLANTS.VEGGIES.ROOT_DEPTH

INSERT INTO ROOT_DEPTH 
VALUES 
(1 , 'S' , 'Shallow' , 'cm' , 30 , 45);

INSERT INTO ROOT_DEPTH 
VALUES 
(2 , 'M' , 'Medium' , 'cm' , 45 , 60),
(3 , 'D' , 'Deep' , 'cm' , 60 , 90);


CREATE TABLE GARDEN_PLANTS.VEGGIES.VEGETABLE_DETAILS (
    PLANT_NAME VARCHAR(25) ,
    ROOT_DEPTH_CODE VARCHAR(1)
);


DELETE FROM VEGETABLE_DETAILS
WHERE plant_name = 'Spinach' AND root_depth_code = 'D';

CREATE OR REPLACE TABLE GARDEN_PLANTS.FLOWERS.FLOWER_DETAILS (
    PLANT_NAME VARCHAR(25) ,
    ROOT_DEPTH_CODE VARCHAR(1)
);

CREATE OR REPLACE TABLE GARDEN_PLANTS.FRUITS.FRUIT_DETAILS (
    PLANT_NAME VARCHAR(25) ,
    ROOT_DEPTH_CODE VARCHAR(1)
);



-- Stages are windows into a file system, either internal( Table, user, named) or external (GCP, Azure, AWS)
-- Load files into internal stages using snowsight or SnowSQL CLI (PUT)
-- Load files into external stages using cloud resource (IAM , policies , credentials) e.g storage integration / external access integration
CREATE OR REPLACE STAGE UTIL_DB.PUBLIC.my_internal_stage
    COMMENT = 'a place to hold files before loading them'
    ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE');


CREATE OR REPLACE TABLE GARDEN_PLANTS.VEGGIES.VEGETABLE_DETAILS_SOIL_TYPE (
    PLANT_NAME VARCHAR(25) ,
    SOIL_TYPE NUMBER(1,0)
);

DROP FILE FORMAT PIPECOLSEP_ONEHEADROW;

-- File format are templates for common formats, can create as many and customise as needed
CREATE OR REPLACE FILE FORMAT GARDEN_PLANTS.VEGGIES.PIPECOLSEP_ONEHEADROW
    TYPE = 'CSV'
    FIELD_DELIMITER = '|'
    SKIP_HEADER = 1;

-- COPY data from stage into a table
-- Can also COPY data from table into a stage, or from one stage to another.
COPY INTO VEGETABLE_DETAILS_SOIL_TYPE
FROM @util_db.public.my_internal_stage
FILES = ('VEG_NAME_TO_SOIL_TYPE_PIPE.txt')
FILE_FORMAT = ( format_name = GARDEN_PLANTS.VEGGIES.PIPECOLSEP_ONEHEADROW);


CREATE OR REPLACE FILE FORMAT GARDEN_PLANTS.VEGGIES.COMMASEP_DBLQUOT_ONEHEADROW
    TYPE = 'CSV'
    FIELD_DELIMITER = ','
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"';


CREATE OR REPLACE FILE FORMAT GARDEN_PLANTS.VEGGIES.L9_CHALLENGE_FF
    TYPE = 'CSV'
    FIELD_DELIMITER = '\t'
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"';

--ALTER FILE FORMAT UTIL_DB.PUBLIC.L9_CHALLENGE_FF
--RENAME TO GARDEN_PLANTS.VEGGIES.L9_CHALLENGE_FF;


-- Query data in a stage before loading it into a table
SELECT $1 , $2 , $3
FROM @util_db.public.my_internal_stage/LU_SOIL_TYPE.tsv
(FILE_FORMAT => GARDEN_PLANTS.VEGGIES.L9_CHALLENGE_FF);


CREATE OR REPLACE TABLE LU_SOIL_TYPE (
    SOIL_TYPE_ID NUMBER,
    SOIL_TYPE VARCHAR(15) ,
    SOIL_DESCRIPTION VARCHAR(75)
);


-- Syntax for file format is different between COPY INTO and query directly from stage
COPY INTO GARDEN_PLANTS.VEGGIES.LU_SOIL_TYPE 
FROM @util_db.public.my_internal_stage/LU_SOIL_TYPE.tsv
FILE_FORMAT =( FORMAT_NAME =  GARDEN_PLANTS.VEGGIES.L9_CHALLENGE_FF);

SELECT *
FROM GARDEN_PLANTS.VEGGIES.LU_SOIL_TYPE;

CREATE OR REPLACE TABLE GARDEN_PLANTS.VEGGIES.VEGETABLE_DETAILS_PLANT_HEIGHT (
    PLANT_NAME VARCHAR(50) ,
    UOM VARCHAR(1) ,
    LOW_END_OF_RANGE NUMBER(2) ,
    HIGH_END_OF_RANGE NUMBER(2)
);

SELECT $1 , $2 , $3 , $4
FROM @util_db.public.my_internal_stage/veg_plant_height.csv
(FILE_FORMAT => GARDEN_PLANTS.VEGGIES.COMMASEP_DBLQUOT_ONEHEADROW);

COPY INTO GARDEN_PLANTS.VEGGIES.VEGETABLE_DETAILS_PLANT_HEIGHT
FROM @util_db.public.my_internal_stage/veg_plant_height.csv
FILE_FORMAT = (FORMAT_NAME = GARDEN_PLANTS.VEGGIES.COMMASEP_DBLQUOT_ONEHEADROW);



USE ROLE SYSADMIN;

CREATE DATABASE LIBRARY_CARD_CATALOG
    COMMENT = 'DWW Lession 10';

USE DATABASE LIBRARY_CARD_CATALOG;


CREATE OR REPLACE TABLE LIBRARY_CARD_CATALOG.PUBLIC.BOOK (
    BOOK_UID NUMBER AUTOINCREMENT ,
    TITLE VARCHAR(50) ,
    YEAR_PUBLISHED NUMBER(4)
);

INSERT INTO LIBRARY_CARD_CATALOG.PUBLIC.BOOK (title, year_published)
VALUES 
('Food',2001),
('Food',2006),
('Food',2008),
('Food',2016),
('Food',2015);


CREATE OR REPLACE TABLE LIBRARY_CARD_CATALOG.PUBLIC.AUTHOR (
    AUTHOR_UID NUMBER,
    FIRST_NAME VARCHAR(50) ,
    MIDDLE_NAME VARCHAR(50) , 
    LAST_NAME VARCHAR(50)
);

INSERT INTO LIBRARY_CARD_CATALOG.PUBLIC.AUTHOR 
VALUES 
(1, 'Fiona', '','Macdonald'),
(2, 'Gian','Paulo','Faleschini');


-- Sequence is an increment object that can be used across object unlike AUTOINCREMENT
CREATE OR REPLACE SEQUENCE LIBRARY_CARD_CATALOG.PUBLIC.SEQ_AUTHOR_UID 
    START = 3
    INCREMENT = 1
    ORDER
    COMMENT = 'Use this to fill in AUTHOR_UID';


-- SELECT SEQ_AUTHOR_UID.nextval;

SHOW SEQUENCES;

INSERT INTO LIBRARY_CARD_CATALOG.PUBLIC.AUTHOR
VALUES
(seq_author_uid.nextval, 'Laura', 'K','Egendorf')
,(seq_author_uid.nextval, 'Jan', '','Grover')
,(seq_author_uid.nextval, 'Jennifer', '','Clapp')
,(seq_author_uid.nextval, 'Kathleen', '','Petelinsek');


CREATE OR REPLACE TABLE LIBRARY_CARD_CATALOG.PUBLIC.BOOK_TO_AUTHOR (
    BOOK_UID NUMBER ,
    AUTHOR_UID NUMBER
);

INSERT INTO BOOK_TO_AUTHOR (book_uid , author_uid)
VALUES
(1,1),  // This row links the 2001 book to Fiona Macdonald,
(1,2),  // This row links the 2001 book to Gian Paulo Faleschini,
(2,3),  // Links 2006 book to Laura K Egendorf,
(3,4),  // Links 2008 book to Jan Grover,
(4,5),  // Links 2016 book to Jennifer Clapp
(5,6); // Links 2015 book to Kathleen Petelinsek


SELECT * 
FROM BOOK_TO_AUTHOR ba 
JOIN AUTHOR a 
    ON a.author_uid = ba.author_uid
JOIN BOOK b 
    ON b.book_uid = ba.book_uid;


-- #########################################
-- Semi structured data - DWW Lesson 11


CREATE OR REPLACE TABLE LIBRARY_CARD_CATALOG.PUBLIC.AUTHOR_INGEST_JSON (
    RAW_AUTHOR VARIANT
);

CREATE OR REPLACE FILE FORMAT LIBRARY_CARD_CATALOG.PUBLIC.JSON_FILE_FORMAT
    TYPE = 'JSON'
    COMPRESSION = 'AUTO'
    ENABLE_OCTAL = FALSE
    ALLOW_DUPLICATE = FALSE
    STRIP_OUTER_ARRAY = TRUE
    STRIP_NULL_VALUES = FALSE
    IGNORE_UTF8_ERRORS =  FALSE;


SELECT $1
FROM @util_db.public.my_internal_stage/author_with_header.json
(FILE_FORMAT => LIBRARY_CARD_CATALOG.PUBLIC.JSON_FILE_FORMAT);

COPY INTO LIBRARY_CARD_CATALOG.PUBLIC.AUTHOR_INGEST_JSON
FROM @util_db.public.my_internal_stage/author_with_header.json
FILE_FORMAT = (format_name = LIBRARY_CARD_CATALOG.PUBLIC.JSON_FILE_FORMAT);


-- Extract values from JSON using ':'
-- Type cast values using '::'
SELECT 
raw_author:AUTHOR_UID ,
raw_author:FIRST_NAME::STRING AS FIRST_NAME,
raw_author:MIDDLE_NAME::STRING AS MIDDLE_NAME,
raw_author:LAST_NAME::STRING AS LAST_NAME
FROM AUTHOR_INGEST_JSON;


CREATE OR REPLACE TABLE LIBRARY_CARD_CATALOG.PUBLIC.NESTED_INGEST_JSON (
    raw_nested_book VARIANT
);


SELECT $1
FROM @util_db.public.my_internal_stage/json_book_author_nested.txt
(FILE_FORMAT => LIBRARY_CARD_CATALOG.PUBLIC.JSON_FILE_FORMAT);

COPY INTO LIBRARY_CARD_CATALOG.PUBLIC.NESTED_INGEST_JSON
FROM @util_db.public.my_internal_stage/json_book_author_nested.txt
FILE_FORMAT = (format_name = LIBRARY_CARD_CATALOG.PUBLIC.JSON_FILE_FORMAT);


SELECT 
raw_nested_book:authors , 
raw_nested_book:year_published , 
raw_nested_book:authors[0] ,
raw_nested_book:authors[1] 
FROM NESTED_INGEST_JSON;


-- Flatten 'unroll' nested structures, returning a row for each element unraveled
-- By default, the name of the object from flattening is called 'value'
-- Lateral Flatten
SELECT --raw_nested_book , value
value:first_name::VARCHAR AS first_nm ,
value:last_name::VARCHAR AS last_nm
FROM NESTED_INGEST_JSON
, LATERAL FLATTEN (input => raw_nested_book:authors);


-- Table Flatten
SELECT 
value:first_name::VARCHAR AS first_nm ,
value:last_name::VARCHAR AS last_nm
FROM NESTED_INGEST_JSON
, TABLE(FLATTEN(raw_nested_book:authors));


-- Flattening a table allows each object row to be turned into its own row

CREATE DATABASE IF NOT EXISTS SOCIAL_MEDIA_FLOODGATES;

CREATE OR REPLACE TABLE SOCIAL_MEDIA_FLOODGATES.PUBLIC.TWEET_INGEST (
    RAW_STATUS VARIANT
);

CREATE OR REPLACE FILE FORMAT SOCIAL_MEDIA_FLOODGATES.PUBLIC.TWEET_INGEST_FF
    TYPE = 'JSON'
    COMPRESSION = 'AUTO'
    STRIP_OUTER_ARRAY = TRUE ;

-- List the contents of file in a stage.
LIST @util_db.public.my_internal_stage;

SELECT $1
FROM @util_db.public.my_internal_stage/nutrition_tweets.json
(FILE_FORMAT => SOCIAL_MEDIA_FLOODGATES.PUBLIC.TWEET_INGEST_FF);

COPY INTO SOCIAL_MEDIA_FLOODGATES.PUBLIC.TWEET_INGEST
FROM @util_db.public.my_internal_stage/nutrition_tweets.json
FILE_FORMAT = (format_name = SOCIAL_MEDIA_FLOODGATES.PUBLIC.TWEET_INGEST_FF);


SELECT value
FROM TWEET_INGEST
, LATERAL FLATTEN (input => raw_status:entities:urls);


SELECT
raw_status:user:name::TEXT AS user_name ,
raw_status:id AS tweet_id ,
value:text::VARCHAR AS hashtag_used
FROM TWEET_INGEST
, LATERAL FLATTEN (input => raw_status:entities:hashtags);


CREATE OR REPLACE VIEW SOCIAL_MEDIA_FLOODGATES.PUBLIC.URLS_NORMALIZED 
AS
(SELECT
raw_status:user:name::TEXT AS user_name ,
raw_status:id AS tweet_id ,
value:display_url::VARCHAR AS url_used
FROM TWEET_INGEST
, LATERAL FLATTEN (input => raw_status:entities:hashtags)
);


CREATE OR REPLACE VIEW SOCIAL_MEDIA_FLOODGATES.PUBLIC.HASHTAGS_NORMALIZED 
AS
(SELECT
raw_status:user:name::TEXT AS user_name ,
raw_status:id AS tweet_id ,
value:text::VARCHAR AS hashtag_used
FROM TWEET_INGEST
, LATERAL FLATTEN (input => raw_status:entities:hashtags)
);

SELECT * 
FROM HAShTAGS_NORMALIZED;