-- verify.sql — row-count checks on zepto_festive.db
-- Results (SQLite 3.53.1):
--   skus              21
--   calendar_weeks    92
--   weekly_sales    1760
--   committed_orders  20
--   season: Festive 8, Regular 84

SELECT sqlite_version();

SELECT 'skus' AS tbl, COUNT(*) AS n FROM skus;
SELECT 'calendar_weeks' AS tbl, COUNT(*) AS n FROM calendar_weeks;
SELECT 'weekly_sales' AS tbl, COUNT(*) AS n FROM weekly_sales;
SELECT 'committed_orders' AS tbl, COUNT(*) AS n FROM committed_orders;

SELECT season, COUNT(*) AS n_weeks
FROM calendar_weeks
GROUP BY season;
