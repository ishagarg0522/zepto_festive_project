"""Run every statement in a .sql file against zepto_festive.db and print results.

Usage: python3 run_sql.py 01_foundations.sql
A statement preceded by a comment "-- @export file.csv" is written to that CSV instead.
"""
import csv
import re
import sqlite3
import sys

path = sys.argv[1]
conn = sqlite3.connect("zepto_festive.db")
script = open(path, encoding="utf-8").read()

# split on ';' at line end, ignoring comment-only chunks
buf = ""
for line in script.splitlines(keepends=True):
    buf += line
    if line.rstrip().endswith(";") and sqlite3.complete_statement(buf):
        stmt = buf.strip()
        buf = ""
        body = "\n".join(l for l in stmt.splitlines() if not l.strip().startswith("--")).strip()
        if not body:
            continue
        m = re.search(r"@export\s+(\S+)", stmt)
        cur = conn.execute(body)
        if m and cur.description:
            rows = cur.fetchall()
            with open(m.group(1), "w", newline="", encoding="utf-8") as f:
                w = csv.writer(f)
                w.writerow([d[0] for d in cur.description])
                w.writerows(rows)
            print(f"\nexported {len(rows)} rows -> {m.group(1)}")
            continue
        if cur.description:
            print("\n" + body.splitlines()[0][:80])
            cols = [d[0] for d in cur.description]
            print(" | ".join(cols))
            for row in cur.fetchall():
                print(" | ".join(str(v) for v in row))
conn.commit()
conn.close()
