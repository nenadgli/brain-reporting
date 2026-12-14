# Movem BF 2026 report, step 2: product / brand / category slides (6, 14–17, 21) on the 2025 period 27.–30.11.
# Input is the output of update_period.py. 2025 values: GA4 item report (Windsor), 27.–30.11.2025, revenue RSD / 117.2.
# Usage: python3 -I update_items.py in.pptx out.pptx
import sys
from pptx import Presentation
from pptx.enum.dml import MSO_THEME_COLOR
from pptx.chart.data import CategoryChartData

def n(x, d=0):
    return f"{x:,.{d}f}".replace(',', 'X').replace('.', ',').replace('X', '.').replace('-', '−')
def pct(a, b, d=1):
    if not b: return 'nov'
    v = (a / b - 1) * 100
    return ('+' if v >= 0 else '') + n(v, d) + '%'

# 2025 (27.–30.11.): revenue €, units
BR25 = {'Boss': (116822, 1166), 'Canali': (6489, 33), 'Corneliani': (3662, 8), 'Eleventy': (3965, 17), 'Falke': (2541, 36),
        'HUGO': (657, 12), 'Incotex': (794, 4), 'Fedeli': (1688, 8), 'Tumi': (288, 1)}
CA25 = {'Odeca': (94828, 788), 'Obuca': (24750, 158), 'Aksesoar': (17327, 339)}
UNITS25, DIST25, IREV25 = 1285, 694, 136905
UNITS26, DIST26, IREV26 = 908, 566, 104029
TOP8_25 = 7.86

prs = Presentation(sys.argv[1])
S = lambda i: prs.slides[i - 1]

def color(run, t):
    t = t.strip()
    run.font.color.theme_color = (MSO_THEME_COLOR.ACCENT_1 if t.startswith('−') else
                                  MSO_THEME_COLOR.ACCENT_3 if t.startswith('+') else MSO_THEME_COLOR.ACCENT_5)
def set_cell(c, text, sign=False):
    runs = c.text_frame.paragraphs[0].runs
    runs[0].text = text
    for r in runs[1:]: r._r.getparent().remove(r._r)
    if sign: color(runs[0], text)
def shape(slide, name):
    return next(sh for sh in slide.shapes if sh.name == name)
def kpi(slide, num, val, delta, vs):
    shape(slide, f'Google Shape;{num};p6').text_frame.paragraphs[0].runs[0].text = val
    r = shape(slide, f'Google Shape;{num + 1};p6').text_frame.paragraphs[0].runs
    r[0].text = delta; color(r[0], delta); r[1].text = '  vs ' + vs
def replace(slide, old, new):
    hit = 0
    for sh in slide.shapes:
        if sh.has_text_frame:
            for p in sh.text_frame.paragraphs:
                for r in p.runs:
                    if old in r.text: r.text = r.text.replace(old, new); hit += 1
    assert hit, old

# 6
s6 = S(6)
p25, p26 = IREV25 / UNITS25, IREV26 / UNITS26
kpi(s6, 110, n(UNITS26), pct(UNITS26, UNITS25), n(UNITS25))
kpi(s6, 114, n(p26) + ' €', pct(p26, p25), n(p25) + ' €')
kpi(s6, 118, n(DIST26), pct(DIST26, DIST25), n(DIST25))
replace(s6, '−19,9% različitih', pct(DIST26, DIST25) + ' različitih')
replace(s6, 'prosečnu cenu komada 115 € prema 107 €', f'prosečnu cenu komada {n(p26)} € prema {n(p25)} €')

# 14 brand table + chart
t14 = next(sh.table for sh in S(14).shapes if sh.has_table)
for r in list(t14.rows)[1:]:
    b = r.cells[0].text
    rev25, u25 = BR25.get(b, (0, 0))
    rev26 = float(r.cells[2].text.replace('.', '')); u26 = float(r.cells[5].text.replace('.', ''))
    set_cell(r.cells[1], n(rev25)); set_cell(r.cells[3], pct(rev26, rev25), True); set_cell(r.cells[4], n(u25))
ch = next(sh.chart for sh in S(14).shapes if sh.has_chart)
cats = list(ch.plots[0].categories); v26 = list(ch.plots[0].series[1].values)
cd = CategoryChartData(); cd.categories = cats
cd.add_series('2025', [BR25[c][0] for c in cats]); cd.add_series('2026', v26)
ch.replace_data(cd)

# 15 growth / decline tables
grow = 0; drop = 0
for tbl in [sh.table for sh in S(15).shapes if sh.has_table]:
    for r in list(tbl.rows)[1:]:
        b = r.cells[0].text; r25 = BR25.get(b, (0, 0))[0]; r26 = float(r.cells[2].text.replace('.', ''))
        d = r26 - r25
        set_cell(r.cells[1], n(r25)); set_cell(r.cells[3], ('+' if d >= 0 else '') + n(d), True)
        if d >= 0: grow += d
        else: drop += d
replace(S(15), 'Brendovi u rastu sa liste donose +1.509 €, brendovi u padu −37.405 €',
        f'Brendovi u rastu sa liste donose +{n(grow)} €, brendovi u padu {n(drop)} €')
boss = pct(87125, BR25['Boss'][0])
replace(S(15), 'Boss (−27,2%)', f'Boss ({boss})')

# 16 top-8 share
replace(S(16), '(2025: 7,7', f'(2025: {n(TOP8_25, 1)}')

# 17 categories
t17 = next(sh.table for sh in S(17).shapes if sh.has_table)
for r in list(t17.rows)[1:]:
    c = r.cells[0].text; rev25, u25 = CA25[c]
    rev26 = float(r.cells[2].text.replace('.', '')); u26 = float(r.cells[5].text.replace('.', ''))
    set_cell(r.cells[1], n(rev25)); set_cell(r.cells[3], pct(rev26, rev25), True)
    set_cell(r.cells[4], n(u25)); set_cell(r.cells[6], n(rev25 / u25))
ch = next(sh.chart for sh in S(17).shapes if sh.has_chart)
cats = list(ch.plots[0].categories); v26 = list(ch.plots[0].series[1].values)
cd = CategoryChartData(); cd.categories = cats
cd.add_series('2025', [CA25[c][0] for c in cats]); cd.add_series('2026', v26)
ch.replace_data(cd)

# 21 Boss bullet
replace(S(21), 'njegov pad (−27,2%)', f'njegov pad ({boss})')

prs.save(sys.argv[2])
print('units', pct(UNITS26, UNITS25), 'price', n(p25), n(p26), pct(p26, p25), 'dist', pct(DIST26, DIST25), 'grow', grow, 'drop', drop, 'boss', boss)
