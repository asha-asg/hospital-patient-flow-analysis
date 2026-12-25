"""Generate 100% synthetic, strictly non-clinical appointment scheduling datasets.

Outputs four relational CSV tables in data/processed/:
  - departments.csv
  - time_slots.csv
  - patients_anon.csv
  - appointments.csv

Contains ZERO PII, ZERO PHI, and ZERO diagnoses, prescriptions, or clinical notes.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
import pandas as pd

SEED = 202605
PROJECT_ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = PROJECT_ROOT / "data" / "processed"
N_PATIENTS = 4500
N_APPOINTMENTS = 15000

DEPT_SPECS = [
    ("DEPT-01", "General Outpatient", 0.24, 0.05),
    ("DEPT-02", "Orthopedics Clinic", 0.16, 0.00),
    ("DEPT-03", "Cardiology Clinic", 0.14, -0.04),
    ("DEPT-04", "Dermatology Clinic", 0.16, 0.08),
    ("DEPT-05", "ENT Clinic", 0.15, 0.04),
    ("DEPT-06", "Physical Therapy", 0.15, 0.10),
]

WEEKDAYS = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
WEEKDAY_IDX_MAP = {0: "Monday", 1: "Tuesday", 2: "Wednesday", 3: "Thursday", 4: "Friday", 5: "Saturday"}


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)

    departments = pd.DataFrame(
        [
            {"department_id": did, "department_name": dname, "daily_slot_capacity": int(round(wt * 130))}
            for did, dname, wt, _ in DEPT_SPECS
        ]
    )
    dept_ids = [d[0] for d in DEPT_SPECS]
    dept_weights = [d[2] for d in DEPT_SPECS]
    dept_nosh_bias = {d[0]: d[3] for d in DEPT_SPECS}

    # 10 hourly clinic blocks (08:00 through 17:00)
    slot_rows = []
    for idx, hr in enumerate(range(8, 18), start=1):
        block = "Morning" if hr < 12 else ("Midday" if hr < 14 else "Afternoon")
        peak = 1 if hr in (9, 10, 11, 14, 15) else 0
        slot_rows.append(
            {
                "slot_id": f"SLOT-{idx:02d}",
                "slot_hour": hr,
                "slot_label": f"{hr:02d}:00",
                "day_block": block,
                "is_peak_slot": peak,
                "max_bookings_per_day": 14 if peak else 10,
            }
        )
    time_slots = pd.DataFrame(slot_rows)
    slot_ids = time_slots["slot_id"].to_numpy()
    slot_hour_map = dict(zip(time_slots["slot_id"], time_slots["slot_hour"]))
    slot_probs = np.array([0.07, 0.14, 0.16, 0.13, 0.08, 0.07, 0.12, 0.11, 0.07, 0.05])
    slot_probs /= slot_probs.sum()

    patients = pd.DataFrame(
        {
            "patient_id": [f"PAT-{i:05d}" for i in range(1, N_PATIENTS + 1)],
            "age_group_bucket": rng.choice(
                ["18-30", "31-45", "46-60", "61+"],
                size=N_PATIENTS,
                p=[0.24, 0.28, 0.26, 0.22],
            ),
            "portal_enrolled_flag": rng.choice([0, 1], size=N_PATIENTS, p=[0.42, 0.58]),
        }
    )
    pat_ids = patients["patient_id"].to_numpy()
    pat_age_map = dict(zip(patients["patient_id"], patients["age_group_bucket"]))
    pat_portal_map = dict(zip(patients["patient_id"], patients["portal_enrolled_flag"]))

    # 6-month scheduling window (Mon-Sat only, 2025-07-01 through 2025-12-31)
    all_days = pd.date_range("2025-07-01", "2025-12-31", freq="D")
    clinic_days = [d for d in all_days if d.day_of_week < 6]
    day_weights = np.array(
        [1.22 if d.day_of_week == 0 else (1.14 if d.day_of_week == 1 else (0.72 if d.day_of_week == 5 else 1.00)) for d in clinic_days],
        dtype=float,
    )
    day_weights /= day_weights.sum()

    chosen_day_idx = rng.choice(len(clinic_days), size=N_APPOINTMENTS, p=day_weights)
    chosen_days = sorted(clinic_days[i] for i in chosen_day_idx)
    chosen_pats = rng.choice(pat_ids, size=N_APPOINTMENTS, replace=True)
    chosen_depts = rng.choice(dept_ids, size=N_APPOINTMENTS, p=dept_weights)
    chosen_slots = rng.choice(slot_ids, size=N_APPOINTMENTS, p=slot_probs)

    # Booking lead days (skewed right, 0 to 60 days ahead)
    lead_days = np.clip(np.round(rng.gamma(2.1, 7.2, size=N_APPOINTMENTS)).astype(int), 0, 60)

    # SMS reminder sent flag (slightly higher for portal-enrolled patients & longer lead times)
    rem_prob = np.array(
        [
            0.74 if (pat_portal_map[chosen_pats[i]] == 1 and lead_days[i] >= 2)
            else (0.58 if lead_days[i] >= 2 else 0.35)
            for i in range(N_APPOINTMENTS)
        ]
    )
    sms_sent = (rng.uniform(0, 1, size=N_APPOINTMENTS) < rem_prob).astype(int)

    rows = []
    for i in range(N_APPOINTMENTS):
        appt_date = chosen_days[i]
        wd_idx = appt_date.day_of_week
        wd_name = WEEKDAY_IDX_MAP[wd_idx]
        pid = str(chosen_pats[i])
        did = str(chosen_depts[i])
        sid = str(chosen_slots[i])
        hr = int(slot_hour_map[sid])
        ld = int(lead_days[i])
        sms = int(sms_sent[i])
        age_grp = pat_age_map[pid]

        # Realistic operational no-show probability model (non-clinical)
        logit = (
            -1.75
            + (0.042 * min(ld, 40))
            + (-0.72 if sms == 1 else 0.32)
            + (0.35 if wd_name in ("Monday", "Saturday") else 0.0)
            + (0.28 if hr in (8, 16, 17) else -0.05)
            + (0.38 if age_grp == "18-30" else (-0.28 if age_grp == "61+" else 0.0))
            + dept_nosh_bias[did] * 2.2
        )
        nosh_prob = 1.0 / (1.0 + np.exp(-logit))
        no_show = int(rng.uniform(0, 1) < nosh_prob)

        rows.append(
            {
                "appointment_id": f"APPT-{i+1:06d}",
                "patient_id": pid,
                "department_id": did,
                "slot_id": sid,
                "appointment_date": appt_date.strftime("%Y-%m-%d"),
                "weekday": wd_name,
                "weekday_num": wd_idx + 1,
                "slot_hour": hr,
                "lead_days": ld,
                "sms_reminder_sent": sms,
                "appointment_status": "No-Show" if no_show == 1 else "Attended",
                "no_show_flag": no_show,
            }
        )

    appointments = pd.DataFrame(rows)

    departments.to_csv(OUT_DIR / "departments.csv", index=False)
    time_slots.to_csv(OUT_DIR / "time_slots.csv", index=False)
    patients.to_csv(OUT_DIR / "patients_anon.csv", index=False)
    appointments.to_csv(OUT_DIR / "appointments.csv", index=False)

    print("Generated synthetic non-clinical scheduling datasets:")
    for name, df in [
        ("departments.csv", departments),
        ("time_slots.csv", time_slots),
        ("patients_anon.csv", patients),
        ("appointments.csv", appointments),
    ]:
        print(f"  {name:<20}: {len(df):,} rows")
    print(f"  Overall No-Show Rate: {appointments['no_show_flag'].mean()*100:.2f}%")


if __name__ == "__main__":
    main()
