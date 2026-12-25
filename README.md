# Hospital Patient Flow & Appointment No-Show Analysis

A strictly **non-clinical, zero-PHI**, beginner-to-intermediate Data Analyst portfolio project examining **15,000 synthetic outpatient scheduling appointments** using **Python**, **Jupyter Notebook**, **Microsoft SQL Server (T-SQL)**, and **Tableau** to measure **booking lead-time decay, SMS reminder lift, peak congestion, and no-show trends**.

## Business Problem

Outpatient clinics lose scheduling capacity and create avoidable waiting-room congestion when appointments go unfilled. Operations teams want to answer:
1. How strongly do booking lead times increase appointment no-show rates?
2. How much percentage-point lift do SMS reminders produce across departments?
3. Which weekdays and hours hit peak congestion, and how can clinics smooth demand without storing any clinical or personal patient data?

## Tools Used

- **Microsoft SQL Server (T-SQL):** Normalized 4-table non-clinical schema (`PK`, `FK`, `CHECK`, `NOT NULL`), `BULK INSERT` load notes, and 9 operational queries (`CASE WHEN`, CTEs, `RANK()`, `HAVING`)
- **Python & Jupyter Notebook:** Executed end-to-end EDA (`notebooks/01_patient_flow_eda.ipynb`) including integrity checks, `sqlite3` SQL verification, lead-time curves, SMS reminder bars, congestion heatmap, and 300 DPI visuals
- **Tableau (Build Guide):** Logical data model, layout wireframe, exact copy-paste Calculated Fields (`No-Show Rate %`, `Show-Up Rate %`, `Reminder Lift %`, `Peak Slot Utilization`), filters, and color palette in `dashboard/TABLEAU_BUILD_GUIDE.md`

## Architecture & Workflow

```mermaid
flowchart LR
    A["src/generate_data.py<br/>(15,000 non-clinical rows)"] --> B["data/processed/*.csv<br/>(4 normalized tables)"]
    B --> C["sql/*.sql<br/>(T-SQL Schema & 9 Queries)"]
    B --> D["notebooks/01_patient_flow_eda.ipynb<br/>(SQL Check & Scheduling EDA)"]
    B --> E["dashboard/TABLEAU_BUILD_GUIDE.md<br/>(Calculated Fields & Layout)"]
    D --> F["assets/charts/*.png"]
```

## Synthetic Data Schema & Ethics Note

Every record is **100% synthetically generated** (`SEED = 202605`) strictly for operational scheduling demonstration. There are **zero** patient names, contact details, dates of birth, diagnoses, prescriptions, test results, or clinical/PHI notes. See [DATA_AND_ETHICS.md](DATA_AND_ETHICS.md).

| File | Rows | Primary Key | Description |
| --- | ---: | --- | --- |
| `data/processed/departments.csv` | 6 | `department_id` | Outpatient operational units & daily slot capacity |
| `data/processed/time_slots.csv` | 10 | `slot_id` | Hourly blocks (`08:00`–`17:00`), day block, peak flag, max bookings/day |
| `data/processed/patients_anon.csv` | 4,500 | `patient_id` | Anonymous ID (`PAT-00001`), coarse age bucket (`18-30`..`61+`), portal flag |
| `data/processed/appointments.csv` | 15,000 | `appointment_id` | Date, weekday, slot hour, lead days, SMS flag, `Attended` / `No-Show` status |

## Key Insights (Computed from Generated Data)

- **Overall Operational Baseline:** Across **15,000** appointments (**158** operating clinic days), **11,338** attended (**75.59%** Show-Up Rate) and **3,662** missed (**24.41%** No-Show Rate), with **15.0 days** avg booking lead time and **66.55%** SMS reminder coverage.
- **SMS Reminder Lift:** Appointments **without** an SMS reminder (`5,018`) posted a **37.09%** no-show rate versus **18.04%** **with** an SMS reminder (`9,982`) — a **19.05 percentage-point** reduction.
- **Lead-Time Risk Curve:** No-show rates jump from **17.37%** (`3–7 days`) and **19.38%** (`0–2 days`) to **21.03%** (`8–14 days`), **28.52%** (`15–30 days`), and **41.02%** (`31+ days`).
- **Department Ranking:** `Dermatology Clinic` (**26.77%**) and `Physical Therapy` (**26.43%**) rank highest in no-shows, compared to `Cardiology Clinic` (**20.89%**).
- **Peak Slot Utilization & Age Buckets:** Peak slots (`09:00–11:00`, `14:00–15:00`) operate at **89.50%** utilization (`9,899` bookings). Across coarse non-PII age-group buckets, `18–30` shows **30.58%** no-shows vs. **19.90%** for `61+`. Additionally, **865** anonymous patients recorded `2+` missed appointments.

