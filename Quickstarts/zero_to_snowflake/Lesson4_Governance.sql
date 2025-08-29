ALTER SESSION SET query_tag = '{"origin":"sf_sit-is","name":"tb_zts","version":{"major":1, "minor":1},"attributes":{"is_quickstart":1, "source":"tastybytes", "vignette": "governance_with_horizon"}}';

-- First, let's set our Worksheet context
USE ROLE useradmin;
USE DATABASE tb_101;
USE WAREHOUSE tb_dev_wh;

-- ########## 1. Roles and Access Control  ###################
-- Snowflake access control is based on:
-- RBAC : Role Based Access Control : prvileges on objects are assigned to roles, roles are assigned to other roles or users
-- DAC : Discretionary Access Control : Each object has an owner, who in turn can grant access to that object

-- Securable obkect --> Anything you can control who gets to use or see. No permission = no access. Objects managed by roles.
-- Role = Set of permissions you can give out to users or other roles
-- Privilege = a specfic permission related to an object
-- User = identity that snowflake recognises in an account

-- ORGADMIN : manages operations at organisation level (MANAGE ACCOUNTS)
-- ACCOUNTADMIN = top-level role, access to everything
-- SECURITYADMIN = role that can manage any object grant globally. Can create, monitor and manage users and roles
-- USERADMIN = dedicated to user and role management only
-- SYSADMIN = privileges to create warehouses, databases and other objects in account
-- PUBLIC = pseudo-role automatically granted to all users and roles. Anything it owns is available to every other user and role in account
-- CUSTOM_ROLES = custom roles created, with custom privileges to certain objects,should always be assigned to SYSADMIN,  if hierarchical, assign top role 

SHOW ROLES;

CREATE OR REPLACE ROLE tb_data_steward
    COMMENT = 'Custom Roles';

-- With new Role,we can switch to SECURITYADMIN to grant privileges (use warehouse etc...)
-- Each object has a unique set of privileges associated with it

USE ROLE SECURITYADMIN;
GRANT OPERATE, USAGE ON WAREHOUSE tb_dev_wh TO ROLE tb_data_steward;
GRANT USAGE ON DATABASE tb_101 TO ROLE tb_data_steward;
GRANT USAGE ON ALL SCHEMAS IN DATABASE tb_101 TO ROLE tb_data_steward;

GRANT SELECT ON ALL TABLES IN SCHEMA raw_customer TO ROLE tb_data_steward;
-- Grant ALL privileges on the governance schema and all tables in the governance schema. 
GRANT ALL ON SCHEMA governance TO ROLE tb_data_steward;
GRANT ALL ON ALL TABLES IN SCHEMA governance TO ROLE tb_data_steward;
GRANT ALL ON FUTURE VIEWS IN SCHEMA governance TO ROLE tb_data_steward; 
GRANT ALL ON FUTURE TABLES IN SCHEMA governance TO ROLE tb_data_steward;
-- In order to use our new role, we also need to grant the role to the current user
SET my_user = CURRENT_USER();
GRANT ROLE tb_data_steward TO USER IDENTIFIER($my_user);


-- IMPORTANT NOTE:  Snowflake mplicitly enables secondary roles, which means if unaware, roles which shouldnt have permissions to view an object do
-- https://articles.analytics.today/understanding-snowflake-role-based-access-control-a-complete-guide-to-rbac
-- https://articles.analytics.today/essential-guide-to-snowflake-system-defined-roles
-- https://articles.analytics.today/snowflake-role-based-access-best-practices-design-guide

-- select CURRENT_ROLE();
-- SELECT CURRENT_SECONDARY_ROLES();

USE ROLE tb_data_steward;

SELECT TOP 100 * FROM raw_customer.customer_loyalty;

-- Notice data contains PII, which would require secure control on viewership to confrom to responsibilties

-- ######### 2. Tag based classificaition with Auto Tagging #############
-- We want to use tagging and tag-based masking capabilities to hide sesnistive data in queries
-- Snowflake can automatically discover and tag sensitive information by monitoring the coluns in schemas.
-- Requires a classification profile on the schema, from which automatic masking is performed on the schedule in the profile

USE ROLE ACCOUNTADMIN;
-- should use sysadmin to create the TAG and then SECURITY / USER ADMIN to assign privileges
CREATE OR REPLACE TAG governance.pii;
GRANT APPLY TAG ON ACCOUNT TO ROLE tb_data_steward;

-- grant tb_data_steward appropriate privilieges to execute data classifications and create classification profiles
GRANT EXECUTE AUTO CLASSIFICATION ON SCHEMA raw_customer TO ROLE tb_data_steward;
GRANT DATABASE ROLE SNOWFLAKE.CLASSIFICATION_ADMIN TO ROLE tb_data_steward;
GRANT CREATE SNOWFLAKE.DATA_PRIVACY.CLASSIFICATION_PROFILE ON SCHEMA governance TO ROLE tb_data_steward;

USE ROLE tb_data_steward;

