# Growth Memo: Simplified Sign-up Screen

**To:** Head of Growth  **From:** Data Analytics  **Data:** PesaPap users, transactions, experiment (Jan to 13 Jun 2026)

## Result
The simplified sign-up screen (group B) converted **13.81%** of users (215 of 1,557) against **10.46%** for the current screen (151 of 1,443). That is a lift of **3.34 percentage points**, or **32% relative**, with a 95% confidence interval of **1.0 to 5.7 points**. A chi-square test gives **p = 0.0061**, below the 0.05 threshold, so a gap this large is unlikely to be chance.

## Impact
PesaPap signs up about 750 users a month. At the estimated lift that is about **25 extra converted users a month**, with a range of **8 (cautious) to 43 (optimistic)**. Using the average valid transaction value per active user (about KES 4,030 over the 4.9 months of data), each month's extra users are worth roughly **KES 100,000 in transaction value per monthly cohort** (KES 31,000 cautious, KES 172,000 optimistic). This is an indicative figure: it assumes extra converted users behave like average users, and it is transaction value, not PesaPap's revenue.

## Recommendation
**Roll out the simplified sign-up screen to all new users.** The effect is statistically solid even at the cautious end, the screen is cheap to keep, and the downside is small. Monitor weekly conversion for the first month, and check that the new users transact at a similar rate to current ones, since the flag measures conversion, not quality.

## Caveats
- **Data quality:** 3,737 of 12,000 transactions (31.1%, KES 5.0M) are dated *before* the user signed up. They were excluded from all KPIs; the date fields should be fixed at the source. Reported totals are on the remaining valid data (KES 10.96M).
- **Test design:** group sizes were uneven (1,443 vs 1,557, p = 0.037) and group A was slightly below the 1,493 users needed for 80% power. The direction is clear, but the size of the lift is uncertain.
- **Definition and linkage:** the `converted` flag is not tied to transactions, so the value estimate rests on assumptions. Confirm what "converted" means.
- **Partial months:** June is incomplete (to 13 Jun) and January starts on 15 Jan, so growth figures at both ends are unreliable.
