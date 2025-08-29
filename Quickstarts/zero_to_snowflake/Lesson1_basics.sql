-- Before we start, run this query to set the session query tag.
ALTER SESSION SET query_tag = '{"origin":"sf_sit-is","name":"tb_zts","version":{"major":1, "minor":1},"attributes":{"is_quickstart":1, "source":"tastybytes", "vignette": "getting_started_with_snowflake"}}';

-- We'll begin by setting our Worksheet context. We will set our database, schema and role.

USE DATABASE tb_101;
-- USE ROLE accountadmin;

SHOW WAREHOUSES;

USE WAREHOUSE tb_de_wh;

-- Warehouse needs to be running for any queries or DML operations

USE ROLE tb_data_engineer;
SELECT * FROM raw_pos.truck_details;


SELECT
    o.truck_brand_name,
    COUNT(DISTINCT o.order_id) AS order_count,
    SUM(o.price) AS total_sales
FROM analytics.orders_v o
GROUP BY o.truck_brand_name
ORDER BY total_sales DESC;

-- Query results cache requires the code of the query to be exactly the same, including spaces and capital letters (hashed)
-- Once run once, the chache stores results of a query in the cloud services layer for 24 hours, reset upon each run
-- Logically separated from individual warehouses, makes it accessible to all warehouses and all users.
-- COnsumes almost 0 compute resources to hit the cache

-- ############# Zero Copy clonging #####################
SELECT truck_build FROM raw_pos.truck_details;

-- Truck build column follows same format, we want to separate values from OBJECT type and perform analysis on data quality
-- Use zero copy cloning to create a development copy.
-- Zero copy cloning leverages micropartitions to share data between cloend object and original, without initially using additional storage space
--Any changes to either will result in *new micropartitions created for only modified data*
-- New micro partitions are owned exclusively by the owner. Any changes made to one table will not be to either the original or cloned

CREATE OR REPLACE TABLE raw_pos.truck_dev CLONE raw_pos.truck_details;

-- Verify successful truck table clone into truck_dev 
SELECT TOP 15 * 
FROM raw_pos.truck_dev
ORDER BY truck_id;

ALTER TABLE raw_pos.truck_dev ADD COLUMN IF NOT EXISTS year NUMBER;
ALTER TABLE raw_pos.truck_dev ADD COLUMN IF NOT EXISTS make VARCHAR(255);
ALTER TABLE raw_pos.truck_dev ADD COLUMN IF NOT EXISTS model VARCHAR(255);

UPDATE raw_pos.truck_dev
SET 
    year = truck_build:year::NUMBER,
    make = truck_build:make::VARCHAR,
    model = truck_build:model::VARCHAR;

SELECT year, make, model FROM raw_pos.truck_dev;

SELECT 
    make,
    COUNT(*) AS count
FROM raw_pos.truck_dev
GROUP BY make
ORDER BY make ASC;
-- Notice how some trucks are model Ford and others Ford_

-- First we'll use UPDATE to change any occurrence of 'Ford_' to 'Ford'
UPDATE raw_pos.truck_dev
    SET make = 'Ford'
    WHERE make = 'Ford_';


-- We have now fixed some issues in data on the cloned table, we can SWAP WITH the original

ALTER TABLE raw_pos.truck_details SWAP WITH raw_pos.truck_dev; 

-- Verify swap has swapped metadata from truck_dev table to truck_details table and vice-versa
SELECT 
    make,
    COUNT(*) AS count
FROM raw_pos.truck_details
GROUP BY
    make
ORDER BY count DESC;

-- We can drop the old truck build column with a simple ALTER TABLE ... DROP COLUMN command
ALTER TABLE raw_pos.truck_details DROP COLUMN truck_build;

-- Now we can drop the truck_dev table
DROP TABLE raw_pos.truck_details;

--  ##### TIME TRAVEL  and UNDROP
-- We accidentally dropped our actual table, part of time-travel feature, can restore dropped database object within a configured retention period (default = 24 hours)

-- verify truck_details table no longer exists
DESCRIBE TABLE raw_pos.truck_details;

UNDROP TABLE raw_pos.truck_details;

DROP TABLE raw_pos.truck_dev;

-- #### RESOURCE MONITORS
-- Important to monitor compute resources. Resource monitors have credit-quotas for a particular time frame. Trigger certain actions when quota is reached
    -- -NOTIFY: Sends an email notification to specified users or roles.
    -- -SUSPEND: Suspends the associated warehouses when a threshold is reached.
    --           NOTE: Running queries are allowed to complete. 
    -- -SUSPEND_IMMEDIATE: Suspends the associated warehouses when a threshold is reached and
    --                     cancels all running queries.

    -- NOTE: you must enable notification enablement in your account settings / preferences 

USE ROLE ACCOUNTADMIN;

CREATE OR REPLACE RESOURCE MONITOR my_resource_monitor
    WITH CREDIT_QUOTA = 100
    FREQUENCY = MONTHLY
    START_TIMESTAMP = IMMEDIATELY
    TRIGGERS ON 75 PERCENT DO NOTIFY
             ON 90 PERCENT DO SUSPEND
             ON 100 PERCENT DO SUSPEND_IMMEDIATE;


USE ROLE SYSADMIN;

ALTER WAREHOUSE tb_de_wh SET RESOURCE_MONITOR = my_resource_monitor;

-- #### BUDGETS
-- Now we will create a Budget for a more holistic and flexibile approach to managing costs in snowflake
--      Resource monitors are typically tied to warehouses and compute usage (or across all compute in account)
--      Budgets can be used to TRACK costs and impose spending LIMITS on any snowflake object or service and notify users when the amount reach a threshold


CREATE OR REPLACE SNOWFLAKE.CORE.BUDGET my_budget()
    COMMENT = 'My Tasty Bytes Budget';

-- Admin -> Cost Management -> Budgets
-- Click on new my_budget that we created, and click the '<- Budget Details' TOP-RIGHT of screen reveals info about budget and all of the resource attached to it
-- Add Analytics schema and tb_de_wh warehouse to the budget


-- ##### Universal Search
-- Universal search in LeftHand menu allows searching for any object ina ccount, data products in marketplace, snowflake documentation and community articles
-- might take some time for metadata of new objects to be searchable
-- Can also use Natural Language to describe what youre looking for
--          ' which truck franchise has the most loyal customer base?'


-- ###### RESET ############

-- Drop created objects
DROP RESOURCE MONITOR IF EXISTS my_resource_monitor;
DROP TABLE IF EXISTS raw_pos.truck_dev;

-- Reset truck details
CREATE OR REPLACE TABLE raw_pos.truck_details
AS 
SELECT * EXCLUDE (year, make, model)
FROM raw_pos.truck;

DROP WAREHOUSE IF EXISTS my_wh;
-- Unset Query Tag
ALTER SESSION UNSET query_tag;