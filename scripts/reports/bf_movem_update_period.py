# Movem BF 2026 report: change the 2025 comparison period from 27.11.–1.12.2025 to 27.–30.11.2025 (Thu–Sun).
# Edits text in place (formatting kept). Product/brand/category slides (6, 14–17) are left as they are: they need a new
# 2025 item pull. Usage: python3 -I update_period.py in.pptx out.pptx
import sys
from pptx import Presentation
from pptx.enum.dml import MSO_THEME_COLOR
from pptx.chart.data import CategoryChartData

FX = 117.2
# GA4 daily (Thu..Sun 2025, Thu..Mon 2026), revenue RSD
rev25 = [4977353, 4933897, 2079917, 3591694]; p25 = [244, 227, 124, 194]; s25 = [20826, 32353, 21723, 29191]
rev26e = [24763, 21285, 14933, 20252, 18382]; p26 = [137, 125, 73, 126, 95]; s26 = [19325, 24796, 12308, 19788, 12625]
REV26, P26, S26 = 99615, 556, 88842
meta_sp25 = [1061, 2092, 663, 1200]; goog_sp25 = [854, 1514, 927, 1182]
SP26, META_SP26, GOOG_SP26 = 10642, 6839, 3803
PAID25, PAID26 = 79995, 63974
ATC25, ATC_S25, ATC26, ATC_S26 = 4748, 103820, 3919, 89087
# channels 2025 (27.–30.11.): sessions, revenue €, purchases
CH25 = {'Meta': (41592, 35513, 252), 'Organska': (9797, 42167, 225), 'Google': (37681, 24752, 132),
        'Direktno': (6982, 11631, 74), 'Ostalo': (8086, 18896, 106), 'Viber': (2, 0, 0), 'Newsletter': (0, 0, 0)}
CH26 = {'Meta': (41690, 32842, 222), 'Organska': (9598, 25731), 'Google': (18091, 15885, 75), 'Direktno': (8194, 11682),
        'Ostalo': (8856, 10938), 'Viber': (2153, 1783), 'Newsletter': (270, 752)}

def n(x, d=0):
    s = f"{x:,.{d}f}".replace(',', 'X').replace('.', ',').replace('X', '.')
    return s.replace('-', '−')
def pct(a, b, d=1):
    v = (a / b - 1) * 100
    return ('+' if v >= 0 else '') + n(v, d) + '%'
def k(x): return f"{round(x / 1000):d}k €"

REV25 = sum(rev25) / FX; P25 = sum(p25); S25 = sum(s25)
SP25 = sum(meta_sp25) + sum(goog_sp25)
M_SP25, G_SP25 = sum(meta_sp25), sum(goog_sp25)
CR25, CR26 = P25 / S25 * 100, P26 / S26 * 100
AOV25, AOV26 = REV25 / P25, REV26 / P26
ROAS25, ROAS26 = REV25 / SP25, REV26 / SP26

prs = Presentation(sys.argv[1])
S = lambda i: prs.slides[i - 1]

def color(run, txt):
    t = txt.strip()
    if t.startswith('−'): run.font.color.theme_color = MSO_THEME_COLOR.ACCENT_1
    elif t.startswith('+'): run.font.color.theme_color = MSO_THEME_COLOR.ACCENT_3
    else: run.font.color.theme_color = MSO_THEME_COLOR.ACCENT_5

def set_para(para, text, signcolor=False):
    runs = para.runs
    parts = list(text) if isinstance(text, tuple) else [text]
    for r, t in zip(runs, parts): r.text = t
    for r in runs[len(parts):]: r._r.getparent().remove(r._r)
    if signcolor: color(runs[0], text)

def shape(slide, name):
    for sh in slide.shapes:
        if sh.name == name: return sh
    raise KeyError(name)

def kpi(slide, num, val, delta, vs):
    set_para(shape(slide, f'Google Shape;{num};p2').text_frame.paragraphs[0], val)
    r = shape(slide, f'Google Shape;{num + 1};p2').text_frame.paragraphs[0].runs
    r[0].text = delta; color(r[0], delta); r[1].text = '  vs ' + vs

