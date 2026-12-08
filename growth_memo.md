# Growth Memo: PesaPap Onboarding Experiment & Core KPI Performance

**To:** Head of Growth, PesaPap  
**From:** Growth Analytics  
**Subject:** Rollout Recommendation for Simplified Onboarding Screen (Experiment B)  

---

## 1. Result
In our randomized A/B test across **3,000 new signups**, the simplified onboarding screen (**Group B**) increased onboarding conversion from **10.46%** (151/1,443 in Group A) to **13.81%** (215/1,557 in Group B).
* **Absolute Lift:** **+3.34 percentage points** (`95% CI: [+1.01%, +5.67%]`)
* **Relative Lift:** **+31.96%**
* **Statistical Significance:** Pearson’s chi-square test yields chi2 = 7.82 with **p = 0.0052** (p < 0.05), allowing us to reject the null hypothesis (H0). Sample split was balanced (48.1% Control vs. 51.9% Variant).

---

## 2. Impact
Across the 4-month observation window (Jan–Apr 2026 signups), PesaPap recorded **KES 10,956,778** in valid Gross Transaction Volume (GTV) across **8,263 transactions** (**AOV: KES 1,326.00**; **2,716** transacting users, averaging **KES 4,034.16** in GTV per active user).

Rolling out the simplified onboarding flow to 100% of new traffic is projected to deliver:
* **~100 incremental converted users** per 3,000 signups (`3,000 × 3.34%`).
* **~KES 404,000 in incremental gross transaction volume** per 3,000 signups (`100.3 × KES 4,034.16` average active-user GTV), assuming newly converted users transact at historical baseline rates.
* Lower effective Customer Acquisition Cost (CAC) across all paid and agent channels by converting ~32% more top-of-funnel signups without additional marketing spend.

---

## 3. Recommendation
**Ship the simplified onboarding screen (Group B) to 100% of users immediately**, paired with two post-launch monitoring steps:
1. **Track downstream 30-day retention and AOV** for users onboarded via Group B to confirm that faster signups do not attract lower-intent users.
2. **Audit the transaction ingestion pipeline** to resolve the timestamp anomaly discovered during data validation.

---

## 4. Caveats
* **Pre-Signup Timestamp Anomaly (31.14% of raw rows):** Data validation revealed **3,737 of 12,000 transactions** had a `txn_date` prior to the user's `signup_date`. These impossible records were excluded from all KPI, RFM, and cohort calculations; engineering must investigate whether backdated logs or clock-skew caused this discrepancy.
* **Gross GTV vs. Net Revenue:** The `transactions` table records gross payment value (KES) rather than PesaPap's net take-rate/commission revenue, and marketing spend is unavailable to compute exact KES CAC.
* **Incomplete Trailing Cohorts:** Transaction logging ends on **June 13, 2026**, making June 2026 a partial month (~13 days) and leaving April 2026 signups with fewer than 60 full days of maturity.
* **Experiment Scope:** The experiment table measures binary onboarding conversion (`converted`), which is not directly linked to downstream transaction volume per variant in the current schema.
