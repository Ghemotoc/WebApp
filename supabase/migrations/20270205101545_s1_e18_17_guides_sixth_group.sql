/*
 * Migration: writing guides in the site's other languages (S1-E18-17; Robert, 23 Dec 2026,
 * 06:58 UTC: "Ideally, the guides should also be translated", and 24 Dec 2026, 13:03 UTC).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4). Adding the texts here puts them
 * on every database at once, and staff can still edit, unpublish or restore them.
 * What it does: publishes each translated guide from the day of the release. A guide has one row for
 * each language, so no table changes. A language without a guide keeps showing the English one.
 * The guides in this file, in nine languages: editing-your-own-draft,
 *   giving-and-getting-feedback,
 *   keeping-a-writing-habit,
 *   keeping-the-work-yours.
 * Two English sentences in keeping-a-writing-habit change too: one was hard to follow and one
 * named a settings page by an older name. That text waits for its own day, and the correction
 * waits with it.
 * A translation comes from the newest English text, which can start on a later day. The translated
 * page shows at once all the same (LANGUAGES and BUILD ORDER threads, 24 Dec 2026).
 * What stays: a translation that staff wrote or changed, and a guide that staff took down in English.
 * Running the file twice adds nothing the second time.
 * Who reads the result: published_guides(), website_content() and sitemap_guide_entries().
 */

/* ---------- The step every translation uses ---------- */

/*
 * pg_temp.publish_guide_translation: publishes one guide in one language from today, or
 * from the first day when the English guide and the guides it leads to ("related") are on the site.
 * A temporary function, gone at the end of this file.
 * Inputs: the guide's address, the language and the translated content.
 * The places that staff picked for the guide ("picks") come from the English guide.
 * Does nothing when the English guide was taken down, when staff worked on this translation, or when
 * the same text is there already.
 * Errors: raises check_violation when the content would not pass Publish in the editor.
 */
create function pg_temp.publish_guide_translation(guide_key text, guide_language text,
  guide_content jsonb)
returns void
language plpgsql
as $$
declare
  english_version public.cms_versions;
  new_version public.cms_versions;
  first_day date;
  content_problems text[];
begin
  -- Step 1: the English guide on show, or the first one still to come.
  select versions.* into english_version
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = guide_key
    and versions.language_code = 'en' and versions.market_code is null
    and versions.status = 'published'
  order by (versions.show_from <= public.romania_today()) desc,
    case when versions.show_from <= public.romania_today() then versions.show_from end desc,
    versions.show_from, versions.published_at desc
  limit 1;
  if not found or english_version.is_removal then
    return;
  end if;
  -- Step 2: stop when staff worked on this translation, or when the text is there already.
  if exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = 'guide' and versions.entry_key = guide_key
      and versions.language_code = guide_language
      and (versions.user_id is not null
           or versions.content -> 'steps' = guide_content -> 'steps')
  ) then
    return;
  end if;
  -- Step 3: the first day, today unless this guide or one it leads to is still to come in English.
  select greatest(public.romania_today(), english_version.show_from, max(related_first.first_day))
  into first_day
  from (
    select min(versions.show_from) as first_day
    from public.cms_versions as versions
    where versions.content_kind = 'guide' and versions.language_code = 'en'
      and versions.status = 'published' and not versions.is_removal
      and versions.entry_key in (select jsonb_array_elements_text(guide_content -> 'related'))
    group by versions.entry_key) as related_first;
  -- Step 4: publish it, with the English guide's picks.
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  values ('guide', guide_key, null, guide_language,
    guide_content || jsonb_build_object('picks',
      coalesce(english_version.content -> 'picks', '[]'::jsonb)),
    'published', first_day, clock_timestamp())
  returning * into new_version;
  -- Step 5: the same checks as the Publish button; a problem undoes the whole migration.
  content_problems := public.cms_content_problems(new_version);
  if cardinality(content_problems) > 0 then
    raise exception 'The guide % in % has problems: %', guide_key, guide_language, content_problems
      using errcode = 'check_violation';
  end if;
end;
$$;

/* ---------- Corrected English lines ---------- */

-- A new version of the newest English text, from the same day. The version before it stays in the
-- history. A text that staff changed keeps their words, and a second run finds nothing to correct.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select newest.content_kind, newest.entry_key, newest.market_code, newest.language_code,
  jsonb_set(jsonb_set(newest.content, '{steps,3,body}', to_jsonb(replace(
    newest.content #>> '{steps,3,body}',
    'you will think that you failed on the two days that made Thursday possible.',
    'you will think that you failed on exactly those two days, and without Wednesday there would have been no Thursday.'))), '{steps,6,body}', to_jsonb(replace(
    newest.content #>> '{steps,6,body}',
    'Go to Settings, then Reading, and look for "Writing days".',
    'Go to Settings, then Reading and look, and find "Writing days".'))),
  'published', greatest(newest.show_from, public.romania_today()), clock_timestamp()
from (
  select versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = 'keeping-a-writing-habit'
    and versions.language_code = 'en' and versions.market_code is null
    and versions.status = 'published'
  order by versions.show_from desc, versions.published_at desc
  limit 1
) as newest
where newest.user_id is null and not newest.is_removal
  and strpos(newest.content #>> '{steps,3,body}',
    'you will think that you failed on the two days that made Thursday possible.') > 0
  and strpos(newest.content #>> '{steps,6,body}',
    'Go to Settings, then Reading, and look for "Writing days".') > 0;

/* ---------- The translated guides ---------- */

-- ro: Cum îți corectezi propriul text, de la poveste la virgule
select pg_temp.publish_guide_translation('editing-your-own-draft', 'ro', $json${
 "title": "Cum îți corectezi propriul text, de la poveste la virgule",
 "summary": "Corectează în runde, întâi lucrurile mari, și uită-te cum un paragraf își pierde mai mult de jumătate din cuvinte.",
 "subtitle": "Ce schimbi întâi, ce lași la urmă și cum tai fără să-ți pierzi vocea, cu un paragraf corectat în mai multe runde.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Ca să-ți corectezi propriul text, mergi de la mare la mic. Uită-te întâi la poveste, apoi la scene, apoi la propoziții, și lasă virgulele la urmă. Asta se numește și revizuire. Dacă începi cu virgulele, o să lustruiești o pagină pe care după aceea o arunci.\n\nCorectatul pare partea severă, în care intră cineva cu un pix roșu și oprește muzica. Poate fi partea cea mai frumoasă. Greul, să faci ceva din nimic, a trecut. Acum te poți juca cu ce ai.\n\nTot aici se vede stilul tău. În prima ciornă sunt cuvintele tuturor. Ce păstrezi e al tău.",
 "steps": [
  {
   "heading": "Jane Austen a aruncat un final",
   "body": "În vara lui 1816, Jane Austen a terminat [*Persuasiune*](/s/persuasion-495qyb). Cei doi care trebuiau să se regăsească se regăsiseră, iar cartea era gata. Dar ea nu era mulțumită. Nepotul ei a scris mai târziu că „i se părea cuminte și plat și dorea să facă ceva mai bun”.\n\nS-a dus la culcare abătută. A doua zi dimineață s-a trezit cu idei noi, a scos capitolul și a scris alte două în locul lui. În cele noi, căpitanul Wentworth stă la un birou și o aude pe Anne vorbind despre iubire cu altcineva. Nu poate să spună nimic, așa că îi scrie cât timp ea e încă în încăpere.\n\n> Îmi străpungeți sufletul. Sunt pe jumătate chin, pe jumătate speranță.\n\nE una dintre cele mai iubite scrisori din toate romanele și nu era în prima versiune.\n\nE multă consolare aici. Până și ea a avut un capitol plat. Și-a dat seama fiindcă a fost sinceră cu ce simțea, cu mult înainte să știe cum să-l repare. Și a păstrat aproape toată cartea. A schimbat partea care o supăra."
  },
  {
   "heading": "Înainte să schimbi ceva",
   "body": "**Lasă textul să se odihnească.** O zi e bună pentru o poezie, o săptămână sau două pentru ceva lung. Vrei să uiți ce ai vrut să spui, ca să vezi ce ai scris.\n\n**Fă-l să arate altfel.** Printează-l, schimbă fontul sau citește-l pe telefon. Greșelile se ascund într-o pagină pe care o știi pe de rost.\n\n**Citește-l până la capăt fără să repari nimic.** Asta e partea grea. Ține un creion în mână și fă doar patru semne mici pe lângă text.\n\n- **!** aici merge ceva\n- **?** asta nu înțeleg\n- **z** aici m-am plictisit\n- **x** asta nu cred\n\nPune-l și pe primul. Mulți sar peste el și apoi taie din greșeală cel mai bun rând din pagină.\n\nCând ai terminat, scrie într-o propoziție despre ce e povestea acum. Poate nu e ce ți-ai propus. Corectează povestea pe care o ai."
  },
  {
   "heading": "Prima rundă, povestea: editarea de structură",
   "body": "Asta e runda mare și n-are nicio legătură cu propozițiile. La edituri se numește editare de structură.\n\nScrie câte un rând pentru fiecare scenă sau capitol, doar ce se întâmplă în el. Apoi citește lista și întreabă-te:\n\n- Ce s-a schimbat după fiecare? Dacă nimic, ar putea două dintre ele să devină una singură?\n- Unde alege ceva personajul principal? Sunt porțiuni lungi în care doar i se întâmplă lucruri?\n- E ceva ce cititorii ar trebui să afle mai devreme?\n- Ce scenă aștept cu nerăbdare? Există, sau doar am vorbit despre ea?\n\nPentru momentele care par prea ușoare există o întrebare mică și minunată. **Dacă cineva ar spune nu?** Ines îi cere tatălui ei cheia, iar el i-o dă. Dar dacă i-ar spune că ar vrea mai bine ca ea să sune la ușă?\n\nNu trebuie să răspunzi la toate deodată. Alege problema cea mai mare, lucrează la ea și uită-te iar pe listă. Cele mici dispar uneori de la sine."
  },
  {
   "heading": "A doua rundă: scenele",
   "body": "Acum ia scenele pe rând.\n\n**Poate să înceapă mai târziu?** Multe scene încep cu cineva care se trezește, călătorește sau salută. Pune degetul pe primul rând care ți-ar lipsi și încearcă să începi de acolo.\n\n**Poate să se termine mai devreme?** De multe ori scriem ultimul rând, cel bun, și apoi încă două ca să-l explicăm.\n\n**O vedem?** E în încăpere măcar un lucru pe care l-am putea atinge?\n\n**Cine privește?** Verifică dacă rămânem cu o singură persoană, în afară de cazul în care schimbi intenționat.\n\n**E asta scena care are nevoie de mai mult?** Corectatul nu înseamnă doar tăiat. Dacă cel mai mare moment din povestea ta are patru rânduri, iar drumul cu autobuzul până acolo are patruzeci, fă invers.\n\nÎncearcă. Poți oricând să te întorci, așa că nimic din ce faci în runda asta nu e periculos."
  },
  {
   "heading": "A treia rundă, propozițiile: editarea de stil",
   "body": "Asta se numește editare de stil, în engleză *line editing*. Iată un paragraf dintr-o primă ciornă. Ines are 14 ani și vine să vadă noua casă a tatălui ei.\n\n> Când Ines ajunse în sfârșit la noul apartament al tatălui ei, sună la ușă și așteptă ca el să vină și să deschidă ușa. După o clipă, el o deschise. Părea foarte obosit. Dădea impresia că este agitat și zâmbea cu un zâmbet care era într-adevăr destul de mare. „Bună, Ines”, îi spuse el ei. „Intră.” Ea intră și se uită în jur. Era un apartament foarte mic și erau încă o mulțime de cutii peste tot. Era acolo și o masă, iar pe masă văzu că el pusese două farfurii, două pahare și o lumânare care era deja aprinsă. Ea se simți tristă.\n\nIdeea e bună. În mijloc e o lumânare aprinsă, și noi aproape trecem pe lângă ea. Iată-l după o rundă.\n\n> Tatăl ei deschise ușa. Părea obosit și agitat, iar zâmbetul lui era prea mare. „Bună, Ines”, spuse el. „Intră.” Era un apartament mic și erau încă peste tot cutii. Pe masă pusese două farfurii, două pahare și o lumânare care era deja aprinsă. Ea se simți tristă.\n\nA dispărut ce puteam ghici: soneria, așteptarea, faptul că se uită în jur. Au dispărut și *foarte*, *într-adevăr* și *destul de*. Și după încă o rundă:\n\n> Tatăl ei deschise ușa, iar zâmbetul lui era prea mare. „Intră”, spuse el. Erau încă peste tot cutii. Pe masă pusese două farfurii, două pahare și o lumânare, deja aprinsă.\n\nAcum sunt 30 de cuvinte în loc de 104. *Ea se simți tristă* a dispărut, fiindcă simțim asta când ajungem la lumânare. A plecat și *obosit și agitat*, fiindcă ne-o spune deja zâmbetul.\n\nPoate îl vrei înapoi pe *obosit*. Atunci ia-l înapoi. La asta e bună runda: tu alegi, iar fiecare alegere seamănă un pic mai mult cu tine."
  },
  {
   "heading": "Cum tai fără să-ți pierzi vocea",
   "body": "Dacă ți-e greu să tai, fă-o în runde mici. Ia o pagină și scoate 20 de cuvinte. Apoi încă 20. Apoi vezi dacă mai găsești alte 20.\n\nPrima rundă e ușoară. În a doua începi să alegi. A treia doare, și acolo afli despre ce e pagina de fapt. Oprește-te când începe să sune a altcineva și pune la loc ultimul lucru.\n\nLocuri bune de căutat:\n\n- cuvinte care dau volumul mai tare, ca *foarte*, *chiar* și *deodată*\n- *văzu că*, *observă că*, *simți că*, când ai putea pur și simplu să arăți lucrul (se numesc cuvinte-filtru)\n- două adjective care fac aceeași treabă\n- un rând care repetă ce tocmai a spus cineva\n- primul paragraf\n\nNu e o lege. Unii scriitori scriu lung și întortocheat, și îi iubim pentru asta. Dacă o propoziție continuă pentru că te distrezi, și cititorul la fel, las-o în pace.\n\nÎn engleză se spune *kill your darlings*, „omoară-ți preferații”. Pare mai puțin crud dacă ții un fișier cu ce ai tăiat. N-o să-l folosești aproape niciodată, dar îți dă curaj."
  },
  {
   "heading": "Ultima rundă: cititul cu voce tare și corectura",
   "body": "Citește tot textul cu voce tare sau lasă telefonul să ți-l citească. Urechea corectează mai bine decât ochiul. Dacă rămâi fără aer, propoziția e lungă. Dacă te împiedici de două ori de o replică, nimeni n-ar spune-o.\n\nUrmează munca măruntă: gramatica, virgulele și numele scrise la fel de fiecare dată. Asta se numește redactare. Corectura e ultima privire, când cauți doar ce a scăpat. Un corector automat găsește multe, dar îi scapă lucruri ca *doar* în loc de *dar*.\n\nUn truc pentru ochi obosiți e să citești textul de la coadă la cap, de la ultima propoziție la prima. Povestea nu te mai ia cu ea și vezi cuvintele.\n\nFă o listă scurtă cu greșelile tale. Toată lumea are preferate. Unii schimbă mereu culoarea câinelui. La alții, cineva dă din cap pe fiecare pagină. Când le știi pe ale tale, le poți căuta în cinci minute."
  },
  {
   "heading": "De unde știi că ai terminat? Câte o întrebare pe rând",
   "body": "Ai terminat când începi să pui la loc virgulele pe care le-ai scos ieri. Atunci e timpul să lași pe cineva să citească.\n\nPână atunci, ia lucrurile pe rând. Corectăm în runde fiindcă nimeni nu poate căuta totul deodată. Dacă verifici în același timp firul poveștii, virgulele și culoarea câinelui, îți scapă toate trei.\n\nAșa că dă-i fiecărei runde o singură întrebare. *E clar cine vorbește? Schimbă ceva fiecare scenă? Am mai folosit cuvântul ăsta?* O rundă poate dura zece minute și știi când ai terminat-o.\n\nTe ajută să te poți întoarce. Pe {{productName}}, editorul păstrează 90 de zile versiunile mai vechi ale unui capitol. După o rundă, deschide „Istoric” și alege versiunea dinainte. Vezi ce ai adăugat și ce ai scos, iar cu „Restaurează această versiune” o poți avea înapoi.\n\nDacă scrii pe hârtie, folosește altă culoare la fiecare rundă. După trei culori vezi câtă gândire încape într-o singură pagină."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere să scurtezi un paragraf în două runde. Fă-l întâi pe al tău. Acesta avea 90 de cuvinte.\n\n> Ploua foarte tare în seara aceea, iar Bruna stătea în stația de autobuz, unde aștepta ultimul autobuz. Era un bătrân care stătea lângă ea pe bancă. Avea o cutie mare de tort pe genunchi și o ținea cu grijă cu amândouă mâinile lui. „Azi e ziua soției mele”, îi povesti el. Bruna îi zâmbi și spuse că e frumos. Apoi autobuzul veni în sfârșit, iar ea se ridică și urcă în el. Dar bătrânul nu se ridică. Rămase pur și simplu acolo, pe bancă, cu cutia de tort pe genunchi.\n\n**După prima rundă, 57 de cuvinte**\n\n> Ploua, iar Bruna aștepta ultimul autobuz. Un bătrân stătea lângă ea pe bancă. Avea o cutie de tort pe genunchi și o ținea cu amândouă mâinile. „Azi e ziua soției mele”, îi povesti el. Bruna spuse că e frumos. Apoi veni autobuzul, iar ea urcă. Bătrânul nu se ridică. Rămase acolo, pe bancă, cu cutia pe genunchi.\n\n**După a doua rundă, 36 de cuvinte**\n\n> Bruna aștepta ultimul autobuz. Bătrânul de lângă ea ținea o cutie de tort cu amândouă mâinile. „E ziua soției mele”, spuse el. Bruna spuse că e frumos. Autobuzul veni, iar ea urcă. Bătrânul rămase pe bancă.\n\n**Ce am pierdut?** Ploaia. Îmi plăcea, dar era doar vremea de afară.\n\n**Ce am găsit?** Că el nu așteptase niciodată vreun autobuz. În prima versiune, asta e ascuns sub *pur și simplu*, *acolo* și *pe genunchi*. Acum e ultimul lucru pe care îl auzim și vrem să știm unde duce tortul.\n\nA doua ta rundă se poate termina altundeva. Altcineva ar păstra ploaia și ar tăia răspunsul Brunei, și ar fi tot o versiune bună."
  }
 ],
 "example": {
  "title": "Persuasiune",
  "author": "Jane Austen",
  "text": "Citește capitolul 23, unul dintre cele două pe care le-a scris în locul celui vechi. Observă cât de puțin se întâmplă: câțiva oameni sunt într-o încăpere, iar unul dintre ei scrie. Apoi întreabă-te ce îl face atât de palpitant. Toți ar putea auzi, nimeni n-are voie s-o spună, iar noi știm mai mult decât Anne până când deschide scrisoarea.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "Două runde",
  "text": "Ia un paragraf de vreo 100 de cuvinte, scris de tine acum cel puțin o săptămână. Întâi copiază-l, ca să fie cel vechi în siguranță.\n\n- Runda întâi: scoate cel puțin 20 de cuvinte care nu i-ar lipsi nimănui.\n- Runda a doua: scoate încă 20. Acum trebuie să alegi.\n\nCitește cele trei versiuni cu voce tare. Apoi răspunde la două întrebări, cu câte un rând: ce am pierdut și ce am găsit?\n\nDacă ai pierdut ceva la care ții, pune-l la loc. Poți face rundele și într-un capitol pe {{productName}} și le poți compara în istoric.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum îți corectezi textul: ghid pas cu pas",
  "description": "Corectează-ți textul în runde: povestea, scenele, propozițiile și la urmă corectura. Vezi un paragraf scurtat în două runde și încearcă și tu.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så redigerar du din egen text, från handling till komman
select pg_temp.publish_guide_translation('editing-your-own-draft', 'sv', $json${
 "title": "Så redigerar du din egen text, från handling till komman",
 "summary": "Redigera i omgångar, det stora först, och se ett stycke förlora mer än hälften av sina ord.",
 "subtitle": "Vad du ändrar först, vad du sparar till sist och hur du stryker utan att förlora din egen röst, med ett stycke som redigeras i omgångar.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "När du redigerar din egen text går du från stort till smått. Titta på handlingen först, sedan på scenerna, sedan på meningarna, och spara kommana till sist. Det kallas att redigera eller bearbeta sin text. Börjar du med kommana kommer du att putsa på en sida som du sedan slänger.\n\nRedigering låter som den stränga delen, där någon kommer in med en röd penna och stänger av musiken. Det kan vara den bästa delen. Det svåra, att göra något av ingenting, är klart. Nu får du leka med det som finns.\n\nDet är också här som din egen stil syns. I ditt första utkast finns allas ord. Det du behåller är ditt.",
 "steps": [
  {
   "heading": "Jane Austen slängde ett slut",
   "body": "Sommaren 1816 blev Jane Austen klar med [*Övertalning*](/s/persuasion-495qyb). De två som måste hitta varandra hade hittat varandra, och boken var färdig. Men hon var inte nöjd. Hennes brorson skrev senare att ”hon tyckte att det var tamt och platt och ville åstadkomma något bättre”.\n\nHon gick och lade sig nedstämd. Nästa morgon vaknade hon med nya idéer, tog fram kapitlet och skrev två andra i stället. I de nya sitter kapten Wentworth vid ett skrivbord och hör Anne prata om kärlek med någon annan. Han kan inte säga något, så han skriver till henne medan hon är kvar i rummet.\n\n> Ni genomborrar min själ. Jag är till hälften smärta, till hälften hopp.\n\nDet är ett av de mest älskade breven i någon roman, och det fanns inte i den första versionen.\n\nDet ligger mycket tröst i det. Till och med hon hade ett platt kapitel. Hon märkte det genom att vara ärlig om en känsla, långt innan hon visste hur det skulle lagas. Och hon behöll nästan hela boken. Hon ändrade den del som störde henne."
  },
  {
   "heading": "Innan du ändrar något",
   "body": "**Låt texten vila.** En dag är bra för en dikt, och en vecka eller två för något långt. Du vill glömma vad du menade, så att du kan se vad du skrev.\n\n**Få den att se annorlunda ut.** Skriv ut den, byt typsnitt eller läs den i mobilen. Fel gömmer sig på en sida som du kan utantill.\n\n**Läs den till slutet utan att laga något.** Det här är det svåra. Ha en penna i handen och gör bara fyra små märken bredvid texten.\n\n- **!** här är något som fungerar\n- **?** det här förstår jag inte\n- **z** här blev jag uttråkad\n- **x** det här tror jag inte på\n\nSätt ut det första märket också. Det är lätt att hoppa över, och då stryker man den bästa raden på sidan av misstag.\n\nNär du är klar, skriv ner i en mening vad berättelsen handlar om nu. Det kanske inte är det du hade planerat. Redigera den berättelse du har."
  },
  {
   "heading": "Första omgången, handlingen: strukturredigering",
   "body": "Det här är den stora omgången, och den har inget med meningar att göra. På förlag kallas den strukturredigering.\n\nSkriv en rad för varje scen eller kapitel, bara vad som händer i den. Läs sedan listan och fråga:\n\n- Vad är annorlunda efter var och en? Om inget är det, kan två av dem bli en?\n- Var väljer huvudpersonen något? Finns det långa partier där saker bara händer henne eller honom?\n- Finns det något som läsaren behöver veta tidigare?\n- Vilken scen ser jag fram emot? Finns den med, eller har jag bara pratat om den?\n\nDet finns en underbar liten fråga för de ögonblick som känns för lätta. **Tänk om någon sa nej?** Ines ber sin pappa om nyckeln, och han ger henne den. Tänk om han säger att han hellre vill att hon ringer på?\n\nDu behöver inte svara på allt på en gång. Välj det största problemet, arbeta med det och titta på listan igen. Mindre problem försvinner ibland av sig själva."
  },
  {
   "heading": "Andra omgången: scenerna",
   "body": "Ta nu scenerna en i taget.\n\n**Kan den börja senare?** Många scener börjar med att någon vaknar, reser eller säger hej. Sätt fingret på den första raden som du skulle sakna, och prova att börja där.\n\n**Kan den sluta tidigare?** Ofta skriver vi den bra sista raden och sedan två till som förklarar den.\n\n**Kan vi se den?** Finns det minst en sak i rummet som vi skulle kunna ta på?\n\n**Vem är det som ser?** Kontrollera att vi stannar hos en person, om du inte byter med flit.\n\n**Är det den här som behöver mer?** Att redigera är inte bara att stryka. Om berättelsens största ögonblick har fyra rader och bussresan dit har fyrtio, gör tvärtom.\n\nProva dig fram. Du kan alltid gå tillbaka, så inget du gör i den här omgången är farligt."
  },
  {
   "heading": "Tredje omgången, meningarna: språklig redigering",
   "body": "Det här kallas språklig redigering, på engelska *line editing*. Här är ett stycke ur ett första utkast. Ines är 14, och hon hälsar på i sin pappas nya hem.\n\n> När Ines äntligen kom fram till sin pappas nya lägenhet ringde hon på dörrklockan och väntade på att han skulle komma och öppna dörren. Efter en stund öppnade han den. Han såg väldigt trött ut. Han verkade vara nervös, och han log ett leende som verkligen var ganska stort. ”Hej, Ines”, sa han till henne. ”Kom in.” Hon gick in och såg sig omkring. Det var en väldigt liten lägenhet, och det stod fortfarande en massa kartonger överallt. Det fanns också ett bord, och på bordet såg hon att han hade ställt fram två tallrikar, två glas och ett ljus som redan var tänt. Hon kände sig ledsen.\n\nIdén är bra. Mitt i alltihop står ett tänt ljus, och vi går nästan förbi det. Så här ser det ut efter en omgång.\n\n> Hennes pappa öppnade dörren. Han såg trött och nervös ut, och hans leende var för stort. ”Hej, Ines”, sa han. ”Kom in.” Det var en liten lägenhet, och det stod fortfarande kartonger överallt. På bordet hade han ställt fram två tallrikar, två glas och ett ljus som redan var tänt. Hon kände sig ledsen.\n\nDet som försvann är det vi kunde gissa: dörrklockan, väntan, att hon såg sig omkring. *Väldigt*, *verkligen* och *ganska* försvann också. Och efter en omgång till:\n\n> Hennes pappa öppnade dörren, och hans leende var för stort. ”Kom in”, sa han. Det stod fortfarande kartonger överallt. På bordet hade han ställt fram två tallrikar, två glas och ett ljus, redan tänt.\n\nNu är det 34 ord i stället för 108. *Hon kände sig ledsen* är borta, för vi känner det när vi kommer till ljuset. *Trött och nervös* försvann också, för leendet säger det redan.\n\nDu kanske vill ha tillbaka *trött*. Ta tillbaka det då. Det är det här omgången är till för: det är du som väljer, och varje val låter lite mer som du."
  },
  {
   "heading": "Så stryker du utan att förlora din röst",
   "body": "Om du tycker att det är svårt att stryka, gör det i små omgångar. Ta en sida och ta bort 20 ord. Sedan 20 till. Se sedan om du hittar ytterligare 20.\n\nDen första omgången är lätt. I den andra börjar du välja. Den tredje gör ont, och det är där du får veta vad sidan egentligen handlar om. Sluta när det börjar låta som någon annan, och lägg tillbaka det sista.\n\nBra ställen att leta på:\n\n- ord som höjer volymen, som *väldigt*, *verkligen* och *plötsligt*\n- *hon såg att*, *han märkte att*, *hon kände att*, när du bara kunde visa saken (de kallas filterord)\n- två adjektiv som gör samma jobb\n- en rad som upprepar det som någon just har sagt\n- det första stycket\n\nDet är ingen lag. En del författare skriver långt och slingrande, och vi älskar dem för det. Om en mening fortsätter för att du har roligt och läsaren också har det, låt den vara.\n\nBland författare heter det *kill your darlings*, döda dina älsklingar. Det känns mindre grymt om du har ett dokument för det du stryker. Du kommer nästan aldrig att använda det, men det gör dig modigare."
  },
  {
   "heading": "Sista omgången: läs högt och läs korrektur",
   "body": "Läs hela texten högt, eller låt mobilen läsa den för dig. Ditt öra är en bättre redaktör än ditt öga. Om du tappar andan är meningen lång. Om du snubblar två gånger på samma replik skulle ingen säga den.\n\nDärefter kommer det lilla arbetet: grammatik, komman och namn som stavas likadant varje gång. Det kallas språkgranskning. Korrekturläsning är den allra sista titten, när du bara letar efter det som slank igenom. En stavningskontroll hittar mycket, men den missar saker som *men* i stället för *med*.\n\nEtt knep för trötta ögon är att läsa texten baklänges, från sista meningen till första. Då bär berättelsen inte längre iväg med dig, och du ser orden.\n\nGör en kort lista över dina egna fel. Alla har favoriter. En byter alltid färg på hunden. En annan har folk som nickar på varje sida. När du känner till dina kan du leta efter dem på fem minuter."
  },
  {
   "heading": "Hur vet du när du är klar? En fråga i taget",
   "body": "Du är klar när du börjar sätta tillbaka komman som du tog bort i går. Då är det dags att låta någon läsa.\n\nTa en sak i taget fram till dess. Man redigerar i omgångar för att ingen kan leta efter allt på en gång. Om du kollar handlingen, kommana och hundens färg samtidigt missar du alla tre.\n\nGe alltså varje omgång en enda fråga. *Är det tydligt vem som talar? Förändrar varje scen något? Har jag redan använt det ordet?* Du kan göra en omgång på tio minuter, och du vet när den är klar.\n\nDet hjälper om du kan gå tillbaka. På {{productName}} sparar redigeraren tidigare versioner av ett kapitel i 90 dagar. Öppna ”Historik” efter en omgång och välj versionen från före den. Du ser vad du har lagt till och vad du har tagit bort, och med ”Återställ den här versionen” får du tillbaka den.\n\nSkriver du på papper, använd en ny färg för varje omgång. Efter tre färger ser du hur mycket tanke som ryms på en enda sida."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför ber dig att korta ett stycke i två omgångar. Gör ditt eget först. Det här hade 95 ord.\n\n> Det regnade väldigt mycket den kvällen, och Bruna satt på busshållplatsen, där hon väntade på sista bussen. Det satt en gammal man bredvid henne på bänken. Han hade en stor tårtkartong i knät, och han höll försiktigt i den med båda sina händer. ”Det är min frus födelsedag i dag”, berättade han för henne. Bruna log mot honom och sa att det var trevligt. Sedan kom bussen till slut, och hon reste sig och klev på den. Men den gamle mannen reste sig inte. Han satt bara kvar där på bänken med tårtkartongen i knät.\n\n**Efter första omgången, 68 ord**\n\n> Det regnade, och Bruna väntade på sista bussen. En gammal man satt bredvid henne på bänken. Han hade en tårtkartong i knät, och han höll i den med båda händerna. ”Det är min frus födelsedag i dag”, berättade han för henne. Bruna sa att det var trevligt. Sedan kom bussen, och hon klev på. Den gamle mannen reste sig inte. Han satt kvar där med kartongen i knät.\n\n**Efter andra omgången, 42 ord**\n\n> Bruna väntade på sista bussen. Den gamle mannen bredvid henne höll en tårtkartong med båda händerna. ”Det är min frus födelsedag”, sa han. Bruna sa att det var trevligt. Bussen kom, och hon klev på. Den gamle mannen satt kvar på bänken.\n\n**Vad förlorade jag?** Regnet. Jag tyckte om det, men det var bara väder.\n\n**Vad hittade jag?** Att han aldrig hade väntat på någon buss. I den första versionen är det gömt under *bara* och *där* och *i knät*. Nu är det det sista vi hör, och vi vill veta vart han ska med tårtan.\n\nDin andra omgång kanske slutar någon annanstans. Någon annan skulle behålla regnet och stryka Brunas svar, och det skulle också bli en bra version."
  }
 ],
 "example": {
  "title": "Övertalning",
  "author": "Jane Austen",
  "text": "Läs kapitel 23, ett av de två som hon skrev i stället för det gamla. Lägg märke till hur lite som händer: några människor är i ett rum, och en av dem skriver. Fråga dig sedan vad som gör det spännande. Alla skulle kunna höra, ingen får säga det, och vi vet mer än Anne ända tills hon öppnar brevet.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "Två omgångar",
  "text": "Ta ett stycke på ungefär 100 ord som du skrev för minst en vecka sedan. Kopiera det först, så att det gamla är i säkerhet.\n\n- Omgång ett: ta bort minst 20 ord som ingen skulle sakna.\n- Omgång två: ta bort 20 till. Nu måste du välja.\n\nLäs de tre versionerna högt. Svara sedan på två frågor med en rad var: vad förlorade jag, och vad hittade jag?\n\nOm du förlorade något du älskar, lägg tillbaka det. Du kan också göra omgångarna i ett kapitel på {{productName}} och jämföra dem i historiken.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Så redigerar du din egen text: en guide steg för steg",
  "description": "Redigera din egen text i omgångar: handling, scener, meningar och sist korrektur. Se ett stycke kortas i två omgångar och prova själv.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik redigerer du din egen tekst, fra handling til komma
select pg_temp.publish_guide_translation('editing-your-own-draft', 'nb', $json${
 "title": "Slik redigerer du din egen tekst, fra handling til komma",
 "summary": "Rediger i runder, det store først, og se et avsnitt miste mer enn halvparten av ordene.",
 "subtitle": "Hva du endrer først, hva du sparer til slutt, og hvordan du stryker uten å miste din egen stemme, med ett avsnitt som redigeres i runder.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Når du redigerer din egen tekst, går du fra stort til smått. Se på handlingen først, så på scenene, så på setningene, og la kommaene vente til slutt. Det kalles også å bearbeide teksten sin. Hvis du begynner med kommaene, kommer du til å pusse på en side du senere kaster.\n\nRedigering høres ut som den strenge delen, der noen kommer inn med en rød penn og skrur av musikken. Det kan være den beste delen. Det vanskelige, å lage noe av ingenting, er gjort. Nå kan du leke med det som er der.\n\nDet er også her din egen stil viser seg. I førsteutkastet ditt står alles ord. Det du beholder, er ditt.",
 "steps": [
  {
   "heading": "Jane Austen kastet en slutt",
   "body": "Sommeren 1816 ble Jane Austen ferdig med [*Overtalelse*](/s/persuasion-495qyb). De to som måtte finne hverandre, hadde funnet hverandre, og boka var ferdig. Men hun var ikke fornøyd. Nevøen hennes skrev senere at «hun syntes det var tamt og flatt og ønsket å få til noe bedre».\n\nHun gikk nedstemt til sengs. Neste morgen våknet hun med nye ideer, tok fram kapittelet og skrev to andre i stedet. I de nye sitter kaptein Wentworth ved et skrivebord og hører Anne snakke om kjærlighet med en annen. Han kan ikke si noe, så han skriver til henne mens hun fortsatt er i rommet.\n\n> De gjennomborer min sjel. Jeg er halvt smerte, halvt håp.\n\nDet er et av de mest elskede brevene i noen roman, og det var ikke med i den første versjonen.\n\nDet ligger mye trøst i det. Til og med hun hadde et flatt kapittel. Hun merket det ved å være ærlig om en følelse, lenge før hun visste hvordan det kunne rettes opp. Og hun beholdt nesten hele boka. Hun endret den delen som plaget henne."
  },
  {
   "heading": "Før du endrer noe",
   "body": "**La teksten hvile.** En dag er bra for et dikt, og en uke eller to for noe langt. Du vil glemme hva du mente, så du kan se hva du skrev.\n\n**Få den til å se annerledes ut.** Skriv den ut, bytt skrifttype eller les den på mobilen. Feil gjemmer seg på en side du kan utenat.\n\n**Les den til slutten uten å rette noe.** Dette er det vanskelige. Ha en blyant i hånda, og lag bare fire små merker ved siden av teksten.\n\n- **!** her er det noe som fungerer\n- **?** dette forstår jeg ikke\n- **z** her kjedet jeg meg\n- **x** dette tror jeg ikke på\n\nSett det første merket også. Det er lett å hoppe over, og da stryker man den beste linja på siden ved en feil.\n\nNår du er ferdig, så skriv ned i én setning hva fortellingen handler om nå. Kanskje er det ikke det du hadde planlagt. Rediger den fortellingen du har."
  },
  {
   "heading": "Første runde, handlingen: strukturredigering",
   "body": "Dette er den store runden, og den har ingenting med setninger å gjøre. I forlag kalles den strukturredigering.\n\nSkriv én linje for hver scene eller hvert kapittel, bare hva som skjer der. Les så lista og spør:\n\n- Hva er annerledes etter hver av dem? Hvis ingenting er det, kan to av dem bli til én?\n- Hvor velger hovedpersonen noe? Er det lange strekk der ting bare skjer med hovedpersonen?\n- Er det noe leserne trenger å vite tidligere?\n- Hvilken scene gleder jeg meg til? Er den med, eller har jeg bare snakket om den?\n\nDet finnes et herlig lite spørsmål for de øyeblikkene som kjennes for lette. **Hva om noen sa nei?** Ines ber faren sin om nøkkelen, og han gir henne den. Hva om han sier at han heller vil at hun skal ringe på?\n\nDu trenger ikke å svare på alt på én gang. Velg det største problemet, arbeid med det, og se på lista igjen. Mindre problemer forsvinner noen ganger av seg selv."
  },
  {
   "heading": "Andre runde: scenene",
   "body": "Ta nå scenene én om gangen.\n\n**Kan den begynne senere?** Mange scener begynner med at noen våkner, reiser eller sier hei. Sett fingeren på den første linja du ville savnet, og prøv å begynne der.\n\n**Kan den slutte tidligere?** Ofte skriver vi den gode siste linja og så to til for å forklare den.\n\n**Kan vi se den?** Er det minst én ting i rommet som vi kunne tatt på?\n\n**Hvem er det som ser?** Sjekk at vi blir hos én person, med mindre du bytter med vilje.\n\n**Er det denne som trenger mer?** Å redigere er ikke bare å stryke. Hvis det største øyeblikket i fortellingen har fire linjer og bussturen dit har førti, så gjør det motsatt.\n\nPrøv deg fram. Du kan alltid gå tilbake, så ingenting du gjør i denne runden, er farlig."
  },
  {
   "heading": "Tredje runde, setningene: språklig redigering",
   "body": "Dette kalles språklig redigering, på engelsk *line editing*. Her er et avsnitt fra et førsteutkast. Ines er 14, og hun er på besøk i det nye hjemmet til faren sin.\n\n> Da Ines endelig kom fram til den nye leiligheten til faren sin, ringte hun på dørklokka og ventet på at han skulle komme og åpne døra. Etter en stund åpnet han den. Han så veldig trøtt ut. Han virket som om han var nervøs, og han smilte et smil som virkelig var ganske stort. «Hei, Ines», sa han til henne. «Kom inn.» Hun gikk inn og så seg rundt. Det var en veldig liten leilighet, og det sto fortsatt en masse esker overalt. Det var også et bord der, og på bordet så hun at han hadde satt fram to tallerkener, to glass og et stearinlys som allerede var tent. Hun følte seg trist.\n\nIdeen er god. Midt i alt sammen står det et tent lys, og vi går nesten forbi det. Slik er det etter én runde.\n\n> Faren hennes åpnet døra. Han så trøtt og nervøs ut, og smilet hans var for stort. «Hei, Ines», sa han. «Kom inn.» Det var en liten leilighet, og det sto fortsatt esker overalt. På bordet hadde han satt fram to tallerkener, to glass og et stearinlys som allerede var tent. Hun følte seg trist.\n\nDet som forsvant, er det vi kunne gjette: dørklokka, ventingen, at hun så seg rundt. *Veldig*, *virkelig* og *ganske* forsvant også. Og etter enda en runde:\n\n> Faren hennes åpnet døra, og smilet hans var for stort. «Kom inn», sa han. Det sto fortsatt esker overalt. På bordet hadde han satt fram to tallerkener, to glass og et stearinlys, allerede tent.\n\nNå er det 34 ord i stedet for 114. *Hun følte seg trist* er borte, for vi føler det når vi kommer til lyset. *Trøtt og nervøs* forsvant også, for smilet sier det allerede.\n\nKanskje vil du ha tilbake *trøtt*. Så ta det tilbake. Det er dette runden er til for: Det er du som velger, og hvert valg høres litt mer ut som deg."
  },
  {
   "heading": "Slik stryker du uten å miste stemmen din",
   "body": "Hvis du synes det er vanskelig å stryke, så gjør det i små runder. Ta en side og fjern 20 ord. Så 20 til. Se så om du finner enda 20.\n\nDen første runden er lett. I den andre begynner du å velge. Den tredje gjør vondt, og det er der du finner ut hva siden egentlig handler om. Stopp når det begynner å høres ut som noen andre, og legg tilbake det siste.\n\nGode steder å lete:\n\n- ord som skrur opp volumet, som *veldig*, *virkelig* og *plutselig*\n- *hun så at*, *han merket at*, *hun følte at*, når du bare kunne vist det (de kalles filterord)\n- to adjektiver som gjør samme jobben\n- en linje som gjentar det noen nettopp har sagt\n- det første avsnittet\n\nDet er ingen lov. Noen forfattere skriver langt og slyngete, og vi elsker dem for det. Hvis en setning fortsetter fordi du koser deg, og leseren også gjør det, så la den være i fred.\n\nBlant forfattere heter det *kill your darlings*, drep yndlingene dine. Det kjennes mindre grusomt hvis du har et dokument for det du stryker. Du kommer nesten aldri til å bruke det, men det gjør deg modigere."
  },
  {
   "heading": "Siste runde: Les høyt og les korrektur",
   "body": "Les hele teksten høyt, eller la mobilen lese den for deg. Øret ditt er en bedre redaktør enn øyet. Hvis du går tom for pust, er setningen lang. Hvis du snubler to ganger i en replikk, ville ingen sagt den.\n\nEtterpå kommer det lille arbeidet: grammatikk, komma og navn som skrives likt hver gang. Det kalles språkvask. Korrekturlesing er den aller siste titten, når du bare leter etter det som slapp gjennom. En stavekontroll finner mye, men den overser ting som *men* i stedet for *med*.\n\nEt triks for trøtte øyne er å lese teksten baklengs, fra den siste setningen til den første. Da drar ikke fortellingen deg med lenger, og du ser ordene.\n\nLag en kort liste over dine egne feil. Alle har favoritter. Noen bytter alltid farge på hunden. Andre har folk som nikker på hver side. Når du kjenner dine, kan du lete etter dem på fem minutter."
  },
  {
   "heading": "Hvordan vet du når du er ferdig? Ett spørsmål om gangen",
   "body": "Du er ferdig når du begynner å sette tilbake komma som du tok bort i går. Da er det på tide å la noen lese.\n\nFram til da tar du én ting om gangen. Vi redigerer i runder fordi ingen kan lete etter alt på en gang. Hvis du sjekker handlingen, kommaene og fargen på hunden samtidig, overser du alle tre.\n\nSå gi hver runde ett spørsmål. *Er det tydelig hvem som snakker? Forandrer hver scene noe? Har jeg brukt det ordet allerede?* Du kan ta en runde på ti minutter, og du vet når den er ferdig.\n\nDet hjelper hvis du kan gå tilbake. På {{productName}} tar redigeringen vare på tidligere versjoner av et kapittel i 90 dager. Åpne «Historikk» etter en runde, og velg versjonen fra før den. Du ser hva du la til og hva du tok bort, og med «Gjenopprett denne versjonen» kan du få den tilbake.\n\nSkriver du på papir, så bruk en ny farge for hver runde. Etter tre farger ser du hvor mye tenking det er på én side."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber deg om å korte ned et avsnitt i to runder. Gjør ditt eget først. Dette hadde 96 ord.\n\n> Det regnet veldig kraftig den kvelden, og Bruna satt på bussholdeplassen, der hun ventet på den siste bussen. Det satt en gammel mann ved siden av henne på benken. Han hadde en stor kakeeske på fanget, og han holdt den forsiktig med begge hendene sine. «Det er bursdagen til kona mi i dag», fortalte han henne. Bruna smilte til ham og sa at det var hyggelig. Så kom bussen til slutt, og hun reiste seg og gikk på den. Men den gamle mannen reiste seg ikke. Han bare satt der på benken med kakeesken på fanget.\n\n**Etter første runde, 69 ord**\n\n> Det regnet, og Bruna ventet på den siste bussen. En gammel mann satt ved siden av henne på benken. Han hadde en kakeeske på fanget, og han holdt den med begge hendene. «Det er bursdagen til kona mi i dag», fortalte han henne. Bruna sa at det var hyggelig. Så kom bussen, og hun gikk på. Den gamle mannen reiste seg ikke. Han satt der med esken på fanget.\n\n**Etter andre runde, 46 ord**\n\n> Bruna ventet på den siste bussen. Den gamle mannen ved siden av henne holdt en kakeeske med begge hendene. «Det er bursdagen til kona mi», sa han. Bruna sa at det var hyggelig. Bussen kom, og hun gikk på. Den gamle mannen ble sittende på benken.\n\n**Hva mistet jeg?** Regnet. Jeg likte det, men det var bare vær.\n\n**Hva fant jeg?** At han aldri hadde ventet på noen buss. I den første versjonen er det gjemt under *bare* og *der* og *på fanget*. Nå er det det siste vi hører, og vi vil vite hvor han skal med kaka.\n\nKanskje ender den andre runden din et annet sted. En annen ville beholdt regnet og strøket svaret til Bruna, og det ville også blitt en god versjon."
  }
 ],
 "example": {
  "title": "Overtalelse",
  "author": "Jane Austen",
  "text": "Les kapittel 23, ett av de to hun skrev i stedet for det gamle. Legg merke til hvor lite som skjer: Noen mennesker er i et rom, og en av dem skriver. Spør deg så hva som gjør det spennende. Alle kunne høre det, ingen får si det, og vi vet mer enn Anne helt til hun åpner brevet.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "To runder",
  "text": "Ta et avsnitt på rundt 100 ord som du skrev for minst en uke siden. Kopier det først, så det gamle er trygt.\n\n- Runde én: Fjern minst 20 ord som ingen ville savnet.\n- Runde to: Fjern 20 til. Nå må du velge.\n\nLes de tre versjonene høyt. Svar så på to spørsmål med én linje hver: Hva mistet jeg, og hva fant jeg?\n\nHvis du mistet noe du er glad i, så legg det tilbake. Du kan også ta rundene i et kapittel på {{productName}} og sammenligne dem i historikken.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Slik redigerer du din egen tekst: en guide steg for steg",
  "description": "Rediger din egen tekst i runder: handling, scener, setninger og til slutt korrektur. Se et avsnitt bli kortet ned i to runder, og prøv selv.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan redigerer du din egen tekst, fra handling til kommaer
select pg_temp.publish_guide_translation('editing-your-own-draft', 'da', $json${
 "title": "Sådan redigerer du din egen tekst, fra handling til kommaer",
 "summary": "Rediger i runder, det store først, og se et afsnit miste mere end halvdelen af sine ord.",
 "subtitle": "Hvad du ændrer først, hvad du gemmer til sidst, og hvordan du stryger uden at miste din egen stemme, med ét afsnit, der bliver redigeret i runder.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Når du redigerer din egen tekst, går du fra stort til småt. Se på handlingen først, så på scenerne, så på sætningerne, og gem kommaerne til sidst. Det kaldes også at bearbejde sin tekst. Hvis du begynder med kommaerne, kommer du til at pudse på en side, som du senere smider ud.\n\nRedigering lyder som den strenge del, hvor nogen kommer ind med en rød pen og slukker for musikken. Det kan være den bedste del. Det svære, at lave noget ud af ingenting, er gjort. Nu kan du lege med det, der er.\n\nDet er også her, din egen stil viser sig. I din første kladde er der alles ord. Det, du beholder, er dit.",
 "steps": [
  {
   "heading": "Jane Austen smed en slutning ud",
   "body": "I sommeren 1816 blev Jane Austen færdig med [*Overtalelse*](/s/persuasion-495qyb). De to, der skulle finde hinanden, havde fundet hinanden, og bogen var færdig. Men hun var ikke tilfreds. Hendes nevø skrev senere, at »hun syntes, den var tam og flad, og ønskede at skabe noget bedre«.\n\nHun gik nedtrykt i seng. Næste morgen vågnede hun med nye idéer, tog kapitlet frem og skrev to andre i stedet. I de nye sidder kaptajn Wentworth ved et skrivebord og hører Anne tale om kærlighed med en anden. Han kan ikke sige noget, så han skriver til hende, mens hun stadig er i rummet.\n\n> De gennemborer min sjæl. Jeg er halvt smerte, halvt håb.\n\nDet er et af de mest elskede breve i nogen roman, og det var ikke med i den første version.\n\nDer er meget trøst i det. Selv hun havde et fladt kapitel. Hun opdagede det ved at være ærlig om en følelse, længe før hun vidste, hvordan det kunne rettes. Og hun beholdt næsten hele bogen. Hun ændrede den del, der generede hende."
  },
  {
   "heading": "Før du ændrer noget",
   "body": "**Lad teksten hvile.** En dag er godt til et digt, og en uge eller to til noget langt. Du vil gerne glemme, hvad du mente, så du kan se, hvad du skrev.\n\n**Få den til at se anderledes ud.** Print den, skift skrifttype, eller læs den på mobilen. Fejl gemmer sig på en side, som du kan udenad.\n\n**Læs den til ende uden at rette noget.** Det er det svære. Hav en blyant i hånden, og sæt kun fire små mærker ved siden af teksten.\n\n- **!** her er noget, der virker\n- **?** det her forstår jeg ikke\n- **z** her kedede jeg mig\n- **x** det her tror jeg ikke på\n\nSæt også det første mærke. Det er let at springe over, og så stryger man den bedste linje på siden ved en fejl.\n\nNår du er færdig, så skriv i én sætning, hvad fortællingen handler om nu. Måske er det ikke det, du havde planlagt. Rediger den fortælling, du har."
  },
  {
   "heading": "Første runde, handlingen: strukturredigering",
   "body": "Det her er den store runde, og den har ikke noget med sætninger at gøre. På forlag kaldes den strukturredigering.\n\nSkriv én linje for hver scene eller hvert kapitel, kun hvad der sker i det. Læs så listen, og spørg:\n\n- Hvad er anderledes efter hver af dem? Hvis intet er det, kan to af dem så blive til én?\n- Hvor vælger hovedpersonen noget? Er der lange stykker, hvor tingene bare sker for hovedpersonen?\n- Er der noget, læserne har brug for at vide tidligere?\n- Hvilken scene glæder jeg mig til? Er den der, eller har jeg kun talt om den?\n\nDer er et dejligt lille spørgsmål til de øjeblikke, der føles for lette. **Hvad nu, hvis nogen sagde nej?** Ines beder sin far om nøglen, og han giver hende den. Hvad nu, hvis han siger, at han hellere vil have, at hun ringer på?\n\nDu behøver ikke at svare på alt på én gang. Vælg det største problem, arbejd med det, og se på listen igen. Mindre problemer forsvinder nogle gange af sig selv."
  },
  {
   "heading": "Anden runde: scenerne",
   "body": "Tag nu scenerne én ad gangen.\n\n**Kan den begynde senere?** Mange scener begynder med, at nogen vågner, rejser eller siger hej. Sæt fingeren på den første linje, du ville savne, og prøv at begynde der.\n\n**Kan den slutte tidligere?** Tit skriver vi den gode sidste linje og så to mere for at forklare den.\n\n**Kan vi se den?** Er der mindst én ting i rummet, som vi kunne røre ved?\n\n**Hvem er det, der ser?** Tjek, at vi bliver hos én person, medmindre du skifter med vilje.\n\n**Er det den her, der har brug for mere?** At redigere er ikke kun at stryge. Hvis det største øjeblik i din fortælling har fire linjer, og busturen derhen har fyrre, så gør det omvendt.\n\nPrøv dig frem. Du kan altid gå tilbage, så intet af det, du gør i denne runde, er farligt."
  },
  {
   "heading": "Tredje runde, sætningerne: sproglig redigering",
   "body": "Det her kaldes sproglig redigering, på engelsk *line editing*. Her er et afsnit fra en første kladde. Ines er 14, og hun er på besøg i sin fars nye hjem.\n\n> Da Ines endelig kom frem til sin fars nye lejlighed, ringede hun på dørklokken og ventede på, at han skulle komme og åbne døren. Efter et øjeblik åbnede han den. Han så meget træt ud. Han virkede, som om han var nervøs, og han smilede et smil, der virkelig var ret stort. »Hej, Ines,« sagde han til hende. »Kom ind.« Hun gik ind og så sig omkring. Det var en meget lille lejlighed, og der stod stadig en masse flyttekasser overalt. Der var også et bord, og på bordet så hun, at han havde stillet to tallerkener, to glas og et stearinlys, som allerede var tændt. Hun følte sig trist.\n\nIdéen er god. Midt i det hele står der et tændt lys, og vi går næsten forbi det. Sådan er det efter én runde.\n\n> Hendes far åbnede døren. Han så træt og nervøs ud, og hans smil var for stort. »Hej, Ines,« sagde han. »Kom ind.« Det var en lille lejlighed, og der stod stadig flyttekasser overalt. På bordet havde han stillet to tallerkener, to glas og et stearinlys, som allerede var tændt. Hun følte sig trist.\n\nDet, der røg ud, er det, vi kunne gætte: dørklokken, ventetiden, at hun så sig omkring. *Meget*, *virkelig* og *ret* røg også. Og efter en runde mere:\n\n> Hendes far åbnede døren, og hans smil var for stort. »Kom ind,« sagde han. Der stod stadig flyttekasser overalt. På bordet havde han stillet to tallerkener, to glas og et stearinlys, allerede tændt.\n\nNu er det 33 ord i stedet for 110. *Hun følte sig trist* er væk, for vi føler det, når vi kommer til lyset. *Træt og nervøs* røg også, for smilet siger det allerede.\n\nMåske vil du have *træt* tilbage. Så tag det tilbage. Det er det, runden er til for: Det er dig, der vælger, og hvert valg lyder lidt mere som dig."
  },
  {
   "heading": "Sådan stryger du uden at miste din stemme",
   "body": "Hvis du synes, det er svært at stryge, så gør det i små runder. Tag en side, og fjern 20 ord. Så 20 mere. Se så, om du kan finde 20 til.\n\nDen første runde er let. I den anden begynder du at vælge. Den tredje gør ondt, og det er der, du finder ud af, hvad siden i virkeligheden handler om. Stop, når det begynder at lyde som en anden, og sæt det sidste tilbage.\n\nGode steder at lede:\n\n- ord, der skruer op for lyden, som *meget*, *virkelig* og *pludselig*\n- *hun så, at*, *han lagde mærke til, at*, *hun følte, at*, når du bare kunne vise det (de kaldes filterord)\n- to tillægsord, der gør det samme arbejde\n- en linje, der gentager det, nogen lige har sagt\n- det første afsnit\n\nDet er ikke en lov. Nogle forfattere skriver langt og snørklet, og vi elsker dem for det. Hvis en sætning fortsætter, fordi du morer dig, og læseren også gør det, så lad den være i fred.\n\nBlandt forfattere hedder det *kill your darlings*, dræb dine yndlinge. Det føles mindre grusomt, hvis du har et dokument til det, du stryger. Du kommer næsten aldrig til at bruge det, men det gør dig modigere."
  },
  {
   "heading": "Sidste runde: Læs højt, og læs korrektur",
   "body": "Læs hele teksten højt, eller lad mobilen læse den for dig. Dit øre er en bedre redaktør end dit øje. Hvis du løber tør for luft, er sætningen lang. Hvis du snubler to gange over en replik, ville ingen sige den.\n\nDerefter kommer det lille arbejde: grammatik, kommaer og navne, der staves ens hver gang. Det kaldes sproglig gennemgang. Korrekturlæsning er det allersidste blik, når du kun leder efter det, der slap igennem. En stavekontrol finder meget, men den overser ting som *men* i stedet for *med*.\n\nEt trick til trætte øjne er at læse teksten baglæns, fra den sidste sætning til den første. Så trækker fortællingen dig ikke længere med, og du ser ordene.\n\nLav en kort liste over dine egne fejl. Alle har favoritter. En skifter altid farve på hunden. En anden har folk, der nikker på hver side. Når du kender dine, kan du lede efter dem på fem minutter."
  },
  {
   "heading": "Hvordan ved du, hvornår du er færdig? Ét spørgsmål ad gangen",
   "body": "Du er færdig, når du begynder at sætte kommaer tilbage, som du fjernede i går. Så er det tid til at lade nogen læse den.\n\nIndtil da tager du én ting ad gangen. Man redigerer i runder, fordi ingen kan lede efter alt på én gang. Hvis du tjekker handlingen, kommaerne og hundens farve samtidig, overser du alle tre.\n\nSå giv hver runde ét spørgsmål. *Er det tydeligt, hvem der taler? Ændrer hver scene noget? Har jeg allerede brugt det ord?* Du kan tage en runde på ti minutter, og du ved, hvornår den er færdig.\n\nDet hjælper, hvis du kan gå tilbage. På {{productName}} gemmer editoren tidligere versioner af et kapitel i 90 dage. Åbn »Historik« efter en runde, og vælg versionen fra før den. Du kan se, hvad du har tilføjet, og hvad du har fjernet, og med »Gendan denne version« kan du få den tilbage.\n\nSkriver du på papir, så brug en ny farve til hver runde. Efter tre farver kan du se, hvor meget tankearbejde der er på én side."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder dig om at forkorte et afsnit i to runder. Lav dit eget først. Det her havde 96 ord.\n\n> Det regnede meget kraftigt den aften, og Bruna sad ved busstoppestedet, hvor hun ventede på den sidste bus. Der sad en gammel mand ved siden af hende på bænken. Han havde en stor kageæske på skødet, og han holdt forsigtigt om den med begge sine hænder. »Det er min kones fødselsdag i dag,« fortalte han hende. Bruna smilede til ham og sagde, at det var hyggeligt. Så kom bussen endelig, og hun rejste sig og steg på den. Men den gamle mand rejste sig ikke. Han blev bare siddende der på bænken med kageæsken på skødet.\n\n**Efter første runde, 70 ord**\n\n> Det regnede, og Bruna ventede på den sidste bus. En gammel mand sad ved siden af hende på bænken. Han havde en kageæske på skødet, og han holdt om den med begge hænder. »Det er min kones fødselsdag i dag,« fortalte han hende. Bruna sagde, at det var hyggeligt. Så kom bussen, og hun steg på. Den gamle mand rejste sig ikke. Han blev siddende der med æsken på skødet.\n\n**Efter anden runde, 45 ord**\n\n> Bruna ventede på den sidste bus. Den gamle mand ved siden af hende holdt en kageæske med begge hænder. »Det er min kones fødselsdag,« sagde han. Bruna sagde, at det var hyggeligt. Bussen kom, og hun steg på. Den gamle mand blev siddende på bænken.\n\n**Hvad mistede jeg?** Regnen. Jeg kunne godt lide den, men den var kun vejr.\n\n**Hvad fandt jeg?** At han aldrig havde ventet på nogen bus. I den første version er det gemt under *bare* og *der* og *på skødet*. Nu er det det sidste, vi hører, og vi vil vide, hvor han skal hen med kagen.\n\nMåske ender din anden runde et andet sted. En anden ville beholde regnen og stryge Brunas svar, og det ville også blive en god version."
  }
 ],
 "example": {
  "title": "Overtalelse",
  "author": "Jane Austen",
  "text": "Læs kapitel 23, et af de to, som hun skrev i stedet for det gamle. Læg mærke til, hvor lidt der sker: Nogle mennesker er i et rum, og en af dem skriver. Spørg så dig selv, hvad der gør det spændende. Alle kunne høre det, ingen må sige det, og vi ved mere end Anne, lige indtil hun åbner brevet.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "To runder",
  "text": "Tag et afsnit på cirka 100 ord, som du skrev for mindst en uge siden. Kopier det først, så det gamle er i sikkerhed.\n\n- Runde et: Fjern mindst 20 ord, som ingen ville savne.\n- Runde to: Fjern 20 mere. Nu er du nødt til at vælge.\n\nLæs de tre versioner højt. Svar så på to spørgsmål med en linje til hvert: Hvad mistede jeg, og hvad fandt jeg?\n\nHvis du mistede noget, du elsker, så sæt det tilbage. Du kan også tage runderne i et kapitel på {{productName}} og sammenligne dem i historikken.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Sådan redigerer du din egen tekst: en guide trin for trin",
  "description": "Rediger din egen tekst i runder: handling, scener, sætninger og til sidst korrektur. Se et afsnit blive forkortet i to runder, og prøv selv.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Den eigenen Text überarbeiten, von der Handlung bis zum Komma
select pg_temp.publish_guide_translation('editing-your-own-draft', 'de', $json${
 "title": "Den eigenen Text überarbeiten, von der Handlung bis zum Komma",
 "summary": "Überarbeite in Runden, das Große zuerst, und sieh zu, wie ein Absatz mehr als die Hälfte seiner Wörter verliert.",
 "subtitle": "Was du zuerst änderst, was du dir bis zum Schluss aufhebst und wie du kürzt, ohne deine Stimme zu verlieren, mit einem Absatz, der in Runden überarbeitet wird.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Wenn du deinen eigenen Text überarbeitest, geh vom Großen zum Kleinen. Sieh dir zuerst die Handlung an, dann die Szenen, dann die Sätze, und lass die Kommas für den Schluss. Manche nennen das auch Selbstlektorat. Fängst du mit den Kommas an, polierst du eine Seite, die du später wegwirfst.\n\nÜberarbeiten klingt nach dem strengen Teil, bei dem jemand mit einem Rotstift hereinkommt und die Musik ausmacht. Es kann der beste Teil sein. Das Schwere, aus nichts etwas zu machen, ist geschafft. Jetzt darfst du mit dem spielen, was da ist.\n\nHier zeigt sich auch dein eigener Stil. In deinem ersten Entwurf stehen die Wörter von allen. Was du behältst, ist deins.",
 "steps": [
  {
   "heading": "Jane Austen warf ein Ende weg",
   "body": "Im Sommer 1816 wurde Jane Austen mit [*Überredung*](/s/persuasion-495qyb) fertig. Die zwei, die sich finden mussten, hatten sich gefunden, und das Buch war zu Ende. Aber sie war nicht zufrieden. Ihr Neffe schrieb später, „sie fand es zahm und flach und wünschte sich, etwas Besseres zustande zu bringen“.\n\nSie ging niedergeschlagen ins Bett. Am nächsten Morgen wachte sie mit neuen Ideen auf, holte das Kapitel hervor und schrieb stattdessen zwei andere. In den neuen sitzt Kapitän Wentworth an einem Schreibtisch und hört, wie Anne mit jemand anderem über die Liebe spricht. Er kann nichts sagen, also schreibt er ihr, während sie noch im Zimmer ist.\n\n> Sie durchbohren meine Seele. Ich bin halb Qual, halb Hoffnung.\n\nEs ist einer der beliebtesten Briefe der Romanliteratur, und in der ersten Fassung gab es ihn nicht.\n\nDarin steckt viel Trost. Selbst sie hatte ein flaches Kapitel. Sie merkte es, weil sie bei einem Gefühl ehrlich war, lange bevor sie wusste, wie sie es reparieren sollte. Und sie behielt fast das ganze Buch. Sie änderte den Teil, der sie störte."
  },
  {
   "heading": "Bevor du etwas änderst",
   "body": "**Lass den Text liegen.** Ein Tag ist gut für ein Gedicht, eine Woche oder zwei für etwas Langes. Du willst vergessen, was du gemeint hast, damit du siehst, was du geschrieben hast.\n\n**Lass ihn anders aussehen.** Druck ihn aus, nimm eine andere Schrift oder lies ihn auf dem Handy. Fehler verstecken sich auf einer Seite, die du auswendig kennst.\n\n**Lies ihn bis zum Ende, ohne etwas zu reparieren.** Das ist das Schwere. Nimm einen Bleistift und setz nur vier kleine Zeichen neben den Text.\n\n- **!** hier klappt etwas\n- **?** das verstehe ich nicht\n- **z** hier war mir langweilig\n- **x** das glaube ich nicht\n\nSetz auch das erste Zeichen. Es wird oft vergessen, und dann streicht man aus Versehen die beste Zeile der Seite.\n\nWenn du fertig bist, schreib in einem Satz auf, worum es in der Geschichte jetzt geht. Vielleicht ist es nicht das, was du geplant hattest. Überarbeite die Geschichte, die du hast."
  },
  {
   "heading": "Erste Runde, die Handlung: das Strukturlektorat",
   "body": "Das ist die große Runde, und mit Sätzen hat sie nichts zu tun. In Verlagen heißt sie Strukturlektorat.\n\nSchreib eine Zeile für jede Szene oder jedes Kapitel, nur was darin passiert. Lies dann die Liste und frag:\n\n- Was ist nach jeder Szene anders? Wenn nichts anders ist, könnten zwei davon eine werden?\n- Wo entscheidet sich die Hauptfigur für etwas? Gibt es lange Strecken, in denen ihr nur Dinge zustoßen?\n- Gibt es etwas, das man beim Lesen früher wissen muss?\n- Auf welche Szene freue ich mich? Gibt es sie, oder habe ich nur von ihr erzählt?\n\nFür die Momente, die sich zu leicht anfühlen, gibt es eine wunderbare kleine Frage. **Und wenn jemand Nein sagt?** Ines bittet ihren Vater um den Schlüssel, und er gibt ihn ihr. Und wenn er sagt, dass sie lieber klingeln soll?\n\nDu musst nicht alles auf einmal beantworten. Such dir das größte Problem aus, arbeite daran und sieh dir die Liste noch einmal an. Kleinere verschwinden manchmal von allein."
  },
  {
   "heading": "Zweite Runde: die Szenen",
   "body": "Nimm dir jetzt eine Szene nach der anderen vor.\n\n**Kann sie später anfangen?** Viele Szenen beginnen damit, dass jemand aufwacht, unterwegs ist oder Hallo sagt. Leg den Finger auf die erste Zeile, die dir fehlen würde, und probier, dort anzufangen.\n\n**Kann sie früher aufhören?** Oft schreiben wir die gute letzte Zeile und dann noch zwei, die sie erklären.\n\n**Können wir sie sehen?** Gibt es im Raum mindestens eine Sache, die wir anfassen könnten?\n\n**Wer schaut?** Prüf, ob wir bei einer Person bleiben, es sei denn, du wechselst mit Absicht.\n\n**Ist das die Szene, die mehr braucht?** Überarbeiten heißt nicht nur kürzen. Wenn der größte Moment deiner Geschichte vier Zeilen hat und die Busfahrt dorthin vierzig, dreh es um.\n\nProbier herum. Du kannst immer zurück, also ist in dieser Runde nichts gefährlich."
  },
  {
   "heading": "Dritte Runde, die Sätze: das Stillektorat",
   "body": "Das heißt Stillektorat. Hier ist ein Absatz aus einem ersten Entwurf. Ines ist 14 und besucht das neue Zuhause ihres Vaters.\n\n> Als Ines endlich bei der neuen Wohnung ihres Vaters ankam, klingelte sie an der Tür und wartete darauf, dass er kommen und die Tür aufmachen würde. Nach einem Moment machte er sie auf. Er sah sehr müde aus. Er schien nervös zu sein, und er lächelte ein Lächeln, das wirklich ziemlich groß war. „Hallo, Ines“, sagte er zu ihr. „Komm rein.“ Sie ging hinein und sah sich um. Es war eine sehr kleine Wohnung, und es standen immer noch eine Menge Kartons überall. Es gab auch einen Tisch, und auf dem Tisch sah sie, dass er zwei Teller, zwei Gläser und eine Kerze hingestellt hatte, die schon brannte. Sie fühlte sich traurig.\n\nDie Idee ist gut. Mittendrin steht eine brennende Kerze, und wir laufen fast an ihr vorbei. So sieht es nach einer Runde aus.\n\n> Ihr Vater machte die Tür auf. Er sah müde und nervös aus, und sein Lächeln war zu groß. „Hallo, Ines“, sagte er. „Komm rein.“ Es war eine kleine Wohnung, und überall standen noch Kartons. Auf den Tisch hatte er zwei Teller, zwei Gläser und eine Kerze gestellt, die schon brannte. Sie fühlte sich traurig.\n\nWeg ist, was wir uns denken konnten: die Klingel, das Warten, dass sie sich umsah. Auch *sehr*, *wirklich* und *ziemlich* sind weg. Und nach einer weiteren Runde:\n\n> Ihr Vater machte die Tür auf, und sein Lächeln war zu groß. „Komm rein“, sagte er. Überall standen noch Kartons. Auf dem Tisch waren zwei Teller, zwei Gläser und eine Kerze, die schon brannte.\n\nJetzt sind es 34 Wörter statt 112. *Sie fühlte sich traurig* ist weg, weil wir es fühlen, wenn wir bei der Kerze ankommen. *Müde und nervös* ist auch weg, weil das Lächeln es schon sagt.\n\nVielleicht willst du *müde* zurückhaben. Dann hol es zurück. Genau dafür ist diese Runde da: Du entscheidest, und jede Entscheidung klingt ein bisschen mehr nach dir."
  },
  {
   "heading": "Kürzen, ohne deine Stimme zu verlieren",
   "body": "Wenn dir das Kürzen schwerfällt, mach es in kleinen Runden. Nimm eine Seite und streich 20 Wörter. Dann noch 20. Dann schau, ob du noch einmal 20 findest.\n\nDie erste Runde ist leicht. In der zweiten fängst du an auszuwählen. Die dritte tut weh, und da findest du heraus, worum es auf der Seite wirklich geht. Hör auf, wenn es nach jemand anderem klingt, und hol das Letzte zurück.\n\nGute Stellen zum Suchen:\n\n- Wörter, die lauter drehen, wie *sehr*, *wirklich* und *plötzlich*\n- *sie sah, dass*, *er merkte, dass*, *sie spürte, dass*, wo du die Sache einfach zeigen könntest (das sind Filterwörter)\n- zwei Adjektive, die dieselbe Arbeit machen\n- eine Zeile, die wiederholt, was gerade jemand gesagt hat\n- der erste Absatz\n\nDas ist kein Gesetz. Manche schreiben lang und verschlungen, und wir lieben sie dafür. Wenn ein Satz weitergeht, weil er dir Spaß macht und beim Lesen auch, lass ihn in Ruhe.\n\nAuf Englisch heißt das *Kill your darlings*, töte deine Lieblinge. Es fühlt sich weniger grausam an, wenn du alles, was du streichst, in einer Datei aufhebst. Du wirst sie kaum je brauchen, aber sie macht dich mutiger."
  },
  {
   "heading": "Letzte Runde: laut lesen und Korrektur lesen",
   "body": "Lies den ganzen Text laut, oder lass ihn dir vom Handy vorlesen. Dein Ohr ist strenger als dein Auge. Wenn dir die Luft ausgeht, ist der Satz lang. Wenn du zweimal über eine Dialogzeile stolperst, würde das niemand so sagen.\n\nDanach kommt die Kleinarbeit: Grammatik, Kommas und Namen, die jedes Mal gleich geschrieben sind. Das heißt Korrektorat. Das Korrekturlesen ist der allerletzte Blick, bei dem du nur noch suchst, was durchgerutscht ist. Eine Rechtschreibprüfung findet viel, aber sie übersieht Dinge wie *im* statt *in*.\n\nEin Trick für müde Augen: Lies den Text rückwärts, vom letzten Satz bis zum ersten. Dann reißt dich die Geschichte nicht mehr mit, und du siehst die Wörter.\n\nMach dir eine kurze Liste deiner eigenen Fehler. Jeder Mensch hat Lieblingsfehler. Bei den einen wechselt ständig der Hund die Farbe. Bei anderen nickt auf jeder Seite jemand. Wenn du deine kennst, hast du sie in fünf Minuten gefunden."
  },
  {
   "heading": "Woran merkst du, dass du fertig bist? Eine Frage nach der anderen",
   "body": "Du bist fertig, wenn du anfängst, Kommas wieder einzusetzen, die du gestern gestrichen hast. Dann ist es Zeit, dass jemand den Text liest.\n\nBis dahin nimm dir eins nach dem anderen vor. Man überarbeitet in Runden, weil niemand auf alles zugleich achten kann. Wenn du Handlung, Kommas und die Farbe des Hundes auf einmal prüfst, übersiehst du alle drei.\n\nGib also jeder Runde eine Frage. *Ist klar, wer spricht? Verändert jede Szene etwas? Habe ich dieses Wort schon benutzt?* Eine Runde schaffst du in zehn Minuten, und du weißt, wann du mit ihr fertig bist.\n\nEs hilft, wenn du zurückkannst. Auf {{productName}} hebt der Editor frühere Versionen eines Kapitels 90 Tage lang auf. Öffne nach einer Runde „Verlauf“ und wähl die Version von davor. Du siehst, was dazugekommen und was weggefallen ist, und mit „Diese Version wiederherstellen“ bekommst du sie zurück.\n\nWenn du auf Papier schreibst, nimm für jede Runde eine andere Farbe. Nach drei Farben siehst du, wie viel Nachdenken in einer einzigen Seite steckt."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "In der Übung unten kürzt du einen Absatz in zwei Runden. Mach zuerst deinen. Dieser hier hatte 99 Wörter.\n\n> Es regnete an diesem Abend sehr stark, und Bruna saß an der Bushaltestelle, wo sie auf den letzten Bus wartete. Neben ihr auf der Bank saß ein alter Mann. Er hatte eine große Tortenschachtel auf den Knien, und er hielt sie vorsichtig mit seinen beiden Händen fest. „Heute ist der Geburtstag meiner Frau“, erzählte er ihr. Bruna lächelte ihn an und sagte, dass das schön sei. Dann kam endlich der Bus, und sie stand auf und stieg ein. Aber der alte Mann stand nicht auf. Er blieb einfach dort auf der Bank sitzen, mit der Tortenschachtel auf den Knien.\n\n**Nach der ersten Runde, 71 Wörter**\n\n> Es regnete, und Bruna wartete auf den letzten Bus. Neben ihr auf der Bank saß ein alter Mann. Er hatte eine Tortenschachtel auf den Knien und hielt sie mit beiden Händen fest. „Heute ist der Geburtstag meiner Frau“, erzählte er ihr. Bruna sagte, dass das schön sei. Dann kam der Bus, und sie stieg ein. Der alte Mann stand nicht auf. Er blieb dort sitzen, mit der Schachtel auf den Knien.\n\n**Nach der zweiten Runde, 43 Wörter**\n\n> Bruna wartete auf den letzten Bus. Der alte Mann neben ihr hielt mit beiden Händen eine Tortenschachtel. „Meine Frau hat Geburtstag“, sagte er. Bruna sagte, das sei schön. Der Bus kam, und sie stieg ein. Der alte Mann blieb auf der Bank sitzen.\n\n**Was habe ich verloren?** Den Regen. Ich mochte ihn, aber er war nur Wetter.\n\n**Was habe ich gefunden?** Dass er nie auf einen Bus gewartet hat. In der ersten Fassung ist das unter *einfach* und *dort* und *auf den Knien* versteckt. Jetzt ist es das Letzte, was wir hören, und wir wollen wissen, wohin er mit der Torte will.\n\nVielleicht endet deine zweite Runde woanders. Jemand anders würde den Regen behalten und Brunas Antwort streichen, und auch das wäre eine gute Fassung."
  }
 ],
 "example": {
  "title": "Überredung",
  "author": "Jane Austen",
  "text": "Lies Kapitel 23, eins der beiden, die sie statt des alten schrieb. Achte darauf, wie wenig passiert: Ein paar Leute sind in einem Raum, und einer von ihnen schreibt. Frag dich dann, was daran so spannend ist. Alle könnten es hören, niemand darf es sagen, und wir wissen mehr als Anne, bis sie den Brief aufmacht.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "Zwei Runden",
  "text": "Nimm einen Absatz von etwa 100 Wörtern, den du vor mindestens einer Woche geschrieben hast. Kopier ihn zuerst, damit der alte sicher ist.\n\n- Runde eins: Streich mindestens 20 Wörter, die niemandem fehlen würden.\n- Runde zwei: Streich noch einmal 20. Jetzt musst du auswählen.\n\nLies die drei Fassungen laut. Beantworte dann zwei Fragen in je einer Zeile: Was habe ich verloren, und was habe ich gefunden?\n\nWenn du etwas verloren hast, das du liebst, hol es zurück. Du kannst die Runden auch in einem Kapitel auf {{productName}} machen und sie im Verlauf vergleichen.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Den eigenen Text überarbeiten: Anleitung Schritt für Schritt",
  "description": "Den eigenen Text in Runden überarbeiten: Handlung, Szenen, Sätze, dann Korrektur. Sieh zu, wie ein Absatz kürzer wird, und probier es aus.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Relire et corriger son texte, de l’histoire aux virgules
select pg_temp.publish_guide_translation('editing-your-own-draft', 'fr', $json${
 "title": "Relire et corriger son texte, de l’histoire aux virgules",
 "summary": "Reprends ton texte en plusieurs passes, le plus gros d’abord, et regarde un paragraphe perdre plus de la moitié de ses mots.",
 "subtitle": "Quoi changer d’abord, quoi garder pour la fin et comment couper sans perdre ta voix, avec un paragraphe retravaillé en plusieurs fois.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Pour corriger ton propre texte, va du plus grand au plus petit. Regarde d’abord l’histoire, puis les scènes, puis les phrases, et laisse les virgules pour la fin. On appelle ça réviser ou retravailler son texte. Si tu commences par les virgules, tu vas polir une page que tu jetteras plus tard.\n\nCorriger, ça ressemble à la partie sévère, celle où quelqu’un arrive avec un stylo rouge et éteint la musique. Ça peut être la meilleure partie. Le plus dur, faire quelque chose à partir de rien, est derrière toi. Maintenant, tu peux jouer avec ce qui est là.\n\nC’est aussi là que ton style apparaît. Dans ton premier jet, il y a les mots de tout le monde. Ce que tu gardes est à toi.",
 "steps": [
  {
   "heading": "Jane Austen a jeté une fin",
   "body": "À l’été 1816, Jane Austen termina [*Persuasion*](/s/persuasion-495qyb). Les deux personnes qui devaient se trouver s’étaient trouvées, et le livre était fini. Mais elle n’en était pas contente. Son neveu écrivit plus tard qu’« elle le trouvait sage et plat, et désirait produire quelque chose de meilleur ».\n\nElle se coucha le moral bas. Le lendemain matin, elle se réveilla avec de nouvelles idées, ressortit le chapitre et en écrivit deux autres à la place. Dans les nouveaux, le capitaine Wentworth est assis à un bureau et entend Anne parler d’amour avec quelqu’un d’autre. Il ne peut rien dire, alors il lui écrit pendant qu’elle est encore dans la pièce.\n\n> Vous me transpercez l’âme. Je suis moitié tourment, moitié espoir.\n\nC’est l’une des lettres les plus aimées de tous les romans, et elle n’était pas dans la première version.\n\nIl y a là de quoi se consoler. Même elle avait un chapitre plat. Elle l’a remarqué en étant honnête sur ce qu’elle ressentait, bien avant de savoir comment le réparer. Et elle a gardé presque tout le livre. Elle a changé la partie qui la gênait."
  },
  {
   "heading": "Avant de changer quoi que ce soit",
   "body": "**Laisse reposer.** Un jour, c’est bien pour un poème, et une semaine ou deux pour un texte long. Le but est d’oublier ce que tu voulais dire, pour voir ce que tu as écrit.\n\n**Change son apparence.** Imprime-le, change de police ou lis-le sur ton téléphone. Les fautes se cachent dans une page qu’on connaît par cœur.\n\n**Lis jusqu’au bout sans rien réparer.** C’est le plus difficile. Garde un crayon et fais seulement quatre petites marques à côté du texte.\n\n- **!** ici, quelque chose marche\n- **?** je ne comprends pas\n- **z** ici, je m’ennuie\n- **x** je n’y crois pas\n\nMets aussi la première marque. On l’oublie souvent, et on coupe alors par accident la meilleure ligne de la page.\n\nQuand tu as fini, écris en une phrase de quoi parle l’histoire maintenant. Ce n’est peut-être pas ce que tu avais prévu. Travaille sur l’histoire que tu as."
  },
  {
   "heading": "Première passe, l’histoire : le travail sur la structure",
   "body": "C’est la grande passe, et elle n’a rien à voir avec les phrases. Dans l’édition, on parle de travail sur la structure.\n\nÉcris une ligne pour chaque scène ou chaque chapitre, seulement ce qui s’y passe. Puis lis la liste et demande-toi :\n\n- Qu’est-ce qui a changé après chacune ? Si rien n’a changé, est-ce que deux d’entre elles pourraient n’en faire qu’une ?\n- Où est-ce que le personnage principal choisit quelque chose ? Y a-t-il de longs passages où il ne fait que subir ?\n- Y a-t-il quelque chose qu’il faut savoir plus tôt en lisant ?\n- Quelle scène est-ce que j’attends avec impatience ? Est-elle là, ou est-ce que j’en ai seulement parlé ?\n\nIl existe une jolie petite question pour les moments qui semblent trop faciles. **Et si quelqu’un disait non ?** Inès demande la clé à son père, et il la lui donne. Et s’il répondait qu’il préfère qu’elle sonne ?\n\nTu n’as pas besoin de répondre à tout d’un coup. Choisis le plus gros problème, travaille dessus et regarde de nouveau la liste. Les plus petits disparaissent parfois tout seuls."
  },
  {
   "heading": "Deuxième passe : les scènes",
   "body": "Prends maintenant les scènes une par une.\n\n**Peut-elle commencer plus tard ?** Beaucoup de scènes s’ouvrent sur quelqu’un qui se réveille, qui voyage ou qui dit bonjour. Pose le doigt sur la première ligne qui te manquerait, et essaie de commencer là.\n\n**Peut-elle finir plus tôt ?** On écrit souvent la bonne dernière ligne, puis deux autres pour l’expliquer.\n\n**Est-ce qu’on la voit ?** Y a-t-il dans la pièce au moins une chose qu’on pourrait toucher ?\n\n**Qui regarde ?** Vérifie qu’on reste avec une seule personne, sauf si tu changes exprès.\n\n**Est-ce que c’est celle-ci qui a besoin de plus ?** Corriger, ce n’est pas seulement couper. Si le plus grand moment de ton histoire a quatre lignes et que le trajet en bus pour y aller en a quarante, fais l’inverse.\n\nEssaie des choses. Tu peux toujours revenir en arrière, donc rien de ce que tu fais dans cette passe n’est dangereux."
  },
  {
   "heading": "Troisième passe, les phrases : la correction de style",
   "body": "On appelle ça la correction de style. Voici un paragraphe d’un premier jet. Inès a 14 ans, et elle découvre le nouveau logement de son père.\n\n> Quand Inès arriva enfin au nouvel appartement de son père, elle sonna à la porte et attendit qu’il vienne lui ouvrir. Au bout d’un moment, il ouvrit la porte. Il avait l’air très fatigué. Il semblait être nerveux, et il souriait d’un sourire qui était vraiment assez grand. « Bonjour, Inès, lui dit-il. Entre. » Elle entra et regarda autour d’elle. C’était un très petit appartement, et il y avait encore beaucoup de cartons partout. Il y avait aussi une table, et sur la table elle vit qu’il avait mis deux assiettes, deux verres et une bougie qui était déjà allumée. Elle se sentit triste.\n\nL’idée est bonne. Au milieu, il y a une bougie allumée, et on passe presque devant sans la voir. Voici le paragraphe après une passe.\n\n> Son père ouvrit la porte. Il avait l’air fatigué et nerveux, et son sourire était trop grand. « Bonjour, Inès, dit-il. Entre. » C’était un petit appartement, et il y avait encore des cartons partout. Sur la table, il avait mis deux assiettes, deux verres et une bougie qui était déjà allumée. Elle se sentit triste.\n\nCe qui est parti, c’est ce qu’on pouvait deviner : la sonnette, l’attente, le regard autour d’elle. *Très*, *vraiment* et *assez* sont partis aussi. Et après une passe de plus :\n\n> Son père ouvrit la porte, et son sourire était trop grand. « Entre », dit-il. Il y avait encore des cartons partout. Sur la table, il avait mis deux assiettes, deux verres et une bougie, déjà allumée.\n\nIl reste 35 mots au lieu de 103. *Elle se sentit triste* a disparu, parce qu’on le sent en arrivant à la bougie. *Fatigué et nerveux* aussi, parce que le sourire le dit déjà.\n\nTu voudrais peut-être récupérer *fatigué*. Alors reprends-le. Cette passe sert à ça : c’est toi qui choisis, et chaque choix te ressemble un peu plus."
  },
  {
   "heading": "Couper sans perdre ta voix",
   "body": "Si tu as du mal à couper, fais-le par petites passes. Prends une page et enlève 20 mots. Puis 20 de plus. Puis regarde si tu peux en trouver encore 20.\n\nLa première passe est facile. À la deuxième, tu commences à choisir. La troisième fait mal, et c’est là que tu découvres de quoi parle vraiment la page. Arrête quand on commence à entendre quelqu’un d’autre, et remets la dernière chose à sa place.\n\nOù chercher :\n\n- les mots qui montent le volume, comme *très*, *vraiment* et *soudain*\n- *elle vit que*, *il remarqua que*, *elle sentit que*, quand tu pourrais simplement montrer la chose (on les appelle des mots filtres)\n- deux adjectifs qui font le même travail\n- une ligne qui répète ce que quelqu’un vient de dire\n- le premier paragraphe\n\nCe n’est pas une loi. Il y a des écritures longues et sinueuses, et on les aime pour ça. Si une phrase continue parce que tu t’amuses, et qu’on s’amuse aussi en la lisant, laisse-la tranquille.\n\nEn anglais, on dit *kill your darlings*, « tue tes chouchous ». Ça paraît moins cruel si tu gardes un fichier pour ce que tu coupes. Tu ne t’en serviras presque jamais, mais il donne du courage."
  },
  {
   "heading": "Dernière passe : lire à voix haute et chercher les coquilles",
   "body": "Lis tout le texte à voix haute, ou laisse ton téléphone te le lire. L’oreille corrige mieux que l’œil. Si tu manques de souffle, la phrase est longue. Si tu butes deux fois sur une réplique, personne ne la dirait.\n\nEnsuite vient le travail minutieux : la grammaire, les virgules et les noms, qui doivent s’écrire chaque fois de la même façon. C’est ce qu’on appelle la préparation de copie. La correction d’épreuves est le tout dernier regard, quand on ne cherche plus que ce qui a échappé aux autres relectures. Un correcteur d’orthographe trouve beaucoup de choses, mais il laisse souvent passer *ces* au lieu de *ses*.\n\nUne astuce pour les yeux fatigués : lire le texte à l’envers, de la dernière phrase à la première. L’histoire ne t’emporte plus, et tu vois les mots.\n\nFais une petite liste de tes propres fautes. On a tous nos préférées. Chez l’un, le chien change toujours de couleur. Chez l’autre, quelqu’un hoche la tête à chaque page. Quand tu connais les tiennes, cinq minutes suffisent pour les chercher."
  },
  {
   "heading": "Comment savoir quand c’est fini ? Une question à la fois",
   "body": "C’est fini quand tu commences à remettre les virgules que tu as enlevées hier. Il est alors temps de laisser quelqu’un lire.\n\nD’ici là, prends une chose à la fois. Si on corrige en plusieurs passes, c’est que personne ne peut tout chercher en même temps. Si tu vérifies à la fois l’intrigue, les virgules et la couleur du chien, tu rateras les trois.\n\nDonne donc une seule question à chaque passe. *Est-ce qu’on sait qui parle ? Est-ce que chaque scène change quelque chose ? Est-ce que j’ai déjà utilisé ce mot ?* Une passe peut prendre dix minutes, et tu sais quand elle est terminée.\n\nC’est plus facile si on peut revenir en arrière. Sur {{productName}}, l’éditeur garde les versions précédentes d’un chapitre pendant 90 jours. Après une passe, ouvre « Historique » et choisis la version d’avant. Tu vois ce que tu as ajouté et ce que tu as enlevé, et « Restaurer cette version » te la rend.\n\nSi tu écris sur papier, prends une autre couleur à chaque passe. Au bout de trois couleurs, tu vois combien de réflexion tient dans une seule page."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande de raccourcir un paragraphe en deux passes. Fais d’abord le tien. Celui-ci avait 104 mots.\n\n> Il pleuvait très fort ce soir-là, et Bruna était assise à l’arrêt de bus, où elle attendait le dernier bus. Il y avait un vieil homme assis à côté d’elle sur le banc. Il avait une grande boîte à gâteau sur les genoux, et il la tenait avec précaution entre ses deux mains. « C’est l’anniversaire de ma femme aujourd’hui », lui raconta-t-il. Bruna lui sourit et dit que c’était gentil. Puis le bus arriva enfin, et elle se leva et monta dedans. Mais le vieil homme ne se leva pas. Il resta simplement là, sur le banc, avec la boîte à gâteau sur les genoux.\n\n**Après la première passe, 71 mots**\n\n> Il pleuvait, et Bruna attendait le dernier bus. Un vieil homme était assis à côté d’elle sur le banc. Il avait une boîte à gâteau sur les genoux, et il la tenait à deux mains. « C’est l’anniversaire de ma femme aujourd’hui », lui raconta-t-il. Bruna dit que c’était gentil. Puis le bus arriva, et elle monta. Le vieil homme ne se leva pas. Il resta là, avec la boîte sur les genoux.\n\n**Après la deuxième passe, 43 mots**\n\n> Bruna attendait le dernier bus. À côté d’elle, le vieil homme tenait une boîte à gâteau à deux mains. « C’est l’anniversaire de ma femme », dit-il. Bruna dit que c’était gentil. Le bus arriva, et elle monta. Le vieil homme resta sur le banc.\n\n**Qu’est-ce que j’ai perdu ?** La pluie. Je l’aimais bien, mais ce n’était que la météo.\n\n**Qu’est-ce que j’ai trouvé ?** Qu’il n’avait jamais attendu de bus. Dans la première version, c’est caché sous *simplement*, *là* et *sur les genoux*. Maintenant, c’est la dernière chose qu’on entend, et on veut savoir où il va avec ce gâteau.\n\nTa deuxième passe finira peut-être ailleurs. Quelqu’un d’autre garderait la pluie et couperait la réponse de Bruna, et ce serait aussi une bonne version."
  }
 ],
 "example": {
  "title": "Persuasion",
  "author": "Jane Austen",
  "text": "Lis le chapitre 23, l’un des deux qu’elle a écrits à la place de l’ancien. Regarde comme il se passe peu de chose : quelques personnes sont dans une pièce, et l’une d’elles écrit. Demande-toi ensuite ce qui rend la scène si forte. Tout le monde pourrait entendre, personne n’a le droit de le dire, et on en sait plus qu’Anne jusqu’à ce qu’elle ouvre la lettre.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "Deux passes",
  "text": "Prends un paragraphe d’environ 100 mots que tu as écrit il y a au moins une semaine. Copie-le d’abord, pour garder l’ancien à l’abri.\n\n- Première passe : enlève au moins 20 mots qui ne manqueraient à personne.\n- Deuxième passe : enlèves-en encore 20. Là, il faut choisir.\n\nLis les trois versions à voix haute. Puis réponds à deux questions, en une ligne chacune : qu’est-ce que j’ai perdu, et qu’est-ce que j’ai trouvé ?\n\nSi tu as perdu quelque chose que tu aimes, remets-le. Tu peux aussi faire les passes dans un chapitre sur {{productName}} et les comparer dans l’historique.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Corriger son propre texte : la méthode étape par étape",
  "description": "Corriger son texte en plusieurs passes : histoire, scènes, phrases, puis coquilles. Regarde un paragraphe raccourcir en deux passes et essaie.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo corregir tu propio texto, de la historia a las comas
select pg_temp.publish_guide_translation('editing-your-own-draft', 'es', $json${
 "title": "Cómo corregir tu propio texto, de la historia a las comas",
 "summary": "Corrige por rondas, primero lo grande, y mira cómo un párrafo pierde más de la mitad de sus palabras.",
 "subtitle": "Qué cambiar primero, qué dejar para el final y cómo recortar sin perder tu voz, con un párrafo corregido en varias rondas.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Para corregir tu propio texto, ve de lo grande a lo pequeño. Mira primero la historia, luego las escenas, luego las frases, y deja las comas para el final. A esto se le llama revisar o autoeditar. Si empiezas por las comas, vas a pulir una página que después tirarás.\n\nCorregir suena a la parte severa, esa en la que alguien entra con un bolígrafo rojo y apaga la música. Puede ser la mejor parte. Lo difícil, sacar algo de la nada, ya está hecho. Ahora puedes jugar con lo que hay.\n\nTambién es donde aparece tu propio estilo. En tu primer borrador están las palabras de todo el mundo. Lo que conservas es tuyo.",
 "steps": [
  {
   "heading": "Jane Austen tiró un final",
   "body": "En el verano de 1816, Jane Austen terminó [*Persuasión*](/s/persuasion-495qyb). Las dos personas que tenían que encontrarse se habían encontrado, y el libro estaba acabado. Pero ella no estaba contenta. Su sobrino escribió después que “le parecía soso y plano, y deseaba lograr algo mejor”.\n\nSe fue a la cama desanimada. A la mañana siguiente se despertó con ideas nuevas, sacó el capítulo y escribió otros dos en su lugar. En los nuevos, el capitán Wentworth está sentado a un escritorio y oye a Anne hablar del amor con otra persona. No puede decir nada, así que le escribe mientras ella sigue en la habitación.\n\n> Me traspasa usted el alma. Soy mitad agonía, mitad esperanza.\n\nEs una de las cartas más queridas de todas las novelas, y no estaba en la primera versión.\n\nEso consuela mucho. Hasta ella tenía un capítulo plano. Lo notó siendo sincera con lo que sentía, mucho antes de saber cómo arreglarlo. Y conservó casi todo el libro. Cambió la parte que le molestaba."
  },
  {
   "heading": "Antes de cambiar nada",
   "body": "**Deja que repose.** Un día va bien para un poema, y una semana o dos para algo largo. Se trata de olvidar lo que querías decir, para poder ver lo que escribiste.\n\n**Haz que se vea distinto.** Imprímelo, cambia la letra o léelo en el teléfono. Los errores se esconden en una página que te sabes de memoria.\n\n**Léelo hasta el final sin arreglar nada.** Esto es lo difícil. Ten un lápiz a mano y haz solo cuatro marcas pequeñas junto al texto.\n\n- **!** aquí hay algo que funciona\n- **?** esto no lo entiendo\n- **z** aquí me aburrí\n- **x** esto no me lo creo\n\nPon también la primera marca. Mucha gente se la salta, y luego borra por accidente la mejor línea de la página.\n\nCuando termines, escribe en una frase de qué trata la historia ahora. Quizá no sea lo que habías planeado. Corrige la historia que tienes."
  },
  {
   "heading": "Primera ronda, la historia: la edición estructural",
   "body": "Esta es la ronda grande, y no tiene nada que ver con las frases. En las editoriales se llama edición estructural.\n\nEscribe una línea por cada escena o capítulo, solo lo que pasa. Luego lee la lista y pregúntate:\n\n- ¿Qué ha cambiado después de cada una? Si no ha cambiado nada, ¿podrían dos de ellas convertirse en una?\n- ¿Dónde elige algo el personaje principal? ¿Hay tramos largos en los que solo le pasan cosas?\n- ¿Hay algo que haga falta saber antes al leer?\n- ¿Qué escena tengo ganas de que llegue? ¿Está ahí, o solo he hablado de ella?\n\nHay una preguntita estupenda para los momentos que parecen demasiado fáciles. **¿Y si alguien dijera que no?** Inés le pide la llave a su padre, y él se la da. ¿Y si le dice que prefiere que llame al timbre?\n\nNo hace falta responder a todo a la vez. Elige el problema más grande, trabaja en él y vuelve a mirar la lista. Los pequeños a veces desaparecen solos."
  },
  {
   "heading": "Segunda ronda: las escenas",
   "body": "Ahora toma las escenas de una en una.\n\n**¿Puede empezar más tarde?** Muchas escenas empiezan con alguien que se despierta, viaja o saluda. Pon el dedo en la primera línea que te haría falta y prueba a empezar ahí.\n\n**¿Puede terminar antes?** A menudo escribimos la buena última línea y luego otras dos para explicarla.\n\n**¿Podemos verla?** ¿Hay en el lugar al menos una cosa que podríamos tocar?\n\n**¿Quién mira?** Comprueba que nos quedamos con una sola persona, salvo que cambies a propósito.\n\n**¿Es esta la que necesita más?** Corregir no es solo recortar. Si el momento más grande de tu historia tiene cuatro líneas y el viaje en autobús hasta allí tiene cuarenta, dale la vuelta.\n\nPrueba cosas. Siempre puedes volver atrás, así que nada de lo que hagas en esta ronda es peligroso."
  },
  {
   "heading": "Tercera ronda, las frases: la corrección de estilo",
   "body": "Esto se llama corrección de estilo. Aquí tienes un párrafo de un primer borrador. Inés tiene 14 años y va a conocer la nueva casa de su padre.\n\n> Cuando Inés llegó por fin al nuevo apartamento de su padre, tocó el timbre y esperó a que él viniera a abrir la puerta. Al cabo de un momento, él la abrió. Parecía muy cansado. Daba la impresión de estar nervioso, y sonreía con una sonrisa que era realmente bastante grande. “Hola, Inés”, le dijo a ella. “Pasa”. Ella entró y miró a su alrededor. Era un apartamento muy pequeño, y todavía había un montón de cajas por todas partes. También había una mesa, y en la mesa vio que él había puesto dos platos, dos vasos y una vela que ya estaba encendida. Se sintió triste.\n\nLa idea es buena. En medio hay una vela encendida, y casi pasamos de largo. Así queda después de una ronda.\n\n> Su padre abrió la puerta. Parecía cansado y nervioso, y su sonrisa era demasiado grande. “Hola, Inés”, dijo. “Pasa”. Era un apartamento pequeño, y todavía había cajas por todas partes. En la mesa había puesto dos platos, dos vasos y una vela que ya estaba encendida. Ella se sintió triste.\n\nSe fue lo que podíamos adivinar: el timbre, la espera, que miró a su alrededor. También se fueron *muy*, *realmente* y *bastante*. Y después de otra ronda:\n\n> Su padre abrió la puerta, y su sonrisa era demasiado grande. “Pasa”, dijo. Todavía había cajas por todas partes. En la mesa había puesto dos platos, dos vasos y una vela, ya encendida.\n\nAhora son 33 palabras en lugar de 107. *Se sintió triste* ya no está, porque lo sentimos al llegar a la vela. *Cansado y nervioso* también se fue, porque la sonrisa ya nos lo dice.\n\nQuizá quieras recuperar *cansado*. Pues recupéralo. Para eso es esta ronda: eliges tú, y cada elección suena un poco más a ti."
  },
  {
   "heading": "Cómo recortar sin perder tu voz",
   "body": "Si te cuesta recortar, hazlo en rondas pequeñas. Toma una página y quita 20 palabras. Luego otras 20. Luego mira si encuentras 20 más.\n\nLa primera ronda es fácil. En la segunda empiezas a elegir. La tercera duele, y es ahí donde descubres de qué trata la página de verdad. Detente cuando empiece a sonar a otra persona, y devuelve a su sitio lo último que quitaste.\n\nBuenos lugares donde buscar:\n\n- palabras que suben el volumen, como *muy*, *realmente* y *de repente*\n- *vio que*, *notó que*, *sintió que*, cuando podrías mostrar la cosa sin más (se llaman palabras filtro)\n- dos adjetivos que hacen el mismo trabajo\n- una línea que repite lo que alguien acaba de decir\n- el primer párrafo\n\nNo es una ley. Hay quien escribe largo y con curvas, y nos encanta por eso. Si una frase sigue porque te estás divirtiendo, y quien lee también, déjala en paz.\n\nEn inglés a esto lo llaman *kill your darlings*, “mata a tus favoritos”. Parece menos cruel si guardas un archivo con lo que recortas. Casi nunca lo usarás, pero te dará valor."
  },
  {
   "heading": "Última ronda: leer en voz alta y buscar erratas",
   "body": "Lee todo el texto en voz alta, o deja que el teléfono te lo lea. El oído corrige mejor que el ojo. Si te quedas sin aire, la frase es larga. Si tropiezas dos veces con una línea de diálogo, nadie la diría.\n\nDespués viene el trabajo pequeño: gramática, comas y nombres que se escriben igual todas las veces. Se llama corrección ortotipográfica. La corrección de pruebas es la última mirada de todas, cuando solo buscas lo que se escapó. Un corrector ortográfico encuentra mucho, pero se le escapan cosas como *esta* en lugar de *está*.\n\nUn truco para ojos cansados es leer el texto al revés, de la última frase a la primera. La historia deja de arrastrarte, y ves las palabras.\n\nHaz una lista corta de tus propios errores. Todo el mundo tiene favoritos. Hay quien siempre le cambia el color al perro. Hay quien tiene a gente que asiente con la cabeza en cada página. Cuando conoces los tuyos, puedes buscarlos en cinco minutos."
  },
  {
   "heading": "¿Cómo sabes cuándo has terminado? Una pregunta cada vez",
   "body": "Has terminado cuando empiezas a poner otra vez las comas que quitaste ayer. Entonces es hora de dejar que alguien lo lea.\n\nHasta entonces, ocúpate de una sola cosa cada vez. Se corrige por rondas porque nadie puede buscarlo todo al mismo tiempo. Si compruebas a la vez la trama, las comas y el color del perro, se te escaparán las tres cosas.\n\nAsí que dale a cada ronda una pregunta. *¿Está claro quién habla? ¿Cambia algo en cada escena? ¿Ya he usado esa palabra?* Puedes hacer una ronda en diez minutos, y sabrás cuándo la has acabado.\n\nAyuda poder volver atrás. En {{productName}}, el editor guarda las versiones anteriores de un capítulo durante 90 días. Después de una ronda, abre “Historial” y elige la versión de antes. Verás qué has añadido y qué has quitado, y con “Restaurar esta versión” puedes recuperarla.\n\nSi escribes en papel, usa otro color en cada ronda. Después de tres colores verás cuánto pensamiento cabe en una sola página."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide recortar un párrafo en dos rondas. Haz primero el tuyo. Este tenía 99 palabras.\n\n> Aquella noche llovía muy fuerte, y Bruna estaba sentada en la parada del autobús, donde esperaba el último autobús. Había un anciano sentado a su lado en el banco. Tenía una caja de pastel grande sobre las rodillas, y la sujetaba con cuidado con sus dos manos. “Hoy es el cumpleaños de mi esposa”, le contó él. Bruna le sonrió y le dijo que qué bonito. Entonces llegó por fin el autobús, y ella se levantó y subió. Pero el anciano no se levantó. Simplemente se quedó allí, en el banco, con la caja de pastel sobre las rodillas.\n\n**Después de la primera ronda, 68 palabras**\n\n> Llovía, y Bruna esperaba el último autobús. Un anciano estaba sentado a su lado en el banco. Tenía una caja de pastel sobre las rodillas, y la sujetaba con las dos manos. “Hoy es el cumpleaños de mi esposa”, le contó. Bruna le dijo que qué bonito. Entonces llegó el autobús, y ella subió. El anciano no se levantó. Se quedó allí, con la caja sobre las rodillas.\n\n**Después de la segunda ronda, 45 palabras**\n\n> Bruna esperaba el último autobús. A su lado, el anciano sujetaba una caja de pastel con las dos manos. “Es el cumpleaños de mi esposa”, dijo. Bruna le dijo que qué bonito. Llegó el autobús, y ella subió. El anciano se quedó en el banco.\n\n**¿Qué perdí?** La lluvia. Me gustaba, pero solo era el tiempo que hacía.\n\n**¿Qué encontré?** Que él nunca había estado esperando un autobús. En la primera versión eso está escondido debajo de *simplemente*, *allí* y *sobre las rodillas*. Ahora es lo último que oímos, y queremos saber adónde lleva el pastel.\n\nTu segunda ronda puede acabar en otro sitio. Otra persona dejaría la lluvia y quitaría la respuesta de Bruna, y también sería una buena versión."
  }
 ],
 "example": {
  "title": "Persuasión",
  "author": "Jane Austen",
  "text": "Lee el capítulo 23, uno de los dos que escribió en lugar del antiguo. Fíjate en lo poco que pasa: hay unas personas en una habitación, y una de ellas escribe. Pregúntate después qué lo hace tan emocionante. Todos podrían oírlo, nadie puede decirlo, y sabemos más que Anne hasta que ella abre la carta.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "Dos rondas",
  "text": "Toma un párrafo de unas 100 palabras que hayas escrito hace al menos una semana. Cópialo primero, para que el antiguo esté a salvo.\n\n- Primera ronda: quita al menos 20 palabras que a nadie le harían falta.\n- Segunda ronda: quita otras 20. Ahora te toca elegir.\n\nLee las tres versiones en voz alta. Luego responde a dos preguntas, con una línea para cada una: ¿qué perdí y qué encontré?\n\nSi perdiste algo que te encanta, devuélvelo a su sitio. También puedes hacer las rondas en un capítulo en {{productName}} y compararlas en el historial.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cómo corregir tu propio texto: guía paso a paso",
  "description": "Corrige tu texto por rondas: historia, escenas, frases y, al final, erratas. Mira cómo se recorta un párrafo en dos rondas y prueba con el tuyo.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come correggere un tuo testo, dalla storia alle virgole
select pg_temp.publish_guide_translation('editing-your-own-draft', 'it', $json${
 "title": "Come correggere un tuo testo, dalla storia alle virgole",
 "summary": "Correggi in più giri, prima le cose grandi, e guarda un paragrafo perdere più della metà delle sue parole.",
 "subtitle": "Che cosa cambiare prima, che cosa lasciare per ultimo e come tagliare senza perdere la tua voce, con un paragrafo corretto in più giri.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Per correggere un tuo testo, vai dal grande al piccolo. Guarda prima la storia, poi le scene, poi le frasi, e lascia le virgole per ultime. Si chiama anche revisione, o autoediting. Se parti dalle virgole, finirai per lucidare una pagina che poi butterai via.\n\nCorreggere sembra la parte severa, quella in cui qualcuno entra con una penna rossa e spegne la musica. Può essere la parte più bella. La cosa difficile, tirare fuori qualcosa dal nulla, è fatta. Adesso puoi giocare con quello che c’è.\n\nÈ anche il punto in cui si vede il tuo stile. Nella prima bozza ci sono le parole di tutti. Quello che tieni è tuo.",
 "steps": [
  {
   "heading": "Jane Austen buttò via un finale",
   "body": "Nell’estate del 1816 Jane Austen finì [*Persuasione*](/s/persuasion-495qyb). Le due persone che dovevano ritrovarsi si erano ritrovate, e il libro era concluso. Ma lei non era contenta. Suo nipote scrisse poi che “lo trovava fiacco e piatto, e desiderava creare qualcosa di meglio”.\n\nAndò a letto giù di morale. La mattina dopo si svegliò con idee nuove, tirò fuori il capitolo e ne scrisse altri due al suo posto. In quelli nuovi il capitano Wentworth è seduto a una scrivania e sente Anne parlare d’amore con qualcun altro. Non può dire niente, così le scrive mentre lei è ancora nella stanza.\n\n> Mi trafiggete l’anima. Sono per metà tormento, per metà speranza.\n\nÈ una delle lettere più amate di tutti i romanzi, e nella prima versione non c’era.\n\nÈ una bella consolazione. Perfino lei aveva un capitolo piatto. Se ne accorse perché fu sincera su quello che provava, molto prima di sapere come rimediare. E tenne quasi tutto il libro. Cambiò la parte che la disturbava."
  },
  {
   "heading": "Prima di cambiare qualcosa",
   "body": "**Lascialo riposare.** Un giorno va bene per una poesia, una settimana o due per qualcosa di lungo. L’idea è dimenticare che cosa volevi dire, così vedi che cosa hai scritto.\n\n**Cambiagli aspetto.** Stampalo, cambia carattere o leggilo sul telefono. Gli errori si nascondono in una pagina che sai a memoria.\n\n**Leggilo fino in fondo senza aggiustare niente.** Questa è la parte difficile. Tieni una matita e fai solo quattro piccoli segni accanto al testo.\n\n- **!** qui c’è qualcosa che funziona\n- **?** questo non lo capisco\n- **z** qui mi annoio\n- **x** a questo non credo\n\nMetti anche il primo segno. Spesso lo si salta, e poi si taglia per sbaglio la riga più bella della pagina.\n\nQuando hai finito, scrivi in una frase di che cosa parla la storia adesso. Forse non è quello che avevi in mente. Correggi la storia che hai."
  },
  {
   "heading": "Primo giro, la storia: l’editing strutturale",
   "body": "Questo è il giro grande, e con le frasi non c’entra. Nelle case editrici si chiama editing strutturale.\n\nScrivi una riga per ogni scena o capitolo, solo che cosa succede. Poi leggi l’elenco e chiediti:\n\n- Che cosa è cambiato dopo ognuna? Se non è cambiato niente, due di loro potrebbero diventare una sola?\n- Dove sceglie qualcosa il personaggio principale? Ci sono lunghi tratti in cui le cose gli capitano e basta?\n- C’è qualcosa che chi legge dovrebbe sapere prima?\n- Quale scena non vedo l’ora di raggiungere? C’è, o ne ho solo parlato?\n\nPer i momenti che sembrano troppo facili c’è una domandina bellissima. **E se qualcuno dicesse di no?** Ines chiede la chiave a suo padre, e lui gliela dà. E se le dicesse che preferisce che lei suoni il campanello?\n\nNon devi rispondere a tutto in una volta. Scegli il problema più grande, lavoraci e riguarda l’elenco. Quelli più piccoli a volte spariscono da soli."
  },
  {
   "heading": "Secondo giro: le scene",
   "body": "Adesso prendi le scene una alla volta.\n\n**Può cominciare più tardi?** Molte scene si aprono con qualcuno che si sveglia, viaggia o saluta. Metti il dito sulla prima riga che ti mancherebbe e prova a cominciare da lì.\n\n**Può finire prima?** Spesso scriviamo la bella riga finale e poi altre due per spiegarla.\n\n**La vediamo?** C’è nella stanza almeno una cosa che potremmo toccare?\n\n**Chi guarda?** Controlla che restiamo con una sola persona, a meno che tu non cambi apposta.\n\n**È questa la scena che ha bisogno di più spazio?** Correggere non è solo tagliare. Se il momento più grande della tua storia ha quattro righe e il viaggio in autobus per arrivarci ne ha quaranta, fai il contrario.\n\nProva. Puoi sempre tornare indietro, quindi in questo giro non c’è niente di pericoloso."
  },
  {
   "heading": "Terzo giro, le frasi: l’editing stilistico",
   "body": "Si chiama editing stilistico, in inglese *line editing*. Ecco un paragrafo di una prima bozza. Ines ha 14 anni e va a vedere la nuova casa di suo padre.\n\n> Quando Ines arrivò finalmente al nuovo appartamento di suo padre, suonò il campanello e aspettò che lui venisse ad aprire la porta. Dopo un momento lui la aprì. Aveva un’aria molto stanca. Sembrava che fosse nervoso, e sorrideva con un sorriso che era davvero piuttosto grande. “Ciao, Ines”, le disse. “Entra.” Lei entrò e si guardò intorno. Era un appartamento molto piccolo, e c’erano ancora un sacco di scatoloni dappertutto. C’era anche un tavolo, e sul tavolo vide che lui aveva messo due piatti, due bicchieri e una candela che era già accesa. Si sentì triste.\n\nL’idea è buona. Lì in mezzo c’è una candela accesa, e noi quasi le passiamo davanti senza vederla. Ecco il paragrafo dopo un giro.\n\n> Suo padre aprì la porta. Aveva un’aria stanca e nervosa, e il suo sorriso era troppo grande. “Ciao, Ines”, disse. “Entra.” Era un appartamento piccolo, e c’erano ancora scatoloni dappertutto. Sul tavolo aveva messo due piatti, due bicchieri e una candela che era già accesa. Lei si sentì triste.\n\nÈ sparito quello che potevamo indovinare: il campanello, l’attesa, lei che si guarda intorno. Sono spariti anche *molto*, *davvero* e *piuttosto*. E dopo un altro giro:\n\n> Suo padre aprì la porta, e il suo sorriso era troppo grande. “Entra”, disse. C’erano ancora scatoloni dappertutto. Sul tavolo aveva messo due piatti, due bicchieri e una candela, già accesa.\n\nAdesso sono 31 parole invece di 96. *Si sentì triste* non c’è più, perché lo sentiamo quando arriviamo alla candela. È uscito anche *stanca e nervosa*, perché ce lo dice già il sorriso.\n\nForse *stanca* la rivuoi. Allora riprendila. Questo giro serve a questo: le scelte le fai tu, e ognuna somiglia un po’ di più a te."
  },
  {
   "heading": "Come tagliare senza perdere la tua voce",
   "body": "Se fai fatica a tagliare, fallo a piccoli giri. Prendi una pagina e togli 20 parole. Poi altre 20. Poi guarda se ne trovi ancora 20.\n\nIl primo giro è facile. Nel secondo cominci a scegliere. Il terzo fa male, ed è lì che scopri di che cosa parla davvero la pagina. Fermati quando comincia a sembrare la voce di qualcun altro, e rimetti a posto l’ultima cosa.\n\nBuoni posti dove cercare:\n\n- parole che alzano il volume, come *molto*, *davvero* e *all’improvviso*\n- *vide che*, *notò che*, *sentì che*, quando potresti semplicemente mostrare la cosa (si chiamano parole filtro)\n- due aggettivi che fanno lo stesso lavoro\n- una riga che ripete quello che qualcuno ha appena detto\n- il primo paragrafo\n\nNon è una legge. C’è chi scrive lungo e tortuoso, e lo amiamo per questo. Se una frase va avanti perché ti stai divertendo, e chi legge pure, lasciala stare.\n\nIn inglese si dice *kill your darlings*, “uccidi le parti che ami di più”. Sembra meno crudele se tieni un file con quello che tagli. Non lo userai quasi mai, ma ti darà coraggio."
  },
  {
   "heading": "Ultimo giro: leggere ad alta voce e cercare i refusi",
   "body": "Leggi tutto il testo ad alta voce, o fattelo leggere dal telefono. L’orecchio corregge meglio dell’occhio. Se resti senza fiato, la frase è lunga. Se inciampi due volte su una battuta, nessuno la direbbe.\n\nPoi viene il lavoro minuto: la grammatica, le virgole e i nomi, scritti ogni volta allo stesso modo. Si chiama revisione redazionale. La correzione di bozze è l’ultimissimo sguardo, quando cerchi solo quello che è sfuggito. Un correttore ortografico trova parecchio, ma si lascia scappare cose come *nono* al posto di *nonno*.\n\nUn trucco per gli occhi stanchi è leggere il testo al contrario, dall’ultima frase alla prima. La storia smette di trascinarti, e vedi le parole.\n\nFai un breve elenco dei tuoi errori. Ognuno ha i suoi preferiti. C’è chi cambia sempre colore al cane. C’è chi ha gente che annuisce a ogni pagina. Quando conosci i tuoi, bastano cinque minuti per cercarli."
  },
  {
   "heading": "Come fai a sapere quando hai finito? Una domanda alla volta",
   "body": "Hai finito quando cominci a rimettere le virgole che avevi tolto ieri. A quel punto è ora di farlo leggere a qualcuno.\n\nFino ad allora, una cosa alla volta. Si corregge in più giri perché nessuno può cercare tutto insieme. Se controlli insieme la trama, le virgole e il colore del cane, ti sfuggiranno tutti e tre.\n\nQuindi dai a ogni giro una sola domanda. *È chiaro chi parla? Ogni scena cambia qualcosa? Ho già usato questa parola?* Un giro lo puoi fare in dieci minuti, e saprai quando è finito.\n\nAiuta poter tornare indietro. Su {{productName}} l’editor conserva per 90 giorni le versioni precedenti di un capitolo. Dopo un giro apri “Cronologia” e scegli la versione di prima. Vedi che cosa hai aggiunto e che cosa hai tolto, e con “Ripristina questa versione” puoi riaverla.\n\nSe scrivi su carta, usa un colore diverso per ogni giro. Dopo tre colori vedi quanto pensiero c’è in una pagina sola."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede di accorciare un paragrafo in due giri. Fai prima il tuo. Questo aveva 93 parole.\n\n> Quella sera pioveva molto forte, e Bruna era seduta alla fermata dell’autobus, dove stava aspettando l’ultimo autobus. C’era un uomo anziano seduto accanto a lei sulla panchina. Aveva una grande scatola da torta sulle ginocchia, e la teneva con attenzione con tutte e due le mani. “Oggi è il compleanno di mia moglie”, le raccontò. Bruna gli sorrise e disse che era una bella cosa. Poi finalmente l’autobus arrivò, e lei si alzò e salì. Ma l’uomo anziano non si alzò. Rimase semplicemente lì, sulla panchina, con la scatola da torta sulle ginocchia.\n\n**Dopo il primo giro, 66 parole**\n\n> Pioveva, e Bruna aspettava l’ultimo autobus. Un uomo anziano era seduto accanto a lei sulla panchina. Aveva una scatola da torta sulle ginocchia, e la teneva con tutte e due le mani. “Oggi è il compleanno di mia moglie”, le raccontò. Bruna disse che era una bella cosa. Poi l’autobus arrivò, e lei salì. L’uomo anziano non si alzò. Rimase lì, con la scatola sulle ginocchia.\n\n**Dopo il secondo giro, 43 parole**\n\n> Bruna aspettava l’ultimo autobus. L’uomo anziano accanto a lei teneva una scatola da torta con tutte e due le mani. “È il compleanno di mia moglie”, disse. Bruna disse che era una bella cosa. L’autobus arrivò, e lei salì. L’uomo rimase sulla panchina.\n\n**Che cosa ho perso?** La pioggia. Mi piaceva, ma era solo il tempo che faceva.\n\n**Che cosa ho trovato?** Che lui non aveva mai aspettato un autobus. Nella prima versione è nascosto sotto *semplicemente*, *lì* e *sulle ginocchia*. Adesso è l’ultima cosa che sentiamo, e vogliamo sapere dove sta portando la torta.\n\nIl tuo secondo giro può finire da un’altra parte. Qualcun altro terrebbe la pioggia e taglierebbe la risposta di Bruna, e sarebbe una buona versione anche quella."
  }
 ],
 "example": {
  "title": "Persuasione",
  "author": "Jane Austen",
  "text": "Leggi il capitolo 23, uno dei due che scrisse al posto di quello vecchio. Nota quanto poco succede: alcune persone sono in una stanza, e una di loro scrive. Poi chiediti che cosa lo rende emozionante. Tutti potrebbero sentire, nessuno può dirlo, e noi ne sappiamo più di Anne finché non apre la lettera.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "Due giri",
  "text": "Prendi un paragrafo di circa 100 parole che hai scritto almeno una settimana fa. Prima copialo, così quello vecchio è al sicuro.\n\n- Primo giro: togli almeno 20 parole che non mancherebbero a nessuno.\n- Secondo giro: togline altre 20. Adesso devi scegliere.\n\nLeggi le tre versioni ad alta voce. Poi rispondi a due domande, con una riga per ciascuna: che cosa ho perso, e che cosa ho trovato?\n\nSe hai perso qualcosa che ami, rimettilo. Puoi fare i giri anche in un capitolo su {{productName}} e confrontarli nella cronologia.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Come correggere un tuo testo: guida passo per passo",
  "description": "Come correggere un testo in più giri: storia, scene, frasi e infine refusi. Guarda un paragrafo accorciarsi in due giri e poi prova con il tuo.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como revisar o próprio texto, da história às vírgulas
select pg_temp.publish_guide_translation('editing-your-own-draft', 'pt', $json${
 "title": "Como revisar o próprio texto, da história às vírgulas",
 "summary": "Revise em rodadas, primeiro o que é grande, e veja um parágrafo perder mais da metade das palavras.",
 "subtitle": "O que mudar primeiro, o que deixar para o fim e como cortar sem perder a sua voz, com um parágrafo revisado em várias rodadas.",
 "area": "edit-and-share",
 "level": "going_further",
 "order": 1,
 "minutes": 14,
 "intro": "Para revisar o seu próprio texto, vá do grande para o pequeno. Olhe primeiro para a história, depois para as cenas, depois para as frases, e deixe as vírgulas para o fim. Isso também se chama reescrever. Se você começar pelas vírgulas, vai polir uma página que depois joga fora.\n\nRevisar parece a parte severa, em que alguém entra com uma caneta vermelha e desliga a música. Pode ser a melhor parte. O difícil, criar alguma coisa a partir do nada, está feito. Agora você pode brincar com o que existe.\n\nÉ também aqui que aparece o seu estilo. No primeiro rascunho estão as palavras de todo mundo. O que você mantém é seu.",
 "steps": [
  {
   "heading": "Jane Austen jogou um final fora",
   "body": "No verão de 1816, Jane Austen terminou [*Persuasão*](/s/persuasion-495qyb). As duas pessoas que precisavam se encontrar tinham se encontrado, e o livro estava pronto. Mas ela não estava satisfeita. O sobrinho dela escreveu mais tarde que “ela o achava morno e sem relevo, e desejava produzir algo melhor”.\n\nEla foi dormir desanimada. Na manhã seguinte, acordou com ideias novas, pegou o capítulo e escreveu outros dois no lugar. Nos novos, o capitão Wentworth está sentado a uma escrivaninha e ouve Anne falar de amor com outra pessoa. Ele não pode dizer nada, então escreve para ela enquanto ela ainda está na sala.\n\n> A senhorita me atravessa a alma. Sou metade agonia, metade esperança.\n\nÉ uma das cartas mais amadas de todos os romances, e não estava na primeira versão.\n\nIsso é um grande consolo. Até ela teve um capítulo sem vida. Ela percebeu porque foi honesta sobre o que sentia, muito antes de saber como consertar. E manteve quase o livro inteiro. Mudou a parte que a incomodava."
  },
  {
   "heading": "Antes de mudar qualquer coisa",
   "body": "**Deixe o texto descansar.** Um dia é bom para um poema, e uma semana ou duas para algo longo. A ideia é esquecer o que você quis dizer, para poder ver o que escreveu.\n\n**Mude a aparência dele.** Imprima, troque a fonte ou leia no celular. Os erros se escondem em uma página que você sabe de cor.\n\n**Leia até o fim sem consertar nada.** Essa é a parte difícil. Tenha um lápis e faça só quatro pequenas marcas ao lado do texto.\n\n- **!** aqui alguma coisa funciona\n- **?** isto eu não entendi\n- **z** aqui eu me entediei\n- **x** nisto eu não acredito\n\nPonha a primeira marca também. É comum pular essa, e aí a melhor linha da página acaba cortada sem querer.\n\nQuando terminar, escreva, em uma frase, sobre o que é a história agora. Talvez não seja o que você tinha planejado. Revise a história que você tem."
  },
  {
   "heading": "Primeira rodada, a história: a edição estrutural",
   "body": "Esta é a rodada grande, e não tem nada a ver com frases. Nas editoras, ela se chama edição estrutural.\n\nEscreva uma linha para cada cena ou capítulo, só o que acontece ali. Depois leia a lista e pergunte:\n\n- O que está diferente depois de cada uma? Se nada estiver, será que duas delas podem virar uma?\n- Onde o personagem principal escolhe alguma coisa? Há trechos longos em que as coisas só acontecem com ele?\n- Há alguma coisa que quem lê precisa saber antes?\n- Qual cena eu espero com vontade? Ela está lá, ou eu só falei dela?\n\nExiste uma perguntinha ótima para os momentos que parecem fáceis demais. **E se alguém dissesse não?** Inês pede a chave ao pai, e ele dá. E se ele disser que prefere que ela toque a campainha?\n\nVocê não precisa responder a tudo ao mesmo tempo. Escolha o maior problema, trabalhe nele e olhe a lista de novo. Os menores às vezes somem sozinhos."
  },
  {
   "heading": "Segunda rodada: as cenas",
   "body": "Agora pegue as cenas uma de cada vez.\n\n**Ela pode começar mais tarde?** Muitas cenas começam com alguém acordando, viajando ou dizendo oi. Ponha o dedo na primeira linha que faria falta e tente começar ali.\n\n**Ela pode terminar antes?** Muitas vezes escrevemos a boa última linha e depois mais duas para explicar.\n\n**Dá para ver a cena?** Existe no lugar pelo menos uma coisa que poderíamos tocar?\n\n**Quem está olhando?** Confira se ficamos com uma pessoa só, a não ser que você mude de propósito.\n\n**É esta que precisa de mais?** Revisar não é só cortar. Se o maior momento da sua história tem quatro linhas e a viagem de ônibus até lá tem quarenta, inverta.\n\nExperimente. Você sempre pode voltar atrás, então nada do que fizer nesta rodada é perigoso."
  },
  {
   "heading": "Terceira rodada, as frases: a edição de estilo",
   "body": "Isso se chama edição de estilo, em inglês *line editing*. Aqui está um parágrafo de um primeiro rascunho. Inês tem 14 anos e foi conhecer a nova casa do pai.\n\n> Quando Inês finalmente chegou ao novo apartamento do pai, ela tocou a campainha e esperou que ele viesse abrir a porta. Depois de um momento, ele abriu. Ele parecia muito cansado. Dava a impressão de estar nervoso, e sorria um sorriso que era realmente bastante grande. “Oi, Inês”, ele disse para ela. “Entre.” Ela entrou e olhou em volta. Era um apartamento muito pequeno, e ainda havia um monte de caixas por toda parte. Havia também uma mesa, e na mesa ela viu que ele tinha colocado dois pratos, dois copos e uma vela que já estava acesa. Ela se sentiu triste.\n\nA ideia é boa. No meio de tudo há uma vela acesa, e quase passamos direto por ela. Veja depois de uma rodada.\n\n> O pai abriu a porta. Parecia cansado e nervoso, e o sorriso dele era grande demais. “Oi, Inês”, disse. “Entre.” Era um apartamento pequeno, e ainda havia caixas por toda parte. Na mesa, ele tinha colocado dois pratos, dois copos e uma vela que já estava acesa. Ela se sentiu triste.\n\nSaiu o que dava para adivinhar: a campainha, a espera, ela olhando em volta. *Muito*, *realmente* e *bastante* também saíram. E depois de mais uma rodada:\n\n> O pai abriu a porta, e o sorriso dele era grande demais. “Entre”, disse. Ainda havia caixas por toda parte. Na mesa, ele tinha colocado dois pratos, dois copos e uma vela, já acesa.\n\nAgora são 34 palavras em vez de 102. *Ela se sentiu triste* saiu, porque sentimos isso quando chegamos à vela. *Cansado e nervoso* também saiu, porque o sorriso já conta.\n\nTalvez você queira *cansado* de volta. Então pegue de volta. É para isso que serve esta rodada: quem escolhe é você, e cada escolha soa um pouco mais como você."
  },
  {
   "heading": "Como cortar sem perder a sua voz",
   "body": "Se cortar é difícil para você, faça em rodadas pequenas. Pegue uma página e tire 20 palavras. Depois mais 20. Depois veja se consegue achar outras 20.\n\nA primeira rodada é fácil. Na segunda, você começa a escolher. A terceira dói, e é nela que você descobre sobre o que a página realmente fala. Pare quando começar a soar como outra pessoa, e ponha de volta a última coisa que tirou.\n\nBons lugares para procurar:\n\n- palavras que aumentam o volume, como *muito*, *realmente* e *de repente*\n- *ela viu que*, *ele notou que*, *ela sentiu que*, quando daria para simplesmente mostrar a coisa (são as palavras-filtro)\n- dois adjetivos que fazem o mesmo trabalho\n- uma linha que repete o que alguém acabou de dizer\n- o primeiro parágrafo\n\nNão é uma lei. Tem gente que escreve longo e cheio de curvas, e nós amamos isso. Se uma frase continua porque você está se divertindo, e quem lê também, deixe a frase em paz.\n\nEm inglês, dizem *kill your darlings*, “mate os seus queridinhos”. Parece menos cruel se você guardar um arquivo com o que cortou. Você quase nunca vai usar, mas ele dá coragem."
  },
  {
   "heading": "Última rodada: ler em voz alta e procurar os errinhos",
   "body": "Leia o texto inteiro em voz alta, ou deixe o celular ler para você. O ouvido corrige melhor do que o olho. Se faltar ar, a frase é longa. Se você tropeçar duas vezes em uma fala, ninguém diria aquilo.\n\nDepois vem o trabalho miúdo: gramática, vírgulas e nomes escritos sempre do mesmo jeito. Isso se chama preparação de texto. A revisão de provas é a última olhada de todas, quando você só procura o que escapou. Um corretor ortográfico acha muita coisa, mas deixa passar casos como *esta* em vez de *está*.\n\nUm truque para olhos cansados é ler o texto de trás para a frente, da última frase à primeira. A história para de carregar você, e você vê as palavras.\n\nFaça uma lista curta dos seus próprios erros. Todo mundo tem os seus favoritos. Tem quem sempre mude a cor do cachorro. Tem quem ponha alguém concordando com a cabeça em cada página. Quando você conhece os seus, dá para procurar em cinco minutos."
  },
  {
   "heading": "Como saber quando a revisão acabou? Uma pergunta de cada vez",
   "body": "Acabou quando você começa a pôr de volta as vírgulas que tirou ontem. Aí é hora de deixar alguém ler.\n\nAté lá, cuide de uma coisa de cada vez. Revisamos em rodadas porque ninguém consegue procurar tudo ao mesmo tempo. Se você conferir de uma vez o enredo, as vírgulas e a cor do cachorro, vai deixar passar os três.\n\nEntão dê uma pergunta a cada rodada. *Está claro quem fala? Toda cena muda alguma coisa? Já usei essa palavra?* Dá para fazer uma rodada em dez minutos, e você vai saber quando ela terminou.\n\nAjuda poder voltar atrás. No {{productName}}, o editor guarda as versões anteriores de um capítulo por 90 dias. Depois de uma rodada, abra “Histórico” e escolha a versão de antes. Você vê o que acrescentou e o que tirou, e com “Restaurar esta versão” pode ter aquela de volta.\n\nSe você escreve no papel, use uma cor diferente em cada rodada. Depois de três cores, dá para ver quanto pensamento cabe em uma página só."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede que você encurte um parágrafo em duas rodadas. Faça o seu primeiro. Este tinha 101 palavras.\n\n> Chovia muito forte naquela noite, e Bruna estava sentada no ponto de ônibus, onde esperava o último ônibus. Havia um senhor de idade sentado ao lado dela no banco. Ele tinha uma caixa de bolo grande no colo, e segurava a caixa com cuidado com as suas duas mãos. “Hoje é aniversário da minha mulher”, ele contou para ela. Bruna sorriu para ele e disse que era uma coisa boa. Então o ônibus finalmente chegou, e ela se levantou e subiu nele. Mas o senhor não se levantou. Ele simplesmente ficou ali no banco, com a caixa de bolo no colo.\n\n**Depois da primeira rodada, 69 palavras**\n\n> Chovia, e Bruna esperava o último ônibus. Um senhor de idade estava sentado ao lado dela no banco. Ele tinha uma caixa de bolo no colo, e segurava a caixa com as duas mãos. “Hoje é aniversário da minha mulher”, contou para ela. Bruna disse que era uma coisa boa. Então o ônibus chegou, e ela subiu. O senhor não se levantou. Ficou ali, com a caixa no colo.\n\n**Depois da segunda rodada, 44 palavras**\n\n> Bruna esperava o último ônibus. O senhor ao lado dela segurava uma caixa de bolo com as duas mãos. “É aniversário da minha mulher”, disse ele. Bruna disse que era uma coisa boa. O ônibus chegou, e ela subiu. O senhor ficou no banco.\n\n**O que eu perdi?** A chuva. Eu gostava dela, mas era só o tempo lá fora.\n\n**O que eu achei?** Que ele nunca esteve esperando um ônibus. Na primeira versão, isso fica escondido embaixo de *simplesmente*, *ali* e *no colo*. Agora é a última coisa que ouvimos, e queremos saber para onde ele vai levar o bolo.\n\nA sua segunda rodada pode terminar em outro lugar. Outra pessoa manteria a chuva e cortaria a resposta de Bruna, e também seria uma boa versão."
  }
 ],
 "example": {
  "title": "Persuasão",
  "author": "Jane Austen",
  "text": "Leia o capítulo 23, um dos dois que ela escreveu no lugar do antigo. Repare em como acontece pouca coisa: algumas pessoas estão em uma sala, e uma delas escreve. Depois pergunte o que torna isso tão emocionante. Todos poderiam ouvir, ninguém pode dizer, e nós sabemos mais do que Anne até ela abrir a carta.",
  "link": "/s/persuasion-495qyb"
 },
 "tryIt": {
  "title": "Duas rodadas",
  "text": "Pegue um parágrafo de cerca de 100 palavras que você escreveu há pelo menos uma semana. Copie antes, para o antigo ficar a salvo.\n\n- Rodada um: tire pelo menos 20 palavras que não fariam falta a ninguém.\n- Rodada dois: tire mais 20. Agora é preciso escolher.\n\nLeia as três versões em voz alta. Depois responda a duas perguntas, com uma linha para cada: o que eu perdi, e o que eu achei?\n\nSe você perdeu alguma coisa que ama, ponha de volta. Você também pode fazer as rodadas em um capítulo no {{productName}} e comparar tudo no histórico.",
  "minutes": 15
 },
 "related": [
  "giving-and-getting-feedback",
  "show-and-tell",
  "planning-without-a-plan"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Como revisar o próprio texto: um guia passo a passo",
  "description": "Como revisar o seu texto em rodadas: história, cenas, frases e, por fim, os errinhos. Veja um parágrafo encurtar em duas rodadas e tente.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum îți spui părerea despre un text și cum ceri una
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'ro', $json${
 "title": "Cum îți spui părerea despre un text și cum ceri una",
 "summary": "Comentarii care ajută lângă unele care nu ajută și ce să întrebi când povestea e a ta.",
 "subtitle": "Cum spui ce crezi în așa fel încât să ajute, cum ceri părerea de care ai nevoie și ce faci cu ea după aceea.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "O părere bună despre o poveste spune ce ți s-a întâmplat ție în timp ce citeai și unde. *În bucătărie am încetat să-l mai cred* îl ajută pe cel care scrie. *E super* și *e plictisitoare* nu ajută, fiindcă nimeni nu știe ce să facă luni dimineață cu ele.\n\nCând povestea e a ta, merge la fel, doar că invers. Pune întrebări mici și clare, ascultă, apoi hotărăști tu ce faci.\n\nO părere nu e o notă. E un om care îi povestește altuia ce a văzut de pe partea cealaltă a paginii. Cel care scrie nu poate vedea de acolo, și de asta e un cadou așa de bun.",
 "steps": [
  {
   "heading": "Ce i-a scris Cehov unui scriitor mai tânăr",
   "body": "În 1898, un scriitor tânăr pe nume Maxim Gorki l-a întrebat pe Anton Cehov ce crede despre povestirile lui. Cehov i-a răspuns într-[o scrisoare](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). A început cu ce era bun și a spus exact unde simțise asta: la una dintre povestiri, „chiar am simțit un ghimpe de invidie că n-am scris-o eu”.\n\nApoi a ajuns la probleme. Întâi i-a amintit lui Gorki că e și o chestiune de gust. Pe urmă a fost foarte limpede.\n\n> Sunteți ca un spectator la teatru care își arată încântarea cu atât de puțină reținere, încât nu se lasă nici pe sine, nici pe ceilalți să asculte.\n\nA spus și unde se întâmplă: în descrierile de natură care întrerup dialogul. Ar fi vrut să încapă „în două-trei rânduri”.\n\nUită-te la ordine. Ce merge, unde și ce simți acolo. Apoi un singur lucru important care încurcă, unde și ce simți acolo. Nu spune niciodată că Gorki e un scriitor prost. Îi arată un loc pe pagină.\n\nÎn scrisoarea următoare, Cehov scrie: „Se pare că m-ați înțeles puțin greșit.” Deci până și scrisoarea aceea a avut nevoie de încă una. Dacă cineva îți ia comentariul altfel decât ai vrut, poți încerca din nou."
  },
  {
   "heading": "O critică constructivă în trei părți",
   "body": "Dacă nu știi cum să începi, forma asta se ține minte ușor.\n\n**1. Ceva care merge și unde.** *Am râs când bunica a plătit taxiul cu monede din trei țări.* Cel care scrie are nevoie de asta la fel de mult ca de rest. Dacă nu-i spui, s-ar putea să taie tocmai partea aceea.\n\n**2. Un loc în care ai pierdut firul, te-ai plictisit sau n-ai crezut.** *Când primește scrisoarea, n-am înțeles de ce era supărat.* Spune ce ți s-a întâmplat ție și n-ai cum să greșești.\n\n**3. O întrebare.** *Știe de la cine e?* O întrebare deschide o ușă. Cel care scrie poate intra pe ea și poate găsi ceva mai bun decât ce i-ai fi propus tu.\n\nTrei propoziții pot fi de ajuns. Nu trebuie să găsești totul și nu trebuie să știi cum se repară.\n\nIar dacă ți-a plăcut enorm o poveste și n-ai nimic de zis împotriva ei, spune asta. Apoi spune ce rând îți mai amintești a doua zi. Și asta e o părere, una dintre cele mai bune."
  },
  {
   "heading": "Exemple de comentarii: înainte și după",
   "body": "Iată câteva comentarii bine intenționate și aceleași comentarii, cu ceva mai mult în ele.\n\n**E foarte tare!**\nAm citit-o în autobuz și am trecut de stația mea. Cred că era partea în care ea numără treptele.\n\n**Începutul e plictisitor.**\nM-a prins când s-a întors câinele. Până atunci așteptam să vrea cineva ceva.\n\n**Nimeni n-ar face așa.**\nN-am crezut că i-ar da cheia așa de repede. Pe pagina dinainte era atât de prudentă.\n\n**Folosești prea multe adjective.**\nÎn grădină am primit atâtea culori deodată, că n-am mai văzut niciuna. Cel mai mult mi-a plăcut poarta albastră.\n\n**Eu l-aș fi făcut doctor.**\nNu mi-a fost clar ce face el toată ziua. E un secret?\n\nAcum în fiecare e un loc și cineva care simte ceva acolo. Ultimul e despre povestea pe care încearcă s-o scrie celălalt, iar prima variantă era despre a ta. E bine să verifici asta înainte să apeși pe buton."
  },
  {
   "heading": "Citește-o ca pe povestea care vrea să fie",
   "body": "Înainte să spui ceva, întreabă-te ce încearcă să facă cel care scrie.\n\nDacă e o poveste liniștită despre doi frați și o barcă, n-are nevoie de o crimă. Dacă e o poveste amuzantă despre un vampir care leșină când vede sânge, nu întreba cum funcționează spitalul. Iar dacă nu-ți plac niciodată poveștile de dragoste, spune asta sau las-o pe asta s-o citească altcineva.\n\nMai ajută și să întrebi cât de gata e textul. O primă ciornă are nevoie să audă ce e viu în ea și ce nu se înțelege. Virgulele pot aștepta. Dacă îți spune cineva că mâine trimite textul la un concurs, exact de virgule are nevoie și e mult prea târziu să-i spui că mijlocul nu merge.\n\nVorbește despre text, niciodată despre om. *Scena asta merge repede* e ceva la care ne putem uita împreună. *Tu mereu te grăbești* e ceva ce omul își amintește sub duș."
  },
  {
   "heading": "Cum ceri o părere: întrebări pentru cititorii tăi",
   "body": "„Ce părere ai?” e o întrebare grea. Cei mai mulți răspund „mi-a plăcut”, fiindcă le place de tine.\n\nÎntreabă ceva mai mic. Astea trei merg la aproape orice pagină și nu trebuie să știi nimic despre scris ca să răspunzi la ele.\n\n- Ce știi acum?\n- Ce vrei să afli?\n- Ce crezi că se întâmplă mai departe?\n\nDacă cititorul crede că unchiul e vinovat, iar tu voiai ca lumea să aibă încredere în unchi, ai aflat ceva ce niciun compliment nu ți-ar fi putut spune.\n\nPoți întreba și despre o singură grijă. *Se înțelege că ăsta e un vis? Unde ți-a venit să te oprești?*\n\nȘi ai voie să spui ce nu vrei. *Te rog, nu corecta încă ortografia. Vreau doar să știu dacă ai citi mai departe.* De obicei oamenii se simt ușurați, fiindcă acum știu ce au de făcut."
  },
  {
   "heading": "Ce e un cititor beta și pe cine întrebi?",
   "body": "Cel care îți citește povestea înainte să fie publicată și îți spune cum a fost se numește cititor beta. Nu trebuie să scrie și el. Trebuie să-i placă genul de povești pe care le scrii tu.\n\n**Familia și prietenii apropiați** sunt buni pentru curaj. Vor să-ți fie bine, așa că sunt drăguți și nu întotdeauna de folos.\n\n**Alți oameni care scriu** văd cum sunt făcute lucrurile. S-ar putea să vrea să le și facă în felul lor.\n\n**Cei care citesc mult în genul tău** observă unde au sărit o pagină. Pe ei ascultă-i cu mare atenție.\n\nCinci până la șapte cititori sunt destui pentru o poveste lungă, iar doi ajung pentru una scurtă. Nu-i folosi pe toți deodată. Poți citi ceva pentru prima oară o singură dată, așa că păstrează pe cineva pentru ciorna următoare.\n\nCel mai bine merge când vă citiți unul pe altul. Doi oameni care fac asta regulat își spun parteneri de scris. După ce ai căutat locul în care povestea altcuiva încetinește, începi să-l vezi și în a ta."
  },
  {
   "heading": "Ce faci cu părerile pe care le primești",
   "body": "Pot să doară, chiar și când sunt spuse cu blândețe. Așa că întâi nu face nimic. Mulțumește și nu explica ce ai vrut să spui. Dacă trebuie să explici, înseamnă că nu e încă pe pagină, și e bine de știut.\n\nAșteaptă o zi. Apoi pune în ordine ce ai.\n\n- **Da, sigur.** Știai deja. Fă-o.\n- **Mai mulți s-au oprit în același loc.** Acolo e ceva, chiar dacă nu se înțeleg asupra a ce anume.\n- **A spus-o un singur om.** Încearcă. Dacă pagina nu iese mai bună, las-o cum e.\n- **Ar face din ea altă poveste.** Mai mulțumește o dată și treci peste.\n\nCititorii au aproape mereu dreptate în privința locului *unde* ceva nu merge și greșesc des când e vorba de cum se repară. Dacă trei oameni îți spun să-l scoți pe unchi, poate problema e că îl cunoaștem prea târziu.\n\nNu trebuie să ții cont de nimic din toate astea. Tu știi pentru ce e povestea."
  },
  {
   "heading": "Păreri chiar lângă text",
   "body": "Un comentariu e mai ușor de folosit când stă lângă lucrul despre care vorbește.\n\nPe {{productName}}, cititorii pot comenta un capitol întreg sau un singur paragraf. Poți alege chiar propoziția la care te referi. Cel care a scris deschide textul și găsește *aici am râs* exact unde ai râs tu.\n\nDacă vrei cititori pentru povestea ta, mergi la [Schimb de păreri](/forums/feedback-swap), în forumuri. Acolo oamenii își citesc capitolele unii altora. Publică-ți capitolul cu o întrebare și citește-l întâi pe al altcuiva. E un fel prietenos de a intra și o să primești răspunsuri mai bune.\n\nCu prietenii, o pagină printată și un creion fac aceeași treabă. Roagă-i să tragă o linie pe margine acolo unde le-a venit să citească mai repede. O să te mire cât de des sunt de acord.\n\nIar dacă un comentariu e făcut ca să rănească, nu e o părere și nu-i datorezi niciun răspuns. Îl poți raporta, iar raportarea o citește un om."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere să comentezi un text scurt. Iată textul cuiva care e la început și un fel de a-i răspunde.\n\n> Lacul era albastru ca un safir și nemișcat ca sticla și adânc ca tristețea. Mika se așeză pe ponton. Adusese două sandvișuri, deși acum știa. Pe unul îl mâncă încet. Apoi îl aruncă pe celălalt la rațe și plânse, și plânse, fiindcă îi era atât de dor de fratele ei.\n\n**Comentariul**\n\n> M-am oprit la „deși acum știa”. E atât de scurt și l-am simțit în stomac.\n>\n> Lacul era trei lucruri deodată, iar la urmă nu l-am mai văzut. Cel mai mult mi-a plăcut „nemișcat ca sticla”.\n>\n> Când îi aruncă rațelor sandvișul, știam deja că e cineva care nu mai vine. Trebuie să ne spui că a plâns sau ai încredere în sandviș?\n\n**De ce ajută.** Cel care a scris știe ce rând să păstreze, unde s-a pierdut cititorul și că e vorba de o singură propoziție. Iar întrebarea de la sfârșit îl lasă pe el să hotărască. Dacă păstrează plânsul, e în regulă. E lacul lui."
  }
 ],
 "example": {
  "title": "Scrisorile lui Anton Cehov",
  "author": "Anton Chekhov",
  "text": "Caută printre scrisori pe cea către Gorki din decembrie 1898. Marchează cu o culoare ce laudă Cehov și cu alta ce critică. E ceva în a doua culoare pe care Gorki să nu-l fi putut găsi pe propria pagină? Apoi întreabă-te dacă ți-ar fi plăcut să primești scrisoarea asta și ce ai fi făcut a doua zi dimineață.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "Un comentariu care chiar folosește",
  "text": "Citește un capitol scris de cineva pe care nu-l cunoști. Pe {{productName}} ai nevoie de un cont ca să citești tot capitolul și să-l comentezi. Poți lua și o pagină de la un prieten.\n\nScrie un comentariu în trei părți:\n\n- un lucru care merge și unde\n- un loc în care ai pierdut firul, te-ai plictisit sau n-ai crezut\n- o întrebare\n\nÎnainte să-l publici, scoate fiecare cuvânt care e despre om și nu despre text. Apoi citește-l ca și cum ți l-ar fi trimis cineva ție. Dacă după ce l-ai citi te-ai apuca de scris, apasă pe buton.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum faci o critică constructivă unui text, cu exemple",
  "description": "Cum îți spui părerea despre o poveste: exemple înainte și după, întrebări pentru un cititor beta și ce faci cu comentariile primite.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så ger du feedback på en text, och så ber du om den
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'sv', $json${
 "title": "Så ger du feedback på en text, och så ber du om den",
 "summary": "Kommentarer som hjälper och kommentarer som inte gör det, sida vid sida, och vad du kan fråga när berättelsen är din.",
 "subtitle": "Så säger du vad du tycker på ett sätt som hjälper, ber om den feedback du behöver och bestämmer vad du gör med den efteråt.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "Bra feedback på en berättelse säger vad som hände med dig medan du läste, och var. *I köket slutade jag tro på honom* hjälper den som skriver. *Den är jättebra* och *den är tråkig* gör det inte, för ingen vet vad man ska göra med det på måndag morgon.\n\nNär det är din egen berättelse fungerar det likadant, fast åt andra hållet. Ställ små, tydliga frågor, lyssna och bestäm sedan själv.\n\nFeedback är inget betyg. Det är en människa som berättar för en annan vad hon såg från andra sidan av papperet. Den som skriver kan inte se det därifrån, och därför är det en så fin present.",
 "steps": [
  {
   "heading": "Vad Tjechov skrev till en yngre författare",
   "body": "År 1898 frågade en ung författare som hette Maksim Gorkij vad Anton Tjechov tyckte om hans berättelser. Tjechov svarade i [ett brev](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Han började med det som var bra, och han sa exakt var han hade känt det: vid en av berättelserna ”kände jag faktiskt ett styng av avund över att det inte var jag som hade skrivit den”.\n\nSedan kom han till problemen. Först påminde han Gorkij om att det också var en smaksak. Och därefter var han mycket tydlig.\n\n> Ni är som en åskådare på teatern som visar sin förtjusning så ohämmat att han hindrar både sig själv och andra från att lyssna.\n\nHan sa också var det hände: i naturbeskrivningarna som avbryter dialogen. Han önskade att de fick plats ”på två eller tre rader”.\n\nTitta på ordningen. Vad som fungerar, var, och hur det kändes. Sedan en enda viktig sak som står i vägen, var, och hur det kändes. Han säger aldrig att Gorkij är en dålig författare. Han visar honom ett ställe på sidan.\n\nI nästa brev skriver Tjechov: ”Ni har visst missförstått mig lite.” Till och med det brevet behövde alltså ett till. Om någon tar din kommentar på fel sätt kan du försöka igen."
  },
  {
   "heading": "Så ger du konstruktiv feedback i tre delar",
   "body": "Vet du inte hur du ska börja är den här formen lätt att komma ihåg.\n\n**1. Något som fungerar, och var.** *Jag skrattade när mormor betalade taxin med mynt från tre länder.* Den som skriver behöver det här lika mycket som resten. Säger du det inte kanske det blir struket.\n\n**2. Ett ställe där du tappade tråden, blev uttråkad eller tvivlade.** *När han får brevet förstod jag inte varför han var arg.* Berätta vad som hände med dig, så kan du inte ha fel.\n\n**3. En fråga.** *Vet han vem det är från?* En fråga öppnar en dörr. Den som skriver kan gå igenom den och hitta något bättre än det du skulle ha föreslagit.\n\nTre meningar kan räcka. Du behöver inte hitta allt, och du behöver inte veta hur det ska lagas.\n\nOch om du älskade en berättelse och inte har något problem med den, säg det. Berätta sedan vilken rad du fortfarande minns dagen efter. Det är också feedback, och en av de bästa sorterna."
  },
  {
   "heading": "Exempel på feedback: före och efter",
   "body": "Här är några kommentarer som menar väl, och samma kommentarer med lite mer i sig.\n\n**Den är jättebra!**\nJag läste den på bussen och åkte förbi min hållplats. Jag tror att det var där hon räknar trappstegen.\n\n**Början är tråkig.**\nJag började hänga med när hunden kom tillbaka. Innan dess väntade jag på att någon skulle vilja något.\n\n**Så skulle ingen göra.**\nJag trodde inte på att hon skulle ge honom nyckeln så fort. Hon var så försiktig på sidan innan.\n\n**Du använder för många adjektiv.**\nI trädgården fick jag så många färger på en gång att jag inte såg någon av dem. Den blå grinden tyckte jag bäst om.\n\n**Jag skulle ha gjort honom till läkare.**\nJag var inte säker på vad han gör om dagarna. Är det en hemlighet?\n\nNu finns det ett ställe i varje kommentar, och någon som känner något där. Den sista handlar om den berättelse som författaren försöker skriva, och den första versionen handlade om din. Det är bra att kontrollera innan du trycker på knappen."
  },
  {
   "heading": "Läs den som den berättelse den vill vara",
   "body": "Innan du säger något, fråga dig vad den som skriver försöker göra.\n\nÄr det en stillsam berättelse om två bröder och en båt behövs det inget mord. Är det en rolig berättelse om en vampyr som svimmar när han ser blod, fråga inte hur sjukhuset fungerar. Och om du aldrig tycker om kärlekshistorier, säg det, eller låt någon annan läsa den här.\n\nDet hjälper också att fråga hur färdig texten är. Ett första utkast behöver få höra vad som lever i det och vad som är förvirrande. Kommana kan vänta. Om någon berättar att texten ska till en tävling i morgon är kommana precis vad som behövs, och då är det alldeles för sent att säga att mitten inte fungerar.\n\nPrata om texten, aldrig om personen. *Den här scenen går fort* är något vi kan titta på tillsammans. *Du har alltid för bråttom* är något man minns i duschen."
  },
  {
   "heading": "Så ber du om feedback: frågor till dina läsare",
   "body": "”Vad tycker du?” är en svår fråga. De flesta svarar ”jag gillade den”, för att de gillar dig.\n\nFråga något mindre. De här tre fungerar för nästan vilken sida som helst, och man behöver inte kunna något om att skriva för att svara.\n\n- Vad vet du nu?\n- Vad vill du veta?\n- Vad tror du händer sedan?\n\nOm din läsare tror att det var morbrodern som gjorde det, och du ville att man skulle lita på honom, har du lärt dig något som ingen komplimang kunde ha berättat.\n\nDu kan också fråga om en enda sak som oroar dig. *Är det tydligt att det här är en dröm? Var ville du sluta läsa?*\n\nOch du får säga vad du inte vill ha. *Rätta inte stavningen än. Jag vill bara veta om du skulle läsa vidare.* Folk brukar bli lättade, för nu vet de vad deras uppgift är."
  },
  {
   "heading": "Vad är en testläsare, och vem ska du fråga?",
   "body": "Den som läser din berättelse innan den publiceras och berättar hur den var kallas testläsare eller betaläsare. En testläsare behöver inte skriva själv, bara tycka om den sorts berättelser som du skriver.\n\n**Familj och nära vänner** är bra för modet. De vill att du ska vara glad, och det gör dem snälla och inte alltid till så stor hjälp.\n\n**Andra som skriver** ser hur saker är gjorda. De kan också vilja göra om dem på sitt eget sätt.\n\n**De som läser mycket i din genre** märker var de hoppade över en sida. Lyssna mycket noga på dem.\n\nFem till sju läsare räcker gott för en lång berättelse, och två går bra för en kort. Använd inte alla på en gång. Man kan bara läsa något för första gången en gång, så spara någon till nästa utkast.\n\nBäst av allt fungerar det att läsa varandra. Två som gör det regelbundet brukar kalla sig skrivkompisar. När du har letat efter stället där någon annans berättelse går långsamt börjar du se det i din egen."
  },
  {
   "heading": "Vad gör du med feedbacken du får?",
   "body": "Den kan göra ont, även när den är snäll. Så gör ingenting först. Säg tack, och förklara inte vad du menade. Måste du förklara det står det inte på sidan än, och det är bra att veta.\n\nVänta en dag. Sortera sedan det du har fått.\n\n- **Ja, så klart.** Du visste det redan. Gör det.\n- **Flera stannade på samma ställe.** Där är det något, även om de inte är överens om vad.\n- **Bara en person sa det.** Prova. Blir sidan inte bättre, låt den vara.\n- **Det skulle bli en annan berättelse.** Säg tack en gång till och släpp det.\n\nLäsare har nästan alltid rätt om *var* något är fel, och ofta fel om hur det ska lagas. Om tre personer säger att du ska stryka morbrodern är problemet kanske att vi möter honom för sent.\n\nDu måste inte använda något av det. Det är du som vet vad berättelsen är till för."
  },
  {
   "heading": "Feedback bredvid texten",
   "body": "En kommentar är lättare att använda när den står bredvid det som den handlar om.\n\nPå {{productName}} kan läsare kommentera ett helt kapitel eller ett enda stycke. Du kan till och med välja den mening du menar. Den som har skrivit öppnar texten och hittar ditt *här skrattade jag* precis där du skrattade.\n\nVill du ha läsare till din egen berättelse, gå till [Byt feedback](/forums/feedback-swap) i forumen. Där läser man varandras kapitel. Lägg upp ditt kapitel med en fråga, och läs någon annans först. Det är ett vänligt sätt att komma in, och du får bättre svar.\n\nMed vänner fungerar en utskrift och en penna lika bra. Be dem dra ett streck i marginalen där de ville läsa fortare. Du kommer att bli förvånad över hur överens de är.\n\nOch om en kommentar är till för att såra är det inte feedback, och du är inte skyldig den något svar. Du kan anmäla den, och då läser en människa din anmälan."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "I övningen här nedanför ska du kommentera en kort text. Här är en text av en nybörjare, och ett sätt att svara på den.\n\n> Sjön var blå som en safir och stilla som glas och djup som sorgen. Mika satte sig på bryggan. Hon hade tagit med två smörgåsar, fast hon visste vid det här laget. Hon åt långsamt upp den ena. Sedan kastade hon den andra till änderna, och hon grät och grät för att hon saknade sin bror så mycket.\n\n**Kommentaren**\n\n> Jag stannade vid ”fast hon visste vid det här laget”. Det är så kort, och jag kände det i magen.\n>\n> Sjön var tre saker på en gång, och till slut såg jag den inte längre. Jag tyckte bäst om ”stilla som glas”.\n>\n> När hon kastar smörgåsen till änderna förstod jag redan att det var någon som inte skulle komma. Behöver du berätta att hon grät, eller litar du på smörgåsen?\n\n**Därför hjälper det här.** Författaren vet vilken rad som ska vara kvar, var läsaren tappade tråden, och att det bara gäller en mening. Och frågan på slutet låter författaren bestämma. Får gråten vara kvar är det också bra. Det är författarens sjö."
  }
 ],
 "example": {
  "title": "Anton Tjechovs brev",
  "author": "Anton Chekhov",
  "text": "Leta bland breven efter det till Gorkij från december 1898. Markera med en färg det som Tjechov berömmer och med en annan det han kritiserar. Finns det något i den andra färgen som Gorkij inte kunde hitta på sin egen sida? Fråga dig sedan om du skulle ha velat få det här brevet, och vad du hade gjort nästa morgon.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "En kommentar som går att använda",
  "text": "Läs ett kapitel av någon du inte känner. På {{productName}} behöver du ett konto för att läsa hela kapitlet och kommentera det. Du kan också ta en sida av en vän.\n\nSkriv en kommentar i tre delar:\n\n- en sak som fungerar, och var\n- ett ställe där du tappade tråden, blev uttråkad eller tvivlade\n- en fråga\n\nInnan du publicerar den, ta bort varje ord som handlar om författaren och inte om texten. Läs den sedan som om någon hade skickat den till dig. Om du själv skulle vilja sätta dig och skriva efter att ha läst den, tryck på knappen.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Så ger du feedback på en text, med exempel",
  "description": "Så ger du konstruktiv feedback på en berättelse: exempel före och efter, frågor till en testläsare och vad du gör med kommentarerna du får.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik gir du tilbakemelding på en tekst, og slik ber du om den
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'nb', $json${
 "title": "Slik gir du tilbakemelding på en tekst, og slik ber du om den",
 "summary": "Kommentarer som hjelper og kommentarer som ikke gjør det, side om side, og hva du kan spørre om når fortellingen er din.",
 "subtitle": "Hvordan du sier hva du synes på en måte som hjelper, ber om den tilbakemeldingen du trenger, og bestemmer hva du gjør med den etterpå.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "En god tilbakemelding på en fortelling sier hva som skjedde med deg mens du leste, og hvor. *På kjøkkenet sluttet jeg å tro på ham* hjelper den som skriver. *Den er kjempebra* og *den er kjedelig* gjør ikke det, for ingen vet hva de skal gjøre med det mandag morgen.\n\nNår det er din egen fortelling, fungerer det likt, bare andre veien. Still små, tydelige spørsmål, lytt, og bestem så selv.\n\nEn tilbakemelding er ikke en karakter. Det er ett menneske som forteller et annet hva det så fra den andre siden av arket. Den som skriver, kan ikke se det derfra, og derfor er det en så fin gave.",
 "steps": [
  {
   "heading": "Hva Tsjekhov skrev til en yngre forfatter",
   "body": "I 1898 spurte en ung forfatter som het Maksim Gorkij, hva Anton Tsjekhov syntes om fortellingene hans. Tsjekhov svarte i [et brev](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Han begynte med det som var bra, og han sa nøyaktig hvor han hadde følt det: Ved en av fortellingene «kjente jeg faktisk et stikk av misunnelse over at det ikke var jeg som hadde skrevet den».\n\nSå kom han til problemene. Først minnet han Gorkij om at det også var en smakssak. Og deretter var han veldig tydelig.\n\n> De er som en tilskuer i teateret som viser begeistringen sin så uhemmet at han hindrer både seg selv og andre i å lytte.\n\nHan sa også hvor det skjedde: i naturskildringene som avbryter dialogen. Han ønsket at de fikk plass «på to eller tre linjer».\n\nSe på rekkefølgen. Hva som fungerer, hvor, og hvordan det føltes. Så én viktig ting som står i veien, hvor, og hvordan det føltes. Han sier aldri at Gorkij er en dårlig forfatter. Han viser ham et sted på siden.\n\nI det neste brevet skriver Tsjekhov: «De har visst misforstått meg litt.» Selv det brevet trengte altså ett til. Hvis noen tar kommentaren din på feil måte, kan du prøve igjen."
  },
  {
   "heading": "Slik gir du konstruktiv tilbakemelding i tre deler",
   "body": "Hvis du ikke vet hvordan du skal begynne, er denne formen lett å huske.\n\n**1. Noe som fungerer, og hvor.** *Jeg lo da bestemoren betalte drosjen med mynter fra tre land.* Den som skriver, trenger dette like mye som resten. Hvis du ikke sier det, blir det kanskje strøket.\n\n**2. Et sted der du falt av, kjedet deg eller tvilte.** *Når han får brevet, skjønte jeg ikke hvorfor han var sint.* Fortell hva som skjedde med deg, så kan du ikke ta feil.\n\n**3. Et spørsmål.** *Vet han hvem det er fra?* Et spørsmål åpner en dør. Den som skriver, kan gå gjennom den og finne noe bedre enn det du ville ha foreslått.\n\nTre setninger kan være nok. Du trenger ikke å finne alt, og du trenger ikke å vite hvordan det skal rettes opp.\n\nOg hvis du elsket en fortelling og ikke har noe problem med den, så si det. Fortell så hvilken linje du fortsatt husker dagen etter. Det er også en tilbakemelding, og en av de beste."
  },
  {
   "heading": "Eksempler på tilbakemeldinger: før og etter",
   "body": "Her er noen kommentarer som mener det godt, og de samme med litt mer i seg.\n\n**Den er kjempebra!**\nJeg leste den på bussen og kjørte forbi holdeplassen min. Jeg tror det var der hun teller trappetrinnene.\n\n**Begynnelsen er kjedelig.**\nJeg begynte å følge med da hunden kom tilbake. Før det ventet jeg på at noen skulle ville noe.\n\n**Det ville ingen gjort.**\nJeg trodde ikke på at hun ville gi ham nøkkelen så fort. Hun var så forsiktig på siden før.\n\n**Du bruker for mange adjektiver.**\nI hagen fikk jeg så mange farger samtidig at jeg ikke så noen av dem. Jeg likte den blå porten best.\n\n**Jeg ville ha gjort ham til lege.**\nJeg var ikke sikker på hva han gjør om dagene. Er det en hemmelighet?\n\nNå er det et sted i hver av dem, og noen som føler noe der. Den siste handler om den fortellingen forfatteren prøver å skrive, og den første versjonen handlet om din. Det er lurt å sjekke før du trykker på knappen."
  },
  {
   "heading": "Les den som den fortellingen den vil være",
   "body": "Før du sier noe, så spør deg hva den som skriver, prøver å gjøre.\n\nEr det en stille fortelling om to brødre og en båt, trenger den ikke et mord. Er det en morsom fortelling om en vampyr som besvimer når han ser blod, så ikke spør hvordan sykehuset fungerer. Og hvis du aldri liker kjærlighetshistorier, så si det, eller la noen andre lese denne.\n\nDet hjelper også å spørre hvor ferdig den er. Et førsteutkast trenger å få høre hva som er levende i det, og hva som er forvirrende. Kommaene kan vente. Hvis noen forteller at teksten skal til en konkurranse i morgen, er kommaene akkurat det de trenger, og da er det altfor sent å si at midten ikke fungerer.\n\nSnakk om teksten, aldri om personen. *Denne scenen går fort* er noe vi kan se på sammen. *Du har det alltid så travelt* er noe man husker i dusjen."
  },
  {
   "heading": "Slik ber du om tilbakemelding: spørsmål til leserne dine",
   "body": "«Hva synes du?» er et vanskelig spørsmål. De fleste svarer «jeg likte den», fordi de liker deg.\n\nSpør om noe mindre. Disse tre fungerer for nesten hvilken som helst side, og ingen trenger å kunne noe om skriving for å svare.\n\n- Hva vet du nå?\n- Hva vil du vite?\n- Hva tror du skjer videre?\n\nHvis leseren din tror at det var onkelen som gjorde det, og du ville at man skulle stole på ham, har du lært noe som ingen kompliment kunne ha fortalt deg.\n\nDu kan også spørre om én ting som bekymrer deg. *Er det tydelig at dette er en drøm? Hvor hadde du lyst til å slutte å lese?*\n\nOg du har lov til å si hva du ikke vil ha. *Ikke rett skrivefeilene ennå. Jeg vil bare vite om du ville lest videre.* Folk blir som regel lettet, for nå vet de hva jobben deres er."
  },
  {
   "heading": "Hva er en testleser, og hvem skal du spørre?",
   "body": "En som leser fortellingen din før den blir publisert, og forteller hvordan den var, kalles en testleser eller betaleser. En testleser trenger ikke å skrive selv, bare å like den typen fortellinger som du skriver.\n\n**Familie og nære venner** er bra for motet. De vil at du skal være glad, og det gjør dem snille og ikke alltid til så stor hjelp.\n\n**Andre som skriver,** ser hvordan ting er laget. De kan også ha lyst til å lage dem om på sin egen måte.\n\n**De som leser mye i sjangeren din,** merker hvor de hoppet over en side. Lytt veldig nøye til dem.\n\nFem til sju lesere er mer enn nok for en lang fortelling, og to er fint for en kort. Ikke bruk alle samtidig. Man kan bare lese noe for første gang én gang, så spar noen til neste utkast.\n\nAller best fungerer det å lese for hverandre. To som gjør det jevnlig, kaller seg gjerne skrivepartnere. Når du har lett etter stedet der en annens fortelling går sakte, begynner du å se det i din egen."
  },
  {
   "heading": "Hva gjør du med tilbakemeldingene du får?",
   "body": "De kan gjøre vondt, også når de er vennlige. Så gjør ingenting først. Si takk, og ikke forklar hva du mente. Hvis du må forklare det, står det ikke på siden ennå, og det er godt å vite.\n\nVent en dag. Sorter så det du har fått.\n\n- **Ja, selvfølgelig.** Du visste det allerede. Gjør det.\n- **Flere stoppet på samme sted.** Der er det noe, selv om de er uenige om hva det er.\n- **Bare én person sa det.** Prøv det. Blir ikke siden bedre, så la den være.\n- **Det ville blitt en annen fortelling.** Si takk en gang til, og la det gå.\n\nLesere har nesten alltid rett om *hvor* noe er galt, og de tar ofte feil om hvordan det skal rettes opp. Hvis tre personer sier at du skal stryke onkelen, er problemet kanskje at vi møter ham for sent.\n\nDu trenger ikke å bruke noe av det. Det er du som vet hva fortellingen er til for."
  },
  {
   "heading": "Tilbakemelding ved siden av teksten",
   "body": "En kommentar er lettere å bruke når den står ved siden av det den handler om.\n\nPå {{productName}} kan leserne kommentere et helt kapittel eller et enkelt avsnitt. Du kan til og med velge den setningen du mener. Den som har skrevet, åpner teksten og finner *her lo jeg* akkurat der du lo.\n\nVil du ha lesere til din egen fortelling, så gå til [Bytt tilbakemeldinger](/forums/feedback-swap) i forumene. Der leser man hverandres kapitler. Legg ut kapittelet ditt med ett spørsmål, og les en annens først. Det er en vennlig måte å komme inn på, og du får bedre svar.\n\nMed venner fungerer en utskrift og en blyant like godt. Be dem tegne en strek i margen der de hadde lyst til å lese fortere. Du kommer til å bli overrasket over hvor enige de er.\n\nOg hvis en kommentar er ment å såre, er den ikke en tilbakemelding, og du skylder den ikke noe svar. Du kan rapportere den, og et menneske leser rapporten."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "I øvelsen nedenfor skal du kommentere en kort tekst. Her er en tekst av en nybegynner, og én måte å svare på den.\n\n> Innsjøen var blå som en safir og stille som glass og dyp som sorgen. Mika satte seg på brygga. Hun hadde tatt med to brødskiver, selv om hun visste det nå. Hun spiste den ene sakte. Så kastet hun den andre til endene, og hun gråt og gråt fordi hun savnet broren sin så mye.\n\n**Kommentaren**\n\n> Jeg stoppet ved «selv om hun visste det nå». Det er så kort, og jeg kjente det i magen.\n>\n> Innsjøen var tre ting på en gang, og til slutt så jeg den ikke lenger. Jeg likte «stille som glass» best.\n>\n> Når hun kaster brødskiven til endene, skjønte jeg allerede at det var noen som ikke kom. Må du fortelle at hun gråt, eller stoler du på brødskiven?\n\n**Derfor hjelper dette.** Forfatteren vet hvilken linje som skal bli stående, hvor leseren falt av, og at det bare gjelder én setning. Og spørsmålet til slutt lar forfatteren bestemme. Får gråten bli, er det også fint. Det er forfatterens innsjø."
  }
 ],
 "example": {
  "title": "Anton Tsjekhovs brev",
  "author": "Anton Chekhov",
  "text": "Let blant brevene etter det til Gorkij fra desember 1898. Marker med én farge det Tsjekhov roser, og med en annen det han kritiserer. Er det noe i den andre fargen som Gorkij ikke kunne finne på sin egen side? Spør deg så om du ville hatt lyst til å få dette brevet, og hva du ville gjort neste morgen.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "En kommentar som kan brukes",
  "text": "Les et kapittel av noen du ikke kjenner. På {{productName}} trenger du en konto for å lese hele kapittelet og kommentere det. Du kan også ta en side fra en venn.\n\nSkriv en kommentar i tre deler:\n\n- én ting som fungerer, og hvor\n- ett sted der du falt av, kjedet deg eller tvilte\n- ett spørsmål\n\nFør du publiserer den, tar du bort hvert ord som handler om forfatteren og ikke om teksten. Les den så som om noen hadde sendt den til deg. Hvis du selv ville fått lyst til å sette deg og skrive etter å ha lest den, så trykk på knappen.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Slik gir du tilbakemelding på en tekst, med eksempler",
  "description": "Slik gir du konstruktiv tilbakemelding på en fortelling: eksempler før og etter, spørsmål til en testleser og hva du gjør med kommentarene du får.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan giver du feedback på en tekst, og sådan beder du om den
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'da', $json${
 "title": "Sådan giver du feedback på en tekst, og sådan beder du om den",
 "summary": "Kommentarer, der hjælper, og kommentarer, der ikke gør, side om side, og hvad du kan spørge om, når fortællingen er din.",
 "subtitle": "Hvordan du siger, hvad du synes, så det hjælper, beder om den feedback, du har brug for, og bestemmer, hvad du gør med den bagefter.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "God feedback på en fortælling siger, hvad der skete med dig, mens du læste, og hvor. *I køkkenet holdt jeg op med at tro på ham* hjælper den, der skriver. *Den er megagod* og *den er kedelig* gør ikke, for ingen ved, hvad de skal stille op med det mandag morgen.\n\nNår det er din egen fortælling, virker det på samme måde, bare den anden vej. Stil små, tydelige spørgsmål, lyt, og bestem så selv.\n\nFeedback er ikke en karakter. Det er ét menneske, der fortæller et andet, hvad det så fra den anden side af papiret. Den, der skriver, kan ikke se det derfra, og derfor er det sådan en god gave.",
 "steps": [
  {
   "heading": "Hvad Tjekhov skrev til en yngre forfatter",
   "body": "I 1898 spurgte en ung forfatter ved navn Maksim Gorkij, hvad Anton Tjekhov syntes om hans fortællinger. Tjekhov svarede i [et brev](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Han begyndte med det, der var godt, og han sagde præcis, hvor han havde følt det: Ved en af fortællingerne »følte jeg faktisk et stik af misundelse over, at det ikke var mig, der havde skrevet den«.\n\nSå kom han til problemerne. Først mindede han Gorkij om, at det også var en smagssag. Og derefter var han meget tydelig.\n\n> De er som en tilskuer i teatret, der viser sin begejstring så uhæmmet, at han forhindrer både sig selv og andre i at lytte.\n\nHan sagde også, hvor det skete: i de naturbeskrivelser, der afbryder dialogen. Han ønskede, at de kunne være »på to eller tre linjer«.\n\nSe på rækkefølgen. Hvad der virker, hvor, og hvordan det føltes. Så én vigtig ting, der står i vejen, hvor, og hvordan det føltes. Han siger aldrig, at Gorkij er en dårlig forfatter. Han viser ham et sted på siden.\n\nI sit næste brev skriver Tjekhov: »De har vist misforstået mig lidt.« Selv det brev havde altså brug for et til. Hvis nogen tager din kommentar på den forkerte måde, kan du prøve igen."
  },
  {
   "heading": "Sådan giver du konstruktiv feedback i tre dele",
   "body": "Hvis du ikke ved, hvordan du skal begynde, er denne form let at huske.\n\n**1. Noget, der virker, og hvor.** *Jeg grinede, da bedstemoren betalte taxaen med mønter fra tre lande.* Den, der skriver, har lige så meget brug for det her som for resten. Hvis du ikke siger det, bliver det måske strøget.\n\n**2. Et sted, hvor du stod af, kedede dig eller tvivlede.** *Når han får brevet, forstod jeg ikke, hvorfor han var vred.* Fortæl, hvad der skete med dig, så kan du ikke tage fejl.\n\n**3. Et spørgsmål.** *Ved han, hvem det er fra?* Et spørgsmål åbner en dør. Den, der skriver, kan gå igennem den og finde noget bedre end det, du ville have foreslået.\n\nTre sætninger kan være nok. Du behøver ikke at finde alt, og du behøver ikke at vide, hvordan det skal rettes.\n\nOg hvis du elskede en fortælling og ikke har noget problem med den, så sig det. Fortæl så, hvilken linje du stadig husker dagen efter. Det er også feedback, og en af de bedste slags."
  },
  {
   "heading": "Eksempler på feedback: før og efter",
   "body": "Her er nogle kommentarer, der mener det godt, og de samme med lidt mere i sig.\n\n**Den er megagod!**\nJeg læste den i bussen og kørte forbi mit stoppested. Jeg tror, det var der, hvor hun tæller trappetrinene.\n\n**Begyndelsen er kedelig.**\nJeg begyndte at følge med, da hunden kom tilbage. Før det ventede jeg på, at nogen skulle ville noget.\n\n**Det ville ingen gøre.**\nJeg troede ikke på, at hun ville give ham nøglen så hurtigt. Hun var så forsigtig på siden før.\n\n**Du bruger for mange tillægsord.**\nI haven fik jeg så mange farver på én gang, at jeg ikke så nogen af dem. Jeg kunne bedst lide den blå låge.\n\n**Jeg ville have gjort ham til læge.**\nJeg var ikke sikker på, hvad han laver hele dagen. Er det en hemmelighed?\n\nNu er der et sted i hver af dem og nogen, der føler noget dér. Den sidste handler om den fortælling, som forfatteren prøver at skrive, og den første version handlede om din. Det er godt at tjekke, før du trykker på knappen."
  },
  {
   "heading": "Læs den som den fortælling, den gerne vil være",
   "body": "Før du siger noget, så spørg dig selv, hvad den, der skriver, prøver at gøre.\n\nEr det en stille fortælling om to brødre og en båd, har den ikke brug for et mord. Er det en sjov fortælling om en vampyr, der besvimer ved synet af blod, så lad være med at spørge, hvordan hospitalet fungerer. Og hvis du aldrig bryder dig om kærlighedshistorier, så sig det, eller lad en anden læse den her.\n\nDet hjælper også at spørge, hvor færdig den er. En første kladde har brug for at høre, hvad der er levende i den, og hvad der er forvirrende. Kommaerne kan vente. Hvis nogen fortæller, at teksten skal til en konkurrence i morgen, er kommaerne lige det, de har brug for, og så er det alt for sent at sige, at midten ikke virker.\n\nTal om teksten, aldrig om personen. *Den her scene går hurtigt* er noget, vi kan se på sammen. *Du har altid for travlt* er noget, man husker i badet."
  },
  {
   "heading": "Sådan beder du om feedback: spørgsmål til dine læsere",
   "body": "»Hvad synes du?« er et svært spørgsmål. De fleste svarer »jeg kunne godt lide den«, fordi de godt kan lide dig.\n\nSpørg om noget mindre. De her tre virker til næsten enhver side, og ingen behøver at vide noget om at skrive for at svare.\n\n- Hvad ved du nu?\n- Hvad vil du gerne vide?\n- Hvad tror du, der så sker?\n\nHvis din læser tror, at det var onklen, der gjorde det, og du ville have, at man stolede på ham, har du lært noget, som ingen kompliment kunne have fortalt dig.\n\nDu kan også spørge om én ting, der bekymrer dig. *Er det tydeligt, at det her er en drøm? Hvor fik du lyst til at holde op med at læse?*\n\nOg du må gerne sige, hvad du ikke vil have. *Ret ikke stavefejlene endnu. Jeg vil bare vide, om du ville læse videre.* Folk bliver som regel lettede, for nu ved de, hvad deres opgave er."
  },
  {
   "heading": "Hvad er en testlæser, og hvem skal du spørge?",
   "body": "En, der læser din fortælling, før den bliver publiceret, og fortæller, hvordan den var, kaldes en testlæser eller betalæser. En testlæser behøver ikke selv at skrive, kun at kunne lide den slags fortællinger, du skriver.\n\n**Familie og nære venner** er gode for modet. De vil have, at du er glad, og det gør dem søde og ikke altid til så stor hjælp.\n\n**Andre, der skriver,** ser, hvordan ting er lavet. De kan også få lyst til at lave dem om på deres egen måde.\n\n**De, der læser meget i din genre,** opdager, hvor de sprang en side over. Lyt meget nøje til dem.\n\nFem til syv læsere er rigeligt til en lang fortælling, og to er fint til en kort. Brug dem ikke alle på én gang. Man kan kun læse noget for første gang én gang, så gem nogen til den næste kladde.\n\nAllerbedst virker det at læse hinanden. To, der gør det jævnligt, kalder sig gerne skrivemakkere. Når du har ledt efter det sted, hvor en andens fortælling går langsomt, begynder du at se det i din egen."
  },
  {
   "heading": "Hvad gør du med den feedback, du får?",
   "body": "Den kan gøre ondt, også når den er venlig. Så gør ingenting først. Sig tak, og forklar ikke, hvad du mente. Hvis du er nødt til at forklare det, står det ikke på siden endnu, og det er godt at vide.\n\nVent en dag. Sorter så det, du har fået.\n\n- **Ja, selvfølgelig.** Du vidste det allerede. Gør det.\n- **Flere gik i stå samme sted.** Der er noget dér, selv om de er uenige om, hvad det er.\n- **Kun én person sagde det.** Prøv det af. Hvis siden ikke bliver bedre, så lad den være.\n- **Det ville blive en anden fortælling.** Sig tak en gang til, og giv slip på det.\n\nLæsere har næsten altid ret i, *hvor* noget er galt, og de tager tit fejl af, hvordan det skal rettes. Hvis tre personer siger, at du skal stryge onklen, er problemet måske, at vi møder ham for sent.\n\nDu behøver ikke at bruge noget af det. Det er dig, der ved, hvad fortællingen er til for."
  },
  {
   "heading": "Feedback ved siden af teksten",
   "body": "En kommentar er lettere at bruge, når den står ved siden af det, den handler om.\n\nPå {{productName}} kan læserne kommentere et helt kapitel eller et enkelt afsnit. Du kan endda vælge den sætning, du mener. Den, der har skrevet, åbner teksten og finder dit *her grinede jeg* præcis der, hvor du grinede.\n\nVil du have læsere til din egen fortælling, så gå til [Byt feedback](/forums/feedback-swap) i forummerne. Der læser man hinandens kapitler. Læg dit kapitel op med ét spørgsmål, og læs en andens først. Det er en venlig måde at komme ind på, og du får bedre svar.\n\nMed venner virker en udskrift og en blyant lige så godt. Bed dem om at sætte en streg i margenen, hvor de fik lyst til at læse hurtigere. Du bliver overrasket over, hvor enige de er.\n\nOg hvis en kommentar er ment til at såre, er det ikke feedback, og du skylder den ikke noget svar. Du kan rapportere den, og et menneske læser rapporten."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "I øvelsen herunder skal du kommentere en kort tekst. Her er en tekst af en begynder og én måde at svare på den.\n\n> Søen var blå som en safir og stille som glas og dyb som sorgen. Mika satte sig på badebroen. Hun havde taget to madder med, selv om hun godt vidste det nu. Hun spiste langsomt den ene. Så smed hun den anden ud til ænderne, og hun græd og græd, fordi hun savnede sin bror så meget.\n\n**Kommentaren**\n\n> Jeg standsede ved »selv om hun godt vidste det nu«. Det er så kort, og jeg kunne mærke det i maven.\n>\n> Søen var tre ting på én gang, og til sidst så jeg den ikke længere. Jeg kunne bedst lide »stille som glas«.\n>\n> Når hun smider madden ud til ænderne, vidste jeg allerede, at der var en, der ikke kom. Behøver du at fortælle, at hun græd, eller stoler du på madden?\n\n**Derfor hjælper det.** Forfatteren ved, hvilken linje der skal blive stående, hvor læseren stod af, og at det kun gælder én sætning. Og spørgsmålet til sidst lader forfatteren bestemme. Hvis gråden får lov at blive, er det også fint. Det er forfatterens sø."
  }
 ],
 "example": {
  "title": "Anton Tjekhovs breve",
  "author": "Anton Chekhov",
  "text": "Led blandt brevene efter det til Gorkij fra december 1898. Marker med én farve det, Tjekhov roser, og med en anden det, han kritiserer. Er der noget i den anden farve, som Gorkij ikke kunne finde på sin egen side? Spørg så dig selv, om du gerne ville have fået det brev, og hvad du ville have gjort næste morgen.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "En kommentar, der kan bruges",
  "text": "Læs et kapitel af en, du ikke kender. På {{productName}} skal du have en konto for at læse hele kapitlet og kommentere det. Du kan også tage en side fra en ven.\n\nSkriv en kommentar i tre dele:\n\n- én ting, der virker, og hvor\n- ét sted, hvor du stod af, kedede dig eller tvivlede\n- ét spørgsmål\n\nFør du publicerer den, fjerner du hvert ord, der handler om forfatteren og ikke om teksten. Læs den så, som om nogen havde sendt den til dig. Hvis du selv ville få lyst til at sætte dig og skrive efter at have læst den, så tryk på knappen.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Sådan giver du feedback på en tekst, med eksempler",
  "description": "Sådan giver du konstruktiv feedback på en fortælling: eksempler før og efter, spørgsmål til en testlæser, og hvad du gør med de kommentarer, du får.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Feedback zu Texten geben, und wie du selbst welches bekommst
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'de', $json${
 "title": "Feedback zu Texten geben, und wie du selbst welches bekommst",
 "summary": "Kommentare, die helfen, neben solchen, die es nicht tun, und die Fragen, die du stellen kannst, wenn es deine Geschichte ist.",
 "subtitle": "Wie du sagst, was du denkst, damit es hilft, wie du um das Feedback bittest, das du brauchst, und was du danach damit machst.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "Gutes Feedback zu einer Geschichte sagt, was beim Lesen mit dir passiert ist, und wo. *In der Küche habe ich ihm nicht mehr geglaubt* hilft beim Schreiben. *Super!* und *langweilig* helfen nicht, weil niemand weiß, was am Montagmorgen damit anzufangen ist.\n\nBei deiner eigenen Geschichte geht es genauso, nur andersherum. Stell kleine, klare Fragen, hör zu und entscheide dann selbst.\n\nFeedback ist keine Note. Da erzählt ein Mensch einem anderen, was von der anderen Seite des Blattes aus zu sehen war. Beim Schreiben sieht man das nicht, und darum ist es ein so gutes Geschenk.",
 "steps": [
  {
   "heading": "Was Tschechow einem jüngeren Schriftsteller schrieb",
   "body": "1898 fragte ein junger Schriftsteller namens Maxim Gorki Anton Tschechow, was er von seinen Geschichten hielt. Tschechow antwortete in [einem Brief](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Er fing mit dem Guten an, und er sagte genau, wo er es gespürt hatte: Bei einer Geschichte „spürte ich tatsächlich einen Stich von Neid, dass nicht ich sie geschrieben hatte“.\n\nDann kam er zu den Problemen. Zuerst erinnerte er Gorki daran, dass das auch Geschmackssache ist. Und dann wurde er sehr deutlich.\n\n> Sie sind wie ein Zuschauer im Theater, der seine Begeisterung so ungehemmt zeigt, dass er sich selbst und andere am Zuhören hindert.\n\nEr sagte auch, wo es passierte: in den Naturbeschreibungen, die den Dialog unterbrechen. Er wünschte sich, sie stünden „in zwei oder drei Zeilen“.\n\nSieh dir die Reihenfolge an. Was funktioniert, wo, und wie es sich angefühlt hat. Dann eine einzige wichtige Sache, die im Weg steht, wo, und wie sich das angefühlt hat. Er sagt nie, dass Gorki ein schlechter Schriftsteller ist. Er zeigt ihm eine Stelle auf der Seite.\n\nIn seinem nächsten Brief schreibt Tschechow: „Anscheinend haben Sie mich ein wenig missverstanden.“ Selbst dieser Brief brauchte also einen zweiten. Wenn jemand deinen Kommentar falsch versteht, kannst du es noch einmal versuchen."
  },
  {
   "heading": "Konstruktives Feedback in drei Teilen",
   "body": "Wenn du nicht weißt, wie du anfangen sollst: Diese Form ist leicht zu merken.\n\n**1. Etwas, das funktioniert, und wo.** *Ich musste lachen, als die Oma das Taxi mit Münzen aus drei Ländern bezahlt hat.* Wer schreibt, braucht das genauso wie den Rest. Wenn du es nicht sagst, wird es vielleicht gestrichen.\n\n**2. Eine Stelle, an der du den Faden verloren, dich gelangweilt oder gezweifelt hast.** *An der Stelle, wo er den Brief bekommt, habe ich nicht verstanden, warum er wütend war.* Sag, was mit dir passiert ist, dann kannst du nicht falschliegen.\n\n**3. Eine Frage.** *Weiß er, von wem der ist?* Eine Frage macht eine Tür auf. Dahinter findet sich vielleicht etwas Besseres als das, was du vorgeschlagen hättest.\n\nDrei Sätze können genügen. Du musst nicht alles finden, und du musst nicht wissen, wie man es repariert.\n\nUnd wenn du eine Geschichte geliebt hast und nichts daran auszusetzen hast, dann sag das. Sag dann, welche Zeile du am nächsten Tag noch weißt. Auch das ist Feedback, und zwar eine der besten Sorten."
  },
  {
   "heading": "Beispiele für Feedback: vorher und nachher",
   "body": "Hier sind ein paar Kommentare, die es gut meinen, und dieselben noch einmal mit etwas mehr darin.\n\n**Echt super!**\nIch habe es im Bus gelesen und meine Haltestelle verpasst. Ich glaube, das war dort, wo sie die Stufen zählt.\n\n**Der Anfang ist langweilig.**\nAb da, wo der Hund zurückkam, hatte es mich. Davor habe ich darauf gewartet, dass jemand etwas will.\n\n**Das würde niemand machen.**\nIch habe nicht geglaubt, dass sie ihm den Schlüssel so schnell gibt. Auf der Seite davor war sie so vorsichtig.\n\n**Du benutzt zu viele Adjektive.**\nIm Garten bekam ich so viele Farben auf einmal, dass ich keine mehr gesehen habe. Am besten gefiel mir das blaue Tor.\n\n**Ich hätte ihn zum Arzt gemacht.**\nIch war mir nicht sicher, was er den ganzen Tag macht. Ist das ein Geheimnis?\n\nJetzt gibt es in jedem Kommentar eine Stelle und jemanden, der dort etwas empfindet. Beim letzten geht es um die Geschichte, die da jemand zu schreiben versucht, in der ersten Fassung ging es um deine. Das lohnt sich zu prüfen, bevor du auf den Knopf drückst."
  },
  {
   "heading": "Lies sie als die Geschichte, die sie sein will",
   "body": "Bevor du etwas sagst, frag dich, was da jemand zu schreiben versucht.\n\nEine stille Geschichte über zwei Brüder und ein Boot braucht keinen Mord. Bei einer lustigen Geschichte über einen Vampir, der beim Anblick von Blut umkippt, frag nicht, wie das Krankenhaus funktioniert. Und wenn du Liebesgeschichten nie magst, sag das oder lass jemand anderen diese hier lesen.\n\nEs hilft auch, zu fragen, wie fertig der Text ist. Ein erster Entwurf muss hören, was an ihm lebendig ist und was verwirrt. Kommas können warten. Wenn dir jemand sagt, dass der Text morgen zu einem Wettbewerb geht, werden genau die Kommas gebraucht, und es ist viel zu spät für den Hinweis, dass die Mitte nicht funktioniert.\n\nSprich über den Text, nie über die Person. *Diese Szene geht schnell* ist etwas, das wir uns zusammen ansehen können. *Du hast es immer so eilig* ist etwas, das einem unter der Dusche wieder einfällt."
  },
  {
   "heading": "Um Feedback bitten: Fragen an deine Leserinnen und Leser",
   "body": "„Wie findest du es?“ ist eine schwere Frage. Die meisten antworten „Hat mir gefallen“, weil sie dich mögen.\n\nFrag etwas Kleineres. Diese drei passen auf fast jede Seite, und niemand muss etwas vom Schreiben verstehen, um sie zu beantworten.\n\n- Was weißt du jetzt?\n- Was willst du wissen?\n- Was glaubst du, passiert als Nächstes?\n\nWenn jemand beim Lesen glaubt, dass es der Onkel war, und du wolltest, dass man dem Onkel vertraut, hast du etwas erfahren, das dir kein Kompliment verraten hätte.\n\nDu kannst auch nach einer einzigen Sorge fragen. *Ist klar, dass das ein Traum ist? Wo wolltest du aufhören?*\n\nUnd du darfst sagen, was du nicht willst. *Bitte noch keine Rechtschreibung korrigieren. Ich will nur wissen, ob du weiterlesen würdest.* Die meisten sind erleichtert, weil sie jetzt ihre Aufgabe kennen."
  },
  {
   "heading": "Was heißt Testlesen, und wen fragst du?",
   "body": "Wenn jemand deine Geschichte vor der Veröffentlichung liest und dir sagt, wie sie war, heißt das Testlesen oder Betalesen. Selbst schreiben muss man dafür nicht. Man muss nur die Art Geschichten mögen, die du schreibst.\n\n**Familie und enge Freunde** sind gut für den Mut. Sie wollen, dass es dir gut geht. Darum sind sie nett und nicht immer eine Hilfe.\n\n**Andere, die schreiben,** sehen, wie etwas gemacht ist. Manchmal wollen sie es dann auf ihre eigene Art machen.\n\n**Wer viel in deinem Genre liest,** merkt, wo man eine Seite überblättert. Hör da ganz genau hin.\n\nFünf bis sieben Leute reichen gut für eine lange Geschichte, zwei für eine kurze. Verbrauch sie nicht alle auf einmal. Zum ersten Mal lesen kann man etwas nur einmal, also heb dir jemanden für den nächsten Entwurf auf.\n\nAm besten klappt es, wenn man sich gegenseitig liest. Zwei, die das regelmäßig tun, nennt man auch ein Schreibtandem. Wenn du die Stelle gesucht hast, an der eine fremde Geschichte langsam wird, siehst du sie irgendwann auch in deiner eigenen."
  },
  {
   "heading": "Was machst du mit dem Feedback, das du bekommst?",
   "body": "Es kann wehtun, auch wenn es freundlich ist. Tu also erst einmal nichts. Sag Danke und erklär nicht, was du gemeint hast. Wenn du es erklären musst, steht es noch nicht auf der Seite, und das ist gut zu wissen.\n\nWarte einen Tag. Dann sortier, was du hast.\n\n- **Ja, natürlich.** Du wusstest es schon. Mach es.\n- **Mehrere sind an derselben Stelle hängen geblieben.** Da ist etwas, auch wenn sie sich nicht einig sind, was.\n- **Nur eine Person hat es gesagt.** Probier es aus. Wenn die Seite nicht besser wird, lass es.\n- **Es würde eine andere Geschichte daraus machen.** Sag noch einmal Danke und lass es los.\n\nBeim Lesen merkt man fast immer richtig, *wo* etwas nicht stimmt, und liegt oft daneben, wenn es darum geht, wie man es repariert. Wenn drei Leute sagen, du sollst den Onkel streichen, lernen wir ihn vielleicht nur zu spät kennen.\n\nDu musst nichts davon übernehmen. Wofür die Geschichte da ist, weißt du am besten."
  },
  {
   "heading": "Feedback direkt neben dem Text",
   "body": "Ein Kommentar ist leichter zu gebrauchen, wenn er neben dem steht, worum es geht.\n\nAuf {{productName}} kann man ein ganzes Kapitel oder einen einzelnen Absatz kommentieren. Du kannst sogar den Satz auswählen, den du meinst. Dein *Hier musste ich lachen* steht dann genau dort, wo du gelacht hast.\n\nWenn du deine eigene Geschichte lesen lassen willst, geh zu [Feedback tauschen](/forums/feedback-swap) in den Foren. Dort liest man gegenseitig Kapitel. Stell dein Kapitel mit einer Frage ein und lies vorher eins von jemand anderem. So kommst du freundlich an und bekommst bessere Antworten.\n\nIm Freundeskreis tun es auch ein Ausdruck und ein Bleistift. Bitte alle, dort einen Strich an den Rand zu machen, wo sie schneller lesen wollten. Du wirst staunen, wie einig sie sich sind.\n\nUnd wenn ein Kommentar verletzen soll, ist er kein Feedback, und du schuldest ihm keine Antwort. Du kannst ihn melden, und die Meldung liest ein Mensch."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "In der Übung unten kommentierst du einen kurzen Text. Hier ist ein Text von jemandem, der gerade erst anfängt, und eine Möglichkeit, darauf zu antworten.\n\n> Der See war blau wie ein Saphir und still wie Glas und tief wie die Traurigkeit. Mika setzte sich auf den Steg. Sie hatte zwei Brote dabei, obwohl sie es inzwischen wusste. Eins davon aß sie langsam. Dann warf sie das andere den Enten hin, und sie weinte und weinte, weil sie ihren Bruder so sehr vermisste.\n\n**Der Kommentar**\n\n> Bei „obwohl sie es inzwischen wusste“ bin ich hängen geblieben. Das ist so kurz, und ich habe es im Bauch gespürt.\n>\n> Der See war drei Dinge auf einmal, und am Ende habe ich ihn nicht mehr gesehen. „Still wie Glas“ gefiel mir am besten.\n>\n> Als sie das Brot den Enten hinwarf, wusste ich schon, dass jemand nicht kommt. Musst du uns sagen, dass sie weint, oder traust du dem Brot?\n\n**Warum das hilft.** Jetzt ist klar, welche Zeile bleiben sollte, wo beim Lesen der Faden riss und dass es nur um einen Satz geht. Und die Frage am Ende lässt die Entscheidung offen. Wenn das Weinen bleibt, ist das auch in Ordnung. Der See gehört dem Menschen, der ihn geschrieben hat."
  }
 ],
 "example": {
  "title": "Briefe von Anton Tschechow",
  "author": "Anton Chekhov",
  "text": "Such in den Briefen den an Gorki vom Dezember 1898. Markier in einer Farbe, was Tschechow lobt, und in einer anderen, was er kritisiert. Gibt es in der zweiten Farbe etwas, das Gorki auf seiner eigenen Seite nicht finden konnte? Frag dich dann, ob du diesen Brief gern bekommen hättest und was du am nächsten Morgen getan hättest.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "Ein Kommentar, mit dem sich etwas anfangen lässt",
  "text": "Lies ein Kapitel von jemandem, den du nicht kennst. Auf {{productName}} brauchst du ein Konto, um das ganze Kapitel zu lesen und zu kommentieren. Eine Seite aus dem Freundeskreis geht auch.\n\nSchreib einen Kommentar in drei Teilen:\n\n- eine Sache, die funktioniert, und wo\n- eine Stelle, an der du den Faden verloren, dich gelangweilt oder gezweifelt hast\n- eine Frage\n\nStreich vor dem Abschicken jedes Wort, das von der Person handelt und nicht vom Text. Lies ihn dann, als hätte ihn dir jemand geschickt. Wenn du danach selbst gern weiterschreiben würdest, drück auf den Knopf.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Feedback zu Texten geben, mit Beispielen",
  "description": "Konstruktives Feedback zu Geschichten: Beispiele vorher und nachher, Fragen fürs Testlesen und was du mit den Kommentaren machst, die du bekommst.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Donner son avis sur un texte, et savoir en demander un
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'fr', $json${
 "title": "Donner son avis sur un texte, et savoir en demander un",
 "summary": "Des commentaires utiles à côté d’autres qui ne le sont pas, et les questions à poser quand l’histoire est la tienne.",
 "subtitle": "Comment dire ce que tu penses pour que ça serve, comment demander l’avis dont tu as besoin et qu’en faire ensuite.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "Un bon avis sur une histoire dit ce qui t’est arrivé en la lisant, et à quel endroit. *Dans la cuisine, j’ai cessé de le croire*, ça aide. *C’est génial* et *c’est ennuyeux*, non, parce que personne ne sait quoi en faire le lundi matin.\n\nQuand il s’agit de ta propre histoire, c’est pareil dans l’autre sens. Pose de petites questions claires, écoute, puis décide par toi-même.\n\nUn avis n’est pas une note. C’est une personne qui raconte à une autre ce qu’elle a vu depuis l’autre côté de la page. De là où on écrit, on ne peut pas le voir, et c’est pour ça que c’est un si beau cadeau.",
 "steps": [
  {
   "heading": "Ce que Tchekhov écrivit à un auteur plus jeune",
   "body": "En 1898, un jeune auteur nommé Maxime Gorki demanda à Anton Tchekhov ce qu’il pensait de ses histoires. Tchekhov répondit dans [une lettre](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Il commença par ce qui était bon, et il dit exactement où il l’avait senti : devant l’une des histoires, il avait « vraiment éprouvé un pincement de jalousie à l’idée de ne pas l’avoir écrite » lui-même.\n\nPuis il en vint aux problèmes. Il rappela d’abord à Gorki que c’était aussi une affaire de goût. Et ensuite, il fut très clair.\n\n> Vous êtes comme un spectateur au théâtre qui montre son enthousiasme avec si peu de retenue qu’il s’empêche d’écouter, et en empêche les autres.\n\nIl dit aussi où cela se passait : dans les descriptions de la nature qui interrompent le dialogue. Il aurait voulu les voir tenir « en deux ou trois lignes ».\n\nRegarde l’ordre. Ce qui marche, où, et ce que ça fait. Puis une seule chose importante qui gêne, où, et ce que ça fait. Il ne dit jamais que Gorki est un mauvais auteur. Il lui montre un endroit sur la page.\n\nDans la lettre suivante, Tchekhov écrit : « Apparemment, vous m’avez un peu mal compris. » Même cette lettre-là a donc eu besoin d’une deuxième. Si quelqu’un prend mal ton commentaire, tu peux réessayer."
  },
  {
   "heading": "Un avis constructif en trois parties",
   "body": "Si tu ne sais pas par où commencer, cette forme est facile à retenir.\n\n**1. Quelque chose qui marche, et où.** *J’ai ri quand la grand-mère a payé le taxi avec des pièces de trois pays.* Quand on écrit, on a autant besoin de ça que du reste. Si tu ne le dis pas, ce sera peut-être coupé.\n\n**2. Un endroit où tu as perdu le fil, décroché ou douté.** *Quand il reçoit la lettre, je n’ai pas compris pourquoi il était en colère.* Dis ce qui t’est arrivé, et tu ne peux pas te tromper.\n\n**3. Une question.** *Est-ce qu’il sait de qui elle vient ?* Une question ouvre une porte. Derrière, il y a peut-être une idée meilleure que celle que tu aurais proposée.\n\nTrois phrases peuvent suffire. Tu n’as pas besoin de tout trouver, ni de savoir comment réparer.\n\nEt si tu as adoré une histoire sans rien trouver à redire, dis-le. Dis ensuite de quelle ligne tu te souviens encore le lendemain. C’est aussi un avis, et l’un des meilleurs."
  },
  {
   "heading": "Exemples de commentaires : avant et après",
   "body": "Voici quelques commentaires pleins de bonnes intentions, et les mêmes avec un peu plus dedans.\n\n**C’est vraiment super !**\nJe l’ai lu dans le bus et j’ai raté mon arrêt. Je crois que c’était au moment où elle compte les marches.\n\n**Le début est ennuyeux.**\nJ’ai commencé à accrocher quand le chien est revenu. Avant, j’attendais que quelqu’un veuille quelque chose.\n\n**Personne ne ferait ça.**\nJe n’ai pas cru qu’elle lui donnerait la clé si vite. Elle était si prudente à la page d’avant.\n\n**Tu mets trop d’adjectifs.**\nDans le jardin, j’ai reçu tant de couleurs d’un coup que je n’en voyais plus aucune. C’est le portail bleu que j’ai préféré.\n\n**Moi, j’en aurais fait un médecin.**\nJe ne savais pas trop ce qu’il fait de ses journées. C’est un secret ?\n\nMaintenant, chacun montre un endroit, et quelqu’un qui y ressent quelque chose. Le dernier parle de l’histoire que l’autre essaie d’écrire, alors que la première version parlait de la tienne. C’est bon à vérifier avant d’appuyer sur le bouton."
  },
  {
   "heading": "Lis l’histoire pour ce qu’elle veut être",
   "body": "Avant de dire quoi que ce soit, demande-toi ce que ce texte essaie de faire.\n\nSi c’est une histoire calme sur deux frères et un bateau, elle n’a pas besoin d’un meurtre. Si c’est une histoire drôle sur un vampire qui s’évanouit à la vue du sang, ne demande pas comment fonctionne l’hôpital. Et si tu n’aimes jamais les histoires d’amour, dis-le, ou laisse quelqu’un d’autre lire celle-ci.\n\nIl est utile aussi de demander où en est le texte. Un premier jet a besoin d’entendre ce qui est vivant en lui et ce qui n’est pas clair. Les virgules peuvent attendre. Si on te dit que le texte part demain pour un concours, il a justement besoin des virgules, et il est bien trop tard pour annoncer que le milieu ne marche pas.\n\nParle du texte, jamais de la personne. *Cette scène va vite*, on peut regarder ça ensemble. *Tu vas toujours trop vite*, on y repense sous la douche."
  },
  {
   "heading": "Demander un avis : des questions pour celles et ceux qui te lisent",
   "body": "« Tu en penses quoi ? » est une question difficile. La plupart des gens répondent « j’ai bien aimé », parce qu’ils t’aiment bien, toi.\n\nDemande quelque chose de plus petit. Ces trois questions marchent pour presque toutes les pages, et il n’y a pas besoin de s’y connaître en écriture pour y répondre.\n\n- Qu’est-ce que tu sais, maintenant ?\n- Qu’est-ce que tu veux savoir ?\n- À ton avis, qu’est-ce qui va se passer ensuite ?\n\nSi quelqu’un croit que c’est l’oncle le coupable, alors que tu voulais qu’on lui fasse confiance, tu viens d’apprendre une chose qu’aucun compliment n’aurait pu te dire.\n\nTu peux aussi poser une question sur une seule inquiétude. *Est-ce qu’on comprend que c’est un rêve ? À quel endroit avais-tu envie d’arrêter ?*\n\nEt tu as le droit de dire ce que tu ne veux pas. *Ne corrige pas encore l’orthographe, s’il te plaît. Je veux seulement savoir si tu lirais la suite.* En général, ça soulage les gens, parce qu’ils savent enfin ce qu’on attend d’eux."
  },
  {
   "heading": "La bêta-lecture : qu’est-ce que c’est, et à qui demander ?",
   "body": "Quand quelqu’un lit ton histoire avant sa publication et te dit comment c’était, ça s’appelle une bêta-lecture. Pas besoin d’écrire soi-même pour ça. Il suffit d’aimer le genre d’histoires que tu écris.\n\n**La famille et les proches** sont parfaits pour le courage. Ils veulent que tout aille bien pour toi, alors ils sont gentils, et pas toujours utiles.\n\n**Les autres personnes qui écrivent** voient comment les choses sont faites. Elles ont parfois envie de les refaire à leur manière.\n\n**Les gens qui lisent beaucoup dans ton genre** remarquent où ils ont sauté une page. Écoute-les très attentivement.\n\nCinq à sept personnes suffisent largement pour une longue histoire, et deux pour une courte. Ne les sollicite pas toutes d’un coup. On ne peut lire quelque chose pour la première fois qu’une seule fois, alors garde quelqu’un pour la version suivante.\n\nLe mieux, c’est de se lire l’un l’autre. Deux personnes qui le font régulièrement forment un duo de relecture. Quand on a cherché l’endroit où l’histoire de quelqu’un d’autre ralentit, on commence à le voir dans la sienne."
  },
  {
   "heading": "Que faire des avis que tu reçois",
   "body": "Ça peut faire mal, même quand c’est gentil. Alors d’abord, ne fais rien. Dis merci, et n’explique pas ce que tu voulais dire. Si tu dois l’expliquer, ce n’est pas encore sur la page, et c’est bon à savoir.\n\nAttends un jour. Puis trie ce que tu as.\n\n- **Oui, évidemment.** Tu le savais déjà. Fais-le.\n- **Plusieurs personnes ont buté au même endroit.** Il y a quelque chose là, même si elles ne sont pas d’accord sur quoi.\n- **Une seule personne l’a dit.** Essaie. Si la page n’y gagne rien, laisse tomber.\n- **Ça en ferait une autre histoire.** Dis encore merci, et oublie.\n\nEn lisant, on a presque toujours raison sur *l’endroit* où quelque chose cloche, et souvent tort sur la façon de le réparer. Si trois personnes te disent de couper l’oncle, le problème est peut-être qu’on le rencontre trop tard.\n\nRien ne t’oblige à en tenir compte. C’est toi qui sais à quoi sert cette histoire."
  },
  {
   "heading": "Un avis juste à côté du texte",
   "body": "Un commentaire est plus facile à utiliser quand il se trouve à côté de ce dont il parle.\n\nSur {{productName}}, on peut commenter un chapitre entier ou un seul paragraphe. Tu peux même choisir la phrase dont tu parles. En ouvrant son texte, l’auteur ou l’autrice trouve ton *ici, j’ai ri* exactement là où tu as ri.\n\nSi tu veux qu’on lise ta propre histoire, va dans [Échanges d’avis](/forums/feedback-swap), dans les forums. C’est là qu’on lit les chapitres les uns des autres. Publie ton chapitre avec une question, et lis d’abord celui de quelqu’un d’autre. C’est une façon sympathique d’arriver, et tu auras de meilleures réponses.\n\nAvec des amis, une page imprimée et un crayon font la même chose. Demande-leur de tracer un trait dans la marge là où ils avaient envie de lire plus vite. Tu verras, c’est étonnant à quel point ils sont d’accord.\n\nEt si un commentaire est fait pour blesser, ce n’est pas un avis, et tu ne lui dois aucune réponse. Tu peux le signaler, et une vraie personne lira ton signalement."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande de commenter un texte court. Voici un texte de quelqu’un qui débute, et une façon d’y répondre.\n\n> Le lac était bleu comme un saphir et immobile comme du verre et profond comme la tristesse. Mika s’assit sur le ponton. Elle avait apporté deux sandwichs, même si maintenant elle savait. Elle en mangea un, lentement. Puis elle jeta l’autre aux canards, et elle pleura, pleura, parce que son frère lui manquait tellement.\n\n**Le commentaire**\n\n> J’ai fait une pause sur « même si maintenant elle savait ». C’est si court, et je l’ai senti dans le ventre.\n>\n> Le lac était trois choses à la fois, et à la fin je ne le voyais plus. J’ai préféré « immobile comme du verre ».\n>\n> Quand elle jette le sandwich aux canards, je savais déjà que quelqu’un ne viendrait pas. Est-ce que tu as besoin de nous dire qu’elle a pleuré, ou est-ce que tu fais confiance au sandwich ?\n\n**Pourquoi ça aide.** On sait quelle ligne garder, où la lecture s’est perdue, et qu’il s’agit d’une seule phrase. Et la question de la fin laisse le choix. Si les larmes restent, c’est très bien aussi. Le lac appartient à la personne qui l’a écrit."
  }
 ],
 "example": {
  "title": "Lettres d’Anton Tchekhov",
  "author": "Anton Chekhov",
  "text": "Cherche parmi les lettres celle à Gorki de décembre 1898. Marque d’une couleur ce que Tchekhov loue, et d’une autre ce qu’il critique. Y a-t-il dans la deuxième couleur quelque chose que Gorki ne pouvait pas retrouver sur sa propre page ? Demande-toi ensuite si tu aurais aimé recevoir cette lettre, et ce que tu aurais fait le lendemain matin.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "Un commentaire dont on peut se servir",
  "text": "Lis un chapitre de quelqu’un que tu ne connais pas. Sur {{productName}}, il te faut un compte pour lire le chapitre en entier et le commenter. Tu peux aussi prendre une page écrite par un proche.\n\nÉcris un commentaire en trois parties :\n\n- une chose qui marche, et où\n- un endroit où tu as perdu le fil, décroché ou douté\n- une question\n\nAvant de le publier, enlève chaque mot qui parle de la personne et non du texte. Puis lis-le comme si on te l’avait envoyé. S’il te donne envie de te mettre à écrire, appuie sur le bouton.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Donner un avis constructif sur un texte, avec exemples",
  "description": "Donner un avis constructif sur une histoire : exemples avant et après, questions pour une bêta-lecture et que faire des commentaires reçus.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo dar tu opinión sobre un texto y cómo pedirla
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'es', $json${
 "title": "Cómo dar tu opinión sobre un texto y cómo pedirla",
 "summary": "Comentarios que ayudan al lado de otros que no, y las preguntas que puedes hacer cuando la historia es tuya.",
 "subtitle": "Cómo decir lo que piensas de una manera que ayude, cómo pedir la opinión que necesitas y qué hacer después con ella.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "Una buena opinión sobre una historia dice qué te pasó mientras la leías, y dónde. *En la cocina dejé de creerle* ayuda a quien escribe. *Es genial* y *es aburrida* no ayudan, porque nadie sabe qué hacer con eso el lunes por la mañana.\n\nCuando la historia es tuya, funciona igual, pero al revés. Haz preguntas pequeñas y claras, escucha y decide por tu cuenta qué hacer.\n\nUna opinión no es una nota. Es una persona que le cuenta a otra lo que vio desde el otro lado de la página. Quien escribe no puede verlo desde allí, y por eso es tan buen regalo.",
 "steps": [
  {
   "heading": "Lo que Chéjov le escribió a un autor más joven",
   "body": "En 1898, un joven escritor llamado Maksim Gorki le preguntó a Antón Chéjov qué pensaba de sus relatos. Chéjov le respondió en [una carta](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Empezó por lo bueno, y dijo exactamente dónde lo había sentido: con uno de los relatos “sentí de verdad una punzada de envidia por no haberlo escrito yo”.\n\nLuego llegó a los problemas. Primero le recordó a Gorki que eso también era cuestión de gustos. Y después fue muy claro.\n\n> Es usted como un espectador en el teatro que muestra su entusiasmo con tan poca contención que no se deja escuchar a sí mismo ni deja escuchar a los demás.\n\nTambién dijo dónde ocurría: en las descripciones de la naturaleza que interrumpen el diálogo. Le habría gustado verlas “en dos o tres líneas”.\n\nFíjate en el orden. Qué funciona, dónde y qué se siente. Después, una sola cosa importante que estorba, dónde y qué se siente. Nunca dice que Gorki sea un mal escritor. Le enseña un lugar de la página.\n\nEn su carta siguiente, Chéjov escribe: “Por lo visto me ha entendido usted un poco mal”. Así que hasta esa carta necesitó una segunda. Si alguien se toma a mal tu comentario, puedes volver a intentarlo."
  },
  {
   "heading": "Una crítica constructiva en tres partes",
   "body": "Si no sabes cómo empezar, esta forma es fácil de recordar.\n\n**1. Algo que funciona, y dónde.** *Me reí cuando la abuela pagó el taxi con monedas de tres países.* Quien escribe necesita esto tanto como lo demás. Si no se lo dices, puede que lo borre.\n\n**2. Un lugar donde te perdiste, te aburriste o dudaste.** *Cuando recibe la carta, no entendí por qué estaba molesto.* Di lo que te pasó a ti y no puedes equivocarte.\n\n**3. Una pregunta.** *¿Sabe de quién es?* Una pregunta abre una puerta. Quien escribe puede cruzarla y encontrar algo mejor que lo que tú habrías propuesto.\n\nTres frases pueden bastar. No tienes que encontrarlo todo, y no tienes que saber cómo se arregla.\n\nY si una historia te encantó y no le ves ningún problema, dilo. Di después qué línea recuerdas todavía al día siguiente. Eso también es una opinión, y de las mejores."
  },
  {
   "heading": "Ejemplos de comentarios: antes y después",
   "body": "Aquí hay algunos comentarios con buena intención, y los mismos con un poco más dentro.\n\n**¡Es buenísimo!**\nLo leí en el autobús y se me pasó la parada. Creo que fue en la parte en la que ella cuenta los escalones.\n\n**El principio es aburrido.**\nEmpecé a prestar atención cuando volvió el perro. Antes de eso, esperaba a que alguien quisiera algo.\n\n**Nadie haría eso.**\nNo me creí que le diera la llave tan rápido. Era muy precavida en la página anterior.\n\n**Usas demasiados adjetivos.**\nEn el jardín me llegaron tantos colores a la vez que no pude ver ninguno. El que más me gustó fue el portón azul.\n\n**Yo lo habría hecho médico.**\nNo me quedó claro a qué se dedica todo el día. ¿Es un secreto?\n\nAhora en cada uno hay un lugar, y alguien que siente algo allí. El último habla de la historia que la otra persona intenta escribir, y la primera versión hablaba de la tuya. Conviene comprobarlo antes de pulsar el botón."
  },
  {
   "heading": "Léela como la historia que quiere ser",
   "body": "Antes de decir nada, pregúntate qué intenta hacer quien escribe.\n\nSi es una historia tranquila sobre dos hermanos y un barco, no necesita un asesinato. Si es una historia divertida sobre un vampiro que se desmaya cuando ve sangre, no preguntes cómo funciona el hospital. Y si nunca te gustan las historias de amor, dilo, o deja que esta la lea otra persona.\n\nTambién ayuda preguntar qué tan terminada está. Un primer borrador necesita oír qué tiene de vivo y qué confunde. Las comas pueden esperar. Si alguien te cuenta que mañana manda el texto a un concurso, lo que necesita son justo las comas, y ya es demasiado tarde para decirle que la parte central no funciona.\n\nHabla del texto, nunca de la persona. *Esta escena va rápido* es algo que se puede mirar entre dos. *Siempre vas con prisa* es algo que se recuerda en la ducha."
  },
  {
   "heading": "Cómo pedir opiniones: preguntas para quienes te leen",
   "body": "“¿Qué te parece?” es una pregunta difícil. La mayoría responde “me gustó”, porque le caes bien.\n\nPregunta algo más pequeño. Estas tres sirven para casi cualquier página, y nadie necesita saber nada de escritura para responderlas.\n\n- ¿Qué sabes ahora?\n- ¿Qué quieres saber?\n- ¿Qué crees que va a pasar después?\n\nSi alguien cree que fue el tío, y tú querías que se confiara en él, has aprendido algo que ningún elogio podría haberte contado.\n\nTambién puedes preguntar por una sola duda. *¿Se entiende que esto es un sueño? ¿Dónde te dieron ganas de dejarlo?*\n\nY puedes decir lo que no quieres. *Por favor, no corrijas todavía la ortografía. Solo quiero saber si seguirías leyendo.* A la gente suele aliviarle, porque ahora sabe cuál es su tarea."
  },
  {
   "heading": "Qué es la lectura beta y a quién pedírsela",
   "body": "Cuando alguien lee tu historia antes de que se publique y te dice cómo fue, eso se llama lectura beta. No hace falta que escriba. Hace falta que le guste el tipo de historias que escribes tú.\n\n**La familia y las amistades más cercanas** van muy bien para el ánimo. Quieren verte feliz, y por eso son amables y no siempre útiles.\n\n**Otras personas que escriben** ven cómo están hechas las cosas. También puede que quieran hacerlas a su manera.\n\n**La gente que lee mucho de tu género** nota dónde se saltó una página. Escúchala con mucha atención.\n\nCon cinco a siete lectores sobra para una historia larga, y dos están bien para una corta. No los gastes todos a la vez. Algo solo se puede leer por primera vez una vez, así que guarda a alguien para el próximo borrador.\n\nLo que mejor funciona es leerse mutuamente. Dos personas que lo hacen con regularidad forman una pareja de lectura. Cuando has buscado el lugar donde la historia de otra persona se vuelve lenta, empiezas a verlo en la tuya."
  },
  {
   "heading": "Qué hacer con las opiniones que recibes",
   "body": "Pueden doler, incluso cuando son amables. Así que, primero, no hagas nada. Da las gracias y no expliques lo que querías decir. Si tienes que explicarlo, todavía no está en la página, y es bueno saberlo.\n\nEspera un día. Luego ordena lo que tienes.\n\n- **Sí, claro.** Ya lo sabías. Hazlo.\n- **Varias personas se detuvieron en el mismo lugar.** Ahí hay algo, aunque no estén de acuerdo en qué es.\n- **Solo lo dijo una persona.** Pruébalo. Si la página no mejora, déjalo.\n- **Eso la convertiría en otra historia.** Da las gracias otra vez y olvídalo.\n\nQuienes leen casi siempre aciertan en *dónde* falla algo, y a menudo se equivocan en cómo arreglarlo. Si tres personas te dicen que quites al tío, quizá el problema sea que lo conocemos demasiado tarde.\n\nNo tienes que aceptar nada. Eres tú quien sabe para qué es la historia."
  },
  {
   "heading": "Opiniones al lado del texto",
   "body": "Un comentario es más fácil de aprovechar cuando está al lado de aquello de lo que habla.\n\nEn {{productName}} se puede comentar un capítulo entero o un solo párrafo. Hasta puedes elegir la frase a la que te refieres. Quien la escribió abre el texto y encuentra tu *aquí me reí* justo donde te reíste.\n\nSi quieres que alguien lea tu historia, ve a [Intercambio de opiniones](/forums/feedback-swap) en los foros. Es el lugar para leerse los capítulos unos a otros. Publica el tuyo con una pregunta, y lee antes el de otra persona. Es una forma amable de llegar, y recibirás mejores respuestas.\n\nCon amigos, una página impresa y un lápiz hacen lo mismo. Pídeles que tracen una raya en el margen donde tuvieron ganas de leer más rápido. Te sorprenderá cuánto coinciden.\n\nY si un comentario está hecho para herir, no es una opinión, y no le debes ninguna respuesta. Puedes denunciarlo, y una persona leerá la denuncia."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide comentar un texto corto. Aquí hay un texto de alguien que empieza, y una manera de responderle.\n\n> El lago era azul como un zafiro y quieto como el cristal y hondo como la tristeza. Mika se sentó en el muelle. Había llevado dos sándwiches, aunque a esas alturas ya lo sabía. Se comió uno despacio. Luego les tiró el otro a los patos, y lloró y lloró porque extrañaba muchísimo a su hermano.\n\n**El comentario**\n\n> Me detuve en “aunque a esas alturas ya lo sabía”. Es muy corto, y lo sentí en el estómago.\n>\n> El lago era tres cosas a la vez, y al final ya no lo veía. La que más me gustó fue “quieto como el cristal”.\n>\n> Cuando les tira el sándwich a los patos, yo ya sabía que alguien no iba a venir. ¿Necesitas decirnos que lloró, o confías en el sándwich?\n\n**Por qué ayuda.** Quien escribió el texto sabe qué línea conservar, dónde se perdió el lector y que se trata de una sola frase. Y la pregunta del final le deja decidir. Si se queda con el llanto, está bien. El lago es suyo."
  }
 ],
 "example": {
  "title": "Cartas de Antón Chéjov",
  "author": "Anton Chekhov",
  "text": "Busca entre las cartas la que le escribió a Gorki en diciembre de 1898. Marca con un color lo que Chéjov elogia y con otro lo que critica. ¿Hay algo en el segundo color que Gorki no pudiera encontrar en su propia página? Pregúntate después si te habría gustado recibir esa carta, y qué habrías hecho a la mañana siguiente.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "Un comentario que se pueda aprovechar",
  "text": "Lee un capítulo de alguien que no conozcas. En {{productName}} necesitas una cuenta para leer el capítulo entero y comentarlo. También puedes usar una página de alguien que conozcas.\n\nEscribe un comentario en tres partes:\n\n- una cosa que funciona, y dónde\n- un lugar donde te perdiste, te aburriste o dudaste\n- una pregunta\n\nAntes de publicarlo, quita cada palabra que hable de la persona y no del texto. Luego léelo como si alguien te lo hubiera enviado a ti. Si después de leerlo te sentarías a escribir, pulsa el botón.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cómo dar una crítica constructiva sobre un texto, con ejemplos",
  "description": "Cómo dar tu opinión sobre una historia: ejemplos de antes y después, preguntas para una lectura beta y qué hacer con los comentarios que recibes.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come dare un parere su un testo, e come chiederlo
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'it', $json${
 "title": "Come dare un parere su un testo, e come chiederlo",
 "summary": "Commenti utili accanto ad altri che non lo sono, e le domande da fare quando la storia è tua.",
 "subtitle": "Come dire quello che pensi in modo che serva, come chiedere il parere di cui hai bisogno e che cosa farne dopo.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "Un buon parere su una storia dice che cosa ti è successo mentre la leggevi, e dove. *In cucina ho smesso di credergli* aiuta chi scrive. *È bellissima* e *è noiosa* no, perché nessuno sa che cosa farsene il lunedì mattina.\n\nQuando la storia è tua, funziona allo stesso modo, solo al contrario. Fai domande piccole e chiare, ascolta e poi decidi per conto tuo.\n\nUn parere non è un voto. È una persona che racconta a un’altra che cosa ha visto dall’altra parte della pagina. Chi scrive da lì non può vederlo, ed è per questo che è un regalo così bello.",
 "steps": [
  {
   "heading": "Che cosa scrisse Čechov a uno scrittore più giovane",
   "body": "Nel 1898 un giovane scrittore di nome Maksim Gor’kij chiese ad Anton Čechov che cosa pensasse dei suoi racconti. Čechov rispose con [una lettera](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Cominciò da quello che era buono, e disse esattamente dove lo aveva sentito: davanti a uno dei racconti “provai davvero una fitta d’invidia per non averlo scritto io”.\n\nPoi arrivò ai problemi. Prima ricordò a Gor’kij che era anche una questione di gusti. E dopo fu molto chiaro.\n\n> Lei è come uno spettatore a teatro che mostra il suo entusiasmo con così poco ritegno da impedire a sé stesso e agli altri di ascoltare.\n\nDisse anche dove succedeva: nelle descrizioni della natura che interrompono il dialogo. Avrebbe voluto vederle “in due o tre righe”.\n\nGuarda l’ordine. Che cosa funziona, dove, e che effetto fa. Poi una sola cosa importante che intralcia, dove, e che effetto fa. Non dice mai che Gor’kij è un cattivo scrittore. Gli mostra un punto della pagina.\n\nNella lettera successiva Čechov scrive: “A quanto pare mi ha un po’ frainteso”. Perfino quella lettera, quindi, ne ha richiesta una seconda. Se qualcuno prende male il tuo commento, puoi riprovare."
  },
  {
   "heading": "Un parere costruttivo in tre parti",
   "body": "Se non sai da dove cominciare, questa forma è facile da ricordare.\n\n**1. Qualcosa che funziona, e dove.** *Ho riso quando la nonna ha pagato il taxi con monete di tre paesi.* Chi scrive ne ha bisogno quanto del resto. Se non lo dici, magari lo taglia.\n\n**2. Un punto in cui hai perso il filo, provato noia o avuto un dubbio.** *Quando riceve la lettera, non ho capito perché fosse arrabbiato.* Di’ che cosa è successo a te, e non puoi sbagliare.\n\n**3. Una domanda.** *Sa chi gliel’ha mandata?* Una domanda apre una porta. Chi scrive può attraversarla e trovare qualcosa di meglio di quello che avresti proposto tu.\n\nTre frasi possono bastare. Non devi trovare tutto, e non devi sapere come si aggiusta.\n\nE se una storia l’hai amata e non ci trovi nessun problema, dillo. Poi di’ quale riga ti ricordi ancora il giorno dopo. Anche questo è un parere, ed è uno dei migliori."
  },
  {
   "heading": "Esempi di commenti: prima e dopo",
   "body": "Ecco alcuni commenti con buone intenzioni, e gli stessi con qualcosa in più dentro.\n\n**È davvero bellissimo!**\nL’ho letto in autobus e ho saltato la mia fermata. Credo che fosse il punto in cui lei conta i gradini.\n\n**L’inizio è noioso.**\nHo cominciato a seguire quando è tornato il cane. Prima aspettavo che qualcuno volesse qualcosa.\n\n**Nessuno farebbe così.**\nNon ho creduto che gli desse la chiave così in fretta. Nella pagina prima era così prudente.\n\n**Usi troppi aggettivi.**\nNel giardino mi sono arrivati così tanti colori insieme che non ne vedevo nessuno. Quello che mi è piaciuto di più è il cancello azzurro.\n\n**Io l’avrei fatto medico.**\nNon mi era chiaro che cosa faccia tutto il giorno. È un segreto?\n\nAdesso in ognuno c’è un punto preciso, e qualcuno che lì sente qualcosa. L’ultimo parla della storia che l’altra persona sta cercando di scrivere, mentre la prima versione parlava della tua. È una cosa da controllare prima di premere il pulsante."
  },
  {
   "heading": "Leggila come la storia che vuole essere",
   "body": "Prima di dire qualsiasi cosa, chiediti che cosa sta cercando di fare chi scrive.\n\nSe è una storia tranquilla su due fratelli e una barca, non le serve un omicidio. Se è una storia buffa su un vampiro che sviene quando vede il sangue, non chiedere come funziona l’ospedale. E se le storie d’amore non ti piacciono mai, dillo, o lascia che questa la legga qualcun altro.\n\nAiuta anche chiedere a che punto è il testo. Una prima bozza ha bisogno di sapere che cosa in lei è vivo e che cosa confonde. Le virgole possono aspettare. Se qualcuno ti dice che domani manda il testo a un concorso, gli servono proprio le virgole, ed è troppo tardi per dire che la parte centrale non funziona.\n\nParla del testo, mai della persona. *Questa scena va veloce* è una cosa che possiamo guardare insieme. *Hai sempre fretta* è una cosa che torna in mente sotto la doccia."
  },
  {
   "heading": "Come chiedere un parere: domande per chi ti legge",
   "body": "“Che cosa ne pensi?” è una domanda difficile. Quasi tutti rispondono “mi è piaciuto”, perché gli piaci tu.\n\nChiedi qualcosa di più piccolo. Queste tre vanno bene per quasi ogni pagina, e per rispondere non serve sapere niente di scrittura.\n\n- Che cosa sai adesso?\n- Che cosa vuoi sapere?\n- Secondo te che cosa succede dopo?\n\nSe chi legge pensa che sia stato lo zio, e tu volevi che dello zio ci si fidasse, hai imparato una cosa che nessun complimento avrebbe potuto dirti.\n\nPuoi anche chiedere di una sola preoccupazione. *Si capisce che questo è un sogno? Dove ti è venuta voglia di smettere?*\n\nE puoi dire che cosa non vuoi. *Per favore, non correggere ancora l’ortografia. Voglio solo sapere se andresti avanti a leggere.* Di solito le persone si sentono sollevate, perché adesso sanno qual è il loro compito."
  },
  {
   "heading": "Che cos’è un beta reader, e a chi chiedere?",
   "body": "Chi legge la tua storia prima che sia pubblicata e ti dice che effetto fa si chiama beta reader. Non serve che scriva. Serve che gli piaccia il tipo di storie che scrivi tu.\n\n**La famiglia e gli amici stretti** fanno bene al coraggio. Vogliono vederti felice, e questo li rende gentili e non sempre utili.\n\n**Altre persone che scrivono** vedono come sono fatte le cose. A volte vorrebbero anche rifarle a modo loro.\n\n**Chi legge molto nel tuo genere** si accorge di dove ha saltato una pagina. Ascolta con molta attenzione.\n\nDa cinque a sette lettori bastano e avanzano per una storia lunga, e due vanno bene per una breve. Non usarli tutti insieme. Una cosa si può leggere per la prima volta una volta sola, quindi tieni qualcuno per la prossima bozza.\n\nLa cosa che funziona meglio è leggersi a vicenda. Due persone che lo fanno regolarmente si chiamano, in inglese, *critique partners*. Quando hai cercato il punto in cui la storia di qualcun altro rallenta, cominci a vederlo nella tua."
  },
  {
   "heading": "Che cosa fare con i pareri che ricevi",
   "body": "Possono fare male, anche quando sono gentili. Quindi per prima cosa non fare niente. Ringrazia, e non spiegare che cosa intendevi. Se devi spiegarlo, sulla pagina non c’è ancora, ed è utile saperlo.\n\nAspetta un giorno. Poi metti in ordine quello che hai.\n\n- **Sì, certo.** Lo sapevi già. Fallo.\n- **Più persone si sono fermate nello stesso punto.** Lì c’è qualcosa, anche se non sono d’accordo su che cosa.\n- **L’ha detto una persona sola.** Prova. Se la pagina non migliora, lascia stare.\n- **Diventerebbe un’altra storia.** Ringrazia ancora una volta, e lascia perdere.\n\nChi legge ha quasi sempre ragione su *dove* c’è qualcosa che non va, e spesso si sbaglia su come aggiustarlo. Se tre persone ti dicono di togliere lo zio, forse il problema è che lo incontriamo troppo tardi.\n\nNon devi accettare niente per forza. Sei tu a sapere a che cosa serve la storia."
  },
  {
   "heading": "Un parere accanto al testo",
   "body": "Un commento è più facile da usare quando sta accanto alla cosa di cui parla.\n\nSu {{productName}} si può commentare un capitolo intero o un solo paragrafo. Puoi perfino scegliere la frase che intendi. Chi l’ha scritta apre il testo e trova il tuo *qui ho riso* proprio dove hai riso.\n\nSe vuoi che qualcuno legga la tua storia, vai su [Scambio di pareri](/forums/feedback-swap) nei forum. È il posto dove ci si legge i capitoli a vicenda. Pubblica il tuo con una domanda, e prima leggi quello di qualcun altro. È un modo gentile di arrivare, e avrai risposte migliori.\n\nCon gli amici, una pagina stampata e una matita fanno lo stesso lavoro. Chiedi di tracciare una riga sul margine dove avrebbero voluto leggere più in fretta. Ti sorprenderà quanto sono d’accordo.\n\nE se un commento è fatto per ferire, non è un parere, e non gli devi una risposta. Puoi segnalarlo, e la segnalazione la leggerà una persona."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede di commentare un testo breve. Ecco un testo di qualcuno che è agli inizi, e un modo di rispondere.\n\n> Il lago era azzurro come uno zaffiro e immobile come il vetro e profondo come la tristezza. Mika si sedette sul pontile. Aveva portato due panini, anche se ormai lo sapeva. Ne mangiò uno, lentamente. Poi gettò l’altro alle anatre, e pianse e pianse perché suo fratello le mancava tantissimo.\n\n**Il commento**\n\n> Su “anche se ormai lo sapeva” ho fatto una pausa. È così breve, e l’ho sentito nello stomaco.\n>\n> Il lago era tre cose insieme, e alla fine non lo vedevo più. Mi è piaciuto di più “immobile come il vetro”.\n>\n> Quando getta il panino alle anatre, sapevo già che qualcuno non sarebbe venuto. Hai bisogno di dirci che ha pianto, o ti fidi del panino?\n\n**Perché aiuta.** Chi ha scritto il testo sa quale riga tenere, dove chi legge ha perso il filo e che si tratta di una frase sola. E la domanda alla fine lascia aperta la scelta. Se il pianto resta, va bene. Il lago è di chi l’ha scritto."
  }
 ],
 "example": {
  "title": "Lettere di Anton Čechov",
  "author": "Anton Chekhov",
  "text": "Cerca tra le lettere quella a Gor’kij del dicembre 1898. Segna con un colore quello che Čechov loda e con un altro quello che critica. C’è qualcosa nel secondo colore che Gor’kij non potesse trovare sulla sua stessa pagina? Poi chiediti se avresti voluto ricevere questa lettera, e che cosa avresti fatto la mattina dopo.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "Un commento che si può usare",
  "text": "Leggi un capitolo di qualcuno che non conosci. Su {{productName}} ti serve un account per leggere il capitolo intero e commentarlo. Puoi anche usare una pagina scritta da qualcuno che conosci.\n\nScrivi un commento in tre parti:\n\n- una cosa che funziona, e dove\n- un punto in cui hai perso il filo, provato noia o avuto un dubbio\n- una domanda\n\nPrima di pubblicarlo, togli ogni parola che parla della persona e non del testo. Poi leggilo come se qualcuno l’avesse mandato a te. Se dopo averlo letto ti verrebbe voglia di metterti a scrivere, premi il pulsante.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Come dare un parere costruttivo su un testo, con esempi",
  "description": "Come dare un parere costruttivo su una storia: esempi prima e dopo, domande per un beta reader e che cosa fare con i commenti che ricevi.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como dar sua opinião sobre um texto, e como pedir uma
select pg_temp.publish_guide_translation('giving-and-getting-feedback', 'pt', $json${
 "title": "Como dar sua opinião sobre um texto, e como pedir uma",
 "summary": "Comentários que ajudam ao lado de outros que não ajudam, e as perguntas para fazer quando a história é sua.",
 "subtitle": "Como dizer o que você acha de um jeito que ajude, como pedir a opinião de que precisa e o que fazer com ela depois.",
 "area": "edit-and-share",
 "level": "first_steps",
 "order": 2,
 "minutes": 14,
 "intro": "Uma boa opinião sobre uma história diz o que aconteceu com você durante a leitura, e onde. *Na cozinha, parei de acreditar nele* ajuda quem escreve. *É ótima* e *é chata* não ajudam, porque ninguém sabe o que fazer com isso na segunda-feira de manhã.\n\nQuando a história é sua, funciona do mesmo jeito, só que ao contrário. Faça perguntas pequenas e claras, escute e decida por conta própria o que fazer.\n\nUma opinião não é uma nota. É uma pessoa contando a outra o que viu do outro lado da página. Quem escreve não consegue ver isso de onde está, e é por isso que é um presente tão bom.",
 "steps": [
  {
   "heading": "O que Tchékhov escreveu a um autor mais jovem",
   "body": "Em 1898, um jovem escritor chamado Maksim Górki perguntou a Anton Tchékhov o que ele achava dos seus contos. Tchékhov respondeu em [uma carta](/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj). Começou pelo que era bom, e disse exatamente onde tinha sentido isso: diante de um dos contos, “senti de verdade uma pontada de inveja por não ter sido eu a escrever”.\n\nDepois chegou aos problemas. Primeiro, lembrou a Górki que aquilo também era questão de gosto. E então foi muito claro.\n\n> O senhor é como um espectador no teatro que mostra o seu entusiasmo com tão pouca contenção que impede a si mesmo e aos outros de ouvir.\n\nEle também disse onde isso acontecia: nas descrições da natureza que interrompem o diálogo. Gostaria que elas coubessem “em duas ou três linhas”.\n\nRepare na ordem. O que funciona, onde, e a sensação que dá. Depois, uma única coisa importante que atrapalha, onde, e a sensação que dá. Ele nunca diz que Górki é um mau escritor. Mostra a ele um lugar na página.\n\nNa carta seguinte, Tchékhov escreve: “Pelo visto, o senhor me entendeu um pouco mal”. Então até aquela carta precisou de uma segunda. Se alguém levar o seu comentário a mal, você pode tentar de novo."
  },
  {
   "heading": "Uma crítica construtiva em três partes",
   "body": "Se você não sabe como começar, esta forma é fácil de lembrar.\n\n**1. Algo que funciona, e onde.** *Eu ri quando a avó pagou o táxi com moedas de três países.* Quem escreve precisa disso tanto quanto do resto. Se você não contar, talvez seja cortado.\n\n**2. Um lugar em que você se perdeu, se entediou ou duvidou.** *Quando ele recebe a carta, não entendi por que estava com raiva.* Diga o que aconteceu com você, e não há como errar.\n\n**3. Uma pergunta.** *Ele sabe de quem é?* Uma pergunta abre uma porta. Quem escreve pode passar por ela e achar algo melhor do que você teria sugerido.\n\nTrês frases podem bastar. Você não precisa encontrar tudo, e não precisa saber como consertar.\n\nE se você amou uma história e não viu problema nenhum, diga. Depois conte de qual linha ainda se lembra no dia seguinte. Isso também é uma opinião, e das melhores."
  },
  {
   "heading": "Exemplos de comentários: antes e depois",
   "body": "Aqui estão alguns comentários com boa intenção, e os mesmos com um pouco mais dentro.\n\n**Muito bom mesmo!**\nLi no ônibus e passei do meu ponto. Acho que foi na parte em que ela conta os degraus.\n\n**O começo é chato.**\nComecei a prestar atenção quando o cachorro voltou. Antes disso, eu estava esperando alguém querer alguma coisa.\n\n**Ninguém faria isso.**\nNão acreditei que ela fosse dar a chave para ele tão rápido. Ela era tão cuidadosa na página anterior.\n\n**Você usa adjetivos demais.**\nNo jardim, recebi tantas cores de uma vez que não consegui ver nenhuma. Gostei mais do portão azul.\n\n**Eu teria feito dele um médico.**\nNão ficou claro para mim o que ele faz o dia inteiro. É segredo?\n\nAgora cada um tem um lugar, e alguém que sente alguma coisa ali. O último fala da história que a outra pessoa está tentando escrever, e a primeira versão falava da sua. Vale conferir isso antes de apertar o botão."
  },
  {
   "heading": "Leia como a história que ela quer ser",
   "body": "Antes de dizer qualquer coisa, pense no que aquele texto está tentando fazer.\n\nSe é uma história tranquila sobre dois irmãos e um barco, ela não precisa de um assassinato. Se é uma história engraçada sobre um vampiro que desmaia quando vê sangue, não pergunte como o hospital funciona. E se você nunca gosta de histórias de amor, diga isso, ou deixe outra pessoa ler esta.\n\nTambém ajuda perguntar em que fase o texto está. Um primeiro rascunho precisa ouvir o que está vivo nele e o que confunde. As vírgulas podem esperar. Se alguém disser que o texto vai para um concurso amanhã, é justamente das vírgulas que precisa, e já é tarde demais para dizer que o meio não funciona.\n\nFale do texto, nunca da pessoa. *Esta cena passa rápido* é algo que podemos olhar juntos. *Você está sempre com pressa* é algo de que a pessoa vai se lembrar no chuveiro."
  },
  {
   "heading": "Como pedir opinião: perguntas para quem lê você",
   "body": "“O que você acha?” é uma pergunta difícil. A maioria responde “eu gostei”, porque gosta de você.\n\nPergunte algo menor. Estas três servem para quase qualquer página, e ninguém precisa entender de escrita para responder.\n\n- O que você sabe agora?\n- O que você quer saber?\n- O que você acha que vai acontecer depois?\n\nSe quem leu acha que foi o tio, e você queria que todos confiassem nele, você descobriu uma coisa que nenhum elogio poderia contar.\n\nVocê também pode perguntar sobre uma única preocupação. *Dá para entender que isto é um sonho? Onde você teve vontade de parar?*\n\nE pode dizer o que não quer. *Por favor, não corrija a ortografia ainda. Só quero saber se você continuaria lendo.* As pessoas costumam ficar aliviadas, porque agora sabem qual é a tarefa delas."
  },
  {
   "heading": "O que é leitura beta, e a quem pedir?",
   "body": "Quando alguém lê a sua história antes da publicação e conta como foi, isso se chama leitura beta. A pessoa não precisa escrever. Precisa gostar do tipo de história que você escreve.\n\n**A família e os amigos próximos** são ótimos para dar coragem. Eles querem ver você feliz, e por isso são gentis e nem sempre úteis.\n\n**Outras pessoas que escrevem** enxergam como as coisas são feitas. Às vezes também querem fazer do jeito delas.\n\n**Quem lê muito do seu gênero** percebe onde pulou uma página. Escute com muita atenção.\n\nDe cinco a sete leitores são mais do que suficientes para uma história longa, e dois bastam para uma curta. Não use todos de uma vez. Só dá para ler uma coisa pela primeira vez uma vez, então guarde alguém para o próximo rascunho.\n\nO que funciona melhor é um ler o texto do outro. Duas pessoas que fazem isso com frequência formam uma dupla de leitura. Depois de procurar o lugar em que a história de outra pessoa fica lenta, você começa a enxergar isso na sua."
  },
  {
   "heading": "O que fazer com as opiniões que você recebe",
   "body": "Elas podem doer, mesmo quando são gentis. Então, primeiro, não faça nada. Agradeça e não explique o que você quis dizer. Se precisa explicar, ainda não está na página, e é bom saber disso.\n\nEspere um dia. Depois organize o que você tem.\n\n- **Sim, claro.** Você já sabia. Faça.\n- **Várias pessoas pararam no mesmo lugar.** Tem alguma coisa ali, mesmo que elas discordem sobre o que é.\n- **Só uma pessoa disse isso.** Experimente. Se a página não melhorar, deixe para lá.\n- **Isso faria dela outra história.** Agradeça mais uma vez e siga em frente.\n\nQuem lê quase sempre acerta *onde* algo está errado, e muitas vezes erra sobre como consertar. Se três pessoas disserem para cortar o tio, talvez o problema seja que nós o conhecemos tarde demais.\n\nVocê não precisa aceitar nada. É você quem sabe para que serve a história."
  },
  {
   "heading": "Opiniões ao lado do texto",
   "body": "Um comentário é mais fácil de usar quando fica ao lado daquilo de que fala.\n\nNo {{productName}}, dá para comentar um capítulo inteiro ou um único parágrafo. Você pode até escolher a frase de que está falando. Quem escreveu abre o texto e encontra o seu *aqui eu ri* exatamente onde você riu.\n\nSe você quer leitores para a sua história, vá até [Troca de opiniões](/forums/feedback-swap) nos fóruns. É o lugar em que um lê os capítulos do outro. Publique o seu com uma pergunta, e leia antes o de outra pessoa. É um jeito simpático de chegar, e as respostas vão ser melhores.\n\nCom amigos, uma página impressa e um lápis fazem o mesmo. Peça que eles façam um risco na margem onde tiveram vontade de ler mais rápido. Você vai se surpreender com o quanto eles concordam.\n\nE se um comentário foi feito para machucar, não é uma opinião, e você não deve nenhuma resposta a ele. Você pode denunciar, e uma pessoa vai ler a denúncia."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede um comentário sobre um texto curto. Aqui está um texto de alguém que está começando, e um jeito de responder.\n\n> O lago era azul como uma safira e parado como vidro e fundo como a tristeza. Mika se sentou no píer. Ela tinha levado dois sanduíches, embora a essa altura já soubesse. Comeu um deles devagar. Depois jogou o outro para os patos, e chorou e chorou porque sentia muita falta do irmão.\n\n**O comentário**\n\n> Eu parei em “embora a essa altura já soubesse”. É tão curto, e eu senti na barriga.\n>\n> O lago era três coisas ao mesmo tempo, e no fim eu não conseguia mais ver o lago. Gostei mais de “parado como vidro”.\n>\n> Quando ela joga o sanduíche para os patos, eu já sabia que alguém não vinha. Você precisa contar que ela chorou, ou confia no sanduíche?\n\n**Por que isso ajuda.** Quem escreveu sabe qual linha manter, onde a leitura se perdeu e que é só uma frase. E a pergunta no fim deixa a decisão em aberto. Se o choro ficar, tudo bem. O lago é de quem escreveu."
  }
 ],
 "example": {
  "title": "Cartas de Anton Tchékhov",
  "author": "Anton Chekhov",
  "text": "Procure entre as cartas a que ele mandou a Górki em dezembro de 1898. Marque com uma cor o que Tchékhov elogia e com outra o que ele critica. Há alguma coisa na segunda cor que Górki não pudesse encontrar na própria página? Depois pense se você gostaria de ter recebido essa carta, e o que teria feito na manhã seguinte.",
  "link": "/s/letters-of-anton-chekhov-to-his-family-and-friends-tx1cdj"
 },
 "tryIt": {
  "title": "Um comentário que dá para usar",
  "text": "Leia um capítulo de alguém que você não conhece. No {{productName}}, você precisa de uma conta para ler o capítulo inteiro e comentar. Também pode usar uma página de alguém que conhece.\n\nEscreva um comentário em três partes:\n\n- uma coisa que funciona, e onde\n- um lugar em que você se perdeu, se entediou ou duvidou\n- uma pergunta\n\nAntes de publicar, tire cada palavra que fala da pessoa e não do texto. Depois leia como se alguém tivesse mandado o comentário para você. Se depois de ler você se sentaria para escrever, aperte o botão.",
  "minutes": 10
 },
 "related": [
  "editing-your-own-draft",
  "writing-in-chapters",
  "keeping-the-work-yours"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Como fazer uma crítica construtiva de um texto, com exemplos",
  "description": "Como dar sua opinião sobre uma história: exemplos de antes e depois, perguntas para a leitura beta e o que fazer com os comentários que recebe.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum îți faci un obicei din scris care rezistă și într-o săptămână plină
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'ro', $json${
 "title": "Cum îți faci un obicei din scris care rezistă și într-o săptămână plină",
 "summary": "O săptămână de scris completată, un țel destul de mic ca să-l atingi și un drum înapoi după câteva zile sărite.",
 "subtitle": "Cum îți găsești timp de scris, cât de mic poate fi un țel și ce faci după două săptămâni fără niciun cuvânt. Cu un exemplu.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Ca să-ți faci un obicei din scris, alege un moment care există deja în ziua ta, scrie în el ceva foarte mic și întoarce-te după zilele în care n-ai scris. Asta e tot ce-ți trebuie. Cel mai mult contează întoarcerea.\n\nMulți dintre noi credem că scriitorii adevărați se așază în fiecare dimineață la masă, plini de idei. Unii așa fac. Alții scriu într-o mașină parcată, în autobuz sau duminică seara, după ce au spălat vasele, iar în carte nu vede nimeni diferența.\n\nDeci nu trebuie să devii întâi alt om. Trebuie doar să afli când are douăzeci de minute omul care ești deja.",
 "steps": [
  {
   "heading": "Rutina de scris a lui Anthony Trollope: un ceas și o cafea",
   "body": "Anthony Trollope avea o slujbă cu normă întreagă la poștă și, pe lângă ea, a scris zeci de romane. În [autobiografia lui](/s/an-autobiography-xekicv) explică și cum. În fiecare dimineață, la cinci și jumătate, stătea la masă cu ceasul în față și își cerea 250 de cuvinte la fiecare sfert de oră.\n\nSună înspăimântător. Dar uite cum a făcut să se poată.\n\n- **Avea ajutor.** Un servitor bătrân primea niște bani în plus ca să-l trezească și să-i aducă o cafea. Trollope spune că poate îi datorează acelui om mai mult decât oricui.\n- **Începea cu ceva ușor.** „Îmi începeam mereu treaba citind ce lucrasem cu o zi înainte.” Îi lua o jumătate de oră, apoi era din nou în poveste.\n- **Nota ce a făcut.** Pentru fiecare carte ținea un jurnal cu numărul de pagini din fiecare zi.\n- **Termina devreme.** La micul dejun era liber.\n\nMai mergea și la vânătoare, juca și cărți, stătea și cu săptămânile în străinătate. Obiceiul era acolo ca să aibă loc și restul vieții.\n\nDe ceas n-ai nevoie, iar cinci și jumătate e opțional. Cafeaua, în schimb, merită copiată."
  },
  {
   "heading": "Cum îți găsești timp de scris",
   "body": "„Când o să am timp” e o zi care nu vine niciodată. Mai bine te întrebi ce faci deja în fiecare zi fără să te hotărăști pentru asta.\n\nVii acasă de la școală sau de la serviciu. Aștepți să fiarbă apa de paste. Stai în tren. Îți pui telefonul la încărcat. Ia unul dintre momentele astea și pune scrisul imediat după el.\n\n*După ce pun telefonul la încărcat, scriu.*\n\nAcum obiceiul vechi îți amintește de cel nou, iar tu nu mai trebuie să ții minte nimic. În engleză i se spune uneori *habit stacking*, adică obiceiuri puse unul peste altul.\n\nÎncearcă vreo câteva locuri înainte să te hotărăști. Dacă la zece seara dormi deja, scaunul de la zece seara nu e scaunul potrivit, iar asta nu spune nimic despre talentul tău. Observă unde uiți să te uiți la ceas. Acolo e locul tău.\n\nȘi spune-le celor cu care locuiești. „Scriu până la opt” merge mai bine decât o ușă închisă pe care n-o înțelege nimeni."
  },
  {
   "heading": "Câte cuvinte ar trebui să scrii pe zi?",
   "body": "Mai puține decât crezi. Alege ceva atât de mic, încât să-l poți face și într-o zi proastă, cu nasul înfundat.\n\n- trei rânduri\n- zece minute\n- o replică\n- 100 de cuvinte, cam o treime de pagină de carte\n\nPare o prostie, dar merge, din două motive. În fața a trei rânduri nu ține nicio scuză. Iar după ce ai scris trei, ești tot acolo, cu pixul în mână, și de multe ori al patrulea vine singur.\n\nÎntr-o zi bună, scrie oricât vrei. Doar să nu ridici țelul din cauza asta. Țelul cel mic e pentru zilele proaste.\n\nCifrele cresc mai repede decât te-ai aștepta. O sută de cuvinte, patru zile pe săptămână, înseamnă peste 20.000 de cuvinte într-un an. Asta e o carte scurtă sau zece povești lungi, făcute din bucățele pe care nu le-a observat nimeni."
  },
  {
   "heading": "Un program de scris pe o săptămână, completat",
   "body": "Uite cum ar putea arăta săptămâna cuiva care are 16 ani, merge la școală și are un frate mai mic. Planul e de patru zile, după cină, zece minute.\n\n- **Luni:** 12 minute. Vlad ajunge la magazin. 140 de cuvinte.\n- **Marți:** nimic. Mâine test la mate.\n- **Miercuri:** 10 minute. Am recitit doar ce-am scris luni și am făcut din câine o pisică.\n- **Joi:** 25 de minute! A mințit-o. Nu știam că o să facă asta. 380 de cuvinte.\n- **Vineri:** nimic. Zi de naștere.\n- **Sâmbătă:** 4 minute pe telefon, în autobuz. Am notat ce zicea femeia de lângă mine.\n- **Duminică:** nimic. Am uitat.\n\nE o săptămână bună? Da. Are patru zile de scris, 520 de cuvinte de poveste, o pisică și o frază furată.\n\nUită-te la miercuri și la sâmbătă. Să recitești și să schimbi ceva înseamnă să scrii. La fel și să asculți în autobuz. Dacă numeri doar cuvintele noi, o să crezi că n-ai reușit tocmai în zilele astea două, iar fără miercuri n-ar mai fi fost nicio joi."
  },
  {
   "heading": "Ce faci după ce ai sărit o zi sau o lună",
   "body": "O să sari zile. Ni se întâmplă tuturor și nu strică nimic. Într-un studiu de la University College London, din 2009, oamenii au avut nevoie în medie de vreo 66 de zile până când un obicei nou li s-a părut automat. Unora le-au trebuit mult mai multe, altora mult mai puține. O singură zi sărită nu schimba mare lucru.\n\nCe îi oprește pe oameni e ce simt după aceea. *Am stricat tot. Trebuie să recuperez. O iau de la capăt, serios, în ianuarie.*\n\nAșa că pregătește-ți un drum înapoi înainte să ai nevoie de el.\n\n- Nu recupera nimic. Cuvintele de ieri s-au dus, iar ziua de azi are nevoie doar de ale ei.\n- În prima zi de după, fă mai puțin decât de obicei. O propoziție.\n- Citește ultima pagină care ți-a plăcut și schimbă un cuvânt în ea. Gata, ești iar înăuntru.\n\nDacă a trecut o lună, spune-i cuiva povestea sau spune-i-o telefonului, în două minute. O să auzi ce te mai interesează, iar de acolo mergi mai departe.\n\nȘi o pauză poate face parte din muncă. Nimeni nu trebuie să scrie într-o săptămână cu examene sau într-una tristă."
  },
  {
   "heading": "Lasă ceva și pentru mâine",
   "body": "Greul e aproape mereu în primele trei minute. De ele te poți ocupa cu o zi înainte.\n\n**Oprește-te la mijloc.** Lasă pixul jos cât încă știi ce urmează. Unii se opresc chiar și în mijlocul unei propoziții.\n\n**Lasă-ți un bilet.** Ceva de felul: *Ea deschide cutia. E goală, dar miroase a portocale.*\n\n**Lasă pagina deschisă.** Pe birou, pe ecran, oriunde treci pe lângă ea.\n\nDacă scrii pe capitole și te citesc oameni, mai e ceva care te trage înapoi. Cineva așteaptă. Alege o zi pe care o poți ține și într-o lună proastă, chiar dacă e doar o duminică din patru, și ține un capitol de rezervă pentru săptămâna în care merge totul prost. Cititorii iartă încetineala. Mai greu le e să te urmărească atunci când nu știu niciodată când vine următorul."
  },
  {
   "heading": "Ține socoteala, dacă îți place să numeri",
   "body": "Unora le place la nebunie să vadă cum crește un șir de bife. Ajung un calendar de hârtie și un pix. Trollope avea jurnalul lui.\n\nPe {{productName}} poți alege în câte zile pe săptămână vrei să scrii. Mergi la Setări, apoi la Citire și aspect, și caută „Zile de scris”. O zi se pune la socoteală când salvezi cuvinte noi și o vezi doar tu. O zi în care doar recitești sau tai nu se numără acolo, dar tot zi de scris e. Ți se cer zile, așa că trei rânduri valorează cât trei pagini.\n\nAlege mai puține zile decât ți-ai dori. Dacă spui trei și scrii în patru, duminica o să fie minunată. Dacă spui șapte și scrii în patru, o să fi scris exact la fel de mult și o să-ți pară rău.\n\nIar dacă număratul te agită, nu număra. Unii scriu cel mai bine când nu ține nimeni socoteala, nici măcar ei. Obiceiul e acolo ca să te aducă la pagină. Dacă cifra începe să conteze mai mult decât povestea, uită de ea o vreme."
  },
  {
   "heading": "Când o rutină de scris nu e pentru tine",
   "body": "Nu toată lumea lucrează în bucățele, zi de zi. Unii nu scriu nimic săptămâni întregi, apoi dispar într-o poveste tot weekendul. Dacă așa termini lucrurile, și ăsta e un obicei, cu un puls mai lent. Ai grijă de weekendurile acelea.\n\nDacă nu poți scrie la o oră fixă, fiindcă zilele tale nu seamănă niciodată între ele, folosește un semnal în locul ceasului. Un cântec. O cană. Același colț din bibliotecă. După o vreme, cântecul știe pentru ce e.\n\nDacă greu e să scrii fără companie, așază-te lângă cineva. Doi oameni, douăzeci de minute, fără vorbă, apoi fiecare citește un rând cu voce tare. Asta se cheamă sprint de scris.\n\nSchimbă felul în care faci când nu mai merge. Un obicei e doar o potecă pe care ai mers atât de des, încât o găsești și pe întuneric. Poți oricând să bătătorești alta."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere un plan și apoi o săptămână. Completează-l pe al tău înainte să-l citești pe al altcuiva. Ăsta e al unui tată cu doi copii, care livrează colete cu duba.\n\n**După ce anume?** După ce parchez duba și înainte să cobor.\n\n**Cât de mic?** Cinci rânduri, pe telefon.\n\n**Câte zile?** Trei.\n\n**Drumul meu înapoi:** un rând despre ceva ce am văzut azi.\n\n**Ce s-a întâmplat:** Luni, cinci rânduri. Marți, m-a sunat soția, nimic. Miercuri, am rămas o jumătate de oră în dubă și s-a topit înghețata. Vineri, un rând: *O femeie a semnat pentru un colet și l-a luat în brațe.*\n\n**Ce schimb:** fără înghețată miercurea. Și vreau să știu ce era în colet.\n\nI-au ieșit trei zile, exact cum își propusese. Dar la ultimul rând trebuie să te uiți. Obiceiul i-a dat un minut de scris vineri, iar în minutul acela a găsit o poveste."
  }
 ],
 "example": {
  "title": "O autobiografie",
  "author": "Anthony Trollope",
  "text": "Citește capitolul 7, unde Trollope explică jurnalul pe care îl ținea pentru fiecare carte. Observă ce face după ce a fost leneș o zi sau două. Apoi hotărăște cât din asta ai vrea în viața ta. E foarte sever și se distrează mai mult decât recunoaște.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "O săptămână",
  "text": "Scrie patru rânduri scurte.\n\n- După ce anume scriu?\n- Cât de mic e?\n- Câte zile săptămâna asta?\n- Care e drumul meu înapoi când sar una?\n\nApoi ține-te de plan o săptămână și notează câte un rând pentru fiecare zi, și pentru zilele în care n-a fost nimic.\n\nÎn ultima zi, schimbă un singur lucru în plan. Fă-l mai ușor, nu mai greu.\n\nDacă vrei să începi chiar acum, pune un cronometru la zece minute și începe o poveste pe {{productName}}, cu un cont gratuit. Gata, ziua de luni e făcută.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum îți faci un obicei din scris: o săptămână model, țeluri mici",
  "description": "Cum îți faci un obicei din scris: îți găsești timp, îți pui un țel zilnic mic, vezi o săptămână model și te întorci după câteva zile sărite.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så får du en skrivvana som överlever en hektisk vecka
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'sv', $json${
 "title": "Så får du en skrivvana som överlever en hektisk vecka",
 "summary": "En ifylld skrivvecka, ett mål som är litet nog att hålla och en väg tillbaka när du har missat några dagar.",
 "subtitle": "Så hittar du tid att skriva, så litet kan ett mål vara och så gör du efter två veckor utan ett ord. Med en vecka ifylld.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Vill du få en skrivvana? Välj en stund som redan finns i din dag, skriv något mycket litet i den och kom tillbaka efter dagarna då det inte blev av. Det är hela saken. Att komma tillbaka är det viktigaste.\n\nMånga av oss tror att riktiga författare sätter sig varje morgon med huvudet fullt av idéer. Några gör det. Andra skriver i en parkerad bil, på bussen eller på söndagskvällar när disken är klar, och ingen kan se skillnaden i boken.\n\nSå du behöver inte bli en annan människa först. Du behöver bara ta reda på när den du redan är har tjugo minuter.",
 "steps": [
  {
   "heading": "Anthony Trollopes skrivrutin: en klocka och en kopp kaffe",
   "body": "Anthony Trollope arbetade heltid på posten och skrev dussintals romaner vid sidan av. I [sin självbiografi](/s/an-autobiography-xekicv) förklarar han hur. Klockan halv sex varje morgon satt han vid bordet med fickuret framför sig, och han krävde 250 ord av sig själv varje kvart.\n\nDet låter skrämmande. Men se hur han gjorde det möjligt.\n\n- **Han hade hjälp.** En gammal tjänare fick extra betalt för att väcka honom och komma med kaffet. Trollope säger att han kanske har den mannen att tacka för mer än någon annan.\n- **Han började med något lätt.** ”Jag började alltid mitt arbete med att läsa det jag hade skrivit dagen före.” Det tog en halvtimme, och sedan var han inne i berättelsen igen.\n- **Han skrev upp vad han gjorde.** För varje bok förde han dagbok över hur många sidor det blev varje dag.\n- **Han var klar tidigt.** Vid frukosten var han ledig.\n\nHan jagade också, spelade kort och var utomlands i veckor. Vanan fanns där för att han skulle hinna med resten av livet också.\n\nDu behöver ingen klocka på bordet, och halv sex är frivilligt. Kaffet är värt att ta efter."
  },
  {
   "heading": "Så hittar du tid att skriva",
   "body": "”När jag får tid” är en dag som aldrig kommer. En bättre fråga är vad du redan gör varje dag utan att bestämma dig för det.\n\nDu kommer hem från skolan eller jobbet. Du väntar på att pastavattnet ska koka. Du sitter på ett tåg. Du laddar telefonen. Ta en av de stunderna och lägg skrivandet precis efter.\n\n*När jag har satt telefonen på laddning skriver jag.*\n\nNu påminner den gamla vanan dig om den nya, och du behöver inte komma ihåg någonting. På engelska kallas det ibland *habit stacking*, att stapla vanor.\n\nProva några ställen innan du bestämmer dig. Om du sover klockan tio på kvällen är stolen klockan tio fel stol, och det säger ingenting om din talang. Lägg märke till var du glömmer att titta på klockan. Där är din plats.\n\nOch berätta för dem du bor med. ”Jag skriver till åtta” fungerar bättre än en stängd dörr som ingen förstår."
  },
  {
   "heading": "Hur många ord ska man skriva om dagen?",
   "body": "Färre än du tror. Välj något så litet att du skulle klara det en dålig dag, med en förkylning.\n\n- tre rader\n- tio minuter\n- en replik\n- 100 ord, ungefär en tredjedels boksida\n\nDet ser löjligt ut, och det fungerar av två skäl. Det går inte att hitta en ursäkt för att slippa tre rader. Och när du har skrivit tre sitter du där med pennan i handen, och en fjärde kommer ofta av sig själv.\n\nEn bra dag skriver du så mycket du vill. Höj bara inte målet för det. Det lilla målet är till för de dåliga dagarna.\n\nSiffrorna växer snabbare än man tror. Hundra ord, fyra dagar i veckan, blir mer än 20 000 ord på ett år. Det är en kort bok eller tio långa berättelser, gjorda av små bitar som ingen lade märke till."
  },
  {
   "heading": "Ett skrivschema för en vecka, ifyllt",
   "body": "Så här kan en vecka se ut för någon som är 16, går i skolan och har en lillebror. Planen är fyra dagar, efter middagen, tio minuter.\n\n- **Måndag:** 12 minuter. Milo kommer fram till affären. 140 ord.\n- **Tisdag:** ingenting. Matteprov i morgon.\n- **Onsdag:** 10 minuter. Läste bara om måndagen och gjorde hunden till en katt.\n- **Torsdag:** 25 minuter! Han ljög för henne. Jag visste inte att han skulle göra det. 380 ord.\n- **Fredag:** ingenting. Födelsedag.\n- **Lördag:** 4 minuter på telefonen, på bussen. Skrev upp vad kvinnan bredvid mig sa.\n- **Söndag:** ingenting. Glömde.\n\nÄr det en bra vecka? Ja. Den har fyra skrivdagar, 520 ord berättelse, en katt och en stulen mening.\n\nTitta på onsdagen och lördagen. Att läsa och ändra något är att skriva. Det är det också att lyssna på bussen. Om du bara räknar nya ord kommer du att tro att du misslyckades just de två dagarna, och utan onsdagen hade torsdagen inte blivit av."
  },
  {
   "heading": "Så gör du när du har missat en dag, eller en månad",
   "body": "Du kommer att missa dagar. Det händer oss alla, och det förstör ingenting. I en studie vid University College London 2009 behövde deltagarna i genomsnitt ungefär 66 dagar innan en ny vana kändes automatisk. Några behövde mycket längre tid, andra mycket kortare. En missad dag gjorde ingen större skillnad.\n\nDet som får folk att sluta är känslan efteråt. *Nu har jag förstört det. Jag måste ta igen det. Jag börjar om ordentligt i januari.*\n\nSå ha en väg tillbaka redo innan du behöver den.\n\n- Ta inte igen något. Gårdagens ord är borta, och dagen i dag behöver bara sina egna.\n- Gör första dagen tillbaka mindre än vanligt. En mening.\n- Läs den senaste sidan du tyckte om och ändra ett ord i den. Nu är du inne igen.\n\nHar det gått en månad kan du berätta historien för någon, eller för din telefon, på två minuter. Du hör vad som fortfarande intresserar dig, och det är där du ska fortsätta.\n\nEn paus kan också vara en del av arbetet. Ingen måste skriva sig igenom en vecka med prov, eller en sorgsen vecka."
  },
  {
   "heading": "Lämna något till i morgon",
   "body": "Det svåraste är för det mesta de tre första minuterna. Dem kan du ta hand om dagen före.\n\n**Sluta mitt i.** Lägg ifrån dig pennan medan du fortfarande vet vad som kommer sedan. En del slutar till och med mitt i en mening.\n\n**Lämna en lapp till dig själv.** Till exempel: *Hon öppnar asken. Den är tom, men den luktar apelsin.*\n\n**Låt sidan ligga framme.** På skrivbordet, på skärmen, där du brukar gå förbi.\n\nOm du skriver i kapitel och folk följer med finns det en sak till som drar i dig. Någon väntar. Välj en dag som du kan hålla även en dålig månad, om det så bara är var fjärde söndag, och ha ett kapitel i reserv till veckan då allt går fel. Läsare förlåter att det går långsamt. Det är svårare att följa med när man aldrig vet när nästa kapitel kommer."
  },
  {
   "heading": "Räkna dagarna, om du gillar att räkna",
   "body": "En del älskar att se en rad med kryss växa. Det räcker med en papperskalender och en penna. Trollope hade sin dagbok.\n\nPå {{productName}} kan du välja hur många dagar i veckan du vill skriva. Gå till Inställningar, sedan Läsning och utseende, och leta efter ”Skrivdagar”. En dag räknas när du sparar nya ord, och det är bara du som ser det. En dag när du bara läser eller stryker räknas inte där, men den är en skrivdag ändå. Inställningen frågar efter dagar, så tre rader är värda lika mycket som tre sidor.\n\nVälj färre dagar än du hoppas på. Säger du tre och skriver fyra känns söndagen underbar. Säger du sju och skriver fyra har du skrivit exakt lika mycket och mår dåligt över det.\n\nOch om det gör dig nervös att räkna, låt bli. En del skriver bäst när ingen håller räkningen, inte ens de själva. Vanan är till för att ta dig till sidan. Om siffran börjar bli viktigare än berättelsen kan du strunta i den ett tag."
  },
  {
   "heading": "När en skrivrutin inte är din grej",
   "body": "Alla arbetar inte i små dagliga bitar. En del skriver ingenting på flera veckor och försvinner sedan in i en berättelse en hel helg. Om du blir klar med saker på det sättet är det också en vana, med långsammare puls. Var rädd om de helgerna.\n\nOm du inte kan skriva på en fast tid för att dagarna aldrig är sig lika, använd en signal i stället för klockan. En låt. En mugg. Samma hörn på biblioteket. Efter ett tag vet låten vad den är till för.\n\nOm det svåra är att skriva ensam, sätt dig med någon. Två personer, tjugo minuter, inget prat, och sedan läser var och en upp en rad. Det brukar kallas en skrivsprint.\n\nÄndra ditt sätt när det slutar fungera. En vana är bara en stig som du har gått så ofta att du hittar den i mörkret. Du kan alltid gå upp en ny."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför går ut på att göra en plan och sedan en vecka. Fyll i din egen innan du läser någon annans. Den här tillhör en tvåbarnspappa som kör budbil.\n\n**Efter vad?** När jag har parkerat bilen, innan jag kliver ur.\n\n**Hur litet?** Fem rader, i telefonen.\n\n**Hur många dagar?** Tre.\n\n**Min väg tillbaka:** en rad om något jag har sett i dag.\n\n**Så gick det:** Måndag, fem rader. Tisdag, min fru ringde, ingenting. Onsdag, jag satt kvar i bilen i en halvtimme, och glassen smälte. Fredag, en rad: *En kvinna kvitterade ut ett paket och kramade det.*\n\n**Det här ändrar jag:** ingen glass på onsdagar. Och jag vill veta vad som låg i paketet.\n\nDet blev tre dagar, precis som han hade planerat. Men det är den sista raden du ska titta på. Vanan gav honom en minuts skrivande på fredagen, och i den hittade han en berättelse."
  }
 ],
 "example": {
  "title": "En självbiografi",
  "author": "Anthony Trollope",
  "text": "Läs kapitel 7, där Trollope förklarar dagboken han förde för varje bok. Lägg märke till vad han gör när han har varit lat en dag eller två. Bestäm sedan hur mycket av det du vill ha i ditt eget liv. Han är mycket sträng, och han har roligare än han erkänner.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "En vecka",
  "text": "Skriv fyra korta rader.\n\n- Efter vad ska jag skriva?\n- Hur litet är det?\n- Hur många dagar den här veckan?\n- Vad är min väg tillbaka när jag missar en?\n\nFölj sedan planen i en vecka, och skriv en rad för varje dag, också för dagarna då det inte blev något.\n\nDen sista dagen ändrar du en sak i planen. Gör den lättare, inte svårare.\n\nVill du börja på en gång? Ställ en timer på tio minuter och börja på en berättelse på {{productName}} med ett gratis konto. Då är måndagen klar.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Så får du en skrivvana: en vecka som exempel och små mål",
  "description": "Så skapar du en skrivvana: hitta tid att skriva, sätt ett litet dagligt mål, se en vecka som exempel och kom tillbaka när du har missat några dagar.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik får du en skrivevane som overlever en travel uke
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'nb', $json${
 "title": "Slik får du en skrivevane som overlever en travel uke",
 "summary": "En utfylt skriveuke, et mål som er lite nok til å holde, og en vei tilbake når du har hoppet over noen dager.",
 "subtitle": "Slik finner du tid til å skrive, så lite kan et mål være, og dette gjør du etter to uker uten et ord. Med én uke fylt ut.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Vil du få en skrivevane? Velg en stund som allerede finnes i dagen din, skriv noe veldig lite i den, og kom tilbake etter dagene da det ikke ble noe av. Det er alt som skal til. Det viktigste er å komme tilbake.\n\nMange av oss tror at ordentlige forfattere setter seg ned hver morgen med hodet fullt av ideer. Noen gjør det. Andre skriver i en parkert bil, på bussen eller på søndagskvelder når oppvasken er tatt, og ingen kan se forskjellen i boka.\n\nSå du trenger ikke bli et annet menneske først. Du trenger bare å finne ut når den du allerede er, har tjue minutter.",
 "steps": [
  {
   "heading": "Anthony Trollopes skriverutine: et ur og en kopp kaffe",
   "body": "Anthony Trollope hadde full jobb i postvesenet og skrev dusinvis av romaner ved siden av. I [selvbiografien sin](/s/an-autobiography-xekicv) forklarer han hvordan. Halv seks hver morgen satt han ved bordet med uret foran seg, og han krevde 250 ord av seg selv hvert kvarter.\n\nDet høres skremmende ut. Men se hvordan han gjorde det mulig.\n\n- **Han hadde hjelp.** En gammel tjener fikk ekstra betalt for å vekke ham og komme med kaffen. Trollope sier at han kanskje skylder den mannen mer enn noen annen.\n- **Han begynte med noe lett.** «Jeg begynte alltid arbeidet med å lese det jeg hadde skrevet dagen før.» Det tok en halvtime, og så var han inne i fortellingen igjen.\n- **Han skrev ned hva han gjorde.** For hver bok førte han dagbok over hvor mange sider det ble hver dag.\n- **Han var tidlig ferdig.** Ved frokost hadde han fri.\n\nHan gikk også på jakt, spilte kort og var i utlandet i ukevis. Vanen var der for at han skulle få tid til resten av livet også.\n\nDu trenger ikke uret, og halv seks er frivillig. Kaffen er verdt å ta etter."
  },
  {
   "heading": "Slik finner du tid til å skrive",
   "body": "«Når jeg får tid» er en dag som aldri kommer. Et bedre spørsmål er hva du allerede gjør hver dag uten å bestemme deg for det.\n\nDu kommer hjem fra skolen eller jobben. Du venter på at pastavannet skal koke. Du sitter på toget. Du lader telefonen. Ta en av disse stundene, og legg skrivingen rett etter.\n\n*Når jeg har satt telefonen til lading, skriver jeg.*\n\nNå minner den gamle vanen deg om den nye, og du trenger ikke huske noe som helst. På engelsk kalles dette av og til *habit stacking*, å stable vaner.\n\nPrøv noen steder før du bestemmer deg. Hvis du sover klokka ti om kvelden, er stolen klokka ti feil stol, og det sier ingenting om talentet ditt. Legg merke til hvor du glemmer å se på klokka. Der er plassen din.\n\nOg si det til dem du bor sammen med. «Jeg skriver til åtte» virker bedre enn en lukket dør som ingen forstår."
  },
  {
   "heading": "Hvor mange ord bør du skrive om dagen?",
   "body": "Færre enn du tror. Velg noe som er så lite at du kunne klart det på en dårlig dag, med forkjølelse.\n\n- tre linjer\n- ti minutter\n- én replikk\n- 100 ord, omtrent en tredjedel av en bokside\n\nDet ser tullete ut, og det virker av to grunner. Du klarer ikke å snakke deg bort fra tre linjer. Og når du har skrevet tre, sitter du der med pennen i hånda, og en fjerde kommer ofte av seg selv.\n\nPå en god dag skriver du så mye du vil. Bare ikke hev målet av den grunn. Det lille målet er til for de dårlige dagene.\n\nTallene vokser fortere enn du skulle tro. Hundre ord, fire dager i uka, blir mer enn 20 000 ord på et år. Det er en kort bok eller ti lange fortellinger, laget av små biter som ingen la merke til."
  },
  {
   "heading": "En skriveplan for én uke, fylt ut",
   "body": "Slik kan en uke se ut for en som er 16, går på skolen og har en lillebror. Planen er fire dager, etter middag, ti minutter.\n\n- **Mandag:** 12 minutter. Milo kommer fram til butikken. 140 ord.\n- **Tirsdag:** ingenting. Matteprøve i morgen.\n- **Onsdag:** 10 minutter. Leste bare mandagen på nytt og gjorde hunden om til en katt.\n- **Torsdag:** 25 minutter! Han løy til henne. Jeg visste ikke at han kom til å gjøre det. 380 ord.\n- **Fredag:** ingenting. Bursdag.\n- **Lørdag:** 4 minutter på telefonen, på bussen. Skrev ned det dama ved siden av meg sa.\n- **Søndag:** ingenting. Glemte det.\n\nEr det en god uke? Ja. Den har fire skrivedager, 520 ord fortelling, en katt og en stjålet setning.\n\nSe på onsdagen og lørdagen. Å lese og endre noe er å skrive. Det er det også å lytte på bussen. Hvis du bare teller nye ord, kommer du til å tro at du mislyktes akkurat de to dagene, og uten onsdagen hadde det ikke blitt noen torsdag."
  },
  {
   "heading": "Hva gjør du når du har hoppet over en dag, eller en måned?",
   "body": "Du kommer til å hoppe over dager. Det skjer med oss alle, og det ødelegger ingenting. I en studie ved University College London i 2009 trengte deltakerne i gjennomsnitt rundt 66 dager før en ny vane føltes automatisk. Noen trengte mye mer, andre mye mindre. Å hoppe over én dag gjorde ingen særlig forskjell.\n\nDet som får folk til å slutte, er følelsen etterpå. *Nå har jeg ødelagt det. Jeg må ta det igjen. Jeg begynner på nytt, ordentlig, i januar.*\n\nSå ha en vei tilbake klar før du trenger den.\n\n- Ikke ta igjen noe. Ordene fra i går er borte, og dagen i dag trenger bare sine egne.\n- Gjør den første dagen tilbake mindre enn vanlig. Én setning.\n- Les den siste siden du likte, og bytt ut et ord. Nå er du inne igjen.\n\nHar det gått en måned, kan du fortelle historien til noen, eller til telefonen, på to minutter. Da hører du hva som fortsatt interesserer deg, og det er der du skal fortsette.\n\nEn pause kan også være en del av arbeidet. Ingen må skrive seg gjennom en eksamensuke eller en trist uke."
  },
  {
   "heading": "La det være noe igjen til i morgen",
   "body": "Det meste av motstanden kommer de første tre minuttene. Dem kan du ta deg av dagen før.\n\n**Stopp midt i.** Legg fra deg pennen mens du fortsatt vet hva som kommer. Noen stopper til og med midt i en setning.\n\n**Legg igjen en lapp til deg selv.** For eksempel: *Hun åpner esken. Den er tom, men den lukter appelsin.*\n\n**La siden ligge åpen.** På skrivebordet, på skjermen, der du pleier å gå forbi.\n\nHvis du skriver i kapitler og folk følger med, er det en ting til som drar deg tilbake. Noen venter. Velg en dag du kan holde selv i en dårlig måned, om det så bare er hver fjerde søndag, og ha et kapittel i reserve til uka da alt går galt. Lesere tilgir at det går sakte. Det er vanskeligere å følge med når de aldri vet når neste kapittel kommer."
  },
  {
   "heading": "Tell dagene, hvis du liker å telle",
   "body": "Noen elsker å se en rekke med kryss vokse. Det holder med en papirkalender og en penn. Trollope hadde dagboka si.\n\nPå {{productName}} kan du velge hvor mange dager i uka du vil skrive. Gå til Innstillinger, så Lesing og utseende, og se etter «Skrivedager». En dag teller når du lagrer nye ord, og bare du kan se det. En dag da du bare leser eller stryker, telles ikke der, men den er en skrivedag likevel. Innstillingen spør etter dager, så tre linjer er like mye verdt som tre sider.\n\nVelg færre dager enn du håper på. Sier du tre og skriver fire, blir søndagen herlig. Sier du sju og skriver fire, har du skrevet nøyaktig like mye og har dårlig samvittighet for det.\n\nOg hvis det gjør deg nervøs å telle, så la være. Noen skriver best når ingen fører regnskap, ikke engang de selv. Vanen er der for å få deg til siden. Hvis tallet begynner å bli viktigere enn fortellingen, kan du glemme det en stund."
  },
  {
   "heading": "Når en skriverutine ikke er noe for deg",
   "body": "Ikke alle arbeider i små, daglige biter. Noen skriver ingenting på flere uker og forsvinner så inn i en fortelling en hel helg. Hvis du blir ferdig med ting på den måten, er det også en vane, med langsommere puls. Pass godt på de helgene.\n\nHvis du ikke kan skrive til fast tid fordi dagene aldri er like, kan du bruke et signal i stedet for klokka. Én sang. Ett krus. Det samme hjørnet på biblioteket. Etter en stund vet sangen hva den er til for.\n\nHvis det vanskelige er å skrive alene, så sett deg ned med noen. To personer, tjue minutter, ingen prating, og så leser dere én linje hver høyt. Det kalles gjerne en skrivesprint.\n\nEndre måten du gjør det på når den slutter å virke. En vane er bare en sti du har gått så ofte at du finner den i mørket. Du kan alltid gå opp en ny."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om en plan og så en uke. Fyll ut din egen før du leser en annens. Denne tilhører en tobarnsfar som kjører varebil med pakker.\n\n**Etter hva?** Når jeg har parkert bilen, før jeg går ut.\n\n**Hvor lite?** Fem linjer, på telefonen.\n\n**Hvor mange dager?** Tre.\n\n**Veien min tilbake:** én linje om noe jeg har sett i dag.\n\n**Slik gikk det:** Mandag, fem linjer. Tirsdag, kona ringte, ingenting. Onsdag, jeg ble sittende i bilen i en halvtime, og isen smeltet. Fredag, én linje: *En dame kvitterte for en pakke og ga den en klem.*\n\n**Dette endrer jeg:** ingen is på onsdager. Og jeg vil vite hva som var i pakka.\n\nDet ble tre dager, akkurat som han hadde planlagt. Men det er den siste linja du skal se på. Vanen ga ham ett minutts skriving på fredagen, og i det minuttet fant han en fortelling."
  }
 ],
 "example": {
  "title": "En selvbiografi",
  "author": "Anthony Trollope",
  "text": "Les kapittel 7, der Trollope forklarer dagboka han førte for hver bok. Legg merke til hva han gjør når han har vært lat en dag eller to. Bestem deg så for hvor mye av det du vil ha i ditt eget liv. Han er veldig streng, og han har det morsommere enn han innrømmer.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "Én uke",
  "text": "Skriv fire korte linjer.\n\n- Etter hva skal jeg skrive?\n- Hvor lite er det?\n- Hvor mange dager denne uka?\n- Hva er veien min tilbake når jeg hopper over en dag?\n\nSå gjennomfører du uka og skriver én linje for hver dag, også for dagene da det ikke ble noe.\n\nDen siste dagen endrer du én ting i planen. Gjør den lettere, ikke vanskeligere.\n\nVil du begynne med en gang? Still en nedtelling på ti minutter, og begynn på en fortelling på {{productName}} med en gratis konto. Da er mandagen i boks.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Slik får du en skrivevane: en eksempeluke og små mål",
  "description": "Slik får du en skrivevane eller skriverutine: finn tid til å skrive, sett et lite daglig mål, se en eksempeluke og kom tilbake når du har hoppet over dager.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan får du en skrivevane, der overlever en travl uge
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'da', $json${
 "title": "Sådan får du en skrivevane, der overlever en travl uge",
 "summary": "En udfyldt skriveuge, et mål, der er lille nok til at holde, og en vej tilbage, når du er sprunget nogle dage over.",
 "subtitle": "Sådan finder du tid til at skrive, så lille kan et mål være, og det gør du efter to uger uden et ord. Med én uge udfyldt.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Vil du have en skrivevane? Vælg en stund, der allerede findes i din dag, skriv noget meget lille i den, og kom tilbage efter de dage, hvor det ikke blev til noget. Det er det hele. Det vigtigste er at komme tilbage.\n\nMange af os tror, at rigtige forfattere sætter sig hver morgen med hovedet fuldt af idéer. Nogle gør. Andre skriver i en parkeret bil, i bussen eller søndag aften, når opvasken er taget, og ingen kan se forskellen i bogen.\n\nSå du behøver ikke at blive et andet menneske først. Du skal bare finde ud af, hvornår den, du allerede er, har tyve minutter.",
 "steps": [
  {
   "heading": "Anthony Trollopes skriverutine: et ur og en kop kaffe",
   "body": "Anthony Trollope havde fuldtidsarbejde i postvæsenet og skrev snesevis af romaner ved siden af. I [sin selvbiografi](/s/an-autobiography-xekicv) forklarer han hvordan. Klokken halv seks hver morgen sad han ved bordet med uret foran sig, og han krævede 250 ord af sig selv hvert kvarter.\n\nDet lyder skræmmende. Men se, hvordan han gjorde det muligt.\n\n- **Han havde hjælp.** En gammel tjener fik ekstra penge for at vække ham og komme med kaffen. Trollope siger, at han måske skylder den mand mere end nogen anden.\n- **Han begyndte med noget let.** »Jeg begyndte altid mit arbejde med at læse det, jeg havde skrevet dagen før.« Det tog en halv time, og så var han inde i fortællingen igen.\n- **Han skrev ned, hvad han nåede.** For hver bog førte han dagbog over, hvor mange sider det blev til hver dag.\n- **Han var tidligt færdig.** Ved morgenmaden havde han fri.\n\nHan gik også på jagt, spillede kort og var i udlandet i ugevis. Vanen var der, for at han også kunne nå resten af livet.\n\nDu behøver ikke uret, og halv seks er frivilligt. Men kaffen er værd at tage med."
  },
  {
   "heading": "Sådan finder du tid til at skrive",
   "body": "»Når jeg får tid« er en dag, der aldrig kommer. Et bedre spørgsmål er, hvad du allerede gør hver dag uden at beslutte dig for det.\n\nDu kommer hjem fra skole eller arbejde. Du venter på, at pastavandet koger. Du sidder i et tog. Du lader din telefon op. Tag en af de stunder, og læg skrivningen lige bagefter.\n\n*Når jeg har sat telefonen til opladning, skriver jeg.*\n\nNu minder den gamle vane dig om den nye, og du behøver ikke at huske noget. På engelsk kaldes det somme tider *habit stacking*, at stable vaner.\n\nPrøv nogle steder, før du beslutter dig. Hvis du sover klokken ti om aftenen, er stolen klokken ti den forkerte stol, og det siger intet om dit talent. Læg mærke til, hvor du glemmer at se på uret. Der er din plads.\n\nOg sig det til dem, du bor sammen med. »Jeg skriver til klokken otte« virker bedre end en lukket dør, som ingen forstår."
  },
  {
   "heading": "Hvor mange ord skal man skrive om dagen?",
   "body": "Færre, end du tror. Vælg noget, der er så lille, at du kunne klare det på en dårlig dag, med en forkølelse.\n\n- tre linjer\n- ti minutter\n- én replik\n- 100 ord, cirka en tredjedel af en bogside\n\nDet ser fjollet ud, og det virker af to grunde. Man kan ikke snakke sig fra tre linjer. Og når du har skrevet tre, sidder du der med en pen i hånden, og en fjerde kommer tit af sig selv.\n\nPå en god dag skriver du så meget, du har lyst til. Du skal bare ikke sætte målet op af den grund. Det lille mål er til de dårlige dage.\n\nTallene vokser hurtigere, end man skulle tro. Hundrede ord, fire dage om ugen, bliver til mere end 20.000 ord på et år. Det er en kort bog eller ti lange fortællinger, lavet af små stykker, som ingen lagde mærke til."
  },
  {
   "heading": "En skriveplan for én uge, udfyldt",
   "body": "Sådan kan en uge se ud for en, der er 16, går i skole og har en lillebror. Planen er fire dage, efter aftensmaden, ti minutter.\n\n- **Mandag:** 12 minutter. Milo når hen til butikken. 140 ord.\n- **Tirsdag:** ingenting. Matematikprøve i morgen.\n- **Onsdag:** 10 minutter. Læste bare mandagen igen og lavede hunden om til en kat.\n- **Torsdag:** 25 minutter! Han løj for hende. Jeg vidste ikke, at han ville gøre det. 380 ord.\n- **Fredag:** ingenting. Fødselsdag.\n- **Lørdag:** 4 minutter på telefonen, i bussen. Skrev ned, hvad kvinden ved siden af mig sagde.\n- **Søndag:** ingenting. Glemte det.\n\nEr det en god uge? Ja. Den har fire skrivedage, 520 ord fortælling, en kat og en stjålet sætning.\n\nSe på onsdagen og lørdagen. At læse og ændre noget er at skrive. Det er det også at lytte i bussen. Hvis du kun tæller nye ord, kommer du til at tro, at det gik galt netop de to dage, og uden onsdagen var torsdagen ikke blevet til noget."
  },
  {
   "heading": "Hvad gør du, når du er sprunget en dag over, eller en måned?",
   "body": "Du kommer til at springe dage over. Det sker for os alle, og det ødelægger ingenting. I en undersøgelse på University College London i 2009 skulle deltagerne i gennemsnit bruge omkring 66 dage, før en ny vane føltes automatisk. Nogle skulle bruge langt flere, andre langt færre. En enkelt dag uden gjorde ingen større forskel.\n\nDet, der får folk til at stoppe, er følelsen bagefter. *Nu har jeg ødelagt det. Jeg er nødt til at indhente det. Jeg begynder forfra, ordentligt, i januar.*\n\nSå hav en vej tilbage klar, før du får brug for den.\n\n- Du skal ikke indhente noget. Ordene fra i går er væk, og dagen i dag har kun brug for sine egne.\n- Gør den første dag tilbage mindre end normalt. Én sætning.\n- Læs den seneste side, du kunne lide, og skift et ord ud. Nu er du inde igen.\n\nEr der gået en måned, kan du fortælle historien til nogen, eller til din telefon, på to minutter. Så hører du, hvad der stadig interesserer dig, og det er der, du skal fortsætte.\n\nEn pause kan også være en del af arbejdet. Ingen behøver at skrive sig igennem en eksamensuge eller en trist uge."
  },
  {
   "heading": "Lad der være noget til i morgen",
   "body": "Det meste af besværet ligger i de første tre minutter. Dem kan du tage dig af dagen før.\n\n**Stop midt i det.** Læg pennen, mens du stadig ved, hvad der kommer. Nogle stopper endda midt i en sætning.\n\n**Læg en besked til dig selv.** For eksempel: *Hun åbner æsken. Den er tom, men den dufter af appelsin.*\n\n**Lad siden ligge fremme.** På skrivebordet, på skærmen, dér, hvor du kommer forbi.\n\nHvis du skriver i kapitler, og folk læser med, er der en ting mere, der trækker i dig. Nogen venter. Vælg en dag, du kan holde selv i en dårlig måned, om det så kun er hver fjerde søndag, og hav et kapitel i reserve til den uge, hvor alt går galt. Læsere tilgiver, at det går langsomt. Det er sværere at følge med, når de aldrig ved, hvornår der kommer noget."
  },
  {
   "heading": "Tæl dagene, hvis du kan lide at tælle",
   "body": "Nogle elsker at se en række krydser vokse. En papirkalender og en pen er nok. Trollope havde sin dagbog.\n\nPå {{productName}} kan du vælge, hvor mange dage om ugen du vil skrive. Gå til Indstillinger, så Læsning og udseende, og find »Skrivedage«. En dag tæller, når du gemmer nye ord, og kun du kan se det. En dag, hvor du kun læser eller stryger, tælles ikke med der, men den er en skrivedag alligevel. Indstillingen spørger efter dage, så tre linjer er lige så meget værd som tre sider.\n\nVælg færre dage, end du håber på. Siger du tre og skriver fire, bliver søndagen skøn. Siger du syv og skriver fire, har du skrevet præcis lige så meget og har dårlig samvittighed over det.\n\nOg hvis det gør dig nervøs at tælle, så lad være. Nogle skriver bedst, når ingen fører regnskab, ikke engang de selv. Vanen er der for at få dig hen til siden. Hvis tallet begynder at blive vigtigere end fortællingen, så glem det i et stykke tid."
  },
  {
   "heading": "Når en skriverutine ikke er noget for dig",
   "body": "Ikke alle arbejder i små, daglige stykker. Nogle skriver ingenting i flere uger og forsvinder så ind i en fortælling en hel weekend. Hvis du bliver færdig med ting på den måde, er det også en vane, med langsommere puls. Pas godt på de weekender.\n\nHvis du ikke kan skrive på et fast tidspunkt, fordi dine dage aldrig ligner hinanden, så brug et signal i stedet for uret. Én sang. Ét krus. Det samme hjørne på biblioteket. Efter et stykke tid ved sangen, hvad den er til for.\n\nHvis det svære er at skrive alene, så sæt dig sammen med nogen. To personer, tyve minutter, ingen snak, og så læser I en linje hver højt. Det kaldes gerne en skrivesprint.\n\nLav om på din måde, når den holder op med at virke. En vane er bare en sti, du har gået så tit, at du kan finde den i mørke. Du kan altid træde en ny."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder om en plan og så en uge. Udfyld din egen, før du læser en andens. Denne tilhører en far til to, der kører varevogn med pakker.\n\n**Efter hvad?** Når jeg har parkeret bilen, før jeg stiger ud.\n\n**Hvor lille?** Fem linjer, på telefonen.\n\n**Hvor mange dage?** Tre.\n\n**Min vej tilbage:** én linje om noget, jeg har set i dag.\n\n**Sådan gik det:** Mandag, fem linjer. Tirsdag, min kone ringede, ingenting. Onsdag, jeg blev siddende i bilen i en halv time, og isen smeltede. Fredag, én linje: *En kvinde kvitterede for en pakke og gav den et knus.*\n\n**Det laver jeg om:** ingen is om onsdagen. Og jeg vil vide, hvad der var i pakken.\n\nDet blev til tre dage, præcis som han havde planlagt. Men det er den sidste linje, du skal se på. Vanen gav ham ét minuts skrivning den fredag, og i det minut fandt han en fortælling."
  }
 ],
 "example": {
  "title": "En selvbiografi",
  "author": "Anthony Trollope",
  "text": "Læs kapitel 7, hvor Trollope forklarer den dagbog, han førte for hver bog. Læg mærke til, hvad han gør, når han har været doven en dag eller to. Beslut så, hvor meget af det du vil have i dit eget liv. Han er meget streng, og han morer sig mere, end han indrømmer.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "Én uge",
  "text": "Skriv fire korte linjer.\n\n- Efter hvad skal jeg skrive?\n- Hvor lille er opgaven?\n- Hvor mange dage i denne uge?\n- Hvad er min vej tilbage, når jeg springer en dag over?\n\nGennemfør så ugen, og skriv én linje for hver dag, også for de dage, hvor der ikke skete noget.\n\nDen sidste dag ændrer du én ting i planen. Gør den lettere, ikke sværere.\n\nVil du begynde med det samme, så sæt en timer på ti minutter, og begynd på en fortælling på {{productName}} med en gratis konto. Så er mandagen klaret.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Sådan får du en skrivevane: en uge som eksempel og små mål",
  "description": "Sådan får du en skrivevane: find tid til at skrive, sæt et lille dagligt mål, se en uge som eksempel, og kom tilbage, når du er sprunget nogle dage over.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Eine Schreibroutine, die auch eine volle Woche übersteht
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'de', $json${
 "title": "Eine Schreibroutine, die auch eine volle Woche übersteht",
 "summary": "Eine ausgefüllte Schreibwoche, ein Ziel, das klein genug ist, und ein Weg zurück, wenn ein paar Tage ausgefallen sind.",
 "subtitle": "Wie du Zeit zum Schreiben findest, wie klein ein Ziel sein darf und was du nach zwei Wochen ohne ein Wort tust. Mit einer ausgefüllten Woche.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Du willst regelmäßig schreiben? Such dir einen Moment, den es in deinem Tag schon gibt, schreib darin etwas ganz Kleines und komm nach den Tagen zurück, an denen es nicht geklappt hat. Mehr gehört nicht dazu. Das Zurückkommen ist das Wichtigste.\n\nViele von uns glauben, dass sich echte Autorinnen und Autoren jeden Morgen voller Ideen hinsetzen. Manche tun das. Andere schreiben im geparkten Auto, im Bus oder am Sonntagabend, wenn der Abwasch gemacht ist, und dem Buch sieht das niemand an.\n\nDu musst also nicht erst ein anderer Mensch werden. Du musst nur herausfinden, wann der Mensch, der du schon bist, zwanzig Minuten hat.",
 "steps": [
  {
   "heading": "Anthony Trollopes Schreibroutine: eine Uhr und eine Tasse Kaffee",
   "body": "Anthony Trollope arbeitete in Vollzeit bei der Post und schrieb nebenher Dutzende von Romanen. In [seiner Autobiografie](/s/an-autobiography-xekicv) erklärt er, wie das ging. Jeden Morgen um halb sechs saß er am Tisch, die Uhr vor sich, und verlangte von sich 250 Wörter pro Viertelstunde.\n\nDas klingt erschreckend. Aber sieh dir an, wie er es möglich machte.\n\n- **Er hatte Hilfe.** Ein alter Diener bekam extra Geld dafür, dass er ihn weckte und den Kaffee brachte. Trollope sagt, er verdanke diesem Mann vielleicht mehr als irgendjemandem sonst.\n- **Er fing mit etwas Leichtem an.** „Ich begann meine Arbeit immer damit, das am Vortag Geschriebene zu lesen.“ Das dauerte eine halbe Stunde, dann war er wieder in der Geschichte.\n- **Er schrieb auf, was er geschafft hatte.** Für jedes Buch führte er ein Tagebuch mit der Seitenzahl für jeden Tag.\n- **Er war früh fertig.** Zum Frühstück hatte er frei.\n\nEr ging auch auf die Jagd, spielte Karten und war wochenlang im Ausland. Die Gewohnheit war dafür da, dass auch der Rest des Lebens Platz hatte.\n\nDu brauchst die Uhr nicht, und halb sechs ist freiwillig. Den Kaffee darfst du gern übernehmen."
  },
  {
   "heading": "Zeit zum Schreiben finden",
   "body": "„Wenn ich mal Zeit habe“ ist ein Tag, der nie kommt. Besser ist die Frage, was du sowieso schon jeden Tag tust, ohne dich dafür zu entscheiden.\n\nDu kommst aus der Schule oder von der Arbeit nach Hause. Du wartest, bis das Nudelwasser kocht. Du sitzt im Zug. Du lädst dein Handy. Nimm einen dieser Momente und häng das Schreiben direkt daran.\n\n*Wenn ich das Handy ans Ladekabel gesteckt habe, schreibe ich.*\n\nJetzt erinnert dich die alte Gewohnheit an die neue, und du musst an nichts denken. Auf Englisch heißt das manchmal *habit stacking*, Gewohnheiten stapeln.\n\nProbier ein paar Orte aus, bevor du dich festlegst. Wenn du abends um zehn schon schläfst, ist der Stuhl um zehn der falsche Stuhl, und über dein Talent sagt das nichts. Achte darauf, wo du vergisst, auf die Uhr zu sehen. Dort ist dein Platz.\n\nUnd sag es den Menschen, mit denen du wohnst. „Ich schreibe bis acht“ wirkt besser als eine geschlossene Tür, die niemand versteht."
  },
  {
   "heading": "Wie viele Wörter solltest du am Tag schreiben?",
   "body": "Weniger, als du denkst. Nimm etwas so Kleines, dass du es auch an einem schlechten Tag schaffst, mit Schnupfen.\n\n- drei Zeilen\n- zehn Minuten\n- ein Satz Dialog\n- 100 Wörter, ungefähr eine Drittelseite in einem Buch\n\nDas sieht albern aus, und es funktioniert aus zwei Gründen. Für drei Zeilen gibt es keine Ausrede. Und wenn drei dastehen, sitzt du mit dem Stift in der Hand da, und eine vierte kommt oft von selbst.\n\nAn einem guten Tag schreibst du, so viel du willst. Setz nur das Ziel deswegen nicht höher. Das kleine Ziel ist für die schlechten Tage da.\n\nDie Zahlen wachsen schneller, als man denkt. Hundert Wörter an vier Tagen pro Woche sind mehr als 20.000 Wörter im Jahr. Das ist ein kurzes Buch, oder es sind zehn lange Geschichten, gemacht aus kleinen Stücken, die niemandem aufgefallen sind."
  },
  {
   "heading": "Ein Schreibplan für eine Woche, ausgefüllt",
   "body": "So könnte eine Woche aussehen, wenn man 16 ist, zur Schule geht und einen kleinen Bruder hat. Der Plan: vier Tage, nach dem Abendessen, zehn Minuten.\n\n- **Montag:** 12 Minuten. Milo kommt beim Laden an. 140 Wörter.\n- **Dienstag:** nichts. Morgen Mathearbeit.\n- **Mittwoch:** 10 Minuten. Nur den Montag noch einmal gelesen und aus dem Hund eine Katze gemacht.\n- **Donnerstag:** 25 Minuten! Er hat sie angelogen. Ich wusste nicht, dass er das tun würde. 380 Wörter.\n- **Freitag:** nichts. Geburtstag.\n- **Samstag:** 4 Minuten am Handy, im Bus. Aufgeschrieben, was die Frau neben mir gesagt hat.\n- **Sonntag:** nichts. Vergessen.\n\nIst das eine gute Woche? Ja. Sie hat vier Schreibtage, 520 Wörter Geschichte, eine Katze und einen geklauten Satz.\n\nSieh dir Mittwoch und Samstag an. Lesen und etwas ändern ist Schreiben. Im Bus zuhören auch. Wenn du nur neue Wörter zählst, denkst du, dass du genau an diesen beiden Tagen versagt hast, und ohne den Mittwoch hätte es den Donnerstag nicht gegeben."
  },
  {
   "heading": "Was tun, wenn ein Tag ausfällt, oder ein Monat?",
   "body": "Es werden Tage ausfallen. Das passiert uns allen, und es macht nichts kaputt. In einer Studie am University College London brauchten die Teilnehmenden 2009 im Durchschnitt etwa 66 Tage, bis sich eine neue Gewohnheit automatisch anfühlte. Manche brauchten viel länger, andere viel kürzer. Ein ausgelassener Tag machte keinen nennenswerten Unterschied.\n\nWas die Leute aufhören lässt, ist das Gefühl danach. *Jetzt habe ich es verdorben. Das muss ich nachholen. Im Januar fange ich noch mal richtig an.*\n\nHalte dir also einen Weg zurück bereit, bevor du ihn brauchst.\n\n- Hol nichts nach. Die Wörter von gestern sind weg, und heute braucht nur seine eigenen.\n- Mach den ersten Tag kleiner als sonst. Ein Satz.\n- Lies die letzte Seite, die dir gefallen hat, und ändere ein Wort. Schon bist du wieder drin.\n\nWenn es ein Monat war, erzähl die Geschichte jemandem oder deinem Handy, in zwei Minuten. Du hörst dann, was dich noch immer interessiert, und genau dort geht es weiter.\n\nAuch eine Pause kann zur Arbeit gehören. Niemand muss sich durch eine Prüfungswoche schreiben oder durch eine traurige."
  },
  {
   "heading": "Lass etwas für morgen übrig",
   "body": "Am schwersten sind meistens die ersten drei Minuten. Um die kannst du dich schon am Tag davor kümmern.\n\n**Hör mittendrin auf.** Leg den Stift weg, solange du noch weißt, was als Nächstes kommt. Manche hören sogar mitten im Satz auf.\n\n**Lass dir selbst einen Zettel da.** Zum Beispiel: *Sie öffnet die Schachtel. Sie ist leer, aber sie riecht nach Orangen.*\n\n**Lass die Seite offen.** Auf dem Schreibtisch, auf dem Bildschirm, überall dort, wo du vorbeikommst.\n\nWenn du in Kapiteln schreibst und Leute mitlesen, hast du noch etwas, das dich an den Text zurückholt. Jemand wartet. Such dir einen Tag aus, den du auch in einem schlechten Monat schaffst, und sei es nur jeder vierte Sonntag, und halte ein Kapitel in Reserve für die Woche, in der alles schiefgeht. Dass es langsam geht, wird dir verziehen. Schwerer fällt das Dranbleiben, wenn man nie weiß, wann etwas kommt."
  },
  {
   "heading": "Zähl mit, wenn du gern zählst",
   "body": "Manche lieben es, wenn eine Reihe von Kreuzen wächst. Ein Papierkalender und ein Stift genügen. Trollope hatte sein Tagebuch.\n\nAuf {{productName}} kannst du festlegen, an wie vielen Tagen pro Woche du schreiben willst. Geh zu Einstellungen, dann zu Lesen und Aussehen, und such nach „Schreibtage“. Ein Tag zählt, wenn du neue Wörter speicherst, und das siehst nur du. Ein Tag, an dem du nur liest oder streichst, wird dort nicht gezählt, aber ein Schreibtag ist er trotzdem. Gefragt wird nach Tagen, deshalb sind drei Zeilen so viel wert wie drei Seiten.\n\nNimm weniger Tage, als du dir erhoffst. Wenn du drei sagst und an vier schreibst, ist der Sonntag herrlich. Wenn du sieben sagst und an vier schreibst, hast du genau gleich viel geschrieben und ein schlechtes Gewissen dazu.\n\nUnd wenn dich das Zählen nervös macht, lass es. Manche schreiben am besten, wenn niemand mitzählt, nicht einmal sie selbst. Die Gewohnheit soll dich zur Seite bringen. Wenn die Zahl wichtiger wird als die Geschichte, dann schau eine Weile nicht hin."
  },
  {
   "heading": "Wenn eine Schreibroutine nichts für dich ist",
   "body": "Nicht alle arbeiten in kleinen täglichen Stücken. Manche schreiben wochenlang nichts und verschwinden dann ein ganzes Wochenende in einer Geschichte. Wenn du auf diese Weise Dinge fertig bekommst, ist auch das eine Gewohnheit, mit langsamerem Puls. Pass auf diese Wochenenden gut auf.\n\nWenn du nicht zu einer festen Zeit schreiben kannst, weil deine Tage nie gleich sind, nimm statt der Uhr ein Signal. Ein Lied. Eine Tasse. Immer dieselbe Ecke in der Bibliothek. Nach einer Weile weiß das Lied, wofür es da ist.\n\nWenn das Alleinsein beim Schreiben das Schwere ist, setz dich mit jemandem zusammen. Zwei Leute, zwanzig Minuten, kein Reden, und danach lesen beide eine Zeile vor. Das nennt man Schreibsprint.\n\nMach es anders, sobald es nicht mehr funktioniert. Eine Gewohnheit ist nur ein Pfad, den du so oft gegangen bist, dass du ihn im Dunkeln findest. Einen neuen kannst du jederzeit austreten."
  },
  {
   "heading": "Eine mögliche Lösung für die Übung",
   "body": "In der Übung unten machst du einen Plan und dann eine Woche. Füll deinen aus, bevor du den von jemand anderem liest. Dieser hier gehört einem Vater von zwei Kindern, der Pakete ausfährt.\n\n**Wonach?** Wenn ich den Wagen geparkt habe, bevor ich aussteige.\n\n**Wie klein?** Fünf Zeilen, ins Handy.\n\n**An wie vielen Tagen?** An drei.\n\n**Mein Weg zurück:** eine Zeile über etwas, das ich heute gesehen habe.\n\n**Was passiert ist:** Montag, fünf Zeilen. Dienstag, meine Frau hat angerufen, nichts. Mittwoch, ich bin eine halbe Stunde im Wagen sitzen geblieben, und das Eis ist geschmolzen. Freitag, eine Zeile: *Eine Frau hat ein Paket angenommen und es umarmt.*\n\n**Was ich ändere:** mittwochs kein Eis. Und ich will wissen, was in dem Paket war.\n\nEs wurden drei Tage, genau wie geplant. Aber sieh dir die letzte Zeile an. Die Gewohnheit brachte ihm am Freitag eine Minute Schreiben ein, und in dieser Minute fand er eine Geschichte."
  }
 ],
 "example": {
  "title": "Eine Autobiografie",
  "author": "Anthony Trollope",
  "text": "Lies Kapitel 7, in dem Trollope das Tagebuch erklärt, das er für jedes Buch führte. Achte darauf, was er tut, wenn er ein oder zwei Tage faul war. Entscheide dann, wie viel davon du in deinem eigenen Leben haben möchtest. Er ist sehr streng, und er hat mehr Spaß, als er zugibt.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "Eine Woche",
  "text": "Schreib vier kurze Zeilen.\n\n- Wonach schreibe ich?\n- Wie klein ist es?\n- An wie vielen Tagen diese Woche?\n- Was ist mein Weg zurück, wenn einer ausfällt?\n\nDann kommt die Woche. Schreib für jeden Tag eine Zeile auf, auch für die Tage, an denen nichts war.\n\nAm letzten Tag änderst du eine Sache an deinem Plan. Mach ihn leichter, nicht schwerer.\n\nWillst du sofort anfangen? Stell einen Timer auf zehn Minuten und beginn auf {{productName}} mit einem kostenlosen Konto eine Geschichte. Dann ist der Montag geschafft.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Regelmäßig schreiben: eine Beispielwoche und kleine Ziele",
  "description": "So wird Schreiben zur Gewohnheit: Zeit finden, ein kleines Tagesziel setzen, eine Beispielwoche ansehen und nach ausgefallenen Tagen zurückkommen.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Une habitude d’écriture qui survit aux semaines chargées
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'fr', $json${
 "title": "Une habitude d’écriture qui survit aux semaines chargées",
 "summary": "Une semaine d’écriture remplie, un objectif assez petit pour être tenu et un moyen de revenir après quelques jours manqués.",
 "subtitle": "Comment trouver le temps d’écrire, à quel point un objectif peut être petit et que faire après deux semaines sans un mot. Avec un exemple.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Pour prendre l’habitude d’écrire, choisis un moment qui existe déjà dans ta journée, écris quelque chose de tout petit à ce moment-là et reviens après les jours où ça ne s’est pas fait. Voilà toute la méthode. Le plus important, c’est de revenir.\n\nBeaucoup d’entre nous croient que les vrais écrivains s’installent chaque matin, la tête pleine d’idées. Certains le font. D’autres écrivent dans une voiture garée, dans le bus ou le dimanche soir quand la vaisselle est faite, et dans le livre personne ne voit la différence.\n\nTu n’as donc pas besoin de devenir d’abord quelqu’un d’autre. Il te suffit de découvrir quand la personne que tu es déjà a vingt minutes.",
 "steps": [
  {
   "heading": "La routine d’écriture d’Anthony Trollope : une montre et un café",
   "body": "Anthony Trollope travaillait à plein temps à la poste, et il a écrit des dizaines de romans à côté. Dans [son autobiographie](/s/an-autobiography-xekicv), il explique comment. Chaque matin à cinq heures et demie, il était à sa table, sa montre devant lui, et il exigeait de lui-même 250 mots par quart d’heure.\n\nÇa fait peur. Mais regarde comment il a rendu la chose possible.\n\n- **Il avait de l’aide.** Un vieux domestique touchait un supplément pour le réveiller et lui apporter le café. Trollope dit qu’il doit peut-être plus à cet homme qu’à n’importe qui d’autre.\n- **Il commençait par quelque chose de facile.** « Je commençais toujours ma tâche en relisant le travail de la veille. » Ça prenait une demi-heure, et il était de nouveau dans l’histoire.\n- **Il notait ce qu’il avait fait.** Pour chaque livre, il tenait un journal avec le nombre de pages de chaque jour.\n- **Il finissait tôt.** Au petit déjeuner, il était libre.\n\nIl allait aussi à la chasse, jouait aux cartes et passait des semaines à l’étranger. L’habitude était là pour laisser de la place au reste de sa vie.\n\nTu n’as pas besoin de la montre, et cinq heures et demie, c’est facultatif. Le café, en revanche, est une bonne idée à reprendre."
  },
  {
   "heading": "Comment trouver le temps d’écrire",
   "body": "« Quand j’aurai le temps » est un jour qui n’arrive jamais. Demande-toi plutôt ce que tu fais déjà chaque jour sans avoir à le décider.\n\nTu rentres des cours ou du travail. Tu attends que l’eau des pâtes se mette à bouillir. Tu prends le train. Tu charges ton téléphone. Choisis un de ces moments et place l’écriture juste après.\n\n*Dès que j’ai branché mon téléphone, j’écris.*\n\nMaintenant, l’ancienne habitude te rappelle la nouvelle, et tu n’as plus besoin de penser à rien. En anglais, on appelle parfois ça le *habit stacking*, l’empilement d’habitudes.\n\nEssaie plusieurs endroits avant de choisir. Si tu dors déjà à dix heures du soir, la chaise de dix heures du soir n’est pas la bonne, et ça ne dit rien de ton talent. Remarque l’endroit où tu oublies de regarder l’heure. C’est là, ta place.\n\nEt préviens les gens qui vivent avec toi. « J’écris jusqu’à huit heures » marche mieux qu’une porte fermée que personne ne comprend."
  },
  {
   "heading": "Combien de mots faut-il écrire par jour ?",
   "body": "Moins que tu ne crois. Choisis quelque chose de si petit que tu pourrais le faire un mauvais jour, avec un rhume.\n\n- trois lignes\n- dix minutes\n- une réplique\n- 100 mots, environ un tiers de page dans un livre\n\nÇa a l’air ridicule, et ça marche pour deux raisons. On ne trouve pas d’excuse pour échapper à trois lignes. Et quand tu en as écrit trois, tu as déjà le stylo à la main, et souvent une quatrième vient toute seule.\n\nUn bon jour, écris autant que tu veux. Mais ne relève pas l’objectif pour autant. Le petit objectif est fait pour les mauvais jours.\n\nLes chiffres montent plus vite qu’on ne le pense. Cent mots, quatre jours par semaine, ça donne plus de 20 000 mots en un an. C’est un livre court, ou dix longues histoires, faites de petits morceaux que personne n’a remarqués."
  },
  {
   "heading": "Un planning d’écriture sur une semaine, déjà rempli",
   "body": "Voici à quoi pourrait ressembler la semaine de quelqu’un qui a 16 ans, qui va au lycée et qui a un petit frère. Le plan : quatre jours, après le dîner, dix minutes.\n\n- **Lundi :** 12 minutes. Milo arrive au magasin. 140 mots.\n- **Mardi :** rien. Contrôle de maths demain.\n- **Mercredi :** 10 minutes. J’ai seulement relu lundi et changé le chien en chat.\n- **Jeudi :** 25 minutes ! Il lui a menti. Je ne savais pas qu’il le ferait. 380 mots.\n- **Vendredi :** rien. Anniversaire.\n- **Samedi :** 4 minutes sur mon téléphone, dans le bus. Noté ce que disait la dame à côté de moi.\n- **Dimanche :** rien. Oublié.\n\nEst-ce une bonne semaine ? Oui. Elle contient quatre jours d’écriture, 520 mots d’histoire, un chat et une phrase volée.\n\nRegarde le mercredi et le samedi. Relire et changer quelque chose, c’est écrire. Écouter dans le bus aussi. Si tu ne comptes que les nouveaux mots, tu croiras avoir échoué ces deux jours-là, alors que sans le mercredi il n’y aurait pas eu de jeudi."
  },
  {
   "heading": "Que faire quand on a manqué un jour, ou un mois",
   "body": "Tu manqueras des jours. Ça nous arrive à tous, et ça ne casse rien. Dans une étude de l’University College London, en 2009, il a fallu en moyenne environ 66 jours pour qu’une nouvelle habitude paraisse automatique. Pour certaines personnes, il en a fallu beaucoup plus, pour d’autres beaucoup moins. Manquer un jour ne changeait pas grand-chose.\n\nCe qui arrête les gens, c’est ce qu’ils ressentent après. *J’ai tout gâché. Il faut que je rattrape. Je recommencerai sérieusement en janvier.*\n\nPrépare donc un moyen de revenir avant d’en avoir besoin.\n\n- Ne rattrape rien. Les mots d’hier sont partis, et aujourd’hui n’a besoin que des siens.\n- Le premier jour, vise encore plus petit que d’habitude. Une phrase.\n- Relis la dernière page que tu as aimée, et changes-y un mot. Te revoilà dans l’histoire.\n\nSi ça fait un mois, raconte l’histoire à quelqu’un, ou à ton téléphone, en deux minutes. Tu entendras ce qui t’intéresse encore, et c’est par là qu’il faut continuer.\n\nUne pause peut aussi faire partie du travail. Personne n’est obligé d’écrire pendant une semaine d’examens, ou une semaine triste."
  },
  {
   "heading": "Laisse quelque chose pour demain",
   "body": "Le plus difficile se passe presque toujours dans les trois premières minutes. Tu peux t’en occuper la veille.\n\n**Arrête-toi au milieu.** Pose le stylo pendant que tu sais encore ce qui vient après. Il y a même des gens qui s’arrêtent au milieu d’une phrase.\n\n**Laisse-toi un mot.** Par exemple : *Elle ouvre la boîte. Elle est vide, mais elle sent l’orange.*\n\n**Laisse la page ouverte.** Sur le bureau, sur l’écran, partout où tu passeras devant.\n\nSi tu écris par chapitres et qu’on te suit, il y a encore autre chose qui te ramène. Quelqu’un attend. Choisis un jour que tu pourras tenir même un mauvais mois, ne serait-ce qu’un dimanche sur quatre, et garde un chapitre en réserve pour la semaine où tout ira de travers. On te pardonnera d’aller lentement. Il est plus difficile de suivre une histoire quand on ne sait jamais quand arrive la suite."
  },
  {
   "heading": "Compte, si tu aimes compter",
   "body": "Il y a des gens qui adorent voir grandir une rangée de croix. Un calendrier en papier et un stylo suffisent. Trollope avait son journal.\n\nSur {{productName}}, tu peux choisir combien de jours par semaine tu veux écrire. Va dans Paramètres, puis Lecture et apparence, et cherche « Jours d’écriture ». Un jour compte quand tu enregistres de nouveaux mots, et personne d’autre que toi ne le voit. Un jour où tu as seulement relu ou coupé n’y est pas compté, mais c’est quand même un jour d’écriture. On te demande un nombre de jours, donc trois lignes valent autant que trois pages.\n\nChoisis moins de jours que tu n’en espères. Si tu en annonces trois et que tu écris quatre fois, le dimanche sera merveilleux. Si tu en annonces sept et que tu écris quatre fois, tu auras écrit exactement autant, et tu t’en voudras.\n\nEt si compter te stresse, ne compte pas. Il y a des gens qui n’écrivent jamais mieux que quand personne ne tient les comptes, pas même eux. L’habitude est là pour t’amener jusqu’à la page. Si le chiffre devient plus important que l’histoire, oublie-le un moment."
  },
  {
   "heading": "Quand la routine d’écriture n’est pas ton truc",
   "body": "Tout le monde ne travaille pas par petits morceaux quotidiens. Certaines personnes n’écrivent rien pendant des semaines, puis disparaissent dans une histoire tout un week-end. Si tu finis des textes de cette façon, c’est aussi une habitude, au pouls plus lent. Protège ces week-ends.\n\nSi tu ne peux pas écrire à heure fixe parce que tes journées ne se ressemblent jamais, remplace l’heure par un signal. Une chanson. Une tasse. Toujours le même coin de la bibliothèque. Au bout d’un moment, la chanson sait à quoi elle sert.\n\nSi le plus dur est d’écrire sans compagnie, installe-toi avec quelqu’un. Deux personnes, vingt minutes, pas un mot, puis chacun lit une ligne à voix haute. On appelle ça un sprint d’écriture.\n\nChange de façon de faire quand elle ne marche plus. Une habitude n’est qu’un sentier que tu as pris assez souvent pour le retrouver dans le noir. Tu peux toujours en tracer un autre."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande un plan, puis une semaine. Remplis le tien avant de lire celui de quelqu’un d’autre. Celui-ci est à un père de deux enfants qui livre des colis en camionnette.\n\n**Après quoi ?** Quand j’ai garé la camionnette, avant d’en descendre.\n\n**Petit comment ?** Cinq lignes, sur mon téléphone.\n\n**Combien de jours ?** Trois.\n\n**Mon moyen de revenir :** une ligne sur quelque chose que j’ai vu aujourd’hui.\n\n**Ce qui s’est passé :** Lundi, cinq lignes. Mardi, ma femme a appelé, rien. Mercredi, je suis resté une demi-heure dans la camionnette, et la glace a fondu. Vendredi, une ligne : *Une femme a signé pour un colis et l’a serré dans ses bras.*\n\n**Ce que je change :** pas de glace le mercredi. Et je veux savoir ce qu’il y avait dans le colis.\n\nIl a tenu trois jours, exactement comme prévu. Mais c’est la dernière ligne qu’il faut regarder. L’habitude lui a donné une minute d’écriture le vendredi, et dans cette minute il a trouvé une histoire."
  }
 ],
 "example": {
  "title": "Une autobiographie",
  "author": "Anthony Trollope",
  "text": "Lis le chapitre 7, où Trollope explique le journal qu’il tenait pour chaque livre. Remarque ce qu’il fait quand il a été paresseux un jour ou deux. Décide ensuite de ce que tu aimerais en garder dans ta propre vie. Il est très strict, et il s’amuse plus qu’il ne l’avoue.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "Une semaine",
  "text": "Écris quatre lignes courtes.\n\n- Après quoi vais-je écrire ?\n- C’est petit comment ?\n- Combien de jours cette semaine ?\n- Quel est mon moyen de revenir quand j’en manque un ?\n\nPuis vis la semaine, et note une ligne pour chaque jour, même pour les jours où il n’y a rien eu.\n\nLe dernier jour, change une chose dans le plan. Rends-le plus facile, pas plus difficile.\n\nSi tu veux commencer tout de suite, mets un minuteur sur dix minutes et commence une histoire sur {{productName}} avec un compte gratuit. Et voilà le lundi fait.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Prendre l’habitude d’écrire : une semaine type et de petits objectifs",
  "description": "Prendre l’habitude d’écrire : trouver le temps, fixer un petit objectif quotidien, voir une semaine type et revenir après quelques jours manqués.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo crear un hábito de escritura que aguante una semana difícil
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'es', $json${
 "title": "Cómo crear un hábito de escritura que aguante una semana difícil",
 "summary": "Una semana de escritura ya rellenada, una meta tan pequeña que se puede cumplir y una forma de volver cuando fallas unos días.",
 "subtitle": "Cómo encontrar tiempo para escribir, qué tan pequeña puede ser una meta y qué hacer tras dos semanas sin una palabra. Con un ejemplo.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Para crear un hábito de escritura, elige un momento que ya exista en tu día, escribe en él algo muy pequeño y vuelve después de los días en que no lo hiciste. No hay más secreto. Lo más importante es volver.\n\nMucha gente cree que los escritores de verdad se sientan cada mañana llenos de ideas. Algunos lo hacen. Otros escriben en un auto estacionado, en el autobús o los domingos por la noche, cuando ya lavaron los platos, y en el libro nadie nota la diferencia.\n\nAsí que no tienes que convertirte antes en otra persona. Solo tienes que averiguar cuándo la persona que ya eres tiene veinte minutos.",
 "steps": [
  {
   "heading": "La rutina de escritura de Anthony Trollope: un reloj y una taza de café",
   "body": "Anthony Trollope trabajaba a tiempo completo en el servicio de correos, y además escribió decenas de novelas. En [su autobiografía](/s/an-autobiography-xekicv) explica cómo. Todas las mañanas, a las cinco y media, estaba sentado a la mesa con el reloj delante, y se exigía 250 palabras cada cuarto de hora.\n\nSuena aterrador. Pero mira cómo lo hizo posible.\n\n- **Tenía ayuda.** Un viejo criado cobraba un dinero extra por despertarlo y llevarle el café. Trollope dice que quizá le deba más a ese hombre que a nadie.\n- **Empezaba con algo fácil.** “Siempre comenzaba mi tarea leyendo el trabajo del día anterior”. Tardaba media hora, y ya estaba otra vez dentro de la historia.\n- **Anotaba lo que hacía.** Para cada libro llevaba un diario con el número de páginas de cada día.\n- **Terminaba temprano.** A la hora del desayuno ya era libre.\n\nTambién salía de caza, jugaba a las cartas y pasaba semanas en el extranjero. El hábito estaba ahí para que cupiera también el resto de su vida.\n\nEl reloj no te hace falta, y las cinco y media son opcionales. El café sí vale la pena copiarlo."
  },
  {
   "heading": "Cómo encontrar tiempo para escribir",
   "body": "“Cuando tenga tiempo” es un día que nunca llega. Es mejor preguntarte qué haces ya todos los días sin tener que decidirlo.\n\nLlegas a casa de la escuela o del trabajo. Esperas a que hierva el agua de la pasta. Vas en el tren. Cargas el teléfono. Toma uno de esos momentos y pon la escritura justo después.\n\n*Cuando pongo a cargar el teléfono, escribo.*\n\nAhora el hábito viejo te recuerda el nuevo, y tú no tienes que acordarte de nada. En inglés a veces lo llaman *habit stacking*, apilar hábitos.\n\nPrueba varios lugares antes de decidirte. Si a las diez de la noche ya duermes, la silla de las diez de la noche no es la tuya, y eso no dice nada de tu talento. Fíjate en dónde se te olvida mirar la hora. Ese es tu lugar.\n\nY avisa a la gente con la que vives. “Escribo hasta las ocho” funciona mejor que una puerta cerrada que nadie entiende."
  },
  {
   "heading": "¿Cuántas palabras hay que escribir al día?",
   "body": "Menos de las que piensas. Elige algo tan pequeño que puedas hacerlo en un mal día, con un resfriado.\n\n- tres líneas\n- diez minutos\n- una frase de diálogo\n- 100 palabras, más o menos un tercio de página en un libro\n\nParece una tontería, y funciona por dos motivos. No hay excusa que valga contra tres líneas. Y cuando ya has escrito tres, ahí sigues con el lápiz en la mano, y muchas veces la cuarta sale sola.\n\nEn un buen día, escribe todo lo que quieras. Pero no subas la meta por eso. La meta pequeña es para los días malos.\n\nLos números crecen más rápido de lo que parece. Cien palabras, cuatro días a la semana, son más de 20 000 palabras en un año. Eso es un libro corto, o diez historias largas, hechas de trocitos en los que nadie se fijó."
  },
  {
   "heading": "Un plan de escritura para una semana, ya rellenado",
   "body": "Así podría verse la semana de alguien que tiene 16 años, va a la escuela y tiene un hermano pequeño. El plan son cuatro días, después de cenar, diez minutos.\n\n- **Lunes:** 12 minutos. Milo llega a la tienda. 140 palabras.\n- **Martes:** nada. Mañana hay examen de matemáticas.\n- **Miércoles:** 10 minutos. Solo releí lo del lunes y cambié el perro por un gato.\n- **Jueves:** ¡25 minutos! Le mintió a ella. Yo no sabía que iba a hacerlo. 380 palabras.\n- **Viernes:** nada. Cumpleaños.\n- **Sábado:** 4 minutos en el teléfono, en el autobús. Anoté lo que dijo la señora de al lado.\n- **Domingo:** nada. Se me olvidó.\n\n¿Es una buena semana? Sí. Tiene cuatro días de escritura, 520 palabras de historia, un gato y una frase robada.\n\nMira el miércoles y el sábado. Releer y cambiar algo es escribir. Escuchar en el autobús también. Si cuentas solo las palabras nuevas, creerás que fallaste justo esos dos días, y sin el miércoles no habría habido jueves."
  },
  {
   "heading": "Qué hacer cuando fallas un día, o un mes",
   "body": "Habrá días en que no escribas. Nos pasa a todos, y no se rompe nada. En un estudio del University College London, en 2009, la gente necesitó unos 66 días de media para que un hábito nuevo se sintiera automático. Hubo quien necesitó muchos más, y quien necesitó muchos menos. Saltarse un día casi no cambiaba nada.\n\nLo que hace que la gente lo deje es lo que siente después. *Ya lo arruiné. Tengo que recuperar lo perdido. En enero empiezo otra vez, en serio.*\n\nAsí que ten lista una forma de volver antes de necesitarla.\n\n- No recuperes nada. Las palabras de ayer ya pasaron, y hoy solo necesita las suyas.\n- Haz que el primer día de vuelta sea más pequeño de lo normal. Una frase.\n- Lee la última página que te gustó y cambia una palabra. Ya estás dentro.\n\nSi ha pasado un mes, cuéntale la historia a alguien, o al teléfono, en dos minutos. Oirás qué te sigue interesando, y por ahí tienes que continuar.\n\nUna pausa también puede ser parte del trabajo. Nadie tiene que escribir durante una semana de exámenes, ni durante una semana triste."
  },
  {
   "heading": "Deja algo para mañana",
   "body": "Casi todo lo difícil ocurre en los tres primeros minutos. De ellos te puedes ocupar el día anterior.\n\n**Detente a medias.** Suelta el lápiz cuando todavía sabes qué viene después. Hay quien se detiene incluso en medio de una frase.\n\n**Déjate una nota.** Algo así: *Ella abre la caja. Está vacía, pero huele a naranja.*\n\n**Deja la página abierta.** En el escritorio, en la pantalla, en cualquier lugar por el que vayas a pasar.\n\nSi escribes por capítulos y hay gente que te sigue, tienes otra fuerza a favor. Alguien espera. Elige un día que puedas cumplir hasta en un mal mes, aunque sea un domingo de cada cuatro, y guarda un capítulo de reserva para la semana en que todo salga mal. Quien te lee perdona la lentitud. Le cuesta más seguirte cuando nunca sabe qué día toca."
  },
  {
   "heading": "Lleva la cuenta, si te gusta contar",
   "body": "A algunas personas les encanta ver crecer una fila de marcas. Basta con un calendario de papel y un lápiz. Trollope tenía su diario.\n\nEn {{productName}} puedes elegir cuántos días a la semana quieres escribir. Ve a Configuración, luego a Lectura y aspecto, y busca “Días de escritura”. Un día cuenta cuando guardas palabras nuevas, y solo tú puedes verlo. Un día en que solo relees o recortas no se cuenta ahí, pero sigue siendo un día de escritura. Lo que se te pide son días, así que tres líneas valen tanto como tres páginas.\n\nElige menos días de los que te gustaría. Si dices tres y escribes cuatro, el domingo será una maravilla. Si dices siete y escribes cuatro, habrás escrito exactamente lo mismo y te sentirás mal.\n\nY si contar te pone los nervios de punta, no cuentes. Hay quien escribe mejor que nunca cuando nadie lleva la cuenta, ni siquiera quien escribe. El hábito está para llevarte hasta la página. Si el número empieza a importar más que la historia, olvídalo una temporada."
  },
  {
   "heading": "Cuando la rutina de escritura no es lo tuyo",
   "body": "No todo el mundo trabaja en trocitos diarios. Hay quien no escribe nada durante semanas y luego desaparece dentro de una historia un fin de semana entero. Si así terminas las cosas, eso también es un hábito, con un pulso más lento. Protege esos fines de semana.\n\nSi no puedes escribir a una hora fija porque tus días nunca son iguales, usa una señal en lugar del reloj. Una canción. Una taza. Siempre el mismo rincón de la biblioteca. Al cabo de un tiempo, la canción sabe para qué está.\n\nSi lo difícil es escribir sin compañía, siéntate con alguien. Dos personas, veinte minutos, sin hablar, y después cada una lee una línea en voz alta. A eso se le llama sprint de escritura.\n\nCambia de método cuando deje de funcionar. Un hábito es solo un sendero que has recorrido tantas veces que lo encuentras a oscuras. Siempre puedes abrir otro."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide un plan y luego una semana. Rellena el tuyo antes de leer el de otra persona. Este es de un padre de dos hijos que reparte paquetes en una camioneta.\n\n**¿Después de qué?** Después de estacionar la camioneta y antes de bajarme.\n\n**¿Qué tan pequeño?** Cinco líneas, en el teléfono.\n\n**¿Cuántos días?** Tres.\n\n**Mi forma de volver:** una línea sobre algo que haya visto hoy.\n\n**Lo que pasó:** Lunes, cinco líneas. Martes, llamó mi esposa, nada. Miércoles, me quedé media hora en la camioneta y se derritió el helado. Viernes, una línea: *Una señora firmó la entrega de un paquete y lo abrazó.*\n\n**Lo que voy a cambiar:** los miércoles, nada de helado. Y quiero saber qué había en el paquete.\n\nHizo tres días, justo lo que había planeado. Pero la línea que hay que mirar es la última. El hábito le dio un minuto de escritura el viernes, y en ese minuto encontró una historia."
  }
 ],
 "example": {
  "title": "Una autobiografía",
  "author": "Anthony Trollope",
  "text": "Lee el capítulo 7, donde Trollope explica el diario que hacía para cada libro. Fíjate en lo que hace cuando ha estado perezoso un día o dos. Luego decide qué parte de eso te gustaría tener en tu propia vida. Es muy estricto, y se divierte más de lo que admite.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "Una semana",
  "text": "Escribe cuatro líneas cortas.\n\n- ¿Después de qué voy a escribir?\n- ¿Qué tan pequeño es?\n- ¿Cuántos días esta semana?\n- ¿Cuál es mi forma de volver cuando falle uno?\n\nDespués sigue el plan una semana, y anota una línea por cada día, también por los días en que no hubo nada.\n\nEl último día, cambia una cosa del plan. Hazlo más fácil, no más difícil.\n\nSi quieres empezar ahora mismo, pon un temporizador de diez minutos y empieza una historia en {{productName}} con una cuenta gratis. El lunes ya está hecho.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cómo crear un hábito de escritura: una semana de ejemplo",
  "description": "Cómo crear un hábito de escritura: encontrar tiempo, ponerte una meta diaria pequeña, ver una semana de ejemplo y volver cuando fallas unos días.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Un’abitudine di scrittura che resiste anche alle settimane piene
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'it', $json${
 "title": "Un’abitudine di scrittura che resiste anche alle settimane piene",
 "summary": "Una settimana di scrittura già compilata, un obiettivo abbastanza piccolo e un modo per tornare quando salti qualche giorno.",
 "subtitle": "Come trovare il tempo di scrivere, quanto può essere piccolo un obiettivo e che cosa fare dopo due settimane senza una parola. Con un esempio.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Per prendere l’abitudine di scrivere, scegli un momento che nella tua giornata esiste già, scrivici dentro qualcosa di molto piccolo e torna dopo i giorni in cui non l’hai fatto. Non serve altro. La cosa che conta di più è tornare.\n\nMolti di noi credono che i veri scrittori si siedano ogni mattina pieni di idee. Alcuni lo fanno. Altri scrivono in una macchina parcheggiata, in autobus o la domenica sera quando i piatti sono lavati, e nel libro la differenza non la vede nessuno.\n\nQuindi non devi prima diventare un’altra persona. Devi solo scoprire quando la persona che sei già ha venti minuti.",
 "steps": [
  {
   "heading": "La routine di scrittura di Anthony Trollope: un orologio e un caffè",
   "body": "Anthony Trollope lavorava a tempo pieno alle poste, e intanto scrisse decine di romanzi. Nella [sua autobiografia](/s/an-autobiography-xekicv) spiega come. Ogni mattina alle cinque e mezza era al tavolo, con l’orologio davanti, e pretendeva da sé stesso 250 parole ogni quarto d’ora.\n\nFa paura. Ma guarda come l’ha reso possibile.\n\n- **Aveva qualcuno che lo aiutava.** Un vecchio domestico riceveva qualche soldo in più per svegliarlo e portargli il caffè. Trollope dice che forse deve più a quell’uomo che a chiunque altro.\n- **Cominciava da qualcosa di facile.** “Iniziavo sempre il mio compito leggendo il lavoro del giorno prima”. Ci voleva mezz’ora, e poi era di nuovo dentro la storia.\n- **Annotava quello che faceva.** Per ogni libro teneva un diario con il numero di pagine di ogni giorno.\n- **Finiva presto.** All’ora di colazione era libero.\n\nAndava anche a caccia, giocava a carte e passava settimane all’estero. L’abitudine serviva a lasciare spazio anche al resto della vita.\n\nL’orologio non ti serve, e le cinque e mezza sono facoltative. Il caffè, invece, vale la pena copiarlo."
  },
  {
   "heading": "Come trovare il tempo di scrivere",
   "body": "“Quando avrò tempo” è un giorno che non arriva mai. È meglio chiederti che cosa fai già ogni giorno senza doverlo decidere.\n\nTorni a casa da scuola o dal lavoro. Aspetti che bolla l’acqua della pasta. Sei in treno. Metti in carica il telefono. Prendi uno di questi momenti e metti la scrittura subito dopo.\n\n*Quando ho messo in carica il telefono, scrivo.*\n\nAdesso l’abitudine vecchia ti ricorda quella nuova, e tu non devi tenere a mente niente. In inglese a volte si chiama *habit stacking*, impilare le abitudini.\n\nProva qualche posto prima di decidere. Se alle dieci di sera dormi già, la sedia delle dieci di sera è la sedia sbagliata, e questo non dice niente del tuo talento. Nota dove ti dimentichi di guardare l’ora. È quello il tuo posto.\n\nE dillo a chi vive con te. “Scrivo fino alle otto” funziona meglio di una porta chiusa che nessuno capisce."
  },
  {
   "heading": "Quante parole bisogna scrivere al giorno?",
   "body": "Meno di quelle che pensi. Scegli qualcosa di così piccolo che riusciresti a farlo anche in una brutta giornata, con il raffreddore.\n\n- tre righe\n- dieci minuti\n- una battuta di dialogo\n- 100 parole, circa un terzo di pagina in un libro\n\nSembra ridicolo, e funziona per due motivi. Contro tre righe non c’è scusa che regga. E quando ne hai scritte tre, hai ancora la penna in mano, e spesso la quarta arriva da sola.\n\nIn una buona giornata scrivi quanto vuoi. Però non alzare l’obiettivo per questo. L’obiettivo piccolo è per le giornate brutte.\n\nI numeri crescono più in fretta di quanto si pensi. Cento parole, quattro giorni a settimana, fanno più di 20.000 parole in un anno. È un libro breve, oppure dieci storie lunghe, fatte di pezzetti che nessuno ha notato."
  },
  {
   "heading": "Un programma di scrittura per una settimana, già compilato",
   "body": "Ecco come potrebbe essere la settimana di qualcuno che ha 16 anni, va a scuola e ha un fratellino. Il piano è di quattro giorni, dopo cena, dieci minuti.\n\n- **Lunedì:** 12 minuti. Milo arriva al negozio. 140 parole.\n- **Martedì:** niente. Domani verifica di matematica.\n- **Mercoledì:** 10 minuti. Ho solo riletto il lunedì e trasformato il cane in un gatto.\n- **Giovedì:** 25 minuti! Le ha mentito. Non sapevo che l’avrebbe fatto. 380 parole.\n- **Venerdì:** niente. Compleanno.\n- **Sabato:** 4 minuti al telefono, in autobus. Ho scritto quello che diceva la signora accanto a me.\n- **Domenica:** niente. Dimenticato.\n\nÈ una buona settimana? Sì. Contiene quattro giorni di scrittura, 520 parole di storia, un gatto e una frase rubata.\n\nGuarda il mercoledì e il sabato. Rileggere e cambiare qualcosa è scrivere. Lo è anche ascoltare in autobus. Se conti solo le parole nuove, penserai di aver fallito proprio in quei due giorni, e senza il mercoledì il giovedì non ci sarebbe stato."
  },
  {
   "heading": "Che cosa fare quando salti un giorno, o un mese",
   "body": "Salterai dei giorni. Succede a tutti noi, e non rompe niente. In uno studio dello University College London, nel 2009, ci vollero in media circa 66 giorni prima che un’abitudine nuova sembrasse automatica. Ad alcune persone ne servirono molti di più, ad altre molti di meno. Saltare un giorno solo non faceva una vera differenza.\n\nQuello che fa smettere le persone è come si sentono dopo. *Ho rovinato tutto. Devo recuperare. Ricomincio per bene a gennaio.*\n\nQuindi prepara un modo per tornare prima di averne bisogno.\n\n- Non recuperare niente. Le parole di ieri sono andate, e a oggi bastano le sue.\n- Il primo giorno, fai ancora meno del solito. Una frase.\n- Leggi l’ultima pagina che ti è piaciuta e cambia una parola. Ecco, ci sei di nuovo dentro.\n\nSe è passato un mese, racconta la storia a qualcuno, o al telefono, in due minuti. Ti accorgerai di che cosa ti interessa ancora, ed è da lì che si riparte.\n\nAnche una pausa può far parte del lavoro. Nessuno deve scrivere per forza in una settimana di esami, o in una settimana triste."
  },
  {
   "heading": "Lascia qualcosa per domani",
   "body": "La parte più difficile sta quasi sempre nei primi tre minuti. Puoi occupartene il giorno prima.\n\n**Fermati a metà.** Posa la penna quando sai ancora che cosa viene dopo. C’è chi si ferma addirittura a metà di una frase.\n\n**Lasciati un biglietto.** Per esempio: *Lei apre la scatola. È vuota, ma profuma di arancia.*\n\n**Lascia la pagina aperta.** Sulla scrivania, sullo schermo, ovunque ti capiti di passarci davanti.\n\nSe scrivi a capitoli e c’è chi ti segue, hai un’altra cosa che ti tira. Qualcuno aspetta. Scegli un giorno che riesci a rispettare anche in un brutto mese, fosse solo una domenica su quattro, e tieni un capitolo di riserva per la settimana in cui andrà tutto storto. Chi legge perdona la lentezza. Fa più fatica a seguirti se non sa mai quando arriva il prossimo."
  },
  {
   "heading": "Tieni il conto, se ti piace contare",
   "body": "C’è chi adora veder crescere una fila di crocette. Bastano un calendario di carta e una penna. Trollope aveva il suo diario.\n\nSu {{productName}} puoi scegliere quanti giorni a settimana vuoi scrivere. Vai su Impostazioni, poi su Lettura e aspetto, e cerca “Giorni di scrittura”. Un giorno conta quando salvi parole nuove, e lo vedi solo tu. Un giorno in cui hai solo riletto o tagliato lì non viene contato, ma è comunque un giorno di scrittura. Quello che ti si chiede sono i giorni, quindi tre righe valgono quanto tre pagine.\n\nScegli meno giorni di quelli che vorresti. Se dici tre e scrivi quattro volte, la domenica sarà bellissima. Se dici sette e scrivi quattro volte, avrai scritto esattamente lo stesso e ci starai male.\n\nE se contare ti mette ansia, non farlo. C’è chi scrive meglio quando nessuno tiene il conto, nemmeno chi scrive. L’abitudine serve a portarti fino alla pagina. Se il numero comincia a essere più importante della storia, dimenticalo per un po’."
  },
  {
   "heading": "Quando la routine di scrittura non fa per te",
   "body": "Non tutti lavorano a pezzetti, ogni giorno. C’è chi non scrive niente per settimane e poi sparisce dentro una storia per un fine settimana intero. Se così porti a termine le cose, è un’abitudine anche questa, con un battito più lento. Difendi quei fine settimana.\n\nSe non puoi scrivere a un’ora fissa perché le tue giornate non sono mai uguali, usa un segnale al posto dell’orologio. Una canzone. Una tazza. Sempre lo stesso angolo della biblioteca. Dopo un po’, la canzone sa a che cosa serve.\n\nSe la parte difficile è scrivere senza compagnia, siediti con qualcuno. Due persone, venti minuti, senza parlare, e poi ognuno legge una riga ad alta voce. Si chiama sprint di scrittura.\n\nCambia modo quando quello che usi smette di funzionare. Un’abitudine è solo un sentiero che hai percorso così tante volte da trovarlo al buio. Puoi sempre aprirne un altro."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede un piano e poi una settimana. Compila il tuo prima di leggere quello di qualcun altro. Questo è di un padre di due figli che consegna pacchi con il furgone.\n\n**Dopo che cosa?** Dopo aver parcheggiato il furgone e prima di scendere.\n\n**Quanto piccolo?** Cinque righe, sul telefono.\n\n**Quanti giorni?** Tre.\n\n**Il mio modo per tornare:** una riga su qualcosa che ho visto oggi.\n\n**Com’è andata:** Lunedì, cinque righe. Martedì, ha chiamato mia moglie, niente. Mercoledì, sono rimasto mezz’ora nel furgone e si è sciolto il gelato. Venerdì, una riga: *Una donna ha firmato per un pacco e l’ha abbracciato.*\n\n**Che cosa cambio:** niente gelato il mercoledì. E voglio sapere che cosa c’era nel pacco.\n\nHa fatto tre giorni, proprio come aveva previsto. Ma la riga da guardare è l’ultima. L’abitudine gli ha dato un minuto di scrittura il venerdì, e in quel minuto ha trovato una storia."
  }
 ],
 "example": {
  "title": "Un’autobiografia",
  "author": "Anthony Trollope",
  "text": "Leggi il capitolo 7, dove Trollope spiega il diario che teneva per ogni libro. Nota che cosa fa quando è stato pigro per un giorno o due. Poi decidi quanto ne vorresti nella tua vita. È molto severo, e si diverte più di quanto ammetta.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "Una settimana",
  "text": "Scrivi quattro righe brevi.\n\n- Dopo che cosa scrivo?\n- Quanto è piccolo?\n- Quanti giorni questa settimana?\n- Qual è il mio modo per tornare quando ne salto uno?\n\nPoi vivi la settimana, e annota una riga per ogni giorno, anche per i giorni in cui non è successo niente.\n\nL’ultimo giorno cambia una cosa nel piano. Rendilo più facile, non più difficile.\n\nSe vuoi cominciare subito, imposta un timer di dieci minuti e inizia una storia su {{productName}} con un account gratuito. E il lunedì è fatto.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Come prendere l’abitudine di scrivere: una settimana di esempio",
  "description": "Come prendere l’abitudine di scrivere: trovare il tempo, darsi un piccolo obiettivo, vedere una settimana di esempio e tornare dopo i giorni saltati.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como criar um hábito de escrita que sobrevive a uma semana cheia
select pg_temp.publish_guide_translation('keeping-a-writing-habit', 'pt', $json${
 "title": "Como criar um hábito de escrita que sobrevive a uma semana cheia",
 "summary": "Uma semana de escrita preenchida, uma meta pequena o bastante para cumprir e um jeito de voltar depois de falhar alguns dias.",
 "subtitle": "Como achar tempo para escrever, que tamanho uma meta pode ter e o que fazer depois de duas semanas sem uma palavra. Com um exemplo.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 3,
 "minutes": 12,
 "intro": "Para criar um hábito de escrita, escolha um momento que já existe no seu dia, escreva nele alguma coisa bem pequena e volte depois dos dias em que não deu. É só isso. O mais importante é voltar.\n\nMuita gente acredita que escritores de verdade se sentam toda manhã cheios de ideias. Alguns fazem isso. Outros escrevem num carro estacionado, no ônibus ou no domingo à noite, depois de lavar a louça, e no livro ninguém vê a diferença.\n\nEntão você não precisa virar outra pessoa primeiro. Só precisa descobrir quando a pessoa que você já é tem vinte minutos.",
 "steps": [
  {
   "heading": "A rotina de escrita de Anthony Trollope: um relógio e um café",
   "body": "Anthony Trollope trabalhava em tempo integral nos correios e, além disso, escreveu dezenas de romances. Em [sua autobiografia](/s/an-autobiography-xekicv), ele explica como. Todas as manhãs, às cinco e meia, estava à mesa com o relógio na frente, e exigia de si mesmo 250 palavras a cada quinze minutos.\n\nParece assustador. Mas veja como ele tornou isso possível.\n\n- **Ele tinha ajuda.** Um velho criado ganhava um dinheiro extra para acordá-lo e trazer o café. Trollope diz que talvez deva mais a esse homem do que a qualquer outra pessoa.\n- **Ele começava por algo fácil.** “Eu sempre começava a minha tarefa lendo o trabalho do dia anterior”. Levava meia hora, e então ele estava de novo dentro da história.\n- **Ele anotava o que fazia.** Para cada livro, tinha um diário com o número de páginas de cada dia.\n- **Ele terminava cedo.** Na hora do café da manhã, estava livre.\n\nEle também caçava, jogava cartas e passava semanas no exterior. O hábito existia para que o resto da vida também coubesse.\n\nVocê não precisa do relógio, e cinco e meia é opcional. Já o café vale a pena copiar."
  },
  {
   "heading": "Como achar tempo para escrever",
   "body": "“Quando eu tiver tempo” é um dia que nunca chega. É melhor perguntar o que você já faz todos os dias sem precisar decidir.\n\nVocê chega em casa da escola ou do trabalho. Espera a água do macarrão ferver. Vai sentado no trem. Põe o telefone para carregar. Pegue um desses momentos e ponha a escrita logo depois.\n\n*Depois de pôr o telefone para carregar, eu escrevo.*\n\nAgora o hábito antigo lembra você do novo, e não é preciso guardar nada na cabeça. Em inglês, isso às vezes se chama *habit stacking*, empilhar hábitos.\n\nExperimente alguns lugares antes de decidir. Se às dez da noite você já está dormindo, a cadeira das dez da noite é a cadeira errada, e isso não diz nada sobre o seu talento. Repare onde você se esquece de olhar as horas. É ali o seu lugar.\n\nE avise quem mora com você. “Vou escrever até as oito” funciona melhor do que uma porta fechada que ninguém entende."
  },
  {
   "heading": "Quantas palavras escrever por dia?",
   "body": "Menos do que você pensa. Escolha algo tão pequeno que daria para fazer num dia ruim, com resfriado.\n\n- três linhas\n- dez minutos\n- uma fala de diálogo\n- 100 palavras, cerca de um terço de página num livro\n\nParece bobagem, e funciona por dois motivos. Não existe desculpa que resista a três linhas. E, quando já escreveu três, você ainda está com a caneta na mão, e muitas vezes a quarta vem sozinha.\n\nNum dia bom, escreva o quanto quiser. Só não aumente a meta por causa disso. A meta pequena é para os dias ruins.\n\nOs números crescem mais rápido do que se imagina. Cem palavras, quatro dias por semana, dão mais de 20.000 palavras em um ano. É um livro curto, ou dez histórias longas, feitas de pedacinhos em que ninguém reparou."
  },
  {
   "heading": "Um plano de escrita para uma semana, já preenchido",
   "body": "Veja como poderia ser a semana de alguém que tem 16 anos, vai à escola e tem um irmão pequeno. O plano são quatro dias, depois do jantar, dez minutos.\n\n- **Segunda:** 12 minutos. Milo chega à loja. 140 palavras.\n- **Terça:** nada. Prova de matemática amanhã.\n- **Quarta:** 10 minutos. Só reli a segunda e troquei o cachorro por um gato.\n- **Quinta:** 25 minutos! Ele mentiu para ela. Eu não sabia que ele ia fazer isso. 380 palavras.\n- **Sexta:** nada. Aniversário.\n- **Sábado:** 4 minutos no telefone, no ônibus. Anotei o que a mulher ao meu lado disse.\n- **Domingo:** nada. Esqueci.\n\nÉ uma boa semana? É. Ela tem quatro dias de escrita, 520 palavras de história, um gato e uma frase roubada.\n\nOlhe a quarta e o sábado. Reler e mudar alguma coisa é escrever. Escutar no ônibus também. Se você contar só as palavras novas, vai achar que falhou justamente nesses dois dias, e sem a quarta não teria existido a quinta."
  },
  {
   "heading": "O que fazer depois de falhar um dia, ou um mês",
   "body": "Você vai falhar alguns dias. Acontece com todos nós, e não estraga nada. Num estudo da University College London, em 2009, as pessoas precisaram em média de uns 66 dias até que um hábito novo parecesse automático. Algumas precisaram de muito mais, outras de muito menos. Pular um dia não fazia quase diferença.\n\nO que faz as pessoas pararem é a sensação depois. *Estraguei tudo. Tenho que compensar. Em janeiro eu recomeço direito.*\n\nEntão tenha pronto um jeito de voltar antes de precisar dele.\n\n- Não compense nada. As palavras de ontem já passaram, e hoje só precisa das suas.\n- No primeiro dia de volta, faça menos do que o normal. Uma frase.\n- Leia a última página de que gostou e mude uma palavra nela. Pronto, você está dentro de novo.\n\nSe já faz um mês, conte a história para alguém, ou para o telefone, em dois minutos. Você vai ouvir o que ainda interessa, e é por ali que dá para continuar.\n\nUma pausa também pode fazer parte do trabalho. Ninguém precisa escrever durante uma semana de provas, nem durante uma semana triste."
  },
  {
   "heading": "Deixe alguma coisa para amanhã",
   "body": "A parte mais difícil quase sempre está nos três primeiros minutos. Você pode cuidar deles no dia anterior.\n\n**Pare no meio.** Largue a caneta enquanto ainda sabe o que vem depois. Há quem pare até no meio de uma frase.\n\n**Deixe um bilhete para você.** Algo assim: *Ela abre a caixa. Está vazia, mas tem cheiro de laranja.*\n\n**Deixe a página aberta.** Na mesa, na tela, em qualquer lugar por onde você vá passar.\n\nSe você escreve em capítulos e tem gente acompanhando, há mais uma coisa que puxa você de volta. Alguém está esperando. Escolha um dia que dê para cumprir até num mês ruim, mesmo que seja só um domingo a cada quatro, e guarde um capítulo de reserva para a semana em que tudo der errado. Quem lê perdoa a demora. Difícil é acompanhar quando nunca se sabe o dia."
  },
  {
   "heading": "Conte os dias, se você gosta de contar",
   "body": "Algumas pessoas adoram ver uma fileira de marcas crescer. Basta um calendário de papel e uma caneta. Trollope tinha o diário dele.\n\nNo {{productName}}, você pode escolher quantos dias por semana quer escrever. Vá em Configurações, depois em Leitura e aparência, e procure “Dias de escrita”. Um dia conta quando você salva palavras novas, e só você pode ver isso. Um dia em que você só releu ou cortou não é contado ali, mas ainda é um dia de escrita. O que se pede são dias, então três linhas valem tanto quanto três páginas.\n\nEscolha menos dias do que gostaria. Se disser três e escrever quatro, o domingo vai ser uma delícia. Se disser sete e escrever quatro, você vai ter escrito exatamente a mesma coisa e vai se sentir mal por isso.\n\nE se contar deixa você com ansiedade, não conte. Algumas pessoas escrevem melhor quando ninguém está contando, nem elas mesmas. O hábito serve para levar você até a página. Se o número começar a ficar mais importante do que a história, esqueça dele por um tempo."
  },
  {
   "heading": "Quando rotina de escrita não é a sua praia",
   "body": "Nem todo mundo trabalha em pedacinhos diários. Algumas pessoas passam semanas sem escrever nada e depois somem dentro de uma história por um fim de semana inteiro. Se é assim que você termina as coisas, isso também é um hábito, com o coração batendo mais devagar. Proteja esses fins de semana.\n\nSe você não consegue escrever em um horário fixo porque os seus dias nunca são iguais, use um sinal no lugar do relógio. Uma música. Uma caneca. Sempre o mesmo canto da biblioteca. Depois de um tempo, a música sabe para que serve.\n\nSe o difícil é escrever sem companhia, sente-se com alguém. Duas pessoas, vinte minutos, sem conversa, e depois cada uma lê uma linha em voz alta. Isso se chama sprint de escrita.\n\nMude de método quando ele parar de funcionar. Um hábito é só uma trilha que você percorreu tantas vezes que consegue achar no escuro. Sempre dá para abrir outra."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede um plano e depois uma semana. Preencha o seu antes de ler o de outra pessoa. Este é de um pai de dois filhos que entrega encomendas numa van.\n\n**Depois de quê?** Depois de estacionar a van e antes de descer.\n\n**De que tamanho?** Cinco linhas, no telefone.\n\n**Quantos dias?** Três.\n\n**Meu jeito de voltar:** uma linha sobre alguma coisa que vi hoje.\n\n**O que aconteceu:** Segunda, cinco linhas. Terça, minha mulher ligou, nada. Quarta, fiquei meia hora na van, e o sorvete derreteu. Sexta, uma linha: *Uma mulher assinou o recibo de um pacote e abraçou o pacote.*\n\n**O que vou mudar:** nada de sorvete na quarta. E quero saber o que havia no pacote.\n\nEle fez três dias, exatamente como planejou. Mas é para a última linha que vale a pena olhar. O hábito deu a ele um minuto de escrita na sexta, e nesse minuto ele encontrou uma história."
  }
 ],
 "example": {
  "title": "Uma autobiografia",
  "author": "Anthony Trollope",
  "text": "Leia o capítulo 7, em que Trollope explica o diário que fazia para cada livro. Repare no que ele faz quando teve preguiça por um dia ou dois. Depois decida quanto disso você gostaria de ter na sua própria vida. Ele é muito rigoroso, e se diverte mais do que admite.",
  "link": "/s/an-autobiography-xekicv"
 },
 "tryIt": {
  "title": "Uma semana",
  "text": "Escreva quatro linhas curtas.\n\n- Depois de quê vou escrever?\n- De que tamanho é?\n- Quantos dias esta semana?\n- Qual é o meu jeito de voltar quando eu falhar um?\n\nDepois viva a semana e anote uma linha para cada dia, também para os dias em que não houve nada.\n\nNo último dia, mude uma coisa no plano. Deixe-o mais fácil, não mais difícil.\n\nSe quiser começar agora mesmo, ponha um timer de dez minutos e comece uma história no {{productName}} com uma conta grátis. Pronto, a segunda está feita.",
  "minutes": 10
 },
 "related": [
  "beating-writers-block",
  "writing-in-chapters",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Como criar um hábito de escrita: uma semana de exemplo",
  "description": "Como criar um hábito de escrita: achar tempo, definir uma meta diária pequena, ver uma semana de exemplo e voltar depois de falhar alguns dias.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Drepturile de autor când scrii: cum rămâne al tău ce e al tău
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'ro', $json${
 "title": "Drepturile de autor când scrii: cum rămâne al tău ce e al tău",
 "summary": "Ce îți aparține din clipa în care scrii și ce să citești înainte să publici undeva.",
 "subtitle": "Ce protejează drepturile de autor, ce îți poate cere un site sau un concurs și mici obiceiuri care ajută dacă te copiază cineva.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "O poveste e a ta din clipa în care o scrii. În cele mai multe țări, drepturile de autor încep de la sine. Nu trebuie să înregistrezi nimic, să plătești pe cineva sau să pui un © în josul paginii.\n\nCând ceva merge prost, de obicei se întâmplă mai târziu: apăsăm pe *Sunt de acord* fără să citim sau nu avem o copie a noastră. Amândouă se pot evita ușor.\n\nGhidul acesta e pentru cei care scriu, în cuvinte simple. Legile diferă de la o țară la alta, așa că nu-ți poate spune ce să faci într-o dispută adevărată. Pentru asta, întreabă un avocat, o organizație de scriitori sau, dacă ai sub 18 ani, mai întâi un adult în care ai încredere.",
 "steps": [
  {
   "heading": "Drepturile de autor și Colind de Crăciun: ce a pățit Dickens",
   "body": "În decembrie 1843, Charles Dickens a publicat [*Colind de Crăciun*](/s/a-christmas-carol-classic). Peste câteva săptămâni, o revistă ieftină vindea o versiune a ei, cu mici schimbări. Dickens a mers la tribunal. Judecătorul nici n-a avut nevoie să-i asculte avocatul.\n\n> „Pirații”, i-a scris el unui prieten, „sunt făcuți praf.”\n\nCâștigase. Apoi a aflat că trebuia să-și plătească singur toate cheltuielile. Vreo doi ani mai târziu, când s-a întâmplat din nou, a hotărât să nu mai meargă la tribunal. A scris că fusese tratat „ca și cum eu aș fi fost hoțul, nu cel furat”.\n\nDouă lucruri din povestea asta sunt de folos și azi.\n\n- **Povestea era a lui,** iar schimbările făcute de ceilalți n-au făcut-o a lor.\n- **Să ai dreptate poate costa mult.** De asta e bine să ai căi simple de a-ți proteja textele, cu mult înainte să aibă cineva nevoie de un judecător.\n\nPovestea arată și ce nu poate face o copie. Nimeni nu-și mai amintește cum se numea revista aceea."
  },
  {
   "heading": "Ce protejează drepturile de autor?",
   "body": "Drepturile de autor protejează felul în care ai scris ceva. Nu protejează ideea din spate.\n\n**De obicei protejate:** propozițiile tale, poezia ta, capitolele tale, personajele tale când sunt desenate în amănunt și ciornele din sertar.\n\n**De obicei neprotejate:** o idee, un titlu obișnuit, o expresie des folosită, un fapt sau un tip de poveste.\n\nSă zicem că scrii despre o fată care repară ceasuri și găsește unul care fusese îngropat odată cu bunicul ei. Altcineva poate scrie și el despre o fată care repară ceasuri. Dar nu poate să-ți ia paginile, să schimbe numele fetei și să spună că sunt ale lui.\n\nPoate părea nedrept, dar e și un dar. Dacă ideile ar avea stăpân, nimeni n-ar mai putea scrie o poveste cu fantome. Înseamnă că poți folosi și tu un internat pentru vrăjitori, cât timp școala, oamenii și propozițiile sunt ale tale.\n\nAșa că nu-ți face prea multe griji când îi spui cuiva ideea ta. Dă-le la doi oameni aceeași idee și o să ai două povești."
  },
  {
   "heading": "Ce e o licență? Cum dai voie să se publice",
   "body": "Când publici undeva, dai o permisiune. De multe ori i se spune licență. Un site are nevoie de ea, fiindcă fără ea nu poate arăta nimănui povestea ta.\n\nÎntrebarea importantă e cât de mare e permisiunea. Compară-le pe acestea două. Amândouă sunt inventate.\n\n**Mică:** *Îți păstrezi drepturile de autor. Ne dai voie să arătăm povestea ta pe acest site cât timp o lași aici.*\n\n**Mare:** *Ne cedezi toate drepturile asupra poveștii tale, în orice formă, pentru totdeauna, iar noi o putem modifica și o putem da mai departe.*\n\nCu prima, îți poți lua povestea acasă mâine. Cu a doua, s-ar putea să trebuiască să ceri voie altcuiva ca să-ți publici propria carte.\n\nCea mare nu e mereu o greșeală. O editură care plătește bine poate cere mult, iar tu poți spune da. Dar trebuie să fie o hotărâre luată de tine și trebuie să știi ce ai primit în schimb."
  },
  {
   "heading": "Ce să cauți în termenii unui site sau ai unui concurs",
   "body": "Puțini oameni citesc fiecare rând. Dacă ai cinci minute, caută pe pagină cuvintele astea. Pentru termenii scriși în engleză, cuvântul englezesc e în paranteză.\n\n- **„exclusiv” (*exclusive*)**: poți publica aceeași poveste în altă parte? *Neexclusiv* înseamnă da.\n- **„toate drepturile”, „a ceda” (*all rights, assign, transfer*)**: mai e a ta după aceea?\n- **„perpetuu”, „irevocabil” (*perpetual, irrevocable*)**: se încheie permisiunea când ștergi povestea?\n- **„a modifica”, „a adapta”, „a traduce” (*modify, adapt, translate*)**: au voie s-o schimbe?\n- **„a antrena”, „AI”, „învățare automată” (*train, AI, machine learning*)**: ce au voie să hrănească cu ea?\n- **„lucrări înscrise” (*entries*)**: un concurs vrea drepturi asupra tuturor poveștilor primite sau doar asupra celor câștigătoare?\n\nDacă un cuvânt e acolo, nu e neapărat rău. Citește propoziția din jurul lui. Dacă n-o înțelegi, întreabă-i. Un răspuns cinstit, în cuvinte simple, e semn bun, iar lipsa unui răspuns e tot un răspuns.\n\nSalvează o copie a termenilor în ziua în care îi accepți. La anul pot arăta altfel. Dacă ai sub 18 ani, citește-i cu un părinte sau tutore înainte să trimiți ceva la un concurs ori să semnezi un contract."
  },
  {
   "heading": "Dacă publici online, te mai ia o revistă?",
   "body": "Asta îi surprinde pe mulți dintre cei care scriu. Unele reviste, concursuri și edituri iau doar texte care n-au mai fost publicate niciodată, iar pentru multe dintre ele o pagină web publică se pune la socoteală, chiar dacă au citit-o doar nouă oameni.\n\nAșa că hotărăște-te înainte să apeși pe buton.\n\n- **Vrei cititori acum.** Publică. Pentru cele mai multe povești, tocmai asta contează, să fie citite.\n- **Vrei s-o trimiți întâi la o revistă sau la un concurs.** Citește regulamentul și caută cuvintele „inedit” sau „drepturi de primă publicare”. Ține-o privată până îți răspund.\n- **Le vrei pe amândouă.** Publică o poveste și trimite alta. Sau arată începutul câtorva oameni și păstrează restul.\n\nDe la privat la public poți trece oricând. Drumul înapoi e mai greu. Dacă retragi o poveste, nu redevine inedită în ochii tuturor.\n\nCu o carte e altfel. Multe cărți au început ca niște capitole publicate online. Dacă într-o zi vrea cineva s-o publice pe a ta, spune-i cinstit pe unde a mai fost."
  },
  {
   "heading": "Ce putem face aici cu povestea ta și ce nu putem",
   "body": "Ar trebui să ne pui și nouă aceleași întrebări. Astea sunt răspunsurile scurte, iar pe pagina [Drepturile scriitorilor](/help/writers-rights) le găsești din nou. Cele lungi sunt în [termeni](/legal/terms).\n\n**Păstrezi toate drepturile asupra a ceea ce scrii.** Dai {{productName}} permisiunea de a stoca povestea ta și de a o arăta cititorilor pe care îi alegi tu. Nu e exclusivă, așa că poți publica povestea oriunde altundeva, și se încheie când ștergi povestea. Unele copii pot rămâne în copiile noastre de rezervă până la 30 de zile după aceea.\n\n**Nu avem voie** s-o vindem, s-o tipărim, s-o traducem, s-o modificăm sau s-o dăm altora pentru scopurile lor. Dacă vom vrea vreodată mai mult, trebuie să te întrebăm întâi, separat și în scris. Există o singură excepție: dacă o poveste e raportată și moderatorii noștri nu îi cunosc limba, textul poate fi tradus automat pentru ei, doar ca să poată decide asupra raportării. N-o folosim ca să antrenăm AI și nu lăsăm pe altcineva să o facă.\n\n**Nu-ți schimbăm niciodată cuvintele.** Dacă un pasaj încalcă legea sau regulile, un moderator poate ascunde povestea, îi poate schimba setările sau poate tăia acel pasaj. Ți se spune de ce și poți contesta decizia.\n\n**Tu hotărăști cine o citește.** În Setările poveștii, alegi Publică, Nelistată, adică doar cine are linkul, sau Privată.\n\nNimeni nu poate promite că o pagină de pe internet nu va fi copiată niciodată. Noi îngreunăm lucrul ăsta, dar o captură de ecran tot se poate face. Așa e pe orice site și e bine de știut înainte să publici ceva foarte personal."
  },
  {
   "heading": "Păstrează o copie și niște urme",
   "body": "Cea mai bună protecție e plictisitoare. Ai o copie a ta și poți arăta cum a crescut povestea.\n\n- Ține-o în două locuri. Un telefon poate să cadă într-un lac.\n- Păstrează ciornele, și pe cele proaste. Cine te-a copiat are doar ultima versiune.\n- Trimite-i unui prieten o poveste terminată. Acum are o dată pe ea.\n\nPe {{productName}} îți poți descărca poveștile ca fișiere Word sau PDF oricând vrei. Mergi la Setări și caută „Descarcă poveștile”. Vin și ciornele odată cu ele. Fă asta când termini ceva sau în prima zi a fiecărei luni.\n\nPoate ai auzit că trebuie să-ți trimiți o copie prin poștă și să lași plicul închis. În engleză i se spune *poor man’s copyright*, dreptul de autor al săracului. Nu-ți dă mai multe drepturi decât ai deja. Ciornele și datele sunt mai simple și pe ele le mai poți citi.\n\nÎn unele țări poți și să înregistrezi o operă. În Statele Unite, de exemplu, înregistrarea poate fi necesară înainte să mergi la tribunal. Cele mai multe povești n-au nevoie niciodată de așa ceva."
  },
  {
   "heading": "Ce faci dacă îți copiază cineva povestea",
   "body": "O să-ți bată inima tare. Fă lucrurile astea în ordinea asta și nu-i scrie întâi persoanei.\n\n1. **Salvează ce vezi.** Fă capturi de ecran în care se văd adresa și data.\n2. **Compară.** Pune cele două texte unul lângă altul și marchează ce e la fel. Aceeași idee e permisă. Aceleași propoziții sunt altă treabă.\n3. **Anunță site-ul pe care se află copia.** Cele mai multe au un formular pentru asta. Spune care e opera ta, unde e copia și cum poți arăta că a ta e mai veche. Formularul îți poate cere numele real, iar unele site-uri îl dau mai departe celeilalte persoane. Dacă ai sub 18 ani, completează-l cu un adult în care ai încredere.\n4. **Cere ajutor** dacă nu se oprește sau dacă e vorba de bani.\n\nDacă se întâmplă aici, folosește butonul Raportează și alege „Drepturi de autor” sau „Copiat dintr-o lucrare publicată”, dacă textul vine dintr-o carte ori dintr-un articol. Raportarea o citește un om, iar celălalt scriitor poate răspunde. E corect așa, fiindcă uneori chiar ați avut amândoi aceeași idee, în același weekend ploios.\n\nAceleași reguli îi protejează pe ceilalți de noi. Un citat trebuie să fie scurt și să numească autorul și sursa. Când dai cuvintele altcuiva drept ale tale, asta se numește plagiat. Un fanfiction are nevoie de cuvintele lui și de o etichetă și nu poate fi vândut. Dacă folosești un pasaj scris de altcineva și speri să nu observe nimeni, știi deja răspunsul."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere să citești regulile unui loc în care ai putea publica. Fă-l întâi pe al tău. Regulile astea sunt inventate, pentru un concurs numit Lampa Albastră.\n\n> Trimițându-ne o poveste, confirmi că e opera ta și că nu a mai fost publicată. Îți păstrezi drepturile de autor. Putem publica poveștile câștigătoare pe site-ul nostru timp de un an. Putem folosi toate lucrările înscrise, în orice formă, pentru a promova concursul.\n\n**Rămâne a mea?** Da. Așa scrie.\n\n**Ce au voie să facă?** Să arate câștigătoarele timp de un an. E corect.\n\n**Când se încheie?** După un an, pentru câștigătoare. Pentru ultima propoziție nu scrie.\n\n**Ce aș întreba?** „Ce înseamnă *în orice formă* și intră aici și poveștile care nu câștigă?”\n\n**Hotărârea mea:** Le scriu. Dacă spun că e vorba doar de titlu și de câteva rânduri, trimit povestea. Dacă nu răspund, o trimit în altă parte, iar până atunci o țin privată, fiindcă nu are voie să fi fost publicată înainte.\n\nA durat șapte minute. Povestea a durat trei luni."
  }
 ],
 "example": {
  "title": "Colind de Crăciun",
  "author": "Charles Dickens",
  "text": "Citește primul capitol, apoi gândește-te la toate filmele, piesele și desenele animate pe care le știi în care un om acru e vizitat de trei fantome. Cartea e atât de veche, încât drepturile de autor au expirat, așa că acum o poate folosi oricine. Se spune că e în domeniul public. O traducere nouă sau un film nou poate avea totuși propriile drepturi. Cine a împrumutat doar ideea și cine a făcut din ea ceva nou? Poți face și tu la fel.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Cinci minute cu literele mici",
  "text": "Alege un site, un concurs sau o revistă la care ai putea trimite o poveste. Deschide regulile și răspunde la patru întrebări, câte un rând la fiecare.\n\n- Îmi păstrez drepturile de autor?\n- Ce au voie să facă cu povestea?\n- Când se încheie permisiunea?\n- Ce i-aș întreba?\n\nApoi notează-ți hotărârea.\n\nPoți începe cu noi. Citește versiunea scurtă a [termenilor](/legal/terms) și [Drepturile scriitorilor](/help/writers-rights) și vezi dacă poți răspunde la toate patru. Dacă nu poți, scrie-ne, fiindcă înseamnă că n-am fost destul de limpezi.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Drepturi de autor: a cui e o poveste publicată online?",
  "description": "E povestea ta protejată de drepturi de autor? Ce e al tău, ce verifici în termenii unui site sau concurs și ce faci dacă te copiază cineva.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Upphovsrätt för dig som skriver: så förblir texten din
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'sv', $json${
 "title": "Upphovsrätt för dig som skriver: så förblir texten din",
 "summary": "Det här är ditt från stunden då du skriver det, och det här ska du läsa innan du publicerar någonstans.",
 "subtitle": "Vad upphovsrätten skyddar, vad en webbplats eller en tävling får be om och små vanor som hjälper om någon kopierar dig.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "En berättelse är din från stunden då du skriver ner den. I de flesta länder börjar upphovsrätten gälla av sig själv. Du behöver inte registrera något, betala någon eller sätta ett © längst ner på sidan.\n\nNär något går fel händer det oftast senare, när vi trycker på *Jag godkänner* utan att läsa, eller när vi inte har någon egen kopia. Båda delarna är lätta att förebygga.\n\nDen här guiden är till för dig som skriver, med vanliga ord. Lagarna skiljer sig från land till land, så den kan inte säga hur du ska göra i en verklig tvist. Fråga då en jurist, en författarorganisation eller, om du är under 18, först en vuxen du litar på.",
 "steps": [
  {
   "heading": "Upphovsrätten och En julsaga: det här hände Dickens",
   "body": "I december 1843 gav Charles Dickens ut [*En julsaga*](/s/a-christmas-carol-classic). Några veckor senare sålde en billig tidning en egen version, med små ändringar. Dickens gick till domstol. Domaren behövde inte ens höra hans advokat.\n\n> ”Piraterna”, skrev han till en vän, ”är slagna till marken.”\n\nHan hade vunnit. Sedan visade det sig att han fick betala alla sina kostnader själv. Ett par år senare, när det hände igen, bestämde han sig för att inte gå till domstol. Han skrev att han hade behandlats ”som om jag var rånaren i stället för den rånade”.\n\nTvå saker i den här historien är fortfarande användbara.\n\n- **Berättelsen var hans,** och ändringarna som de andra hade gjort gjorde den inte till deras.\n- **Det kan bli dyrt att ha rätt.** Därför är det bra att ha enkla sätt att skydda sin text, långt innan någon behöver en domare.\n\nHistorien visar också vad en kopia inte klarar. Ingen minns vad tidningen hette."
  },
  {
   "heading": "Vad skyddar upphovsrätten?",
   "body": "Upphovsrätten skyddar det sätt du har skrivit något på. Den skyddar inte idén bakom.\n\n**Oftast skyddat:** dina meningar, din dikt, dina kapitel, dina personer när de är noga tecknade och utkasten i din låda.\n\n**Oftast inte skyddat:** en idé, en vanlig titel, ett enstaka vanligt uttryck, ett faktum eller en typ av berättelse.\n\nSäg att du skriver om en flicka som lagar klockor och hittar en som begravdes med hennes morfar. Någon annan får skriva om en flicka som lagar klockor. Men de får inte ta dina sidor, byta hennes namn och kalla dem sina.\n\nDet kan kännas orättvist, och det är också en gåva. Om idéer hade ägare kunde ingen skriva en spökhistoria till. Det betyder att du också får använda en internatskola för trollkarlar, så länge skolan, människorna och meningarna är dina egna.\n\nSå var inte alltför orolig för att berätta din idé för någon. Ge två personer samma idé, och du får två berättelser."
  },
  {
   "heading": "Vad är en licens? Så ger du lov att publicera",
   "body": "När du publicerar någonstans ger du ett tillstånd. Det kallas ofta en licens. En webbplats behöver en, för utan den får den inte visa din berättelse för någon.\n\nDen viktiga frågan är hur stort tillståndet är. Jämför de här två. Båda är påhittade.\n\n**Litet:** *Du behåller upphovsrätten. Du låter oss visa berättelsen på den här webbplatsen så länge du har den kvar här.*\n\n**Stort:** *Du ger oss alla rättigheter till berättelsen, i alla former, för alltid, och vi får ändra den och ge den vidare.*\n\nMed det första kan du ta hem din berättelse i morgon. Med det andra kan du behöva fråga någon annan innan du får ge ut din egen bok.\n\nDet stora är inte alltid fel. Ett förlag som betalar bra kan be om mycket, och du kan säga ja. Men det ska vara ett beslut du har fattat, och du ska veta vad du fick för det."
  },
  {
   "heading": "Det här ska du leta efter i villkoren",
   "body": "Få människor läser varje rad. Har du fem minuter kan du söka på sidan efter de här orden. Är villkoren på engelska står det engelska ordet inom parentes.\n\n- **”exklusiv” (*exclusive*)**: får du publicera samma berättelse någon annanstans? *Icke-exklusiv* betyder ja.\n- **”alla rättigheter”, ”överlåta” (*all rights, assign, transfer*)**: är den fortfarande din efteråt?\n- **”för all framtid”, ”oåterkallelig” (*perpetual, irrevocable*)**: tar tillståndet slut när du raderar berättelsen?\n- **”ändra”, ”bearbeta”, ”översätta” (*modify, adapt, translate*)**: får de ändra i den?\n- **”träna”, ”AI”, ”maskininlärning” (*train, machine learning*)**: vad får de mata med den?\n- **”bidrag” (*entries*)**: vill en tävling ha rättigheter till alla berättelser som skickas in, eller bara till vinnarna?\n\nAtt ett ord finns där är inte dåligt i sig. Läs meningen runt det. Förstår du den inte, fråga dem. Ett ärligt svar med vanliga ord är ett gott tecken, och inget svar är också ett svar.\n\nSpara en kopia av villkoren samma dag som du godkänner dem. Nästa år kan de se annorlunda ut. Är du under 18, läs dem tillsammans med en förälder eller vårdnadshavare innan du skickar något till en tävling eller skriver på ett avtal."
  },
  {
   "heading": "Om du publicerar på nätet, tar en tidskrift emot texten då?",
   "body": "Det här förvånar många som skriver. En del tidskrifter, tävlingar och förlag tar bara emot texter som aldrig har varit publicerade, och för många av dem räknas en offentlig webbsida, även om bara nio personer har läst den.\n\nSå bestäm dig innan du trycker på knappen.\n\n- **Du vill ha läsare nu.** Publicera. För de flesta berättelser är det att bli läst som är meningen.\n- **Du vill skicka den till en tidskrift eller en tävling först.** Läs deras regler och leta efter orden ”tidigare opublicerad” eller ”förstapubliceringsrätt”. Håll den privat tills de har svarat.\n- **Du vill båda delarna.** Publicera en berättelse och skicka in en annan. Eller visa början för några få och spara resten.\n\nDu kan alltid gå från privat till offentlig. Vägen tillbaka är svårare. Att ta bort en berättelse gör den inte opublicerad i allas ögon.\n\nMed en bok är det annorlunda. Många böcker började som kapitel på nätet. Vill någon ge ut din en dag, berätta ärligt var den har varit."
  },
  {
   "heading": "Vad vi får göra med din berättelse här, och vad vi inte får göra",
   "body": "Du ska ställa samma frågor till oss. Här är de korta svaren, och du hittar dem igen under [Skribenters rättigheter](/help/writers-rights). De långa står i [villkoren](/legal/terms).\n\n**Du behåller alla rättigheter till det du skriver.** Du ger {{productName}} tillstånd att lagra din berättelse och visa den för de läsare du väljer. Tillståndet är inte exklusivt, så du kan publicera berättelsen var som helst annars, och det upphör när du raderar berättelsen. Kopior kan ligga kvar i våra säkerhetskopior i upp till 30 dagar efter det.\n\n**Vi får inte** sälja den, trycka den, översätta den, ändra den eller ge den till andra för deras egna syften. Om vi någon gång vill mer än så måste vi fråga dig först, separat och skriftligt. Ett undantag finns: om en berättelse anmäls och våra moderatorer inte kan läsa språket får en maskin översätta den åt dem, bara för att de ska kunna avgöra anmälan. Vi använder den inte för att träna AI, och vi låter ingen annan göra det.\n\n**Vi ändrar aldrig dina ord.** Om ett avsnitt bryter mot lagen eller reglerna kan en moderator dölja berättelsen, ändra dess inställningar eller klippa bort det avsnittet. Du får veta varför, och du kan överklaga.\n\n**Du bestämmer vem som läser den.** I Berättelsens inställningar väljer du Offentlig, Olistad, som betyder bara den som har länken, eller Privat.\n\nIngen kan lova att en sida på internet aldrig blir kopierad. Vi gör det svårare, och en skärmbild går ändå att ta. Så är det på alla webbplatser, och det är bra att veta innan du publicerar något mycket personligt."
  },
  {
   "heading": "Ha en egen kopia, och spara spåren",
   "body": "Det bästa skyddet är tråkigt. Du har en egen kopia och kan visa hur berättelsen växte fram.\n\n- Ha den på två ställen. En telefon kan ramla i en sjö.\n- Spara dina utkast, också de dåliga. Den som har kopierat dig har bara den sista versionen.\n- Skicka en färdig berättelse till en vän. Nu finns det ett datum på den.\n\nPå {{productName}} kan du ladda ner dina berättelser som Word- eller pdf-filer när du vill. Gå till Inställningar och leta efter ”Ladda ner berättelser”. Dina utkast följer med. Gör det när du har blivit klar med något, eller den första dagen i varje månad.\n\nDu kanske har hört att man ska posta en kopia till sig själv och låta kuvertet vara stängt. På engelska kallas det *poor man’s copyright*, den fattiges upphovsrätt. Det ger dig inte fler rättigheter än du redan har. Utkast och datum är enklare, och du kan fortfarande läsa dem.\n\nI en del länder kan man också registrera ett verk. I USA kan det till exempel krävas innan man går till domstol. De flesta berättelser behöver det aldrig."
  },
  {
   "heading": "Så gör du om någon kopierar din berättelse",
   "body": "Hjärtat kommer att slå fort. Gör det här, i den här ordningen, och skriv inte till personen först.\n\n1. **Spara det du ser.** Ta skärmbilder där adressen och datumet syns.\n2. **Jämför.** Lägg de två texterna bredvid varandra och markera det som är lika. Samma idé är tillåten. Samma meningar är en annan sak.\n3. **Säg till webbplatsen där kopian finns.** De flesta har ett formulär för det. Skriv vilket verk som är ditt, var kopian finns och hur du kan visa att ditt är äldre. Formuläret kan fråga efter ditt riktiga namn, och en del webbplatser skickar det vidare till den andra personen. Är du under 18, fyll i det tillsammans med en vuxen du litar på.\n4. **Be om hjälp** om det inte slutar, eller om det finns pengar inblandade.\n\nHänder det hos oss, använd knappen Anmäl och välj ”Upphovsrätt”, eller ”Kopierat från ett utgivet verk” om texten kommer från en bok eller en artikel. En människa läser anmälan, och den andra skribenten kan svara. Det är rättvist, för ibland har ni faktiskt fått samma idé samma regniga helg.\n\nSamma regler skyddar andra skribenter från oss. Ett citat ska vara kort och ange författaren och källan. Att ge ut någon annans ord för sina egna kallas plagiat. Fanfiction behöver egna ord och en märkning, och den får inte säljas. Om du använder ett stycke som någon annan har skrivit och hoppas att ingen märker det, då vet du redan svaret."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "I övningen här nedanför läser du reglerna för ett ställe där du kanske vill publicera. Gör din egen först. De här reglerna är påhittade, för en tävling som heter Blå lampan.\n\n> Genom att skicka en berättelse till oss intygar du att den är ditt eget verk och inte har publicerats tidigare. Du behåller upphovsrätten. Vi får publicera de vinnande berättelserna på vår webbplats i ett år. Vi får använda alla bidrag i vilken form som helst för att göra reklam för tävlingen.\n\n**Behåller jag den?** Ja. Det står där.\n\n**Vad får de göra?** Visa vinnarna i ett år. Det är rimligt.\n\n**När tar det slut?** Efter ett år för vinnarna. För den sista meningen står det inget.\n\n**Vad skulle jag fråga?** ”Vad betyder *i vilken form som helst*, och gäller det också berättelserna som inte vinner?”\n\n**Mitt beslut:** Jag skriver till dem. Säger de att de bara menar titeln och några rader skickar jag in berättelsen. Svarar de inte skickar jag den någon annanstans, och till dess håller jag den privat, för den får inte vara publicerad tidigare.\n\nDet tog sju minuter. Berättelsen tog tre månader."
  }
 ],
 "example": {
  "title": "En julsaga",
  "author": "Charles Dickens",
  "text": "Läs det första kapitlet och tänk sedan på alla filmer, pjäser och tecknade filmer du känner till där en bitter man får besök av tre spöken. Boken är så gammal att upphovsrätten har gått ut, så nu får vem som helst använda den. En ny översättning eller film kan ändå ha sin egen upphovsrätt. Vilka lånade bara idén, och vilka gjorde något nytt av den? Du får göra detsamma.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Fem minuter med det finstilta",
  "text": "Välj en webbplats, en tävling eller en tidskrift dit du kanske vill skicka en berättelse. Öppna reglerna och svara på fyra frågor, en rad på varje.\n\n- Behåller jag upphovsrätten?\n- Vad får de göra med berättelsen?\n- När tar tillståndet slut?\n- Vad skulle jag fråga dem?\n\nSkriv sedan ner ditt beslut.\n\nDu kan börja med oss. Läs den korta versionen av [villkoren](/legal/terms) och [Skribenters rättigheter](/help/writers-rights) och se om du kan svara på alla fyra. Kan du inte det, skriv till oss, för då har vi inte varit tydliga nog.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Upphovsrätt för skribenter: vem äger en berättelse på nätet?",
  "description": "Är din berättelse skyddad av upphovsrätt? Vad som är ditt, vad du ska titta efter i villkoren och vad du gör om någon kopierar dig.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Opphavsrett for deg som skriver: slik forblir teksten din
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'nb', $json${
 "title": "Opphavsrett for deg som skriver: slik forblir teksten din",
 "summary": "Dette er ditt fra det øyeblikket du skriver det, og dette bør du lese før du publiserer noe sted.",
 "subtitle": "Hva opphavsretten beskytter, hva et nettsted eller en konkurranse kan be om, og små vaner som hjelper hvis noen kopierer deg.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "En fortelling er din fra det øyeblikket du skriver den ned. I de fleste land begynner opphavsretten å gjelde av seg selv. Du trenger ikke registrere noe, betale noen eller sette en © nederst på siden.\n\nNår noe går galt, skjer det som regel senere, når vi trykker på *Jeg godtar* uten å lese, eller når vi ikke har noen egen kopi. Begge deler er lette å forebygge.\n\nDenne guiden er for deg som skriver, med vanlige ord. Lovene er forskjellige fra land til land, så den kan ikke si hva du skal gjøre i en virkelig tvist. Spør da en jurist, en forfatterorganisasjon eller, hvis du er under 18, først en voksen du stoler på.",
 "steps": [
  {
   "heading": "Opphavsretten og Et juleeventyr: dette skjedde med Dickens",
   "body": "I desember 1843 ga Charles Dickens ut [*Et juleeventyr*](/s/a-christmas-carol-classic). Noen uker senere solgte et billig blad sin egen versjon, med små endringer. Dickens gikk til retten. Dommeren trengte ikke engang å høre advokaten hans.\n\n> «Piratene», skrev han til en venn, «er slått ned for fote.»\n\nHan hadde vunnet. Så viste det seg at han måtte betale alle kostnadene sine selv. Et par år senere, da det skjedde igjen, bestemte han seg for ikke å gå til retten. Han skrev at han var blitt behandlet «som om jeg var raneren i stedet for den som ble ranet».\n\nTo ting i denne historien er fortsatt nyttige.\n\n- **Fortellingen var hans,** og endringene de andre hadde gjort, gjorde den ikke til deres.\n- **Det kan være dyrt å ha rett.** Derfor er det bra å ha enkle måter å beskytte teksten sin på, lenge før noen trenger en dommer.\n\nHistorien viser også hva en kopi ikke får til. Ingen husker hva bladet het."
  },
  {
   "heading": "Hva beskytter opphavsretten?",
   "body": "Opphavsretten beskytter måten du har skrevet noe på. Den beskytter ikke ideen bak.\n\n**Vanligvis beskyttet:** setningene dine, diktet ditt, kapitlene dine, personene dine når de er tegnet i detalj, og utkastene i skuffen din.\n\n**Vanligvis ikke beskyttet:** en idé, en vanlig tittel, et enkelt vanlig uttrykk, et faktum eller en type fortelling.\n\nLa oss si at du skriver om en jente som reparerer klokker og finner en som ble begravet med morfaren hennes. Noen andre kan skrive om en jente som reparerer klokker. Men de kan ikke ta sidene dine, bytte navnet hennes og kalle dem sine.\n\nDet kan føles urettferdig, og det er også en gave. Hvis ideer hadde eiere, kunne ingen skrive en eneste spøkelseshistorie til. Det betyr at du også kan bruke en kostskole for trollmenn, så lenge skolen, menneskene og setningene er dine egne.\n\nSå ikke vær altfor redd for å fortelle noen om ideen din. Gi to personer den samme, og du får to fortellinger."
  },
  {
   "heading": "Hva er en lisens? Slik gir du lov til å publisere",
   "body": "Når du publiserer et sted, gir du en tillatelse. Den kalles ofte en lisens. Et nettsted trenger en, for uten den kan det ikke vise fortellingen din til noen.\n\nDet viktige spørsmålet er hvor stor tillatelsen er. Sammenlign disse to. Begge er oppdiktet.\n\n**Liten:** *Du beholder opphavsretten. Du lar oss vise fortellingen på dette nettstedet så lenge du har den liggende her.*\n\n**Stor:** *Du gir oss alle rettigheter til fortellingen, i alle former, for alltid, og vi kan endre den og gi den videre.*\n\nMed den første kan du ta med deg fortellingen hjem i morgen. Med den andre må du kanskje spørre noen andre før du kan gi ut din egen bok.\n\nDen store er ikke alltid feil. Et forlag som betaler godt, kan be om mye, og du kan si ja. Men det skal være en avgjørelse du har tatt, og du skal vite hva du fikk for det."
  },
  {
   "heading": "Dette bør du se etter i vilkårene",
   "body": "Få mennesker leser hver linje. Har du fem minutter, kan du søke på siden etter disse ordene. Er vilkårene på engelsk, står det engelske ordet i parentes.\n\n- **«eksklusiv» (*exclusive*)**: kan du publisere den samme fortellingen et annet sted? *Ikke-eksklusiv* betyr ja.\n- **«alle rettigheter», «overdra» (*all rights, assign, transfer*)**: er den fortsatt din etterpå?\n- **«for alltid», «ugjenkallelig» (*perpetual, irrevocable*)**: tar tillatelsen slutt når du sletter fortellingen?\n- **«endre», «bearbeide», «oversette» (*modify, adapt, translate*)**: kan de endre på den?\n- **«trene», «KI», «maskinlæring» (*train, AI, machine learning*)**: hva kan de fôre med den?\n- **«bidrag» (*entries*)**: vil en konkurranse ha rettigheter til alle fortellinger som sendes inn, eller bare til vinnerne?\n\nAt et ord står der, er ikke dårlig i seg selv. Les setningen rundt det. Forstår du den ikke, så spør dem. Et ærlig svar med vanlige ord er et godt tegn, og ikke noe svar er også et svar.\n\nLagre en kopi av vilkårene den dagen du godtar dem. Neste år kan de se annerledes ut. Er du under 18, les dem sammen med en forelder eller foresatt før du sender noe til en konkurranse eller skriver under på en kontrakt."
  },
  {
   "heading": "Hvis du publiserer på nettet, tar et tidsskrift den likevel?",
   "body": "Dette overrasker mange som skriver. Noen tidsskrifter, konkurranser og forlag tar bare imot tekster som aldri har vært publisert, og for mange av dem teller en offentlig nettside, selv om bare ni personer har lest den.\n\nSå bestem deg før du trykker på knappen.\n\n- **Du vil ha lesere nå.** Publiser den. For de fleste fortellinger er det å bli lest selve poenget.\n- **Du vil sende den til et tidsskrift eller en konkurranse først.** Les reglene deres og se etter ordene «tidligere upublisert» eller «førstepubliseringsrett». Hold den privat til de har svart.\n- **Du vil begge deler.** Publiser én fortelling og send inn en annen. Eller vis begynnelsen til noen få og behold resten.\n\nDu kan alltid gå fra privat til offentlig. Veien tilbake er vanskeligere. Å ta ned en fortelling gjør den ikke upublisert i alles øyne.\n\nMed en bok er det annerledes. Mange bøker begynte som kapitler på nettet. Hvis noen vil gi ut din en dag, så fortell dem ærlig hvor den har vært."
  },
  {
   "heading": "Hva vi har lov til å gjøre med fortellingen din her, og hva vi ikke har lov til",
   "body": "Du bør stille oss de samme spørsmålene. Her er de korte svarene, og du finner dem igjen under [Rettighetene til skribentene](/help/writers-rights). De lange står i [vilkårene](/legal/terms).\n\n**Du beholder alle rettigheter til det du skriver.** Du gir {{productName}} tillatelse til å lagre fortellingen din og vise den til de leserne du velger. Tillatelsen er ikke eksklusiv, så du kan publisere fortellingen hvor som helst ellers, og den opphører når du sletter fortellingen. Kopier kan bli liggende i sikkerhetskopiene våre i opptil 30 dager etter det.\n\n**Vi har ikke lov til** å selge den, trykke den, oversette den, endre den eller gi den til andre til deres egne formål. Hvis vi noen gang vil ha mer, må vi spørre deg først, separat og skriftlig. Det finnes ett unntak: Hvis en fortelling blir rapportert og moderatorene våre ikke kan lese språket, kan en maskin oversette den for dem, bare for at de skal kunne avgjøre rapporten. Vi bruker den ikke til å trene KI, og vi lar ingen andre gjøre det.\n\n**Vi endrer aldri ordene dine.** Hvis et avsnitt bryter loven eller reglene, kan en moderator skjule fortellingen, endre innstillingene eller klippe bort det avsnittet. Du får vite hvorfor, og du kan klage.\n\n**Du bestemmer hvem som leser den.** I Innstillinger for fortellingen velger du Offentlig, Ikke listet, som betyr bare de som har lenken, eller Privat.\n\nIngen kan love at en side på internett aldri blir kopiert. Vi gjør det vanskeligere, men det går fortsatt an å ta et skjermbilde. Slik er det på alle nettsteder, og det er greit å vite før du publiserer noe veldig personlig."
  },
  {
   "heading": "Ha din egen kopi, og ta vare på sporene",
   "body": "Den beste beskyttelsen er kjedelig. Du har din egen kopi og kan vise hvordan fortellingen ble til.\n\n- Ha den på to steder. En telefon kan falle i en innsjø.\n- Ta vare på utkastene, også de dårlige. Den som har kopiert deg, har bare den siste versjonen.\n- Send en ferdig fortelling til en venn. Nå finnes det en dato på den.\n\nPå {{productName}} kan du laste ned fortellingene dine som Word- eller PDF-filer når du vil. Gå til Innstillinger, og se etter «Last ned fortellingene». Utkastene dine følger med. Gjør det når du blir ferdig med noe, eller den første dagen i hver måned.\n\nDu har kanskje hørt at man skal sende en kopi til seg selv i posten og la konvolutten være lukket. På engelsk kalles det *poor man’s copyright*, fattigmanns opphavsrett. Det gir deg ikke flere rettigheter enn du allerede har. Utkast og datoer er enklere, og dem kan du fortsatt lese.\n\nI noen land kan man også registrere et verk. I USA kan for eksempel en registrering være nødvendig før man går til retten. De fleste fortellinger trenger det aldri."
  },
  {
   "heading": "Hva gjør du hvis noen kopierer fortellingen din?",
   "body": "Hjertet kommer til å slå fort. Gjør dette i denne rekkefølgen, og ikke skriv til personen først.\n\n1. **Lagre det du ser.** Ta skjermbilder der adressen og datoen vises.\n2. **Sammenlign.** Legg de to tekstene ved siden av hverandre og marker det som er likt. Den samme ideen er lov. De samme setningene er noe annet.\n3. **Si fra til nettstedet der kopien ligger.** De fleste har et skjema for det. Skriv hvilket verk som er ditt, hvor kopien er, og hvordan du kan vise at ditt er eldre. Skjemaet kan spørre om det virkelige navnet ditt, og noen nettsteder sender det videre til den andre personen. Er du under 18, fyll det ut sammen med en voksen du stoler på.\n4. **Be om hjelp** hvis det ikke tar slutt, eller hvis det er penger inne i bildet.\n\nSkjer det hos oss, bruker du knappen Rapporter og velger «Opphavsrett», eller «Kopiert fra et utgitt verk» hvis teksten kommer fra en bok eller en artikkel. Et menneske leser rapporten, og den andre skribenten kan svare. Det er rettferdig, for noen ganger fikk dere faktisk den samme ideen den samme regntunge helgen.\n\nDe samme reglene beskytter andre skribenter mot oss. Et sitat skal være kort og oppgi forfatteren og kilden. Å gi ut andres ord for å være sine egne kalles plagiat. Fanfiction trenger egne ord og en merking, og den kan ikke selges. Hvis du bruker et avsnitt noen andre har skrevet, og håper at ingen merker det, vet du svaret allerede."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "I øvelsen nedenfor leser du reglene for et sted der du kanskje vil publisere. Gjør din egen først. Disse reglene er oppdiktet, for en konkurranse som heter Den blå lampa.\n\n> Ved å sende oss en fortelling bekrefter du at den er ditt eget verk og ikke har vært publisert før. Du beholder opphavsretten. Vi kan publisere vinnerfortellingene på nettstedet vårt i ett år. Vi kan bruke alle bidrag i enhver form for å reklamere for konkurransen.\n\n**Beholder jeg den?** Ja. Det står der.\n\n**Hva kan de gjøre?** Vise vinnerne i ett år. Det er rimelig.\n\n**Når tar det slutt?** Etter ett år for vinnerne. For den siste setningen står det ikke noe.\n\n**Hva ville jeg spurt om?** «Hva betyr *i enhver form*, og gjelder det også fortellingene som ikke vinner?»\n\n**Avgjørelsen min:** Jeg skriver til dem. Hvis de sier at de bare mener tittelen og noen få linjer, sender jeg inn fortellingen. Hvis de ikke svarer, sender jeg den et annet sted, og fram til da holder jeg den privat, for den må ikke ha vært publisert før.\n\nDet tok sju minutter. Fortellingen tok tre måneder."
  }
 ],
 "example": {
  "title": "Et juleeventyr",
  "author": "Charles Dickens",
  "text": "Les det første kapitlet, og tenk så på alle filmene, skuespillene og tegnefilmene du kjenner der en bitter mann får besøk av tre spøkelser. Boka er så gammel at opphavsretten er utløpt, så nå kan hvem som helst bruke den. Man sier at den har falt i det fri. En ny oversettelse eller film kan likevel ha sin egen opphavsrett. Hvem lånte bare ideen, og hvem laget noe nytt av den? Du kan gjøre det samme.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Fem minutter med liten skrift",
  "text": "Velg et nettsted, en konkurranse eller et tidsskrift du kanskje vil sende en fortelling til. Åpne reglene, og svar på fire spørsmål, én linje på hvert.\n\n- Beholder jeg opphavsretten?\n- Hva kan de gjøre med fortellingen?\n- Når tar tillatelsen slutt?\n- Hva ville jeg spurt dem om?\n\nSkriv så ned avgjørelsen din.\n\nDu kan begynne med oss. Les den korte versjonen av [vilkårene](/legal/terms) og [Rettighetene til skribentene](/help/writers-rights), og se om du kan svare på alle fire. Kan du ikke det, så skriv til oss, for da har vi ikke vært tydelige nok.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Opphavsrett for skribenter: hvem eier fortellingen din på nettet?",
  "description": "Er fortellingen din beskyttet av opphavsrett? Hva som er ditt, hva du bør se etter i vilkårene, og hva du gjør hvis noen kopierer deg.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Ophavsret for dig, der skriver: sådan forbliver teksten din
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'da', $json${
 "title": "Ophavsret for dig, der skriver: sådan forbliver teksten din",
 "summary": "Det her er dit fra det øjeblik, du skriver det, og det her skal du læse, før du publicerer noget sted.",
 "subtitle": "Hvad ophavsretten beskytter, hvad et websted eller en konkurrence kan bede om, og små vaner, der hjælper, hvis nogen kopierer dig.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "En fortælling er din fra det øjeblik, du skriver den ned. I de fleste lande begynder ophavsretten at gælde af sig selv. Du behøver ikke at registrere noget, betale nogen eller sætte et © nederst på siden.\n\nNår noget går galt, sker det som regel senere, når vi trykker på *Jeg accepterer* uden at læse, eller når vi ikke selv har en kopi. Begge dele er lette at forebygge.\n\nDenne guide er til dig, der skriver, i almindelige ord. Lovene er forskellige fra land til land, så den kan ikke sige, hvad du skal gøre i en virkelig strid. Spørg i så fald en jurist, en forfatterorganisation eller, hvis du er under 18, først en voksen, du stoler på.",
 "steps": [
  {
   "heading": "Ophavsretten og Et juleeventyr: det skete der for Dickens",
   "body": "I december 1843 udgav Charles Dickens [*Et juleeventyr*](/s/a-christmas-carol-classic). Få uger senere solgte et billigt blad sin egen version med små ændringer. Dickens gik i retten. Dommeren behøvede ikke engang at høre hans advokat.\n\n> »Piraterne,« skrev han til en ven, »er slået til jorden.«\n\nHan havde vundet. Så viste det sig, at han selv måtte betale alle sine omkostninger. Et par år senere, da det skete igen, besluttede han at lade være med at gå i retten. Han skrev, at han var blevet behandlet, »som om jeg var røveren i stedet for den, der blev røvet«.\n\nTo ting i den historie er stadig nyttige.\n\n- **Fortællingen var hans,** og de ændringer, de andre havde lavet, gjorde den ikke til deres.\n- **Det kan være dyrt at have ret.** Derfor er det godt at have enkle måder at beskytte sin tekst på, længe før nogen får brug for en dommer.\n\nHistorien viser også, hvad en kopi ikke kan. Ingen husker, hvad bladet hed."
  },
  {
   "heading": "Hvad beskytter ophavsretten?",
   "body": "Ophavsretten beskytter den måde, du har skrevet noget på. Den beskytter ikke idéen bagved.\n\n**Som regel beskyttet:** dine sætninger, dit digt, dine kapitler, dine personer, når de er tegnet i detaljer, og kladderne i din skuffe.\n\n**Som regel ikke beskyttet:** en idé, en almindelig titel, et enkelt almindeligt udtryk, en kendsgerning eller en type fortælling.\n\nLad os sige, at du skriver om en pige, der reparerer ure og finder et, som blev begravet med hendes morfar. En anden må gerne skrive om en pige, der reparerer ure. Men de må ikke tage dine sider, ændre hendes navn og kalde dem deres egne.\n\nDet kan føles uretfærdigt, og det er også en gave. Hvis idéer havde ejere, kunne ingen skrive en spøgelseshistorie mere. Det betyder, at du også må bruge en kostskole for troldmænd, så længe skolen, menneskene og sætningerne er dine egne.\n\nSå vær ikke alt for bange for at fortælle nogen om din idé. Giv to mennesker den samme, og du får to fortællinger."
  },
  {
   "heading": "Hvad er en licens? Sådan giver du lov til at publicere",
   "body": "Når du publicerer et sted, giver du en tilladelse. Den kaldes ofte en licens. Et websted har brug for en, for uden den må det ikke vise din fortælling til nogen.\n\nDet vigtige spørgsmål er, hvor stor tilladelsen er. Sammenlign de her to. Begge er opdigtede.\n\n**Lille:** *Du beholder ophavsretten. Du lader os vise fortællingen på dette websted, så længe du har den liggende her.*\n\n**Stor:** *Du giver os alle rettigheder til fortællingen, i enhver form, for altid, og vi må ændre den og give den videre.*\n\nMed den første kan du tage din fortælling med hjem i morgen. Med den anden skal du måske spørge en anden, før du kan udgive din egen bog.\n\nDen store er ikke altid forkert. Et forlag, der betaler godt, kan bede om meget, og du kan sige ja. Men det skal være en beslutning, du har taget, og du skal vide, hvad du fik for det."
  },
  {
   "heading": "Det skal du kigge efter i vilkårene",
   "body": "De færreste læser hver linje. Har du fem minutter, kan du søge på siden efter de her ord. Er vilkårene på engelsk, står det engelske ord i parentes.\n\n- **»eksklusiv« (*exclusive*)**: må du publicere den samme fortælling et andet sted? *Ikke-eksklusiv* betyder ja.\n- **»alle rettigheder«, »overdrage« (*all rights, assign, transfer*)**: er den stadig din bagefter?\n- **»for altid«, »uigenkaldelig« (*perpetual, irrevocable*)**: ophører tilladelsen, når du sletter fortællingen?\n- **»ændre«, »bearbejde«, »oversætte« (*modify, adapt, translate*)**: må de lave om på den?\n- **»træne«, »AI«, »maskinlæring« (*train, machine learning*)**: hvad må de fodre med den?\n- **»bidrag« (*entries*)**: vil en konkurrence have rettigheder til alle fortællinger, der bliver sendt ind, eller kun til vinderne?\n\nAt et ord står der, er ikke dårligt i sig selv. Læs sætningen rundt om det. Forstår du den ikke, så spørg dem. Et ærligt svar i almindelige ord er et godt tegn, og intet svar er også et svar.\n\nGem en kopi af vilkårene den dag, du accepterer dem. Næste år kan de se anderledes ud. Er du under 18, så læs dem sammen med en forælder eller værge, før du sender noget til en konkurrence eller skriver under på en kontrakt."
  },
  {
   "heading": "Hvis du publicerer på nettet, tager et tidsskrift den så stadig?",
   "body": "Det overrasker mange, der skriver. Nogle tidsskrifter, konkurrencer og forlag tager kun imod tekster, der aldrig har været publiceret, og for mange af dem tæller en offentlig webside, også selv om kun ni personer har læst den.\n\nSå beslut dig, før du trykker på knappen.\n\n- **Du vil have læsere nu.** Publicer den. For de fleste fortællinger er det at blive læst selve meningen.\n- **Du vil sende den til et tidsskrift eller en konkurrence først.** Læs deres regler, og kig efter ordene »ikke tidligere publiceret« eller »førsteudgivelsesret«. Hold den privat, til de har svaret.\n- **Du vil begge dele.** Publicer én fortælling, og send en anden ind. Eller vis begyndelsen til nogle få, og behold resten.\n\nDu kan altid gå fra privat til offentlig. Vejen tilbage er sværere. At tage en fortælling ned gør den ikke upubliceret i alles øjne.\n\nMed en bog er det anderledes. Mange bøger begyndte som kapitler på nettet. Hvis nogen vil udgive din en dag, så fortæl dem ærligt, hvor den har været."
  },
  {
   "heading": "Hvad vi må gøre med din fortælling her, og hvad vi ikke må",
   "body": "Du bør stille os de samme spørgsmål. Her er de korte svar, og du finder dem igen under [Skribenters rettigheder](/help/writers-rights). De lange står i [vilkårene](/legal/terms).\n\n**Du beholder alle rettigheder til det, du skriver.** Du giver {{productName}} tilladelse til at opbevare din fortælling og vise den til de læsere, du vælger. Tilladelsen er ikke eksklusiv, så du kan publicere fortællingen alle andre steder, og den ophører, når du sletter fortællingen. Kopier kan blive i vores sikkerhedskopier i op til 30 dage efter det.\n\n**Vi må ikke** sælge den, trykke den, oversætte den, ændre den eller give den til andre til deres egne formål. Hvis vi nogensinde vil have mere, skal vi spørge dig først, særskilt og skriftligt. Der er én undtagelse: Hvis en fortælling bliver rapporteret, og vores moderatorer ikke kan læse sproget, må en maskine oversætte den for dem, kun så de kan afgøre rapporten. Vi bruger den ikke til at træne AI, og vi lader ingen andre gøre det.\n\n**Vi ændrer aldrig dine ord.** Hvis et stykke bryder loven eller reglerne, kan en moderator skjule fortællingen, ændre dens indstillinger eller klippe det stykke ud. Du får at vide hvorfor, og du kan klage.\n\n**Du bestemmer, hvem der læser den.** I Indstillinger for fortællingen vælger du Offentlig, Ikke listet, som betyder kun dem med linket, eller Privat.\n\nIngen kan love, at en side på internettet aldrig bliver kopieret. Vi gør det sværere, men man kan stadig tage et skærmbillede. Sådan er det på alle websteder, og det er godt at vide, før du publicerer noget meget personligt."
  },
  {
   "heading": "Hav din egen kopi, og gem sporene",
   "body": "Den bedste beskyttelse er kedelig. Hav din egen kopi, og vær i stand til at vise, hvordan fortællingen blev til.\n\n- Hav den to steder. En telefon kan falde i en sø.\n- Gem dine kladder, også de dårlige. Den, der har kopieret dig, har kun den sidste version.\n- Send en færdig fortælling til en ven. Nu er der en dato på den.\n\nPå {{productName}} kan du downloade dine fortællinger som Word- eller PDF-filer, når du vil. Gå til Indstillinger, og find »Download fortællinger«. Dine kladder følger med. Gør det, når du er blevet færdig med noget, eller den første dag i hver måned.\n\nDu har måske hørt, at man skal sende en kopi til sig selv med posten og lade kuverten være lukket. På engelsk kalder man det *poor man’s copyright*, fattigmands ophavsret. Det giver dig ikke flere rettigheder, end du har i forvejen. Kladder og datoer er lettere, og dem kan du stadig læse.\n\nI nogle lande kan man også registrere et værk. I USA kan en registrering for eksempel være nødvendig, før man går i retten. De fleste fortællinger får aldrig brug for det."
  },
  {
   "heading": "Hvad gør du, hvis nogen kopierer din fortælling?",
   "body": "Dit hjerte vil slå hurtigt. Gør det her i denne rækkefølge, og skriv ikke til personen først.\n\n1. **Gem det, du ser.** Tag skærmbilleder, hvor adressen og datoen kan ses.\n2. **Sammenlign.** Læg de to tekster ved siden af hinanden, og marker det, der er ens. Den samme idé er tilladt. De samme sætninger er en anden sag.\n3. **Sig det til webstedet, hvor kopien ligger.** De fleste har en formular til det. Skriv, hvilket værk der er dit, hvor kopien er, og hvordan du kan vise, at dit er ældre. Formularen kan bede om dit rigtige navn, og nogle websteder sender det videre til den anden person. Er du under 18, så udfyld den sammen med en voksen, du stoler på.\n4. **Bed om hjælp,** hvis det ikke holder op, eller hvis der er penge i det.\n\nSker det hos os, så brug knappen Rapportér, og vælg »Ophavsret«, eller »Kopieret fra et udgivet værk«, hvis teksten kommer fra en bog eller en artikel. Et menneske læser rapporten, og den anden skribent kan svare. Det er rimeligt, for nogle gange fik I faktisk den samme idé den samme regnfulde weekend.\n\nDe samme regler beskytter andre skribenter mod os. Et citat skal være kort og nævne forfatteren og kilden. At udgive en andens ord for sine egne kaldes plagiat. Fanfiction skal have egne ord og en mærkning, og den må ikke sælges. Hvis du bruger et stykke, som en anden har skrevet, og håber, at ingen opdager det, kender du allerede svaret."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "I øvelsen herunder læser du reglerne for et sted, hvor du måske vil publicere. Lav din egen først. De her regler er opdigtede, til en konkurrence, der hedder Den Blå Lampe.\n\n> Ved at sende os en fortælling bekræfter du, at den er dit eget værk og ikke har været publiceret før. Du beholder ophavsretten. Vi må publicere vinderfortællingerne på vores websted i ét år. Vi må bruge alle bidrag i enhver form til at reklamere for konkurrencen.\n\n**Beholder jeg den?** Ja. Det står der.\n\n**Hvad må de?** Vise vinderne i et år. Det er rimeligt.\n\n**Hvornår ophører det?** Efter et år for vinderne. For den sidste sætning står der ikke noget.\n\n**Hvad ville jeg spørge om?** »Hvad betyder *i enhver form*, og gælder det også de fortællinger, der ikke vinder?«\n\n**Min beslutning:** Jeg skriver til dem. Hvis de siger, at de kun mener titlen og nogle få linjer, sender jeg fortællingen ind. Hvis de ikke svarer, sender jeg den et andet sted hen, og indtil da holder jeg den privat, for den må ikke have været publiceret før.\n\nDet tog syv minutter. Fortællingen tog tre måneder."
  }
 ],
 "example": {
  "title": "Et juleeventyr",
  "author": "Charles Dickens",
  "text": "Læs det første kapitel, og tænk så på alle de film, skuespil og tegnefilm, du kender, hvor en bitter mand får besøg af tre spøgelser. Bogen er så gammel, at ophavsretten er udløbet, så nu må alle bruge den. En ny oversættelse eller film kan stadig have sin egen ophavsret. Hvem lånte kun idéen, og hvem lavede noget nyt af den? Du må gøre det samme.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Fem minutter med det, der står med småt",
  "text": "Vælg et websted, en konkurrence eller et tidsskrift, som du måske vil sende en fortælling til. Åbn reglerne, og svar på fire spørgsmål, én linje til hvert.\n\n- Beholder jeg ophavsretten?\n- Hvad må de gøre med fortællingen?\n- Hvornår ophører tilladelsen?\n- Hvad ville jeg spørge dem om?\n\nSkriv så din beslutning ned.\n\nDu kan begynde med os. Læs den korte version af [vilkårene](/legal/terms) og [Skribenters rettigheder](/help/writers-rights), og se, om du kan svare på alle fire. Kan du ikke det, så skriv til os, for så har vi ikke været tydelige nok.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ophavsret for skribenter: hvem ejer din fortælling på nettet?",
  "description": "Er din fortælling beskyttet af ophavsret? Hvad der er dit, hvad du skal kigge efter i vilkårene, og hvad du gør, hvis nogen kopierer dig.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Urheberrecht für alle, die schreiben: So bleibt dein Text deiner
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'de', $json${
 "title": "Urheberrecht für alle, die schreiben: So bleibt dein Text deiner",
 "summary": "Was dir von dem Moment an gehört, in dem du es schreibst, und was du lesen solltest, bevor du es irgendwo veröffentlichst.",
 "subtitle": "Was das Urheberrecht schützt, worum dich eine Website oder ein Wettbewerb bitten darf und was hilft, wenn dich jemand kopiert.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "Eine Geschichte gehört dir von dem Moment an, in dem du sie aufschreibst. In den meisten Ländern entsteht das Urheberrecht von selbst. Du musst nichts anmelden, niemanden bezahlen und kein © unten auf die Seite setzen.\n\nWenn etwas schiefgeht, dann meistens später, wenn wir ungelesen auf *Ich stimme zu* drücken oder keine eigene Kopie haben. Beides lässt sich leicht vermeiden.\n\nDieser Ratgeber ist für alle, die schreiben, in einfachen Worten. Die Gesetze unterscheiden sich von Land zu Land, deshalb kann er dir nicht sagen, was du in einem echten Streit tun sollst. Frag dann jemanden aus einer Anwaltskanzlei, einen Autorenverband oder, wenn du unter 18 bist, zuerst einen Erwachsenen, dem du vertraust.",
 "steps": [
  {
   "heading": "Das Urheberrecht und Eine Weihnachtsgeschichte: was Dickens passierte",
   "body": "Im Dezember 1843 veröffentlichte Charles Dickens [*Eine Weihnachtsgeschichte*](/s/a-christmas-carol-classic). Wenige Wochen später verkaufte ein billiges Heft eine eigene Fassung mit kleinen Änderungen. Dickens ging vor Gericht. Der Richter musste seinen Anwalt nicht einmal anhören.\n\n> „Die Piraten“, schrieb er einem Freund, „sind am Boden.“\n\nEr hatte gewonnen. Dann stellte sich heraus, dass er alle seine Kosten selbst tragen musste. Ein paar Jahre später, als es wieder passierte, entschied er sich gegen das Gericht. Er schrieb, man habe ihn behandelt, „als wäre ich der Räuber und nicht der Beraubte“.\n\nZwei Dinge an dieser Geschichte sind noch heute nützlich.\n\n- **Die Geschichte gehörte ihm,** und durch die Änderungen der anderen wurde sie nicht zu ihrer.\n- **Recht zu haben kann teuer sein.** Deshalb ist es gut, einfache Mittel zum Schutz deiner Texte zu haben, lange bevor jemand ein Gericht braucht.\n\nSie zeigt auch, was eine Kopie nicht kann. Niemand weiß mehr, wie das Heft hieß."
  },
  {
   "heading": "Was schützt das Urheberrecht?",
   "body": "Das Urheberrecht schützt die Art, wie du etwas geschrieben hast. Die Idee dahinter schützt es nicht.\n\n**Meistens geschützt:** deine Sätze, dein Gedicht, deine Kapitel, deine Figuren, wenn sie genau gezeichnet sind, und die Entwürfe in deiner Schublade.\n\n**Meistens nicht geschützt:** eine Idee, ein gewöhnlicher Titel, eine einzelne geläufige Wendung, eine Tatsache oder eine Art von Geschichte. Achtung bei Titeln: In Deutschland kann der Titel eines Buches durch das Markengesetz geschützt sein, auch wenn das Urheberrecht ihn nicht schützt.\n\nSagen wir, du schreibst über ein Mädchen, das Uhren repariert und eine findet, die mit ihrem Großvater begraben wurde. Auch andere dürfen über ein Mädchen schreiben, das Uhren repariert. Sie dürfen aber nicht deine Seiten nehmen, den Namen ändern und sie als ihre ausgeben.\n\nDas kann sich ungerecht anfühlen, und es ist auch ein Geschenk. Würden Ideen jemandem gehören, könnte niemand mehr eine Gespenstergeschichte schreiben. Es heißt nämlich auch, dass du ein Internat für Zauberer verwenden darfst, solange die Schule, die Menschen und die Sätze deine eigenen sind.\n\nMach dir also nicht zu viele Sorgen, wenn du jemandem von deiner Idee erzählst. Gib zwei Leuten dieselbe, und du bekommst zwei Geschichten."
  },
  {
   "heading": "Was ist eine Lizenz? So erlaubst du eine Veröffentlichung",
   "body": "Wenn du irgendwo veröffentlichst, gibst du eine Erlaubnis. Oft heißt sie Lizenz. Eine Website braucht so eine Erlaubnis, denn ohne sie darf sie deine Geschichte niemandem zeigen.\n\nDie wichtige Frage ist, wie groß die Erlaubnis ist. Vergleich diese beiden. Beide sind erfunden.\n\n**Klein:** *Du behältst dein Urheberrecht. Du erlaubst uns, deine Geschichte auf dieser Website zu zeigen, solange du sie hier stehen lässt.*\n\n**Groß:** *Du gibst uns alle Rechte an deiner Geschichte, in jeder Form, für immer, und wir dürfen sie ändern und weitergeben.*\n\nMit der ersten kannst du deine Geschichte morgen wieder mitnehmen. Mit der zweiten musst du vielleicht jemand anderen fragen, bevor du dein eigenes Buch veröffentlichen darfst.\n\nDie große ist nicht immer falsch. Ein Verlag, der gut zahlt, darf um viel bitten, und du darfst Ja sagen. Aber es sollte deine Entscheidung sein, und du solltest wissen, was du dafür bekommen hast."
  },
  {
   "heading": "Worauf du in den Bedingungen achten solltest",
   "body": "Kaum jemand liest jede Zeile. Wenn du fünf Minuten hast, such auf der Seite nach diesen Wörtern. Für englische Bedingungen steht das englische Wort in Klammern.\n\n- **„ausschließlich“, „exklusiv“ (*exclusive*)**: Darfst du dieselbe Geschichte auch woanders veröffentlichen? *Nicht ausschließlich* heißt Ja.\n- **„alle Rechte“, „übertragen“ (*all rights, assign, transfer*)**: Gehört sie danach noch dir?\n- **„zeitlich unbegrenzt“, „unwiderruflich“ (*perpetual, irrevocable*)**: Endet die Erlaubnis, wenn du die Geschichte löschst?\n- **„ändern“, „bearbeiten“, „übersetzen“ (*modify, adapt, translate*)**: Dürfen sie etwas daran ändern?\n- **„trainieren“, „KI“, „maschinelles Lernen“ (*train, AI, machine learning*)**: Was dürfen sie damit füttern?\n- **„Einsendungen“ (*entries*)**: Will ein Wettbewerb Rechte an jeder eingeschickten Geschichte oder nur an denen, die gewinnen?\n\nDass ein Wort dort steht, ist noch nichts Schlechtes. Lies den Satz darum herum. Wenn du ihn nicht verstehst, frag nach. Eine faire Antwort in einfachen Worten ist ein gutes Zeichen, und keine Antwort ist auch eine Antwort.\n\nSpeichere die Bedingungen an dem Tag, an dem du zustimmst. Nächstes Jahr können sie anders aussehen. Wenn du unter 18 bist, lies sie mit einem Elternteil oder einer sorgeberechtigten Person, bevor du etwas an einen Wettbewerb schickst oder einen Vertrag unterschreibst."
  },
  {
   "heading": "Im Netz veröffentlicht: Nimmt eine Zeitschrift den Text noch?",
   "body": "Das überrascht viele. Manche Zeitschriften, Wettbewerbe und Verlage nehmen nur Texte, die noch nie veröffentlicht wurden, und für viele von ihnen zählt eine öffentliche Webseite dazu, auch wenn nur neun Leute sie gelesen haben.\n\nEntscheide dich also, bevor du auf den Knopf drückst.\n\n- **Du willst jetzt gelesen werden.** Veröffentliche sie. Bei den meisten Geschichten geht es genau darum.\n- **Du willst sie zuerst an eine Zeitschrift oder einen Wettbewerb schicken.** Lies die Regeln und such nach „bisher unveröffentlicht“ oder „Erstveröffentlichungsrecht“. Halte sie privat, bis du eine Antwort hast.\n- **Du willst beides.** Veröffentliche eine Geschichte und schick eine andere ein. Oder zeig den Anfang ein paar Leuten und behalte den Rest.\n\nVon privat zu öffentlich geht es immer. Der Weg zurück ist schwieriger. Wenn du eine Geschichte herausnimmst, gilt sie nicht für alle wieder als unveröffentlicht.\n\nBei einem Buch ist das anders. Viele Bücher haben als Kapitel im Netz angefangen. Wenn eines Tages jemand deins herausbringen will, sag ehrlich, wo es schon gestanden hat."
  },
  {
   "heading": "Was wir hier mit deiner Geschichte tun dürfen und was nicht",
   "body": "Dieselben Fragen solltest du auch uns stellen. Hier sind die kurzen Antworten, und du findest sie wieder unter [Rechte von Schreibenden](/help/writers-rights). Die langen stehen in den [Nutzungsbedingungen](/legal/terms).\n\n**Du behältst alle Rechte an dem, was du schreibst.** Du erlaubst {{productName}}, deine Geschichte zu speichern und sie den Lesenden zu zeigen, die du auswählst. Diese Erlaubnis ist nicht ausschließlich, du kannst die Geschichte also überall sonst veröffentlichen, und sie endet, wenn du die Geschichte löschst. Danach können Kopien noch bis zu 30 Tage in unseren Sicherungskopien bleiben.\n\n**Wir dürfen sie nicht** verkaufen, drucken, übersetzen, ändern oder an andere für deren eigene Zwecke weitergeben. Falls wir jemals mehr möchten, müssen wir dich vorher fragen, gesondert und schriftlich. Es gibt eine Ausnahme: Wird eine Geschichte gemeldet und unser Moderationsteam kann ihre Sprache nicht lesen, darf eine Maschine sie für das Team übersetzen, nur um über die Meldung zu entscheiden. Wir nutzen sie nicht, um KI zu trainieren, und wir lassen das auch niemand anderen tun.\n\n**Wir ändern nie deine Worte.** Wenn eine Stelle gegen das Gesetz oder die Regeln verstößt, kann das Moderationsteam die Geschichte ausblenden, ihre Einstellungen ändern oder diese Stelle herausnehmen. Du erfährst, warum, und du kannst Beschwerde einlegen.\n\n**Du entscheidest, wer sie liest.** Wähle in Einstellungen der Geschichte zwischen Öffentlich, Nicht gelistet, das heißt nur wer den Link hat, und Privat.\n\nNiemand kann versprechen, dass eine Seite im Internet nie kopiert wird. Wir machen es schwerer, aber ein Screenshot geht immer noch. Das ist auf jeder Website so, und es ist gut zu wissen, bevor du etwas sehr Persönliches veröffentlichst."
  },
  {
   "heading": "Behalte eine Kopie und die Spuren",
   "body": "Der beste Schutz ist langweilig. Du hast eine eigene Kopie und kannst zeigen, wie die Geschichte entstanden ist.\n\n- Heb sie an zwei Orten auf. Ein Handy kann in einen See fallen.\n- Heb deine Entwürfe auf, auch die schlechten. Wer dich kopiert hat, hat nur die letzte Fassung.\n- Schick eine fertige Geschichte an jemanden aus deinem Freundeskreis. Jetzt gibt es ein Datum dazu.\n\nAuf {{productName}} kannst du deine Geschichten jederzeit als Word- oder PDF-Dateien herunterladen. Geh zu Einstellungen und such nach „Geschichten herunterladen“. Deine Entwürfe sind dabei. Mach das, wenn du etwas fertig hast, oder immer am ersten Tag des Monats.\n\nVielleicht hast du gehört, dass man sich selbst eine Kopie per Post schicken und den Umschlag zulassen soll. Auf Englisch heißt das *poor man’s copyright*, das Urheberrecht des armen Mannes. Es gibt dir nicht mehr Rechte, als du schon hast. Entwürfe und Daten sind einfacher, und du kannst sie noch lesen.\n\nIn manchen Ländern kann man ein Werk auch registrieren lassen. In den USA zum Beispiel kann das nötig sein, bevor man vor Gericht geht. Die meisten Geschichten brauchen es nie."
  },
  {
   "heading": "Was tun, wenn jemand deine Geschichte kopiert?",
   "body": "Dein Herz wird schnell schlagen. Mach diese Dinge in dieser Reihenfolge, und schreib nicht als Erstes der Person.\n\n1. **Speichere, was du siehst.** Mach Screenshots, auf denen Adresse und Datum zu sehen sind.\n2. **Vergleich.** Leg die beiden Texte nebeneinander und markier, was gleich ist. Dieselbe Idee ist erlaubt. Dieselben Sätze sind etwas anderes.\n3. **Sag der Website Bescheid, auf der die Kopie steht.** Die meisten haben dafür ein Formular. Schreib, welches Werk deins ist, wo die Kopie steht und wie du zeigen kannst, dass deins älter ist. Das Formular fragt vielleicht nach deinem echten Namen, und manche Websites geben ihn an die andere Person weiter. Wenn du unter 18 bist, füll es mit einem Erwachsenen aus, dem du vertraust.\n4. **Hol dir Hilfe,** wenn es nicht aufhört oder wenn Geld im Spiel ist.\n\nWenn es hier passiert, nutz den Knopf Melden und wähl „Urheberrecht“ oder, wenn der Text aus einem Buch oder Artikel stammt, „Aus einem veröffentlichten Werk kopiert“. Ein Mensch liest die Meldung, und die andere Seite kann antworten. Das ist fair, denn manchmal hattet ihr beide wirklich am selben verregneten Wochenende dieselbe Idee.\n\nDieselben Regeln schützen andere Schreibende vor uns. Ein Zitat sollte kurz sein und Autor und Quelle nennen. Fremde Worte als die eigenen auszugeben heißt Plagiat. Fanfiction braucht eigene Worte und eine Kennzeichnung, und verkauft werden darf sie nicht. Wenn du eine Stelle von jemand anderem verwendest und hoffst, dass es niemand merkt, kennst du die Antwort schon."
  },
  {
   "heading": "Eine mögliche Lösung für die Übung",
   "body": "In der Übung unten liest du die Regeln eines Ortes, an dem du vielleicht veröffentlichen möchtest. Mach zuerst deine eigene. Diese Regeln sind erfunden, für einen Wettbewerb namens Die blaue Lampe.\n\n> Mit der Einsendung bestätigst du, dass die Geschichte dein eigenes Werk ist und noch nicht veröffentlicht wurde. Du behältst dein Urheberrecht. Wir dürfen die Siegergeschichten ein Jahr lang auf unserer Website veröffentlichen. Wir dürfen alle Einsendungen in jeder Form nutzen, um für den Wettbewerb zu werben.\n\n**Behalte ich sie?** Ja. Das steht da.\n\n**Was dürfen sie?** Die Siegergeschichten ein Jahr lang zeigen. Das ist fair.\n\n**Wann endet es?** Bei den Siegergeschichten nach einem Jahr. Beim letzten Satz steht nichts dazu.\n\n**Was würde ich fragen?** „Was heißt *in jeder Form*, und gilt das auch für die Geschichten, die nicht gewinnen?“\n\n**Meine Entscheidung:** Ich schreibe ihnen. Wenn sie sagen, dass sie nur den Titel und ein paar Zeilen meinen, schicke ich die Geschichte ein. Wenn sie nicht antworten, schicke ich sie woandershin, und bis dahin halte ich sie privat, denn sie darf vorher nicht veröffentlicht worden sein.\n\nEs hat sieben Minuten gedauert. Die Geschichte hat drei Monate gedauert."
  }
 ],
 "example": {
  "title": "Eine Weihnachtsgeschichte",
  "author": "Charles Dickens",
  "text": "Lies das erste Kapitel und denk dann an alle Filme, Theaterstücke und Zeichentrickfilme, die du kennst und in denen ein verbitterter Mann von drei Geistern besucht wird. Das Buch ist so alt, dass sein Urheberrecht abgelaufen ist, also dürfen es jetzt alle verwenden. Man nennt das gemeinfrei. Eine neue Übersetzung oder Verfilmung kann trotzdem ein eigenes Urheberrecht haben. Wer hat nur die Idee geliehen, und wer hat etwas Neues daraus gemacht? Das darfst du auch.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Fünf Minuten Kleingedrucktes",
  "text": "Such dir eine Website, einen Wettbewerb oder eine Zeitschrift aus, wohin du vielleicht eine Geschichte schicken möchtest. Öffne die Regeln und beantworte vier Fragen, jede in einer Zeile.\n\n- Behalte ich mein Urheberrecht?\n- Was dürfen sie mit der Geschichte tun?\n- Wann endet die Erlaubnis?\n- Was würde ich sie fragen?\n\nSchreib dann deine Entscheidung auf.\n\nDu kannst mit uns anfangen. Lies die Kurzfassung der [Nutzungsbedingungen](/legal/terms) und [Rechte von Schreibenden](/help/writers-rights) und sieh nach, ob du alle vier beantworten kannst. Wenn nicht, schreib uns, denn dann waren wir nicht klar genug.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Urheberrecht für Schreibende: Wem gehört deine Geschichte im Netz?",
  "description": "Ist deine Geschichte urheberrechtlich geschützt? Was dir gehört, worauf du in den Bedingungen achten solltest und was du tust, wenn dich jemand kopiert.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Le droit d’auteur quand on écrit : garder son texte à soi
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'fr', $json${
 "title": "Le droit d’auteur quand on écrit : garder son texte à soi",
 "summary": "Ce qui t’appartient dès que tu l’écris, et ce qu’il faut lire avant de le publier quelque part.",
 "subtitle": "Ce que protège le droit d’auteur, ce qu’un site ou un concours peut te demander et de petites habitudes utiles si on te copie.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "Une histoire est à toi dès que tu l’écris. Dans la plupart des pays, le droit d’auteur commence tout seul. Tu n’as rien à enregistrer, personne à payer et pas de © à mettre en bas de la page.\n\nQuand quelque chose tourne mal, c’est en général plus tard : on a cliqué sur *J’accepte* sans lire, ou on n’a pas gardé de copie. Les deux sont faciles à éviter.\n\nCe guide s’adresse à celles et ceux qui écrivent, avec des mots simples. Les lois changent d’un pays à l’autre, il ne peut donc pas te dire quoi faire dans un vrai litige. Pour ça, demande conseil à un avocat, à une organisation d’auteurs ou, si tu as moins de 18 ans, d’abord à un adulte de confiance.",
 "steps": [
  {
   "heading": "Le droit d’auteur et Un chant de Noël : ce qui est arrivé à Dickens",
   "body": "En décembre 1843, Charles Dickens publia [*Un chant de Noël*](/s/a-christmas-carol-classic). Quelques semaines plus tard, un magazine bon marché vendait sa propre version, avec de petits changements. Dickens alla en justice. Le juge n’eut même pas besoin d’entendre son avocat.\n\n> « Les pirates, écrivit-il à un ami, sont battus à plate couture. »\n\nIl avait gagné. Puis il découvrit qu’il devait payer lui-même tous ses frais. Environ deux ans plus tard, quand cela se reproduisit, il décida de ne pas aller devant le tribunal. Il écrivit qu’on l’avait traité « comme si j’étais le voleur et non le volé ».\n\nDeux choses dans cette histoire servent encore aujourd’hui.\n\n- **L’histoire était à lui,** et les changements faits par les autres n’en faisaient pas la leur.\n- **Avoir raison peut coûter cher.** Il est donc bon d’avoir des moyens simples de protéger ton travail, bien avant que quelqu’un ait besoin d’un juge.\n\nElle montre aussi ce qu’une copie ne peut pas faire. Personne ne se souvient du nom de ce magazine."
  },
  {
   "heading": "Que protège le droit d’auteur ?",
   "body": "Le droit d’auteur protège la façon dont tu as écrit quelque chose. Il ne protège pas l’idée qui se trouve derrière.\n\n**En général protégés :** tes phrases, ton poème, tes chapitres, tes personnages quand ils sont dessinés en détail et les brouillons dans ton tiroir.\n\n**En général non protégés :** une idée, un titre courant, une expression toute faite, un fait ou un type d’histoire.\n\nDisons que tu écris sur une fille qui répare des montres et qui en trouve une qu’on avait enterrée avec son grand-père. Quelqu’un d’autre peut écrire sur une fille qui répare des montres. Mais cette personne ne peut pas prendre tes pages, changer le prénom et dire qu’elles sont d’elle.\n\nÇa peut sembler injuste, et c’est aussi un cadeau. Si les idées appartenaient à quelqu’un, personne ne pourrait plus écrire d’histoire de fantômes. Ça veut dire que tu peux, toi aussi, utiliser un internat pour sorciers, tant que l’école, les gens et les phrases viennent de toi.\n\nNe t’inquiète donc pas trop de raconter ton idée à quelqu’un. Donne la même à deux personnes, et tu auras deux histoires."
  },
  {
   "heading": "Qu’est-ce qu’une licence ? Comment on autorise une publication",
   "body": "Quand tu publies quelque part, tu donnes une autorisation. On l’appelle souvent une licence. Un site en a besoin, car sans elle il ne peut montrer ton histoire à personne.\n\nLa question importante, c’est la taille de cette autorisation. Compare ces deux-là. Les deux sont inventées.\n\n**Petite :** *Tu gardes ton droit d’auteur. Tu nous autorises à montrer ton histoire sur ce site aussi longtemps que tu la laisses ici.*\n\n**Grande :** *Tu nous cèdes tous les droits sur ton histoire, sous toutes les formes, pour toujours, et nous pouvons la modifier et la transmettre à d’autres.*\n\nAvec la première, tu peux reprendre ton histoire demain. Avec la seconde, il te faudra peut-être demander la permission à quelqu’un d’autre avant de publier ton propre livre.\n\nLa grande n’est pas toujours une erreur. Une maison d’édition qui paie bien peut demander beaucoup, et tu peux dire oui. Mais il faut que ce soit ta décision, et que tu saches ce que tu as reçu en échange."
  },
  {
   "heading": "Que chercher dans les conditions d’un site ou d’un concours",
   "body": "Peu de gens lisent chaque ligne. Si tu as cinq minutes, cherche ces mots dans la page. Si les conditions sont en anglais, le mot anglais est entre parenthèses.\n\n- **« exclusif » (*exclusive*)** : peux-tu publier la même histoire ailleurs ? *Non exclusif* veut dire oui.\n- **« tous les droits », « céder » (*all rights, assign, transfer*)** : est-elle encore à toi après ?\n- **« perpétuel », « irrévocable » (*perpetual, irrevocable*)** : l’autorisation prend-elle fin quand tu supprimes l’histoire ?\n- **« modifier », « adapter », « traduire » (*modify, adapt, translate*)** : peuvent-ils la changer ?\n- **« entraîner », « IA », « apprentissage automatique » (*train, AI, machine learning*)** : que peuvent-ils nourrir avec elle ?\n- **« participations » (*entries*)** : un concours veut-il des droits sur toutes les histoires envoyées, ou seulement sur celles qui gagnent ?\n\nSi un mot s’y trouve, ce n’est pas forcément mauvais. Lis la phrase autour. Si tu ne la comprends pas, pose-leur la question. Une réponse honnête avec des mots simples est bon signe, et l’absence de réponse est aussi une réponse.\n\nGarde une copie des conditions le jour où tu les acceptes. L’an prochain, elles seront peut-être différentes. Si tu as moins de 18 ans, lis-les avec un parent ou un tuteur avant d’envoyer quoi que ce soit à un concours ou de signer un contrat."
  },
  {
   "heading": "Publié en ligne, ton texte peut-il encore intéresser une revue ?",
   "body": "Voilà qui en surprend plus d’un. Certaines revues, certains concours et certaines maisons d’édition ne prennent que des textes jamais publiés, et pour beaucoup, une page web publique compte, même si neuf personnes seulement l’ont lue.\n\nDécide donc avant d’appuyer sur le bouton.\n\n- **Tu veux qu’on te lise maintenant.** Publie-la. Pour la plupart des histoires, être lues est justement le but.\n- **Tu veux d’abord l’envoyer à une revue ou à un concours.** Lis leur règlement et cherche les mots « inédit » ou « droits de première publication ». Garde-la privée jusqu’à leur réponse.\n- **Tu veux les deux.** Publie une histoire et envoies-en une autre. Ou montre le début à quelques personnes et garde le reste.\n\nOn peut toujours passer de privé à public. Le chemin du retour est plus difficile. Retirer une histoire ne la rend pas inédite aux yeux de tout le monde.\n\nPour un livre, c’est différent. Beaucoup de livres ont commencé en chapitres sur Internet. Si quelqu’un veut un jour publier le tien, dis-lui honnêtement où il a déjà paru."
  },
  {
   "heading": "Ce que nous pouvons faire ici de ton histoire, et ce que nous ne pouvons pas",
   "body": "Tu devrais nous poser les mêmes questions. Voici les réponses courtes, et tu les retrouveras dans [Les droits de celles et ceux qui écrivent](/help/writers-rights). Les longues sont dans les [conditions](/legal/terms).\n\n**Tu gardes tous les droits sur ce que tu écris.** Tu autorises {{productName}} à conserver ton histoire et à la montrer aux personnes que tu choisis. Cette autorisation n’est pas exclusive, tu peux donc publier l’histoire partout ailleurs, et elle prend fin quand tu supprimes l’histoire. Des copies peuvent rester dans nos sauvegardes jusqu’à 30 jours après.\n\n**Nous ne pouvons pas** la vendre, l’imprimer, la traduire, la modifier ni la donner à d’autres pour leurs propres fins. Si un jour nous voulons plus, nous devons te le demander d’abord, séparément et par écrit. Il y a une exception : si une histoire est signalée et que notre équipe de modération ne sait pas lire sa langue, une machine peut la traduire pour elle, uniquement pour décider de la suite à donner au signalement. Nous ne l’utilisons pas pour entraîner une IA, et nous ne laissons personne d’autre le faire.\n\n**Nous ne changeons jamais tes mots.** Si un passage ne respecte pas la loi ou les règles, la modération peut masquer l’histoire, changer ses paramètres ou couper ce passage. On te dit pourquoi, et tu peux contester la décision.\n\n**C’est toi qui choisis qui la lit.** Dans Paramètres de l’histoire, choisis Publique, Non répertoriée, c’est-à-dire seulement les personnes qui ont le lien, ou Privée.\n\nPersonne ne peut promettre qu’une page sur Internet ne sera jamais copiée. Nous rendons la chose plus difficile, mais une capture d’écran reste possible. C’est vrai de tous les sites, et c’est bon à savoir avant de publier quelque chose de très personnel."
  },
  {
   "heading": "Garde une copie, et des traces",
   "body": "La meilleure protection est ennuyeuse. Aie ta propre copie, et de quoi montrer comment l’histoire a grandi.\n\n- Garde-la à deux endroits. Un téléphone peut tomber dans un lac.\n- Garde tes brouillons, même les mauvais. La personne qui a copié n’a que la dernière version.\n- Envoie une histoire finie à quelqu’un que tu connais bien. Maintenant, il y a une date dessus.\n\nSur {{productName}}, tu peux télécharger tes histoires en fichiers Word ou PDF quand tu veux. Va dans Paramètres et cherche « Télécharger les histoires ». Tes brouillons sont compris. Fais-le quand tu finis quelque chose, ou le premier jour de chaque mois.\n\nTu as peut-être entendu dire qu’il faut s’envoyer une copie par la poste et laisser l’enveloppe fermée. Selon le pays, ça peut aider à prouver une date, mais ça ne te donne pas plus de droits que tu n’en as déjà. Des brouillons et des dates, c’est plus simple, et tu peux encore les lire.\n\nDans certains pays, on peut aussi enregistrer une œuvre. Aux États-Unis, par exemple, un enregistrement peut être nécessaire avant d’aller devant le tribunal. La plupart des histoires n’en ont jamais besoin."
  },
  {
   "heading": "Que faire si quelqu’un copie ton histoire",
   "body": "Ton cœur va battre vite. Fais ces choses dans cet ordre, et n’écris pas d’abord à la personne.\n\n1. **Enregistre ce que tu vois.** Fais des captures d’écran avec l’adresse et la date.\n2. **Compare.** Mets les deux textes côte à côte et marque ce qui est pareil. La même idée est permise. Les mêmes phrases, c’est autre chose.\n3. **Préviens le site où se trouve la copie.** La plupart ont un formulaire pour ça. Dis quelle œuvre est la tienne, où se trouve la copie et comment tu peux montrer que la tienne est plus ancienne. Le formulaire peut demander ton vrai nom, et certains sites le transmettent à l’autre personne. Si tu as moins de 18 ans, remplis-le avec un adulte de confiance.\n4. **Demande de l’aide** si ça ne s’arrête pas, ou s’il y a de l’argent en jeu.\n\nSi ça arrive ici, utilise le bouton Signaler et choisis « Droit d’auteur », ou « Copié d’une œuvre publiée » si le texte vient d’un livre ou d’un article. Une personne lit le signalement, et l’autre peut répondre. C’est juste, car il arrive que vous ayez vraiment eu la même idée, le même week-end de pluie.\n\nLes mêmes règles protègent les autres contre nous. Une citation doit être courte et nommer l’auteur et la source. Faire passer les mots de quelqu’un d’autre pour les siens s’appelle du plagiat. Une fanfiction a besoin de ses propres mots et d’une mention, et elle ne peut pas être vendue. Si tu utilises un passage de quelqu’un d’autre en espérant que personne ne le remarque, tu connais déjà la réponse."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande de lire le règlement d’un endroit où tu pourrais publier. Fais d’abord le tien. Ce règlement-ci est inventé, pour un concours appelé La Lampe bleue.\n\n> En nous envoyant une histoire, tu confirmes qu’elle est ton œuvre et qu’elle n’a jamais été publiée. Tu gardes ton droit d’auteur. Nous pouvons publier les histoires gagnantes sur notre site pendant un an. Nous pouvons utiliser toutes les participations sous toute forme pour promouvoir le concours.\n\n**Est-ce que je la garde ?** Oui. C’est écrit.\n\n**Que peuvent-ils faire ?** Montrer les histoires gagnantes pendant un an. C’est correct.\n\n**Quand est-ce que ça finit ?** Au bout d’un an pour les gagnantes. Pour la dernière phrase, ce n’est pas dit.\n\n**Qu’est-ce que je demanderais ?** « Que veut dire *sous toute forme*, et est-ce que ça comprend les histoires qui ne gagnent pas ? »\n\n**Ma décision :** je vais leur écrire. S’ils disent qu’ils parlent seulement du titre et de quelques lignes, j’enverrai l’histoire. S’ils ne répondent pas, je l’enverrai ailleurs, et d’ici là je la garde privée, car elle ne doit pas avoir été publiée avant.\n\nÇa a pris sept minutes. L’histoire, elle, a pris trois mois."
  }
 ],
 "example": {
  "title": "Un chant de Noël",
  "author": "Charles Dickens",
  "text": "Lis le premier chapitre, puis pense à tous les films, pièces et dessins animés que tu connais où un homme aigri reçoit la visite de trois fantômes. Le livre est si ancien que ses droits ont expiré, tout le monde peut donc l’utiliser. On dit qu’il est dans le domaine public. Une nouvelle traduction ou un nouveau film peut quand même avoir son propre droit d’auteur. Qui a seulement emprunté l’idée, et qui en a fait quelque chose de nouveau ? Tu peux faire pareil.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Cinq minutes avec les petits caractères",
  "text": "Choisis un site, un concours ou une revue où tu pourrais envoyer une histoire. Ouvre le règlement et réponds à quatre questions, une ligne pour chacune.\n\n- Est-ce que je garde mon droit d’auteur ?\n- Que peuvent-ils faire de l’histoire ?\n- Quand l’autorisation prend-elle fin ?\n- Qu’est-ce que je leur demanderais ?\n\nPuis note ta décision.\n\nTu peux commencer par nous. Lis la version courte des [conditions](/legal/terms) et [Les droits de celles et ceux qui écrivent](/help/writers-rights), et vois si tu peux répondre aux quatre. Si tu n’y arrives pas, écris-nous, car c’est que nous n’avons pas été assez clairs.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Droit d’auteur : à qui appartient une histoire publiée en ligne ?",
  "description": "Ton histoire est-elle protégée par le droit d’auteur ? Ce qui est à toi, quoi vérifier dans les conditions d’un site et que faire si on te copie.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Derechos de autor para quien escribe: que tu obra siga siendo tuya
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'es', $json${
 "title": "Derechos de autor para quien escribe: que tu obra siga siendo tuya",
 "summary": "Lo que es tuyo desde el momento en que lo escribes, y lo que conviene leer antes de publicarlo en cualquier lugar.",
 "subtitle": "Qué protegen los derechos de autor, qué te puede pedir un sitio web o un concurso y pequeños hábitos que ayudan si alguien te copia.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "Una historia es tuya desde el momento en que la escribes. En la mayoría de los países, los derechos de autor empiezan por sí solos. No tienes que registrar nada, ni pagarle a nadie, ni poner un © al pie de la página.\n\nCuando algo sale mal, suele ser más tarde: pulsamos *Acepto* sin leer, o no tenemos una copia propia. Las dos cosas son fáciles de evitar.\n\nEsta guía es para quienes escriben, con palabras sencillas. Las leyes cambian de un país a otro, así que no puede decirte qué hacer en un conflicto real. Para eso, consulta a un abogado, a una organización de escritores o, si tienes menos de 18 años, habla primero con un adulto de confianza.",
 "steps": [
  {
   "heading": "Los derechos de autor y Cuento de Navidad: lo que le pasó a Dickens",
   "body": "En diciembre de 1843, Charles Dickens publicó [*Cuento de Navidad*](/s/a-christmas-carol-classic). Unas semanas después, una revista barata vendía su propia versión, con pequeños cambios. Dickens fue a los tribunales. El juez ni siquiera necesitó oír a su abogado.\n\n> “Los piratas”, le escribió a un amigo, “han quedado aplastados”.\n\nHabía ganado. Luego descubrió que tenía que pagar él mismo todos sus gastos. Un par de años más tarde, cuando volvió a pasar, decidió no ir a los tribunales. Escribió que lo habían tratado “como si yo fuera el ladrón y no el robado”.\n\nEn esta historia hay dos cosas que siguen siendo útiles.\n\n- **La historia era suya,** y los cambios que hicieron los demás no la convirtieron en propiedad de ellos.\n- **Tener razón puede salir caro.** Por eso es bueno tener formas sencillas de proteger tu obra, mucho antes de que alguien necesite un juez.\n\nTambién muestra lo que una copia no puede hacer. Nadie recuerda el nombre de aquella revista."
  },
  {
   "heading": "¿Qué protegen los derechos de autor?",
   "body": "Los derechos de autor protegen la manera en que escribiste algo. No protegen la idea que hay detrás.\n\n**Normalmente protegido:** tus frases, tu poema, tus capítulos, tus personajes cuando están dibujados con detalle y los borradores de tu cajón.\n\n**Normalmente no protegido:** una idea, un título común, una expresión corriente, un hecho o un tipo de historia.\n\nDigamos que escribes sobre una chica que repara relojes y encuentra uno que enterraron con su abuelo. Otra persona puede escribir sobre una chica que repara relojes. Lo que no puede hacer es tomar tus páginas, cambiar el nombre y decir que son suyas.\n\nPuede parecer injusto, y también es un regalo. Si las ideas tuvieran dueño, nadie podría escribir otra historia de fantasmas. Significa que tú también puedes usar un internado para magos, siempre que la escuela, la gente y las frases sean tuyas.\n\nAsí que no te preocupes demasiado por contarle tu idea a alguien. Dales la misma a dos personas y tendrás dos historias."
  },
  {
   "heading": "¿Qué es una licencia? Cómo das permiso para publicar",
   "body": "Cuando publicas en algún lugar, das un permiso. Muchas veces se llama licencia. Un sitio web la necesita, porque sin ella no puede mostrarle tu historia a nadie.\n\nLa pregunta importante es qué tan grande es el permiso. Compara estos dos. Ambos son inventados.\n\n**Pequeño:** *Conservas tus derechos de autor. Nos permites mostrar tu historia en este sitio mientras la dejes aquí.*\n\n**Grande:** *Nos cedes todos los derechos sobre tu historia, en todas las formas, para siempre, y podemos modificarla y pasársela a otros.*\n\nCon el primero, puedes llevarte tu historia mañana. Con el segundo, quizá tengas que pedirle permiso a otra persona para publicar tu propio libro.\n\nEl grande no siempre es un error. Una editorial que paga bien puede pedir mucho, y tú puedes decir que sí. Pero tiene que ser una decisión tuya, y tienes que saber qué recibiste a cambio."
  },
  {
   "heading": "Qué buscar en las condiciones de un sitio web o un concurso",
   "body": "Poca gente lee todas las líneas. Si tienes cinco minutos, busca estas palabras en la página. Por si las condiciones están en inglés, la palabra inglesa va entre paréntesis.\n\n- **“exclusivo” (*exclusive*)**: ¿puedes publicar la misma historia en otro lugar? *No exclusivo* significa que sí.\n- **“todos los derechos”, “ceder” (*all rights, assign, transfer*)**: ¿sigue siendo tuya después?\n- **“perpetuo”, “irrevocable” (*perpetual, irrevocable*)**: ¿termina el permiso cuando eliminas la historia?\n- **“modificar”, “adaptar”, “traducir” (*modify, adapt, translate*)**: ¿pueden cambiarla?\n- **“entrenar”, “IA”, “aprendizaje automático” (*train, AI, machine learning*)**: ¿qué pueden alimentar con ella?\n- **“obras presentadas” (*entries*)**: ¿un concurso quiere derechos sobre todas las historias que recibe, o solo sobre las ganadoras?\n\nQue una palabra esté ahí no es malo de por sí. Lee la frase que la rodea. Si no la entiendes, pregúntales. Una respuesta honesta con palabras sencillas es buena señal, y que no haya respuesta también es una respuesta.\n\nGuarda una copia de las condiciones el día en que las aceptes. El año que viene pueden ser distintas. Si tienes menos de 18 años, léelas con tu madre, tu padre o tu tutor antes de enviar algo a un concurso o de firmar un contrato."
  },
  {
   "heading": "Si publicas en internet, ¿una revista lo aceptará todavía?",
   "body": "Esto sorprende a mucha gente que escribe. Algunas revistas, concursos y editoriales solo aceptan obras que nunca se hayan publicado, y para muchas de ellas una página web pública cuenta, aunque solo la hayan leído nueve personas.\n\nAsí que decide antes de pulsar el botón.\n\n- **Quieres que te lean ahora.** Publícala. Para la mayoría de las historias, de eso se trata.\n- **Quieres enviarla primero a una revista o a un concurso.** Lee sus bases y busca las palabras “inédito” o “derechos de primera publicación”. Mantenla privada hasta que te respondan.\n- **Quieres las dos cosas.** Publica una historia y envía otra. O enséñales el principio a unas pocas personas y guarda el resto.\n\nSiempre puedes pasar de privado a público. El camino de vuelta es más difícil. Quitar una historia no la vuelve inédita a los ojos de todo el mundo.\n\nCon un libro es distinto. Muchos libros empezaron como capítulos en internet. Si algún día alguien quiere publicar el tuyo, dile con franqueza dónde ha estado."
  },
  {
   "heading": "Qué podemos hacer aquí con tu historia y qué no",
   "body": "Deberías hacernos las mismas preguntas. Estas son las respuestas cortas, y puedes volver a encontrarlas en [Los derechos de quienes escriben](/help/writers-rights). Las largas están en las [Condiciones de uso](/legal/terms).\n\n**Conservas todos los derechos sobre lo que escribes.** Le das a {{productName}} permiso para guardar tu historia y mostrarla a los lectores que elijas. No es exclusivo, así que puedes publicar la historia en cualquier otro lugar, y termina cuando eliminas la historia. Puede haber copias en nuestras copias de seguridad hasta 30 días después.\n\n**No podemos** venderla, imprimirla, traducirla, modificarla ni dársela a otros para sus propios fines. Si alguna vez queremos más, tenemos que pedírtelo antes, por separado y por escrito. Hay una excepción: si alguien denuncia una historia y nuestro equipo de moderación no sabe leer su idioma, una máquina puede traducírsela, solo para decidir sobre la denuncia. No la usamos para entrenar IA y no dejamos que nadie más lo haga.\n\n**Nunca cambiamos tus palabras.** Si un fragmento incumple la ley o las normas, el equipo de moderación puede ocultar la historia, cambiar su configuración o quitar ese fragmento. Se te dice por qué, y puedes reclamar contra la decisión.\n\n**Tú decides quién la lee.** En Configuración de la historia, elige Pública, Solo con enlace, es decir, solo las personas que tienen el enlace, o Privada.\n\nNadie puede prometer que una página de internet no se copiará nunca. Nosotros lo ponemos más difícil, pero una captura de pantalla sigue siendo posible. Pasa en todos los sitios, y es bueno saberlo antes de publicar algo muy personal."
  },
  {
   "heading": "Guarda una copia y deja rastro",
   "body": "La mejor protección es aburrida. Ten tu propia copia, y ten cómo mostrar de qué manera creció la historia.\n\n- Guárdala en dos lugares. Un teléfono se puede caer a un lago.\n- Guarda tus borradores, también los malos. Quien te copió solo tiene la última versión.\n- Envíale una historia terminada a alguien de confianza. Ahora ya hay una fecha.\n\nEn {{productName}} puedes descargar tus historias como archivos de Word o PDF cuando quieras. Ve a Configuración y busca “Descargar las historias”. Tus borradores van incluidos. Hazlo cuando termines algo, o el primer día de cada mes.\n\nQuizá hayas oído que hay que enviarse una copia por correo y dejar el sobre cerrado. En inglés lo llaman *poor man’s copyright*, los derechos de autor del pobre. No te da más derechos de los que ya tienes. Los borradores y las fechas son más fáciles, y todavía los puedes leer.\n\nEn algunos países también se puede registrar una obra. En Estados Unidos, por ejemplo, el registro puede ser necesario antes de ir a los tribunales. La mayoría de las historias no lo necesita nunca."
  },
  {
   "heading": "Qué hacer si alguien copia tu historia",
   "body": "El corazón te va a latir rápido. Haz estas cosas en este orden, y no le escribas primero a la persona.\n\n1. **Guarda lo que ves.** Haz capturas de pantalla en las que se vean la dirección y la fecha.\n2. **Compara.** Pon los dos textos uno al lado del otro y marca lo que es igual. La misma idea está permitida. Las mismas frases son otra cosa.\n3. **Avisa al sitio donde está la copia.** La mayoría tiene un formulario para eso. Di cuál es tu obra, dónde está la copia y cómo puedes demostrar que la tuya es anterior. El formulario puede pedirte tu nombre real, y algunos sitios se lo pasan a la otra persona. Si tienes menos de 18 años, rellénalo con un adulto de confianza.\n4. **Pide ayuda** si no se acaba, o si hay dinero de por medio.\n\nSi ocurre aquí, usa el botón Denunciar y elige “Derechos de autor”, o “Copiado de una obra publicada” si el texto viene de un libro o de un artículo. Una persona lee la denuncia, y la otra parte puede responder. Es justo, porque a veces es verdad que los dos tuvieron la misma idea el mismo fin de semana de lluvia.\n\nLas mismas reglas protegen a los demás de nosotros. Una cita debe ser corta y nombrar al autor y la fuente. Hacer pasar por propias las palabras de otra persona se llama plagio. Un fanfiction necesita palabras propias y una etiqueta, y no se puede vender. Si usas un fragmento de otra persona con la esperanza de que nadie se dé cuenta, ya sabes la respuesta."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide leer las bases de un lugar donde quizá publiques. Haz primero el tuyo. Estas bases son inventadas, de un concurso que se llama La Lámpara Azul.\n\n> Al enviarnos una historia, confirmas que es obra tuya y que no se ha publicado antes. Conservas tus derechos de autor. Podemos publicar las historias ganadoras en nuestro sitio web durante un año. Podemos usar todas las obras presentadas en cualquier forma para promocionar el concurso.\n\n**¿Sigue siendo mía?** Sí. Lo dice.\n\n**¿Qué pueden hacer?** Mostrar las ganadoras durante un año. Me parece justo.\n\n**¿Cuándo termina?** Al cabo de un año, para las ganadoras. Para la última frase, no lo dice.\n\n**¿Qué preguntaría?** “¿Qué significa *en cualquier forma*, y eso incluye las historias que no ganan?”\n\n**Mi decisión:** Les voy a escribir. Si dicen que se refieren solo al título y a unas pocas líneas, envío la historia. Si no responden, la envío a otro lugar, y mientras tanto la mantengo privada, porque no puede haberse publicado antes.\n\nTardé siete minutos. En la historia tardé tres meses."
  }
 ],
 "example": {
  "title": "Cuento de Navidad",
  "author": "Charles Dickens",
  "text": "Lee el primer capítulo y piensa después en todas las películas, obras de teatro y dibujos animados que conoces en los que tres fantasmas visitan a un hombre amargado. El libro es tan antiguo que sus derechos ya terminaron, así que ahora cualquiera puede usarlo. A eso se le llama dominio público. Aun así, una traducción nueva o una película nueva puede tener sus propios derechos. ¿Cuáles solo tomaron prestada la idea y cuáles hicieron con ella algo nuevo? Tú puedes hacer lo mismo.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Cinco minutos con la letra pequeña",
  "text": "Elige un sitio web, un concurso o una revista a donde podrías enviar una historia. Abre las bases y responde cuatro preguntas, una línea para cada una.\n\n- ¿Conservo mis derechos de autor?\n- ¿Qué pueden hacer con la historia?\n- ¿Cuándo termina el permiso?\n- ¿Qué les preguntaría?\n\nDespués anota tu decisión.\n\nPuedes empezar por nosotros. Lee la versión corta de las [Condiciones de uso](/legal/terms) y [Los derechos de quienes escriben](/help/writers-rights), y mira si puedes responder las cuatro. Si no puedes, escríbenos, porque entonces no hemos sido lo bastante claros.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Derechos de autor: ¿de quién es una historia publicada en internet?",
  "description": "¿Tu historia tiene derechos de autor? Qué es tuyo, qué revisar en las condiciones de un sitio web o un concurso y qué hacer si alguien te copia.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Diritto d’autore per chi scrive: come tenere tuo quello che scrivi
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'it', $json${
 "title": "Diritto d’autore per chi scrive: come tenere tuo quello che scrivi",
 "summary": "Che cosa è tuo dal momento in cui lo scrivi, e che cosa leggere prima di pubblicarlo da qualche parte.",
 "subtitle": "Che cosa protegge il diritto d’autore, che cosa può chiederti un sito o un concorso e piccole abitudini utili se qualcuno ti copia.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "Una storia è tua dal momento in cui la scrivi. Nella maggior parte dei paesi il diritto d’autore comincia da solo. Non devi registrare niente, pagare nessuno o mettere un © in fondo alla pagina.\n\nQuando qualcosa va storto, di solito succede più tardi: abbiamo premuto *Accetto* senza leggere, oppure non abbiamo una copia nostra. Sono due cose facili da evitare.\n\nQuesta guida è per chi scrive, con parole semplici. Le leggi cambiano da un paese all’altro, quindi non può dirti che cosa fare in una controversia vera. Per quella, chiedi a un avvocato, a un’associazione di autori o, se hai meno di 18 anni, prima di tutto a un adulto di cui ti fidi.",
 "steps": [
  {
   "heading": "Il diritto d’autore e Canto di Natale: che cosa successe a Dickens",
   "body": "Nel dicembre del 1843 Charles Dickens pubblicò [*Canto di Natale*](/s/a-christmas-carol-classic). Poche settimane dopo, una rivista da pochi soldi vendeva una versione sua, con piccoli cambiamenti. Dickens andò in tribunale. Il giudice non ebbe nemmeno bisogno di ascoltare il suo avvocato.\n\n> “I pirati”, scrisse a un amico, “sono stati schiacciati”.\n\nAveva vinto. Poi scoprì che doveva pagarsi da solo tutte le spese. Un paio d’anni dopo, quando successe di nuovo, decise di non andare in tribunale. Scrisse che lo avevano trattato “come se fossi io il ladro e non il derubato”.\n\nIn questa storia ci sono due cose ancora utili.\n\n- **La storia era sua,** e i cambiamenti fatti dagli altri non la rendevano loro.\n- **Avere ragione può costare caro.** Quindi è bene avere modi semplici per proteggere quello che scrivi, molto prima che a qualcuno serva un giudice.\n\nFa anche vedere che cosa una copia non riesce a fare. Nessuno ricorda come si chiamasse quella rivista."
  },
  {
   "heading": "Che cosa protegge il diritto d’autore?",
   "body": "Il diritto d’autore protegge il modo in cui hai scritto qualcosa. Non protegge l’idea che c’è dietro.\n\n**Di solito protetti:** le tue frasi, la tua poesia, i tuoi capitoli, i tuoi personaggi quando sono disegnati nei dettagli e le bozze nel tuo cassetto.\n\n**Di solito non protetti:** un’idea, un titolo comune, una singola espressione corrente, un fatto o un tipo di storia.\n\nMettiamo che tu scriva di una ragazza che ripara orologi e ne trova uno che era stato sepolto con suo nonno. Qualcun altro può scrivere di una ragazza che ripara orologi. Non può però prendere le tue pagine, cambiare il nome e dire che sono sue.\n\nPuò sembrare ingiusto, ed è anche un regalo. Se le idee avessero un proprietario, nessuno potrebbe scrivere un’altra storia di fantasmi. Vuol dire che anche tu puoi usare un collegio per maghi, purché la scuola, le persone e le frasi siano tue.\n\nQuindi non preoccuparti troppo di raccontare la tua idea a qualcuno. Dai la stessa a due persone, e avrai due storie."
  },
  {
   "heading": "Che cos’è una licenza? Come si dà il permesso di pubblicare",
   "body": "Quando pubblichi da qualche parte, dai un permesso. Spesso si chiama licenza. A un sito serve, perché senza non può mostrare la tua storia a nessuno.\n\nLa domanda importante è quanto è grande il permesso. Confronta questi due. Sono inventati tutti e due.\n\n**Piccolo:** *Conservi il diritto d’autore. Ci permetti di mostrare la tua storia su questo sito finché la lasci qui.*\n\n**Grande:** *Ci cedi tutti i diritti sulla tua storia, in ogni forma, per sempre, e possiamo modificarla e passarla ad altri.*\n\nCon il primo puoi riprenderti la storia domani. Con il secondo potresti dover chiedere a qualcun altro prima di pubblicare il tuo stesso libro.\n\nQuello grande non è sempre sbagliato. Una casa editrice che paga bene può chiedere molto, e tu puoi dire di sì. Ma deve essere una decisione tua, e devi sapere che cosa hai avuto in cambio."
  },
  {
   "heading": "Che cosa cercare nelle condizioni di un sito o di un concorso",
   "body": "Poche persone leggono ogni riga. Se hai cinque minuti, cerca nella pagina queste parole. Se le condizioni sono in inglese, la parola inglese è tra parentesi.\n\n- **“esclusivo” (*exclusive*)**: puoi pubblicare la stessa storia da un’altra parte? *Non esclusivo* vuol dire sì.\n- **“tutti i diritti”, “cedere” (*all rights, assign, transfer*)**: dopo è ancora tua?\n- **“perpetuo”, “irrevocabile” (*perpetual, irrevocable*)**: il permesso finisce quando elimini la storia?\n- **“modificare”, “adattare”, “tradurre” (*modify, adapt, translate*)**: possono cambiarla?\n- **“addestrare”, “IA”, “apprendimento automatico” (*train, AI, machine learning*)**: a che cosa possono darla in pasto?\n- **“opere inviate” (*entries*)**: un concorso vuole diritti su tutte le storie che riceve, o solo su quelle che vincono?\n\nSe una parola c’è, non è per forza un male. Leggi la frase intorno. Se non la capisci, chiedi a loro. Una risposta onesta in parole semplici è un buon segno, e nessuna risposta è comunque una risposta.\n\nSalva una copia delle condizioni il giorno in cui le accetti. L’anno prossimo potrebbero essere diverse. Se hai meno di 18 anni, leggile con un genitore o un tutore prima di mandare qualcosa a un concorso o di firmare un contratto."
  },
  {
   "heading": "Se pubblichi online, una rivista accetterà ancora il testo?",
   "body": "Questa cosa sorprende molti di quelli che scrivono. Alcune riviste, alcuni concorsi e alcune case editrici accettano solo testi mai pubblicati, e per molti di loro una pagina web pubblica conta, anche se l’hanno letta solo nove persone.\n\nQuindi decidi prima di premere il pulsante.\n\n- **Vuoi che ti leggano adesso.** Pubblicala. Per la maggior parte delle storie, essere lette è proprio lo scopo.\n- **Vuoi mandarla prima a una rivista o a un concorso.** Leggi il regolamento e cerca le parole “inedito” o “diritti di prima pubblicazione”. Tienila privata finché non ti rispondono.\n- **Vuoi tutte e due le cose.** Pubblica una storia e mandane un’altra. Oppure fai vedere l’inizio a poche persone e tieni il resto.\n\nDa privata a pubblica si passa sempre. Tornare indietro è più difficile. Togliere una storia non la rende inedita agli occhi di tutti.\n\nPer un libro è diverso. Molti libri sono nati come capitoli online. Se un giorno qualcuno vorrà pubblicare il tuo, digli onestamente dov’è già stato."
  },
  {
   "heading": "Che cosa possiamo fare qui con la tua storia, e che cosa no",
   "body": "Dovresti fare le stesse domande anche a noi. Ecco le risposte brevi, e le ritrovi in [I diritti di chi scrive](/help/writers-rights). Quelle lunghe sono nelle [condizioni](/legal/terms).\n\n**Conservi tutti i diritti su quello che scrivi.** Dai a {{productName}} il permesso di conservare la tua storia e di mostrarla ai lettori che scegli tu. Non è esclusivo, quindi puoi pubblicare la storia ovunque, e finisce quando elimini la storia. Dopo, delle copie possono restare nei nostri backup fino a 30 giorni.\n\n**Non possiamo** venderla, stamparla, tradurla, modificarla o darla ad altri per i loro scopi. Se un giorno vorremo di più, dovremo chiedertelo prima, a parte e per iscritto. C’è un’eccezione: se una storia viene segnalata e il nostro team di moderazione non sa leggere la sua lingua, una macchina può tradurla per il team, solo per decidere sulla segnalazione. Non la usiamo per addestrare l’IA e non permettiamo a nessun altro di farlo.\n\n**Non cambiamo mai le tue parole.** Se un passaggio viola la legge o le regole, un moderatore può nascondere la storia, cambiarne le impostazioni o togliere quel passaggio. Ti viene detto perché, e puoi contestare la decisione.\n\n**Decidi tu chi la legge.** Nelle Impostazioni della storia scegli Pubblica, Solo con il link, cioè solo chi ha il link, o Privata.\n\nNessuno può promettere che una pagina su internet non sarà mai copiata. Noi lo rendiamo più difficile, ma uno screenshot si può sempre fare. Vale per ogni sito, ed è bene saperlo prima di pubblicare qualcosa di molto personale."
  },
  {
   "heading": "Tieni una copia, e una traccia",
   "body": "La protezione migliore è noiosa. Tieni una copia tua, e abbi modo di far vedere come è cresciuta la storia.\n\n- Tienila in due posti. Un telefono può cadere in un lago.\n- Tieni le bozze, anche quelle brutte. Chi ti ha copiato ha solo l’ultima versione.\n- Manda una storia finita a una persona amica. Adesso c’è una data.\n\nSu {{productName}} puoi scaricare le tue storie come file Word o PDF quando vuoi. Vai su Impostazioni e cerca “Scarica le storie”. Le tue bozze sono comprese. Fallo quando finisci qualcosa, o il primo giorno di ogni mese.\n\nForse hai sentito dire che bisogna spedirsi una copia per posta e lasciare la busta chiusa. In inglese lo chiamano *poor man’s copyright*, il diritto d’autore dei poveri. Non ti dà più diritti di quelli che hai già. Bozze e date sono più semplici, e quelle puoi ancora leggerle.\n\nIn alcuni paesi si può anche registrare un’opera. Negli Stati Uniti, per esempio, la registrazione può essere necessaria prima di andare in tribunale. Alla maggior parte delle storie non serve mai."
  },
  {
   "heading": "Che cosa fare se qualcuno copia la tua storia",
   "body": "Ti batterà forte il cuore. Fai queste cose in quest’ordine, e non scrivere subito alla persona.\n\n1. **Salva quello che vedi.** Fai degli screenshot in cui si vedano l’indirizzo e la data.\n2. **Confronta.** Metti i due testi uno accanto all’altro e segna quello che è uguale. La stessa idea è permessa. Le stesse frasi sono un’altra faccenda.\n3. **Avvisa il sito dove si trova la copia.** Quasi tutti hanno un modulo apposta. Scrivi qual è la tua opera, dove si trova la copia e come puoi dimostrare che la tua è più vecchia. Il modulo può chiederti il tuo vero nome, e alcuni siti lo passano all’altra persona. Se hai meno di 18 anni, compilalo con un adulto di cui ti fidi.\n4. **Chiedi aiuto** se non smette, o se ci sono di mezzo dei soldi.\n\nSe succede qui, usa il pulsante Segnala e scegli “Diritto d’autore”, oppure “Copiato da un’opera pubblicata” se il testo viene da un libro o da un articolo. La segnalazione la legge una persona, e l’altra parte può rispondere. È giusto, perché a volte avete avuto davvero la stessa idea nello stesso fine settimana di pioggia.\n\nLe stesse regole proteggono gli altri da noi. Una citazione deve essere breve e indicare l’autore e la fonte. Far passare per proprie le parole di qualcun altro si chiama plagio. Una fan fiction ha bisogno di parole sue e di un’etichetta, e non si può vendere. Se usi un passaggio di qualcun altro e speri che nessuno se ne accorga, la risposta la sai già."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede di leggere il regolamento di un posto dove potresti pubblicare. Fai prima il tuo. Questo regolamento è inventato, per un concorso che si chiama La Lampada Blu.\n\n> Inviandoci una storia, confermi che è opera tua e che non è mai stata pubblicata. Conservi il diritto d’autore. Possiamo pubblicare le storie vincitrici sul nostro sito per un anno. Possiamo usare tutte le opere inviate in qualsiasi forma per promuovere il concorso.\n\n**Resta mia?** Sì. C’è scritto.\n\n**Che cosa possono fare?** Mostrare le vincitrici per un anno. Mi sembra corretto.\n\n**Quando finisce?** Dopo un anno, per le vincitrici. Per l’ultima frase non è scritto.\n\n**Che cosa chiederei?** “Che cosa vuol dire *in qualsiasi forma*, e comprende anche le storie che non vincono?”\n\n**La mia decisione:** Scrivo a loro. Se dicono che intendono solo il titolo e qualche riga, mando la storia. Se non rispondono, la mando da un’altra parte, e fino ad allora la tengo privata, perché non deve essere già stata pubblicata.\n\nCi sono voluti sette minuti. Per la storia, tre mesi."
  }
 ],
 "example": {
  "title": "Canto di Natale",
  "author": "Charles Dickens",
  "text": "Leggi il primo capitolo, poi pensa a tutti i film, gli spettacoli e i cartoni animati che conosci in cui un uomo inacidito riceve la visita di tre fantasmi. Il libro è così vecchio che i suoi diritti sono scaduti, quindi adesso può usarlo chiunque. Si dice che è di pubblico dominio. Una nuova traduzione o un nuovo film può comunque avere un suo diritto d’autore. Chi ha solo preso in prestito l’idea, e chi ne ha fatto qualcosa di nuovo? Puoi fare lo stesso anche tu.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Cinque minuti con le clausole in piccolo",
  "text": "Scegli un sito, un concorso o una rivista a cui potresti mandare una storia. Apri il regolamento e rispondi a quattro domande, una riga per ognuna.\n\n- Conservo il diritto d’autore?\n- Che cosa possono fare con la storia?\n- Quando finisce il permesso?\n- Che cosa chiederei a loro?\n\nPoi scrivi la tua decisione.\n\nPuoi cominciare da noi. Leggi la versione breve delle [condizioni](/legal/terms) e [I diritti di chi scrive](/help/writers-rights), e guarda se riesci a rispondere a tutte e quattro. Se non ci riesci, scrivici, perché vuol dire che non abbiamo parlato abbastanza chiaro.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Diritto d’autore: di chi è una storia pubblicata online?",
  "description": "La tua storia è protetta dal diritto d’autore? Che cosa è tuo, che cosa controllare nelle condizioni di un sito e che cosa fare se qualcuno ti copia.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Direitos autorais para quem escreve: como manter seu o que é seu
select pg_temp.publish_guide_translation('keeping-the-work-yours', 'pt', $json${
 "title": "Direitos autorais para quem escreve: como manter seu o que é seu",
 "summary": "O que pertence a você desde o momento em que escreve, e o que ler antes de publicar em qualquer lugar.",
 "subtitle": "O que os direitos autorais protegem, o que um site ou um concurso pode pedir e pequenos hábitos que ajudam se alguém copiar você.",
 "area": "start",
 "level": "first_steps",
 "order": 6,
 "minutes": 13,
 "intro": "Uma história é sua desde o momento em que você a escreve. Na maioria dos países, os direitos autorais começam sozinhos. Você não precisa registrar nada, pagar ninguém nem pôr um © no fim da página.\n\nQuando algo dá errado, costuma ser mais tarde: apertamos *Aceito* sem ler, ou não temos uma cópia nossa. As duas coisas são fáceis de evitar.\n\nEste guia é para quem escreve, em palavras simples. As leis mudam de um país para outro, então ele não pode dizer o que fazer numa disputa de verdade. Para isso, fale com um advogado, com uma associação de escritores ou, se você tem menos de 18 anos, comece por um adulto de confiança.",
 "steps": [
  {
   "heading": "Os direitos autorais e Um conto de Natal: o que aconteceu com Dickens",
   "body": "Em dezembro de 1843, Charles Dickens publicou [*Um conto de Natal*](/s/a-christmas-carol-classic). Poucas semanas depois, uma revista barata vendia uma versão própria, com pequenas mudanças. Dickens entrou na justiça. O juiz nem precisou ouvir o advogado dele.\n\n> “Os piratas”, escreveu ele a um amigo, “foram esmagados”.\n\nEle tinha ganhado. Depois descobriu que precisava pagar do próprio bolso todas as suas despesas. Uns dois anos mais tarde, quando aconteceu de novo, decidiu não ir à justiça. Escreveu que tinha sido tratado “como se eu fosse o ladrão, e não o roubado”.\n\nHá duas coisas nesta história que ainda são úteis.\n\n- **A história era dele,** e as mudanças que os outros fizeram não a tornavam deles.\n- **Ter razão pode custar caro.** Por isso é bom ter jeitos simples de proteger o que você escreve, muito antes que alguém precise de um juiz.\n\nEla também mostra o que uma cópia não consegue fazer. Ninguém se lembra do nome daquela revista."
  },
  {
   "heading": "O que os direitos autorais protegem?",
   "body": "Os direitos autorais protegem o jeito como você escreveu algo. Não protegem a ideia que está por trás.\n\n**Normalmente protegidos:** suas frases, seu poema, seus capítulos, seus personagens quando são desenhados em detalhe e os rascunhos na sua gaveta.\n\n**Normalmente não protegidos:** uma ideia, um título comum, uma expressão corrente, um fato ou um tipo de história.\n\nDigamos que você escreva sobre uma garota que conserta relógios e encontra um que foi enterrado com o avô dela. Outra pessoa pode escrever sobre uma garota que conserta relógios. O que ela não pode é pegar as suas páginas, trocar o nome da garota e dizer que são dela.\n\nIsso pode parecer injusto, e também é um presente. Se as ideias tivessem dono, ninguém poderia escrever mais uma história de fantasma. Significa que você também pode usar um internato para bruxos, desde que a escola, as pessoas e as frases sejam suas.\n\nEntão não se preocupe demais em contar a sua ideia a alguém. Dê a mesma a duas pessoas, e você terá duas histórias."
  },
  {
   "heading": "O que é uma licença? Como se dá permissão para publicar",
   "body": "Quando publica em algum lugar, você dá uma permissão. Muitas vezes ela se chama licença. Um site precisa de uma, porque sem ela não pode mostrar a sua história a ninguém.\n\nA pergunta importante é o tamanho da permissão. Compare estas duas. Ambas são inventadas.\n\n**Pequena:** *Você mantém os seus direitos autorais. Você nos permite mostrar a sua história neste site enquanto a deixar aqui.*\n\n**Grande:** *Você nos cede todos os direitos sobre a sua história, em todas as formas, para sempre, e nós podemos modificá-la e passá-la a outros.*\n\nCom a primeira, você pode levar a sua história para casa amanhã. Com a segunda, talvez precise pedir a outra pessoa antes de publicar o seu próprio livro.\n\nA grande nem sempre é um erro. Uma editora que paga bem pode pedir muito, e você pode dizer sim. Mas precisa ser uma decisão sua, e você precisa saber o que recebeu em troca."
  },
  {
   "heading": "O que procurar nos termos de um site ou concurso",
   "body": "Pouca gente lê todas as linhas. Se você tem cinco minutos, procure estas palavras na página. Caso os termos estejam em inglês, a palavra inglesa está entre parênteses.\n\n- **“exclusivo” (*exclusive*)**: você pode publicar a mesma história em outro lugar? *Não exclusivo* quer dizer que sim.\n- **“todos os direitos”, “ceder” (*all rights, assign, transfer*)**: ela ainda é sua depois?\n- **“perpétuo”, “irrevogável” (*perpetual, irrevocable*)**: a permissão termina quando você exclui a história?\n- **“modificar”, “adaptar”, “traduzir” (*modify, adapt, translate*)**: eles podem mudá-la?\n- **“treinar”, “IA”, “aprendizado de máquina” (*train, AI, machine learning*)**: o que eles podem alimentar com ela?\n- **“inscrições”, “obras inscritas” (*entries*)**: um concurso quer direitos sobre todas as histórias enviadas, ou só sobre as vencedoras?\n\nSe uma palavra está lá, isso não é ruim por si só. Leia a frase em volta. Se não entender, pergunte a eles. Uma resposta honesta em palavras simples é bom sinal, e a falta de resposta também é uma resposta.\n\nGuarde uma cópia dos termos no dia em que aceitar. No ano que vem, eles podem ser diferentes. Se você tem menos de 18 anos, leia tudo com sua mãe, seu pai ou responsável antes de enviar algo a um concurso ou de assinar um contrato."
  },
  {
   "heading": "Se você publicar na internet, uma revista ainda vai aceitar?",
   "body": "Isto surpreende muita gente que escreve. Algumas revistas, concursos e editoras só aceitam textos que nunca foram publicados, e para muitos deles uma página pública na internet conta, mesmo que só nove pessoas tenham lido.\n\nEntão decida antes de apertar o botão.\n\n- **Você quer leitores agora.** Publique. Para a maioria das histórias, ser lida é justamente o que importa.\n- **Você quer mandar primeiro para uma revista ou um concurso.** Leia as regras e procure as palavras “inédito” ou “direitos de primeira publicação”. Deixe a história privada até que respondam.\n- **Você quer as duas coisas.** Publique uma história e mande outra. Ou mostre o começo a algumas pessoas e guarde o resto.\n\nSempre dá para passar de privada a pública. O caminho de volta é mais difícil. Tirar uma história do ar não a torna inédita aos olhos de todos.\n\nCom um livro é diferente. Muitos livros começaram como capítulos na internet. Se um dia alguém quiser publicar o seu, conte com franqueza por onde ele já passou."
  },
  {
   "heading": "O que podemos fazer aqui com a sua história, e o que não podemos",
   "body": "Você deveria fazer as mesmas perguntas a nós. Estas são as respostas curtas, e você as encontra de novo em [Direitos de quem escreve](/help/writers-rights). As longas estão nos [termos](/legal/terms).\n\n**Você mantém todos os direitos sobre o que escreve.** Você dá ao {{productName}} permissão para guardar a sua história e mostrá-la aos leitores que escolher. Ela não é exclusiva, então você pode publicar a história em qualquer outro lugar, e termina quando você exclui a história. Depois disso, cópias podem ficar nos nossos backups por até 30 dias.\n\n**Não podemos** vendê-la, imprimi-la, traduzi-la, modificá-la nem dá-la a outros para os fins deles. Se um dia quisermos mais, temos que pedir a você primeiro, em separado e por escrito. Há uma exceção: se uma história for denunciada e nossa equipe de moderação não souber ler o idioma dela, uma máquina pode traduzi-la para a equipe, só para decidir sobre a denúncia. Não a usamos para treinar IA e não deixamos ninguém mais fazer isso.\n\n**Nunca mudamos as suas palavras.** Se um trecho violar a lei ou as regras, um moderador pode ocultar a história, mudar as configurações dela ou cortar esse trecho. Você fica sabendo o motivo, e pode contestar a decisão.\n\n**Você decide quem lê.** Nas Configurações da história, escolha Pública, Não listada, ou seja, só quem tem o link, ou Privada.\n\nNinguém pode prometer que uma página na internet nunca será copiada. Nós tornamos isso mais difícil, mas uma captura de tela ainda é possível. É assim em qualquer site, e é bom saber antes de publicar algo muito pessoal."
  },
  {
   "heading": "Guarde uma cópia, e um rastro",
   "body": "A melhor proteção é sem graça. Tenha a sua própria cópia, e tenha como mostrar de que jeito a história cresceu.\n\n- Guarde em dois lugares. Um telefone pode cair num lago.\n- Guarde os rascunhos, os ruins também. Quem copiou você só tem a última versão.\n- Mande uma história pronta para alguém de confiança. Agora existe uma data.\n\nNo {{productName}}, você pode baixar as suas histórias em arquivos Word ou PDF quando quiser. Vá em Configurações e procure “Baixar histórias”. Os seus rascunhos vão junto. Faça isso quando terminar alguma coisa, ou no primeiro dia de cada mês.\n\nTalvez você já tenha ouvido que se deve mandar uma cópia para si pelo correio e deixar o envelope fechado. Em inglês, chamam isso de *poor man’s copyright*, os direitos autorais do pobre. Não dá a você mais direitos do que já tem. Rascunhos e datas são mais simples, e ainda dá para ler.\n\nEm alguns países, também se pode registrar uma obra. Nos Estados Unidos, por exemplo, o registro pode ser necessário antes de ir à justiça. A maioria das histórias nunca precisa disso."
  },
  {
   "heading": "O que fazer se alguém copiar a sua história",
   "body": "O seu coração vai bater rápido. Faça estas coisas nesta ordem, e não escreva primeiro para a pessoa.\n\n1. **Salve o que está vendo.** Faça capturas de tela que mostrem o endereço e a data.\n2. **Compare.** Ponha os dois textos lado a lado e marque o que é igual. A mesma ideia é permitida. As mesmas frases são outra coisa.\n3. **Avise o site onde está a cópia.** A maioria tem um formulário para isso. Diga qual obra é a sua, onde está a cópia e como pode mostrar que a sua é mais antiga. O formulário pode pedir o seu nome verdadeiro, e alguns sites o passam para a outra pessoa. Se você tem menos de 18 anos, preencha com um adulto de confiança.\n4. **Peça ajuda** se não parar, ou se houver dinheiro envolvido.\n\nSe acontecer aqui, use o botão Denunciar e escolha “Direitos autorais”, ou “Copiado de uma obra publicada” se o texto vier de um livro ou de um artigo. Uma pessoa lê a denúncia, e o outro lado pode responder. É justo, porque às vezes vocês dois tiveram mesmo a mesma ideia no mesmo fim de semana de chuva.\n\nAs mesmas regras protegem os outros de nós. Uma citação deve ser curta e trazer o nome do autor e a fonte. Fazer as palavras de outra pessoa passarem por suas se chama plágio. Uma fanfic precisa de palavras próprias e de um aviso, e não pode ser vendida. Se você usa um trecho de outra pessoa e torce para ninguém notar, já sabe a resposta."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede que você leia as regras de um lugar onde talvez publique. Faça o seu primeiro. Estas regras são inventadas, de um concurso chamado A Lâmpada Azul.\n\n> Ao nos enviar uma história, você confirma que ela é obra sua e que nunca foi publicada. Você mantém os seus direitos autorais. Podemos publicar as histórias vencedoras no nosso site por um ano. Podemos usar todas as obras inscritas em qualquer forma para divulgar o concurso.\n\n**Ela continua minha?** Sim. Está escrito.\n\n**O que eles podem fazer?** Mostrar as vencedoras por um ano. Acho justo.\n\n**Quando termina?** Depois de um ano, para as vencedoras. Para a última frase, não está escrito.\n\n**O que eu perguntaria?** “O que quer dizer *em qualquer forma*, e isso inclui as histórias que não vencem?”\n\n**Minha decisão:** Vou escrever para eles. Se disserem que é só o título e algumas linhas, mando a história. Se não responderem, mando para outro lugar, e até lá deixo privada, porque ela não pode ter sido publicada antes.\n\nLevou sete minutos. A história levou três meses."
  }
 ],
 "example": {
  "title": "Um conto de Natal",
  "author": "Charles Dickens",
  "text": "Leia o primeiro capítulo e depois pense em todos os filmes, peças e desenhos animados que conhece em que um homem amargo recebe a visita de três fantasmas. O livro é tão antigo que os direitos dele já terminaram, então agora qualquer pessoa pode usá-lo. Isso se chama domínio público. Mesmo assim, uma nova tradução ou um novo filme pode ter os seus próprios direitos. Quem só pegou a ideia emprestada, e quem fez dela algo novo? Você pode fazer o mesmo.",
  "link": "/s/a-christmas-carol-classic"
 },
 "tryIt": {
  "title": "Cinco minutos com as letras miúdas",
  "text": "Escolha um site, um concurso ou uma revista para onde poderia mandar uma história. Abra as regras e responda a quatro perguntas, uma linha para cada uma.\n\n- Eu mantenho os meus direitos autorais?\n- O que eles podem fazer com a história?\n- Quando a permissão termina?\n- O que eu perguntaria a eles?\n\nDepois anote a sua decisão.\n\nVocê pode começar por nós. Leia a versão curta dos [termos](/legal/terms) e [Direitos de quem escreve](/help/writers-rights), e veja se consegue responder às quatro. Se não conseguir, escreva para nós, porque então não falamos com clareza suficiente.",
  "minutes": 10
 },
 "related": [
  "giving-and-getting-feedback",
  "editing-your-own-draft",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Direitos autorais: de quem é uma história publicada na internet?",
  "description": "A sua história é protegida por direitos autorais? O que é seu, o que conferir nos termos de um site ou concurso e o que fazer se alguém copiar você.",
  "hidden": false
 }
}$json$::jsonb);

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.publish_guide_translation(text, text, jsonb);
