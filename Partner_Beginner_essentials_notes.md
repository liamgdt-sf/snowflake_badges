# SPN : SNOWFLAKE BEGINNER ESSENTIALS (course)

## Data Fundamentals Part 1
Snowflake is a public cloud solution (cannot be deployed on a customers servers). Snowflake is a data platform that includes enterprise data warehouse management capabilities, storage and compute as a fully managed service. Customers are charged only for storage and compute resources used, each billed seperately.

- Cloud services layer : Manages sercurity, authentication , metadata, infrastructure management, access control.
- Storage layer : Optimisied, compressed & encrupted elastic columnar storage
- Compute layer : Elastic compute power (scale up/down or in/out)

There are many different types of databases:
- *Relational , key-value , document , graph , time-series*

Relational databases are the most mature, and Snowflake mainly demonstrates **relational database capabilities**. Snowflake is data-model agnostic, meaning customers can use whichever data-model paradigm they prefer. SQL is the **core** native language in snowflake. All actions in Snowflake under the hood are SQL commands.

### OLTP vs OLAP
In a database, a **transaction** = a change made to the database (INSERT, UPDATE , DELETE)

Database workloads typically fall into 2 sections:
- OLTP
    - Online Transactional Processing : typically used for transactional systems 
        - ***write intensive***
    - Transactional systems : High volume of **transactions** (events), fast processing of small transactions, typically **normalised** data model, and the DBMS is **optimised** for fast high volume transactions
        - e.g financial trading, sales system
    - *not really for historical data*
- OLAP
    - Online Analytical Processing : typically used for analytics , reporting
    - Analytical Processing : High volumes of **data** , slower queries, **denormalised** data model
        - e.g Aggregations and transformations for Analytics and Reporting
    - *typically OLTP data migrated into OLAP for historical and for long term data analysis*
    - ***read intensive***


- Data Warehouse = stores analytic data for organisation across multiple subject areas
- Data Mart = A smaller data warehouse focused on data in a particular subject area
- Operations Data Store = ODS is an analytics database designed for shorter term analytics (days - weeks rather than years)
- Data Lake = Centralised repository used to store **all** types of data quickly for analysis alter
    - Typically **file-based**
- OLAP cube = special multi-dimensional database designed for very performant dimensional analysis of data.

- Snowflake is mainly designed to handle OLAP workloads at scale.
    + It can handle some OLTP workloads with *Unistore / Hybrid tables : new features*

## Data Fundamentals Part 2

Structured data is a data file formatted in such a way that is can be quickly and easily loaded into a relational database table as rows and columns with little to no work
- *csv, tsv*

Semi-structued data is a daa file that has some order & structure, but it harder to map directly to rows and columns. Requires a tool or a developer to parse the data and *flatten* them out into a row-column structure
- *ORC, JSON , XML , AVRO , parquet*

Unstructured data is data that cannot be mapped **at all** to a relational database table. Instead, we can usually store the filename in a table, rather than the file-data itself
- *PDF, binary files, audio & video files, MS-word & MS-powerpoint etc..*


### Data Architectures & Analytic repositories
- Data Sources = OLTP databases , applications , thrid-party, API , web data , IOT , streaming data
- ELT / ETL technologies : software and paltforms to facilitate ingestion of data
- Data Stores = Data warehouse, Data Lake , Data Mart , ODS, Data cubes
- Consumers = Data visualisation , Analysis, Reporting, Data Science , Applications

## The flow of Data (3)

Data Sources --> Data Ingestion --> Data Transformation --> Data Activation

DataSources:
- Files in a storage device, file system or cloud bucket
- Databases (custom , OLTP) -> Migration , DB copy , CDC
- SaaS applications , cloud based application data as a managed service to consumers
- Cloud data stores , accessible via REST API
- Data Streams , Kafka
- On-prem ERP applciations = Enterprise Resource Planning

Data Ingestion:
- ELT = Extract , Load , Transform
    - Preferred for Snowflake, simplifies architecture (no pre-transformation) and Snowflake stores more data
- ETL = Extract, Transform , Load

Snowflake offers a number of ways to ingest data:
- COPY command : copy data from files stored in cloud storage directly into `RAW` | `STAGING` tables
- SNOWPIPE : **automatically** ingest data from cloud storage buckets to handle **micro-batch** use cases, as well as streaming data from Kafka
- Snowflake Market Place : Sometimes the data already exists and you don't have to ingest or process it at all


Data Transformation:
- Cleaning & dedupilicating
- Formatting & joining
- Standardizing
- Validation

Common architecture = RAW --> STAGING --> CURATED
- RAW = Data ingested using **ELT** , in its raw form from source system
- STAGING = data preparation area
- CURATED = final state, trustworthy data

Snowflake offers a combination of STREAMS & TASKS to build robust pipelines, or DYNAMIC TABLES.
- STREAM = CDC mechanism tracking changes to a table
- TASK = A job that is orchestrated on a schedule &/| according to conditions
- DYNAMIC TABLE = table that tracks underlying changes by refreshing the table definition (which is a query, like a materialised view)
    - *Distinct from a view however*
- Snowpark = Feature enabling execution of Python, Java or Scala code, bringing the code to the data.


Data Activation:
- Reporting , Dashboarding , Visualisation
- Data Science
- Applications
- Data sharing and monetisation

## Snowflake platform for Partners
Focusing on differences of platforms and what makes Snowflake attractice

- Traditional on-prem
    - Cost -> require substantial upfront investment in hardware, networking and facility costs
    - Silos -> Data commonly stored by various business unit, obstruct cross-functional insights
    - Scalability -> Storage & Compute tightly coupled. Scaling is a manual, complex time-consuming process
    - Downtime -> continuous maintenance, upgrades, software patches
    - Data governance 

