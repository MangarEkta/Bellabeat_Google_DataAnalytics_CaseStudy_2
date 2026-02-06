
-- USER ENGAGEMENT OVERVIEW

SELECT 
    -- Total days in the dataset
    COUNT(*) AS total_records,

    -- Number of unique users
    COUNT(DISTINCT id) AS total_unique_users,
    
    -- Average daily steps (Across all users and all days)
    ROUND(AVG(total_steps), 0) AS avg_daily_steps,
    
    -- Distribution of steps(min/median/max)
    MIN(total_steps) AS min_daily_steps,
    APPROX_QUANTILES(total_steps, 2)[OFFSET(1)] AS median_daily_steps,
    MAX(total_steps) AS max_daily_steps,
FROM 
    `bellabeat-case-study-485514.fitbit_data.master_daily_final`
WHERE total_steps IS NOT NULL;

-- User Persona Summary Table

CREATE OR REPLACE TABLE fitbit_data.user_summary AS
SELECT
    id,
  -- engagement
    COUNT(DISTINCT activity_date) AS total_days_logged,
  -- averages
    AVG(total_steps) AS avg_steps,
    AVG(calories) AS avg_calories,
    AVG(total_minutes_asleep) AS avg_sleep,
  
    AVG(very_active_mins + fairly_active_mins + lightly_active_mins) AS avg_active_mins,
    AVG(sedentary_mins) AS avg_sedentary_mins,
    -- intensity behavior
    AVG(very_active_mins + fairly_active_mins) AS avg_mvpa_minutes,
    -- % of high-intensity days
    SAFE_DIVIDE(
        SUM(CASE WHEN (very_active_mins + fairly_active_mins) >= 30 THEN 1 ELSE 0 END),
        COUNT(*)
    ) * 100 AS pct_high_intensity_days,
    -- segmentation layer(based on days logged in)
    CASE
        WHEN COUNT(DISTINCT activity_date) >= 25 THEN 'High Use'
        WHEN COUNT(DISTINCT activity_date) BETWEEN 15 AND 24 THEN 'Moderate Use'
        ELSE 'Low Use'
    END AS usage_tier,
    -- segmentation based on avg total_steps
    CASE 
        WHEN AVG(total_steps) < 5000 THEN 'Sedentary'
        WHEN AVG(total_steps) BETWEEN 5000 AND 7499 THEN 'Lightly Active'
        WHEN AVG(total_steps) BETWEEN 7500 AND 9999 THEN 'Fairly Active'
        WHEN AVG(total_steps) >= 10000 THEN 'Very Active'
    END AS activity_segment,
    CASE
        WHEN avg(total_minutes_asleep) >= 420 THEN 'Good Sleep'
        ELSE 'Poor Sleep'
    END AS sleep_quality
FROM `bellabeat-case-study-485514.fitbit_data.master_daily_final`
GROUP BY id;

SELECT * FROM `bellabeat-case-study-485514.fitbit_data.user_summary`;

-- User Count and User % in each Usage Tier( Number of Days logged in)

SELECT
    usage_tier,
    COUNT(*) as user_count,
    ROUND(COUNT(*) * 100/ SUM(COUNT(*)) OVER(), 2) AS percentage_of_total
FROM `bellabeat-case-study-485514.fitbit_data.user_summary`
GROUP BY 1;

-- CORRELATION AND EFFICIENCY
--  Compare total steps, total active minutes, mvpa minutes and the calories burned for each date
SELECT
    activity_date,
    id,
    total_steps,
    calories,
    (very_active_mins + fairly_active_mins) AS mvpa_minutes,
    (very_active_mins + fairly_active_mins + lightly_active_mins) AS total_active_mins
FROM `bellabeat-case-study-485514.fitbit_data.master_daily_final`
WHERE calories IS NOT NULL;

-- Correlations ( What is burning calories more)

SELECT
    ROUND(CORR(total_steps, calories),2) AS corr_steps_calories,
    ROUND(CORR(very_active_mins + fairly_active_mins, calories),2) AS corr_mvpa_calories,
    ROUND(CORR(very_active_mins + fairly_active_mins + lightly_active_mins, calories),2) AS corr_active_calories
FROM `bellabeat-case-study-485514.fitbit_data.master_daily_final`;

-- Steps vs mvpa Minutes Efficiency 

