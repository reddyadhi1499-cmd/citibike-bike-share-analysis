/*
Business purpose: Identify when ride demand is highest.
*/
USE BikeShareDB;
GO

-- 1. Rides by hour of day (expect peaks at 8 AM and 5-6 PM)
SELECT start_hour, COUNT_BIG(*) AS total_rides
FROM dbo.vw_trips
GROUP BY start_hour
ORDER BY start_hour;

-- 2. Rides by day of week (Monday = 1 ... Sunday = 7)
SELECT
    d.day_number,
    d.day_name,
    COUNT_BIG(*) AS total_rides
FROM dbo.vw_trips t
JOIN dbo.Dim_Date d ON d.[date] = t.ride_date
GROUP BY d.day_number, d.day_name
ORDER BY d.day_number;

-- 3. Rides by date
SELECT ride_date, COUNT_BIG(*) AS total_rides
FROM dbo.vw_trips
GROUP BY ride_date
ORDER BY ride_date;

-- 4. Weekday x hour heatmap data
SELECT
    d.day_number,
    d.day_name,
    t.start_hour,
    COUNT_BIG(*) AS total_rides
FROM dbo.vw_trips t
JOIN dbo.Dim_Date d ON d.[date] = t.ride_date
GROUP BY d.day_number, d.day_name, t.start_hour
ORDER BY d.day_number, t.start_hour;
