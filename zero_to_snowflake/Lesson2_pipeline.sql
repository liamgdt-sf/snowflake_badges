ALTER SESSION SET query_tag = '{"origin":"sf_sit-is","name":"tb_zts","version":{"major":1, "minor":1},"attributes":{"is_quickstart":1, "source":"tastybytes", "vignette": "data_pipeline"}}';

/*
    We will assume the role of a TastyBytes data engineer with the intention of creating a data pipeline with raw menu data,
    so let's set our context appropriately.
*/
USE DATABASE tb_101;
USE ROLE tb_data_engineer;
USE WAREHOUSE tb_de_wh;

-- ####### 1.  Ingestion from external stage ##################
-- Stag = named database object that specifies a location (and crednetials etc..) where data files are stored for loading / unloading data

-- Create the menu stage
CREATE OR REPLACE STAGE raw_pos.menu_stage
COMMENT = 'Stage for menu data'
URL = 's3://sfquickstarts/frostbyte_tastybytes/raw_pos/menu/'
FILE_FORMAT = public.csv_ff;


CREATE OR REPLACE TABLE raw_pos.menu_staging
(
    menu_id NUMBER(19,0),
    menu_type_id NUMBER(38,0),
    menu_type VARCHAR(16777216),
    truck_brand_name VARCHAR(16777216),
    menu_item_id NUMBER(38,0),
    menu_item_name VARCHAR(16777216),
    item_category VARCHAR(16777216),
    item_subcategory VARCHAR(16777216),
    cost_of_goods_usd NUMBER(38,4),
    sale_price_usd NUMBER(38,4),
    menu_item_health_metrics_obj VARIANT
);

-- With the stage and table in place, let's now load the data from the stage into the new menu_staging table.
COPY INTO raw_pos.menu_staging
FROM @raw_pos.menu_stage;

-- Optional: Verify successful load
SELECT * FROM raw_pos.menu_staging;

-- ######### 2. Semi-structured data in snowflake ##################
-- Snowflake is excellent with semi-structured data like JSON using its VARIANT type. Automatically parses, optimises and indexes the data
-- menu_item_health_metrics_obj column has 'menu_item_id' identifier and a 'menu_item_health_metrics' = ARRAY holding OBJECTS detailing health information
-- elements retrieved from VARIANT objects remain VARIANT types

SELECT
    menu_item_name,
    CAST(menu_item_health_metrics_obj:menu_item_id AS INTEGER) AS menu_item_id, -- Casting using 'AS'
    menu_item_health_metrics_obj:menu_item_health_metrics[0]:ingredients::ARRAY AS ingredients -- Casting using double colon (::) syntax
FROM raw_pos.menu_staging;

-- FLATTEN function (lateral or table) can flatten list like structures
-- Here we can access the original VARIANT object AND the flattened alias 'i' 

SELECT
    i.value::STRING AS ingredient_name,
    m.menu_item_health_metrics_obj:menu_item_id::INTEGER AS menu_item_id
FROM
    raw_pos.menu_staging m,
    LATERAL FLATTEN(INPUT => m.menu_item_health_metrics_obj:menu_item_health_metrics[0]:ingredients::ARRAY) i;


-- ######## 3. Dynamic tables ############
-- Dynamic tables can be very sueful for data that frequently changes ( additions usually). It is like a materialised view (declarative) but with extra useful components
--          Benefits : automatic refresh schedulable lag, create a DAG (downstream remain consistent) , and only processes DELTA records (changes)


CREATE OR REPLACE DYNAMIC TABLE harmonised.ingredient
    LAG = '1 minute'
    WAREHOUSE = 'TB_DE_WH'
AS  
    SELECT 
        ingredient_name, 
        menu_ids
    FROM (
            SELECT DISTINCT 
                i.value::STRING as ingredient_name,
                ARRAY_AGG(m.menu_item_id) as menu_ids
            FROM raw_pos.menu_staging m,
            LATERAL FLATTEN(INPUT => menu_item_health_metrics_obj:menu_item_health_metrics[0]:ingredients::ARRAY) i
            GROUP BY i.value::STRING
    );


-- Query the new dynamic table
SELECT * FROM harmonised.ingredient;

-- Now we can insert new data into the raw table, and the dynamic table will pick it up (at most 1 minute lag), but only processing changed records
INSERT INTO raw_pos.menu_staging 
SELECT 
    10101,
    15, --truck id
    'Sandwiches',
    'Better Off Bread', -- truck brand name 
    157, --menu item id
    'Banh Mi', -- menu item name
    'Main',
    'Cold Option',
    9.0,
    12.0,
    PARSE_JSON('{
      "menu_item_health_metrics": [
        {
          "ingredients": [
            "French Baguette",
            "Mayonnaise",
            "Pickled Daikon",
            "Cucumber",
            "Pork Belly"
          ],
          "is_dairy_free_flag": "N",
          "is_gluten_free_flag": "N",
          "is_healthy_flag": "Y",
          "is_nut_free_flag": "Y"
        }
      ],
      "menu_item_id": 157
    }'
);

