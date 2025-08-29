USE ROLE SYSADMIN;

CREATE DATABASE IF NOT EXISTS CAMILLAS_DB;

USE DATABASE CAMILLAS_DB;

DROP SCHEMA IF EXISTS PUBLIC;

CREATE SCHEMA IF NOT EXISTS CORTEX_ANALYST;

USE SCHEMA CORTEX_ANALYST;

CREATE OR REPLACE STAGE cortex_analyst_model_stage
    ENCRYPTION = (type = 'SNOWFLAKE_FULL')
    DIRECTORY = (ENABLE = TRUE);


CREATE OR REPLACE WAREHOUSE llm_wh
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 300
    INITIALLY_SUSPENDED = TRUE 
    AUTO_RESUME = TRUE;

-- Create tables to house data to be used by LLM's to query and answer questions

create or replace table camillas_db.cortex_analyst.camillas_teams
( 
    team_id number,
    team_name varchar(50),
    kit_color varchar(20),
    coach varchar(100),
    emoji_symbol varchar(5)
);

insert into camillas_db.cortex_analyst.camillas_teams
values
(1,'Blue Sky Strikers','cerulean','Stormy McLeod', '💙☁️⚡️'),
(2,'Pitch Blazing Bombers','emerald','Kelly Groen','🌱🔥💣' ),
(3,'Solar Flashing Flares','marigold','Ravi Bahsin', '☀️🔥'),
(4,'Terracotta Tirade','terracotta','Clay Skála', '🪴💪');



create or replace table camillas_db.cortex_analyst.match_locations
(
 location_id number, 
 location_name varchar(50)
);

insert into camillas_db.cortex_analyst.match_locations
values 
(1, 'Main Street Park - Pitch 1'),
(2, 'Main Street Park - Pitch 2'),
(3, 'Central Park - North Pitch'),
(4, 'Central Park - South Pitch');


create or replace table camillas_db.cortex_analyst.match_schedule
( 
    home_team_id number,
    away_team_id number,
    location_id number,
    match_datetime timestamp_ntz  
);

insert into camillas_db.cortex_analyst.match_schedule
values
(1,2,1,'2025-06-07 08:00:00'),
(3,4,2,'2025-06-07 08:00:00'),
(2,3,3,'2025-06-07 12:00:00'),
(1,4,4,'2025-06-07 12:00:00'),
(1,3,1,'2025-06-07 16:00:00'),
(2,4,2,'2025-06-07 16:00:00')
;

-- Set up a semantic model of the information to be made available to the model
-- Tables to be included & types of data (Fact, Dimension , Measure) & table description + metadata
-- Columns to be inlcuded from each table and their type & unique / primary keys (for relationships)
-- relationships between tables via primary keys

-- Prompt : 'Which team does Kelly Groen coach?'

-- When creating a semantic model, a YAML file is created in the stage (directory stage)
-- The YAML file is a code version describing the semantic model



USE DATABASE camillas_db;

CREATE SCHEMA IF NOT EXISTS forecasting;

USE SCHEMA forecasting;

CREATE OR REPLACE WAREHOUSE ml_wh
    WAREHOUSE_SIZE = 'XSMALL'
    AUTO_SUSPEND = 300
    INITIALLY_SUSPENDED = TRUE 
    AUTO_RESUME = TRUE;

create or replace table camillas_db.forecasting.practice_stats (
	practice_date timestamp_ntz,
	goals_scored number,
	goals_attempted number
);


SELECT * FROM camillas_db.forecasting.practice_stats;

-- As with any ML, need to create TRAIN & TEST data

create or replace view camillas_db.forecasting.train_model_practice_data(
	  practice_date,
	  goals_attempted,
	  goals_scored
) as
  select 
    practice_date, 
    goals_attempted,
    goals_scored
  from camillas_db.forecasting.practice_stats
  where practice_date < '2025-07-01';


-- make a view that uses data from july forward for validating the 