CREATE OR REPLACE SNOWFLAKE.DATA_PRIVACY.CLASSIFICATION_PROFILE
  governance.tb_classification_profile(
    {
      'minimum_object_age_for_classification_days': 0,
      'maximum_classification_validity_days': 30,
      'auto_tag': true
    });


CALL governance.tb_classification_profile!SET_TAG_MAP(
  {'column_tag_map':[
    {
      'tag_name':'tb_101.governance.pii',
      'tag_value':'pii',
      'semantic_categories':['NAME', 'PHONE_NUMBER', 'POSTAL_CODE', 'DATE_OF_BIRTH', 'CITY', 'EMAIL']
    }]});


CALL SYSTEM$CLASSIFY('tb_101.raw_customer.customer_loyalty', 'tb_101.governance.tb_classification_profile');


-- PRIVACY_CATEGORY denotes the level of sensitivity of the personal data in the column, while 
-- SEMANTIC_CATEGORY describes the real-world concept the data represents. 
    

SELECT 
    column_name,
    tag_database,
    tag_schema,
    tag_name,
    tag_value,
    apply_method
FROM TABLE(INFORMATION_SCHEMA.TAG_REFERENCES_ALL_COLUMNS('raw_customer.customer_loyalty', 'table'));


-- ############ 3. Column - Level Security with Masking Polciies #################

-- Snowflake column level security lets us protect data in columns using MASKING POLICIES.
-- Dynamic Data Masking = hide or transform sensitive data at query time
-- External Tokenisation = tokenise data before it enters snowflake and de-tokenise it when queried

-- We have used automatic tagging for PII (can use custom / manual tagging also), we can create masking policies to associate with that tag.
-- One for sensitive string data and one for sensitive date values

-- Create the masking policy for sensitive string data
CREATE OR REPLACE MASKING POLICY governance.mask_string_pii AS (original_value STRING)
RETURNS STRING ->
  CASE WHEN
    -- If the user's current role is NOT one of the privileged roles, the mask the column.
    CURRENT_ROLE() NOT IN ('ACCOUNTADMIN', 'TB_ADMIN')
    THEN '****MASKED****'
    -- Otherwise (if the tag is not sensitive OR the role is privileged), show the original value.
    ELSE original_value
  END;


-- Now create the masking policy for sensitive DATE data
CREATE OR REPLACE MASKING POLICY governance.mask_date_pii AS (original_value DATE)
RETURNS DATE ->
  CASE WHEN
    CURRENT_ROLE() NOT IN ('ACCOUNTADMIN', 'TB_ADMIN')
    THEN DATE_TRUNC('year', original_value) -- When masked, only the year is unchanged, the month and day will be 01-01
    ELSE original_value
  END;

-- Attach both of the masking policies to the tag that was applied automatically to the customer loyalty table
ALTER TAG governance.pii SET
    MASKING POLICY governance.mask_string_pii,
    MASKING POLICY governance.mask_date_pii;

-- Test mask with public role that should hide data
USE ROLE public;
SELECT TOP 100 * FROM raw_customer.customer_loyalty;

-- Test mask with role that should show data
USE ROLE tb_admin;
SELECT TOP 100 * FROM raw_customer.customer_loyalty;


-- ################## 4. Row level security with row access policies ##################
-- Snowflake also supports ROW-LEVEL access policies to determine which rows are returned in query results. Policy is attached to , evaluates each row against a rule
-- e.g users in US only see data for US customers

USE ROLE tb_data_steward;

-- Before creating the row access policy, we'll create a row policy map.
CREATE OR REPLACE TABLE governance.row_policy_map
    (role STRING, country_permission STRING);

INSERT INTO governance.row_policy_map
    VALUES('tb_data_engineer', 'United States');



-- Policy says admins have unrestricted access, while other roles in policy map can only see rows matching associated country
CREATE OR REPLACE ROW ACCESS POLICY governance.customer_loyalty_policy
    AS (country STRING) RETURNS BOOLEAN ->
        CURRENT_ROLE() IN ('ACCOUNTADMIN', 'SYSADMIN') 
        OR EXISTS 
            (
            SELECT 1
                FROM governance.row_policy_map rp
            WHERE
                UPPER(rp.role) = CURRENT_ROLE()
                AND rp.country_permission = country
            );


-- Apply the row access policy to the customer loyalty table on the 'country' column.
ALTER TABLE raw_customer.customer_loyalty
    ADD ROW ACCESS POLICY governance.customer_loyalty_policy ON (country);


-- With role associated with US, We should only see customers from the United States.
USE ROLE tb_data_engineer;
SELECT TOP 100 * FROM raw_customer.customer_loyalty;


-- ################# 5. Data Quality Monitoring with Data Metric Functions #####################
-- Snowflake maintains data consistency and reliability using Data Metric Functions, for automating data quality checks directly within the paltform.
-- Can schedule checks on any table or view. Snowflake offers pre-built DMF's and the ability to create custom DMF's for unique business logic

USE ROLE tb_data_steward;

-- This will return the percentage of null customer IDs from the order header table.
SELECT SNOWFLAKE.CORE.NULL_PERCENT(SELECT customer_id FROM raw_pos.order_header);