SELECT * FROM harmonised.ingredient 
WHERE ingredient_name IN ('French Baguette', 'Pickled Daikon');


-- ###### 4. Simple pipeline with dynamic tables
-- Different way to contruct pipelines than pipes or tasks
-- We will create a new DYNAMIC TABLE that uses data from our FIRST DYNAMIC TABLE/
--      NOTE: seems a bit overcomplicated as the result of this query is the same as our first flatten function query

CREATE OR REPLACE DYNAMIC TABLE harmonised.ingredient_to_menu_lookup
    LAG = '1 minute'
    WAREHOUSE = 'TB_DE_WH'    
AS
SELECT
    -- *
    i.ingredient_name,
    m.menu_item_health_metrics_obj:menu_item_id::INTEGER AS menu_item_id
FROM
    raw_pos.menu_staging m,
    LATERAL FLATTEN(INPUT => m.menu_item_health_metrics_obj:menu_item_health_metrics[0]:ingredients) f
JOIN harmonised.ingredient i ON f.value::STRING = i.ingredient_name;


-- Verify ingredient to menu lookup created successfully
SELECT * 
FROM harmonised.ingredient_to_menu_lookup
ORDER BY menu_item_id;


-- Adding two insert queries into order_header and order_detail tables, and create a downstream dynamic table that shows ingredient usage by truck

INSERT INTO raw_pos.order_header
SELECT 
    459520441, -- order_id
    15, -- truck_id
    1030, -- location id
    101565,
    null,
    200322900,
    TO_TIMESTAMP_NTZ('08:00:00', 'hh:mi:ss'),
    TO_TIMESTAMP_NTZ('14:00:00', 'hh:mi:ss'),
    null,
    TO_TIMESTAMP_NTZ('2022-01-27 08:21:08.000'), -- order timestamp
    null,
    'USD',
    14.00,
    null,
    null,
    14.00;
    
INSERT INTO raw_pos.order_detail
SELECT
    904745311, -- order_detail_id
    459520441, -- order_id
    157, -- menu_item_id
    null,
    0,
    2, -- quantity ordered
    14.00,
    28.00,
    null;

-- New dynamic table that summarises monthly usage of each ingredient by each food truck in US -> track ingredient consumption
CREATE OR REPLACE DYNAMIC TABLE harmonised.ingredient_usage_by_truck 
    LAG = '2 minute'
    WAREHOUSE = 'TB_DE_WH'  
    AS 
    SELECT
        oh.truck_id,
        EXTRACT(YEAR FROM oh.order_ts) AS order_year,
        MONTH(oh.order_ts) AS order_month,
        i.ingredient_name,
        SUM(od.quantity) AS total_ingredients_used
    FROM
        raw_pos.order_detail od
        JOIN raw_pos.order_header oh ON od.order_id = oh.order_id
        JOIN harmonised.ingredient_to_menu_lookup iml ON od.menu_item_id = iml.menu_item_id
        JOIN harmonised.ingredient i ON iml.ingredient_name = i.ingredient_name
        JOIN raw_pos.location l ON l.location_id = oh.location_id
    WHERE l.country = 'United States'
    GROUP BY
        oh.truck_id,
        order_year,
        order_month,
        i.ingredient_name
    ORDER BY
        oh.truck_id,
        total_ingredients_used DESC;

SELECT * FROM harmonised.ingredient_usage_by_truck
WHERE
    order_month = 1 -- Months are represented numerically 1-12
    AND order_year = 2022
    AND truck_id = 15;


-- ##### 5. Pipeline Visualisation with DAG
-- DAG (Directed Acyclic Graph) = visual represnetation of pipeline, ensuring tasks / actions run in the correct order, view lag metrics and configuration for each dynamic table

-- ######### RESET ####################

USE ROLE accountadmin;
--Drop Dynamic Tables
DROP TABLE IF EXISTS raw_pos.menu_staging;
DROP TABLE IF EXISTS harmonised.ingredient;
DROP TABLE IF EXISTS harmonised.ingredient_to_menu_lookup;
DROP TABLE IF EXISTS harmonised.ingredient_usage_by_truck;

--Delete inserts
DELETE FROM raw_pos.order_detail
WHERE order_detail_id = 904745311;
DELETE FROM raw_pos.order_header
WHERE order_id = 459520441;

-- Unset Query Tag
ALTER SESSION UNSET query_tag;
-- Suspend warehouse
ALTER WAREHOUSE tb_de_wh SUSPEND;

USE ROLE SYSADMIN;