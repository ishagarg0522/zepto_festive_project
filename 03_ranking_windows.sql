-- 03_ranking_windows.sql — Task 5

-- (a) Focus List: top 2 SKUs per category by total units_sold in weeks 37-40.
--     The rank is computed in a CTE and filtered outside, because a window
--     result cannot be used in the WHERE of the same query.
WITH festive_totals AS (
    SELECT s.sku_id, s.sku_name, s.category,
           SUM(w.units_sold) AS festive_units
    FROM weekly_sales w
    JOIN skus s ON w.sku_id = s.sku_id
    WHERE w.week_no BETWEEN 37 AND 40
    GROUP BY s.sku_id, s.sku_name, s.category
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY category ORDER BY festive_units DESC) AS rnk
    FROM festive_totals
)
SELECT category, rnk, sku_id, sku_name, festive_units
FROM ranked
WHERE rnk <= 2
ORDER BY category, rnk;

-- (b) Running total: Sweets & Mithai network units per week, weeks 33-40
WITH weekly AS (
    SELECT w.week_no, SUM(w.units_sold) AS units
    FROM weekly_sales w
    JOIN skus s ON w.sku_id = s.sku_id
    WHERE s.category = 'Sweets & Mithai'
      AND w.week_no BETWEEN 33 AND 40
    GROUP BY w.week_no
)
SELECT week_no,
       units,
       SUM(units) OVER (ORDER BY week_no) AS running_units
FROM weekly
ORDER BY week_no;
