create or replace table util_db.public.my_data_types
(
  my_number number
, my_text varchar(10)
, my_bool boolean
, my_float float
, my_date date
, my_timestamp timestamp_tz
, my_variant variant
, my_array array
, my_object object
, my_geography geography
, my_geometry geometry
, my_vector vector(int,16)
);


USE ROLE SYSADMIN; 

CREATE DATABASE IF NOT EXISTS ZENAS_ATHLEISURE_DB;

USE DATABASE ZENAS_ATHLEISURE_DB;

DROP SCHEMA IF EXISTS PUBLIC;

CREATE SCHEMA IF NOT EXISTS PRODUCTS;

USE SCHEMA PRODUCTS;

CREATE OR REPLACE STAGE SWEATSUITS
    ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
    DIRECTORY = (ENABLE = TRUE);


CREATE OR REPLACE STAGE PRODUCT_METADATA
    ENCRYPTION = (TYPE = 'SNOWFLAKE_FULL')
    ;


LIST @ZENAS_ATHLEISURE_DB.PRODUCTS.PRODUCT_METADATA;

SELECT $1
FROM @ZENAS_ATHLEISURE_DB.PRODUCTS.PRODUCT_METADATA/swt_product_line.txt;


CREATE OR REPLACE FILE FORMAT zmd_file_format_1
    RECORD_DELIMITER = ';'
    TRIM_SPACE = TRUE;

CREATE OR REPLACE FILE FORMAT zmd_file_format_2
    FIELD_DELIMITER = '|'
    RECORD_DELIMITER = ';'
    TRIM_SPACE = TRUE;
    
CREATE OR REPLACE FILE FORMAT zmd_file_format_3
    RECORD_DELIMITER = '^'
    FIELD_DELIMITER = '='
    TRIM_SPACE = TRUE;



CREATE OR REPLACE VIEW zenas_athleisure_db.products.sweatband_coordination
AS
SELECT REPLACE($1 , CHR(13)||CHR(10)) as product_code 
, $2 as has_matching_sweatsuit
FROM @ZENAS_ATHLEISURE_DB.PRODUCTS.PRODUCT_METADATA/product_coordination_suggestions.txt
(FILE_FORMAT => zmd_file_format_3);


CREATE OR REPLACE VIEW zenas_athleisure_db.products.sweatsuit_sizes 
AS
SELECT REPLACE($1 , CHR(13)||CHR(10))  as sizes_available
FROM @ZENAS_ATHLEISURE_DB.PRODUCTS.PRODUCT_METADATA/sweatsuit_sizes.txt
(FILE_FORMAT => zmd_file_format_1)
WHERE sizes_available <> '';

SELECT *
FROM zenas_athleisure_db.products.sweatsuit_sizes;


CREATE OR REPLACE VIEW zenas_athleisure_db.products.sweatband_product_line
AS
SELECT REPLACE($1 , CHR(13)||CHR(10)) as product_code 
, $2 as headband_description 
, $3 as wristband_description
FROM @ZENAS_ATHLEISURE_DB.PRODUCTS.PRODUCT_METADATA/swt_product_line.txt
(FILE_FORMAT => zmd_file_format_2);

-- CRLF (Carriage Return Line Feed) common record delimiter, sometimes loaded into table
-- 13 = ASCII number for CR
-- 10 = ASCII number for LF

SELECT REPLACE($1 , CHR(13)||CHR(10))  as sizes_available
FROM @ZENAS_ATHLEISURE_DB.PRODUCTS.PRODUCT_METADATA/swt_product_line.txt
(FILE_FORMAT => zmd_file_format_2);


LIST @ZENAS_ATHLEISURE_DB.PRODUCTS.SWEATSUITS;


-- Metadata attributes in a stage
        -- filename , file_row_number , file_content_key , file_last_modified , start_scan_time

SELECT metadata$filename, metadata$file_row_number
FROM @ZENAS_ATHLEISURE_DB.PRODUCTS.SWEATSUITS/purple_sweatsuit.png;

SELECT metadata$filename, COUNT(metadata$file_row_number)
FROM @ZENAS_ATHLEISURE_DB.PRODUCTS.SWEATSUITS
GROUP BY metadata$filename;

