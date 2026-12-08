-- 06_index.sql — Task 8: index on weekly_sales(sku_id)
--
-- Plan BEFORE the index:
--   SCAN weekly_sales
--   (full table scan: all 1760 rows are read to find sku_id 13)
--
-- Plan AFTER the index:
--   SEARCH weekly_sales USING INDEX idx_ws_sku (sku_id=?)
--   (index search: jumps straight to the 88 rows for sku_id 13)
--
-- Why sku_id suits an index: almost every analysis filters or joins weekly_sales
-- on sku_id, and each value picks out only 88 of 1760 rows (about 5%), so an index
-- lets SQLite read that small slice instead of scanning the whole table.

DROP INDEX IF EXISTS idx_ws_sku;

EXPLAIN QUERY PLAN SELECT * FROM weekly_sales WHERE sku_id = 13;

CREATE INDEX idx_ws_sku ON weekly_sales(sku_id);

EXPLAIN QUERY PLAN SELECT * FROM weekly_sales WHERE sku_id = 13;
