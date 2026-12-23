/*
Business purpose: Turn trip patterns into rebalancing and conversion insights.
Net flow = rides ended - rides started. These are historical indicators, not live inventory.
  Positive net flow -> station accumulates bikes (pick bikes up).
  Negative net flow -> station loses bikes (deliver bikes).
*/
USE BikeShareDB;
GO

-- 1. Net flow per station (FULL OUTER JOIN keeps stations seen only as an end station)
WITH started AS (
    SELECT start_station_id AS station_id, MAX(start_station_name) AS station_name, COUNT_BIG(*) AS rides_started
    FROM dbo.vw_trips WHERE start_station_id IS NOT NULL GROUP BY start_station_id
),
ended AS (
    SELECT end_station_id AS station_id, MAX(end_station_name) AS station_name, COUNT_BIG(*) AS rides_ended
    FROM dbo.vw_trips WHERE end_station_id IS NOT NULL GROUP BY end_station_id
)
SELECT
    COALESCE(s.station_id, e.station_id)     AS station_id,
    COALESCE(s.station_name, e.station_name) AS station_name,
    ISNULL(s.rides_started, 0)               AS rides_started,
    ISNULL(e.rides_ended, 0)                 AS rides_ended,
    ISNULL(e.rides_ended, 0) - ISNULL(s.rides_started, 0) AS net_flow
FROM started s
FULL OUTER JOIN ended e ON e.station_id = s.station_id
ORDER BY net_flow DESC;

-- 2. Top 10 stations that fill up (pick up bikes) and top 10 that run dry (deliver bikes)
WITH nf AS (
    SELECT
        COALESCE(s.station_id, e.station_id)     AS station_id,
        COALESCE(s.station_name, e.station_name) AS station_name,
        ISNULL(e.rides_ended, 0) - ISNULL(s.rides_started, 0) AS net_flow
    FROM (SELECT start_station_id AS station_id, MAX(start_station_name) AS station_name, COUNT_BIG(*) AS rides_started
          FROM dbo.vw_trips WHERE start_station_id IS NOT NULL GROUP BY start_station_id) s
    FULL OUTER JOIN
         (SELECT end_station_id AS station_id, MAX(end_station_name) AS station_name, COUNT_BIG(*) AS rides_ended
          FROM dbo.vw_trips WHERE end_station_id IS NOT NULL GROUP BY end_station_id) e
      ON e.station_id = s.station_id
)
SELECT TOP (10) 'fills up - pick up bikes' AS action, station_name, net_flow FROM nf ORDER BY net_flow DESC;

WITH nf AS (
    SELECT
        COALESCE(s.station_id, e.station_id)     AS station_id,
        COALESCE(s.station_name, e.station_name) AS station_name,
        ISNULL(e.rides_ended, 0) - ISNULL(s.rides_started, 0) AS net_flow
    FROM (SELECT start_station_id AS station_id, MAX(start_station_name) AS station_name, COUNT_BIG(*) AS rides_started
          FROM dbo.vw_trips WHERE start_station_id IS NOT NULL GROUP BY start_station_id) s
    FULL OUTER JOIN
         (SELECT end_station_id AS station_id, MAX(end_station_name) AS station_name, COUNT_BIG(*) AS rides_ended
          FROM dbo.vw_trips WHERE end_station_id IS NOT NULL GROUP BY end_station_id) e
      ON e.station_id = s.station_id
)
SELECT TOP (10) 'runs dry - deliver bikes' AS action, station_name, net_flow FROM nf ORDER BY net_flow ASC;

-- 3. Peak-hour share per busy station (peak = 8 AM, 5 PM, 6 PM)
SELECT TOP (10)
    start_station_id,
    MAX(start_station_name) AS station_name,
    COUNT_BIG(*)            AS rides_started,
    CAST(100.0 * SUM(CASE WHEN start_hour IN (8, 17, 18) THEN 1 ELSE 0 END) / NULLIF(COUNT_BIG(*), 0) AS decimal(5,2)) AS peak_hour_pct
FROM dbo.vw_trips
WHERE start_station_id IS NOT NULL
GROUP BY start_station_id
ORDER BY rides_started DESC;

-- 4. Hourly demand split by rider type
SELECT start_hour, member_casual, COUNT_BIG(*) AS total_rides
FROM dbo.vw_trips
GROUP BY start_hour, member_casual
ORDER BY start_hour, member_casual;

-- 5. Where casual riders start most often (membership-offer targets)
SELECT TOP (10)
    start_station_id,
    MAX(start_station_name) AS station_name,
    COUNT_BIG(*)            AS casual_rides
FROM dbo.vw_trips
WHERE member_casual = 'casual' AND start_station_id IS NOT NULL
GROUP BY start_station_id
ORDER BY casual_rides DESC;
