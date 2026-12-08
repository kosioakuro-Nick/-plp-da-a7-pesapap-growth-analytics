-- ============================================================================
-- DATA VALIDATION: Identify transactions recorded before a user's signup_date
-- ============================================================================
SELECT
    COUNT(*) AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS invalid_pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS invalid_pct,
    SUM(CASE WHEN t.txn_date >= u.signup_date THEN 1 ELSE 0 END) AS valid_txns
FROM transactions t
JOIN users u ON t.user_id = u.user_id;


-- ============================================================================
-- Question a: What is the total gross transaction volume (GTV), transaction count,
-- and average order value (AOV) by product for valid post-signup transactions?
-- ============================================================================
SELECT
    t.product,
    COUNT(t.txn_id) AS total_orders,
    COUNT(DISTINCT t.user_id) AS unique_buyers,
    SUM(t.amount) AS gross_gtv_kes,
    ROUND(AVG(t.amount), 2) AS aov_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
HAVING SUM(t.amount) > 0
ORDER BY gross_gtv_kes DESC
LIMIT 10;


-- ============================================================================
-- Question b: Which counties and acquisition channels generate the highest gross
-- volume, filtering to segments with more than 500 valid transactions?
-- ============================================================================
SELECT
    u.county,
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS active_users,
    COUNT(t.txn_id) AS txn_count,
    SUM(t.amount) AS gross_gtv_kes,
    ROUND(AVG(t.amount), 2) AS aov_kes
FROM users u
JOIN transactions t ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY u.county, u.acquisition_channel
HAVING COUNT(t.txn_id) > 500
ORDER BY gross_gtv_kes DESC;


-- ============================================================================
-- Question c: What is the monthly gross transaction volume, running cumulative GTV,
-- and monthly rank across the observation window?
-- ============================================================================
WITH monthly_sales AS (
    SELECT
        STRFTIME('%Y-%m', t.txn_date) AS txn_month,
        COUNT(t.txn_id) AS monthly_orders,
        SUM(t.amount) AS monthly_gtv
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY txn_month
)
SELECT
    txn_month,
    monthly_orders,
    monthly_gtv,
    SUM(monthly_gtv) OVER (ORDER BY txn_month) AS cumulative_gtv,
    RANK() OVER (ORDER BY monthly_gtv DESC) AS gtv_rank
FROM monthly_sales
ORDER BY txn_month;


-- ============================================================================
-- Question d: Which top 10 users have the highest lifetime gross spend, and how
-- do they rank within their respective home counties?
-- ============================================================================
WITH user_spend AS (
    SELECT
        u.user_id,
        u.county,
        u.acquisition_channel,
        COUNT(t.txn_id) AS total_txns,
        SUM(t.amount) AS total_spend_kes
    FROM users u
    JOIN transactions t ON u.user_id = t.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY u.user_id, u.county, u.acquisition_channel
)
SELECT
    user_id,
    county,
    acquisition_channel,
    total_txns,
    total_spend_kes,
    DENSE_RANK() OVER (PARTITION BY county ORDER BY total_spend_kes DESC) AS county_rank
FROM user_spend
ORDER BY total_spend_kes DESC
LIMIT 10;


-- ============================================================================
-- Question e: What is the overall user activation (transacting) conversion rate
-- and average revenue per registered user (ARPU) by acquisition channel?
-- ============================================================================
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT t.user_id) AS transacting_users,
    ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 2) AS activation_rate_pct,
    COALESCE(SUM(t.amount), 0) AS total_gtv_kes,
    ROUND(COALESCE(SUM(t.amount), 0) / COUNT(DISTINCT u.user_id), 2) AS arpu_kes
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
    AND t.txn_date >= u.signup_date
GROUP BY u.acquisition_channel
ORDER BY activation_rate_pct DESC;


