# SNOWFLAKE LEVEL UP

# Level Up Series - First Conepts

## First Concepts(1)
Snowflake's unique architecture is what sets it apart from other platforms. It was built **entirely** for the cloud.
It's five layer design allow businesses to run multiple workloads with ease, scale as needed and automate crucial functions (security, optimisation) :
- **Storage** 
    + Structured , Semi-Structured & Unstructured data
- **Compute** 
    + CPU (scale up/down & in/out), GPU , Containers
    + SQL , Python , Java , Scala
- **Cloud Services** 
    + Horizon 
    + Managed Metadata 
    + Administration & Availability 
    + Optimisation performance 
    + Security & Compliance
- **Cortex AI** 
    + Models (ML & LLM's)
    + Chat API's
    + Studio
- **SnowGrid** 
    + Cross Region & Cross Cloud

Snowflake Data Cloud empowers organisations to share & exchange Live **data , apps and models** across regions, departments and external partners, with access to *Snowflake Marketplace* providing more thrid party data to enrich data assets.


Key offerings:
1. Snowpark : Create and manage data pipelines with popular programming languages 
2. Streamlit : Build interactive apps and dashboards with live data
3. Cortex AI : Rapidly build complex AI models , analyse data / sentimetn with LLM's
4. CoPilot : AI powered assistant built into the paltform, secure with your data and queries
5. Document AI : Easily extract information from documents like PDFs and images
6. Cortex Analyst : Lets you interact with your data using plain text language
7. Cortex Search : Lets you easily search information from large sets of unstructured documents

---

## Snowflake Key Concepts & Architexture (2)

Traditional Data Warehouses have tightly copuled compute , storage & DB services, and typically follower either *shared disk* or *shared nothing* architecture.

**Shared Disk Architecture**
Multiple compute nodes (resources) access data saved on a centralised, shared storage system.
Enables Data Sharing and Fail-over capabilties

**Shared Nothing Architecture**
Data is distributed evenly and stored locally across the compute nodes allowing scalability & performance.

Snowflakes **Multi-Cluster Shared Data Architecture** Combines the benefits of both shared disk and shared nothing architecture.
Services layer manages metadata and security, compute layer handles processing and contains some storage, and the cloud acts as the shared disk.

Snowflake physically separates but logically integrates storage, compute and services layer allowing each to be scaled independently and nearly instantly.

#### Storage layer
Where all data stored and resides in a scalable cloud storage service
When data is loaded into Snowflake, snowflake reorganises the data into its **internally optimised, compressed, encrypted columnar format** stored in multiple __**micropartitions**__

Data is encrypted both at **rest** and in **transit**!!

Storage is charged at a **per TB** rate, depending on region and cloud service provider

#### Compute layer
Where Snowflake executes tasks like data loading, querying, pipelines / transformations & machine learning or AI models using virtual warehouses

Each virtual warehouse is a Massively Parrell Processing (MPP) Cluster of independent compute resources able to scale up/down (more powerful compute) or in/out (add more MPP clusters for concurrency)

General compute is charged on a **per Credit** basis, which is determined by the size of the warehouse, total warehouse activity time & price per credit in the region and cloud provider.


#### Cortex AI
A Suite of AI features that used LLM's to understand unstructured data, answer free form questions and provide intelligence assistant and search.

#### Cloud Services Layer
*Brain Layer* is a colleciton of services that coordinate and execute activites across the paltform using virtual warehouse.
Services managed in this layer include:
- Authetnication 
- Infrastructure management 
- Metadata mangement
- Query parsing &optimisation
- Access Control

The cloud services layer is **fully maintained** by Snowflake and retains metadata on how data has been used.

Connect securely to Snowflake via:
- SnowSight
- SnowSQL
- SnowCLI
- JDBC / ODBC drivers
- Snowflake SQL REST API 
- Third party connectors

Cloud services layer removes the need for manual software updates, security , server management, storage limitiations and resource management.
#### SnowGrid
Allows users to collaborate on the same data regardless of teh cloud and region each team member is using.
---

## Data Loading 

In SNOWFLAKE, there are 4 main ways to load data:
- **Snowsight** UI
- **SQL** commands and SnowSQL
    - SnowSQL is a CLI for interacting with your snowflake account
- Auto Ingest using **Snow Pipe**
- 3rd party tools

### Staging data

Typical workflow to load files into Snowflake:
1. Prepare / download files to local machine
2. PUT files into a Snowflake **stage**
    - Interal stages = User `@~`, Table `@%`, Named `@`
        + User & Table stages exist by default
        + Named stages must be defined
    - External stages = Named
        + External stages point to locations / repositories on cloud storage providers, and require a url (path) and access credentials to the cloud storage.
3. Load files using appropriate file format.
    - Structured : CSV , TSV
    - Semi-Structured : JSON , Parquet, Avro , ORC , XML

#### Stages Examples
[CREATE STAGE docs](https://docs.snowflake.com/en/sql-reference/sql/create-stage)
```
# Internal Named Stage
CREATE OR REPLACE STAGE stage_name
    ENCRYPTION = (ENABLE = TRUE/FALSE)
    FILE_FORMAT = file_format_name
    DIRECTROY = (ENABLE = TRUE/FALSE)
```

```
# External Stage
CREATE OR REPLACE stage_name
    URL = 'storage_location_path'
    STORAGE_INTEGRATION = storage_integration_name 
    ENCRYPTION = (ENABLE = TRUE/FALSE)
    FILE_FORMAT = file_format_name
    DIRECTROY = (ENABLE = TRUE/FALSE)
```

#### File Format
[CREATE FILE FORMAT docs](https://docs.snowflake.com/en/sql-reference/sql/create-file-format)
```
CREATE OR REPLACE FILE FORMAT format_name
    TYPE = [CSV , JSON , PARQUET, AVRO , XML , ORC]
    COMPRESSION
    RECORD_DELIMITER
    FIELD_DELIMITER
    FIELD_OPTIONALLY_ENCLOSED_BY
    TRIM_SPACE
    SKIP_HEADER
    STRIP_OUTER_ARRAY
```

In Snowsight, you can use the UI to load files into a stage. For SnowSQL CLI, we instead use the PUT command.
* `PUT file:///file/path @stage_name/folder`
Files are automatically **Copied** , **Encrypted** and **Compressed (.gz)** before being staged. Encryption and Compression formats are configurable.

---

### Loading Data

To load data from the stage into a table, we need to use the `COPY INTO` command. Before copying the data, it is best practice to test the file format created by querying the data-files **before loading**
A  User defined virtual warehouse is **required** to execute the `COPY INTO` command.

> `COPY INTO`  is a versatile command used to COPY data from one locaiton to another. It can be used to copy data from a stage into a table, from a table to a stage, or even from one stage to another


```
SELECT $1 , $2 , $3 ...
FROM @stage_name [/file]
(FILE_FORMAT => format_name)
[FILES = ()
 PATTERN = '*.csv']
```

Once the file format behaves as expected, we can load it into our table. Stages may or may not be created with a built in file format. If none exists or override default stage-file-format, we can specify the one we want to use. 

Snowflake supports data transformations during a `COPY INTO` command:
- Columns reordering / omission
- Casting

For best performance, aim to keep file sizes between `100 MB` and `250 MB`
- Files too small : Choking threads but not using the most of compute power of each thread
- Files too large : Not distributing file load over threads in the warehouse (XS warehouse = 8, S warehouse = 16 ...)

In General, the `COPY INTO` command updates metadata on which files have been loaded succesfully. Rerunning `COPY INTO` again won't reload data, provided it is less than **64 days old**
[COPY INTO idempotent](https://docs.snowflake.com/en/user-guide/data-load-considerations-load)

[COPY INTO docs](https://docs.snowflake.com/en/sql-reference/sql/copy-into-table)

```
COPY INTO table
FROM @stage_name / (stage_query)
FILE_FORMAT = (FORMAT_NAME = format_name)
```
Loads are completed in a **single** transaction.

There are many considerations to be aware of to maximise efficiency and reduce costs when loading data in snowflake
+ Use separate warehouses for loading data and querying data

[Data Loading Considerations](https://docs.snowflake.com/en/user-guide/data-load-considerations)

### SnowPipe

SnowPipe is another form of ingesting data. It is best used when a cloud bucket receives new files regularaly which need to be ingested. SnowPipe automates the ingestion of the files as soon as it lands in a stage, and uses Snowflake managed serverless compute resources with automatic scaling.

There are 2 main ways of linking SnowPipe to files to be ingested:
- Automated Snowpipe using cloud messaging service
- Calling Snowpipe REST endpoints with a list of files

```
CREATE OR REPLACE pipe_name 
    AUTO_INGEST
    [INTEGRATION / AWS_SNS_TOPIC]
    AS
        (COPY INTO ____
        FROM @stage_name
        FILE_FORMAT = (FORMAT_NAME = format_name))
```

SnowPipe charges **per file ingestion**. Hence it is best to optimise file size / pre-processing before loading into Snowflake to reduce costs and maximise efficiency.

## Resource Monitors (4)
Managing Cloud resources effectively is essential to control costs and maintain performance.
`RESOURCE MONITORS` are powerful tools designed to help track and manage credit consumption across warehouses or the account as a whole.

Credits consumed depends on 3 main factors:
- Number fo warehouses in use
- Size of warehouses in use
- Active time of warehouses

Resource Monitors are used to monitor and control credit usage such as sending alert notifications or suspending the warehouses from further use until quota time limit expires or resource monitor changed.

Actions:
- Notifty : Only notify credit consumption approaching / reached a limit
    - Can send multiple notifications at different credit consumption amounts.
    - Alter notificaitions are *suspended* by default and must be enabled in preferences settings
- Notify & Suspend : Notify and Suspend associated warehouses after completion of any currently execting query
- Notify & Suspend Immediated : Notify and Immediately cancel any queries in associated warehouses


Rules:
1. By default, Resource Monitors can **only** be applied at the **administrator level**
2. 1 resource monitors can be applied to 1 or **many** virtual warehouses, but each warehouse can only have 1 resource monitor
3. When a resource monitor is applied to many warehouses, the **same threshold limit** is applied to all (additive across warehouses)
4. An Account Level resource monitor **will not** override an individual resource monitor assigned to an individual warehouse

To resume a warehouse that has been suspended due to threshold:
- A new monthly billing cycle begins
- Credit Quota increased
- Credit Threshold increased
- Monitor is dropped / removed from the warehouse

Resource Monitors do not precisely control the usage, and it is recommended to have a buffer at ~90% to give some leeway.

```
USE ROLE ACCOUNTADMIN;

CREATE OR REPLACE RESOURCE MONITOR limit1 WITH CREDIT_QUOTA=1000
   TRIGGERS ON 50 PERCENT DO NOTIFY
            ON 75 PERCENT DO NOTIFY
            ON 100 PERCENT DO SUSPEND
            ON 110 PERCENT DO SUSPEND_IMMEDIATE;

ALTER WAREHOUSE wh1 SET RESOURCE_MONITOR = limit1;
```

## Snowflake Ecosystem(5)
Snowflake and trusted partners provide a range of tools to help move, transform and extract value from data.

**Snowflake**
- SnowSQL
- SnowCLI
- Snowpark
- Snowpark Container Services
- Snowflake Notebooks
- Snowflake Streamlit
- Snowflake Migration Accelerator & Snow Convert

**Third Party Tools**
- Ingestion & Transformation
    - Fivetran
    - Matillion
    - Airbyte
- Modelling
    - DBT
- Reporting
    - Power BI
    - Tableau

**Connection to tools**
- JDBC drivers
- ODBC drivers

**Snowflake Partner Connect**
(SnowSight - AccountAdmin) : Data Products -> Parnter Connect

Snowflake Partner Connect lets youe asily create trial accounts with selected Snowflake partners and integrate these accounts with Snowflake. Good for trying 3rd party tools and services
[Snowflake Partner Connect](https://docs.snowflake.com/en/user-guide/ecosystem-partner-connect)
[Ecosystem](https://docs.snowflake.com/en/user-guide/ecosystem)

## Accounts & Assurances (6)
Managing Accounts is about controlling access to data and pipelines and keeping it secure. Leverages `ROLES` and permissions (`PRIVILEGES`) and using key security features.

Accounts
A Snowflake Account is the key to your entire Snowflake Environment. You can control who gets access to data through the account.
Snowflake Accounts are **tied** to a specific region and cloud-provider. Each account is uniquely identified and managed to ensure proper access and configurations across cloud-platforms.

SNowflake's Access Control Framework combines aspects from Role Based Access Control (RBAC) and Discretionary Access Control (DAC)

- RBAC
    - Access **privileges** are assigned to **Roles**
    - ROles are assigned to **Users**
- DAC
    - Each object has an `OWNER` who can in turn grant access to that object to other Users / Roles

**Principle of Least Privilege**

> Securable object : An entity to which access can be granted. Access denied without appropriate privileges
> Role : An entity to which privileges can be granted. Roles are in turn assigned to Users. Roles can also be assigned to other Roles creating a Role Heirarchy. Higher Roles inherit permissions from child Roles.
> Privilege : A defined level of access to an object. Multiple distinct privileges can be used to control granularity of access
> User : A user identity recognised by Snowflake, application or person.

[Access Control Framework](https://docs.snowflake.com/en/user-guide/security-access-control-overview#label-role-hierarchy-and-privilege-inheritance)

When setting up an account, you must choose a Snowflake edition , a cloud region and a cloud host. Compute and storage are hosted by the cloud vendor, but managed by Snowflake Cloud Services layer. You are only billed directly by Snowflake, not by the hosting cloud provider.

Choosing region close to account usage is recommended to reduce latency, as well as potential data protection (not leaving the country). Each region provides Availability Zones which ensure replications of data for high availability in case of one fail-over.
Snowflake provides options for replicating data across regions and cloud paltforms in case of fail-overs.

Snowflake keeps track of everything that happens in the Account. You can query who accessed what data and when for Monitoring and Auditing purposes

[Replicating Across Regions](https://docs.snowflake.com/en/user-guide/secure-data-sharing-across-regions-platforms)

[Managing Accounts in Organisation](https://docs.snowflake.com/en/user-guide/organizations-manage-accounts)

## Object Heirarchy (7)

- Organisation : The highest level in Snowflake's hierarchy, comprised of one or more Snowflake Accounts
- Account : An Account represents a single Snowflake deployment and includes all data , users, roles and settings. An organisation can have any number of accounts. Each account is in a single region and cloud provider, with its own unique URL.
- Database :  A logical object within an account used to organise your data. Can hold  multiple schemas and is designed to group related data. Can be replicated to other accounts but cannot span multiple accounts.
    - Schema : A logical object within a database to hold tables , views , stages, sequences and other objects related to the data within the schema. Schemas can be replicated across accounts but cannot span multiple accounts
    - Table : An object to hold structured and semi-structured data.
        - Permanant , Transient, Temporary , Dynamic , External, Event , Iceberg , Hybrid
    - View : Allows the result of a query to be accessed as if it were a table. *A matieralised view **does** store the underlying results of a query*
        - Secure views are specifically designed for data privacy, to limit access to sensitive data and DDL that should not be exposed to all users of the underlying table.
    - Stage : A 'storage location' used for loading and unloading data files. Internal Stages used for local data or organising by User / Table. External stages used to access data in an external cloud storage.
    - Streams : Track changes (CDC) to data in tables
    - Tasks : Enable orchestration of set logic
    - Pipes : Enable auto-ingestion of files from external cloud storage.
    - File Formats : Store file structure and settings for reading files
    - Functions : Stored Atomic logic to work on data
    - Stored Procedures : Stored Complex logic to affect a change in data
    - Sequence : An incrementer for creating monotonically increasing sequences.

A container is an object that holds and logically organise other objects.
An object refers to any entity that can **store** or **manipulate** data.

All objects can have **pirvileges** applied to them to manage access control.

## Backup & Recovery (8)
Backup & Revocery is important in order to resolve mistakes and issues. Backup is a copy of your data and accessed separately. Recovery is the process of restoring lost or damaged data.

*Disaster : Natural Disaster, Man-Made , Utility Failures, Cyber attacks, Human Error*

Snowflakes Replication and Failover functionality to ensure seamless continuity via Account replication and Client redirect.
- Account Replication : Replicates important account-level information such as Users, Roles and Security settings
- Client Redirect : Redirects Snowflake connections to Snowflake accounts in different regions (continuity , disaster recovery, migration to new region). Uses a Snowflake Connection object which stores a secure connection URL that interacts with Snowflake Client 
[Account Replication](https://docs.snowflake.com/en/user-guide/account-replication-considerations)
[Client Redirect](https://docs.snowflake.com/en/user-guide/client-redirect)
Used to handle and support business continuity scenarios.

- Planned failovers : test to ensure backup and recovery processes work
- Unplanned failovers : use failover account when a real failover occurs
- Migration : Migrating account to a new region or cloud platform
- Multiple readable secondaries : Replicated accounts across regions & cloud platforms 
[Business Continuity](https://docs.snowflake.com/en/user-guide/replication-intro)

|Failure Type| Description | Snowflake Features|
|------------|-------------|-------------------|
|User Error  |Mistakes     |Time Travel , Fail Safe , Zero Copy Cloning (test / dev backup)|
|Single Instance Failure| Hardware or System Error| Triple redundancy , Automatic Query retries|
|Zone Failure| Single zone availability loss |Availability Zones (AWS, GCP), Availability Sets (Azure)|
|Region Failure|Multiple zone availability loss|Cross-region account replication and failover|
|Multi-region failure|Cloud provider loss of availbility in multiple zones|Cross cloud Account replication failover|

**Time Travel**
Effectively a *Rewind* button, you can look at previous versions of your data within a given data retention time. Micropartitions in time-travel contribute to storage costs.
[Time Travel docs](https://docs.snowflake.com/en/user-guide/data-time-travel)

**Retention Period**
Time Travel keeps data for 1 day by default for **Standard Edition** or up to 90 days for **Enterprise Edition**

**Fail Safe**
Acts as an emergency backup when Time Travel is no longer available. Provides an extra 7 days to recover lost data. Micropartitions in fail-safe also contribute to storage costs. Contact Snowflake for help with fail-safe

**Zero-Copy Cloning**
Create exact copies of data instantly **without** using extra storage right away. Takes a *Snapshot* of a Table or Database and create a derived Copy of that object which initially shares the underlying storage (until changes made to **cloned object**)
[Cloning](https://docs.snowflake.com/en/user-guide/object-clone)


# Level Up Series - Performance

## Query History & Caching
Query History and Caching can be leveraged to optimise performance and reduce costs.
Snowflake retains a complete query history on the account while caching mechanisms store frequenty accessed data and results for faster retreival.

**Query History**
Snowflakes Query History acts as the systems memory, logging  every query executed in the account in the last year by Users, Applications or by the Cloud Service Layer.
Snowight displays the query history for the last 14 days

Usefule to monitor:
- query performance
- resource usage
- reviewing user activity

Key information from query history:
- `QUERY_TEXT` : Stores the SQL executed
- `EXECUTION_STATUS` : Indicates success or failure of query
- `USER_INFORMATION` : Shows who executed the query
- `TIMING` : Tracks when the query started , ended and duration
- `RESOURCE_USAGE` : Displays virtual warehouses used and data scanned during query execution
- `MICRO_PARTITIONS` : Tracks the total number of micro-partitions and the number of them scanned
- `PERCENTAGE_SCANNED_FROM_CACHE` : Percentage of query data that came from the warehouse cache
- `SPILLAGE` : Shows whether local or remote spillage occured. Spillage = when queries are too large to fit in memory.

Can view query history in Snowsight(14 days) or using the `SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY()` or `DB.INFORMATION_SCHEMA.QUERY_HISTORY()` secure views. You can filter on any number of the columns in the query_history view, such as user, execution status, warehouse, bytes scanned, date, duration , partitions scanned, partitions total, rows processed ...

To identify whether **pruning** occurred, divide partitions scanned by total partitions.

```
SELECT QUERY_ID, QUERY_TEXT, EXECUTION_STATUS, START_TIME
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE EXECUTION_STATUS = 'FAILED'
AND START_TIME > DATEADD(HOUR, -24, CURRENT_TIMESTAMP());
```
[Monitor Query History](https://docs.snowflake.com/en/user-guide/ui-snowsight-activity)


#### Micro-partitions & Data Clustering
Traditional data warehouses rely on static partitioning of large tables to enable performance and scaling. A **partition** being a unit of management that is manipulated independently using specialised DDL

Snowflake implements a powerful and unique form of partitioning called **micro-partitioning**

All data in Snowflake tables is autmatically divided into micro-partitions. Tables are micropartitioned using the ordering of the data as it is inserted / loaded.

    Micro-partition = Contiguous units of storage

Each micro-partition contains between 50 MB and 500 MB of uncompressed data. Groups of rows in tables are mapped into individual micro-partitions, organised in a columnar fashion. This size & structure allows for extremely granular pruning of large tables during query optimisation (milllions of micropartitions)

Snowflake stores metadata about all rows in a micropartition including:
- Range of values for each column in micropartition
- Number of distinct values
- Additional properties for optimisation and processing

Micro-partitions can overlap in their range of values, which combined with uniform small size helps prevent skew. Columns are stored **independently** within micro-partitions - only columns referenced in the query are scanned. Columns are also compressed individually within micro-partitions, with Snowflake automatically determining the best compression algorithm.

##### Query Pruning 
Micro-partitioning metadata enables precise pruning of columns in micro-partitions at query run-time.
    e.g Query with a filter that accesses 10% of values within range should scan 10% of micro-partitions.
Snowflake uses columnar scanning of partitions so that an entire partition is not scanned if a query only filters by one column. The closer the ratio of scanned micro-partitions and columnar data is to the ratio of actual data selected, the more efficient the pruning.

Not all predicates expressions can prune - subquery predicates cannot prune even if it returns a constant.

##### Data Clustering
Typically Data stored in tables is sorted on natural dimensions (data, location). As data is loaded in Snowflake, clustering metadata is collected and recorded for each micro-partition created during the process. Snowflake then leverages this clustering metadata to avoid scanning unnecessary micro-partitions.

> rows divided equally across multiple micro-partitions (as data is loaded in)
> within each micro-partition, data is sorted and stored by column

Snowflake Actions:
1. Prune micro-partitions not needed for the query
2. Prune by column within remaining micro-partitions 

Snowflake maintains the following metadata for micro-partitions:
- Total number of micro-partitions in the table
- Number of micro-partitions containing values that overlap (in a specified subset of columns)
- Depth of the overlapping micro-partitions

Clustering depth measure the average depth (1 or greater) of the overlapping micro-partitions. The **smaller** the depth, the better clustered the table is with respect to the specified columns. Can be useful to monitor the clustering health of large tables and determine if it would benefit from a clustering key.

### Caching
Caching is the process of reserving results in local memory for fast retreival later on. Snowflake can cache the data used in solving queries, the result sets of queries or metadata information.
Leads to faster performance and cost-savings as less time is spent on computing the results again.

__**Auto-Suspenion of warehouses**__
Auto-Suspension of warehouses is good to save costs on unused active warehouses. However, when a warehouse is suspended, its **warehouse cache** is cleared which could slow down subsequent queries.

__**Query Profiling**__
Query profiling helps determine whether queries are benefitting from caching. Was the data pulled from query result cache, warehouse cache or slower cloud storage.

#### Types of caches

__**Query Result Cache**__
This stores the result of a query for up to 24 hours. If the same query is run again without underlying changes to the SQL, Snowflake uses the cached result instead or reprocessing the query. The counter is set back to 0 each time the query is re-run. A query result cache older than 31 days is **purged** from the system.
*Queries must be identical, including capitalisation of the SQL*

__**Warehouse Cache**__
This local cache stores table data in the warehouse's SSD storage. Queries running on active warehouses can benefit from cached data if requesting similar dataset mutliple times.

__**Snowflake Metadata Cache**__
Held in the cloud services layer and caches metadata 

[Caching article](https://community.snowflake.com/s/article/Caching-in-the-Snowflake-Cloud-Data-Platform)
[Tips for query tuning](https://articles.analytics.today/boost-your-snowflake-query-performance-with-these-10-tips)

## Context(2)
In Snowflake, context refers to the settings that define how your SQL queries and commands are executed. This includes your role (what you're allowed to do), warehouse (computational resources), database, and schema (data structure). 

__**Role**__
Your Role determines what objects you can view and access and what actions you can perform on other Snowflake objects.

__**Warehouse**__
Warehouse determines the amount of compute resource available. Larger warehouses = more compute but also cost more.

__**Database & Schema**__
Database & Schema determine which data is accessible. Setting the correct database and schemas when querying tables or loading data from stages is important to ensure you are working with the correct data.

SNowflake provides numerous context functions to identify current context
```
CURRENT_ROLE()
CURRENT_WAREHOUSE()
CURRENT_DATABASE()
```

# Level Up Series - Snowpark Python

## Getting started Snowpark Python(1)
Sowpark is a developer framework built inside Snowflake, allowing developers to use other programming languages to interact directly with Snowflake.

Snowpark consists of a **client-side library** with a **server-side sandbox**. Can develop in familar languages but leveraging Snowflakes storage and compute.

__**Client-Side Library**__
The clinet-side library contains all the necessary tools, modules, packages and commands necessary for writing Python code.

__**Server-Side Sandbox**__
The server-side sandbox is a secure, isolated space Snowflake provides in its servers. When execute Snowpark Python code, it is executed in the sandbox. Therefore processing uses Snowflakes powerful compute instead of the developers compute resources. It also keeps the processing of data inside Snowflakes secure environment.

#### Features and Capabilities

- Dataframes : Snowpark offers dataframes to represent tables, views and queries. Snowflake translates the Python Dataframe transformations automatically into SQL queries for processing.
- Elastic compute : Use of server-side sandbox allows use of Snowflake elastic compute for Snowpark processing.
- Custom Code : Snowflake lets users define custom UDF's to perform tasks in python.

#### Using Snowpark
There are 3 main ways to begin using Snowpark Python 

__**Snowsight**__
Snowsight offers Python worksheets and Snowflake Notebooks natively.

__Pros__
- No need to install packages, create virtual environments, general setup or manage `snowflake-snowpark-python` locally.
- Can deploy Python worksheet code as a Stored Procedure directly from Snowsight
- Worksheets can be shared with other users

__Cons__
- Code running in Snowsight by default has more restricted external network access than code running in a local environment
- Code can interact with stages for file operations but not with your local file system
- Doesn't offer linting & debugging , git integration or customisation as IDE

__**Visual Studio Code (or other IDE)**__
Free and popular IDE

__Pros__
- Familar environment with rich linting & debugging, git integration and extensions (such as Snowflake Extension)
- Can integrate with package managers for precise control of interpreter and package versions. Helps with complex package dependencies
- Work with local files, integrate local data sources and manage local configurations and credentials securely

__Cons__
- More complex setup, researching and installing the correct extensions and packages


__**Jupyter Notebooks**__
An open-source IDE with a modular coding & markdown UI.
Similar to Snowflake Notebooks but a bit more robust (older and mature) with more local control, flexibility for external integrations and offline capabilities.


## Connect to Snowflake with Snowpark (2)

A `Session` object play the role of a birdge between a python applciation and your snowflake account. It will contain the your user-credentials as well as the details of the snowflake account you wish to connect to.

*Note there are 2 main ways to connect to Snowflake via Python, either using a connection parameters dictionary, or leveraging a TOML file in ~/snowflake/config.toml containing the connection parameters*

```
# import the necessary snowflake packages into you local development environemnt
pip install snowflake-snowpark-python

my_snowpark.py

from snowflake.snowpark.session import Session

connection_parameters = {
    "account": "{account_identifier}",
    "user" : "{users}",
    "password" : "{password}",
    "role" : "{role}",
    "warehouse" : "{warehouse}",
    "database" : "{database}",
    "schema" : "{scehma}"
}


def create_session():
    session = Session.builder.configs(connection_parameters).create()
    return session
```

Snowflake only requires you to provide username, password and account identifer information to set up a session object in Python, however it is often handy to have set roles and warehouses as well.

## Dataframes in Snowpark (3)
Datarames are 2 dimesnional objects representing columns and rows of loaded data or the result of a query.
Dataframes support 2 main types of operations:
- Actions
- Transformations


Action's provide information about the dataframe, and when invoked, the dataframe is evaluated and the corresponding SQL statement is derived from the dataframe and sent to the server, **immediately returning** results (*not lazily evaluated*)
- `show()`
- `collect()`
- `count()`

Transformations describe the manipulations to be performed on the dataframe. Transformations are **lazily** evaluated, meaning that no data is queried and transformed until an **Action** is called, instead a computation plan is created.
- `filter()`
- `sort()`
- `agg()`

```
table_data = session.table('TABLE_NAME')

query_data = session.select('SQL STATEMENT')
```

## Snowpark in python worksheets (4)

Snowflake offers Python worksheets inside Snowflake Snowsight to develop applications and solutions with Snowpark. Python worksheets handle the connection automatically, and also provide a certified set of common packages out of the box within Snowflake Anaconda library. You can also **import custom** python files that have been uploaded to stages.

Python worksheets can also be shared with other developers in your team for collaboration. A function `main(session : snowpark.Session)` acts as the **default** entry point for code execution, this can be changed in the worksheet context.
*Partial or incremental code execution is not supported*

- Results : This tab displays the result, type of result may need to be changed in python worksheet context if a different type object is returned from `main()` (Variant , String , Table)
- Output : This tab acts like a terminal displaying print statements, show() commands and error messages
- Chart : This tab

**Deploy**
The deploy button controls the deployment of the Python worksheet as a stored procedure. When developing ,debugging and executing your snowpark code in a python worksheet, Snowflake is running the code as an **anonymous procedure**

__**Python in Snowflake Notebooks**__
Snowflake Notebooks are interactive cell-based development environments integrated into Snowsight. Allows creating, executing and sharing documents with love code, equations, visualisations and narrative text, with both SQL & python.

- Notebook
    - First class schema level object, therefore can be run programmatically -> `EXECUTE NOTEBOOK`
    - Securable objects via RBAC
    - Can be production ready executables in their own right
    - 'Require' a dedicated warehouse to manage state and interactivity -> (additional compute costs when active)
- Worksheet
    - Not a first class schema level object, cannot be run programmatically, soley through the UI
    - Non securable (although shareable)
    - Typically converted into a Stored Procedure
    - No need for a dedicated warehouse


## Python UDF's in Snowpark
A UDF is a User Defined Function. The UDF execute custom logic on datasets stored in Snowflake, extending functionality that are not natively supported by Snowflake's native SQL capabiltiies.
Snowflake also supports *named* & *anonymous* UDF's for each type of UDF

Snowflake offers 3 types of UDF's:
- Scalar UDF
    - Operate on a row by row basis & return a single value per row
    - Named UDF
        - Defined with the `@udf()` decorator
        - Permanent : Available across the database in other sessions
        - Temporary : Only available within the current session
    - Anonymous UDF
        - Created with the `udf()` function
        - Typically uses *lambda expression*
- Tabular UDF
    - Return a result set (0+) rows per input row, or for a batch of input rows.
    - Table functions can be used in a `FROM` clause, `JOIN` or `APPLY` clause of any query, but cannot be subject to DML statements.
- Vectorised UDF
    - Optimised function for use with Pandas. Accepts a batch of input rows. Both **Scalar** and **Tabular** Vectorised UDF's allowed
    - Optimsies processing time and resource usage
- Aggregate UDF (SQL only)
    - Does the opposite of a UDTF , aggregates multiple input rows into a single output row


Snowflake UDF's can read data directly from static and dynamic file sources. They can also use functions and classes from other python packages to enhance analyses and processing. You can develop UDF;s using python source files to ensure modularity and maintainability.
```
# named scalar UDF example

@udf(name='capitalise_scalar' , is_permanent = True , stage_location = @my_stage , replace=True)
def capitalise_scalar(s : string) -> str :
return s.capitalise()

# anonymous scalre UDF example
capitalise_temp = udf(lambda s : s.capitalise() , return_type = StringType(), input_types = [StringType()])
```

## Native App development for beginners (6)
[Code for Native App](./LVLUP_Snowflake_Native_Apps_Code/)

Snowflake Native Apps require 3 core files
- `manifest.yml` : the *blueprint* for the application -> details configuration and essential information for the native app
    - version
    - artifacts
    - configuration
    - references
- `setup.sql` : sets up the intitial database environment for the application, **first** to run after the installation of app
    - application role
        - a role assigned to applications, essential for controlling access to application-specific objects
    - schema creation (versioned schema)
    - data sharing
    - streamlit app integration
    - UDF definition
    - procedure set up -> implements data reference management procedures
        - reference usage -> method that allows applications to access and use specific datasets securely without directly sharing the raw data
    - permissions granting
- `README.md` : Description of application

Once these are setup, then you can create the functional components of the application such as UDF's , procedures , and streamlit.py code to display and interact with in the application

- `udf.py` : custom logic for functions is defined for registration
- `streamlit.py` : configuring application interface and visualisation.
    - streamlit is **not** a requirement for snowflake native apps

> in example, REGIONAL_SALES data is directly accessed without being passed as an arguemnt. This is because the REGIONAL_SALES table being shared in the app packages schema via a VIEW defined in the `setup.sql` script as it is part of the same application context. CUSTOMER_SALES however is not part of the app package, and instead is a **reference** in the `manifest.yml` file. This requires passing it as an argument and inspecting permissions to securely and efficiently access the table. A reference is effectively an **external data-source** to the application


Once the core components and functional components have been defined, we then need to create an **application package** which will hold all the application tables. Native Apps are typically shared, and so **best practice** is to co-locate all the essential objects in the same database
[Set up environment for Native app](./LVLUP_Snowflake_Native_Apps_Code/NativeAppsDev_worksheet.sql)

The `NativeAppsDev_worksheet.sql` file does the following:
- creates a new database `NATIVE_APP_DB` and use
- create schema `NATIVE_APP_SCHEMA` and use
- create tables `REGIONAL_SALES` & `CUSTOMER_SALES`
- create warehouse `TUTORIAL_WH`
- create stage `CONTENT`

- drop & create `APPLICATION PACKAGE NATIVE_APP_PACKAGE` and use
    - a structured collection that holds all the elements of a snowflake native app including **code, configurations and files**
- create schema `NATIVE_APP_SCHEMA`
    - *Package is a similar container to a database and can hold its own schemas - use it*
- create schema `SHARED_CONTENT_SCHEMA` and use
    - *schema referenced in view definition for application `setup.sql`*
- create stage `NATIVE_APP_STAGE` 
    - **load application files into stage**
- create view `REGIONAL_SALES` from `NATIVE_APP_DB.NATIVE_SCHEMA.REGIONAL_SALES`
- grant `USAGE` on schema `SHARED_CONTENT_SCHEMA` to `SHARE` in `APPLICATION PACKAGE NATIVE_APP_PACKAGE`
- grant `REFERENCE_USAGE` on database `NATIVE_APP_DB` to share
- grant `SELECT` on view `REGIONAL_SALES` to share
- alter `APPLICATION PACKAGE` add version *V1* `USING '@native_app_package.native_app_schema.native_app_stage/src'`

- go back to schema `NATIVE_APP_DB.NATIVE_APP_SCHEMA`
- copy into `CUSTOMER_SALES` table data from stage
- copy into `REGIONAL_SALES` table data from stage

- create `APPLICATION` native_app_v1 `FROM APPLICATION PACKAGE NATIVE_APP_PACKAGE` using `VERSION V1 PATCH 0`
- show applications