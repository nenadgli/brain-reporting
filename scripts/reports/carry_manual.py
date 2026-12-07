"""Carry the PPC team's manual inputs (reach / unique users for subtotals and multi-campaign lines, accounts not connected
to Brain, ...) from their reviewed copy of a report into a regenerated one. A value is copied only into a cell that is empty
in the new report (not a formula, not a number Brain computed). Rows are matched by (Type, Linija) and their order.
Usage: carry_manual.py <reviewed.xlsx | reviewed_sheets.json:MK> <new.xlsx> [<more new.xlsx> ...]"""
import json, sys
from collections import defaultdict
import openpyxl

def source_rows(src):
    if src.endswith('.xlsx'):
        ws = openpyxl.load_workbook(src, data_only=True).active
        return [[c.value for c in row] for row in ws.iter_rows(min_row=1, max_row=ws.max_row, max_col=20)]
    path, mk = src.rsplit(':', 1)
    return json.load(open(path))[mk]

def keyed(rows, start=11):
    out, seen = {}, defaultdict(int)
    for i, r in enumerate(rows, 1):
        if i < start or len(r) < 5 or not r[4]: continue
        k = (str(r[0] or '').strip(), str(r[4]).strip()); seen[k] += 1
        out[k + (seen[k],)] = r
    return out

def carry(src, targets):
    src_rows = keyed(source_rows(src))
    log = []
    for t in targets:
        wb = openpyxl.load_workbook(t); ws = wb.active
        seen = defaultdict(int)
        for r in range(11, ws.max_row + 1):
            lab = ws.cell(row=r, column=5).value
            if not lab: continue
            k = (str(ws.cell(row=r, column=1).value or '').strip(), str(lab).strip()); seen[k] += 1
            s = src_rows.get(k + (seen[k],))
            if not s: continue
            for c in range(6, 19):   # F..R
                cell = ws.cell(row=r, column=c)
                v = s[c - 1] if len(s) >= c else None
                if v in (None, '') or (cell.value not in (None, '')): continue
                if isinstance(v, str):
                    try: v = float(v.replace(',', ''))
                    except ValueError: continue
                cell.value = v
                log.append((t.rsplit('/', 1)[-1], r, ws.cell(row=10, column=c).value, k[1], v))
        wb.save(t)
    return log

if __name__ == '__main__':
    for row in carry(sys.argv[1], sys.argv[2:]): print(*row, sep=' | ')
