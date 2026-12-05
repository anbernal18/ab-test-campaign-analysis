/* =====================================================================
   Did the ad campaign work? — A/B test analysis
   Author: Ana Bernal
   Tool: SQLite (DB Browser for SQLite)
   Dataset: Marketing A/B Testing (Kaggle, faviovaz)
   ===================================================================== */


/* ---------------------------------------------------------------------
   1. DATA LOADING
   The original CSV was imported as-is into a raw table (raw_ab),
   so the source data stays untouched. A clean table (ab_campaign)
   is created with clear column names and data types.
   --------------------------------------------------------------------- */

CREATE TABLE ab_campaign (
    user_id        INTEGER PRIMARY KEY,
    test_group     TEXT,
    converted      TEXT,
    total_ads      INTEGER,
    most_ads_day   TEXT,
    most_ads_hour  INTEGER
);

-- Copy the data from the raw table, renaming columns and leaving out the index column
INSERT INTO ab_campaign (user_id, test_group, converted, total_ads, most_ads_day, most_ads_hour)
SELECT "user id", "test group", "converted", "total ads", "most ads day", "most ads hour"
FROM raw_ab;


/* ---------------------------------------------------------------------
   2. DATA QUALITY CHECKS
   --------------------------------------------------------------------- */

-- Row count: both tables must match
SELECT COUNT(*) FROM ab_campaign;
SELECT COUNT(*) FROM raw_ab;
-- Result: 588,101 rows in both tables. No rows were lost.

-- Values in the converted column
SELECT converted, COUNT(*)
FROM ab_campaign
GROUP BY converted;
-- Result: only two values (True: 14,843 / False: 573,258)

-- Duplicate users in the clean table
SELECT user_id, COUNT(*) AS times
FROM ab_campaign
GROUP BY user_id
HAVING COUNT(*) > 1;

-- Duplicate users in the raw table (no primary key there)
SELECT "user id", COUNT(*) AS times
FROM raw_ab
GROUP BY "user id"
HAVING COUNT(*) > 1;
-- Result: no duplicates in either table

-- Distinct values of the categorical columns
SELECT DISTINCT test_group
FROM ab_campaign;
-- Result: two groups, 'ad' (saw the ad) and 'psa' (control, saw a public service ad)

SELECT DISTINCT most_ads_day
FROM ab_campaign;
-- Result: the seven days of the week, no spelling errors

-- Range of most_ads_hour
SELECT MIN(most_ads_hour), MAX(most_ads_hour)
FROM ab_campaign;
-- Result: 0 to 23, as expected

-- Range and average of total_ads (outlier check)
SELECT MIN(total_ads), MAX(total_ads), AVG(total_ads)
FROM ab_campaign;
-- Result: min 1, max 2,065, average ~24.8

SELECT COUNT(user_id) FROM ab_campaign WHERE total_ads < 500;
SELECT COUNT(user_id) FROM ab_campaign WHERE total_ads >= 500;
SELECT COUNT(user_id) FROM ab_campaign WHERE total_ads >= 1000;
SELECT COUNT(user_id) FROM ab_campaign WHERE total_ads >= 1500;
SELECT COUNT(user_id) FROM ab_campaign WHERE total_ads >= 2000;
/* Result: exposure is highly skewed. The average user saw ~25 ads,
   but about 0.1% of users saw 500 or more (max 2,065).
   These may be heavy users or bots. They were kept in the analysis
   because there is no evidence they are errors and they are too few
   to change the overall result. */


/* ---------------------------------------------------------------------
   3. EXPERIMENT DESIGN: GROUP SIZES
   --------------------------------------------------------------------- */

-- Users per group
SELECT test_group, COUNT(*) AS users
FROM ab_campaign
GROUP BY test_group;
-- Result: ad = 564,577 / psa = 23,524

-- Share of each group in the experiment
SELECT test_group,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM ab_campaign), 1) AS pct_of_users
FROM ab_campaign
GROUP BY test_group;
/* Result: 96% saw the ad, 4% were in the control group.
   The dataset does not say how users were assigned to each group;
   the analysis assumes the assignment was random. */


/* ---------------------------------------------------------------------
   4. CONVERSION FLAG
   A numeric 1/0 column makes conversion easy to calculate:
   the average of the flag is the conversion rate.
   --------------------------------------------------------------------- */

ALTER TABLE ab_campaign ADD COLUMN converted_flag INTEGER;

UPDATE ab_campaign
SET converted_flag = CASE WHEN converted = 'True' THEN 1 ELSE 0 END;

-- Check: the sum must equal the number of buyers, with no empty rows
SELECT SUM(converted_flag), COUNT(converted_flag)
FROM ab_campaign;
-- Result: 14,843 buyers out of 588,101 rows

SELECT DISTINCT converted_flag
FROM ab_campaign;
-- Result: only 0 and 1


/* ---------------------------------------------------------------------
   5. MAIN RESULT: CONVERSION RATE BY GROUP
   --------------------------------------------------------------------- */

SELECT test_group,
       ROUND(SUM(converted_flag) * 100.0 / COUNT(*), 2) AS conversion_rate
FROM ab_campaign
GROUP BY test_group;
/* Result: ad = 2.55% / psa = 1.79%
   Lift and the statistical test (two-proportion z-test) were
   calculated in Excel from these counts. */


/* ---------------------------------------------------------------------
   6. SEGMENTATION BY DAY OF THE WEEK
   For each day: users and buyers in each group.
   Note: most_ads_day is the day each user saw the most ads,
   not necessarily the day they bought.
   --------------------------------------------------------------------- */

SELECT most_ads_day,
       test_group,
       COUNT(*)            AS users,
       SUM(converted_flag) AS buyers
FROM ab_campaign
GROUP BY most_ads_day, test_group
ORDER BY most_ads_day, test_group;


/* ---------------------------------------------------------------------
   7. SEGMENTATION BY TIME OF DAY
   Hours are grouped into four time slots, because the control group
   is too small to analyze hour by hour.
   The CASE is repeated in GROUP BY so the query also runs in SQL Server,
   which does not accept column aliases in GROUP BY.
   --------------------------------------------------------------------- */

SELECT CASE
           WHEN most_ads_hour BETWEEN 0  AND 5  THEN 'Early morning'
           WHEN most_ads_hour BETWEEN 6  AND 11 THEN 'Morning'
           WHEN most_ads_hour BETWEEN 12 AND 17 THEN 'Afternoon'
           WHEN most_ads_hour BETWEEN 18 AND 23 THEN 'Night'
       END                 AS time_of_day,
       test_group,
       COUNT(*)            AS users,
       SUM(converted_flag) AS buyers
FROM ab_campaign
GROUP BY CASE
             WHEN most_ads_hour BETWEEN 0  AND 5  THEN 'Early morning'
             WHEN most_ads_hour BETWEEN 6  AND 11 THEN 'Morning'
             WHEN most_ads_hour BETWEEN 12 AND 17 THEN 'Afternoon'
             WHEN most_ads_hour BETWEEN 18 AND 23 THEN 'Night'
         END,
         test_group;
/* Result: the control group had only 1 buyer in the early morning,
   too few to draw conclusions for that time slot. */
