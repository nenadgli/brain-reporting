const fs = require('fs');
const { Document, Packer, Paragraph, TextRun, Table, TableRow, TableCell, WidthType, ShadingType, HeadingLevel, AlignmentType, LevelFormat, BorderStyle, Footer, PageNumber } = require('docx');

const FONT = 'Arial';
const W = 9638; // A4 width minus 2 cm margins (DXA)
const p = (text, opts = {}) => new Paragraph({ spacing: { after: 120 }, ...opts, children: runs(text) });
function runs(text) {
  // **bold** support
  return String(text).split(/(\*\*[^*]+\*\*)/).filter(Boolean).map((s) => s.startsWith('**') ? new TextRun({ text: s.slice(2, -2), bold: true }) : new TextRun(s));
}
const h1 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(t)] });
const h2 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun(t)] });
const bullet = (t, level = 0) => new Paragraph({ numbering: { reference: 'bul', level }, spacing: { after: 60 }, children: runs(t) });
const num = (t, ref = 'num') => new Paragraph({ numbering: { reference: ref, level: 0 }, spacing: { after: 60 }, children: runs(t) });
const note = (t) => new Paragraph({ spacing: { before: 120, after: 160 }, shading: { type: ShadingType.CLEAR, fill: 'EEF2FF', color: 'auto' },
  border: { left: { style: BorderStyle.SINGLE, size: 18, color: '4F46E5', space: 8 } }, indent: { left: 200 }, children: runs(t) });
function table(head, rows, widths) {
  const tw = widths.reduce((a, b) => a + b, 0);
  const cell = (t, i, hdr) => new TableCell({ width: { size: widths[i], type: WidthType.DXA }, margins: { top: 60, bottom: 60, left: 100, right: 100 },
    shading: hdr ? { type: ShadingType.CLEAR, fill: '1F3864', color: 'auto' } : undefined,
    children: String(t).split('\n').map((line) => new Paragraph({ children: hdr ? [new TextRun({ text: line, bold: true, color: 'FFFFFF' })] : runs(line) })) });
  return new Table({ width: { size: tw, type: WidthType.DXA }, columnWidths: widths,
    rows: [new TableRow({ tableHeader: true, children: head.map((t, i) => cell(t, i, true)) }), ...rows.map((r) => new TableRow({ children: r.map((t, i) => cell(t, i, false)) }))] });
}
const gap = () => new Paragraph({ spacing: { after: 60 }, children: [] });

const c = [];
c.push(new Paragraph({ heading: HeadingLevel.TITLE, children: [new TextRun('Meta i Google builder u Brain-u')] }));
c.push(p('Kako Brain od media plana (MPL) pravi predloge kampanja za Meta i Google – prosto i detaljno. Stanje: 23. 11. 2026.', { spacing: { after: 240 } }));

c.push(h1('1. Ukratko'));
c.push(p('Builder je deo Brain-a koji čita mesečni MPL i za svaku akciju (npr. Black Friday) kaže: **šta tačno treba napraviti u Meta i Google nalogu, po uzoru na šta, sa kojim imenom, datumima i budžetom**. Danas Brain pravi samo **predloge** – u naloge se ništa ne šalje. Kasnije, kad se uključi slanje, isti predlog postaje spisak koraka koje Brain sam izvrši, a sve što napravi ostaje pauzirano dok ga PPC tim ne pregleda i ručno upali.'));
c.push(p('Tok u jednoj rečenici:'));
c.push(note('MPL na Drive-u  →  Brain pročita liniju  →  prepozna tip (Conversion, Remarketing, PMax…)  →  nađe šablon u nalogu  →  napravi ime, datume i budžet  →  proveri da li već postoji  →  prikaže predlog na stranici „Predlozi kampanja“  →  tim odobri / odbaci  →  (kasnije) Brain napravi pauzirano  →  tim upali.'));

