ALTER SESSION SET query_tag = '{"origin":"sf_sit-is","name":"tb_zts","version":{"major":1, "minor":1},"attributes":{"is_quickstart":1, "source":"tastybytes", "vignette": "aisql_functions"}}';

/*
    We will assume the role of a TastyBytes data analyst with the intention of leveraging AISQL functions 
    to gain insights from customer reviews, so let's set our context appropriately.
*/

USE ROLE tb_analyst;
USE DATABASE tb_101;
USE WAREHOUSE tb_analyst_wh;

LIST @TB_101.SEMANTIC_LAYER.SEMANTIC_MODEL_STAGE;
-- Explore in Corext AI/ML playground
-- AI & ML --> Studio --> Cortex PLayground --> Try
-- Select role TB_DEV , warehouse TB_DEV_WH
-- Connect your data TB_101/harmonised.TRUCK_REVIEWS_V
    -- Select Text column REVIEW , filter column TRUCK_BRAND_NAME
    -- Select compare and choose a different LLM model to compare outputs to the same prompt
    -- Enter a prompt such as ' analyse review across multiple dimensions: sentiment score + confidence elvel, theme extraction, competitive positioning insights, priority ranking'

-- Fine tune model behaviour
-- Observe how adjusting parameters such as 'temperature' affects AI model response.
-- Set both compare panels to be claude-3-5-sonnet (will differ in settings)
--          LEFT PANEL = temperature = 0.1 , max-token = 200
--          RIGHT PANEL = temperature = 0.8 , top_p = 0.8 , max-token = 200
--          temperature = consistency (low = consistent, high = creative) , top_p = vocab range , max-tokens = length of response


-- ##### UNDERLYING TECHNOLOGY ######
-- Every AI insight is backed by SQL, you can view SQL code used to query LLM and return response
-- Can be run directly in SQL worksheet and automatied with streams and tasks or integrate with dynamic table for live data processing
-- Can be accessed programmatically via python or REST API
-- SO FAR -> every prompt executed uses SNOWFLAKE.CORTEX.COMPELTE function. Provides direct access to leading LLM's for text completion

-- ####### 1. Sentiment ANalysis at scale
-- Analyise customer sentiment across all food truck brands to identify which trucks are performing best and create fleet-wide satisfaction metrics.
-- USE SENTIMENT() function to score and label review


-- Business Question: “How do customers feel about each of our truck brands overall?”
-- Please execute this query to analyze customer sentiment across our food truck network and categorize feedback
SELECT
    truck_brand_name,
    COUNT(*) AS total_reviews,
    AVG(CASE WHEN sentiment >= 0.5 THEN sentiment END) AS avg_positive_score,
    AVG(CASE WHEN sentiment BETWEEN -0.5 AND 0.5 THEN sentiment END) AS avg_neutral_score,
    AVG(CASE WHEN sentiment <= -0.5 THEN sentiment END) AS avg_negative_score
FROM (
    SELECT
        truck_brand_name,
        SNOWFLAKE.CORTEX.SENTIMENT (review) AS sentiment
    FROM harmonised.truck_reviews_v
    WHERE
        language ILIKE '%en%'
        AND review IS NOT NULL
    LIMIT 10000
)
GROUP BY
    truck_brand_name
ORDER BY total_reviews DESC;

-- Processed 1000's of reviews and categorised them into positive , neutral and negative

-- ######### 2. Categorise customer feedback ############
-- We can also categorise reviews to understand key points of review (i.e aspects of service [ food, service, drinks, speed])

-- Business Question: “What are customers are primarily commenting on - food quality, service, or delivery experience?
-- Execute the Classification Query:

WITH classified_reviews AS (
  SELECT
    truck_brand_name,
    AI_CLASSIFY(
      review,
      ['Food Quality', 'Pricing', 'Service Experience', 'Staff Behavior']
    ):labels[0] AS feedback_category
  FROM
    harmonised.truck_reviews_v
  WHERE
    language ILIKE '%en%'
    AND review IS NOT NULL
    AND LENGTH(review) > 30
  LIMIT
    10000
)
SELECT
  truck_brand_name,
  feedback_category,
  COUNT(*) AS number_of_reviews
FROM
  classified_reviews
GROUP BY
  truck_brand_name,
  feedback_category
ORDER BY
  truck_brand_name,
  number_of_reviews DESC;

-- Observe how reviews are automatically classified according to  provided classifications based on contents of review

-- ########## 3. Extract Specific Operations Insights #######
-- Gain answers from text using EXTRACT_ANSWER() AI function. We can ask a question and receive AI generated answers

--Business question: “What specific operational issues or positive mentions are found within each customer review?”
-- Lets execute the next query:

  SELECT
    truck_brand_name,
    primary_city,
    LEFT(review, 100) || '...' AS review_preview,
    SNOWFLAKE.CORTEX.EXTRACT_ANSWER(
        review,
        'What specific improvement or complaint is mentioned in this review?'
    ) AS specific_feedback
FROM 
    harmonised.truck_reviews_v
WHERE 
    language = 'en'
    AND review IS NOT NULL
    AND LENGTH(review) > 50
ORDER BY truck_brand_name, primary_city ASC
LIMIT 10000;

-- provides quick answers with a confidence score to the question provided

-- ############# 4. Generate executive summaries ##############
-- use SUMMARIZE() functions to generate concise summaries of customer feedback