-- Need to use aspects of the Directory table to query unstructured data

SELECT *
FROM DIRECTORY(@ZENAS_ATHLEISURE_DB.PRODUCTS.SWEATSUITS);


-- Can define a column with AS, and then use the column alias in later statements
SELECT INITCAP(REPLACE(REPLACE(relative_path, '_', ' '), '.png')) as product_name
FROM DIRECTORY(@sweatsuits);


CREATE OR REPLACE TABLE zenas_athleisure_db.products.sweatsuits (
    color_or_style VARCHAR(25),
    file_name VARCHAR(50),
    price NUMBER(5,2)
);

insert into  zenas_athleisure_db.products.sweatsuits 
          (color_or_style, file_name, price)
values
 ('Burgundy', 'burgundy_sweatsuit.png',65)
,('Charcoal Grey', 'charcoal_grey_sweatsuit.png',65)
,('Forest Green', 'forest_green_sweatsuit.png',64)
,('Navy Blue', 'navy_blue_sweatsuit.png',65)
,('Orange', 'orange_sweatsuit.png',65)
,('Pink', 'pink_sweatsuit.png',63)
,('Purple', 'purple_sweatsuit.png',64)
,('Red', 'red_sweatsuit.png',68)
,('Royal Blue',	'royal_blue_sweatsuit.png',65)
,('Yellow', 'yellow_sweatsuit.png',67);

CREATE OR REPLACE VIEW ZENAS_ATHLEISURE_DB.PRODUCTS.PRODUCT_LIST
AS
SELECT INITCAP(REPLACE(REPLACE(relative_path, '_', ' '), '.png')) as product_name
, file_name 
, color_or_style
, price
, file_url
FROM DIRECTORY(@ZENAS_ATHLEISURE_DB.PRODUCTS.SWEATSUITS) d_sw
JOIN zenas_athleisure_db.products.sweatsuits sw
    ON d_sw.relative_path = sw.file_name;


CREATE OR REPLACE VIEW ZENAS_ATHLEISURE_DB.PRODUCTS.CATALOG
AS
SELECT *
FROM product_list p
CROSS JOIN sweatsuit_sizes;


CREATE OR REPLACE TABLE zenas_athleisure_db.products.upsell_mapping (
    sweatsuit_color_or_style VARCHAR(25) ,
    upsell_product_code VARCHAR(10)
);

insert into zenas_athleisure_db.products.upsell_mapping
(
sweatsuit_color_or_style
,upsell_product_code 
)
VALUES
('Charcoal Grey','SWT_GRY')
,('Forest Green','SWT_FGN')
,('Orange','SWT_ORG')
,('Pink', 'SWT_PNK')
,('Red','SWT_RED')
,('Yellow', 'SWT_YLW');

-- Pre-signed-URL embeds the Users access credentials to generate time limited access to a resource for other consumers.
create view catalog_for_website as 
select color_or_style
,price
,file_name
, get_presigned_url(@sweatsuits, file_name, 3600) as file_url
,size_list
,coalesce('Consider: ' ||  headband_description || ' & ' || wristband_description, 'Consider: White, Black or Grey Sweat Accessories')  as upsell_product_desc
from
(   select color_or_style, price, file_name
    ,listagg(sizes_available, ' | ') within group (order by sizes_available) as size_list
    from catalog
    group by color_or_style, price, file_name
) c
left join upsell_mapping u
on u.sweatsuit_color_or_style = c.color_or_style
left join sweatband_coordination sc
on sc.product_code = u.upsell_product_code
left join sweatband_product_line spl
on spl.product_code = sc.product_code;

-- Pre-signed URLs are a way to serve images toe xternal users by giving a link that has permission for a limited period of time.
-- Can be used in streamlit to provide links to the files


USE ROLE SYSADMIN;

CREATE DATABASE IF NOT EXISTS MELS_SMOOTHIE_CHALLENGE_DB;

USE DATABASE MELS_SMOOTHIE_CHALLENGE_DB;

DROP SCHEMA IF EXISTS PUBLIC;

CREATE SCHEMA IF NOT EXISTS TRAILS;

USE SCHEMA TRAILS;


