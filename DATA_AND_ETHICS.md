# Data Provenance and Ethics Statement

- **100% Synthetic Non-Clinical Data:** Every record in `departments.csv`, `time_slots.csv`, `patients_anon.csv`, and `appointments.csv` is programmatically generated in Python (`src/generate_data.py`) using fixed random seeds for reproducibility.
- **Zero PHI / Clinical Fields / PII:** This repository contains **zero** Protected Health Information (PHI), medical diagnoses, test results, symptoms, prescriptions, clinical notes, provider names, patient names, email addresses, phone numbers, street addresses, dates of birth, or government/insurance identifiers.
- **Strictly Operational Scheduling Scope:** Records include only anonymous patient keys (`PAT-00001`), coarse age-group buckets (`18-30`, `31-45`, `46-60`, `61+`), department labels, appointment date/weekday/slot hour, booking lead days, SMS reminder sent flag (`0`/`1`), and operational attendance status (`Attended` / `No-Show`).
- **No External Datasets:** No Kaggle healthcare datasets, hospital EHR exports, web-scraped content, or third-party proprietary code are included or referenced.
- **Intended Purpose:** Educational portfolio demonstration of SQL schema design, scheduling-flow EDA, and Tableau dashboard specification.