c.push(h1('2. Odakle Brain zna šta da predloži'));
c.push(p('Builder koristi četiri izvora podataka. Svi se pune automatski:'));
c.push(table(['Izvor', 'Šta daje', 'Kada se osvežava'], [
  ['MPL sa Drive-a (Feed Hub provera)', 'Linije plana: naziv, mreža, kanal, tip (Flight / Always-on), datumi, budžet', 'Svaki dan u 07h i 17h; čita tekući i sledeći mesec'],
  ['Meta struktura (snimak naloga)', 'Sve Meta kampanje i ad setovi koji su trošili u poslednjih 60 dana: ID, budžet, datumi, optimizacija, pixel ili product set, attribution, UTM', 'Na dugme „Osveži snimak“ na stranici Meta struktura'],
  ['Google podaci (dnevni sync)', 'Google kampanje, asset grupe i ad grupe sa prvim i poslednjim danom trošenja', 'Svako jutro'],
  ['Odluke tima', 'Odobreno / Odbačeno / Napravljeno ručno, ko i kada', 'Kad neko klikne dugme u Brain-u'],
], [2600, 4538, 2500]));
c.push(gap());

c.push(h1('3. Kako Brain čita jednu MPL liniju'));
c.push(p('Builder gleda samo linije tipa **Flight** (akcije) za Meta i Google, sa budžetom većim od nule. Always-on linije (Univerzalna, Search, Display, App) se ne prave ponovo svaki mesec, pa za njih nema predloga.'));
c.push(p('Za svaku liniju Brain izračuna:'));
c.push(bullet('**Ime akcije** – iz naziva linije skida tip na kraju. „Black Friday - Conversion“ → „Black Friday“; „Cyber monday- - Traffic“ → „Cyber monday“.'));
c.push(bullet('**Tip linije** – po rečima u nazivu i kanalu:'));
c.push(table(['U nazivu linije piše…', 'Meta tip', 'Google tip'], [
  ['Conversion', 'Conversion (prospecting, kupovina)', '–'],
  ['Add to cart / Ad to cart / ATC', 'Add to cart', '–'],
  ['Remarketing', 'Remarketing (DPA, katalog)', '–'],
  ['Traffic', 'Traffic', '–'],
  ['awareness', 'Awareness (nova kampanja)', '–'],
  ['Pmax (ili kanal „Google Ads (PMax)“)', '–', 'PMax asset grupa'],
  ['Deman Gen / Demand Gen', '–', 'Demand Gen ad grupa'],
  ['YT / YouTube / video', '–', 'YouTube (video) kampanja'],
], [3300, 3169, 3169]));
c.push(bullet('**Broj dana** = od početka do kraja linije, uključujući oba dana.'));
c.push(bullet('**Dnevni budžet** = budžet linije ÷ broj dana. Primer: Black Friday Conversion RS 8.200 € za 4 dana = 2.050 € dnevno.'));

c.push(h1('4. Meta builder'));
c.push(h2('4.1 Kako F&F radi na Meta (zašto builder radi baš ovako)'));
c.push(p('Na svakom tržištu postoje **stalne kampanje**, a svaka akcija je **novi ad set** u njima. Builder zato najčešće ne pravi novu kampanju, nego novi ad set u postojećoj:'));
c.push(table(['MPL linija', 'U koju kampanju ide', 'Primer imena novog ad seta'], [
  ['X - Conversion', 'ADV_Akcije (prospecting, kupovina)', 'Black_Friday_26(Mkt:RS;Tg:Broad)'],
  ['X - Add to cart', 'ADV_Akcije, optimizacija na Add to cart', 'Black_Friday_26_ATC(Mkt:RS;Tg:Broad)'],
  ['X - Remarketing', 'Remarketing kampanja (DPA, katalog)', 'Black_Friday_26(Mkt:RS;Tg:LP_Visitors)'],
  ['X - Traffic', 'Collection (traffic)', 'Black_Friday_26_traffic(Mkt:RS;Tg:Broad)'],
  ['X awareness', 'NOVA kampanja X_26(Mkt:RS;Ct:Awareness;Ph:Tof)', 'Black_Friday_26_awareness(Mkt:RS;Tg:Broad)'],
], [2400, 3738, 3500]));
c.push(p('Akcijske kampanje imaju budžet na nivou ad seta (ABO): svaki ad set akcije ima svoj dnevni budžet i datum kraja. Stalne kampanje (Univerzalna, KIKO, Main) imaju budžet na nivou kampanje (CBO) i builder ih ne dira.'));