def replace(slide, old, new):
    hit = 0
    for sh in slide.shapes:
        if not sh.has_text_frame: continue
        for p in sh.text_frame.paragraphs:
            for r in p.runs:
                if old in r.text: r.text = r.text.replace(old, new); hit += 1
    assert hit, (old, slide.slide_id)

def replace_para(slide, startswith, text):
    for sh in slide.shapes:
        if not sh.has_text_frame: continue
        for p in sh.text_frame.paragraphs:
            if ''.join(r.text for r in p.runs).startswith(startswith):
                if isinstance(text, str) and len(p.runs) > 1 and text.startswith(p.runs[0].text):
                    text = (p.runs[0].text, text[len(p.runs[0].text):])
                set_para(p, text); return
    raise KeyError(startswith)

def table(slide):
    return next(sh.table for sh in slide.shapes if sh.has_table)

def row(tbl, label):
    for r in tbl.rows:
        if r.cells[0].text == label: return r
    raise KeyError(label)

def cell(c, text, sign=False):
    set_para(c.text_frame.paragraphs[0], text, sign)

# 1 title
replace(S(1), '27.11. – 1.12. 2025.', '27.11. – 30.11. 2025.')

# 2 KPIs
s2 = S(2)
kpi(s2, 39, k(REV26), pct(REV26, REV25), k(REV25))
kpi(s2, 43, n(CR26, 2) + '%', ('+' if CR26 >= CR25 else '') + n(CR26 - CR25, 2) + ' p.p.', n(CR25, 2) + '%')
kpi(s2, 47, n(P26), pct(P26, P25), n(P25))
kpi(s2, 51, n(AOV26) + ' €', pct(AOV26, AOV25), n(AOV25) + ' €')
kpi(s2, 55, n(S26), pct(S26, S25), n(S25))
kpi(s2, 59, n(PAID26), pct(PAID26, PAID25), n(PAID25))
kpi(s2, 63, k(SP26), pct(SP26, SP25), k(SP25))
kpi(s2, 67, n(ROAS26, 1), pct(ROAS26, ROAS25), n(ROAS25, 1))
replace(s2, 'ROAS je GA4 prihod podeljen budžetom na Meta i Google platformama.',
        'ROAS je GA4 prihod podeljen budžetom na Meta i Google platformama. Akcija 2026. ima pet dana (do ponedeljka), 2025. četiri (do nedelje).')

# 3 daily table: 2025 Monday column empty, totals over 27.–30.11.2025
t = table(S(3))
def fill25(label, vals, total, fmt):
    r = row(t, label)
    for i, v in enumerate(vals): cell(r.cells[1 + i], fmt(v))
    cell(r.cells[5], '–'); cell(r.cells[6], fmt(total))
def diffrow(after_label, a26, a25, tot26, tot25):
    idx = [r.cells[0].text for r in t.rows].index(after_label) + 1
    r = t.rows[idx]
    for i in range(4): cell(r.cells[1 + i], pct(a26[i], a25[i]), True)
    cell(r.cells[5], '–', True); cell(r.cells[6], pct(tot26, tot25), True)
r25e = [x / FX for x in rev25]
fill25('Prihod 2025', r25e, REV25, lambda v: n(v))
diffrow('Prihod 2026', rev26e, r25e, REV26, REV25)
fill25('Kupovine 2025', p25, P25, lambda v: n(v))
diffrow('Kupovine 2026', p26, p25, P26, P25)
fill25('Sesije 2025 GA4', s25, S25, lambda v: n(v))
diffrow('Sesije 2026 GA4', s26, s25, S26, S25)
r = row(t, 'Stopa konverzije 2025')
for i in range(4): cell(r.cells[1 + i], n(p25[i] / s25[i] * 100, 2) + '%')
cell(r.cells[5], '–'); cell(r.cells[6], n(CR25, 2) + '%')
sp25 = [a + b for a, b in zip(meta_sp25, goog_sp25)]
fill25('Budžet Meta + Google 2025', sp25, SP25, lambda v: n(v))
replace_para(S(3), 'Diff % poredi', 'Diff % poredi 2026. sa 2025. po danima u nedelji (27.–30.11. 2025). Ponedeljak 30.11.2026. nema par u 2025, pa je ukupno za 2026. pet dana prema četiri dana 2025. BF Live broji i posete bez pristanka na kolačiće; GA4 samo posete sa pristankom.')

