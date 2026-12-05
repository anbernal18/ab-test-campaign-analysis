
# Did the ad campaign work? — A/B test analysis

A client wanted to know whether an ad campaign was worth the investment. I analyzed 588,000 users from a public A/B test: 96% saw the ad and 4% (control group) saw a public service ad instead.

## Key findings
- **The ad worked:** people who saw it bought 43% more (2.55% vs. 1.79% conversion). The difference is statistically significant (two-proportion z-test).
- **Monday to Wednesday perform best:** Tuesday had about 16 extra purchases per 1,000 people. Thursday and Sunday showed no clear evidence of impact.
- **The day matters more than the hour:** the ad's impact varies a lot by day and barely by time of day.

**Recommendation:** focus the budget Monday to Wednesday, and run the next test with a larger control group.

## Limitations
- The data records the day people saw the most ads, not necessarily the day they bought.
- The small control group left some segments with too little data.

## Files
- `queries.sql` – data loading, cleaning and aggregation (SQLite)
- `analysis.xlsx` – conversion, lift and z-test calculations, charts
- `ab-test-deck.pdf` – client presentation

## Tools
SQL (SQLite) · Excel (pivot tables, z-test) · PowerPoint

## Data
Public dataset: [Marketing A/B Testing (Kaggle)](https://www.kaggle.com/datasets/faviovaz/marketing-ab-testing)