c.push(h2('4.2 Šablon: po uzoru na šta se pravi novi ad set'));
c.push(p('Brain za svako tržište i tip linije uzme **poslednji ad set iste vrste** koji je startovao (npr. za RS Conversion trenutno je to Relja_HUGO(Mkt:RS;Tg:Broad)). Novi ad set je njegova **kopija**, pa automatski nasleđuje sve što je tim već podesio i proverio:'));
c.push(bullet('targeting (publika, starost, lokacije, Advantage+ publika),'));
c.push(bullet('pixel i događaj optimizacije (kupovina, vrednost, Add to cart) ili katalog i product set za remarketing,'));
c.push(bullet('attribution (npr. 7 dana klik + 1 dan pregled),'));
c.push(bullet('placementi i DSA podaci (ko je oglašivač i ko plaća),'));
c.push(bullet('oglase iz šablona (najviše 3; F&F ad setovi skoro uvek imaju 1).'));
c.push(p('Šablone za svako tržište vidiš na stranici **Meta struktura**, u tabeli „Šabloni za builder“.'));

c.push(h2('4.3 Šta se menja na kopiji'));
c.push(table(['Šta', 'Pravilo', 'Primer (BF Conversion RS)'], [
  ['Ime', 'Akcija_GG(Mkt:XX;Tg:Broad|LP_Visitors), sa _ATC / _traffic / _awareness po tipu', 'Black_Friday_26(Mkt:RS;Tg:Broad)'],
  ['Datumi', 'Start prvog dana u 00:00, kraj poslednjeg dana u 23:59 (beogradsko vreme)', '26.11. 00:00 – 29.11. 23:59'],
  ['Budžet', 'Dnevni budžet ad seta = MPL ÷ broj dana', '2.050 € dnevno'],
  ['UTM', 'Uvek standard: utm_source=facebook, utm_medium=paid, utm_campaign={{campaign.name}}--{{adset.name}}, utm_content={{ad.name}}', 'GA4 vidi „ADV_Akcije_(…)--Black_Friday_26(…)“'],
  ['Kreativa', 'Slika ili video, tekst, naslov i link iz briefa akcije. Remarketing (DPA) ostaje katalog, bez izmene.', 'BF vizual, landing /black-friday'],
  ['Product set (samo Remarketing)', 'Svaka akcija ima svoj product set u katalogu; tim upisuje njegov ID', 'product set „Black Friday 26“'],
], [1900, 4538, 3200]));
c.push(note('Zašto je UTM važan: Brain povezuje GA4 kupovine sa MPL linijom preko imena „kampanja--ad set“. Ako UTM nije standardan, report za tu liniju pokazuje 0 kupovina iako ih ima. Na stranici Meta struktura postoji tabela „UTM problemi“ koja to već danas hvata (npr. HR Collection i utm_medium=cpc u RS Remarketingu).'));

c.push(h2('4.4 Koraci koje bi builder izvršio (Windsor akcije)'));
c.push(p('Za Conversion, Add to cart, Remarketing i Traffic, redom:'));
c.push(num('**duplicate_adset** – kopija šablona sa oglasima, status pauzirano.', 'num1'));
c.push(num('**update_adset** – novo ime, start i kraj; za Remarketing i product set akcije; za Add to cart (ako nema ATC šablona) optimizacija na Add to cart.', 'num1'));
c.push(num('**set_adset_budget** – dnevni budžet (u centima, npr. 205000 = 2.050 €).', 'num1'));
c.push(num('**update_ad_creative** – standardni UTM i nova kreativa iz briefa.', 'num1'));
c.push(p('Za Awareness:'));
c.push(num('**create_campaign** – nova kampanja Akcija_GG(Mkt:XX;Ct:Awareness;Ph:Tof), cilj Awareness, ukupni (lifetime) budžet = budžet linije, pauzirano.', 'num2'));
c.push(num('**duplicate_adset** – kopija poslednjeg awareness ad seta u novu kampanju.', 'num2'));
c.push(num('**update_adset** i **update_ad_creative** – ime, datumi, UTM, kreativa.', 'num2'));
c.push(p('Sve ove korake vidiš na stranici „Predlozi kampanja“ kad klikneš „▸ N koraka“ ispod predloga – sa tačnim vrednostima koje bi se poslale.'));

