# Tableau Build Guide — Hospital Outpatient Flow & No-Show Dashboard

> No fabricated `.twbx` binary is bundled. Load the four non-clinical CSVs from `data/processed/` into Tableau Desktop or Tableau Public and follow this specification.

## 1. Logical Data Model

```mermaid
erDiagram
    departments ||--o{ appointments : "department_id (1:*)"
    time_slots ||--o{ appointments : "slot_id (1:*)"
    patients_anon ||--o{ appointments : "patient_id (1:*)"
```

## 2. Exact Copy-Paste Calculated Fields

- **No-Show Rate %** *(Percentage, 1 decimal)*:
  ```tableau
  SUM([no_show_flag]) / COUNT([appointment_id])
  ```

- **Show-Up Rate %** *(Percentage, 1 decimal)*:
  ```tableau
  1 - [No-Show Rate %]
  ```

- **Reminder Lift %** *(Percentage-point reduction in No-Show Rate with SMS vs without)*:
  ```tableau
  IF SUM(IF [sms_reminder_sent] = 0 THEN 1 ELSE 0 END) > 0
     AND SUM(IF [sms_reminder_sent] = 1 THEN 1 ELSE 0 END) > 0 THEN
      (SUM(IF [sms_reminder_sent] = 0 THEN [no_show_flag] ELSE 0 END)
       / SUM(IF [sms_reminder_sent] = 0 THEN 1 ELSE 0 END))
      -
      (SUM(IF [sms_reminder_sent] = 1 THEN [no_show_flag] ELSE 0 END)
       / SUM(IF [sms_reminder_sent] = 1 THEN 1 ELSE 0 END))
  END
  ```

- **Peak Slot Utilization** *(Bookings relative to configured peak-slot capacity across active dates)*:
  ```tableau
  IF COUNTD([appointment_date]) > 0 THEN
      SUM(IF [is_peak_slot] = 1 THEN 1 ELSE 0 END)
      / (COUNTD([appointment_date]) * 70)
  END
  ```

*(The 5 peak slots—09:00, 10:00, 11:00, 14:00, and 15:00—each hold `max_bookings_per_day = 14`, totaling **70** peak bookings per operating day. Alternatively, replace `70` with a Tableau parameter `[Daily Peak Capacity]` for scenario planning.)*

## 3. Dashboard Layout Wireframe (1366 × 768)

```text
+------------------------------------------------------------------------+
| HEADER: Outpatient Appointment Flow & No-Show Analytics                |
| Filters: Department | Weekday | SMS Reminder | Age Group Bucket        |
+------------------------------------------------------------------------+
| [No-Show Rate %] | [Show-Up Rate %] | [Reminder Lift %] | [Peak Util.] |
+------------------------------------------------------------------------+
| Line Chart:                               | Grouped Bar Chart:         |
| No-Show Rate % by Booking Lead-Time       | SMS Sent vs No SMS         |
| Bucket (0-2d through 31+d)                | No-Show % by Department    |
+-------------------------------------------+----------------------------+
| Highlight Table (Heatmap):                                             |
| Day-by-Hour Appointment Volume Congestion (Monday–Saturday × 08–17h)   |
+------------------------------------------------------------------------+
```

## 4. Filters & Controls

- `department_name` (Multiple values dropdown)
- `weekday` (Mon–Sat selector)
- `sms_reminder_sent` (All / Sent / Not Sent alias)
- `age_group_bucket` (`18-30`, `31-45`, `46-60`, `61+`)
- `appointment_date` (Date range slider)

## 5. Accessible Color Palette

| Role | Hex Code | Usage |
| --- | --- | --- |
| Primary Navy | `#1B365D` | Titles, No-SMS baseline bars |
| Positive Teal | `#009E73` | Show-Up Rate, SMS Reminder bars |
| Caution Amber | `#E69F00` | Moderate lead-time risk |
| Alert Coral | `#D55E00` | High no-show rate / congestion peaks |
| Neutral Canvas | `#F8FAFC` | Dashboard background |

## 6. Saving Screenshots & Tableau Public Link

1. Save clean screenshots into:
   - `dashboard/screenshots/01_patient_flow_overview.png`
   - `dashboard/screenshots/02_congestion_heatmap.png`
2. If publishing to Tableau Public, embed only the public dashboard link in `README.md`.