- Cloud Platforms 1st Party
    - Benefits over on-prem = reduced infrasctrucre costs, faster deployment, scalability, minimal downtime
    - easy to create new Silos however
    - governance & security still challenging
    - easy for costs to spiral out of control
    - managing disparate services can be challenging
    - cloud-vendor lock in

- **Snowflake - Single Unified Platform**
    - Cross-cloud -> Integrates with all major cloud providers, even if account is based in one provider only (less silos)
    - costs -> transparent and provides tools to monitor and control costs
    - independant elastic storage & compute
    - No maintenance for Snowflake

AI & ML models , Applications , Cybersecurity , Data Engineering, Data Warehousing , Data Lake , Collaboration.

- G : Governed
- U : Unified
- E : Easy
- S : haring
- T : CO -> Total Cost of Ownership

### Snowflake Enterprise Infrastructure basics

Hardware = Physical components of a system

Computer = Programmable elcotronic machine designed to process, store and retrieve data based on a set of instructions provided by a user or pre-programmed software.
- Central Processing Unit (CPU) = Brians of the computer
- Random Access Memory (RAM) = very fast short-term storage & cache
    - Storage for instructions and cache for storing pieces of data used by instructions
    - *short term memory*
- Hard Drive = Long term storage device, slower to load and save into. 
    - Spinning Disk , SSD


Software = Applications , Programmes built and run on hardware
All computers have a special type of Software called **BIOS (Basic Input Output System)**, a type of *Firmware* as it is embedded into the computers physical components when the computer was manufactured. The Firmware provides basic isntructions for the computer to start up and intialise the rest of the physical components (CPU , RAM , Disk). It is also responsible for loading up the computers **Operating System OS**.

__**Operating System**__
First piece of software installed onto a computer. Main interfact between User & Computer. OS typically comes with a whole bunch of applications and tools.
- Windows , MacOS , Linux , Unix

Applications = Computer Software designed to perform specific tasks or provide specific functionality

__**Network Computing**__
In A network, the central computer is called a **server**, who's purpose is to *serve* up data and give access to software applications to other computers on the network. Typically much more powerful than a typical PC with much more CPU (compute) memory and harddisk storage. Server's don't typically have a mouse, keyboard or monitor, just a computer.

**Servers** communicate with other **clients** (computers) via a **netowrk**. Connecting to the netowrk and server allows the client access to software on the server.

__**Cloud**__
Cloud revolution meant locating compute and storage awat from the operational environments where we live and work (*clients*) and into remote datacentres accessed as infrastructure and platforms as services.
- *The on demand delivery of IT resource sover the Internet with pay-as-you-go pricing*

__**Enterprise Infrastructure Concepts**__
A Data Centre is a centralised facility desgined to house and manage a large number of computer servers, networking equipment and storage systems for a companies computing infrastructure. Enterprise infrastructure commonly separated the processing (servers) and diskstorage so that they can be managed independently of one another.

__**Hardware Virtualisation**__
Enterpises will typically ran different applications or software on different servers, with possibly thousands of applciations on their own servers. **virtualisatoin** is a **software technology** that takes physical hardware and make virtual representations of that hardware instead.
- Replace OS software on a server with a special type of software called a **hypervisor** --> virtualisation software
- Hypervisor allows the creation of multiple **virtual machines** on top of the server, which could run different operating systems and applications.
    - Each VM can be spun up relatively quickly and operates independently from other VM's

__**App virtualisation and containerisation**__
Many applications have different versions to download depending on the underlying operating system the machine to be run on. Applications are just code & data files packaged up. 
So what if we could package up everything to run an application on a particualar OS without having to install and configure the application on the OS.

Containers = Technology to package up an application run-time code, system tools, libraries and dependencies into a package that can be run on a particular operating system on any server. When you create a container to use a particular OS, it can only be run on servers or VM's with that OS.
- Container software (*Docker*) sits ontop of the host OS.
- Application is packaged up with everything it needs using the container software, creating an **image** of the application.
- The image can be run on any physical or VM server.
- Containers are much 'smaller' than VM's, more portable, faster to create and easier to manage
- Tied to a specific OS type but not isolated to the host OS that created it, can be shared

### Getting Started with Applications
Applications are computer software packages that perform a specific function for an end user or another application as a service. They may be referred to as *products , platform , software, etc...*

**General Challenges**
- Integraiton & Interoperability = integrating with multiple external systems, API and services
- Data Volumne & Usage = complexity handling, storing and processing lots of data
- Security = legal responsibility, authentication , authorisation , encryption and compliance across regions
- UI complexity = complex interactive and viusally engaging UI
- Cloud Services & Deployment = complex multi-cloud strategies, deployment, scalability and management of clourd resources.

__**Application Architecture**__
Applications consist of **3 main layers**.
- UI layer = how users interact with the application
- Processing layer = process user actions and business logic
- Storage layer = manage , read and write data based on applicatio usage.

API's are used for different layers to communicate with one another. They provide ways for different applications to communicate and access specific functionalities or data using standard definitions and protocols. Applications typically consist of mutliple microservices, which are distinct components of the whole that use their own tools and database to acheive a task. They work in concert and may even communicate but have their own defined responsibilities


Application Development Lifecycle
- Discovery
- Design
- Development
- Testing
- Release , Deploy , Distribute
- Maintenance , monitoring

*Testing*
- *Functional = Checks whether program or application works as intended by evaluating individual functions and features*
- *Integration = Verifies interactions and connections between different components work as expected*
- *Performance = Assess how well a program performs under various conditions such as high user-loads*
- *Regression = Checks whether recent changes toa  program or application have unintentionally affected existing features and functionalities*
- *Unit = Tests individual components in isolation*