c.push(h1('5. Google builder'));
c.push(h2('5.1 Kako F&F radi na Google-u'));
c.push(table(['Tip', 'Gde ide akcija', 'Napomena'], [
  ['PMax', 'Nova **asset grupa** u PMax kampanji. RS: kratke akcije (do 7 dana) u „Short Sales (Mkt:RS;Ct:PMax)“, duže u „AOn (Mkt:RS;Ct:PMax)“. HR, ME, BA: nemaju Short Sales, sve ide u AOn PMax.', 'Budžet je na nivou kampanje i deli ga više asset grupa'],
  ['Demand Gen', 'Nova **ad grupa** u Short Sales ili AOn Demand Gen kampanji (isto pravilo kao PMax)', 'Publika kao u šablonu (Tg:Mix)'],
  ['YouTube', 'Nova **video kampanja** po uzoru na poslednju Video_reach kampanju (npr. BF26 Teaser)', 'Datumi i ukupni budžet iz MPL-a'],
], [1500, 5538, 2600]));
c.push(h2('5.2 Šablon, ime i budžet'));
c.push(bullet('**Šablon** = poslednja asset grupa (PMax) ili ad grupa (Demand Gen) u ciljnoj kampanji, po prvom danu trošenja.'));
c.push(bullet('**Ime**: PMax asset grupa „Black Friday 26“; Demand Gen ad grupa „Black_Friday_26(Tg:Mix)“; video kampanja „Black_Friday_26 (Mkt:RS;Ct:Video_reach;Ph:Tof)“.'));
c.push(bullet('**Budžet**: na Google-u budžet nije na asset grupi nego na kampanji. Za dane akcije budžet kampanje = dnevni budžet linije (plus ostale grupe koje su tada aktivne u istoj kampanji). Posle akcije asset grupa se pauzira.'));
c.push(h2('5.3 Koraci (Google Ads API)'));
c.push(num('PMax: **napravi asset grupu** (pauzirano, naslovi, opisi, slike, video i landing iz briefa, signal kao u šablonu) → **budžet kampanje** za dane akcije → **pauza asset grupe** posle kraja.', 'num3'));
c.push(num('Demand Gen: **napravi ad grupu** (pauzirano, publika kao šablon) → **oglas** iz briefa → **budžet kampanje** za dane akcije.', 'num3'));
c.push(num('YouTube: **napravi video kampanju** (pauzirano, datumi, ukupni budžet) → **video oglas** iz briefa.', 'num3'));
c.push(note('Google se ne radi preko Windsor-a: Windsor ne podržava retail PMax sa Merchant feed-om, Demand Gen ni upload slika – a to je većina F&F Google budžeta. Zato Google ide direktno preko Google Ads API-ja (developer token je odobren na Explorer nivou; čekaju se OAuth podaci u Supabase-u).'));

c.push(h1('6. Kako Brain zna da je nešto već napravljeno'));
c.push(p('Da ne bi predlagao ono što tim već ima, Brain pre svakog predloga traži u nalogu ad set (Meta) ili asset/ad grupu (Google) istog tipa koja ispunjava jedno od dva:'));
c.push(bullet('**Ime sadrži prvu reč akcije** (npr. „black“, „mss“, „singles“) i aktivna je tokom linije (počela najkasnije dan posle kraja linije i nije završila pre početka). Tako se prepozna i MSS_FW26 koji je krenuo 22.10, a važi za novembar.'));
c.push(bullet('**Počinje na isti dan kao linija** (± 2 dana) i završava se kad i linija – bez obzira na ime. Tako se prepozna npr. HR „Special_prices_26“ kao MSS PMax.'));
c.push(p('Ograničenje: Brain vidi samo ad setove i grupe koji su **već trošili**. Ad set koji je napravljen, a zakazan je za kasnije ili je pauziran, prikazaće se kao „za izradu“. Za to postoji dugme „Napravljeno ručno“.'));

