-- =============================================================================
-- Hospital Patient Flow Analysis - Normalized T-SQL Schema (Non-Clinical Only)
-- Data policy: 100% synthetic scheduling records (zero PHI / zero PII).
-- =============================================================================

CREATE TABLE dbo.departments (
    department_id        VARCHAR(10)  NOT NULL,
    department_name      VARCHAR(40)  NOT NULL,
    daily_slot_capacity  INT          NOT NULL,
    CONSTRAINT PK_departments PRIMARY KEY (department_id),
    CONSTRAINT CK_dept_capacity CHECK (daily_slot_capacity > 0)
);
GO

CREATE TABLE dbo.time_slots (
    slot_id               VARCHAR(10)  NOT NULL,
    slot_hour             INT          NOT NULL,
    slot_label            CHAR(5)      NOT NULL,
    day_block             VARCHAR(15)  NOT NULL,
    is_peak_slot          BIT          NOT NULL,
    max_bookings_per_day  INT          NOT NULL,
    CONSTRAINT PK_time_slots PRIMARY KEY (slot_id),
    CONSTRAINT CK_slot_hour CHECK (slot_hour BETWEEN 7 AND 20),
    CONSTRAINT CK_slot_block CHECK (day_block IN ('Morning', 'Midday', 'Afternoon')),
    CONSTRAINT CK_slot_max CHECK (max_bookings_per_day > 0)
);
GO

CREATE TABLE dbo.patients_anon (
    patient_id            VARCHAR(12)  NOT NULL,
    age_group_bucket      VARCHAR(10)  NOT NULL,
    portal_enrolled_flag  BIT          NOT NULL,
    CONSTRAINT PK_patients_anon PRIMARY KEY (patient_id),
    CONSTRAINT CK_pat_age_bucket CHECK (age_group_bucket IN ('18-30', '31-45', '46-60', '61+'))
);
GO

CREATE TABLE dbo.appointments (
    appointment_id      VARCHAR(15)  NOT NULL,
    patient_id          VARCHAR(12)  NOT NULL,
    department_id       VARCHAR(10)  NOT NULL,
    slot_id             VARCHAR(10)  NOT NULL,
    appointment_date    DATE         NOT NULL,
    weekday             VARCHAR(12)  NOT NULL,
    weekday_num         INT          NOT NULL,
    slot_hour           INT          NOT NULL,
    lead_days           INT          NOT NULL,
    sms_reminder_sent   BIT          NOT NULL,
    appointment_status  VARCHAR(12)  NOT NULL,
    no_show_flag        BIT          NOT NULL,
    CONSTRAINT PK_appointments PRIMARY KEY (appointment_id),
    CONSTRAINT FK_appt_patient FOREIGN KEY (patient_id) REFERENCES dbo.patients_anon (patient_id),
    CONSTRAINT FK_appt_dept FOREIGN KEY (department_id) REFERENCES dbo.departments (department_id),
    CONSTRAINT FK_appt_slot FOREIGN KEY (slot_id) REFERENCES dbo.time_slots (slot_id),
    CONSTRAINT CK_appt_lead CHECK (lead_days >= 0 AND lead_days <= 90),
    CONSTRAINT CK_appt_wd CHECK (weekday_num BETWEEN 1 AND 6),
    CONSTRAINT CK_appt_status CHECK (
        (appointment_status = 'No-Show' AND no_show_flag = 1)
        OR (appointment_status = 'Attended' AND no_show_flag = 0)
    )
);
GO

CREATE INDEX IX_appt_date_dept ON dbo.appointments (appointment_date, department_id);
CREATE INDEX IX_appt_wd_hour ON dbo.appointments (weekday_num, slot_hour, no_show_flag);
GO
