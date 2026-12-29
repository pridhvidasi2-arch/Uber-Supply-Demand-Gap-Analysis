CREATE DATABASE uber_analysis;
USE uber_analysis;

SELECT COUNT(*) AS total_records
FROM uber_requests;

SELECT Status,
       count(*) AS Total_requests
FROM uber_requests
GROUP BY Status;       

-- We will verify 'NA' values
SELECT COUNT(*) AS na_values
FROM uber_requests
WHERE `Driver Id`= 'NA';

SELECT COUNT(*) AS null_driver_ids
FROM uber_requests
WHERE `Driver id` IS NULL;

SELECT COUNT(*) AS na_drop_timestamp
FROM uber_requests
WHERE `Drop timestamp` = 'NA';

SELECT Status,
       COUNT(*) AS missing_drop_timestamp
FROM uber_requests
WHERE `Drop timestamp` = 'NA'
GROUP BY Status;       

-- We verify how many completed trips, Cancelled, No Cars Available.
SELECT count(*) AS completed_trips
FROM uber_requests
WHERE `Status` = 'Trip Completed';
SELECT COUNT(*) AS cancelled_trips
FROM uber_requests
WHERE `Status` = 'Cancelled';
SELECT COUNT(*) AS no_cars_available
FROM uber_requests
WHERE `Status` = 'No Cars Available';

-- We verify total drivers.
SELECT count(distinct `Driver id`) AS total_drivers
FROM uber_requests
WHERE `Driver id` <> 'NA';

-- How many drivers completed the trip?
SELECT Status, COUNT(distinct `Driver id`) AS total_drivers
FROM uber_requests
WHERE `Status` = 'Trip Completed' AND `Driver id` <> 'NA'
GROUP BY Status;

-- How many drivers cancelled?
SELECT Status, COUNT(DISTINCT `Driver id`) AS total_drivers_cancelled
FROM uber_requests
WHERE `Status` = 'Cancelled' AND `Driver id` != 'NA'
GROUP BY Status;

-- How many Trips were completed from pickup point?
SELECT `Pickup point`, COUNT(Status) AS trip_completed
FROM uber_requests
WHERE `Status` = 'Trip Completed'
GROUP BY `Pickup point`;

-- Trips which were cancelled from Pickup point.
SELECT `Pickup point`, count(Status) AS trips_cancelled
FROM uber_requests
WHERE `Status` = 'Cancelled'
GROUP BY `Pickup point`;

-- Cars not available at pickup point.
SELECT `Pickup point`, count(Status) AS no_cars_available
FROM uber_requests
WHERE `Status` = 'No Cars Available'
GROUP BY `Pickup point`;

-- Inspect Request timestamp & Drop Timestamp.
SELECT `Request id`,  `Request timestamp`, `Drop timestamp`
FROM uber_requests
LIMIT 20;
-- Check for different date formats.
SELECT DISTINCT `Request timestamp`, `Drop timestamp`
FROM uber_requests;
-- NA values in Request timestamp.
SELECT count(*) AS na_request_timestamp
FROM uber_requests
WHERE `Request timestamp` = 'NA';
-- Understanding the two date formats.
SELECT 
      CASE
          WHEN `Request timestamp` LIKE '%-%' THEN 'DD-MM-YYYY'
          WHEN `Request timestamp` LIKE '%/%' THEN 'MM/DD/YYYY'
          ELSE 'others'
      END AS date_format,
      COUNT(*) AS total_records
FROM uber_requests
GROUP BY date_format;      
-- Creating converted timestamp columns.
ALTER TABLE uber_requests
ADD COLUMN request_datetime DATETIME,
ADD COLUMN drop_datetime DATETIME;
-- Converting Request timestamp.
UPDATE uber_requests
SET
    request_datetime = CASE
        WHEN `Request timestamp` LIKE '%/%'
        THEN STR_TO_DATE(`Request timestamp`, '%d/%m/%Y %H:%i')
        WHEN `Request timestamp` LIKE '%-%'
        THEN STR_TO_DATE(`Request timestamp`, '%d-%m-%Y %H:%i:%s')
    END,

    drop_datetime = CASE
        WHEN `Drop timestamp` = 'NA' THEN NULL
        WHEN `Drop timestamp` LIKE '%/%'
        THEN STR_TO_DATE(`Drop timestamp`, '%d/%m/%Y %H:%i')
        WHEN `Drop timestamp` LIKE '%-%'
        THEN STR_TO_DATE(`Drop timestamp`, '%d-%m-%Y %H:%i:%s')
    END;


   
    
-- Calculating trip duration in min utes.
SELECT `Request id`,
        request_datetime,
        drop_datetime,
        timestampdiff(MINUTE, request_datetime, drop_datetime) AS trip_duration_minutes