c.push(h1('7. Stranice u Brain aplikaciji'));
c.push(h2('7.1 Predlozi kampanja'));
c.push(p('Meni levo → **Predlozi kampanja**. Gore biraš tržište (RS, HR, BA, ME, SI, AL) i mesec (tekući i sledeći). Predlozi su grupisani po akciji (Black Friday, Cyber Monday…), a za svaku liniju vidiš:'));
c.push(bullet('mrežu (Meta / Google), tip, datume, ukupni i dnevni budžet,'));
c.push(bullet('ciljnu kampanju, novo ime i šablon (sa datumima šablona),'));
c.push(bullet('napomene (npr. da treba product set, da je datum u MPL-u sumnjiv),'));
c.push(bullet('„▸ N koraka“ – tačne korake koje bi builder izvršio.'));
c.push(p('Status predloga:'));
c.push(table(['Status', 'Značenje'], [
  ['za izradu', 'Nema ga u nalogu; Brain predlaže kako da se napravi'],
  ['već postoji', 'Brain je našao ad set / grupu u nalogu (piše koju)'],
  ['prošlo', 'Linija je završena, a Brain je nije našao u nalogu'],
  ['ručno', 'Brain ne prepoznaje tip linije; pravi se ručno'],
  ['nema šablona / nema kampanje', 'Na tom tržištu nema ad seta ili kampanje po kojoj bi se kopiralo'],
  ['nalog nije povezan', 'Google nalog tržišta nije povezan sa Brain-om (SI, AL)'],
], [2600, 7038]));
c.push(p('Dugmad: **Odobri** (predlog je dobar), **Odbaci**, **Napravljeno ručno** (tim je već napravio), **Poništi odluku**. Danas dugmad samo beleže odluku – ništa se ne šalje.'));
c.push(h2('7.2 Meta struktura'));
c.push(p('Meni levo → **Meta struktura**. Snimak Meta naloga po tržištu: šabloni za builder, UTM problemi (poređani po potrošnji) i sve kampanje sa ad setovima, budžetima, datumima i statusom. Dugme „Osveži snimak“ ponovo čita nalog (samo čitanje).'));

c.push(h1('8. Bezbednost: šta builder nikad ne radi'));
c.push(bullet('**Ne pali** ništa – paljenje (enable) i boost post su zabranjeni u kodu. Pali samo čovek u Ads Manager-u / Google Ads-u.'));
c.push(bullet('Sve što napravi je **pauzirano**; to se proverava i u poslatim podacima i u odgovoru Windsor-a / Google-a.'));
c.push(bullet('**Bez odobrenja nema slanja**; svaki korak se upisuje (ko je odobrio, šta je poslato, šta je vraćeno, novi ID-jevi).'));
c.push(bullet('**Bez duplikata**: svaki korak ima svoj ključ (linija + korak); ponovni klik nastavlja tamo gde je stalo. Važno je jer Meta preko Windsor-a nema brisanje.'));
c.push(bullet('**Budžet ne može preći MPL** za tu liniju; promene budžeta se raspoređuju zbog Meta limita od 4 promene po ad setu na sat.'));

c.push(h1('9. Šta danas radi, a šta još ne'));
c.push(table(['Deo', 'Stanje'], [
  ['Predlozi za Meta i Google, svih 6 tržišta', 'Radi (stranica Predlozi kampanja)'],
  ['Meta struktura i UTM provera', 'Radi (stranica Meta struktura)'],
  ['Odluke tima (odobri / odbaci / ručno)', 'Radi; samo beleži'],
  ['Slanje na Meta (Windsor)', 'Ne radi: write akcije nisu uključene u Windsor-u (Team management) – uključuje vlasnik Windsor tima'],
  ['Slanje na Google (Google Ads API)', 'Ne radi: fale OAuth podaci i refresh token u Supabase secrets; developer token je na Explorer nivou (dovoljno za početak)'],
  ['Decembar', 'Čeka decembarski tab u MPL sheet-ovima; čim se doda, predlozi se prave sami'],
], [3800, 5838]));

c.push(h1('10. Šta treba da bi slanje proradilo'));
c.push(num('Odgovori PPC tima na pitanja iz plana (budžet dnevni ili ukupni, kreative po jeziku, product setovi, ko pali, standard imena).', 'num4'));
c.push(num('Meta: uključiti write akcije u Windsor-u; potvrditi DSA podatke (beneficiary / payor) po tržištu.', 'num4'));
c.push(num('Google: OAuth klijent i refresh token iz Google Cloud-a (projekat LoftBrain) upisati u Supabase secrets.', 'num4'));
c.push(num('Pilot: jedna akcija na jednom tržištu (npr. Conversion i Traffic), sve pauzirano; tim uporedi sa ručno napravljenim i upali ako je dobro.', 'num4'));
c.push(num('Posle pilota: provera dan posle starta (troši li, ima li GA4 sesija pod tačnim imenom, pacing prema MPL-u).', 'num4'));

