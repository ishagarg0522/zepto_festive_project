-- 05_holdback.sql — Task 7: hold-back check of the baseline method
-- Baseline = clean-week average in weeks 73-84; actual = average of ALL rows in
-- weeks 85-88. A negative gap means actual sales came in below the baseline.

WITH baseline AS (
    SELECT sku_id, AVG(units_sold) AS baseline
    FROM weekly_sales
    WHERE week_no BETWEEN 73 AND 84 AND stockout_days = 0
    GROUP BY sku_id
),
actual AS (
    SELECT sku_id, AVG(units_sold) AS actual
    FROM weekly_sales
    WHERE week_no BETWEEN 85 AND 88
    GROUP BY sku_id
)
SELECT s.category,
       COUNT(*)                                                  AS n_skus,
       ROUND(AVG((a.actual - b.baseline) * 100.0 / b.baseline), 2) AS avg_gap_pct
FROM baseline b
JOIN actual a ON b.sku_id = a.sku_id
JOIN skus s   ON b.sku_id = s.sku_id
GROUP BY s.category
ORDER BY s.category;