CREATE OR REPLACE FILE FORMAT FF_JSON
    TYPE = JSON;
    
CREATE OR REPLACE STAGE TRAILS_GEOJSON
    FILE_FORMAT = (FORMAT_NAME = FF_JSON);

    
SELECT *
FROM @trails_geojson;
    

CREATE OR REPLACE FILE FORMAT FF_PARQUET
    TYPE = PARQUET;

CREATE OR REPLACE STAGE TRAILS_PARQUET
    FILE_FORMAT = (FORMAT_NAME = FF_PARQUET);


SELECT *
FROM @trails_parquet;

-- Cherry creek trail view is based on Parquet
CREATE OR REPLACE VIEW cherry_creek_trail 
AS
SELECT $1:sequence_1 AS point_id
, $1:trail_name::varchar as trail_name
, $1:latitude::number(11,8) as longitude
, $1:longitude::number(11,8) AS latitude
, $1:sequence_2 AS sequence_2
, $1:elevation::number(7,2) AS elevation
, longitude || ' ' || latitude as coord_pair
FROM @trails_parquet
ORDER BY point_id;


-- Normally coordinates are (lat , long) pairs, however WKT playground uses (long , lat) pairs
-- Linestring() is a geography object
SELECT TOP 100
'LINESTRING(' || LISTAGG(coord_pair , ',') WITHIN GROUP (ORDER BY  point_id) ||')' as my_linestring
FROM cherry_creek_trail
WHERE point_id < 2450
GROUP BY trail_name;


-- GeoJSON data

CREATE OR REPLACE VIEW denver_area_trails 
AS
SELECT $1:features[0]:properties:Name::varchar as feature_name
, $1:features[0]:geometry:coordinates::string as feature_coordinates
, $1:features[0]:geometry::string as geometry
,  st_length(to_geography(geometry)) AS trail_length
        -- calculate length of trail using GeoJSON string
, $1:features[0]:properties::string as feature_properties
, $1:crs:properties::string as specs
, $1 as whole_object
FROM @trails_geojson;

SELECT * 
FROM denver_area_trails;

-- Snowflake has many geospatial functions for working with geospatial data (coords, points, linestrings, polygons)
-- use TO_GEOGRAPHY() function to convert string representations of geospatial objects into actual geospratial objects

SELECT TOP 100 
'LINESTRING(' || listagg(coord_pair , ',') WITHIN GROUP (ORDER BY  point_id) ||')' as my_linestring
, ST_LENGTH ( TO_GEOGRAPHY(my_linestring)) as length_of_trail
FROM cherry_creek_trail
GROUP BY trail_name;

SELECT TOP 100 feature_name
, geometry
, ST_LENGTH(TO_GEOGRAPHY(FEATURE_COORDINATES)) AS GEOM_LENGTH
FROM denver_area_trails;


-- make Cherry Creek trail (parquet) data to same shape and data type as denver trails (geoJSON)
CREATE OR REPLACE VIEW denver_area_trails_2 
AS
SELECT 
trail_name as feature_name
, '{"coordinates":[' || listagg( '[' || longitude || ',' || latitude ||']' , ',') within group (order by point_id) || '],"type":"LineString"}' as geometry
, st_length(to_geography(geometry)) as trail_length
FROM cherry_creek_trail
GROUP BY trail_name;


-- Union Parquet trail data and geoJSON trail data
CREATE OR REPLACE VIEW trails_and_boundaries
AS
SELECT feature_name 
, to_geography(geometry) as my_linestring
, trail_length
, st_xmin(my_linestring) as min_eastwest
, st_xmax(my_linestring) as max_eastwest
, st_ymin(my_linestring) as min_northsouth
, st_ymax(my_linestring) as max_northsouth
FROM denver_area_trails
UNION
SELECT feature_name 
, to_geography(geometry) as my_linestring
, trail_length
, st_xmin(my_linestring) as min_eastwest
, st_xmax(my_linestring) as max_eastwest
, st_ymin(my_linestring) as min_northsouth
, st_ymax(my_linestring) as max_northsouth
FROM denver_area_trails_2;


SELECT * FROM trails_and_boundaries;

