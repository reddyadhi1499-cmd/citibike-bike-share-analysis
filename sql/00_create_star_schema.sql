/*
Business purpose: Build a typed, analysis-ready layer and the star schema used by Power BI.
Source table : dbo.City_Bikes_cleaned (raw cleaned import)
Creates      : dbo.vw_trips, dbo.Dim_Date, dbo.Dim_Station, dbo.Fact_Trips
Scope        : December 2024 only (the 4 rides on 30 Nov are excluded).
Outlier rule : rides longer than 120 minutes are flagged (is_outlier = 1), not deleted.
*/
USE BikeShareDB;
GO

-- 1. Typed view: every conversion happens once, here.
CREATE OR ALTER VIEW dbo.vw_trips AS
SELECT
    ride_id,
    rideable_type,
    TRY_CONVERT(datetime2, started_at)               AS started_at,
    TRY_CONVERT(datetime2, ended_at)                 AS ended_at,
    start_station_id,
    start_station_name,
    end_station_id,
    end_station_name,
    TRY_CONVERT(float, start_lat)                    AS start_lat,
    TRY_CONVERT(float, start_lng)                    AS start_lng,
    TRY_CONVERT(float, end_lat)                      AS end_lat,
    TRY_CONVERT(float, end_lng)                      AS end_lng,
    member_casual,
    TRY_CONVERT(float, ride_duration_minutes)        AS ride_duration_minutes,
    CAST(TRY_CONVERT(datetime2, started_at) AS date) AS ride_date,
    DATEPART(HOUR, TRY_CONVERT(datetime2, started_at)) AS start_hour,
    CASE WHEN TRY_CONVERT(float, ride_duration_minutes) > 120 THEN 1 ELSE 0 END AS is_outlier
FROM dbo.City_Bikes_cleaned
WHERE TRY_CONVERT(datetime2, started_at) >= '2024-12-01'
  AND TRY_CONVERT(datetime2, started_at) <  '2025-01-01';
GO

-- 2. Dim_Date (Monday = 1 ... Sunday = 7, independent of server DATEFIRST)
DROP TABLE IF EXISTS dbo.Dim_Date;
WITH dates AS (
    SELECT CAST('2024-12-01' AS date) AS d
    UNION ALL
    SELECT DATEADD(DAY, 1, d) FROM dates WHERE d < '2024-12-31'
)
SELECT
    d                                         AS [date],
    DATENAME(WEEKDAY, d)                      AS day_name,
    (DATEDIFF(DAY, '19000101', d) % 7) + 1    AS day_number,
    CASE WHEN (DATEDIFF(DAY, '19000101', d) % 7) + 1 >= 6 THEN 1 ELSE 0 END AS is_weekend
INTO dbo.Dim_Date
FROM dates
OPTION (MAXRECURSION 100);

-- 3. Dim_Station: every station seen as a start OR an end station (fixes the "(Blank)" station)
DROP TABLE IF EXISTS dbo.Dim_Station;
WITH all_stations AS (
    SELECT start_station_id AS station_id, start_station_name AS station_name,
           start_lat AS lat, start_lng AS lng
    FROM dbo.vw_trips
    WHERE start_station_id IS NOT NULL AND start_lat IS NOT NULL
    UNION ALL
    SELECT end_station_id, end_station_name, end_lat, end_lng
    FROM dbo.vw_trips
    WHERE end_station_id IS NOT NULL AND end_lat IS NOT NULL
)
SELECT
    station_id,
    MAX(station_name) AS station_name,
    AVG(lat)          AS latitude,
    AVG(lng)          AS longitude
INTO dbo.Dim_Station
FROM all_stations
GROUP BY station_id;

-- 4. Fact_Trips
DROP TABLE IF EXISTS dbo.Fact_Trips;
SELECT
    ride_id,
    ride_date,
    started_at,
    start_hour,
    start_station_id,
    end_station_id,
    rideable_type,
    member_casual,
    ride_duration_minutes,
    is_outlier
INTO dbo.Fact_Trips
FROM dbo.vw_trips;

-- 5. Sanity checks
SELECT 'Fact_Trips'  AS table_name, COUNT_BIG(*) AS row_count FROM dbo.Fact_Trips
UNION ALL SELECT 'Dim_Station', COUNT_BIG(*) FROM dbo.Dim_Station
UNION ALL SELECT 'Dim_Date',    COUNT_BIG(*) FROM dbo.Dim_Date;
