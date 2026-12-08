# PesaPap Growth Analytics (`plp-da-a7-pesapap-growth-analytics`)

End-to-end growth analytics, SQL reporting, RFM/cohort retention modeling, and A/B test evaluation for **PesaPap**, a Kenyan digital-payments startup.

## Headline Recommendation
**Roll out the simplified onboarding screen (Group B) to 100% of users.** Group B increased onboarding conversion from **10.46% to 13.81%** (**+31.96% relative lift**, p = 0.0052, 95% CI `[+1.01%, +5.67%]`), generating an estimated **~KES 404,000** in incremental gross transaction volume per 3,000 signups.

## Database Schema & Keys
1. **`users`** (`user_id` **Primary Key**, `signup_date`, `county`, `acquisition_channel`): Registered user profiles (3,000 rows, Jan–Apr 2026).
2. **`transactions`** (`txn_id` **Primary Key**, `user_id` **Foreign Key → `users.user_id`**, `txn_date`, `product`, `amount`): Payment records in KES (12,000 raw rows; 8,263 valid post-signup rows).
3. **`experiment`** (`user_id` **Primary Key / Foreign Key → `users.user_id`**, `group`, `converted`): Randomized onboarding A/B test assignment (Control `A` vs. Simplified Screen `B`).

## How to Run
1. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
2. Generate the synthetic datasets (`users.csv`, `transactions.csv`, `experiment.csv`):
   ```bash
   python generate_data.py
   ```
3. Open `pesapap_analysis.ipynb`, select **Restart → Run All** to build `pesapap.db`, execute `sql/queries.sql`, and reproduce all KPI scorecards, RFM/cohort tables, and A/B test statistics.