-- Creating a forecast model
-- Select training data :  (target column, timestamp column , series identifier + any additional features)
-- Select test data : (timestamp column, confidence interval)
-- Returns a SQL worksheet with the DDL for the forecasting model  = forecasting_cortex_script.sql

create or replace view camillas_db.forecasting.validate_model_practice_data(
	   practice_date,
	   goals_attempted,
	   goals_scored
) as
  select 
    practice_date, 
    goals_attempted,
    goals_scored
  from camillas_db.forecasting.practice_stats
  where practice_date >= '2025-07-01';



  create or replace view camillas_db.forecasting.train_2_model_practice_data(
	practice_date,
	day_of_week,
	goals_attempted,
	goals_scored
) as
select 
practice_date,
dayname(practice_date) as day_of_week,
goals_attempted,
goals_scored
from camillas_db.forecasting.practice_stats
where practice_date < '2025-07-01';


create or replace view camillas_db.forecasting.validate_2_model_practice_data(
	practice_date,
	day_of_week,
	goals_attempted,
	goals_scored
) as
select 
practice_date,
dayname(practice_date) as day_of_week,
goals_attempted,
goals_scored
from camillas_db.forecasting.practice_stats
where practice_date >= '2025-07-01';


select practice_date, goals_scored as actual, null as forecast_1, NULL as forecast_2
    from train_2_model_practice_data
UNION ALL
select practice_date, goals_scored as validation_actual, null as forecast_1, NULL as forecast_2
    from validate_2_model_practice_data
UNION ALL    
select ts as practice_date, NULL as actual, null as forecast_1, forecast as forecast_2
    from second_goals_forecast;


-- ###############################################
-- Classification

-- Training data table
-- test data table (unclassified) 
-- columns to classify
-- Creates a SQL worksheet with the necessary SQL (classification_cortex_script.sql)

USE ROLE SYSADMIN;

CREATE SCHEMA IF NOT EXISTS classification;

USE SCHEMA classification;

create or replace table camillas_db.classification.train_player_position (
	player_id number(38,0),
	position_code varchar(1),
	game number(38,0),
	minutes_played number(38,0),
	goals number(38,0),
	assists number(38,0),
	shots number(38,0),
	passes number(38,0),
	sprint_distance number(38,0),
	saves number(38,0),
	dribbles number(38,0),
	blocks number(38,0),
	claims number(38,0)
);

CREATE OR REPLACE FILE FORMAT ff_comma_header
    TYPE = CSV
    SKIP_HEADER = 1
    RECORD_DELIMITER = '\n';


SELECT $1 , $2 , $3 , $4 , $5 
FROM @CAMILLAS_DB.CORTEX_ANALYST.CORTEX_ANALYST_MODEL_STAGE/train_player_positions.csv
(file_format => ff_comma_header);

COPY INTO camillas_db.classification.train_player_position 
FROM @CAMILLAS_DB.CORTEX_ANALYST.CORTEX_ANALYST_MODEL_STAGE/train_player_positions.csv
file_format =(format_name = ff_comma_header);

select * from train_player_position;


create or replace table camillas_db.classification.unclassified_player_positions (
	player_id number(38,0),
	game_id number(38,0),
	mins_played number(38,0),
	goals_made number(38,0),
	assists number(38,0),
	shots number(38,0),
	passes number(38,0),
	sprint_distance number(38,0),
	saves number(38,0),
	dribbles number(38,0),
	blocks number(38,0),
	claims number(38,0)
);


SELECT $1 , $2 , $3 , $4 , $5 
FROM @CAMILLAS_DB.CORTEX_ANALYST.CORTEX_ANALYST_MODEL_STAGE/unclassified_player_data.csv
(file_format => ff_comma_header);

COPY INTO unclassified_player_positions
FROM @CAMILLAS_DB.CORTEX_ANALYST.CORTEX_ANALYST_MODEL_STAGE/unclassified_player_data.csv
file_format =(format_name = ff_comma_header);

SELECT * FROM unclassified_player_positions;