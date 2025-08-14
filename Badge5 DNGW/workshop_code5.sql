ALTER USER liam1 SET DEFAULT_ROLE = 'SYSADMIN';

USE ROLE SYSADMIN;

CREATE DATABASE IF NOT EXISTS AGS_GAME_AUDIENCE;

USE DATABASE AGS_GAME_AUDIENCE;

DROP SCHEMA IF EXISTS PUBLIC;

CREATE SCHEMA IF NOT EXISTS RAW;

USE SCHEMA RAW;


CREATE OR REPLACE TABLE game_logs(
    raw_log VARIANT
);


CREATE OR REPLACE STAGE uni_kishore
    URL = 's3://uni-kishore'
    DIRECTORY = (ENABLE = TRUE);


LIST @uni_kishore/kickoff;


CREATE OR REPLACE FILE FORMAT FF_JSON_LOGS
    TYPE = 'JSON'
    STRIP_OUTER_ARRAY = TRUE;


SELECT $1
FROM @uni_kishore/kickoff
(file_format => ff_json_logs);

COPY INTO ags_game_audience.raw.game_logs
FROM @uni_kishore/kickoff
file_format = (format_name = ff_json_logs);

-- If more than one file exists in the stage, COPY INTO will load all files unless a specified name / pattern is provided

CREATE OR REPLACE VIEW LOGS 
AS
SELECT 
raw_log:ip_address::string as ip_address,
raw_log:user_event::VARCHAR(20) as user_event,
raw_log:user_login::VARCHAR(100) as user_login,
raw_log:datetime_iso8601::timestamp_ntz as datetime_iso8601,
raw_log
FROM game_logs
WHERE ip_address is not null;


-- GMT Greenwich Mean Time typical standard, with other timezones referenced to it
-- UTC is less UK-centric, but GMT-0 = UTC-0 = Zulu time
-- Z = Zulu Timezone
-- NTZ = No Timezone
-- LTZ = Local Timezone
-- Can change the timezone of each WORKSHEET independetly (session timezone)
-- https://data.iana.org/time-zones/tzdb-2021a/zone1970.tab timezone list used in snowflake

SELECT current_timestamp() as timestamp_account_timezone;


show parameters like 'timezone';
alter session set timezone = 'UTC';
select current_timestamp();
alter session set timezone = 'Pacific/Funafuti';
select current_timestamp();
alter session set timezone = 'Asia/Shanghai';
select current_timestamp();
alter session set timezone = 'America/Los_Angeles';


SELECT $1 
FROM @uni_kishore/updated_feed
(file_format => ff_json_logs);


COPY INTO ags_game_audience.raw.game_logs
FROM @uni_kishore/updated_feed
file_format = (format_name = ff_json_logs);

SELECT *
FROM ags_game_audience.raw.logs
where lower(user_login) like '%prajina%' or lower(user_login) like '%kishore%';


-- IP = '100.41.16.160'

USE ROLE SYSADMIN;

select parse_ip('100.41.16.160','inet');


CREATE OR REPLACE SCHEMA ENHANCED;

USE SCHEMA ENHANCED;

SELECT *
FROM ipinfo_geoloc.demo.location 
WHERE parse_ip('100.41.16.160' , 'inet'):ipv4 BETWEEN start_ip_int AND end_ip_int;

select logs.*
       , loc.city
       , loc.region
       , loc.country
       , loc.timezone
from AGS_GAME_AUDIENCE.RAW.LOGS logs
join IPINFO_GEOLOC.demo.location loc
where parse_ip(logs.ip_address, 'inet'):ipv4 
BETWEEN start_ip_int AND end_ip_int;


-- Shared functions TO_JOIN_KEY  & TO_INT available.
-- TO_JOIN_KEY reduces IP down to an integer for joining with similar IP addresses
-- TO_INT convert IP Address t integers so we dont compare as strings.


USE SCHEMA RAW;

create table ags_game_audience.raw.time_of_day_lu
(  hour number
   ,tod_name varchar(25)
);

