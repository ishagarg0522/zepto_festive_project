-- 02_aggregation_joins.sql — Task 4

-- (a) INNER JOIN + GROUP BY category + HAVING
SELECT s.category,
       SUM(w.units_sold)    AS total_units,
       SUM(w.stockout_days) AS total_stockout_days
FROM weekly_sales w
INNER JOIN skus s ON w.sku_id = s.sku_id
GROUP BY s.category
HAVING SUM(w.units_sold) > 300000
ORDER BY total_units DESC;

-- (b) LEFT JOIN skus -> weekly_sales, weeks of history per SKU
--     COUNT(ws.week_no) counts only matched rows, so the new launch shows 0
SELECT s.sku_id,
       s.sku_name,
       COUNT(ws.week_no) AS sku_weeks
FROM skus s
LEFT JOIN weekly_sales ws ON s.sku_id = ws.sku_id
GROUP BY s.sku_id, s.sku_name
ORDER BY sku_weeks ASC, s.sku_id;

-- (c) Stock-out incidence by season (two CTEs + JOIN to calendar_weeks)
WITH sku_weeks AS (
    SELECT c.season, COUNT(*) AS total
    FROM weekly_sales w
    JOIN calendar_weeks c ON w.week_no = c.week_no
    GROUP BY c.season
),
affected_weeks AS (
    SELECT c.season, COUNT(*) AS affected
    FROM weekly_sales w
    JOIN calendar_weeks c ON w.week_no = c.week_no
    WHERE w.stockout_days > 0
    GROUP BY c.season
)
SELECT t.season,
       t.total                                   AS sku_weeks,
       a.affected                                AS stockout_sku_weeks,
       ROUND(a.affected * 100.0 / t.total, 2)    AS incidence_pct
FROM sku_weeks t
JOIN affected_weeks a ON t.season = a.season
ORDER BY t.season;
