# PesaPap Growth Analytics

Growth analysis for PesaPap, a Kenyan digital-payments start-up: a KPI scorecard, SQL answers to business questions, customer analytics (RFM and cohort retention), and the analysis of an onboarding A/B test.

**Headline recommendation:** roll out the simplified sign-up screen. It lifted conversion from 10.46% to 13.81% (+3.34 points, 95% CI 1.0 to 5.7, p = 0.0061), about 25 extra converted users a month. Caveats (31% of transactions pre-date signup and were excluded; slightly uneven groups) are in `reports/growth_memo.md`.

## Tables (SQLite, `pesapap.db`)
| Table | Description | Primary key | Foreign key |
|---|---|---|---|
| `users` | 3,000 signed-up users: signup date, county, acquisition channel | `user_id` | none |
| `transactions` | 12,000 transactions: date, product, amount (KES) | `txn_id` | `user_id` references `users.user_id` |
| `experiment` | A/B assignment and conversion flag per user | `user_id` | `user_id` references `users.user_id` |

`valid_txns` is a view over `transactions` joined to `users`, keeping only transactions dated on or after the user's signup date.

## How to run
```bash
pip install -r requirements.txt
python generate_data.py          # creates users.csv, transactions.csv, experiment.csv (seed 77)
jupyter lab pesapap_analysis.ipynb   # Restart kernel and run all cells; builds pesapap.db
```

## Files
- `generate_data.py`: dataset generator, unchanged.
- `sql/queries.sql`: validation query and questions a to h, each commented with its business question. Questions g and h use CTEs, CASE WHEN and LAG.
- `pesapap_analysis.ipynb`: builds the database, runs every query, KPI scorecard and metric dictionary, RFM, cohort retention (incomplete cells flagged), experiment analysis.
- `reports/growth_memo.md`: one-page memo (Result, Impact, Recommendation, Caveats).

## Data validation
31.1% of transactions (3,737 of 12,000) are dated before the user's signup date. They are excluded from all analysis and the impact is quantified in the notebook.
