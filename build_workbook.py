"""Build zepto_festive_risk.xlsx from the exact Part A CSV exports (no re-query)."""
import csv
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment
from openpyxl.formatting.rule import CellIsRule
from openpyxl.utils import get_column_letter

FONT = "Arial"
BOLD = Font(name=FONT, bold=True)
NORMAL = Font(name=FONT)
HEAD_FILL = PatternFill("solid", start_color="D9E1F2")


def typed(v):
    """Parse a CSV cell the way a spreadsheet import does: numbers become numbers."""
    try:
        return int(v)
    except ValueError:
        try:
            return float(v)
        except ValueError:
            return v


def import_csv(ws, path):
    with open(path, newline="", encoding="utf-8") as f:
        data = list(csv.reader(f))
    for r, row in enumerate(data, start=1):
        for c, v in enumerate(row, start=1):
            ws.cell(r, c, v if r == 1 else typed(v))
    style_header(ws, len(data[0]))
    return data


def style_header(ws, ncols, row=1):
    for c in range(1, ncols + 1):
        cell = ws.cell(row, c)
        cell.font = BOLD
        cell.fill = HEAD_FILL
        cell.alignment = Alignment(wrap_text=True, vertical="center")


wb = Workbook()

# ---- Task 1: import both CSVs unmodified ----
plan_ws = wb.active
plan_ws.title = "Plan"
plan = import_csv(plan_ws, "sku_plan.csv")
fw_ws = wb.create_sheet("Focus Weeks")
fw = import_csv(fw_ws, "focus_weeks.csv")
n_plan = len(plan) - 1           # 20
plan_last = n_plan + 1           # last data row in Plan
PLAN_RNG = f"Plan!$A$2:$H${plan_last}"

# ---- Task 2: Category View (static pivot layout built with SUMIF formulas) ----
cv = wb.create_sheet("Category View")
cv.append(["category", "SUM of planned_weekly_units", "SUM of committed_weekly_units", "gap", "gap_pct"])
style_header(cv, 5)
cats = sorted({r[2] for r in plan[1:]})
for i, cat in enumerate(cats, start=2):
    cv.cell(i, 1, cat)
    cv.cell(i, 2, f"=SUMIF(Plan!$C$2:$C${plan_last},A{i},Plan!$G$2:$G${plan_last})")
    cv.cell(i, 3, f"=SUMIF(Plan!$C$2:$C${plan_last},A{i},Plan!$H$2:$H${plan_last})")
    cv.cell(i, 4, f"=C{i}-B{i}")
    cv.cell(i, 5, f"=D{i}/B{i}")
tot = len(cats) + 2
cv.cell(tot, 1, "Grand Total").font = BOLD
for col in "BCD":
    cv[f"{col}{tot}"] = f"=SUM({col}2:{col}{tot - 1})"
    cv[f"{col}{tot}"].font = BOLD
cv[f"E{tot}"] = f"=D{tot}/B{tot}"
cv[f"E{tot}"].font = BOLD
for r in range(2, tot + 1):
    for col in "BCD":
        cv[f"{col}{r}"].number_format = "#,##0;(#,##0);-"
    cv[f"E{r}"].number_format = "0.0%;(0.0%);-"
cv.cell(tot + 2, 1, "gap = committed - planned; gap_pct = gap / planned. "
                    "Pivot layout is built with SUMIF so it survives the .xlsx download.").font = Font(name=FONT, italic=True)

# ---- Task 3-5: Focus Stats ----
fs = wb.create_sheet("Focus Stats")
headers = ["sku_id", "sku_name", "category", "n_weeks", "baseline_mean", "median",
           "mean_minus_median", "sd", "standard_error", "margin_of_error", "ci_low", "ci_high",
           "category_uplift", "planned_weekly_units", "committed_weekly_units",
           "planned_sd", "cover_probability", "status", "full_cover_level", "topup_units",
           "shape_flag", "Matches Part A?"]
fs.append(headers)
style_header(fs, len(headers))

# contiguous block of rows per SKU in Focus Weeks (sheet is sorted by sku_id, week_no)
blocks = {}
for r_idx, row in enumerate(fw[1:], start=2):
    sid = int(row[1])
    start, _ = blocks.get(sid, (r_idx, r_idx))
    blocks[sid] = (start, r_idx)

