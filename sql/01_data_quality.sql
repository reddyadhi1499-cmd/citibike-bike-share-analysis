/*
Business purpose: Check whether the cleaned trip data is reliable enough to analyze.
Run after 00_create_star_schema.sql.
*/
USE BikeShareDB;
GO

-- 1. Raw rows vs rows in scope (December 2024)
SELECT
    (SELECT COUNT_BIG(*) FROM dbo.City_Bikes_cleaned) AS raw_rows,
    (SELECT COUNT_BIG(*) FROM dbo.vw_trips)           AS rows_in_scope;

-- 2. Date range of the raw data (documents the rides outside December)
SELECT
    MIN(TRY_CONVERT(datetime2, started_at)) AS first_ride,
    MAX(TRY_CONVERT(datetime2, started_at)) AS last_ride
FROM dbo.City_Bikes_cleaned;

-- 3. Duplicate ride IDs (expected: no rows)
SELECT ride_id, COUNT_BIG(*) AS duplicate_count
FROM dbo.vw_trips
GROUP BY ride_id
HAVING COUNT_BIG(*) > 1;

-- 4. Missing values in important fields
SELECT
    SUM(CASE WHEN ride_id            IS NULL THEN 1 ELSE 0 END) AS missing_ride_id,
    SUM(CASE WHEN started_at         IS NULL THEN 1 ELSE 0 END) AS missing_started_at,
    SUM(CASE WHEN ended_at           IS NULL THEN 1 ELSE 0 END) AS missing_ended_at,
    SUM(CASE WHEN start_station_id   IS NULL THEN 1 ELSE 0 END) AS missing_start_station,
    SUM(CASE WHEN end_station_id     IS NULL THEN 1 ELSE 0 END) AS missing_end_station,
    SUM(CASE WHEN member_casual      IS NULL THEN 1 ELSE 0 END) AS missing_member_casual,
    SUM(CASE WHEN rideable_type      IS NULL THEN 1 ELSE 0 END) AS missing_rideable_type
FROM dbo.vw_trips;

-- 5. Invalid durations (expected: 0)
SELECT COUNT_BIG(*) AS invalid_duration_rows
FROM dbo.vw_trips
WHERE ended_at <= started_at OR ride_duration_minutes IS NULL OR ride_duration_minutes <= 0;

-- 6. Outliers: rides longer than 120 minutes (flagged, excluded from duration KPIs)
SELECT
    SUM(is_outlier)                                              AS outlier_rides,
    CAST(100.0 * SUM(is_outlier) / NULLIF(COUNT_BIG(*), 0) AS decimal(5,3)) AS outlier_percent,
    MAX(ride_duration_minutes)                                   AS longest_ride_minutes
FROM dbo.vw_trips;

-- 7. Coordinates outside the Jersey City / Hoboken area (expected: 0 rows)
SELECT COUNT_BIG(*) AS out_of_area_start_points
FROM dbo.vw_trips
WHERE start_lat NOT BETWEEN 40.68 AND 40.78
   OR start_lng NOT BETWEEN -74.12 AND -73.99;

-- 8. Category values
SELECT member_casual, COUNT_BIG(*) AS ride_count FROM dbo.vw_trips GROUP BY member_casual ORDER BY ride_count DESC;
SELECT rideable_type, COUNT_BIG(*) AS ride_count FROM dbo.vw_trips GROUP BY rideable_type ORDER BY ride_count DESC;