--insert statement to add all 24 rows to the table
-- mapping table to map hour to a pre-defined time of day
insert into time_of_day_lu
values
(6,'Early morning'),
(7,'Early morning'),
(8,'Early morning'),
(9,'Mid-morning'),
(10,'Mid-morning'),
(11,'Late morning'),
(12,'Late morning'),
(13,'Early afternoon'),
(14,'Early afternoon'),
(15,'Mid-afternoon'),
(16,'Mid-afternoon'),
(17,'Late afternoon'),
(18,'Late afternoon'),
(19,'Early evening'),
(20,'Early evening'),
(21,'Late evening'),
(22,'Late evening'),
(23,'Late evening'),
(0,'Late at night'),
(1,'Late at night'),
(2,'Late at night'),
(3,'Toward morning'),
(4,'Toward morning'),
(5,'Toward morning');

select tod_name, listagg(hour,',') 
from time_of_day_lu
group by tod_name;


CREATE OR REPLACE TABLE ags_game_audience.enhanced.logs_enhanced 
AS
SELECT logs.ip_address
, logs.user_login as gamer_name
, logs.user_event as game_event_name
, logs.datetime_iso8601 as game_event_utc
, city
, region
, country
, timezone as gamer_ltz_name
, convert_timezone('UTC' , timezone , logs.datetime_iso8601) as game_event_ltz
, dayname(game_event_ltz) as dow_name
, tod_name
from AGS_GAME_AUDIENCE.RAW.LOGS logs
JOIN IPINFO_GEOLOC.demo.location loc 
ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) 
BETWEEN start_ip_int AND end_ip_int
JOIN ags_game_audience.raw.time_of_day_lu tod
    ON HOUR(game_event_ltz) = tod.hour;

select *
from ags_game_audience.enhanced.logs_enhanced ;


-- Snowflake provides zero-copy-cloning, data isnt modified or copied, but a clone of the database / schema object is made and is independent
-- Here we are cloning a table


CREATE TABLE ags_game_audience.enhanced.logs_enhanced_bu
CLONE ags_game_audience.enhanced.logs_enhanced;


-- Source = RAW.LOGS
-- Target = ENAHCNED.LOGS_ENHANCED



MERGE INTO ENHANCED.LOGS_ENHANCED t 
USING  (
        SELECT logs.ip_address
        , logs.user_login as gamer_name
        , logs.user_event as game_event_name
        , logs.datetime_iso8601 as game_event_utc
        , city
        , region
        , country
        , timezone as gamer_ltz_name
        , convert_timezone('UTC' , timezone , logs.datetime_iso8601) as game_event_ltz
        , dayname(game_event_ltz) as dow_name
        , tod_name
        from AGS_GAME_AUDIENCE.RAW.LOGS logs
        JOIN IPINFO_GEOLOC.demo.location loc 
        ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
        AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) 
        BETWEEN start_ip_int AND end_ip_int
        JOIN ags_game_audience.raw.time_of_day_lu tod
            ON HOUR(game_event_ltz) = tod.hour;
) s 
ON s.gamer_name = t.gamer_name
AND s.game_event_utc = t.game_event_utc
AND s.game_event_name = t.game_event_name
-- WHEN MATCHED THEN
-- UPDATE SET ip_address = 'Hey I updated matching rows';
WHEN NOT MATCHED THEN
INSERT (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME)
VALUES(IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME);

-- TRUNCATE TABLE AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;

CREATE OR REPLACE TASK load_logs_enhanced
    WAREHOUSE = 'COMPUTE_WH'
    schedule = '5 minutes'
    AS
        MERGE INTO ENHANCED.LOGS_ENHANCED t 
        USING  (
                SELECT logs.ip_address
                , logs.user_login as gamer_name
                , logs.user_event as game_event_name
                , logs.datetime_iso8601 as game_event_utc
                , city
                , region
                , country
                , timezone as gamer_ltz_name
                , convert_timezone('UTC' , timezone , logs.datetime_iso8601) as game_event_ltz
                , dayname(game_event_ltz) as dow_name
                , tod_name
                from AGS_GAME_AUDIENCE.RAW.LOGS logs
                JOIN IPINFO_GEOLOC.demo.location loc 
                ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
                AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) 
                BETWEEN start_ip_int AND end_ip_int
                JOIN ags_game_audience.raw.time_of_day_lu tod
                    ON HOUR(game_event_ltz) = tod.hour
        ) s 
        ON s.gamer_name = t.gamer_name
        AND s.game_event_utc = t.game_event_utc
        AND s.game_event_name = t.game_event_name
        -- WHEN MATCHED THEN
        -- UPDATE SET ip_address = 'Hey I updated matching rows';
        WHEN NOT MATCHED THEN
        INSERT (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME)
        VALUES(IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME)
        ;