for i, sid in enumerate(sorted(blocks), start=2):
    a, b = blocks[sid]
    rng = f"'Focus Weeks'!$E${a}:$E${b}"
    f = {
        "A": sid,
        "B": f"=VLOOKUP($A{i},{PLAN_RNG},2,FALSE)",
        "C": f"=VLOOKUP($A{i},{PLAN_RNG},3,FALSE)",
        "D": f"=COUNT({rng})",
        "E": f"=AVERAGE({rng})",
        "F": f"=MEDIAN({rng})",
        "G": f"=E{i}-F{i}",
        "H": f"=STDEV({rng})",
        "I": f"=H{i}/SQRT(D{i})",
        "J": f"=1.96*I{i}",
        "K": f"=E{i}-J{i}",
        "L": f"=E{i}+J{i}",
        "M": f"=VLOOKUP($A{i},{PLAN_RNG},6,FALSE)",
        "N": f"=VLOOKUP($A{i},{PLAN_RNG},7,FALSE)",
        "O": f"=VLOOKUP($A{i},{PLAN_RNG},8,FALSE)",
        "P": f"=H{i}*M{i}",
        "Q": f"=NORMDIST(O{i},N{i},P{i},TRUE)",
        "R": f'=IF(Q{i}>=0.8,"Covered","Top-up needed")',
        "S": f"=N{i}+2*P{i}",
        "T": f'=IF(R{i}="Covered",0,ROUND(S{i}-O{i},0))',
        "U": f'=IF(OR(G{i}>0.5*H{i},G{i}<-0.5*H{i}),"Review","OK")',
        "V": f'=IF(AND(ROUND(E{i},2)=VLOOKUP($A{i},{PLAN_RNG},5,FALSE),'
             f'D{i}=VLOOKUP($A{i},{PLAN_RNG},4,FALSE)),"Yes","No")',
    }
    for col, val in f.items():
        fs[f"{col}{i}"] = val

last = len(blocks) + 1
fmt = {"E": "0.00", "F": "0.00", "G": "0.00", "H": "0.00", "I": "0.00", "J": "0.00",
       "K": "0.00", "L": "0.00", "M": "0.0000", "N": "#,##0", "O": "#,##0", "P": "0.00",
       "Q": "0.00", "S": "#,##0.00", "T": "#,##0"}
for col, nf in fmt.items():
    for r in range(2, last + 1):
        fs[f"{col}{r}"].number_format = nf

# summary rows
s = last + 2
fs[f"A{s}"] = "Covered SKUs"
fs[f"D{s}"] = f'=COUNTIF(R2:R{last},"Covered")'
fs[f"A{s+1}"] = "Top-up needed SKUs"
fs[f"D{s+1}"] = f'=COUNTIF(R2:R{last},"Top-up needed")'
fs[f"A{s+2}"] = "Total topup_units"
fs[f"D{s+2}"] = f"=SUM(T2:T{last})"
fs[f"D{s+2}"].number_format = "#,##0"
fs[f"A{s+3}"] = "Rows matching Part A"
fs[f"D{s+3}"] = f'=COUNTIF(V2:V{last},"Yes")'
for r in range(s, s + 4):
    fs[f"A{r}"].font = BOLD
notes = [
    "Business rules (fixed by the brief): planned_sd = sd of clean weeks 77-88 x category_uplift; "
    "Covered when P(demand <= committed) >= 0.80; full_cover_level = planned + 2 x planned_sd.",
    "sd uses STDEV (sample standard deviation). 95% interval uses z = 1.96.",
    "Source data: Plan = sku_plan.csv, Focus Weeks = focus_weeks.csv, both exported unedited from 04_plan.sql.",
]
for k, n in enumerate(notes):
    fs[f"A{s + 5 + k}"] = n
    fs[f"A{s + 5 + k}"].font = Font(name=FONT, italic=True)

# conditional formatting on cover_probability
red = PatternFill("solid", start_color="F8CBAD", end_color="F8CBAD")
green = PatternFill("solid", start_color="C6EFCE", end_color="C6EFCE")
cf_rng = f"Q2:Q{last}"
fs.conditional_formatting.add(cf_rng, CellIsRule(operator="lessThan", formula=["0.8"], fill=red))
fs.conditional_formatting.add(cf_rng, CellIsRule(operator="greaterThanOrEqual", formula=["0.8"], fill=green))

# cosmetics
for ws in wb.worksheets:
    for row in ws.iter_rows():
        for c in row:
            if c.font is None or not c.font.bold and not c.font.italic:
                c.font = NORMAL
    ws.freeze_panes = "A2"
    for col in range(1, ws.max_column + 1):
        ws.column_dimensions[get_column_letter(col)].width = 14
plan_ws.column_dimensions["B"].width = 28
plan_ws.column_dimensions["C"].width = 22
fw_ws.column_dimensions["C"].width = 28
fw_ws.column_dimensions["D"].width = 22
cv.column_dimensions["A"].width = 24
fs.column_dimensions["B"].width = 26
fs.column_dimensions["C"].width = 22
fs.freeze_panes = "D2"

wb.save("zepto_festive_risk.xlsx")
print("saved zepto_festive_risk.xlsx")