# 4 chart + text
s4 = S(4)
ch = next(sh.chart for sh in s4.shapes if sh.has_chart)
cd = CategoryChartData(); cd.categories = list(ch.plots[0].categories)
cd.add_series('2025', [round(v) for v in r25e] + [None]); cd.add_series('2026', rev26e)
ch.replace_data(cd)
tf = next(sh for sh in s4.shapes if sh.has_text_frame and 'Najjači dan' in sh.text_frame.text).text_frame
lines = [('Najjači dan: čet 26.11.', ' sa 24.763 € i 137 kupovina.'),
         ('Nijedan od 4 uporediva dana', ' (čet–ned) nije iznad 2025.'),
         ('Ponedeljak 30.11.', ' donosi 18.382 €; 2025. akcija je trajala do nedelje, pa za njega nema poređenja.'),
         ('Najveći pad: pet 27.11.', ' (−49,4%).'),
         ('Ukupno: ', f'{n(REV26)} € prema {n(REV25)} € ({pct(REV26, REV25)}).')]
for p, l in zip(tf.paragraphs, lines): set_para(p, l)

# 5 good / bad
s5 = S(5)
m25, g25, o25 = CH25['Meta'], CH25['Google'], CH25['Organska']
replace_para(s5, 'Prosečna korpa', f'Prosečna korpa {pct(AOV26, AOV25)} ({n(AOV26)} € prema {n(AOV25)} €).')
replace_para(s5, 'Ponedeljak 30. 11.', 'Ponedeljak 30. 11. donosi 18k € kao dodatni dan akcije; 2025. akcija je završena u nedelju.')
replace_para(s5, 'Meta: prihod', f'Meta: prihod {pct(32842, m25[1])} uz sesije na nivou 2025. ({pct(41690, m25[0])}), znatno manji pad nego Google Ads i organska pretraga.')
replace_para(s5, 'Prihod −', f'Prihod {pct(REV26, REV25)} ({k(REV26)} prema {k(REV25)}), kupovine {pct(P26, P25)}.')
replace_para(s5, 'Sesije −', f'Sesije {pct(S26, S25)}; stopa konverzije {n(CR25, 2)}% → {n(CR26, 2)}%.')
replace_para(s5, 'Google Ads: sesije', f'Google Ads: sesije {pct(18091, g25[0])}, prihod {pct(15885, g25[1])}, budžet {pct(GOOG_SP26, G_SP25)}.')
replace_para(s5, 'Organski saobraćaj', f'Organski saobraćaj: prihod {pct(25731, o25[1])}.')
replace_para(s5, 'Meta budžet', f'Meta budžet {pct(META_SP26, M_SP25)} uz prihod {pct(32842, m25[1])}: ROAS {n(m25[1] / M_SP25, 1)} → {n(32842 / META_SP26, 1)}.')

# 7 funnel note
replace_para(S(7), 'Dodavanja u korpu (GA4)', f'Dodavanja u korpu (GA4): {n(ATC26)} prema {n(ATC25)} ({pct(ATC26, ATC25)}); na 100 sesija {n(ATC26 / ATC_S26 * 100, 1)} prema {n(ATC25 / ATC_S25 * 100, 1)}.')

# 9 paid overview
t = table(S(9))
def paid(label, sp, se, pu, rv):
    r = row(t, label)
    for i, v in enumerate([n(sp), n(se), n(sp / se, 3), n(pu), n(sp / pu, 1), n(rv), n(rv / sp, 1)]): cell(r.cells[1 + i], v)