use role accountadmin;
--You have to run this grant or you won't be able to test your tasks while in SYSADMIN role
--this is true even if SYSADMIN owns the task!!

show grants to role sysadmin;

grant execute task on account to role SYSADMIN;

use role sysadmin; 

--Now you should be able to run the task, even if your role is set to SYSADMIN
execute task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;

--the SHOW command might come in handy to look at the task 
show tasks in account;

--you can also look at any task more in depth using DESCRIBE
describe task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;

select count(*)
from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;

--Run the task to load more rows
execute task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;

--check to see how many rows were added (if any! HINT: Probably NONE!)
select count(*)
from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;

INSERT INTO ags_game_audience.raw.game_logs 
select PARSE_JSON('{"datetime_iso8601":"2025-01-01 00:00:00.000", "ip_address":"196.197.196.255", "user_event":"fake event", "user_login":"fake user"}');

EXECUTE TASK AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;

--Check to see if any rows were added 
select * from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED;

--When you are confident your merge is working, you can delete the raw records 
delete from ags_game_audience.raw.game_logs where raw_log like '%fake user%';

--You should also delete the fake rows from the enhanced table
delete from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED
where gamer_name = 'fake user';


-- Pipeline is a set of steps that move & transform data from one place to another in a repeatd way

USE ROLE SYSADMIN;

CREATE OR REPLACE STAGE uni_kishore_pipeline
    URL ='s3://uni-kishore-pipeline'
    DIRECTORY = (ENABLE = TRUE);
    
DESCRIBE STAGE uni_kishore_pipeline;
    
LIST @uni_kishore_pipeline;

CREATE OR REPLACE TABLE pl_game_logs (
    raw_log VARIANT
);

COPY INTO ags_game_audience.raw.pl_game_logs
FROM @uni_kishore_pipeline
file_format = (format_name = ff_json_logs);

SELECT * FROM pl_game_logs;

-- Snowflake can detect which files have been loaded already based on table metadata
-- FORCE = TRUE to ignore metadata and copy directly
--  USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE : sets the warehouse to be snowflake provided serverless compute

CREATE OR REPLACE TASK get_new_files
    -- WAREHOUSE = 'COMPUTE_WH'
    USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
    SCHEDULE = '5 Minutes'
    AS
        COPY INTO ags_game_audience.raw.pl_game_logs
        FROM @uni_kishore_pipeline
        file_format = (format_name = ff_json_logs);

EXECUTE TASK get_new_files;


CREATE OR REPLACE VIEW pl_logs 
AS
SELECT 
raw_log:ip_address::string as ip_address,
raw_log:user_event::VARCHAR(20) as user_event,
raw_log:user_login::VARCHAR(100) as user_login,
raw_log:datetime_iso8601::timestamp_ntz as datetime_iso8601,
raw_log
FROM pl_game_logs
WHERE raw_log:agent::text is null;

-- After key word sets up a dependency between success of first task and its child tasks
CREATE OR REPLACE TASK pl_load_logs_enhanced
    WAREHOUSE = 'COMPUTE_WH'
    -- USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
    schedule = '5 minutes'
    -- AFTER AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES
    AS
        MERGE INTO ENHANCED.LOGS_ENHANCED t 
        USING  (
                SELECT logs.ip_address
                , logs.user_login as gamer_name
                , logs.user_event as game_event_name
                , logs.datetime_iso8601 as game_event_utc
                , city
                , region
                , country
                , timezone as gamer_ltz_name
                , convert_timezone('UTC' , timezone , logs.datetime_iso8601) as game_event_ltz
                , dayname(game_event_ltz) as dow_name
                , tod_name
                from AGS_GAME_AUDIENCE.RAW.pl_logs logs
                JOIN IPINFO_GEOLOC.demo.location loc 
                ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
                AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) 
                BETWEEN start_ip_int AND end_ip_int
                JOIN ags_game_audience.raw.time_of_day_lu tod
                    ON HOUR(game_event_ltz) = tod.hour
        ) s 
        ON s.gamer_name = t.gamer_name
        AND s.game_event_utc = t.game_event_utc
        AND s.game_event_name = t.game_event_name
        -- WHEN MATCHED THEN
        -- UPDATE SET ip_address = 'Hey I updated matching rows';
        WHEN NOT MATCHED THEN
        INSERT (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME)
        VALUES(IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME)
        ;

