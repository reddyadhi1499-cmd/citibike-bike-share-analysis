/*
Business purpose: Find popular pickup/drop-off stations and common routes.
*/
USE BikeShareDB;
GO

-- 1. Top 10 start stations
SELECT TOP (10)
    start_station_id,
    MAX(start_station_name) AS start_station_name,
    COUNT_BIG(*)            AS rides_started
FROM dbo.vw_trips
WHERE start_station_id IS NOT NULL
GROUP BY start_station_id
ORDER BY rides_started DESC;

-- 2. Top 10 end stations
SELECT TOP (10)
    end_station_id,
    MAX(end_station_name) AS end_station_name,
    COUNT_BIG(*)          AS rides_ended
FROM dbo.vw_trips
WHERE end_station_id IS NOT NULL
GROUP BY end_station_id
ORDER BY rides_ended DESC;

-- 3. Top 10 routes (start to end, different stations)
SELECT TOP (10)
    MAX(start_station_name) AS start_station_name,
    MAX(end_station_name)   AS end_station_name,
    COUNT_BIG(*)            AS route_count
FROM dbo.vw_trips
WHERE start_station_id IS NOT NULL
  AND end_station_id   IS NOT NULL
  AND start_station_id <> end_station_id
GROUP BY start_station_id, end_station_id
ORDER BY route_count DESC;

-- 4. Rides with no end station (shown as "(Blank)" in raw joins)
SELECT COUNT_BIG(*) AS rides_missing_end_station
FROM dbo.vw_trips
WHERE end_station_id IS NULL;
