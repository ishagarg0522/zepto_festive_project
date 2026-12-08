-- 04_plan.sql — Task 6: plan table and exports
-- Exports are written by `python3 run_sql.py 04_plan.sql`: any statement preceded
-- by an export-marker comment (at-sign + export + filename) is saved, unedited, to that CSV.

-- (a) Plan table: one row per SKU with sales -> sku_plan.csv
-- @export sku_plan.csv
WITH pre_festive AS (          -- clean weeks 25-36 (pre-festive baseline)
    SELECT sku_id, AVG(units_sold) AS pre_avg
    FROM weekly_sales
    WHERE week_no BETWEEN 25 AND 36 AND stockout_days = 0
    GROUP BY sku_id
),
festive AS (                   -- clean weeks 37-40 (last year's festive weeks)
    SELECT sku_id, AVG(units_sold) AS fest_avg
    FROM weekly_sales
    WHERE week_no BETWEEN 37 AND 40 AND stockout_days = 0
    GROUP BY sku_id
),
sku_uplift AS (                -- inner join drops SKUs lacking either side
    SELECT f.sku_id, f.fest_avg / p.pre_avg AS uplift
    FROM festive f
    JOIN pre_festive p ON f.sku_id = p.sku_id
),
category_uplift AS (
    SELECT s.category, AVG(u.uplift) AS category_uplift
    FROM sku_uplift u
    JOIN skus s ON u.sku_id = s.sku_id
    GROUP BY s.category
),
current_baseline AS (          -- clean weeks 77-88
    SELECT sku_id,
           COUNT(*)        AS clean_weeks,
           AVG(units_sold) AS baseline_units
    FROM weekly_sales
    WHERE week_no BETWEEN 77 AND 88 AND stockout_days = 0
    GROUP BY sku_id
)
SELECT s.sku_id,
       s.sku_name,
       s.category,
       b.clean_weeks,
       ROUND(b.baseline_units, 2)                       AS baseline_units,
       ROUND(cu.category_uplift, 4)                     AS category_uplift,
       ROUND(b.baseline_units * cu.category_uplift, 0)  AS planned_weekly_units,
       co.committed_weekly_units
FROM skus s
JOIN current_baseline b  ON s.sku_id = b.sku_id
JOIN category_uplift cu  ON s.category = cu.category
JOIN committed_orders co ON s.sku_id = co.sku_id
ORDER BY s.sku_id;

-- (b) Clean weeks 77-88 of the 8 Focus-List SKUs -> focus_weeks.csv
--     (Focus List rebuilt with the same ROW_NUMBER logic as 03_ranking_windows.sql)
-- @export focus_weeks.csv
WITH festive_totals AS (
    SELECT s.sku_id, s.category, SUM(w.units_sold) AS festive_units
    FROM weekly_sales w
    JOIN skus s ON w.sku_id = s.sku_id
    WHERE w.week_no BETWEEN 37 AND 40
    GROUP BY s.sku_id, s.category
),
ranked AS (
    SELECT sku_id,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY festive_units DESC) AS rnk
    FROM festive_totals
),
focus AS (
    SELECT sku_id FROM ranked WHERE rnk <= 2
)
SELECT w.week_no, w.sku_id, s.sku_name, s.category, w.units_sold
FROM weekly_sales w
JOIN skus s ON w.sku_id = s.sku_id
WHERE w.sku_id IN (SELECT sku_id FROM focus)
  AND w.week_no BETWEEN 77 AND 88
  AND w.stockout_days = 0
ORDER BY w.sku_id, w.week_no;

-- (c) Category uplift WITHOUT the stockout_days = 0 filter (every row counts)
WITH pre_festive AS (
    SELECT sku_id, AVG(units_sold) AS pre_avg
    FROM weekly_sales
    WHERE week_no BETWEEN 25 AND 36
    GROUP BY sku_id
),
festive AS (
    SELECT sku_id, AVG(units_sold) AS fest_avg
    FROM weekly_sales
    WHERE week_no BETWEEN 37 AND 40
    GROUP BY sku_id
),
sku_uplift AS (
    SELECT f.sku_id, f.fest_avg / p.pre_avg AS uplift
    FROM festive f
    JOIN pre_festive p ON f.sku_id = p.sku_id
)
SELECT s.category,
       ROUND(AVG(u.uplift), 4) AS category_uplift_all_weeks
FROM sku_uplift u
JOIN skus s ON u.sku_id = s.sku_id
GROUP BY s.category
ORDER BY s.category;

-- Comparison (clean-week vs all-weeks category_uplift):
--   Dry Fruits & Gifting   2.0771  vs  2.0073
--   Pooja & Decor          3.0651  vs  2.8552
--   Snacks & Beverages     1.4270  vs  1.3723
--   Sweets & Mithai        2.4028  vs  2.2939
-- Every all-weeks uplift is lower. Stock-outs are far more common in festive weeks
-- (22.5% of SKU-weeks) than in regular weeks (6.01%), and a stocked-out week records
-- fewer units than customers wanted. Counting those weeks drags the festive average
-- (the numerator) down much more than the pre-festive average (the denominator), so
-- the ratio shrinks. Planning on the all-weeks figure would under-order exactly the
-- festive SKUs that sell out.