EXECUTE TASK AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED;


SELECT * FROM ags_game_audience.enhanced.logs_enhanced;

-- Resource monitor for shceduled things to control costs
-- Can only have ONE account resource monitor at any one time
-- Can have multiple warehouse resource monitors, each warehouse can only be assigned to one resource monitor,
-- Multiple warehouses can be assigned to the same resource monitor

--Turning on a task is done with a RESUME command
alter task AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES resume;
alter task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED resume;

--Turning OFF a task is done with a SUSPEND command
alter task AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES suspend;
alter task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED suspend;


LIST @uni_kishore_pipeline;

SELECT * FROM pl_game_logs;

SELECT * FROM pl_logs;

SELECT * FROM ags_game_audience.enhanced.logs_enhanced;

-- Can use serverless warehouse (Snowflake managed) for frequent small tasks, avoid keepin
-- warehouse active all the time (dependent on suspend policy)

CREATE OR REPLACE TASK pl_load_logs_enhanced
    USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
    schedule = '5 minutes'


--Grant Serverless Task Management to SYSADMIN
use role accountadmin;
grant EXECUTE MANAGED TASK on account to SYSADMIN;

--switch back to sysadmin
use role sysadmin;

-- Changes to task to create task dependency and use serverless compute
-- USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
-- AFTER AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES

CREATE OR REPLACE TASK pl_load_logs_enhanced
    USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
    AFTER AGS_GAME_AUDIENCE.RAW.GET_NEW_FILES

-- With dependent tasks, need to resume the DEPENDENT task BEFORE the TRIGGERING task


 SELECT 
    METADATA$FILENAME as log_file_name --new metadata column
  , METADATA$FILE_ROW_NUMBER as log_file_row_id --new metadata column
  , current_timestamp(0) as load_ltz --new local time of load
  , get($1,'datetime_iso8601')::timestamp_ntz as DATETIME_ISO8601
  , get($1,'user_event')::text as USER_EVENT
  , get($1,'user_login')::text as USER_LOGIN
  , get($1,'ip_address')::text as IP_ADDRESS    
  FROM @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
  (file_format => 'ff_json_logs');


  
-- CTAS make VARCHAR COLUMNS the max size, need to tweak it after 

-- CREATE OR REPLACE TABLE ed_pipeline_logs 
-- AS
 SELECT 
    METADATA$FILENAME as log_file_name --new metadata column
  , METADATA$FILE_ROW_NUMBER as log_file_row_id --new metadata column
  , current_timestamp(0) as load_ltz --new local time of load
  , get($1,'datetime_iso8601')::timestamp_ntz as DATETIME_ISO8601
  , get($1,'user_event')::text as USER_EVENT
  , get($1,'user_login')::text as USER_LOGIN
  , get($1,'ip_address')::text as IP_ADDRESS    
  FROM @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
  (file_format => 'ff_json_logs');

create or replace TABLE AGS_GAME_AUDIENCE.RAW.ED_PIPELINE_LOGS (
	LOG_FILE_NAME VARCHAR(100),
	LOG_FILE_ROW_ID NUMBER(18,0),
	LOAD_LTZ TIMESTAMP_LTZ(0),
	DATETIME_ISO8601 TIMESTAMP_NTZ(9),
	USER_EVENT VARCHAR(100),
	USER_LOGIN VARCHAR(100),
	IP_ADDRESS VARCHAR(40)
);