-- Polygon can be used to create a bounding box
-- Order of points matters in the final resultant shape
SELECT 
'POLYGON((' || min(min_eastwest) || ' ' || min(min_northsouth) || ',' ||
            max(max_eastwest) || ' ' || min(min_northsouth) || ',' ||
            max(max_eastwest) || ' ' || max(max_northsouth) || ',' ||
            min(min_eastwest) || ' ' || max(max_northsouth) ||'))' as my_polygon
FROM trails_and_boundaries
union
select 'POLYGON(('|| 
    min(min_eastwest)||' '||max(max_northsouth)||','|| 
    max(max_eastwest)||' '||max(max_northsouth)||','|| 
    max(max_eastwest)||' '||min(min_northsouth)||','|| 
    min(min_eastwest)||' '||min(min_northsouth)||'))' AS my_polygon
from trails_and_boundaries;


set mc_lng='-104.97300245114094';
set mc_lat='39.76471253574085';

--Confluence Park into a Variable (loc for location)
set loc_lng='-105.00840763333615'; 
set loc_lat='39.754141917497826';

--Test your variables to see if they work with the Makepoint function
select st_makepoint($mc_lng,$mc_lat) as melanies_cafe_point;
select st_makepoint($loc_lng,$loc_lat) as confluent_park_point;

--use the variables to calculate the distance from 
--Melanie's Cafe to Confluent Park
select st_distance(
        st_makepoint($mc_lng,$mc_lat)
        ,st_makepoint($loc_lng,$loc_lat)
        ) as mc_to_cp;


USE ROLE SYSADMIN;

CREATE SCHEMA IF NOT EXISTS locations;

USE SCHEMA locations;

-- DROP FUNCTION distance_to_mc_coord( number ,  number );
CREATE OR REPLACE FUNCTION distance_to_mc(lloc_lng number(38,32), loc_lat number(38,32))
  RETURNS FLOAT
  AS
  $$
   st_distance(
        st_makepoint('-104.97300245114094','39.76471253574085')
        ,st_makepoint(loc_lng,loc_lat)
        )
  $$
  ;

CREATE OR REPLACE FUNCTION distance_to_mc(lng_and_lat GEOGRAPHY)
  RETURNS FLOAT
  AS
  $$
   st_distance(
        st_makepoint('-104.97300245114094','39.76471253574085')
        ,lng_and_lat
        )
  $$
  ;

-- Testing
set tc_lng='-105.00532059763648'; 
set tc_lat='39.74548137398218';

select distance_to_mc($tc_lng,$tc_lat);


SELECT
 name
 ,cuisine
 ,distance_to_mc(coordinates) AS distance_to_melanies
 ,*
FROM  competition
ORDER by distance_to_melanies;

-- Snowflake can OVERLOAD a function, so it can accept different argument structures
-- Now we have 2 versions of DISTANCE_TO_MC function. 2 inputs (long, lat) integers, or 1 input (long_and_lat) geography object

CREATE OR REPLACE VIEW COMPETITION 
AS
select * 
from OPENSTREETMAP_DENVER.DENVER.V_OSM_DEN_AMENITY_SUSTENANCE
where 
    ((amenity in ('fast_food','cafe','restaurant','juice_bar'))
    and 
    (name ilike '%jamba%' or name ilike '%juice%'
     or name ilike '%superfruit%'))
 or 
    (cuisine like '%smoothie%' or cuisine like '%juice%');


SELECT
 name
 ,cuisine
 , ST_DISTANCE(
    st_makepoint('-104.97300245114094','39.76471253574085')
    , coordinates
  ) AS distance_to_melanies
 ,*
FROM  competition
ORDER by distance_to_melanies;


CREATE OR REPLACE VIEW denver_bike_shops
AS
SELECT 
name
, st_distance(st_makepoint('-104.97300245114094','39.76471253574085') , to_geography(coordinates)) as distance_to_melanies
, coordinates
FROM OPENSTREETMAP_DENVER.DENVER.v_osm_den_shop
WHERE lower(shop) like '%bike%' or lower(shop) like '%bicycle%'
ORDER BY distance_to_melanies;


-- Materialised views, External Tables & Iceberg tables used to provide high performance access to data that has not been loaded.

