-- PesaPap growth analytics: every query used in pesapap_analysis.ipynb.
-- Tables: users(user_id PK), transactions(txn_id PK, user_id FK -> users),
--         experiment(user_id PK/FK -> users, group, converted).
-- Each block starts with "-- ## name" followed by the business question it answers.
-- Dates are stored as YYYY-MM-DD text, so string comparison orders them correctly.

-- ## setup_view
-- Business question: which transactions can we trust? Defines the VALID base used by
-- every KPI query below: a transaction counts only if it happened on or after the
-- user's signup date (see validation query for why).
DROP VIEW IF EXISTS valid_txns;
CREATE VIEW valid_txns AS
SELECT t.txn_id, t.user_id, t.txn_date, t.product, t.amount,
       u.signup_date, u.county, u.acquisition_channel
FROM transactions t
JOIN users u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date;

-- ## validation
-- Business question: are there transactions dated BEFORE the user signed up, how many,
-- and how much value do they carry?
SELECT COUNT(*)                                                        AS total_txns,
       SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)     AS txns_before_signup,
       ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)
             / COUNT(*), 1)                                            AS pct_of_txns,
       SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END) AS value_before_signup,
       ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END)
             / SUM(t.amount), 1)                                       AS pct_of_value,
       COUNT(DISTINCT CASE WHEN t.txn_date < u.signup_date THEN t.user_id END) AS users_affected,
       ROUND(AVG(CASE WHEN t.txn_date < u.signup_date
                      THEN julianday(u.signup_date) - julianday(t.txn_date) END), 1) AS avg_days_before
FROM transactions t
JOIN users u ON u.user_id = t.user_id;

-- ## q_a
-- Question a: What are the headline numbers (valid transactions only): total value,
-- transaction count, active users, average transaction value, transactions per active user?
SELECT SUM(amount)                                   AS total_value,
       COUNT(*)                                      AS txns,
       COUNT(DISTINCT user_id)                       AS active_users,
       ROUND(AVG(amount), 0)                         AS avg_txn_value,
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT user_id), 2) AS txns_per_active_user
FROM valid_txns;

-- ## q_b
-- Question b: Which products drive the most value, what share of the total is each,
-- and how do they rank?
SELECT product,
       COUNT(*)                                                AS txns,
       SUM(amount)                                             AS value,
       ROUND(100.0 * SUM(amount) / SUM(SUM(amount)) OVER (), 1) AS pct_value,
       RANK() OVER (ORDER BY SUM(amount) DESC)                 AS value_rank
FROM valid_txns
GROUP BY product
ORDER BY value DESC;

-- ## q_c
-- Question c: How does each county perform: signed-up users, activated users, activation
-- rate and value per signed-up user? (LEFT JOIN keeps users with no valid transactions.)
SELECT u.county,
       COUNT(DISTINCT u.user_id)                           AS users,
       COUNT(DISTINCT v.user_id)                           AS active_users,
       ROUND(100.0 * COUNT(DISTINCT v.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_pct,
       COALESCE(SUM(v.amount), 0)                          AS value,
       ROUND(1.0 * COALESCE(SUM(v.amount), 0) / COUNT(DISTINCT u.user_id), 0) AS value_per_user
FROM users u
LEFT JOIN valid_txns v ON v.user_id = u.user_id
GROUP BY u.county
ORDER BY value DESC;

-- ## q_d
-- Question d: Which acquisition channels bring the most valuable users? Same measures
-- as county, by channel.
SELECT u.acquisition_channel,
       COUNT(DISTINCT u.user_id)                           AS users,
       COUNT(DISTINCT v.user_id)                           AS active_users,
       ROUND(100.0 * COUNT(DISTINCT v.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_pct,
       COALESCE(SUM(v.amount), 0)                          AS value,
       ROUND(1.0 * COALESCE(SUM(v.amount), 0) / COUNT(DISTINCT u.user_id), 0) AS value_per_user
FROM users u
LEFT JOIN valid_txns v ON v.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY value_per_user DESC;

-- ## q_e
-- Question e: By channel, how many signed-up users never made a valid transaction?
-- (LEFT JOIN + IS NULL; HAVING keeps only channels with more than 100 such users.)
SELECT u.acquisition_channel, COUNT(*) AS never_active_users
FROM users u
LEFT JOIN valid_txns v ON v.user_id = u.user_id
WHERE v.txn_id IS NULL
GROUP BY u.acquisition_channel
HAVING COUNT(*) > 100
ORDER BY never_active_users DESC;

-- ## q_f
-- Question f: Who are the ten highest-value users and where are they?
WITH user_value AS (
    SELECT user_id, county, COUNT(*) AS txns, SUM(amount) AS value
    FROM valid_txns
    GROUP BY user_id, county
)
SELECT RANK() OVER (ORDER BY value DESC) AS value_rank, user_id, county, txns, value
FROM user_value
ORDER BY value DESC
LIMIT 10;

-- ## q_g
-- Question g: How did monthly transaction value change month over month, and is each
-- month a growth or decline? (CTE + LAG + CASE WHEN. last_txn_date exposes partial months.)
WITH monthly AS (
    SELECT strftime('%Y-%m', txn_date) AS month,
           SUM(amount)                 AS value,
           MAX(txn_date)               AS last_txn_date
    FROM valid_txns
    GROUP BY month
)
SELECT month, value, last_txn_date,
       LAG(value) OVER (ORDER BY month) AS prev_value,
       ROUND(100.0 * (value - LAG(value) OVER (ORDER BY month))
             / LAG(value) OVER (ORDER BY month), 1) AS mom_growth_pct,
       CASE WHEN LAG(value) OVER (ORDER BY month) IS NULL THEN 'First month'
            WHEN value > LAG(value) OVER (ORDER BY month) THEN 'Growth'
            ELSE 'Decline' END AS trend
FROM monthly
ORDER BY month;

-- ## q_h
-- Question h: Each month, how many active users are NEW (first valid transaction that
-- month) versus RETURNING, and how does total active users change month over month?
-- (Two CTEs + CASE WHEN + LAG.)
WITH first_month AS (
    SELECT user_id, MIN(strftime('%Y-%m', txn_date)) AS first_month
    FROM valid_txns
    GROUP BY user_id
),
user_months AS (
    SELECT DISTINCT v.user_id, strftime('%Y-%m', v.txn_date) AS month, f.first_month
    FROM valid_txns v
    JOIN first_month f ON f.user_id = v.user_id
),
monthly_users AS (
    SELECT month,
           COUNT(*) AS active_users,
           SUM(CASE WHEN month = first_month THEN 1 ELSE 0 END) AS new_users,
           SUM(CASE WHEN month > first_month THEN 1 ELSE 0 END) AS returning_users
    FROM user_months
    GROUP BY month
)
SELECT month, active_users, new_users, returning_users,
       active_users - LAG(active_users) OVER (ORDER BY month) AS change_in_active,
       CASE WHEN LAG(active_users) OVER (ORDER BY month) IS NULL THEN 'First month'
            WHEN active_users >= LAG(active_users) OVER (ORDER BY month) THEN 'Up'
            ELSE 'Down' END AS direction
FROM monthly_users
ORDER BY month;