-- ============================================================================
-- Question f: How do users break down across transaction frequency tiers, and
-- what share of activity comes from mobile/bill utility products ('%Pay%')?
-- ============================================================================
WITH user_activity AS (
    SELECT
        u.user_id,
        COUNT(t.txn_id) AS valid_txn_count,
        SUM(CASE WHEN t.product LIKE '%Pay%' THEN 1 ELSE 0 END) AS pay_product_txns,
        COALESCE(SUM(t.amount), 0) AS total_amount
    FROM users u
    LEFT JOIN transactions t
        ON u.user_id = t.user_id
        AND t.txn_date >= u.signup_date
    GROUP BY u.user_id
)
SELECT
    CASE
        WHEN valid_txn_count = 0 THEN '0_Inactive'
        WHEN valid_txn_count BETWEEN 1 AND 2 THEN '1_Low (1-2 txns)'
        WHEN valid_txn_count BETWEEN 3 AND 5 THEN '2_Medium (3-5 txns)'
        ELSE '3_Power (6+ txns)'
    END AS activity_tier,
    COUNT(user_id) AS user_count,
    SUM(pay_product_txns) AS bill_and_merchant_pay_txns,
    ROUND(AVG(total_amount), 2) AS avg_ltv_kes
FROM user_activity
GROUP BY activity_tier
ORDER BY activity_tier;


-- ============================================================================
-- Question g: What is the Month-over-Month (MoM) gross GTV growth rate and
-- performance status (noting partial boundary months)?
-- ============================================================================
WITH monthly_gtv AS (
    SELECT
        STRFTIME('%Y-%m', t.txn_date) AS txn_month,
        SUM(t.amount) AS current_gtv
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY txn_month
),
mom_calc AS (
    SELECT
        txn_month,
        current_gtv,
        LAG(current_gtv) OVER (ORDER BY txn_month) AS prev_month_gtv
    FROM monthly_gtv
)
SELECT
    txn_month,
    current_gtv,
    prev_month_gtv,
    ROUND(100.0 * (current_gtv - prev_month_gtv) / prev_month_gtv, 2) AS mom_growth_pct,
    CASE
        WHEN prev_month_gtv IS NULL THEN 'Baseline Month'
        WHEN txn_month = '2026-06' THEN 'Incomplete Month (Ends Jun 13)'
        WHEN current_gtv > prev_month_gtv THEN 'Positive Growth'
        ELSE 'Decline'
    END AS growth_status
FROM mom_calc
ORDER BY txn_month;


-- ============================================================================
-- Question h: What is the Month-over-Month active user retention rate (users
-- active in both the previous month and current month)?
-- ============================================================================
WITH monthly_active_users AS (
    SELECT DISTINCT
        t.user_id,
        STRFTIME('%Y-%m', t.txn_date) AS active_month,
        CAST(STRFTIME('%Y', t.txn_date) AS INTEGER) * 12
            + CAST(STRFTIME('%m', t.txn_date) AS INTEGER) AS month_idx
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
),
user_lags AS (
    SELECT
        user_id,
        active_month,
        month_idx,
        LAG(month_idx) OVER (PARTITION BY user_id ORDER BY month_idx) AS prev_month_idx
    FROM monthly_active_users
),
retention_flags AS (
    SELECT
        active_month,
        month_idx,
        COUNT(DISTINCT user_id) AS active_users,
        SUM(CASE WHEN month_idx - prev_month_idx = 1 THEN 1 ELSE 0 END) AS retained_from_prior_month
    FROM user_lags
    GROUP BY active_month, month_idx
)
SELECT
    active_month,
    active_users,
    LAG(active_users) OVER (ORDER BY month_idx) AS prior_month_active_users,
    retained_from_prior_month,
    ROUND(
        100.0 * retained_from_prior_month
        / LAG(active_users) OVER (ORDER BY month_idx),
        2
    ) AS mom_retention_rate_pct
FROM retention_flags
ORDER BY active_month;