-- We can use DUPLICATE_COUNT to check for duplicate order IDs.
SELECT SNOWFLAKE.CORE.DUPLICATE_COUNT(SELECT order_id FROM raw_pos.order_header); 

-- Average order total amount for all orders
SELECT SNOWFLAKE.CORE.AVG(SELECT order_total FROM raw_pos.order_header);


-- Create custom Data Metric Function
CREATE OR REPLACE DATA METRIC FUNCTION governance.invalid_order_total_count(
    order_prices_t table(
        order_total NUMBER,
        unit_price NUMBER,
        quantity INTEGER
    )
)
RETURNS NUMBER
AS
'SELECT COUNT(*)
 FROM order_prices_t
 WHERE order_total != unit_price * quantity';


-- Simulates a new order where the total doesn't equal the unit price * quantity
INSERT INTO raw_pos.order_detail
SELECT
    904745311,
    459520442,
    52,
    null,
    0,
    2, -- Quantity
    5.0, -- Unit Price
    5.0, -- Total Price (purposefully incorrect)
    null;

-- Call the custom DMF on the order detail table.
SELECT governance.invalid_order_total_count(
    SELECT 
        price, 
        unit_price, 
        quantity 
    FROM raw_pos.order_detail
) AS num_orders_with_incorrect_price;


-- Set Data Metric Schedule on order detail table to trigger on changes
ALTER TABLE raw_pos.order_detail
    SET DATA_METRIC_SCHEDULE = 'TRIGGER_ON_CHANGES';

-- Assign custom DMF to table 
ALTER TABLE raw_pos.order_detail
    ADD DATA METRIC FUNCTION governance.invalid_order_total_count
    ON (price, unit_price, quantity);


-- ################# Account Security & Monitoring with Trust Center #####################
-- User-Guide:
-- https://docs.snowflake.com/en/user-guide/trust-center/overview

-- Trust center enables automatic checks to evaluate and monitor security risks on account using scanners.
-- Scanners = scheduled background processes that check your account for security risks and violations + recommended actions
--      e.g ensure MFA enabled for users, find over privileged roles, inactive users, risky users


USE ROLE accountadmin;
GRANT APPLICATION ROLE SNOWFLAKE.TRUST_CENTER_ADMIN TO ROLE tb_admin;
USE ROLE tb_admin; -- Switch back to the TastyBytes admin role

-- Navtigate to trust centre using in LH panel : Monitoring --> Trust Center
-- Findings, Scanner Pakcages , password readiness pane, open security violations , violations list with filter

-- Scanner Packages tab --> list of scanner packages: name , provider , number of active /inactive scanners, status. All but one disabled by default. Click to view details
-- scanner Packages are run automatically when enabled and on their configured schedule.
-- Display may show more violations when enabling more scanner packages = graphs, counts, more detailed information, resolution information


-- ################################## RESET ENV ##################################

USE ROLE accountadmin;

-- Drop data steward role
DROP ROLE IF EXISTS tb_data_steward;

-- Masking Policy
ALTER TAG IF EXISTS governance.pii UNSET
    MASKING POLICY governance.mask_string_pii,
    MASKING POLICY governance.mask_date_pii;
DROP MASKING POLICY IF EXISTS governance.mask_string_pii;
DROP MASKING POLICY IF EXISTS governance.mask_date_pii;

-- Auto classification
ALTER SCHEMA raw_customer UNSET CLASSIFICATION_PROFILE;
DROP SNOWFLAKE.DATA_PRIVACY.CLASSIFICATION_PROFILE IF EXISTS tb_classification_profile;

-- row access policies
ALTER TABLE raw_customer.customer_loyalty 
    DROP ROW ACCESS POLICY governance.customer_loyalty_policy;
DROP ROW ACCESS POLICY IF EXISTS governance.customer_loyalty_policy;

-- Data metric functions
DELETE FROM raw_pos.order_detail WHERE order_detail_id = 904745311;
ALTER TABLE raw_pos.order_detail
    DROP DATA METRIC FUNCTION governance.invalid_order_total_count ON (price, unit_price, quantity);
DROP FUNCTION governance.invalid_order_total_count(TABLE(NUMBER, NUMBER, INTEGER));
ALTER TABLE raw_pos.order_detail UNSET DATA_METRIC_SCHEDULE;

-- Unset tags
ALTER TABLE raw_customer.customer_loyalty
  MODIFY
    COLUMN first_name UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN last_name UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN e_mail UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN phone_number UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN postal_code UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN marital_status UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN gender UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN birthday_date UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN country UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY,
    COLUMN city UNSET TAG governance.pii, SNOWFLAKE.CORE.PRIVACY_CATEGORY, SNOWFLAKE.CORE.SEMANTIC_CATEGORY;

-- Drop PII tag
DROP TAG IF EXISTS governance.pii;
-- Unset Query Tag
ALTER SESSION UNSET query_tag;
ALTER WAREHOUSE tb_dev_wh SUSPEND;