-- Materialised views is like a view frozen in place (looks & acts like a table)
-- If underlying data changes, Snowflake recognises and refreshes automatically
-- Good for intensive logic that is queried often but DOES NOT CHANGE often

-- CANT PUT MATERIALISED VIEW ONTOP OF STAGED DATA

-- External table = Table object over non-loaded data ( table metadat but non-loaded
-- <column_name> AS value:path::cast_type   (reverse of normal)
-- You can have materialised view ON EXTERNAL TABLES, even if external table is based on a stage
USE SCHEMA TRAILS;

CREATE OR REPLACE STAGE external_aws_dlkw
    URL = 's3://uni-dlkw'
    ;

LIST @external_aws_dlkw;

CREATE OR REPLACE EXTERNAL TABLE t_cherry_creek_trail (
    my_filename varchar(100) as (metadata$filename::varchar(100))
)
LOCATION = @external_aws_dlkw
AUTO_REFRESH = TRUE
FILE_FORMAT = (TYPE = parquet);

SELECT * FROM t_cherry_creek_trail;

-- trail info wont change often if at all, good option for materialised view

-- Creating a view OVER an external table
CREATE OR REPLACE SECURE MATERIALIZED VIEW smv_cherry_creek_trail 
AS
SELECT $1:sequence_1 AS point_id
, $1:trail_name::varchar as trail_name
, $1:latitude::number(11,8) as longitude
, $1:longitude::number(11,8) AS latitude
, longitude || ' ' || latitude as coord_pair
, locations.distance_to_mc(st_makepoint(longitude, latitude)) as distance_to_melanies
, $1:elevation::number(7,2) AS elevation
, $1:sequence_2 AS sequence_2
FROM t_cherry_creek_trail;


-- Apache Iceberg table = open source table type. Layer of functionality on top of Parquet files, make files behave like loaded data.
-- Iceberg table data can be editable by Snowflake, despite being file based and NON LOADED
-- Can create Iceberg table ontop of External Parquet files that have NOT BEEN loaded into Snowflake, and run INSERT, UPDATE


-- Volume = defines the connection to external storage where iceberg table data is stored
-- Requires non-trivial set up (access control / RBAC in cloud storage)
CREATE OR REPLACE EXTERNAL VOLUME iceberg_external_volume
    STORAGE_LOCATIONS = 
        (
            (
                NAME = 'iceberg-s3-us-west-2'
                STORAGE_PROVIDER ='s3'
                STORAGE_BASE_URL ='s3://uni-dlkw-iceberg'
                STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::321463406630:role/dlkw_iceberg_role'
                STORAGE_AWS_EXTERNAL_ID ='dlkw_iceberg_id'
            )
        );

-- Describing External Volume returns USer IAM key (for Amazon) 
DESC EXTERNAL VOLUME iceberg_external_volume;

-- CATALOG attribute = determines where the metadata catalog for database is managed (service that tracks iceberg tables)
-- EXTERNAL_VOLUME = name of an external volume (created earlier)
CREATE DATABASE IF NOT EXISTS my_iceberg_db
    CATALOG = 'SNOWFLAKE'
    EXTERNAL_VOLUME ='iceberg_external_volume';


SET table_name = 'CCT_' || current_account();

-- Iceberg table is built using materialised view, on top of external table (non-loaded)
-- Can still perform updates, inserts, deletes

CREATE ICEBERG TABLE identifier($table_name) (
    point_id NUMBER(10,0)
    , trail_name string
    , coord_pair string
    , distance_to_melanies decimal(20,10)
    , user_name string
    )
    BASE_LOCATION = $table_name
    AS SELECT top 100
        point_id
        , trail_name
        , coord_pair
        , distance_to_melanies
        , current_user()
  FROM MELS_SMOOTHIE_CHALLENGE_DB.TRAILS.SMV_CHERRY_CREEK_TRAIL;
    
SELECT $table_name;
-- CCT_IVB13864;

SELECT * FROM identifier($table_name); 

-- We can successfully update data, which is an iceberg table, on a view, on an external table of non-loaded data
update identifier($table_name)
set user_name = 'I am amazing!!'
where point_id = 1;


LIST @iceberg_external_volume;

