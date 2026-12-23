/*
Business purpose: Headline metrics (match the Power BI cards).
Duration KPIs exclude outliers (> 120 min).
*/
USE BikeShareDB;
GO

-- 1. Total rides
SELECT COUNT_BIG(*) AS total_rides FROM dbo.vw_trips;

-- 2. Ride duration in minutes (outliers excluded)
SELECT
    CAST(AVG(ride_duration_minutes) AS decimal(10,2)) AS avg_duration_min,
    CAST(MIN(ride_duration_minutes) AS decimal(10,2)) AS min_duration_min,
    CAST(MAX(ride_duration_minutes) AS decimal(10,2)) AS max_duration_min
FROM dbo.vw_trips
WHERE ride_duration_minutes > 0 AND is_outlier = 0;

-- 3. Median duration (outliers excluded)
SELECT DISTINCT
    CAST(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY ride_duration_minutes) OVER () AS decimal(10,2)) AS median_duration_min
FROM dbo.vw_trips
WHERE ride_duration_minutes > 0 AND is_outlier = 0;

-- 4. Member share and e-bike share
SELECT
    CAST(100.0 * SUM(CASE WHEN member_casual = 'member'        THEN 1 ELSE 0 END) / NULLIF(COUNT_BIG(*), 0) AS decimal(5,2)) AS member_pct,
    CAST(100.0 * SUM(CASE WHEN rideable_type = 'electric_bike' THEN 1 ELSE 0 END) / NULLIF(COUNT_BIG(*), 0) AS decimal(5,2)) AS ebike_pct
FROM dbo.vw_trips;

-- 5. Unique stations used
SELECT COUNT(DISTINCT start_station_id) AS unique_start_stations FROM dbo.vw_trips;
