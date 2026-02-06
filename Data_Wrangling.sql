-- Verify Row counts (per table) Row counts

SELECT COUNT(*) FROM `bellabeat-case-study-485514.fitbit_data.daily_activity` ;
SELECT COUNT(*)  FROM `bellabeat-case-study-485514.fitbit_data.hourly_steps` ;
SELECT COUNT(*)  FROM `bellabeat-case-study-485514.fitbit_data.sleep_day` ;
SELECT COUNT(*)  FROM `bellabeat-case-study-485514.fitbit_data.weight_log` ;
SELECT COUNT(*)  FROM `bellabeat-case-study-485514.fitbit_data.hourly_intensity` ;

-- Verify number of unique users (per table)

SELECT 'daily_activity' AS table_name, COUNT(DISTINCT Id) AS unique_users
FROM `bellabeat-case-study-485514.fitbit_data.daily_activity`
UNION ALL
SELECT 'heart_rate_seconds' AS table_name, COUNT(DISTINCT Id) AS unique_users
FROM `bellabeat-case-study-485514.fitbit_data.heart_rate_seconds`
UNION ALL
SELECT 'hourly_steps' AS table_name, COUNT(DISTINCT Id) AS unique_users
FROM `bellabeat-case-study-485514.fitbit_data.hourly_steps`
UNION ALL
SELECT 'sleep_day' AS table_name, COUNT(DISTINCT Id) AS unique_users
FROM `bellabeat-case-study-485514.fitbit_data.sleep_day`
UNION ALL
SELECT 'weight_log' AS table_name, COUNT(DISTINCT Id) AS unique_users
FROM `bellabeat-case-study-485514.fitbit_data.weight_log`
UNION ALL
SELECT 'hourly_intensity' AS table_name, COUNT(DISTINCT Id) AS unique_users
FROM `bellabeat-case-study-485514.fitbit_data.hourly_intensity`;

--Check for duplicates(daily_activity table)

SELECT
  Id,
  ActivityDate,
  COUNT(*) AS row_count
FROM `bellabeat-case-study-485514.fitbit_data.daily_activity`
GROUP BY Id, ActivityDate
HAVING COUNT(*) > 1;

--Check for duplicates(hourly_steps table)

SELECT
  Id,
  ActivityHour,
  COUNT(*) AS row_count
FROM `bellabeat-case-study-485514.fitbit_data.hourly_steps`
GROUP BY Id, ActivityHour
HAVING COUNT(*) > 1;

--Check for duplicates(sleep_day table)

SELECT
  Id,
  SleepDay,
  COUNT(*) AS row_count
FROM `bellabeat-case-study-485514.fitbit_data.sleep_day`
GROUP BY Id, SleepDay
HAVING COUNT(*) > 1; ##sleep_day has 3 duplicates rows

-- Check for rows for missing critical values(not '0')

SELECT
  COUNTIF(Id IS NULL) AS id_nulls,
  COUNTIF(ActivityDate IS NULL) AS date_nulls,
  COUNTIF(TotalSteps IS NULL) AS steps_nulls,
  COUNTIF(TotalDistance IS NULL) AS dist_nulls,
  COUNTIF(Calories IS NULL) AS calories_nulls
FROM `bellabeat-case-study-485514.fitbit_data.daily_activity`; -- Resulted in zero null

SELECT
  COUNTIF(Id IS NULL) AS id_nulls,
  COUNTIF(ActivityHour IS NULL) AS date_nulls,
  COUNTIF( StepTotal IS NULL) AS steps_nulls
FROM `fitbit_data.hourly_steps`; -- Resulted in zero null

SELECT
  COUNTIF(Id IS NULL) AS id_nulls,
  COUNTIF(ActivityHour IS NULL) AS date_nulls,
  COUNTIF( Calories IS NULL) AS calories_nulls
FROM `bellabeat-case-study-485514.fitbit_data.hourly_calories`; -- Resulted in zero null

-- verify if values in TotalDistance column and TrackerDistance column are same or not

SELECT 
    TotalDistance,
     TrackerDistance
FROM 
    `bellabeat-case-study-485514.fitbit_data.daily_activity`
WHERE 
    TotalDistance != TrackerDistance; #Both table have similar values

-- verify the values in LoggedActivitiesDistance column

SELECT 
    LoggedActivitiesDistance