-- Business Question: “What are the key themes and overall sentiment for each truck brand?”
-- Execute the Summarization Query:

SELECT
  truck_brand_name,
  AI_SUMMARIZE_AGG (review) AS review_summary
FROM
  (
    SELECT
      truck_brand_name,
      review
    FROM
      harmonised.truck_reviews_v
    LIMIT
      100
  )
GROUP BY
  truck_brand_name;


-- returns concise summaries from many lngethly reviews, recurring themse and sentiment trends

-- ########### COPILOT ###################
ALTER SESSION SET query_tag = '{"origin":"sf_sit-is","name":"tb_zts","version":{"major":1, "minor":1},"attributes":{"is_quickstart":1, "source":"tastybytes", "vignette": "snowflake_copilot"}}';

USE ROLE tb_analyst;
USE WAREHOUSE tb_analyst_wh;
USE DATABASE tb_101;
USE SCHEMA harmonised;

SELECT 'How do I structure a query that correlates customer review sentiment with customer loyalty metrics 
    and order behavior? I have a review sentiment data and customer loyalty metrics tables with order information. 
    I need to understand the relationship between what customers say and their actual purchasing pattern.';

-- COPILOT not working for me for this exercise, however can be used to provide self-aware business intelligence of objects and data in the database
-- and suggest analysiss based on columns. It can also be used to generate SQL queries based on Natural Language questions about data

SELECT 'Show me high-value customers who have been leaving negative reviews. I want to understand 
    which customers spend a lot of money with us but seem unhappy based on their feedback';
    
-- ################### SNOWFLAKE CORTEX SEARCH ######################
-- Provides low-latency, high quality 'fuzzy' search over snowflake text data., setting up HYRBID SEARCH ENGINES (keyword, vectorised), handles mebeddings, infrastructure and tuning for you.
-- Combines semantic (meaning based) and lexical (keyword based) retrieval with ranking for relevant results.
-- AI & ML --> Cortex Search --> Create
-- CHoose context (ROLE, WAREHOUSE, DATABASE , SCHEMA and search service name)
--  Select table , column to search, attributes (filters) , addiitonal columns to include

-- When serving, you will incur costs for activity, can suspend via UI or via SQL

CREATE OR REPLACE CORTEX SEARCH SERVICE tb_101.harmonised.CUSTOMER_FEEDBACK_INTELLIGENCE
ON REVIEW 
ATTRIBUTES  REVIEW_ID, TRUCK_BRAND_NAME, PRIMARY_CITY
WAREHOUSE = tb_de_wh
TARGET_LAG = '1 hour' 
AS (
    SELECT
        REVIEW,             
        LANGUAGE,                     
        REVIEW_ID,          
        TRUCK_BRAND_NAME,  
        PRIMARY_CITY,       
        DATE,                          
    FROM
        tb_101.harmonised.truck_reviews_v 
    WHERE
        REVIEW IS NOT NULL 
);

ALTER CORTEX SEARCH SERVICE tb_101.harmonised.tasty_bytes_review_search SUSPEND SERVING;
ALTER CORTEX SEARCH SERVICE tb_101.harmonised.tasty_bytes_review_search SUSPEND INDEXING;
-- ALTER CORTEX SEARCH SERVICE tb_101.harmonised.tasty_bytes_review_search RESUME SERVING;
-- ALTER CORTEX SEARCH SERVICE tb_101.harmonised.tasty_bytes_review_search RESUME INDEXING;

ALTER CORTEX SEARCH SERVICE tb_101.harmonised.CUSTOMER_FEEDBACK_INTELLIGENCE SUSPEND SERVING;
ALTER CORTEX SEARCH SERVICE tb_101.harmonised.CUSTOMER_FEEDBACK_INTELLIGENCE SUSPEND INDEXING;
-- ALTER CORTEX SEARCH SERVICE tb_101.harmonised.CUSTOMER_FEEDBACK_INTELLIGENCE RESUME SERVING;
-- ALTER CORTEX SEARCH SERVICE tb_101.harmonised.CUSTOMER_FEEDBACK_INTELLIGENCE RESUME INDEXING;

-- Using the playground , CORTEX SEARCH SERVICE is analysing text in REVIEW column, using an AI model to generate semantic embeddings (numerical representations of the text's meanign).
-- These embeddings are then indexed allowing for high speed conceptual searches.
-- Prompt 1 : Customers getting sick
-- Prompt 2 : Angry Customers


-- ########## CORTEX ANALYST ###############
-- Configures a semantic model from data which can then return queries / results based on Natural Language questions
--  Semantic model is defined in YAML files, semantic view is a newer SNOWFLAKE OBJECT STORING THE SAME INFO DIRECTLY IN THE DATABASE
-- AI & ML --> Cortex Analyst --> try
-- Set context -> TB_ADMIN role & TB_CORTEX_WH warehouse --> Create new model / view
-- tb_101 database, semantic_layer schema , give a name and description
-- Select both views in TB_101.SEMANTIC_LAYER (customer_loyalty_metrics_v , orders_v)
-- select both view (all columns)
-- Add table synonyms to tables for better natural language understanding (e.g customers, customer_data , loyalty, customer_metrics , customer_info FOR CUSTOMER VIEW)
-- Add relationships between tables
-- Save semantic model / view 