## Sample SQL Snippet (T-SQL)

```sql
-- Q3: SMS reminder effectiveness & absolute lift (percentage points)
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
        - no_show_rate_pct, 2
    ) AS abs_no_show_reduction_pp
FROM rem_rates
ORDER BY sms_reminder_sent;
```

Full scripts: [sql/01_schema.sql](sql/01_schema.sql), [sql/02_load_notes.sql](sql/02_load_notes.sql), [sql/03_analysis_queries.sql](sql/03_analysis_queries.sql).

## Visual Previews

| Booking Lead Time vs. No-Show Rate | SMS Reminder Effectiveness |
| --- | --- |
| ![Lead Time Curve](assets/charts/01_lead_time_vs_noshow.png) | ![SMS Effectiveness](assets/charts/02_sms_reminder_effectiveness.png) |

| Day-by-Hour Congestion Heatmap | No-Show Rate by Age-Group Bucket |
| --- | --- |
| ![Congestion Heatmap](assets/charts/03_day_hour_congestion_heatmap.png) | ![Age Bucket No-Show](assets/charts/04_age_bucket_noshow.png) |

## How to Run Locally in VS Code

1. Open the cloned repository folder in VS Code.
2. Recommended VS Code extensions (no `.vscode/` folder committed):
   - **Python** (`ms-python.python`)
   - **Jupyter** (`ms-toolsai.jupyter`)
   - **SQL Server (mssql)** (`ms-mssql.mssql`)
   - **Edit CSV** (`janisdd.vscode-edit-csv`)
   - **Markdown Preview Mermaid Support** (`bierner.markdown-mermaid`)
3. Install dependencies and run the pipeline:
   ```bash
   python -m venv .venv
   # Activate .venv, then:
   pip install -r requirements.txt
   python src/generate_data.py
   jupyter nbconvert --to notebook --execute --inplace notebooks/01_patient_flow_eda.ipynb
   ```
4. For SQL Server, execute `sql/01_schema.sql`, update `<project_folder>` in `sql/02_load_notes.sql`, and run `sql/03_analysis_queries.sql`.

## Manual Tableau Build Steps

No fabricated `.twbx` file is included. Load the four CSVs from `data/processed/` into Tableau Desktop or Tableau Public and follow [dashboard/TABLEAU_BUILD_GUIDE.md](dashboard/TABLEAU_BUILD_GUIDE.md) for the exact Calculated Fields (`No-Show Rate %`, `Show-Up Rate %`, `Reminder Lift %`, `Peak Slot Utilization`), wireframe, filters, and screenshot checklist.

## Interview Talking Points

- **HIPAA/Privacy-Conscious Design:** Demonstrating actionable scheduling optimization using *strictly non-clinical* metadata proves strong governance awareness before touching real healthcare systems.
- **Data-Backed Scheduling Levers:** Expanding SMS reminders beyond `66.55%` coverage (where sent reminders align with `-19.05 pp` lower no-shows) and re-confirming `15+ day` bookings tackle the two biggest avoidable loss drivers.
- **Normalized T-SQL Modeling:** Four tables enforce strict relational integrity (`CHECK` ensuring `appointment_status` and `no_show_flag` never contradict each other).
- **Capacity vs. Flow Thinking:** Pairing `89.50%` peak-slot utilization with the weekday × hour heatmap highlights where shifting routine follow-ups eases clinic bottlenecks.

## License

Released under the [MIT License](LICENSE).
