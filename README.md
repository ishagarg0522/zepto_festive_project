# Zepto Festive Stocking Plan (simulated data)

One connected analysis: SQL plan → Python cross-check → spreadsheet risk review → decision memo.
All data is simulated for the exercise and does not describe real Zepto sales.

## How to reproduce

```bash
python3 generate_data.py                 # builds zepto_festive.db (seed 2026)
python3 run_sql.py verify.sql            # row counts
python3 run_sql.py 01_foundations.sql
python3 run_sql.py 02_aggregation_joins.sql
python3 run_sql.py 03_ranking_windows.sql
python3 run_sql.py 04_plan.sql           # also writes sku_plan.csv and focus_weeks.csv
python3 run_sql.py 05_holdback.sql
python3 run_sql.py 06_index.sql
python3 cross_check.py > python_check_output.txt
```

`run_sql.py` is a small helper that runs a `.sql` file with Python's built-in `sqlite3`
(SQLite 3.25+ needed for window functions; built with 3.53.1). Any query preceded by an
export-marker comment in `04_plan.sql` is written unedited to the named CSV.
`build_workbook.py` shows how `zepto_festive_risk.xlsx` was assembled from those exact CSVs.

## Files

| Part | File | What it is |
|---|---|---|
| A | `generate_data.py`, `zepto_festive.db` | Data generator and resulting database |
| A | `verify.sql` | Row-count checks (results in header comments) |
| A | `01_foundations.sql` … `06_index.sql` | Tasks 3–8 |
| A | `sku_plan.csv`, `focus_weeks.csv` | Unedited exports (20 and 92 rows) |
| B | `cross_check.py`, `python_check_output.txt` | Independent Python re-derivation: ALL CHECKS PASSED |
| C | `zepto_festive_risk.xlsx` | Plan, Focus Weeks, Category View, Focus Stats |
| C | `docs/decision_memo.md` | One-page decision memo |
| C | `ai_log.md` | AI-assisted drafting and validation log |

## Key results

- Festive stock-out incidence 22.5% vs 6.01% regular.
- Clean-week category uplifts: Dry Fruits & Gifting 2.0771, Pooja & Decor 3.0651, Snacks & Beverages 1.4270, Sweets & Mithai 2.4028.
- Of the 8 Focus SKUs, 3 are Covered (Cashew, Potato Chips, Dates) and 5 need a combined top-up of 2,117 units/week.