paid('Meta 2025', M_SP25, *m25[:1], m25[2], m25[1])
paid('Google 2025', G_SP25, g25[0], g25[2], g25[1])
mg25 = (SP25, m25[0] + g25[0], m25[2] + g25[2], m25[1] + g25[1])
paid('Meta + Google 2025', *mg25)
replace_para(S(9), 'Meta i Google donose', f'Meta i Google donose {round(48727 / REV26 * 100)}% ukupnog GA4 prihoda (2025: {round(mg25[3] / REV25 * 100)}%).')
replace_para(S(9), 'Meta: ROAS', f'Meta: ROAS {n(m25[1] / M_SP25, 1)} → 4,8, cena kupovine {n(M_SP25 / m25[2], 1)} → 30,8 €.')
replace_para(S(9), 'Google: ROAS', f'Google: ROAS {n(g25[1] / G_SP25, 1)} → 4,2, cena kupovine {n(G_SP25 / g25[2], 1)} → 50,7 €.')

# 10 / 11 per-day by network
def network(slide, sp25, tot, sp26tot, se26, pu26, rv26, note_start):
    t = table(slide)
    for lab, tv in (('Budžet 2025', sp25tot := sum(sp25)), ('Sesije 2025', tot[0]), ('Kupovine 2025', tot[2])):
        r = row(t, lab); cell(r.cells[5], '–'); cell(r.cells[6], n(tv))
    r = row(t, 'Prihod 2025'); cell(r.cells[5], '–'); cell(r.cells[6], n(tot[1]))
    r = row(t, 'ROAS 2025'); cell(r.cells[5], '–'); cell(r.cells[6], n(tot[1] / sp25tot, 1))
    r = row(t, 'Prihod Diff %'); cell(r.cells[5], '–', True); cell(r.cells[6], pct(rv26, tot[1]), True)
    replace_para(slide, note_start[:-7], f'{note_start} {pct(sp26tot, sp25tot)}, sesije {pct(se26, tot[0])}, kupovine {pct(pu26, tot[2])}, prihod {pct(rv26, tot[1])}.')
# keep the "Najbolji ROAS" sentence: notes are one paragraph, so rebuild it whole
def note(slide, best):
    for sh in slide.shapes:
        if sh.has_text_frame and sh.text_frame.text.startswith('Najbolji ROAS'):
            return sh
network_args = []
for slide, sp25, tot, sp26, se26, pu26, rv26, best in (
        (S(10), meta_sp25, m25, META_SP26, 41690, 222, 32842, 'Najbolji ROAS 2026: čet 26.11. (7,1).'),
        (S(11), goog_sp25, g25, GOOG_SP26, 18091, 75, 15885, 'Najbolji ROAS 2026: pon 30.11. (9,8).')):
    network(slide, sp25, tot, sp26, se26, pu26, rv26, best + ' Budžet')

# 12 channels
t = table(S(12))
for lab, key in (('Meta (plaćeno)', 'Meta'), ('Organska pretraga', 'Organska'), ('Google Ads', 'Google'), ('Direktno', 'Direktno'), ('Ostalo', 'Ostalo')):
    r = row(t, lab); a25, a26 = CH25[key], CH26[key]
    cell(r.cells[1], n(a25[0])); cell(r.cells[3], pct(a26[0], a25[0]), True)
    cell(r.cells[4], n(a25[1])); cell(r.cells[6], pct(a26[1], a25[1]), True)

# 21 / 23 text
replace(S(21), 'budžet je smanjen samo −16,0%', f'budžet je smanjen samo {pct(GOOG_SP26, G_SP25)}')
replace_para(S(21), 'Ponedeljak je 2026.', ('Ponedeljak je 2026. bio dodatni prodajni dan (18k €), ', 'a 2025. je akcija završena u nedelju.'))
replace(S(23), 'prema 27.11. – 1.12. 2025., poređenje po danima u nedelji.',
        'prema 27.11. – 30.11. 2025., poređenje po danima u nedelji. Akcija 2026. ima pet dana, a 2025. četiri, pa ponedeljak 30.11.2026. nema par.')

prs.save(sys.argv[2])
print('REV25', round(REV25), 'P25', P25, 'S25', S25, 'SP25', SP25, 'CR', round(CR25, 3), round(CR26, 3), 'AOV', round(AOV25, 1), round(AOV26, 1), 'ROAS', round(ROAS25, 2), round(ROAS26, 2))
