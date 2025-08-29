# Snowflake Data Engineering Foundation

path = 'C:\Users\LiamGrantdeTorres\AppData\Local\Programs\Python\Python313'
Tools required:
- VS-Code -> with Snowflake extension desireable + Terminal
- Snowflake Trial Account
- SnowflakeCLI 
    - `pip install snowflake-cli-labs`
    - `pip install snowflake -U` for **most** of snowflake core capabilties
    - `pip install snowflake-snowpark-python`
        - *Had to rename a `snowflae.py` file in site-packages to `snowflake_uuid.py`, for some reason it was loaded from some obscure persons github (name corresponds to authors file)*
        - debugged with `where snowflake` , returning url [link to odd repo](https://github.com/shaddi/snowflake)
    - Accesses Snowflake via a `connections.toml`, typically located at:
        - `~/.snowflake/` for linux
        - `C:Users\{Username}\.snowflake\` for windows
- Github Account

- **[Course github repo](https://github.com/Snowflake-Labs/modern-data-engineering-snowflake)

## Module1
Introduction into Snowflake and Streamlit. Involves **copying** `setup_and_transform_share_finance_data.py` file into a Snowflake Worksheet and executing. I added code to create a new role, and grant privileges to the the role to pratice snowflake recommended best practice, where lower roles with correct privileges should own their objects.

#### Environment setup and initial transformations

- Using ROLE ACCOUNTADMIN:
    - Create new role
    - Grant new role to SYSADMIN and CURRENT_USER
    - Grant imported privileges on database share to new role
- Using SYSADMIN:
    - Create WAREHOUSE , DATABASE
- Using ACCOUNTADMIN:
    - Grant ownership on WAREHOUSE & DATABASE to new role
- Using new role:
    - create SCHEMA in DATABASE
    - create TABLES using CTAS on database share tables
- File :
    - [Setup and transformation file](Module1_Intro_to_Snowflake_and_Streamlit\setup_and_transform_share_finance_data.sql)

-- GET a SHARE from CYBERSYN : Finance & Economics and rename to FINANCE__ECONOMICS database


#### Streamlit App creation using transformed tables
Then, we created a streamlit app using the snowsight UI (although this can be done with SQL code as well).
Then copy the contents of streamlit_main.py into our streamlit app to view and chart data that we transformed and loaded into tables.

- Name = Wages_cpi_USA_app
- DB = wages_cpi , SCHEMA = Data , WAREHOUSE = de_foundations_wh

-- Create Streamlit app with SQL
- On your local file system, create your main Streamlit app : e.g. `streamlit_main.py`
- Optional: If you are creating a multi-page Streamlit app, create a folder called pages on your local file system, and then add the additional Streamlit pages to this subfolder.
- Optional: To include external packages in your Streamlit app, create an `environment.yml` file. For information about including external packages, see Manage packages by using the `environment.yml` file.

After you create the Streamlit pages, your directory structure should look similar to this:
```
└── streamlit/
    └── environment.yml
    └── streamlit_main.py
    └── pages/
         └── data_frame_demo.py
         └── plot_demo.py
```
**Note** : Creating streamlit in Snowsight stores files in some local . weird location:
- *snow://streamlit/WAGES_CPI.DATA.NA0B1809V0JF9UU3/versions/live/streamlit_app.py* rather than in a stage. 
- However, streamlit apps can still be developed locally and saved into a stage for deployment in snowsight

**Streamlit**
- Streamlit Apps for external use (outside of snowflake) require e. **Streamlit Community Cloud**:
    - Change to connection `st.connect(connection_name) and then get session() for snowpark from the connection
        - connection_name = "Snowflake" then default connection details in `~. | app /streamlit/secrets.toml` or `~./snowflake/connecitons.toml` is used. (streamlit can have a local secrets (in app) or global secrets file (root/user dir))
        - connection_name = "my_conenction" then uses the named connection in either file
    - Update app settings to store sensitive conenction data when deployed
        - **Do no upload `secrets.toml / connection.toml` files to github, instead configure when releasing streamlit Comunnity Cloud via UI or someother method in docs

```
CREATE STREAMLIT hello_streamlit
  FROM @streamlit_db.streamlit_schema.streamlit_stage
  MAIN_FILE = 'streamlit_main.py'
  QUERY_WAREHOUSE = my_warehouse;
```

## Module 2 --> Data Ingestion
Focus on ingesting data into Snowflake at scale using Snowsight, Marketplace and Snowflake CLI, across various source systems and connectors, whilst optimising warheouse usage for file ingestion

#### Snowflake CLI
`pip install snowflake-cli-labs`
Running any `snow` command for the first time automatically creates an empty `config.toml / connections.toml` file.
I am on Windows, so my default location for my `config.toml / connections.toml` file is as `C:\Users\{%%}userprofile%}\.Snowflake/`. 

To edit:
*config.toml generally manages connections & log files, connection.toml is specifically for one or more connection profiles **connections.toml takes priority** , can also set a **default** connection in the file `default_connection_name = "{connection_name}"`*
- Navigate to this location and edit the file directly
- Sign in on Snowflake externsion VSCode, and | or click on the **pencil icon -> edit connecitons.toml**
- Use Snowflake CLI commands : `snow connection add` which will prompt required and optional connection parameters
- Required : connection-name , account / account-name , user , password
- Optional : everything else (except authenticator / private-key(-file / -path) , token-file-path flags if these are required)

To use a different configuration file, specify the name / path with the `snow --config-file="{file_name}" conneciton test` command. Can also set authentication policies via SQL commands in snowsight limited to the snowflake CLI and apply to specific users
- Snowflake CLI requires check for MFA on every command 
- To avoid lots of prompts, you can enable **MFA caching** 


### Bacth Ingesting data:
In general, there are 2 main ways to ingest data:
- Batch ingestion -> discrete chunks of data
    - Large batches (*infrequent schedules*) -> COPY INTO FROM STAGE
    - Micro batcges (*frequent*) -> CREATE PIPE AS COPY INTO FROM STAGE
- Streaming ingestion -> Continuous ((near) real time) stream of data
    - Pub/Sub (Kafka) -> STREAMING PIPE

We will focus on Batch ingesting data. This often requires pre-preparation of data files to optimise efficiency and reduce cost of processing: [Optimise files ingestion](https://docs.snowflake.com/en/user-guide/data-load-considerations-prepare). These files then need to be stored or staged somewhere such as cloud storage, although you can have files stored locally or in other data systems. Finally you need to perform the ingestion, with SQL, python , UI tools, Snowflake CLi / SnowSQL, Marketplace, third-party tools.


### Marketplace data
It is easy to load data from Snowflake marketplace with a few simple clicks for FREE data. Some data sets require subscriptions to use as they may contain more data and are updated more regularly. However often you can find some free or free-to-try datasets to test if they suit your use-case.

It is the **providers responsibility to maintain shared datasets** and the cost of *distributing* across regions and cloud providers, however the consumer is charged for their **query process time** on the datasets.

### Snowsight
You can use the Snowflake UI (**Snowsight**) to quickly load local files into your snowflake account, across a range of file-formats (CSV, JSON, Parquet, ...) and in a variety of compression algorithms automatically.

Furthermore, there are a number of ways of using Snowsight to load data, both **into & out of** snowflake.
- load the file into a stage, and then load the staged file into a table with COPY INTO
- load the file directly into a table
    - Data -> Add Data -> Load data into a table

Snowflake can automatically infer the general file-format of the file, although in some cases you might have to specify additional options (e.g. optionally enclosed by). If the table already exists, Snowflake will also try to automatically map header names to table column defintions if they don't map exactly. This can be tweaked in the **load wizard** if it looks slightly off.
- The load wizard also provides a **preview SQL** option which defines the SQL to be executed that was auto-generated.

### Optimising Snowflake Compute resources
Snowflake **Virtual Warehouses (WH)** are a cluster of compute resources hosted in the cloud. Each cluster can be comprised of 1 or more nodes. A node is a virtual machine providing CPU, memory and temporary storage to execute queries.

#### Threads & Multiprocessing
A single node can perform multiple data operations in **parallel** using it's available threads.
    Multithreading refers to the ability of a processor to execute multiple threads concurrently, where each thread runs a process. 
    Multiprocessing refers to the ability of a system to run multiple processors in parallel, where each processor can run one or more threads.

Larger Snowflake Warehouses have more **threads** available.

| Size  | Relative compute | Threads |
|------------|--------------|------------|
| xsmall  | 1  (2^0^)  |    8    |
| Medium  | 4  (2^2^)  |    32    |
| XL      | 16 (2^4^)  |     128   |
| 6XL     | 512 (2^9^) |      4096  |
*per node per compute cluster in the virtual warehouse ( 4 xsmall nodes in luster = 32 threads <---> same compute as 1 Medium , however clusters can aid concurrency)*

Threads can work in parallel if the system has multiple processor cores. Therefore, to get maximum efficiency, we want to **utilise all threads as much as possible** during processing time. **Generally, 1 thread is used per file being processed**
- 1 large file with a xsmall warehouse will have 7 unused threads (1 file per thread)  -> losing out on parallelism
- 8 smaller files with an xsmall warehouse will have 0 unused threads -> all 8 operating in parallel

#### Optimising File size
In Snowflake, the optimal file size for ingestion is between **100 MB and 250 MB (compressed or uncompressed)** (*although there is no real strict limit on file size : small or large)

Best practice:
- Split large files into smaller files that fit into the range = number of threads available (or some Y where 2^x^ = Y)
- Combine many small files into appropiately sized larger files, that git into the range = number of threads


### Loading data with Snowflake CLI
Especially useful when you want to automate loading data from a script, and integrating the automation into CI/CD pipelines.

[SnowCLI info](DE_foundation_notes.md#snowflake-cli)

To programmatically find your `config.toml` file, type:
- `code %userprofile%/.snowflake/config.toml`
- `code %userprofile%/.snowflake/connections.toml`

    Note
    If a connection.toml file exists, Snowflake CLI uses the connections defined in it instead of those defined in the config.toml file.
        - either define conneciton in connecitons.toml ( but in the title [] , omit the [connections.{conneciton_name}] , just use [{connection_name}])
        - delete connections.toml

    Set default connection:
        - directly in `config.toml` file : `default_connection_name = "data_engineering_foundations"`
        - `snow connection set-default {connection_name}

#### Configure connection to Snowflake
```
[data_engineering_foundations]
account = "BRROOSR-QCB87635"
user = "LIAM1"
password = "********"
warehouse = "DE_FOUNDATIONS_WH"
database = "LOAD_DATA"
schema = "PUBLIC"
role = "SYSADMIN"
```
- Test connection with `snow connection test`
```
+-----------------------------------------------------------+
| key             | value                                   |
|-----------------+-----------------------------------------|
| Connection name | data_engineering_foundations            |
| Status          | OK                                      |
| Host            | BRROOSR-QCB87635.snowflakecomputing.com |
| Account         | BRROOSR-QCB87635                        |
| User            | LIAM1                                   |
| Role            | SYSADMIN                                |
| Database        | LOAD_DATA                               |
| Warehouse       | DE_FOUNDATIONS_WH                       |
+-----------------------------------------------------------+
```

#### Create a stage and load data
We have loaded the same `sample_orders.csv` file into our local directory in order to be able to load data into the stage

- Create a stage using the snowflake CLI : **snow stage create {stage_name}**
    - `snow stage create snowflake_cli_stage`
    - Will create a stage in your snowflake account, according to the current database & schema selected in the connection parameters.
    - If database and schema are not part of the conenction paraemters, you will have to declare with --database & --schema flags
```
+---------------------------------------------------------------+
| key    | value                                                |
|--------+------------------------------------------------------|
| status | Stage area SNOWFLAKE_CLI_STAGE successfully created. |
+---------------------------------------------------------------+
```

*snowflake_learning\partner_learning\DataEngineering_Foundation_Learning_Track\Module2_Data_ingestion\sample_orders.csv*
- Copy data from local file into the stage : ** snow copy {rel_file_path} {stage_name}**
    - `snow stage copy --auto-compress "Module2_Data_ingestion\sample_orders.csv" "@snowflake_cli_stage"`
    - *Lots of different flags for behaviour such as overwrite, auto-compress, refersh, recursive , etc...*

```
+-------------------------------------------------------------------------------------------------------------------------------------+                         
| source            | target               | source_size | target_size | source_compression | target_compression | status   | message |                         
|-------------------+----------------------+-------------+-------------+--------------------+--------------------+----------+---------|                         
| sample_orders.csv | sample_orders.csv.gz | 1048576     | 250624      | NONE               | GZIP               | UPLOADED |         |
+-------------------------------------------------------------------------------------------------------------------------------------+
```
- Sanity check with `snow stage list-files "@snowflake_cli_stage"`
```
+----------------------------------------------------------------------------------------------------------------------+
| name                                     | size   | md5                              | last_modified                 |
|------------------------------------------+--------+----------------------------------+-------------------------------|
| snowflake_cli_stage/sample_orders.csv.gz | 250624 | ab37883ff9d9a5ac9168cfb833c50387 | Fri, 29 Aug 2025 08:37:07 GMT |
+----------------------------------------------------------------------------------------------------------------------+
```

The file `load_from_cli_stage.sql` contains pre-written SQL code:
1. Create a table to store the csv data
2. Create a file format corresponding to the csv data
3. Define a COPY INTO command to load the csv data from the stage into the newly created table

We can execute this file in 2 ways via Snowflake CLI:
- **Execute the file using the local file:**
    + `snow sql --file-name {rel_file_path}`
- Load file into stage and execute file from the stage 
    + `snow stage execute "{stage_name}.{file_name}"`

*Unlike in the actual course, I opted to `--auto-compress` the file, therefore I need to change the file name specified in the COPY INTO state ment in `load_from_cli_stage.sql`*
```
+--------------------------------------------------------------------------------------------------------------------------------------------------------------+
|                   |        |             |             |             |             |             |                  | first_error_chara | first_error_column |
| file              | status | rows_parsed | rows_loaded | error_limit | errors_seen | first_error | first_error_line | cter              | _name              |
|-------------------+--------+-------------+-------------+-------------+-------------+-------------+------------------+-------------------+--------------------|
| snowflake_cli_sta | LOADED | 10034       | 10034       | 1           | 0           | None        | None             | None              | None               |
| ge/sample_orders. |        |             |             |             |             |             |                  |                   |                    |
| csv.gz            |        |             |             |             |             |             |                  |                   |                    |
+--------------------------------------------------------------------------------------------------------------------------------------------------------------+
```

### Loading data with COPY INTO command
COPY INTO command is used to load data from staged files into tables. COPY INTO works with both **internal stages (user, table , named) or external stages**

Steps:
- Define target table
- Define a file format
    - File format can be defined on the fly curing COPY INTO, or for complex formats, create  FILE FORMAT object
- Define a stage which will store the files to be loaded
    - If its an internal stage, load the files
    - If its an external stage, configure credentials and define bucket path
- Write an execute a COPY INTO command
    - You can define a prior transformation in the FROM clause of a COPY INTO 
        - `COPY INTO {table_name} FROM (SELECT $1 , ... FROM @{stage_name})`
        - COPY INTO transformations support : Column reordering, column omission, Sequence usage and casts


```
CREATE OR REPLACE STAGE load_data.public.blob_stage
url = 's3://sfquickstarts/tastybytes/'
file_format = (type = csv);

COPY INTO load_data.public.sample_menu_copy_into
FROM @load_data.public.blob_stage**/raw_pos/menu/**;
```

COPY INTO allows a number of useful options to modify loading:
- Specifiying the bucket directory directly from the stage name : ` @load_data.public.blob_stage/raw_pos/menu/`
- PATTERN = define a regex pattern to load files of a particular type , or in some particular directory
- FILES = List of specific files to load
- FILE_FORMAT = Defined on the fly or a named FILE FORMAT object

Furthermore, Snowflake keeps track of which files were loaded into which tables, such that re-running the COPY INTO command is **idempotent** -> the file isn't reloaded again.
You can add `FORCE = TRUE` to ignore metadata on which file was loaded, resulting in duplicates, or you can PURGE files after loading, removing them from the stage (also saves on some storage). PURGE can be applied to the SET_COPY_OPTIONS attribute on a table, or definined directly in the COPY INTO statement.
- [Data Loading Considerations](https://docs.snowflake.com/en/user-guide/data-load-considerations-load)

#### Tasy_bytes guided file
This file demo's a work flow, in order to analyse and answer questions regarding tasty_bytes (fictional) food truck company and its data.

- Create DATABASE (as SYSADMIN / lowest role with 'create database privilege)
- GRANT ownership / all / usage etc on DATABASE to desired role, *PUBLIC schema not owned by grantee*
- Using role , create SCHEMA's to use, FILE FORMAT & STAGE
    - **List files in stage --> Get an idea on best size warehouse to use for data loading [Parallesism in warehouses](DE_foundation_notes.md#optimising-snowflake-compute-resources)
    - Our bucket contains 584 files, most of which belong to either `order_detail` or `order_header`, we could try to optimise
- Create TABLES & VIEWS
-  COPY INTO statement for **each relevant bucket**
    - Franchise table = files in `@tasty_bytes.public.s3load/raw_pos/franchise/` folder
    - Location table = `@tasty_bytes.public.s3load/raw_pos/location/` folder

```
-- Code to isolate unique names (exclusing suffix and date / identifiers (0_0_1 , 3_1_0 , etc...))

LIST @tasty_bytes.public.s3load;

SELECT  REGEXP_REPLACE(SPLIT_PART(SPLIT_PART("name" , '/' , -1) , '.' , 0) , '[^A-Za-z]' , '') as fname_unique , COUNT(*)
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
GROUP BY fname_unique;
```

### Ingestion from other Data Systems
Sometimes you will want to load data from entirely different data systems (not cloud storage but different platforms and databases) which you might not have direct access to.

Snowflake provides **native connectors** allow native integration of 3rd party systems and database without the need to manually integrate against API endpoints. Data automatically refreshes at the desired frequency. Many of the connectors are in the form of **Snowflake Native applications** available on the **Snowflake Marketplace** 

How:
- Data pane --> Add Data --> Select connector / More connectors
- Data Products --> Marketplace

[About Connectors](https://docs.snowflake.com/en/developer-guide/native-apps/connector-sdk/about-connector-sdk)
[Available Connectors](https://other-docs.snowflake.com/en/connectors)


## Module 3 -> Data Transformations

### Transformations with SQL
Build a pipeline with SQL to track anamylous data in **Tasty Bytes** data set that we loaded in *Module2*.
    Problem Statement : Sales in Hamburg, Germany Tasy Bytes division ghave dropped to 0 for a month

See `Module3_Data_Transformations\hamburg_sales.sql` file for some basic transformations to explore data. We looked at average temperature but concluded that the temperature isn't a likely candidate. We then looked at windspeed and saw average speeds between 30 and 70 mph throughout february. This could **possibly** explain the reduced sales in Hamburg.

- Isolate sales data for february and create a view
- Do some exploratory analysis, investigating different potential factors
    - *SELECT , FILTERING , GROUPING, native functions
- Create a view based on our best hypothesis so far (wind speed)

### Transformations with Snowpark
**Note**
Snowflake offers 3 main API's (and an ML one also):
- Snowflake Python API's --> Manage  core resources : account and database objects
    - [Snowflake Python API](https://docs.snowflake.com/en/developer-guide/snowflake-python-api/snowflake-python-general-concepts)
    - [Snowflake Python API reference](https://docs.snowflake.com/en/developer-guide/snowflake-python-api/reference/latest/index)
- Snowpark API --> Develop data transformations, file processing etc.. next to your data using non-SQL languages using Dataframes
    - Brings the code to the data rather than data to the code
    - [Snowpark API](https://docs.snowflake.com/en/developer-guide/snowpark/python/index)
    - [Snowpark API reference](https://docs.snowflake.com/developer-guide/snowpark/reference/python/latest/snowpark/index)
- Snowflake Connector --> SQL driver to connect to snowflake and execute SQL statements using a Python (or java ...) client.
    - [Snowflake Connector for Python API](https://docs.snowflake.com/en/developer-guide/python-connector/python-connector)


Snowpark is a Snowflake library and API, that allows developers to write and execute code using some familiar programming languages such as **Python, Java , Scala**. With local development, code is written by **client-side libraries** , and is then interpreted by the Snowflake Query translator, and sent to snowflake using Snowflake Connector for Python API. Once in snowflake, Server side runtimes then processes the snowflake query request using SNowflake SQL engine inside a secure sandbox (hooked up to anaconda library of snowflake approved python packages).
- Configurable runtimes (e.g. choose Python verison, etc..)
- Dataframe API

You can write Snowpark code as:
- Scripts (.py) , load them into a stage and
- Snowflake Notebooks or Snowflake Python worksheets
- Snowflake Extension for VS Code + Snowflake CLI

The `Module3_Data_Transformations\hamburg_sales_snowpark.ipynb` notebook is designed to be loaded into a Snowflake Notebook and executed there. Snowflake Notebooks allows combinations of SQL , Markdown and Python code (+ streamlit) to be executed in the same session and co-located all together **good for pipelines and concrete logic**

**Key points in Notebook**
Notebooks have implicit access to the current session, therefore we can use the `get_active_session()` function. If developing locally, you will need to define a `config.toml` or `connnecitons.toml` file (or use snowflake extension) and then use the `Session.builder.config(**kwargs).create()` or `___.getOrCreate()` methods

- Access tables using `session.table()` method
- Write tables or view using `snowpark_df.create_or_replace_view/table({name})` method

### Computations with User Defined Functions
UDF's are typically created to perform a specific calculation and return a specific result. There are 2 main types of UDF's:
- scalar UDF -> returns one output row for each input row
- Tabular UDF (UDTF) -> Returns one or more rows for each input row

You can define UDF's with many different supported languages. UDF's require a function definition (name , inputs, return type) and function logic.

We have defined some scalar UDF's in `Module3_Data_Transformations\udf_temp_length.sql` file, and then used them to query and create VIEWS in the `Module3_Data_Transformations\hamburg_sales_expanded.sql` file. These files were copied into Snowflake worksheets and executed

### Efficient Transformations with Streams
Snowflake STREAMS are objects with **track changes** on tables (or views) to which they point --> (**CDC like**). In the transaction history for a table, a **stream offset** is located between 2 table versions. Querying a stream returns the changes caused by transactions committed after the offset and at or before the query time.

Querying STREAMS will return the data that has been changed, plus extra **metadata columns** describing time and action on the tables (INSERT, UPDATE, ...)
- `metadata$action` = DML operation (INSERT , DELETE)
- `metadata$isupdate` = If part of an update statement (INSERT + DELETE actions)
- `metadata$row_id` =

The stream **offset** is only advanced when the stream is used in a DML statement. The new offset is set a the end of the DML transaction, and the value equals the beginning timestamp of the DML transaction.
- An explicit transaction (BEGIN ... COMMIT) around a stream **locks** it so that DML statements on the source object are not reported to the stream until the transaction is committed.
- Streams have **no fail-safe or time-travel retention period**, the metadata is lost if the stream is dropped.
- A stream becomes stale when the offset falls outside the data retention period for its source table (or underlying tables for view) 
    - Historical and unconsumed change records are no longer accssible, requires recreating the stream.
    - Chefck staleness of a stream using DESCRIBE STREAM or SHOW STREAMS --> STALE_AFTER column.
    - Avoid stale streams by regularly consuming records with DML statements before its STALE_AFTER timestamp
- Recommended to create independent stream for each **consumer** of CDC records.

```
CREATE OR REPLACE STREAM tasty_bytes.raw_pos.order_header_stream 
ON TABLE tasty_bytes.raw_pos.order_header;
```