/*
Business purpose: How do members and casual riders differ? (supports the membership-conversion goal)
*/
USE BikeShareDB;
GO

-- 1. Rides and share by rider type
SELECT
    member_casual,
    COUNT_BIG(*) AS total_rides,
    CAST(100.0 * COUNT_BIG(*) / NULLIF(SUM(COUNT_BIG(*)) OVER (), 0) AS decimal(5,2)) AS percent_of_rides
FROM dbo.vw_trips
GROUP BY member_casual
ORDER BY total_rides DESC;

-- 2. Average duration by rider type (outliers excluded)
SELECT
    member_casual,
    COUNT_BIG(*) AS total_rides,
    CAST(AVG(ride_duration_minutes) AS decimal(10,2)) AS avg_duration_min
FROM dbo.vw_trips
WHERE ride_duration_minutes > 0 AND is_outlier = 0
GROUP BY member_casual
ORDER BY avg_duration_min DESC;

-- 3. Median duration by rider type (outliers excluded)
SELECT DISTINCT
    member_casual,
    CAST(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY ride_duration_minutes)
         OVER (PARTITION BY member_casual) AS decimal(10,2)) AS median_duration_min
FROM dbo.vw_trips
WHERE ride_duration_minutes > 0 AND is_outlier = 0;

-- 4. Bike type preference within each rider type
SELECT
    member_casual,
    rideable_type,
    COUNT_BIG(*) AS total_rides,
    CAST(100.0 * COUNT_BIG(*) / NULLIF(SUM(COUNT_BIG(*)) OVER (PARTITION BY member_casual), 0) AS decimal(5,2)) AS pct_within_rider_type
FROM dbo.vw_trips
GROUP BY member_casual, rideable_type
ORDER BY member_casual, total_rides DESC;