FROM 
    `bellabeat-case-study-485514.fitbit_data.daily_activity`
WHERE 
    LoggedActivitiesDistance != 0; #most values are 0

-- Column Standardization & Datatype Conversion(daily_activity table)

CREATE OR REPLACE TABLE `fitbit_data.daily_activity_clean` AS
SELECT 
  CAST(Id AS STRING) AS id, --Id is in integer format, changing it to string
  ActivityDate AS activity_date, -- Already date format
  TotalSteps AS total_steps,
  TotalDistance AS total_dist,
  VeryActiveDistance As very_active_dist,
  ModeratelyActiveDistance As moderate_active_dist,
  LightActiveDistance As light_active_dist,
  SedentaryActiveDistance As sedentary_active_dist,
  VeryActiveMinutes AS very_active_mins,
  FairlyActiveMinutes AS fairly_active_mins,
  LightlyActiveMinutes AS lightly_active_mins,
  SedentaryMinutes AS sedentary_mins,
  Calories AS calories
FROM `bellabeat-case-study-485514.fitbit_data.daily_activity`;

--Column Standardization & Datatype Conversion(sleep_day table)

CREATE OR REPLACE TABLE `fitbit_data.sleep_day_v2` AS
SELECT 
  Id AS id,
  -- Fixing string "4/12/2016 12:00:00 AM" to DATE
  CAST(PARSE_TIMESTAMP('%m/%e/%Y %r', SleepDay) AS DATE) AS sleep_date,
  TotalSleepRecords AS total_sleep_records,
  TotalMinutesAsleep AS total_minutes_asleep,
  TotalTimeInBed AS total_time_in_bed
FROM `bellabeat-case-study-485514.fitbit_data.sleep_day`;

--Column Standardization & Datatype Conversion(hourly_steps table)

CREATE OR REPLACE TABLE `fitbit_data.hourly_steps_clean` AS
SELECT 
  Id AS id,
  -- Fixing string to DATETIME
  PARSE_DATETIME('%m/%e/%Y %r', ActivityHour) AS activity_hour,
  StepTotal AS total_steps -- Renamed to match daily_activity table for consistency
FROM `bellabeat-case-study-485514.fitbit_data.hourly_steps`;

-- Verify the length of ID across all tables

SELECT
  DISTINCT LENGTH(id) as id_length
FROM
`bellabeat-case-study-485514.fitbit_data.daily_activity_clean`;

-- Check min/max to verify the time frame

SELECT
  MIN(activity_date) AS min_date,
  MAX(activity_date) AS max_date
FROM `bellabeat-case-study-485514.fitbit_data.daily_activity_clean`;

SELECT
  MIN(activity_hour) AS min_date,
  MAX(activity_hour) AS max_date
FROM `bellabeat-case-study-485514.fitbit_data.hourly_steps_clean`;

-- Remove duplicates from sleep_day_v2 and create clean table

CREATE OR REPLACE TABLE `bellabeat-case-study-485514.fitbit_data.sleep_day_clean` AS
SELECT
      id, sleep_date, total_sleep_records, total_minutes_asleep, total_time_in_bed
FROM (
  SELECT *,
         ROW_NUMBER() OVER (PARTITION BY id, sleep_date) AS rn
  FROM `bellabeat-case-study-485514.fitbit_data.sleep_day_v2`
)
WHERE rn = 1;

-- Verify the rows count now
select count(*) from `fitbit_data.sleep_day_clean`; --previous count-413, now-410

-- Merge table view daily_activity_cleand and sleep_day_Clean

CREATE OR REPLACE TABLE `fitbit_data.master_daily_merge` AS
SELECT 
    A.*, 
    S.total_sleep_records,
    S.total_minutes_asleep,
    S.total_time_in_bed
FROM 
    `fitbit_data.daily_activity_clean` AS A
LEFT JOIN 
    `fitbit_data.sleep_day_clean` AS S
    ON A.id = S.id 
    AND A.activity_date = S.sleep_date;

-- Time Feature Extraction 

CREATE OR REPLACE TABLE `fitbit_data.master_daily_final` AS
SELECT 
    *,
    -- 1. Extract Day of Week for trend analysis
    FORMAT_DATE('%A', activity_date) AS day_of_week,
FROM 
    `fitbit_data.master_daily_merge`;