-- Event driven pipeline. Set up required (Access control, authentiation, polcies, message service, queue)
COPY INTO ED_PIPELINE_LOGS
FROM (
    SELECT 
    METADATA$FILENAME as log_file_name 
  , METADATA$FILE_ROW_NUMBER as log_file_row_id 
  , current_timestamp(0) as load_ltz 
  , get($1,'datetime_iso8601')::timestamp_ntz as DATETIME_ISO8601
  , get($1,'user_event')::text as USER_EVENT
  , get($1,'user_login')::text as USER_LOGIN
  , get($1,'ip_address')::text as IP_ADDRESS    
  FROM @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
)
file_format = (format_name = ff_json_logs);
-- Will create an EVENT-driven pipeline rather than a TASK-driven pipeline.


-- Create a Pipe, points to a topic it has subscribed too to monitor files
CREATE OR REPLACE PIPE PIPE_GET_NEW_FILES
auto_ingest=true
aws_sns_topic='arn:aws:sns:us-west-2:321463406630:dngw_topic'
AS 
COPY INTO ED_PIPELINE_LOGS
FROM (
    SELECT 
    METADATA$FILENAME as log_file_name 
  , METADATA$FILE_ROW_NUMBER as log_file_row_id 
  , current_timestamp(0) as load_ltz 
  , get($1,'datetime_iso8601')::timestamp_ntz as DATETIME_ISO8601
  , get($1,'user_event')::text as USER_EVENT
  , get($1,'user_login')::text as USER_LOGIN
  , get($1,'ip_address')::text as IP_ADDRESS    
  FROM @AGS_GAME_AUDIENCE.RAW.UNI_KISHORE_PIPELINE
)
file_format = (format_name = ff_json_logs);


TRUNCATE TABLE ags_game_audience.enhanced.ed_pipeline;


CREATE OR REPLACE TASK load_logs_enhanced
    USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE = 'XSMALL'
    schedule = '5 minutes'
    -- No longer dependent on other task, instead leverages newly create pipe.
    AS
        MERGE INTO ENHANCED.LOGS_ENHANCED t 
        USING  (
                SELECT logs.ip_address
                , logs.user_login as gamer_name
                , logs.user_event as game_event_name
                , logs.datetime_iso8601 as game_event_utc
                , city
                , region
                , country
                , timezone as gamer_ltz_name
                , convert_timezone('UTC' , timezone , logs.datetime_iso8601) as game_event_ltz
                , dayname(game_event_ltz) as dow_name
                , tod_name
                from AGS_GAME_AUDIENCE.RAW.ed_pipeline_logs logs
                JOIN IPINFO_GEOLOC.demo.location loc 
                ON IPINFO_GEOLOC.public.TO_JOIN_KEY(logs.ip_address) = loc.join_key
                AND IPINFO_GEOLOC.public.TO_INT(logs.ip_address) 
                BETWEEN start_ip_int AND end_ip_int
                JOIN ags_game_audience.raw.time_of_day_lu tod
                    ON HOUR(game_event_ltz) = tod.hour
        ) s 
        ON s.gamer_name = t.gamer_name
        AND s.game_event_utc = t.game_event_utc
        AND s.game_event_name = t.game_event_name
        -- WHEN MATCHED THEN
        -- UPDATE SET ip_address = 'Hey I updated matching rows';
        WHEN NOT MATCHED THEN
        INSERT (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME)
        VALUES(IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME, GAME_EVENT_UTC, CITY, REGION, COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ, DOW_NAME, TOD_NAME)
        ;

SELECT * FROM ed_pipeline_logs;

SELECT * FROM ags_game_audience.enhanced.logs_enhanced;

alter task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED resume;

alter task AGS_GAME_AUDIENCE.RAW.LOAD_LOGS_ENHANCED suspend;

ALTER PIPE ags_game_audience.raw.PIPE_GET_NEW_FILES REFRESH;

-- Get Pipe status and information
select parse_json(SYSTEM$PIPE_STATUS( 'ags_game_audience.raw.PIPE_GET_NEW_FILES' ));


-- Stream tracks changes to a table, useful for CDC
-- Good to also have a backup merge option incase records lost (stream discard current CDC info after DML)
create or replace stream ags_game_audience.raw.ed_cdc_stream 
on table AGS_GAME_AUDIENCE.RAW.ED_PIPELINE_LOGS;