SELECT 
    id,
    -- Step Efficiency: Calories burned per 1000 steps
    CASE WHEN avg_steps > 0 
         THEN (avg_calories / avg_steps) * 1000 
         ELSE 0 END AS cal_per_1k_steps,
    
    -- Intensity Efficiency: Calories burned per 1 minute of MVPA
    CASE WHEN  avg_mvpa_minutes > 0 
         THEN avg_calories / avg_mvpa_minutes
         ELSE 0 END AS cal_per_mvpa_min,
   activity_segment -- Based on average steps
FROM `bellabeat-case-study-485514.fitbit_data.user_summary`;

-- TIME BASED USAGE PATTERN
-- Check Avg Steps, Avg mvpa Minutes and Avg Calories for Day of Week
SELECT
    day_of_week,
    EXTRACT(DAYOFWEEK FROM activity_date) AS day_num, -- Useful for sorting,
    ROUND(AVG(total_steps), 0) AS avg_steps,
    ROUND(AVG(very_active_mins + fairly_active_mins), 0) AS avg_mvpa_mins,
    ROUND(AVG(calories), 0) AS avg_calories

FROM `bellabeat-case-study-485514.fitbit_data.master_daily_final`
GROUP BY 1,2
order by 2;

-- Weekday vs. Weekend Behavior

SELECT 
    CASE 
        WHEN EXTRACT(DAYOFWEEK FROM activity_date) IN (1, 7) THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,
    ROUND(AVG(total_steps), 0) AS avg_steps,
    ROUND(AVG(very_active_mins + fairly_active_mins), 0) AS avg_mvpa_mins,
    ROUND(AVG(calories), 0) AS avg_calories
FROM 
    `bellabeat-case-study-485514.fitbit_data.master_daily_final`
GROUP BY 1;

-- Hourly Step Trends

SELECT 
    EXTRACT(HOUR FROM activity_hour) AS hour_of_day,
    ROUND(AVG(total_steps), 0) AS avg_steps
FROM 
    `bellabeat-case-study-485514.fitbit_data.hourly_steps_clean`
GROUP BY 1
ORDER BY 1;

-- Avg Intensity by Hour of Day and Day of Week

SELECT
    EXTRACT(HOUR FROM activity_hour) AS hour_of_day,
    FORMAT_DATE('%A', activity_hour) AS day_of_week,
    AVG(total_intensity) AS avg_intensity

FROM `bellabeat-case-study-485514.fitbit_data.hourly_intensity_clean`
GROUP BY 1,2
ORDER BY 1;

-- HEALTH AND SLEEP
-- Users tracking sleep and activity

SELECT 
    COUNT(DISTINCT id) AS total_logged_users,
    -- Count users who have at least one sleep record (not null)
    COUNT(DISTINCT CASE WHEN total_sleep_records IS NOT NULL THEN id END) AS dual_trackers,
    -- Count users who never tracked sleep
    COUNT(DISTINCT id) - COUNT(DISTINCT CASE WHEN total_sleep_records IS NOT NULL THEN id END) AS activity_only_trackers,
    -- The percentage of "Power Users"
    ROUND(
        COUNT(DISTINCT CASE WHEN total_sleep_records IS NOT NULL THEN id END) * 100 / 
        COUNT(DISTINCT id), 2
    ) AS pct_tracking_both
FROM 
    `bellabeat-case-study-485514.fitbit_data.master_daily_final`;

-- Sedentary Behavior Vs Health & Sleep

SELECT
    id,
    AVG(sedentary_mins) AS avg_sedentary,
    AVG(total_minutes_asleep) AS avg_minutes_asleep,
    AVG(total_time_in_bed) AS avg_time_in_bed,
    -- Efficiency: Percentage of time in bed actually spent sleeping
    ROUND(AVG(total_minutes_asleep) / AVG(total_time_in_bed), 2) AS sleep_efficiency,
    -- Bedtime restlessness (Time spent awake in bed)
    AVG(total_time_in_bed - total_minutes_asleep) AS avg_awake_in_bed_mins
FROM `bellabeat-case-study-485514.fitbit_data.master_daily_final`
WHERE total_minutes_asleep IS NOT NULL
GROUP BY 1;

-- Correlation Between Sedentary Mins vs Minutes Asleep/Calories

SELECT
    ROUND(CORR(sedentary_mins, total_minutes_asleep),2) AS corr_sedentary_sleep,
    ROUND(CORR(sedentary_mins, calories),2) AS corr_sedentary_calories
FROM `bellabeat-case-study-485514.fitbit_data.master_daily_final`;

