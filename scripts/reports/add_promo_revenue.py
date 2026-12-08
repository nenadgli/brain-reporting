"""Add Revenue and ROAS next to "Actual Spend" in the "Actual Spend po akcijama" table of a F&F MPL & REPORT workbook,
leaving every other cell as it is. Revenue per promo = the same lines as the spend formula, on the GA4 revenue column (P);
Programmatic and TikTok take their channel TOTAL row (GA4 rtbhouse / tiktok is kept there); TOTAL ECOMM = sum of the promos.
Usage: add_promo_revenue.py <in.xlsx> <out.xlsx>"""
import re, sys
from copy import copy
import openpyxl

def main(src, dst):
    wb = openpyxl.load_workbook(src); ws = wb.active
    hdr = next(r for r in range(1, ws.max_row + 1) if ws.cell(row=r, column=5).value == 'Actual Spend po akcijama')
    tot_row = {ws.cell(row=r, column=5).value: r for r in range(11, hdr) if ws.cell(row=r, column=1).value == 'TOTAL'}
    def style(dst_cell, src_cell, fmt=None):
        dst_cell.font = copy(src_cell.font); dst_cell.fill = copy(src_cell.fill); dst_cell.border = copy(src_cell.border)
        dst_cell.alignment = copy(src_cell.alignment); dst_cell.number_format = fmt or src_cell.number_format
    for c, t in ((10, 'Revenue'), (11, 'ROAS')):
        ws.cell(row=hdr, column=c).value = t; style(ws.cell(row=hdr, column=c), ws.cell(row=hdr, column=9))
    promo_rows = []
    for r in range(hdr + 1, ws.max_row + 1):
        lab = ws.cell(row=r, column=5).value; spend = ws.cell(row=r, column=9).value
        if lab is None or str(lab).startswith('kontrola'): break
        if lab == 'TOTAL ECOMM':
            rev = '=' + '+'.join(f'J{x}' for x in promo_rows) if promo_rows else 0
        elif lab == 'Programmatic' and 'ECOMM Programmatic' in tot_row:
            rev = f"=P{tot_row['ECOMM Programmatic']}"; promo_rows.append(r)
        elif lab == 'TikTok' and 'ECOMM Tiktok' in tot_row:
            rev = f"=P{tot_row['ECOMM Tiktok']}"; promo_rows.append(r)
        elif isinstance(spend, str) and spend.startswith('='):
            rev = re.sub(r'\bI(\d+)\b', r'P\1', spend); promo_rows.append(r)
        else:
            rev = None; promo_rows.append(r)
        ws.cell(row=r, column=10).value = rev
        ws.cell(row=r, column=11).value = f'=IFERROR(J{r}/I{r},"")'
        style(ws.cell(row=r, column=10), ws.cell(row=r, column=9))
        style(ws.cell(row=r, column=11), ws.cell(row=r, column=9), '0.00')
    wb.save(dst)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