--look at the stream you created
show streams;

--check to see if any changes are pending (expect FALSE the first time you run it)
--after the Snowpipe loads a new file, expect to see TRUE
select system$stream_has_data('ed_cdc_stream');


select * 
from ags_game_audience.raw.ed_cdc_stream; 

--check to see if any changes are pending
select system$stream_has_data('ed_cdc_stream');

--if your stream remains empty for more than 10 minutes, make sure your PIPE is running
select SYSTEM$PIPE_STATUS('PIPE_GET_NEW_FILES');

--if you need to pause or unpause your pipe
--alter pipe PIPE_GET_NEW_FILES set pipe_execution_paused = true;
--alter pipe PIPE_GET_NEW_FILES set pipe_execution_paused = false;

--process the stream by using the rows in a merge 
-- Will only process after 5 minutes AND if stream has data
create or replace task AGS_GAME_AUDIENCE.RAW.CDC_LOAD_LOGS_ENHANCED
	USER_TASK_MANAGED_INITIAL_WAREHOUSE_SIZE='XSMALL'
	SCHEDULE = '5 minutes'
    WHEN system$stream_has_data('ed_cdc_stream')
	as 
MERGE INTO AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED e
USING (
        SELECT cdc.ip_address 
        , cdc.user_login as GAMER_NAME
        , cdc.user_event as GAME_EVENT_NAME
        , cdc.datetime_iso8601 as GAME_EVENT_UTC
        , city
        , region
        , country
        , timezone as GAMER_LTZ_NAME
        , CONVERT_TIMEZONE( 'UTC',timezone,cdc.datetime_iso8601) as game_event_ltz
        , DAYNAME(game_event_ltz) as DOW_NAME
        , TOD_NAME
        from ags_game_audience.raw.ed_cdc_stream cdc
        JOIN ipinfo_geoloc.demo.location loc 
        ON ipinfo_geoloc.public.TO_JOIN_KEY(cdc.ip_address) = loc.join_key
        AND ipinfo_geoloc.public.TO_INT(cdc.ip_address) 
        BETWEEN start_ip_int AND end_ip_int
        JOIN AGS_GAME_AUDIENCE.RAW.TIME_OF_DAY_LU tod
        ON HOUR(game_event_ltz) = tod.hour
      ) r
ON r.GAMER_NAME = e.GAMER_NAME
AND r.GAME_EVENT_UTC = e.GAME_EVENT_UTC
AND r.GAME_EVENT_NAME = e.GAME_EVENT_NAME 
WHEN NOT MATCHED THEN 
INSERT (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME
        , GAME_EVENT_UTC, CITY, REGION
        , COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ
        , DOW_NAME, TOD_NAME)
        VALUES
        (IP_ADDRESS, GAMER_NAME, GAME_EVENT_NAME
        , GAME_EVENT_UTC, CITY, REGION
        , COUNTRY, GAMER_LTZ_NAME, GAME_EVENT_LTZ
        , DOW_NAME, TOD_NAME);
        
--Resume the task so it is running
alter task AGS_GAME_AUDIENCE.RAW.CDC_LOAD_LOGS_ENHANCED resume;
alter task AGS_GAME_AUDIENCE.RAW.CDC_LOAD_LOGS_ENHANCED suspend;

--Did all the rows from the stream disappear? 
select * 
from ags_game_audience.raw.ed_cdc_stream; 

alter pipe PIPE_GET_NEW_FILES set pipe_execution_paused = true;

USE ROLE SYSADMIN;

CREATE SCHEMA IF NOT EXISTS CURATED;

select GAMER_NAME
      , listagg(GAME_EVENT_LTZ,' / ') as login_and_logout
from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED 
group by gamer_name;


select GAMER_NAME
       ,game_event_ltz as login 
       ,lead(game_event_ltz) 
                OVER (
                    partition by GAMER_NAME 
                    order by GAME_EVENT_LTZ
                ) as logout
       ,coalesce(datediff('mi', login, logout),0) as game_session_length
from AGS_GAME_AUDIENCE.ENHANCED.LOGS_ENHANCED
order by game_session_length desc; 