-- =============================================================================
-- Hospital Patient Flow Analysis - 9 Operational T-SQL Queries (Non-Clinical)
-- =============================================================================

-- Q1: Overall appointment attendance & no-show KPIs
SELECT
    COUNT(*) AS total_appointments,
    SUM(CASE WHEN appointment_status = 'Attended' THEN 1 ELSE 0 END) AS attended_count,
    SUM(CAST(no_show_flag AS INT)) AS no_show_count,
    ROUND(AVG(CAST(no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct,
    ROUND((1.0 - AVG(CAST(no_show_flag AS FLOAT))) * 100.0, 2) AS show_up_rate_pct,
    ROUND(AVG(CAST(lead_days AS FLOAT)), 1) AS avg_lead_days,
    ROUND(AVG(CAST(sms_reminder_sent AS FLOAT)) * 100.0, 2) AS sms_coverage_pct
FROM dbo.appointments;
GO

-- Q2: No-show rate by booking lead-time bucket
SELECT
    CASE
        WHEN lead_days <= 2  THEN '01: 0-2 days'
        WHEN lead_days <= 7  THEN '02: 3-7 days'
        WHEN lead_days <= 14 THEN '03: 8-14 days'
        WHEN lead_days <= 30 THEN '04: 15-30 days'
        ELSE '05: 31+ days'
    END AS lead_bucket,
    COUNT(*) AS total_appointments,
    SUM(CAST(no_show_flag AS INT)) AS no_shows,
    ROUND(AVG(CAST(no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct
FROM dbo.appointments
GROUP BY
    CASE
        WHEN lead_days <= 2  THEN '01: 0-2 days'
        WHEN lead_days <= 7  THEN '02: 3-7 days'
        WHEN lead_days <= 14 THEN '03: 8-14 days'
        WHEN lead_days <= 30 THEN '04: 15-30 days'
        ELSE '05: 31+ days'
    END
ORDER BY lead_bucket;
GO

-- Q3: SMS reminder effectiveness & lift calculation
WITH rem_rates AS (
    SELECT
        sms_reminder_sent,
        COUNT(*) AS appointments,
        ROUND(AVG(CAST(no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct
    FROM dbo.appointments
    GROUP BY sms_reminder_sent
)
SELECT
    CASE WHEN sms_reminder_sent = 1 THEN 'SMS Sent' ELSE 'No SMS' END AS reminder_group,
    appointments,
    no_show_rate_pct,
    ROUND(
        MAX(CASE WHEN sms_reminder_sent = 0 THEN no_show_rate_pct END) OVER ()
        - no_show_rate_pct,
        2
    ) AS abs_no_show_reduction_pp
FROM rem_rates
ORDER BY sms_reminder_sent;
GO

-- Q4: Department volume and no-show ranking
SELECT
    d.department_name,
    COUNT(*) AS total_appointments,
    SUM(CAST(a.no_show_flag AS INT)) AS no_shows,
    ROUND(AVG(CAST(a.no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct,
    ROUND(AVG(CAST(a.lead_days AS FLOAT)), 1) AS avg_lead_days,
    RANK() OVER (ORDER BY AVG(CAST(a.no_show_flag AS FLOAT)) DESC) AS risk_rank
FROM dbo.appointments AS a
INNER JOIN dbo.departments AS d ON a.department_id = d.department_id
GROUP BY d.department_name
ORDER BY risk_rank;
GO

-- Q5: Weekday x Slot Hour congestion & no-show matrix
SELECT
    a.weekday_num,
    a.weekday,
    a.slot_hour,
    COUNT(*) AS total_bookings,
    ROUND(AVG(CAST(a.no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct
FROM dbo.appointments AS a
GROUP BY a.weekday_num, a.weekday, a.slot_hour
ORDER BY a.weekday_num, a.slot_hour;
GO

-- Q6: Monthly scheduling volume & no-show trend
SELECT
    CONVERT(CHAR(7), appointment_date, 120) AS year_month,
    COUNT(*) AS total_appointments,
    ROUND(AVG(CAST(no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct,
    ROUND(AVG(CAST(sms_reminder_sent AS FLOAT)) * 100.0, 2) AS sms_coverage_pct
FROM dbo.appointments
GROUP BY CONVERT(CHAR(7), appointment_date, 120)
ORDER BY year_month;
GO

-- Q7: Age-group bucket operational attendance comparison
SELECT
    p.age_group_bucket,
    COUNT(*) AS total_appointments,
    ROUND(AVG(CAST(a.sms_reminder_sent AS FLOAT)) * 100.0, 2) AS sms_coverage_pct,
    ROUND(AVG(CAST(a.no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct
FROM dbo.appointments AS a
INNER JOIN dbo.patients_anon AS p ON a.patient_id = p.patient_id
GROUP BY p.age_group_bucket
ORDER BY no_show_rate_pct DESC;
GO

-- Q8: Peak vs non-peak slot utilization summary
SELECT
    CASE WHEN s.is_peak_slot = 1 THEN 'Peak Slot' ELSE 'Standard Slot' END AS slot_type,
    COUNT(*) AS total_bookings,
    COUNT(DISTINCT a.appointment_date) AS active_days,
    ROUND(AVG(CAST(a.no_show_flag AS FLOAT)) * 100.0, 2) AS no_show_rate_pct
FROM dbo.appointments AS a
INNER JOIN dbo.time_slots AS s ON a.slot_id = s.slot_id
GROUP BY s.is_peak_slot;
GO

-- Q9: Repeat no-show anonymous patients (HAVING >= 2 missed slots)
SELECT
    patient_id,
    COUNT(*) AS total_bookings,
    SUM(CAST(no_show_flag AS INT)) AS missed_appointments,
    ROUND(AVG(CAST(no_show_flag AS FLOAT)) * 100.0, 2) AS personal_no_show_pct
FROM dbo.appointments
GROUP BY patient_id
HAVING SUM(CAST(no_show_flag AS INT)) >= 2
ORDER BY missed_appointments DESC, total_bookings DESC;
GO