c.push(h1('11. Primer kroz ceo tok: Black Friday, RS'));
c.push(p('MPL (novembar, RS) ima liniju **„Black Friday - Conversion“, Meta, 26.–29. 11., 8.200 €**. Brain radi ovo:'));
c.push(num('Ime akcije „Black Friday“, tip Conversion, 4 dana, dnevni budžet 2.050 €.', 'num5'));
c.push(num('Ciljna kampanja ADV_Akcije_(Mkt:RS;Ct:Conversions;Ph:Tof); šablon Relja_HUGO(Mkt:RS;Tg:Broad) (16.–22. 11.).', 'num5'));
c.push(num('Novo ime Black_Friday_26(Mkt:RS;Tg:Broad); start 26. 11. 00:00, kraj 29. 11. 23:59.', 'num5'));
c.push(num('Provera: u nalogu nema „black“ ad seta iste vrste koji radi 26.–29. 11. → status „za izradu“.', 'num5'));
c.push(num('Predlog na stranici sa 4 koraka (kopija, ime i datumi, budžet 205000 centi, UTM i kreativa).', 'num5'));
c.push(num('Tim klikne „Odobri“ (danas samo beleška). Kad se uključi slanje: Brain napravi pauziran ad set, upiše vezu sa MPL linijom (report radi od prvog dana), tim pregleda u Ads Manager-u i upali ga.', 'num5'));
c.push(p('Ista akcija na Google-u: „Black Friday - PMax“, 9.400 € za 4 dana → asset grupa „Black Friday 26“ u Short Sales (Mkt:RS;Ct:PMax), po uzoru na „Singles day 26“, budžet kampanje 2.350 € dnevno 26.–29. 11., pauza asset grupe posle 29. 11.'));

c.push(h1('12. Rečnik'));
c.push(table(['Pojam', 'Značenje'], [
  ['MPL', 'Mesečni media plan na Drive-u (linije sa budžetom i datumima)'],
  ['Flight / Always-on', 'Akcija sa datumima / stalna kampanja ceo mesec'],
  ['Ad set (Meta)', 'Nivo ispod kampanje: publika, budžet, datumi, optimizacija'],
  ['ABO / CBO', 'Budžet na ad setu / budžet na kampanji'],
  ['DPA, katalog, product set', 'Dinamički oglasi iz kataloga proizvoda; product set = koji proizvodi se prikazuju'],
  ['Asset grupa (Google PMax)', 'Skup naslova, slika, videa i landinga za jednu akciju unutar PMax kampanje'],
  ['Ad grupa (Demand Gen)', 'Publika i oglasi unutar Demand Gen kampanje'],
  ['Šablon', 'Postojeći ad set / grupa po čijem uzoru se pravi nova'],
  ['UTM', 'Oznake u linku po kojima GA4 zna iz koje kampanje i ad seta je došla poseta'],
  ['Windsor', 'Servis preko kog Brain čita (i kasnije piše) Meta podatke'],
], [2800, 6838]));

const doc = new Document({
  styles: {
    default: { document: { run: { font: FONT, size: 22 } } },
    paragraphStyles: [
      { id: 'Title', name: 'Title', basedOn: 'Normal', run: { font: FONT, size: 40, bold: true, color: '1F3864' }, paragraph: { spacing: { before: 0, after: 120 }, keepNext: true } },
      { id: 'Heading1', name: 'Heading 1', basedOn: 'Normal', next: 'Normal', quickFormat: true, run: { font: FONT, size: 30, bold: true, color: '1F3864' }, paragraph: { spacing: { before: 320, after: 140 }, keepNext: true, outlineLevel: 0 } },
      { id: 'Heading2', name: 'Heading 2', basedOn: 'Normal', next: 'Normal', quickFormat: true, run: { font: FONT, size: 25, bold: true, color: '333333' }, paragraph: { spacing: { before: 220, after: 100 }, keepNext: true, outlineLevel: 1 } },
    ],
  },
  numbering: { config: [
    { reference: 'bul', levels: [{ level: 0, format: LevelFormat.BULLET, text: '•', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 270 } } } }] },
    ...['num', 'num1', 'num2', 'num3', 'num4', 'num5'].map((r) => ({ reference: r, levels: [{ level: 0, format: LevelFormat.DECIMAL, text: '%1.', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 320 } } } }] })),
  ] },
  sections: [{
    properties: { page: { margin: { top: 1134, bottom: 1134, left: 1134, right: 1134 } } },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.RIGHT, children: [new TextRun({ text: 'Brain · Meta i Google builder · strana ', size: 16, color: '888888' }), new TextRun({ children: [PageNumber.CURRENT], size: 16, color: '888888' })] })] }) },
    children: c,
  }],
});
Packer.toBuffer(doc).then((b) => { fs.writeFileSync(process.argv[2], b); console.log('ok'); });