FROM uber_requests
WHERE `Status` = 'Trip Completed'
LIMIT 10;

-- Add new column for trip duration in minutes.
ALTER TABLE uber_requests
ADD COLUMN trip_duration_minutes INT;

UPDATE uber_requests
SET trip_duration_minutes =
    timestampdiff(MINUTE, request_datetime, drop_datetime)
WHERE `Status` = 'Trip Completed';

-- Calculate average, minimum and maximum for trip duration.
SELECT    
      ROUND(AVG(trip_duration_minutes),2) as avg_trip_duration_minutes,
      MAX(trip_duration_minutes) AS max_trip_duration_minutes,
      MIN(trip_duration_minutes) AS min_trip_duration_minutes
FROM uber_requests;      

-- Checking completed trip count
SELECT 
      COUNT(*) AS completed_trip,
      COUNT(trip_duration_minutes) AS trips_with_duration
FROM uber_requests
WHERE `Status` = 'Trip Completed' ;

-- Duplicate Records checking.
SELECT 
		COUNT(*) AS total_records,
        COUNT(DISTINCT `Request id`) AS unique_requests
FROM uber_requests;     

-- HOURLY DEMAND ANALYSIS
-- At what time of the day do the customers requests fro Uber rides?
SELECT 
      HOUR(request_datetime) AS request_hour,
      COUNT(*) AS total_requests
FROM uber_requests
GROUP BY HOUR(request_datetime)
ORDER BY request_hour;   

-- Top 5 busiest hours.
SELECT request_hour,
       total_requests,
       RANK() OVER(ORDER BY total_requests DESC
       ) AS demand_rank
FROM(SELECT 
      HOUR(request_datetime) AS request_hour,
      COUNT(*) AS total_requests
FROM uber_requests
GROUP BY HOUR(request_datetime)
) AS hourly_demand
ORDER BY demand_rank;

-- Hourly demand vs Trip status.
SELECT
      HOUR(request_datetime) AS request_hour,
      `Status`,
      COUNT(*) AS total_requests
FROM uber_requests
GROUP BY HOUR(request_datetime),
         `Status`
ORDER BY request_hour;         

-- Peak demand Vs Vehichle Availability.
SELECT 
      HOUR(request_datetime) AS request_hour,
      COUNT(*) AS total_requests,
      SUM(`Status` = 'No Cars Available') AS unvailable_vehichle,
      ROUND(SUM(`Status` = 'No Cars Available') * 100.0/ COUNT(*), 2) AS no_vehichle_percentage
FROM uber_requests
GROUP BY HOUR(request_datetime)
ORDER BY unvailable_vehichle DESC;      

-- Cancellation percentage by pickup point.
SELECT 
      `Pickup point`,
      COUNT(*) AS total_requests,
      SUM(`Status` = 'Cancelled') AS cancelled_requests,
      ROUND(SUM(`Status` = 'Cancelled') * 100.0/ COUNT(*), 2) AS cancelled_percentage
FROM uber_requests
GROUP BY `Pickup point`;

-- Trip Status percentage by Pickup point.
SELECT 
      `Pickup point`,
      COUNT(*) AS total_requests,
      
      SUM(`Status` = 'Trip Completed') AS completed_trip,
      ROUND(SUM(`Status` = 'Trip Completed') * 100.0/COUNT(*), 2) AS trip_completed_percentage,
      
      SUM(`Status` = 'Cancelled') AS cancelled_trip,
      ROUND(SUM(`Status` = 'Cancelled') * 100.0/ COUNT(*), 2) AS cancelled_percentage,
      
      SUM(`status` = 'No Cars Available') AS no_cars,
      ROUND(SUM(`Status` = 'No Cars Available') * 100.0/ COUNT(*), 2) AS no_cars_percentage
FROM uber_requests
GROUP BY `Pickup point`;  

-- check for identical duplicate rows.
SELECT
    `Request id`,
    `Pickup point`,
    `Driver id`,
    `Status`,
    `Request timestamp`,
    `Drop timestamp`,
    COUNT(*) AS duplicate_count
FROM uber_requests
GROUP BY
    `Request id`,
    `Pickup point`,
    `Driver id`,
    `Status`,
    `Request timestamp`,
    `Drop timestamp`
HAVING COUNT(*) > 1;    

-- ==========================================
-- FINAL BUSINESS INSIGHTS
-- ==========================================

-- 1. Overall trip completion rate: 41.97%
-- 2. No cars available: 39.29%
-- 3. City cancellation rate: 30.40%
-- 4. Airport cancellation rate: 6.11%
-- 5. Airport no-car rate: 52.90%
-- 6. Peak demand hour: 6 PM (510 requests)
-- 7. Average trip duration: 52.12 minutes
      
       

