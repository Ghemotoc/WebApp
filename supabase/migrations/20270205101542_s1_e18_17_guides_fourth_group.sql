/*
 * Migration: writing guides in the site's other languages (S1-E18-17; Robert, 23 Dec 2026,
 * 06:58 UTC: "Ideally, the guides should also be translated", and 24 Dec 2026, 13:03 UTC).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4). Adding the texts here puts them
 * on every database at once, and staff can still edit, unpublish or restore them.
 * What it does: publishes each translated guide from the day of the release. A guide has one row for
 * each language, so no table changes. A language without a guide keeps showing the English one.
 * The guides in this file: writing-in-chapters, hooks-at-the-end-of-a-chapter and point-of-view, in
 * nine languages. One English sentence in the second one changes, because it could be misread; that
 * text waits for its own day, and the correction waits with it.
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

/* ---------- One corrected English line ---------- */

-- A new version of the newest English text, from the same day. The version before it stays in the
-- history. A text that staff changed keeps their words, and a second run finds nothing to correct.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select newest.content_kind, newest.entry_key, newest.market_code, newest.language_code,
  jsonb_set(newest.content, '{steps,3,body}', to_jsonb(replace(
    newest.content #>> '{steps,3,body}', 'We go to bed with him, and', 'The day ends for us too, and'))),
  'published', greatest(newest.show_from, public.romania_today()), clock_timestamp()
from (
  select versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = 'hooks-at-the-end-of-a-chapter'
    and versions.language_code = 'en' and versions.market_code is null
    and versions.status = 'published'
  order by versions.show_from desc, versions.published_at desc
  limit 1
) as newest
where newest.user_id is null and not newest.is_removal
  and strpos(newest.content #>> '{steps,3,body}', 'We go to bed with him, and') > 0;

/* ---------- The translated guides ---------- */

-- ro: Cum scrii un capitol: lungime, formă și unde tai
select pg_temp.publish_guide_translation('writing-in-chapters', 'ro', $json${
 "title": "Cum scrii un capitol: lungime, formă și unde tai",
 "summary": "Cât de lungi sunt capitolele în cărți celebre, o schimbare pentru fiecare capitol și un ritm pe care îl poți ține.",
 "subtitle": "Cât de lung e bine să fie un capitol, cum sunt construite patru capitole celebre, unde tai o scenă și cum publici săptămână de săptămână.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Un capitol e o bucată de poveste în care se schimbă un singur lucru. Pentru o poveste citită online, 1.500 până la 3.000 de cuvinte e o lungime comodă. Începe aproape de schimbare și se termină când schimbarea s-a produs și s-a deschis o întrebare nouă.\n\nCapitolele le dau cititorilor și un loc unde să se odihnească, și un motiv să se întoarcă. Dacă le publici pe rând, fiecare trebuie să merite așteptarea de unul singur, chiar dacă e doar un pas mic dintr-o poveste lungă.\n\nMai jos găsești lungimi adevărate din cărți pe care le știi, o privire în patru capitole de Charles Dickens și un mod de a găsi locul potrivit unde să le tai pe ale tale.",
 "steps": [
  {
   "heading": "Cât de lung e bine să fie un capitol?",
   "body": "Am numărat cuvintele din patru clasici, în engleză. Primul număr e lungimea unui capitol obișnuit, apoi vin cel mai scurt și cel mai lung.\n\n- [*Comoara din insulă*](/s/treasure-island-tiquoi): cam 2.000 de cuvinte. De la 1.500 la 2.900.\n- [*Vrăjitorul din Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): cam 1.500 de cuvinte. De la 900 la 3.700, și apoi un ultim capitol mai scurt decât pasul acesta.\n- [*Anne de la Green Gables*](/s/anne-of-green-gables-agiggc): cam 2.500 de cuvinte. De la 1.200 la 5.300.\n- [*Marile speranțe*](/s/great-expectations-c617c7): cam 2.900 de cuvinte. De la 800 la 5.700.\n\nDouă lucruri sar în ochi. Capitolul obișnuit e mai scurt decât cred cei mai mulți. Și în fiecare carte capitolul cel mai lung e cam de două ori cât cel mai scurt, sau mult mai mult, pentru că scriitorul s-a oprit când capitolul era gata.\n\nAșa că alege o lungime pe care o poți scrie în timpul pe care îl ai și fă-ți din ea un obicei. Se obișnuiesc și cititorii cu ea. Dacă un capitol de-al tău se citește de obicei în zece minute, unul de două minute o să pară o ușă trântită. Asta poate fi foarte util, o dată.\n\nÎn editorul de pe {{productName}}, „Planul capitolului” are un loc pentru numărul de cuvinte pe care ți-l propui. Pune numărul tău obișnuit și vezi câte cuvinte ai față de el. E acolo ca să-ți spună unde ești. Dacă la 1.100 capitolul e gata, e gata.\n\n**Câte capitole trebuie să aibă o carte?** Câte schimbări are. Cele patru cărți de mai sus au 34, 24, 38 și 59."
  },
  {
   "heading": "Uită-te în patru capitole din „Marile speranțe”",
   "body": "Dickens a publicat *Marile speranțe* într-o revistă săptămânală, deci cititorii trebuiau să aștepte șapte zile ca să afle mai departe. Uite ce fac primele patru capitole.\n\n1. **Pip, un băiețel, dă peste un deținut evadat într-un cimitir.** Omul îi spune să-i aducă o pilă și ceva de mâncare, altfel se va întâmpla ceva îngrozitor. *Întrebare nouă: o s-o facă?*\n2. **Pip se întoarce acasă la sora lui, care e și ea înfricoșătoare.** În zori fură mâncarea. *Întrebare nouă: o să fie prins?*\n3. **I-o duce deținutului.** Vede cât de flămând e omul și îi e milă de el. Când pleacă, Pip încă aude pila. *Întrebare nouă: cine e omul ăsta?*\n4. **Masa de Crăciun.** Musafirii sunt gata să mănânce plăcinta pe care a furat-o Pip. El fuge spre ușă, iar afară sunt niște soldați cu cătușe în mână. *Întrebare nouă: pentru el sunt?*\n\nFiecare capitol răspunde la întrebarea dinainte și deschide una nouă. Fiecare se petrece, mai mult sau mai puțin, într-un singur loc și are atmosfera lui. Și în fiecare Pip e intrat ceva mai adânc în necaz decât înainte.\n\nE o singură poveste lungă, dar capitolul patru l-ai putea povesti cuiva la masă și fără restul. La un capitol, ăsta e semn bun."
  },
  {
   "heading": "Dă-i fiecărui capitol o schimbare",
   "body": "Ca să vezi dacă un capitol face ceva, termină două propoziții despre el.\n\n- La început, ea încă...\n- La sfârșit, ea nu mai...\n\nIată-le pentru un capitol în care Ada, care repară ceasuri, îi arată mamei ei ceasul îngropat odată cu bunicul.\n\n- **La început,** Ada încă mai crede că mama ei nu știe.\n- **La sfârșit,** nu mai crede.\n\nDacă nu poți termina a doua propoziție, nu s-a schimbat încă nimic. Poate ai o descriere foarte frumoasă a atelierului, care s-ar putea muta într-un capitol unde se întâmplă ceva. Sau schimbarea e acolo, dar stă ascunsă, pentru că ți-ai menajat personajele. Las-o pe mama ei să spună ce are de spus.\n\nSchimbarea poate fi cât de mică. Cineva are ceva mai puțină încredere într-un om. Cineva află că ultimul autobuz a plecat. Cineva râde pentru prima dată din martie.\n\nDacă ai trei schimbări într-un capitol, probabil ai trei capitole. E o veste bună."
  },
  {
   "heading": "Plănuiește câteva capitole înainte, câte un rând pentru fiecare",
   "body": "Nu trebuie să știi toată cartea. E de ajuns să știi următoarele trei sau patru capitole ca să nu te învârți în cerc. Scrie câte un rând pentru fiecare: ce se schimbă și ce ne întrebăm după aceea.\n\n1. Băiatul îi lasă Adei ceasul. *De unde îl are?*\n2. Ada i-l arată mamei, care știa deja că dispăruse. *De când?*\n3. Băiatul se întoarce, iar Ada se ia după el. *Unde stă?*\n4. Stă în casa în care s-a născut bunicul ei. *Cine mai stă acolo?*\n\nCitește doar întrebările, de sus în jos. Ar trebui să te tragă după ele. Dacă două dintre ele sunt aceeași întrebare, poate că un capitol stă pe loc.\n\nUnii scriitori n-ar suporta lista asta. Le place să afle ce se întâmplă odată cu cititorul. Dacă ești și tu așa, scrie rândul după capitol, nu înainte. Peste zece capitole o să te bucuri că îl ai, pentru că atunci nimeni nu mai ține minte ce era în capitolul trei, nici măcar omul care l-a scris."
  },
  {
   "heading": "Începe capitolul mai târziu",
   "body": "Între capitole, timpul poate trece fără să te coste nimic. Nu trebuie să arăți drumul, noaptea sau micul dejun.\n\n**Capitolul dinainte s-a terminat așa:** Ada a pus ceasul în buzunar și a urcat s-o caute pe mama ei.\n\n**Un început lent:**\n\n> Scările erau vechi și înguste. Ada urca încet și se gândea ce să spună. Ușa de la bucătărie era deschisă. Mama ei stătea la masă și citea ziarul. „Bună”, a zis Ada. „Bună”, a zis mama ei.\n\n**Un început mai târziu:**\n\n> „Ia-l de aici”, a zis mama ei, fără să ridice ochii din ziar. „Până nu apuc să-l văd.”\n\nAm sărit peste scări și ne-am ales cu o întrebare pe deasupra. De unde știe?\n\nÎncearcă să ștergi primul paragraf, apoi pe al doilea. Oprește-te când ar lipsi cu adevărat ceva. Apoi ai grijă ca în câteva rânduri cititorul să-și dea seama cine e acolo, unde se află și cam când. Câte un detaliu pentru fiecare ajunge.\n\nUn început lent e bun când tocmai încetineala contează. Dacă personajul tău se teme de ce e în capul scărilor, arată-ne fiecare treaptă."
  },
  {
   "heading": "Găsește locul unde tai",
   "body": "Dacă un capitol s-a lungit prea mult, de multe ori poți face două din el. Caută momentul în care o întrebare și-a primit răspunsul și tocmai a apărut următoarea.\n\nIată o scenă lungă în rânduri scurte.\n\n1. Ada pune ceasul pe masă.\n2. Mama ei îi spune să-l ia de acolo.\n3. Se ceartă.\n4. Mama ei spune că mormântul a fost deschis în aprilie.\n5. Ada întreabă cine mai știe.\n6. Mama ei îi dă o scrisoare.\n7. Ada o citește. E de la bunica băiatului.\n\nUnde te-ai opri? După rândul 3 am avut doar o ceartă. După rândul 7 s-a spus tot și ne putem duce la culcare. După rândul 4, o întrebare are răspuns (știa) și s-a deschis una mult mai mare. Iar după rândul 6 e o scrisoare pe care n-a citit-o încă nimeni.\n\nȘi 4, și 6 sunt bune. Rândul 4 e un șoc. Când un capitol se oprește pe un șoc ca ăsta, finalul lui se numește cliffhanger. Rândul 6 e mai liniștit și ne dă ceva de ținut în mână. Alege-l pe cel care se potrivește cu începutul capitolului următor.\n\nA doua jumătate are acum nevoie de forma ei mică. Începe cu o scrisoare necitită, deci o are deja."
  },
  {
   "heading": "Ritmul: schimbă atmosfera de la un capitol la altul",
   "body": "Cinci capitole înfricoșătoare la rând sperie mai puțin decât două. Ne obișnuim cu orice. După un capitol cu mult zgomot, unul liniștit le dă cititorilor timp să simtă ce s-a întâmplat, iar următorul zgomot se aude mai tare.\n\nPune câte un cuvânt lângă fiecare capitol din lista ta și citește-le.\n\n- *urmărire, urmărire, ceartă, urmărire* poate să obosească.\n- *urmărire, supă, ceartă, tăcere* te lasă să respiri.\n\nȘi capitolele liniștite au nevoie de o schimbare. În capitolul cu supa, cineva ar putea observa că unul dintre ei nu mănâncă.\n\nPoți schimba și lungimea, locul, momentul zilei sau cine ne povestește. Dacă fiecare capitol începe cu trezitul și se termină cu culcatul, mută unul în miezul nopții.\n\nNimic din toate astea nu trebuie plănuit. Când ai cinci sau șase capitole, uită-te înapoi la ele și vezi care e tiparul. Poate îți place exact așa cum e."
  },
  {
   "heading": "Ajută-i pe cititorii care au lipsit o săptămână",
   "body": "Cineva care îți citește capitolul vineri a trăit o săptămână întreagă de la ultimul. A uitat cum o cheamă pe mătușă.\n\nUn rezumat la început e o soluție: *În capitolul trecut, Ada a descoperit...* Merge, și unora le place. Poți și să strecori în scenă un rând care le aduce aminte, iar rândul acela mai face o treabă.\n\n> Ada a întors ceasul. Zgârietura era tot lângă șase, unde o făcuse chiar ea, și lucrul ăsta era tot cu neputință.\n\nÎntr-un singur rând ne amintim de ceas, de faptul că a fost al bunicului și că n-ar trebui să fie aici. Mai vedem și că Ada a tot verificat.\n\nMai ajută câteva lucruri.\n\n- Spune un nume devreme și adaugă cine e: „mătușa ei, Lena”, o singură dată.\n- Începe cu lucrul care ne îngrijora data trecută.\n- Păstrează personajele noi pentru a doua jumătate a capitolului.\n\nAltcineva o să-ți găsească povestea peste un an și o să citească douăsprezece capitole într-o seară. Pentru el, câte un rând scurt în scenă e mai ușor de dus decât un rezumat la începutul fiecărui capitol."
  },
  {
   "heading": "Cât de des e bine să publici un capitol?",
   "body": "Alege un ritm pe care îl poți ține. O poveste publicată pe bucăți se numește serial, iar cititorii se întorc mai ușor la ea când știu în ce zi să vină. O dată pe săptămână e ceva obișnuit. O dată la două duminici e la fel de bine dacă te ții de asta, și mult mai bine decât zilnic timp de opt zile și apoi nimic până la primăvară.\n\nÎnainte să publici primul capitol, încearcă să mai ai două sau trei gata. Atunci o răceală, un examen sau o săptămână proastă nu se văd. Pe {{productName}} poți programa un capitol pentru ziua și ora pe care le alegi, așa că apare în timp ce tu faci altceva.\n\nDacă ai nevoie de o pauză, spune-le oamenilor. „Revin pe 14” e mai frumos decât tăcerea, și cei mai mulți cititori așteaptă o poveste care le place.\n\nȘi nu datorezi nimănui un capitol pe săptămână. Dacă un ritm te face să te temi de propria poveste, ia-o mai încet sau termin-o toată și public-o după aceea. Multe cărți bune au fost scrise de oameni care n-au spus nimănui până la sfârșit."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere să împarți o scenă în două capitole. Fă-l întâi pe al tău, dacă poți. În scena asta, Nadia se duce acasă la baterist pentru că el n-a răspuns la telefon, iar primul lor concert e sâmbătă.\n\n**Scena pe rânduri:** Nadia sună la ușă. Îi deschide mama lui și întreabă dacă e cu ea. Nadia minte și spune că da. În camera lui, bețele de tobă nu mai sunt. Sub pat e un bilet de tren spre orașul greșit. Nadia o sună pe Jo.\n\n**Tăietura:** după minciună.\n\n> „Slavă Domnului”, a zis mama lui. „E cu tine?”\n>\n> „Da”, a zis Nadia.\n\n**De ce acolo?** O întrebare are răspuns: nu e acasă. S-a deschis una mai mare, și chiar Nadia a înrăutățit lucrurile. Dacă ne-am fi oprit la biletul de tren, am fi avut un indiciu. Aici avem un indiciu și o conștiință încărcată.\n\n**Cum începe capitolul următor:**\n\n> Camera lui mirosea a portocale. „M-a rugat să-i iau geaca”, a strigat Nadia pe scări. Era al treilea lucru pe care îl inventa în cinci minute și îi ieșea din ce în ce mai bine.\n\nUrcatul scărilor a dispărut. N-o să-i ducă nimeni dorul."
  }
 ],
 "example": {
  "title": "Marile speranțe",
  "author": "Charles Dickens",
  "text": "Citește capitolele unu până la patru, cam patruzeci și cinci de minute. După fiecare, închide cartea și spune într-o propoziție ce s-a schimbat și într-o întrebare ce vrei să afli. Compară apoi ultimele rânduri din capitolul unu și din capitolul patru. Unul îl lasă pe Pip să fugă acasă. Celălalt îl prinde în ușă.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "O scenă, două capitole",
  "text": "Ia o scenă pe care ai scris-o. Dacă n-ai una, folosește doi oameni care îl așteaptă pe al treilea.\n\nScrie ce se întâmplă în cinci până la opt rânduri scurte. Însemnează fiecare rând care răspunde la o întrebare și fiecare rând care deschide una. Taie unde se întâlnesc cele două.\n\nScrie apoi ultimele trei rânduri din primul capitol și primele trei din al doilea. Sari peste ce se întâmplă între ele.\n\nDacă ai scena într-o ciornă pe {{productName}}, fă din a doua jumătate un capitol nou și citește-le pe amândouă în Previzualizare.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cât de lung trebuie să fie un capitol și cum îl scrii?",
  "description": "Cât de lung e bine să fie un capitol, cu numere din patru clasici, cum îi dai o schimbare, unde îl tai și cum publici în fiecare săptămână.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så skriver du ett kapitel: längd, form och var du klipper
select pg_temp.publish_guide_translation('writing-in-chapters', 'sv', $json${
 "title": "Så skriver du ett kapitel: längd, form och var du klipper",
 "summary": "Kapitellängder från kända böcker, en förändring i varje kapitel och en takt som du orkar hålla.",
 "subtitle": "Hur långt ett kapitel bör vara, hur fyra kända kapitel är byggda, var du klipper en scen och hur du publicerar vecka för vecka.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Ett kapitel är en bit av berättelsen där en sak förändras. För en berättelse som läses på nätet är 1 500 till 3 000 ord en lagom längd. Det börjar nära förändringen, och det slutar när den har skett och en ny fråga står öppen.\n\nKapitel ger också läsaren en plats att vila på och en anledning att komma tillbaka. Om du publicerar ett i taget måste varje kapitel vara värt väntan för sin egen skull, även om det bara är ett litet steg i en lång berättelse.\n\nHär nedanför finns riktiga kapitellängder från böcker du känner till, en titt in i fyra kapitel av Charles Dickens och ett sätt att hitta rätt ställe att klippa dina egna.",
 "steps": [
  {
   "heading": "Hur långt ska ett kapitel vara?",
   "body": "Vi räknade orden i fyra klassiker, på engelska. Den första siffran är längden på ett vanligt kapitel, sedan kommer det kortaste och det längsta.\n\n- [*Skattkammarön*](/s/treasure-island-tiquoi): ungefär 2 000 ord. Från 1 500 till 2 900.\n- [*Trollkarlen från Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): ungefär 1 500 ord. Från 900 till 3 700, och sedan ett sista kapitel som är kortare än det här steget.\n- [*Anne på Grönkulla*](/s/anne-of-green-gables-agiggc): ungefär 2 500 ord. Från 1 200 till 5 300.\n- [*Lysande utsikter*](/s/great-expectations-c617c7): ungefär 2 900 ord. Från 800 till 5 700.\n\nTvå saker sticker ut. Det vanliga kapitlet är kortare än de flesta gissar. Och i varje bok är det längsta kapitlet ungefär dubbelt så långt som det kortaste, eller mycket mer, eftersom författaren slutade när kapitlet var färdigt.\n\nSå välj en längd som du hinner skriva på den tid du har, och gör den till en vana. Läsarna vänjer sig också. Om dina kapitel brukar ta tio minuter känns ett på två minuter som en dörr som smälls igen. Det kan vara väldigt användbart, en gång.\n\nI redigeraren på {{productName}} har ”Plan för kapitlet” en ruta för hur många ord du siktar på. Skriv in ditt vanliga antal, så ser du hur många ord du har hittills. Rutan är till för att visa var du är. Är kapitlet färdigt vid 1 100, så är det färdigt.\n\n**Hur många kapitel ska en bok ha?** Lika många som den har förändringar. De fyra böckerna ovan har 34, 24, 38 och 59."
  },
  {
   "heading": "Titta in i fyra kapitel: Lysande utsikter",
   "body": "Dickens gav ut *Lysande utsikter* i en veckotidning, så läsarna fick vänta i sju dagar på fortsättningen. Se vad de fyra första kapitlen gör.\n\n1. **Pip, en liten pojke, möter en förrymd fånge på en kyrkogård.** Mannen säger åt honom att hämta en metallfil och lite mat, annars kommer något fruktansvärt att hända. *Ny fråga: kommer han att göra det?*\n2. **Pip går hem till sin syster, som också är skrämmande.** I gryningen stjäl han maten. *Ny fråga: kommer någon på honom?*\n3. **Han går med den till fången.** Han ser hur hungrig mannen är och tycker synd om honom. När Pip går därifrån hör han fortfarande filen. *Ny fråga: vem är den här mannen?*\n4. **Julmiddag.** Gästerna ska just äta pajen som Pip har stulit. Han springer mot dörren, och där ute står soldater med handbojor. *Ny fråga: är de till honom?*\n\nVarje kapitel svarar på frågan före och öppnar en ny. Vart och ett utspelar sig på ett ställe, mer eller mindre, och har sin egen stämning. Och i vart och ett är Pip lite djupare i knipa än förut.\n\nDet är en enda lång berättelse, men kapitel fyra skulle du också kunna berätta för sig självt vid middagen. Det är ett gott tecken på ett kapitel."
  },
  {
   "heading": "Ge varje kapitel en förändring",
   "body": "För att se om ett kapitel gör något kan du avsluta två meningar om det.\n\n- I början ... hon fortfarande\n- I slutet ... hon inte längre\n\nSå här blir de för ett kapitel där Ada, som lagar klockor, visar sin mamma klockan som begravdes med hennes morfar.\n\n- **I början** tror Ada fortfarande att mamma inte vet.\n- **I slutet** tror hon inte det längre.\n\nOm du inte kan avsluta den andra meningen har ingenting förändrats än. Du kanske har en underbar beskrivning av verkstaden, som kan flytta till ett kapitel där något händer. Eller så finns förändringen där men gömmer sig, för att du har varit artig. Låt mamman säga det.\n\nFörändringen kan vara pytteliten. Någon litar lite mindre på en person. Någon får veta att sista bussen har gått. Någon skrattar för första gången sedan mars.\n\nHar du tre förändringar i ett kapitel har du förmodligen tre kapitel. Det är goda nyheter."
  },
  {
   "heading": "Planera några kapitel framåt, en rad för varje",
   "body": "Du behöver inte känna till hela boken. Det räcker att veta de tre eller fyra närmaste kapitlen för att inte gå i cirklar. Skriv en rad för varje: vad som förändras och vad vi undrar sedan.\n\n1. Pojken lämnar klockan hos Ada. *Hur fick han tag på den?*\n2. Ada visar den för sin mamma, som redan visste att den var borta. *Sedan när?*\n3. Pojken kommer tillbaka, och Ada följer efter honom. *Var bor han?*\n4. Han bor i huset där hennes morfar föddes. *Vilka fler bor där?*\n\nLäs bara frågorna, uppifrån och ner. De ska dra dig med sig. Om två av dem är samma fråga står kanske ett kapitel och stampar.\n\nEn del som skriver skulle avsky den här listan. De vill få veta vad som händer i samma stund som läsaren. Är du en av dem kan du skriva raden efter kapitlet i stället för före. Om tio kapitel är du glad att du har den, för då minns ingen vad som stod i kapitel tre, inte ens den som skrev det."
  },
  {
   "heading": "Börja kapitlet sent",
   "body": "Mellan två kapitel får tiden gå gratis. Du behöver inte visa resan, natten eller frukosten.\n\n**Kapitlet före slutade med:** Ada stoppade klockan i fickan och gick upp för att leta efter sin mamma.\n\n**En långsam början:**\n\n> Trappan var gammal och smal. Ada gick långsamt upp och funderade på vad hon skulle säga. Köksdörren stod öppen. Mamma satt vid bordet och läste tidningen. ”Hej”, sa Ada. ”Hej”, sa mamma.\n\n**En senare början:**\n\n> ”Stoppa undan den”, sa mamma utan att titta upp från tidningen. ”Innan jag måste se den.”\n\nVi hoppade över trappan och fick en fråga på köpet. Hur vet hon det?\n\nProva att stryka det första stycket och sedan det andra. Sluta när något verkligen skulle saknas. Se sedan till att läsaren inom några rader förstår vem som är där, var de är och ungefär när. En detalj för varje räcker gott.\n\nEn långsam början är bra när det är just långsamheten som är poängen. Om din person är rädd för det som finns högst upp i trappan, ge oss vartenda trappsteg."
  },
  {
   "heading": "Hitta stället att klippa",
   "body": "Har ett kapitel blivit för långt kan du ofta göra två av det. Leta efter ögonblicket när en fråga har fått svar och nästa just har dykt upp.\n\nHär är en lång scen i korta rader.\n\n1. Ada lägger klockan på bordet.\n2. Mamma säger åt henne att stoppa undan den.\n3. De grälar.\n4. Mamma säger att graven öppnades i april.\n5. Ada frågar vem som vet.\n6. Mamma ger henne ett brev.\n7. Ada läser det. Det är från pojkens mormor.\n\nVar skulle du sluta? Efter rad 3 har vi bara fått ett gräl. Efter rad 7 är allt berättat och vi kan gå och lägga oss. Efter rad 4 är en fråga besvarad (hon visste) och en mycket större står öppen. Och efter rad 6 finns det ett brev som ingen har läst än.\n\nBåde 4 och 6 är bra. Rad 4 är en chock. När ett kapitel stannar vid en sådan chock kallas det cliffhanger. Rad 6 är tystare och ger oss något att hålla i. Välj den som passar med hur nästa kapitel börjar.\n\nDen andra halvan behöver nu en egen liten form. Den börjar med ett oläst brev, så den har redan en."
  },
  {
   "heading": "Tempo: byt stämning från ett kapitel till nästa",
   "body": "Fem skrämmande kapitel i rad är mindre skrämmande än två. Vi vänjer oss vid allt. Efter ett kapitel med mycket oväsen ger ett stilla kapitel läsaren tid att känna vad som hände, och nästa smäll låter högre.\n\nSätt ett ord vid varje kapitel i din lista och läs dem.\n\n- *jakt, jakt, gräl, jakt* kan bli tröttsamt.\n- *jakt, soppa, gräl, tystnad* har luft i sig.\n\nStilla kapitel behöver också en förändring. I soppkapitlet kan någon märka att en av dem inte äter.\n\nDu kan också byta längd, plats, tid på dygnet eller vem som berättar. Om varje kapitel börjar med att någon vaknar och slutar med att någon somnar, flytta ett av dem till mitt i natten.\n\nInget av det här måste planeras. När du har fem eller sex kapitel kan du se tillbaka på dem och upptäcka mönstret. Du kanske gillar det precis som det är."
  },
  {
   "heading": "Hjälp läsare som har varit borta i en vecka",
   "body": "Den som läser ditt kapitel på fredag har levt en hel vecka sedan det förra. Vad mostern heter är bortglömt.\n\nEn sammanfattning högst upp är ett sätt: *I förra kapitlet upptäckte Ada ...* Det fungerar, och en del läsare gillar det. Du kan också smyga in påminnelsen i scenen, där den gör dubbel nytta.\n\n> Ada vände på klockan. Repan satt kvar bredvid sexan, där hon själv hade gjort den, och det var fortfarande omöjligt.\n\nPå en rad minns vi klockan, att den var hennes morfars och att den inte borde vara här. Vi ser också att hon har kollat flera gånger.\n\nNågra andra saker hjälper.\n\n- Nämn ett namn tidigt och säg vem det är: ”hennes moster Lena”, en gång.\n- Börja med det vi var oroliga för sist.\n- Spara nya personer till kapitlets andra hälft.\n\nNågon annan hittar din berättelse om ett år och läser tolv kapitel på en kväll. Då är korta påminnelser inne i scenen lättare att leva med än en sammanfattning överst i varje kapitel."
  },
  {
   "heading": "Hur ofta ska du publicera ett kapitel?",
   "body": "Välj en takt som du orkar hålla. En berättelse som ges ut i delar kallas följetong, och läsare kommer lättare tillbaka till en när de vet vilken dag de ska komma. En gång i veckan är vanligt. Varannan söndag är lika bra om du kan hålla det, och mycket bättre än varje dag i åtta dagar och sedan ingenting förrän till våren.\n\nFörsök att ha två eller tre kapitel till färdiga innan du publicerar det första. Då märks det inte om du får en förkylning, ett prov eller en dålig vecka. På {{productName}} kan du schemalägga ett kapitel till den dag och tid du väljer, så det kommer ut medan du gör något annat.\n\nBehöver du en paus, säg det. ”Tillbaka den 14:e” är snällare än tystnad, och de flesta läsare väntar på en berättelse de tycker om.\n\nOch du är inte skyldig någon ett kapitel i veckan. Om en takt får dig att bäva för din egen berättelse, sakta ner, eller skriv klart alltihop först och publicera det sedan. Många bra böcker skrevs av människor som inte berättade det för någon förrän de var klara."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "I övningen nedanför delar du en scen i två kapitel. Gör din egen först, om du kan. I den här scenen går Nadia hem till trummisen för att han inte har svarat i telefon, och deras första konsert är på lördag.\n\n**Scenen i rader:** hon ringer på dörren. Hans mamma öppnar och frågar om han är med henne. Nadia ljuger och säger ja. I hans rum är trumpinnarna borta. Under sängen ligger en tågbiljett till fel stad. Hon ringer Jo.\n\n**Klippet:** efter lögnen.\n\n> ”Tack och lov”, sa hans mamma. ”Är han med dig?”\n>\n> ”Ja”, sa Nadia.\n\n**Varför just där?** En fråga är besvarad: han är inte hemma. En större står öppen, och Nadia har själv gjort den värre. Hade vi slutat vid tågbiljetten hade vi haft en ledtråd. Här har vi en ledtråd och ett dåligt samvete.\n\n**Så börjar nästa kapitel:**\n\n> Det luktade apelsin i hans rum. ”Han bad mig hämta hans jacka”, ropade Nadia nerför trappan. Det var det tredje hon hade hittat på under fem minuter, och hon började bli bra på det.\n\nVägen uppför trappan är borta. Ingen kommer att sakna den."
  }
 ],
 "example": {
  "title": "Lysande utsikter",
  "author": "Charles Dickens",
  "text": "Läs kapitel ett till fyra, det tar ungefär fyrtiofem minuter. Stäng boken efter varje kapitel och säg i en mening vad som har förändrats, och i en fråga vad du vill veta. Jämför sedan de sista raderna i kapitel ett och kapitel fyra. Det ena låter Pip springa hem. Det andra fångar honom i dörren.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "En scen, två kapitel",
  "text": "Ta en scen som du har skrivit. Har du ingen, ta två personer som väntar på en tredje.\n\nSkriv vad som händer i fem till åtta korta rader. Markera varje rad som svarar på en fråga och varje rad som öppnar en. Klipp där de två möts.\n\nSkriv sedan de tre sista raderna i det första kapitlet och de tre första i det andra. Hoppa över allt däremellan.\n\nOm du har scenen i ett utkast på {{productName}} kan du göra den andra halvan till ett nytt kapitel och läsa båda med Förhandsvisa.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Hur långt ska ett kapitel vara, och hur skriver man ett?",
  "description": "Hur långt ett kapitel bör vara, med ordantal från fyra klassiker, hur du ger det en förändring, var du klipper och hur du publicerar varje vecka.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik skriver du et kapittel: lengde, form og hvor du klipper
select pg_temp.publish_guide_translation('writing-in-chapters', 'nb', $json${
 "title": "Slik skriver du et kapittel: lengde, form og hvor du klipper",
 "summary": "Kapittellengder fra kjente bøker, én forandring i hvert kapittel og en rytme du klarer å holde.",
 "subtitle": "Hvor langt et kapittel bør være, hvordan fire kjente kapitler er bygd opp, hvor du klipper en scene, og hvordan du publiserer uke for uke.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Et kapittel er en bit av fortellingen der én ting forandrer seg. For en fortelling som leses på nettet, er 1500 til 3000 ord en grei lengde. Det begynner nær forandringen, og det slutter når den har skjedd og et nytt spørsmål står åpent.\n\nKapitler gir også leseren et sted å hvile og en grunn til å komme tilbake. Hvis du publiserer ett om gangen, må hvert kapittel være verdt ventetiden i seg selv, selv om det bare er et lite skritt i en lang fortelling.\n\nNedenfor finner du ekte kapittellengder fra bøker du kjenner, en titt inn i fire kapitler av Charles Dickens og en måte å finne det rette stedet å klippe dine egne på.",
 "steps": [
  {
   "heading": "Hvor langt bør et kapittel være?",
   "body": "Vi telte ordene i fire klassikere, på engelsk. Det første tallet er lengden på et vanlig kapittel, og så kommer det korteste og det lengste.\n\n- [*Skatten på sjørøverøya*](/s/treasure-island-tiquoi): omtrent 2000 ord. Fra 1500 til 2900.\n- [*Trollmannen fra Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): omtrent 1500 ord. Fra 900 til 3700, og så et siste kapittel som er kortere enn dette steget.\n- [*Anne fra Bjørkely*](/s/anne-of-green-gables-agiggc): omtrent 2500 ord. Fra 1200 til 5300.\n- [*Store forventninger*](/s/great-expectations-c617c7): omtrent 2900 ord. Fra 800 til 5700.\n\nTo ting er verdt å legge merke til. Det vanlige kapittelet er kortere enn de fleste tror. Og i hver bok er det lengste kapittelet omtrent dobbelt så langt som det korteste, eller mye mer, fordi forfatteren stoppet da kapittelet var ferdig.\n\nSå velg en lengde du rekker å skrive på den tiden du har, og gjør den til en vane. Leserne venner seg også til den. Hvis kapitlene dine pleier å ta ti minutter, føles et på to minutter som en dør som smeller igjen. Det kan være veldig nyttig, én gang.\n\nI redigeringen på {{productName}} har «Plan for dette kapittelet» en rute for hvor mange ord du sikter mot. Skriv inn det vanlige tallet ditt, så ser du hvor mange ord du har så langt. Ruten er der for å vise deg hvor du er. Er kapittelet ferdig på 1100, så er det ferdig.\n\n**Hvor mange kapitler bør en bok ha?** Like mange som den har forandringer. De fire bøkene ovenfor har 34, 24, 38 og 59."
  },
  {
   "heading": "Se inn i fire kapitler: Store forventninger",
   "body": "Dickens ga ut *Store forventninger* i et ukeblad, så leserne måtte vente sju dager på fortsettelsen. Se hva de fire første kapitlene gjør.\n\n1. **Pip, en liten gutt, møter en rømt fange på en kirkegård.** Mannen sier at han skal hente en fil og litt mat, ellers kommer noe forferdelig til å skje. *Nytt spørsmål: kommer han til å gjøre det?*\n2. **Pip går hjem til søsteren sin, som er skremmende hun også.** Ved daggry stjeler han maten. *Nytt spørsmål: blir han tatt?*\n3. **Han går med den til fangen.** Han ser hvor sulten mannen er, og synes synd på ham. Når Pip går, kan han fortsatt høre filen. *Nytt spørsmål: hvem er denne mannen?*\n4. **Julemiddag.** Gjestene skal til å spise paien som Pip har stjålet. Han løper mot døra, og utenfor står det soldater med håndjern. *Nytt spørsmål: er de til ham?*\n\nHvert kapittel svarer på spørsmålet før og åpner et nytt. Hvert av dem foregår på ett sted, mer eller mindre, og har sin egen stemning. Og i hvert av dem er Pip litt dypere i trøbbel enn før.\n\nDet er én lang fortelling, men kapittel fire kunne du også fortalt som en egen historie over middagen. Det er et godt tegn på et kapittel."
  },
  {
   "heading": "Gi hvert kapittel én forandring",
   "body": "For å se om et kapittel gjør noe, kan du fullføre to setninger om det.\n\n- I begynnelsen ... hun fortsatt\n- På slutten ... hun ikke lenger\n\nSlik blir de for et kapittel der Ada, som reparerer klokker, viser moren sin klokka som ble begravd sammen med bestefaren.\n\n- **I begynnelsen** tror Ada fortsatt at moren ikke vet det.\n- **På slutten** tror hun ikke det lenger.\n\nHvis du ikke klarer å fullføre den andre setningen, har ingenting forandret seg ennå. Kanskje du har en nydelig beskrivelse av verkstedet, som kan flytte til et kapittel der noe skjer. Eller så er forandringen der, men gjemmer seg, fordi du har vært høflig. La moren si det.\n\nForandringen kan være bitte liten. Noen stoler litt mindre på et menneske. Noen får vite at den siste bussen har gått. Noen ler for første gang siden mars.\n\nHar du tre forandringer i ett kapittel, har du sannsynligvis tre kapitler. Det er gode nyheter."
  },
  {
   "heading": "Planlegg noen kapitler fram, én linje til hvert",
   "body": "Du trenger ikke å kjenne hele boka. Det holder å vite de neste tre eller fire kapitlene for å slippe å gå i ring. Skriv én linje til hvert: hva som forandrer seg, og hva vi lurer på etterpå.\n\n1. Gutten leverer klokka til Ada. *Hvordan fikk han tak i den?*\n2. Ada viser den til moren, som allerede visste at den var borte. *Siden når?*\n3. Gutten kommer tilbake, og Ada følger etter ham. *Hvor bor han?*\n4. Han bor i huset der bestefaren hennes ble født. *Hvem andre bor der?*\n\nLes bare spørsmålene, ovenfra og ned. De skal dra deg med seg. Hvis to av dem er det samme spørsmålet, står kanskje ett kapittel stille.\n\nNoen som skriver, ville hatet denne listen. De liker å finne ut hva som skjer, samtidig med leseren. Er du en av dem, kan du skrive linjen etter kapittelet, ikke før. Om ti kapitler er du glad for at du har den, for da husker ingen hva som sto i kapittel tre, ikke engang den som skrev det."
  },
  {
   "heading": "Begynn kapittelet sent",
   "body": "Mellom to kapitler kan tiden gå helt gratis. Du trenger ikke å vise reisen, natten eller frokosten.\n\n**Kapittelet før sluttet med:** Ada la klokka i lomma og gikk opp for å finne moren sin.\n\n**En langsom begynnelse:**\n\n> Trappa var gammel og smal. Ada gikk sakte opp og tenkte på hva hun skulle si. Kjøkkendøra sto åpen. Moren satt ved bordet og leste avisen. «Hei», sa Ada. «Hei», sa moren.\n\n**En senere begynnelse:**\n\n> «Legg den bort», sa moren uten å se opp fra avisen. «Før jeg må se den.»\n\nVi hoppet over trappa og fikk et spørsmål på kjøpet. Hvordan vet hun det?\n\nPrøv å slette det første avsnittet, og så det andre. Stopp når noe virkelig ville mangle. Pass så på at leseren i løpet av noen linjer skjønner hvem som er der, hvor de er, og omtrent når. Én detalj til hver er nok.\n\nEn langsom begynnelse er fin når det er langsomheten som er poenget. Hvis personen din er redd for det som er øverst i trappa, så gi oss hvert eneste trinn."
  },
  {
   "heading": "Finn stedet å klippe",
   "body": "Hvis et kapittel har blitt for langt, kan du ofte lage to. Se etter øyeblikket da ett spørsmål har fått svar og det neste nettopp har dukket opp.\n\nHer er en lang scene i korte linjer.\n\n1. Ada legger klokka på bordet.\n2. Moren ber henne legge den bort.\n3. De krangler.\n4. Moren sier at graven ble åpnet i april.\n5. Ada spør hvem som vet det.\n6. Moren gir henne et brev.\n7. Ada leser det. Det er fra bestemoren til gutten.\n\nHvor ville du stoppet? Etter linje 3 har vi bare fått en krangel. Etter linje 7 er alt fortalt, og vi kan gå og legge oss. Etter linje 4 har ett spørsmål fått svar (hun visste det), og et mye større står åpent. Og etter linje 6 finnes det et brev som ingen har lest ennå.\n\nBåde 4 og 6 er gode. Linje 4 er et sjokk. Når et kapittel stopper på et slikt sjokk, kalles det en cliffhanger. Linje 6 er roligere og gir oss noe å holde i. Velg den som passer til det neste kapittelet begynner med.\n\nDen andre halvdelen trenger nå sin egen lille form. Den begynner med et ulest brev, så den har allerede en."
  },
  {
   "heading": "Tempo: bytt stemning fra ett kapittel til det neste",
   "body": "Fem skremmende kapitler på rad er mindre skremmende enn to. Vi venner oss til alt. Etter et kapittel med mye bråk gir et stille kapittel leseren tid til å kjenne på det som skjedde, og det neste braket høres høyere ut.\n\nSett ett ord ved hvert kapittel i listen din, og les dem.\n\n- *jakt, jakt, krangel, jakt* kan bli slitsomt.\n- *jakt, suppe, krangel, stillhet* har luft i seg.\n\nStille kapitler trenger også en forandring. I suppekapittelet kan noen legge merke til at en av dem ikke spiser.\n\nDu kan også bytte lengde, sted, tid på døgnet eller hvem som forteller. Hvis hvert kapittel begynner med at noen våkner, og slutter med at noen legger seg, så flytt ett av dem til midt på natten.\n\nDu trenger ikke å planlegge noe av dette. Når du har fem eller seks kapitler, kan du se tilbake på dem og finne mønsteret. Kanskje liker du det akkurat som det er."
  },
  {
   "heading": "Hjelp lesere som har vært borte en uke",
   "body": "Den som leser kapittelet ditt på fredag, har levd en hel uke siden det forrige. Navnet på tanten er glemt.\n\nEt sammendrag øverst er én måte: *I forrige kapittel oppdaget Ada ...* Det fungerer, og noen lesere liker det. Du kan også smugle påminnelsen inn i scenen, der den gjør en jobb til.\n\n> Ada snudde klokka. Ripen var der fortsatt, ved siden av sekstallet, der hun selv hadde laget den, og det var fortsatt umulig.\n\nPå én linje husker vi klokka, at den var bestefarens, og at den ikke skulle vært her. Vi ser også at hun har sjekket flere ganger.\n\nNoen andre ting hjelper.\n\n- Bruk et navn tidlig, og si hvem det er: «tanten hennes, Lena», én gang.\n- Begynn med det vi var urolige for sist.\n- Spar nye personer til andre halvdel av kapittelet.\n\nEn annen finner fortellingen din om et år og leser tolv kapitler på én kveld. Da er korte påminnelser inne i scenen lettere å leve med enn et sammendrag på toppen av hvert kapittel."
  },
  {
   "heading": "Hvor ofte bør du publisere et kapittel?",
   "body": "Velg en rytme du klarer å holde. En fortelling som kommer ut i deler, kalles en føljetong, og leserne kommer lettere tilbake til den når de vet hvilken dag de skal komme. En gang i uka er vanlig. Annenhver søndag er like bra hvis du klarer det, og mye bedre enn hver dag i åtte dager og så ingenting før våren.\n\nPrøv å ha to eller tre kapitler til ferdige før du publiserer det første. Da merkes det ikke om du får en forkjølelse, en eksamen eller en dårlig uke. På {{productName}} kan du planlegge et kapittel til den dagen og tiden du velger, så det kommer ut mens du gjør noe annet.\n\nTrenger du en pause, så si fra. «Tilbake den 14.» er snillere enn stillhet, og de fleste lesere venter på en fortelling de liker.\n\nOg du skylder ingen et kapittel i uka. Hvis en rytme får deg til å grue deg til din egen fortelling, så senk farten, eller skriv ferdig alt først og publiser det etterpå. Mange gode bøker ble skrevet av folk som ikke sa det til noen før de var ferdige."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "I øvelsen nedenfor deler du én scene i to kapitler. Gjør din egen først, hvis du kan. I denne scenen går Nadia hjem til trommeslageren fordi han ikke har svart på telefonen, og den første konserten deres er på lørdag.\n\n**Scenen i linjer:** hun ringer på. Moren hans åpner og spør om han er hos henne. Nadia lyver og sier ja. På rommet hans er trommestikkene borte. Under senga ligger en togbillett til feil by. Hun ringer Jo.\n\n**Klippet:** etter løgnen.\n\n> «Gudskjelov», sa moren hans. «Er han hos deg?»\n>\n> «Ja», sa Nadia.\n\n**Hvorfor der?** Ett spørsmål har fått svar: Han er ikke hjemme. Et større står åpent, og Nadia har selv gjort det verre. Hadde vi stoppet ved togbilletten, ville vi hatt et spor. Her har vi et spor og en dårlig samvittighet.\n\n**Slik begynner neste kapittel:**\n\n> Det luktet appelsin på rommet hans. «Han ba meg hente jakka hans», ropte Nadia ned trappa. Det var den tredje tingen hun hadde funnet på i løpet av fem minutter, og hun begynte å bli flink til det.\n\nTuren opp trappa er borte. Ingen kommer til å savne den."
  }
 ],
 "example": {
  "title": "Store forventninger",
  "author": "Charles Dickens",
  "text": "Les kapittel én til fire, det tar omtrent førtifem minutter. Lukk boka etter hvert kapittel, og si i én setning hva som har forandret seg, og i ett spørsmål hva du vil vite. Sammenlign så de siste linjene i kapittel én og kapittel fire. Det ene lar Pip løpe hjem. Det andre fanger ham i døra.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "Én scene, to kapitler",
  "text": "Ta en scene du har skrevet. Har du ingen, så bruk to mennesker som venter på en tredje.\n\nSkriv ned hva som skjer, i fem til åtte korte linjer. Merk hver linje som svarer på et spørsmål, og hver linje som åpner et. Klipp der de to møtes.\n\nSkriv så de tre siste linjene i det første kapittelet og de tre første i det andre. Hopp over det som skjer imellom.\n\nHvis du har scenen i et utkast på {{productName}}, kan du gjøre den andre halvdelen til et nytt kapittel og lese begge med Forhåndsvis.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Hvor langt bør et kapittel være, og hvordan skriver du et?",
  "description": "Hvor langt et kapittel bør være, med ordtall fra fire klassikere, hvordan du gir det en forandring, hvor du klipper og hvordan du publiserer hver uke.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan skriver du et kapitel: længde, form, og hvor du klipper
select pg_temp.publish_guide_translation('writing-in-chapters', 'da', $json${
 "title": "Sådan skriver du et kapitel: længde, form, og hvor du klipper",
 "summary": "Kapitellængder fra kendte bøger, én forandring i hvert kapitel og en rytme, du kan holde.",
 "subtitle": "Hvor langt et kapitel bør være, hvordan fire kendte kapitler er bygget op, hvor du klipper en scene, og hvordan du publicerer uge for uge.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Et kapitel er et stykke af fortællingen, hvor én ting forandrer sig. Til en fortælling, der læses på nettet, er 1.500 til 3.000 ord en passende længde. Det begynder tæt på forandringen, og det slutter, når den er sket, og et nyt spørgsmål står åbent.\n\nKapitler giver også læserne et sted at hvile og en grund til at komme tilbage. Hvis du publicerer ét ad gangen, skal hvert kapitel være ventetiden værd i sig selv, også selv om det kun er et lille skridt i en lang fortælling.\n\nHerunder finder du rigtige kapitellængder fra bøger, du kender, et kig ind i fire kapitler af Charles Dickens og en måde at finde det rette sted at klippe dine egne på.",
 "steps": [
  {
   "heading": "Hvor langt skal et kapitel være?",
   "body": "Vi har talt ordene i fire klassikere, på engelsk. Det første tal er længden på et almindeligt kapitel, og så kommer det korteste og det længste.\n\n- [*Skatteøen*](/s/treasure-island-tiquoi): cirka 2.000 ord. Fra 1.500 til 2.900.\n- [*Troldmanden fra Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): cirka 1.500 ord. Fra 900 til 3.700, og så et sidste kapitel, der er kortere end dette trin.\n- [*Anne fra Grønnebakken*](/s/anne-of-green-gables-agiggc): cirka 2.500 ord. Fra 1.200 til 5.300.\n- [*Store forventninger*](/s/great-expectations-c617c7): cirka 2.900 ord. Fra 800 til 5.700.\n\nTo ting springer i øjnene. Det almindelige kapitel er kortere, end de fleste gætter på. Og i hver bog er det længste kapitel cirka dobbelt så langt som det korteste, eller meget mere, fordi forfatteren holdt op, da kapitlet var færdigt.\n\nSå vælg en længde, du kan nå at skrive på den tid, du har, og gør den til en vane. Læserne vænner sig også til den. Hvis dine kapitler plejer at tage ti minutter, føles et på to minutter som en dør, der smækker. Det kan være meget nyttigt, én gang.\n\nNår du skriver på {{productName}}, har »Plan for dette kapitel« et felt til det antal ord, du går efter. Skriv dit sædvanlige tal, så kan du se, hvor mange ord du har indtil nu. Feltet er der for at vise dig, hvor du er. Er kapitlet færdigt ved 1.100, så er det færdigt.\n\n**Hvor mange kapitler skal en bog have?** Lige så mange, som den har forandringer. De fire bøger ovenfor har 34, 24, 38 og 59."
  },
  {
   "heading": "Kig ind i fire kapitler: Store forventninger",
   "body": "Dickens fik *Store forventninger* trykt i et ugeblad, så læserne måtte vente syv dage på fortsættelsen. Se, hvad de første fire kapitler gør.\n\n1. **Pip, en lille dreng, møder en undsluppen fange på en kirkegård.** Manden siger, at han skal hente en fil og noget mad, ellers sker der noget frygteligt. *Nyt spørgsmål: Gør han det?*\n2. **Pip går hjem til sin søster, som også er skræmmende.** Ved daggry stjæler han maden. *Nyt spørgsmål: Bliver han opdaget?*\n3. **Han går hen til fangen med den.** Han ser, hvor sulten manden er, og får ondt af ham. Da Pip går, kan han stadig høre filen. *Nyt spørgsmål: Hvem er den mand?*\n4. **Julemiddag.** Gæsterne skal til at spise den pie, Pip har stjålet. Han løber hen mod døren, og udenfor står der soldater med håndjern. *Nyt spørgsmål: Er de til ham?*\n\nHvert kapitel svarer på det forrige spørgsmål og åbner et nyt. Hvert af dem foregår nogenlunde på ét sted og har sin egen stemning. Og i hvert af dem er Pip lidt dybere i knibe, end han var før.\n\nDet er én lang fortælling, men kapitel fire kunne du også fortælle som en historie for sig ved middagsbordet. Det er et godt tegn på et kapitel."
  },
  {
   "heading": "Giv hvert kapitel én forandring",
   "body": "Når du vil se, om et kapitel gør noget, kan du gøre to sætninger om det færdige.\n\n- I begyndelsen ... hun stadig\n- Til sidst ... hun ikke længere\n\nSådan bliver de for et kapitel, hvor Ada, der reparerer ure, viser sin mor det ur, der blev begravet hos hendes morfar.\n\n- **I begyndelsen** tror Ada stadig, at hendes mor ikke ved det.\n- **Til sidst** gør hun det ikke længere.\n\nHvis du ikke kan gøre den anden sætning færdig, har intet forandret sig endnu. Måske har du en dejlig beskrivelse af værkstedet, som kan flytte til et kapitel, hvor der sker noget. Eller også er forandringen der, men gemmer sig, fordi du har været høflig. Lad hendes mor sige det.\n\nForandringen kan være bitte lille. Nogen stoler lidt mindre på et menneske. Nogen finder ud af, at den sidste bus er kørt. Nogen griner for første gang siden marts.\n\nHar du tre forandringer i ét kapitel, har du nok tre kapitler. Det er gode nyheder."
  },
  {
   "heading": "Planlæg nogle få kapitler frem, én linje til hvert",
   "body": "Du behøver ikke at kende hele bogen. Det er nok at kende de næste tre eller fire kapitler, så du ikke går i ring. Skriv én linje til hvert: hvad der forandrer sig, og hvad vi så spørger om.\n\n1. Drengen afleverer uret hos Ada. *Hvordan har han fået fat i det?*\n2. Ada viser det til sin mor, som allerede vidste, at det var væk. *Siden hvornår?*\n3. Drengen kommer tilbage, og Ada følger efter ham. *Hvor bor han?*\n4. Han bor i det hus, hvor hendes morfar blev født. *Hvem bor der ellers?*\n\nLæs kun spørgsmålene, oppefra og ned. De skal trække dig med. Hvis to af dem er det samme spørgsmål, står et kapitel måske stille.\n\nNogle, der skriver, ville hade den her liste. De vil helst finde ud af, hvad der sker, samtidig med læseren. Er du en af dem, så skriv linjen efter kapitlet i stedet for før. Om ti kapitler er du glad for, at du har den, for da kan ingen huske, hvad der stod i kapitel tre, heller ikke den, der skrev det."
  },
  {
   "heading": "Begynd kapitlet sent",
   "body": "Mellem to kapitler kan tiden gå helt gratis. Du behøver ikke at vise rejsen, natten eller morgenmaden.\n\n**Kapitlet før sluttede med:** Ada stak uret i lommen og gik op for at finde sin mor.\n\n**En langsom begyndelse:**\n\n> Trappen var gammel og smal. Ada gik langsomt op og tænkte på, hvad hun skulle sige. Køkkendøren stod åben. Hendes mor sad ved bordet og læste avis. »Hej,« sagde Ada. »Hej,« sagde hendes mor.\n\n**En senere begyndelse:**\n\n> »Læg det væk,« sagde hendes mor uden at se op fra avisen. »Inden jeg bliver nødt til at se det.«\n\nVi sprang trappen over og fik et spørgsmål oven i købet. Hvor ved hun det fra?\n\nPrøv at slette det første afsnit og så det andet. Hold op, når der virkelig ville mangle noget. Sørg så for, at læseren i løbet af nogle få linjer kan se, hvem der er der, hvor de er, og cirka hvornår. Én detalje til hver er rigeligt.\n\nEn langsom begyndelse er fin, når det netop er langsomheden, det handler om. Hvis din person er bange for det, der er øverst på trappen, så giv os hvert eneste trin."
  },
  {
   "heading": "Find stedet at klippe",
   "body": "Hvis et kapitel er blevet for langt, kan du tit lave to ud af det. Led efter det øjeblik, hvor ét spørgsmål har fået svar, og det næste lige er dukket op.\n\nHer er en lang scene i korte linjer.\n\n1. Ada lægger uret på bordet.\n2. Hendes mor beder hende lægge det væk.\n3. De skændes.\n4. Hendes mor siger, at graven blev åbnet i april.\n5. Ada spørger, hvem der ved det.\n6. Hendes mor giver hende et brev.\n7. Ada læser det. Det er fra drengens mormor.\n\nHvor ville du holde op? Efter linje 3 har vi kun fået et skænderi. Efter linje 7 er alt fortalt, og vi kan gå i seng. Efter linje 4 har ét spørgsmål fået svar (hun vidste det), og et meget større står åbent. Og efter linje 6 er der et brev, som ingen har læst endnu.\n\nBåde 4 og 6 er gode. Linje 4 er et chok. Når et kapitel standser ved sådan et chok, kalder man det en cliffhanger. Linje 6 er mere stille og giver os noget at holde i. Vælg den, der passer til det, næste kapitel begynder med.\n\nDen anden halvdel har nu brug for sin egen lille form. Den begynder med et ulæst brev, så den har allerede en."
  },
  {
   "heading": "Tempo: skift stemning fra det ene kapitel til det næste",
   "body": "Fem uhyggelige kapitler i træk er mindre uhyggelige end to. Vi vænner os til alt. Efter et kapitel med meget larm giver et stille kapitel læseren tid til at mærke, hvad der skete, og det næste brag lyder højere.\n\nSæt ét ord ud for hvert kapitel på din liste, og læs dem.\n\n- *jagt, jagt, skænderi, jagt* kan være trættende.\n- *jagt, suppe, skænderi, stilhed* har luft i sig.\n\nStille kapitler har også brug for en forandring. I suppekapitlet kan nogen lægge mærke til, at en af dem ikke spiser.\n\nDu kan også ændre længden, stedet, tiden på dagen, eller hvem der fortæller. Hvis hvert kapitel begynder med, at nogen vågner, og slutter med, at nogen går i seng, så flyt et af dem til midt om natten.\n\nDu behøver ikke at planlægge noget af det her. Når du har fem eller seks kapitler, kan du se tilbage på dem og finde mønsteret. Måske kan du lide det, præcis som det er."
  },
  {
   "heading": "Hjælp læsere, der har været væk i en uge",
   "body": "Den, der læser dit kapitel om fredagen, har levet en hel uge siden det sidste. Mosterens navn er glemt.\n\nEt resumé øverst er én måde: *I sidste kapitel opdagede Ada ...* Det virker, og nogle læsere kan godt lide det. Du kan også smugle påmindelsen ind i scenen, hvor den gør gavn to gange.\n\n> Ada vendte uret. Ridsen sad der stadig, ved siden af sekstallet, hvor hun selv havde lavet den, og det var stadig umuligt.\n\nPå én linje husker vi uret, at det var hendes morfars, og at det ikke burde være her. Vi ser også, at hun har tjekket flere gange.\n\nEt par andre ting hjælper.\n\n- Brug et navn tidligt, og sig, hvem det er: »hendes moster Lena«, én gang.\n- Begynd med det, vi var bekymrede for sidst.\n- Gem nye personer til den anden halvdel af kapitlet.\n\nEn anden finder din fortælling om et år og læser tolv kapitler på én aften. Så er korte påmindelser inde i scenen nemmere at leve med end et resumé øverst i hvert kapitel."
  },
  {
   "heading": "Hvor tit skal du publicere et kapitel?",
   "body": "Vælg en rytme, du kan holde. En fortælling, der kommer i dele, kaldes en føljeton, og læserne kommer lettere tilbage til den, når de ved, hvilken dag de skal komme. En gang om ugen er almindeligt. Hver anden søndag er lige så godt, hvis du kan holde det, og meget bedre end hver dag i otte dage og så ingenting før foråret.\n\nPrøv at have yderligere to eller tre kapitler færdige, før du publicerer det første. Så kan man ikke mærke det, hvis du bliver forkølet, har en eksamen eller en dårlig uge. På {{productName}} kan du planlægge et kapitel til den dag og det tidspunkt, du vælger, så det kommer ud, mens du laver noget andet.\n\nHar du brug for en pause, så sig det. »Tilbage den 14.« er venligere end tavshed, og de fleste læsere venter på en fortælling, de kan lide.\n\nOg du skylder ingen et kapitel om ugen. Hvis en rytme får dig til at frygte din egen fortælling, så sæt farten ned, eller skriv det hele færdigt først, og publicer det bagefter. Mange gode bøger er skrevet af folk, der ikke sagde det til nogen, før de var færdige."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "I øvelsen herunder deler du én scene i to kapitler. Lav din egen først, hvis du kan. I denne scene går Nadia hjem til trommeslageren, fordi han ikke har taget telefonen, og deres første koncert er på lørdag.\n\n**Scenen i linjer:** Hun ringer på. Hans mor åbner og spørger, om han er hos hende. Nadia lyver og siger ja. På hans værelse er trommestikkerne væk. Under sengen ligger en togbillet til den forkerte by. Hun ringer til Jo.\n\n**Klippet:** efter løgnen.\n\n> »Gudskelov,« sagde hans mor. »Er han hos dig?«\n>\n> »Ja,« sagde Nadia.\n\n**Hvorfor der?** Ét spørgsmål har fået svar: Han er ikke hjemme. Et større står åbent, og Nadia har selv gjort det værre. Hvis vi var stoppet ved togbilletten, havde vi haft et spor. Her har vi et spor og en dårlig samvittighed.\n\n**Sådan begynder næste kapitel:**\n\n> Hans værelse duftede af appelsin. »Han bad mig hente hans jakke,« råbte Nadia ned ad trappen. Det var den tredje ting, hun havde fundet på i løbet af fem minutter, og hun var ved at blive god til det.\n\nTuren op ad trappen er væk. Ingen kommer til at savne den."
  }
 ],
 "example": {
  "title": "Store forventninger",
  "author": "Charles Dickens",
  "text": "Læs kapitel et til fire, det tager cirka femogfyrre minutter. Luk bogen efter hvert kapitel, og sig i én sætning, hvad der har forandret sig, og i ét spørgsmål, hvad du gerne vil vide. Sammenlign så de sidste linjer i kapitel et og kapitel fire. Det ene lader Pip løbe hjem. Det andet fanger ham i døren.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "Én scene, to kapitler",
  "text": "Tag en scene, du har skrevet. Har du ikke en, så brug to mennesker, der venter på en tredje.\n\nSkriv ned, hvad der sker, i fem til otte korte linjer. Sæt mærke ved hver linje, der svarer på et spørgsmål, og hver linje, der åbner et. Klip, hvor de to mødes.\n\nSkriv så de sidste tre linjer i det første kapitel og de første tre i det andet. Spring over det, der sker imellem.\n\nHvis du har scenen i en kladde på {{productName}}, så gør den anden halvdel til et nyt kapitel, og læs dem begge i »Se resultatet«.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Hvor langt skal et kapitel være, og hvordan skriver man et?",
  "description": "Hvor langt et kapitel bør være, med ordtal fra fire klassikere, hvordan du giver det en forandring, hvor du klipper, og hvordan du publicerer hver uge.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Ein Kapitel schreiben: Länge, Form und wo du schneidest
select pg_temp.publish_guide_translation('writing-in-chapters', 'de', $json${
 "title": "Ein Kapitel schreiben: Länge, Form und wo du schneidest",
 "summary": "Kapitellängen aus berühmten Büchern, eine Veränderung pro Kapitel und ein Rhythmus, den du durchhältst.",
 "subtitle": "Wie lang ein Kapitel sein sollte, wie vier berühmte Kapitel gebaut sind, wo du eine Szene schneidest und wie du Woche für Woche veröffentlichst.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Ein Kapitel ist ein Stück Geschichte, in dem sich eine Sache verändert. Für eine Geschichte, die online gelesen wird, sind 1.500 bis 3.000 Wörter eine angenehme Länge. Es beginnt kurz vor der Veränderung, und es endet, wenn sie passiert ist und eine neue Frage offensteht.\n\nKapitel geben den Lesern auch einen Platz zum Ausruhen und einen Grund wiederzukommen. Wenn du eins nach dem anderen veröffentlichst, muss sich das Warten auf jedes einzelne lohnen, auch wenn es nur ein kleiner Schritt in einer langen Geschichte ist.\n\nWeiter unten findest du echte Kapitellängen aus Büchern, die du kennst, einen Blick in vier Kapitel von Charles Dickens und einen Weg, die richtige Stelle für deinen eigenen Schnitt zu finden.",
 "steps": [
  {
   "heading": "Wie lang sollte ein Kapitel sein?",
   "body": "Wir haben die Wörter in vier Klassikern gezählt, auf Englisch. Die erste Zahl ist die Länge eines typischen Kapitels, dann kommen das kürzeste und das längste.\n\n- [*Die Schatzinsel*](/s/treasure-island-tiquoi): etwa 2.000 Wörter. Von 1.500 bis 2.900.\n- [*Der Zauberer von Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): etwa 1.500 Wörter. Von 900 bis 3.700, und dann ein letztes Kapitel, das kürzer ist als dieser Schritt.\n- [*Anne auf Green Gables*](/s/anne-of-green-gables-agiggc): etwa 2.500 Wörter. Von 1.200 bis 5.300.\n- [*Große Erwartungen*](/s/great-expectations-c617c7): etwa 2.900 Wörter. Von 800 bis 5.700.\n\nZwei Dinge fallen auf. Das typische Kapitel ist kürzer, als die meisten denken. Und in jedem Buch ist das längste Kapitel etwa doppelt so lang wie das kürzeste oder noch viel länger, weil Schluss war, sobald das Kapitel fertig war.\n\nSuch dir also eine Länge aus, die du in deiner Zeit schaffst, und mach sie zur Gewohnheit. Auch die Leser gewöhnen sich daran. Wenn deine Kapitel sonst zehn Minuten dauern, wirkt eins von zwei Minuten wie eine zugeknallte Tür. Das kann sehr nützlich sein, einmal.\n\nIm Editor auf {{productName}} gibt es unter „Plan für dieses Kapitel“ ein Feld für die Wörter, die du dir vornimmst. Trag deine übliche Zahl ein, dann siehst du, wie viele du schon hast. Das Feld soll dir zeigen, wo du stehst. Wenn das Kapitel bei 1.100 fertig ist, ist es fertig.\n\n**Wie viele Kapitel sollte ein Buch haben?** So viele, wie es Veränderungen hat. Die vier Bücher oben haben 34, 24, 38 und 59."
  },
  {
   "heading": "Ein Blick in vier Kapitel: Große Erwartungen",
   "body": "Dickens veröffentlichte *Große Erwartungen* in einer Wochenzeitschrift, also mussten die Leser sieben Tage warten, bis es weiterging. Schau dir an, was die ersten vier Kapitel tun.\n\n1. **Pip, ein kleiner Junge, trifft auf einem Friedhof einen entflohenen Sträfling.** Der Mann verlangt eine Feile und etwas zu essen, sonst passiert etwas Schreckliches. *Neue Frage: Macht er es?*\n2. **Pip geht nach Hause zu seiner Schwester, vor der man auch Angst haben kann.** Im Morgengrauen stiehlt er das Essen. *Neue Frage: Wird er erwischt?*\n3. **Er bringt es dem Sträfling.** Er sieht, wie hungrig der Mann ist, und hat Mitleid mit ihm. Als Pip geht, hört er die Feile noch immer. *Neue Frage: Wer ist dieser Mann?*\n4. **Weihnachtsessen.** Die Gäste wollen gerade die Pastete essen, die Pip gestohlen hat. Er rennt zur Tür, und draußen stehen Soldaten mit Handschellen. *Neue Frage: Sind die für ihn?*\n\nJedes Kapitel beantwortet die Frage davor und öffnet eine neue. Jedes spielt mehr oder weniger an einem Ort und hat seine eigene Stimmung. Und in jedem steckt Pip ein bisschen tiefer in Schwierigkeiten als vorher.\n\nEs ist eine einzige lange Geschichte, aber Kapitel vier könntest du beim Abendessen auch als eigene Geschichte erzählen. Bei einem Kapitel ist das ein gutes Zeichen."
  },
  {
   "heading": "Gib jedem Kapitel eine Veränderung",
   "body": "Um zu sehen, ob ein Kapitel etwas tut, vervollständige zwei Sätze darüber.\n\n- Am Anfang ... sie noch\n- Am Ende ... sie nicht mehr\n\nSo klingen sie bei einem Kapitel, in dem Ada, die Uhren repariert, ihrer Mutter die Uhr zeigt, die mit ihrem Großvater begraben wurde.\n\n- **Am Anfang** glaubt Ada noch, dass ihre Mutter nichts weiß.\n- **Am Ende** glaubt sie das nicht mehr.\n\nWenn du den zweiten Satz nicht vervollständigen kannst, hat sich noch nichts verändert. Vielleicht hast du eine wunderschöne Beschreibung der Werkstatt, die in ein Kapitel umziehen könnte, in dem etwas passiert. Oder die Veränderung ist da und versteckt sich, weil du höflich warst. Lass die Mutter es aussprechen.\n\nDie Veränderung darf winzig sein. Jemand vertraut einem Menschen ein bisschen weniger. Jemand erfährt, dass der letzte Bus weg ist. Jemand lacht zum ersten Mal seit März.\n\nWenn du drei Veränderungen in einem Kapitel hast, hast du wahrscheinlich drei Kapitel. Das ist eine gute Nachricht."
  },
  {
   "heading": "Plane ein paar Kapitel voraus, eine Zeile pro Kapitel",
   "body": "Du musst nicht das ganze Buch kennen. Es reicht, die nächsten drei oder vier Kapitel zu kennen, damit du nicht im Kreis läufst. Schreib für jedes eine Zeile: was sich verändert und was wir uns danach fragen.\n\n1. Der Junge lässt die Uhr bei Ada. *Woher hat er sie?*\n2. Ada zeigt sie ihrer Mutter, die schon wusste, dass sie weg war. *Seit wann?*\n3. Der Junge kommt wieder, und Ada geht ihm nach. *Wo wohnt er?*\n4. Er wohnt in dem Haus, in dem ihr Großvater geboren wurde. *Wer wohnt noch dort?*\n\nLies nur die Fragen, von oben nach unten. Sie sollten dich mitziehen. Wenn zwei davon dieselbe Frage sind, tritt ein Kapitel vielleicht auf der Stelle.\n\nManche, die schreiben, würden diese Liste hassen. Sie wollen im selben Moment wie die Leser erfahren, was passiert. Wenn du dazugehörst, schreib die Zeile nach dem Kapitel und nicht davor. In zehn Kapiteln bist du froh, dass du sie hast, denn dann weiß niemand mehr, was in Kapitel drei stand, nicht einmal der Mensch, der es geschrieben hat."
  },
  {
   "heading": "Fang das Kapitel spät an",
   "body": "Zwischen zwei Kapiteln darf Zeit vergehen, und es kostet dich nichts. Du musst die Reise, die Nacht oder das Frühstück nicht zeigen.\n\n**Das Kapitel davor endete so:** Ada steckte die Uhr in die Tasche und ging nach oben, um ihre Mutter zu suchen.\n\n**Ein langsamer Anfang:**\n\n> Die Treppe war alt und schmal. Ada ging langsam hinauf und überlegte, was sie sagen sollte. Die Küchentür stand offen. Ihre Mutter saß am Tisch und las Zeitung. „Hallo“, sagte Ada. „Hallo“, sagte ihre Mutter.\n\n**Ein späterer Anfang:**\n\n> „Steck sie weg“, sagte ihre Mutter, ohne von der Zeitung aufzusehen. „Bevor ich sie sehen muss.“\n\nWir haben die Treppe übersprungen und eine Frage geschenkt bekommen. Woher weiß sie es?\n\nLösch probeweise deinen ersten Absatz, dann den zweiten. Hör auf, wenn wirklich etwas fehlen würde. Achte dann darauf, dass man nach wenigen Zeilen weiß, wer da ist, wo wir sind und ungefähr wann. Je ein Detail reicht völlig.\n\nEin langsamer Anfang ist gut, wenn es gerade auf die Langsamkeit ankommt. Wenn deine Figur Angst vor dem hat, was oben an der Treppe ist, dann gib uns jede einzelne Stufe."
  },
  {
   "heading": "Finde die Stelle für den Schnitt",
   "body": "Wenn ein Kapitel zu lang geworden ist, kannst du oft zwei daraus machen. Such den Moment, in dem eine Frage beantwortet ist und die nächste gerade aufgetaucht ist.\n\nHier ist eine lange Szene in kurzen Zeilen.\n\n1. Ada legt die Uhr auf den Tisch.\n2. Ihre Mutter sagt, sie soll sie wegstecken.\n3. Sie streiten.\n4. Ihre Mutter sagt, dass das Grab im April geöffnet wurde.\n5. Ada fragt, wer davon weiß.\n6. Ihre Mutter gibt ihr einen Brief.\n7. Ada liest ihn. Er ist von der Großmutter des Jungen.\n\nWo würdest du aufhören? Nach Zeile 3 hatten wir nur einen Streit. Nach Zeile 7 ist alles erzählt, und wir könnten ins Bett gehen. Nach Zeile 4 ist eine Frage beantwortet (sie wusste es), und eine viel größere steht offen. Und nach Zeile 6 gibt es einen Brief, den noch niemand gelesen hat.\n\nSowohl 4 als auch 6 sind gut. Zeile 4 ist ein Schock. Wenn ein Kapitel bei so einem Schock abbricht, nennt man das einen Cliffhanger. Zeile 6 ist leiser und gibt uns etwas in die Hand. Nimm die Zeile, die zum Anfang des nächsten Kapitels passt.\n\nDie zweite Hälfte braucht jetzt ihre eigene kleine Form. Sie beginnt mit einem ungelesenen Brief, also hat sie schon eine."
  },
  {
   "heading": "Tempo: Wechsle die Stimmung von Kapitel zu Kapitel",
   "body": "Fünf gruselige Kapitel hintereinander sind weniger gruselig als zwei. Wir gewöhnen uns an alles. Nach einem Kapitel mit viel Lärm gibt ein ruhiges den Lesern Zeit zu spüren, was passiert ist, und der nächste Knall ist lauter.\n\nSchreib neben jedes Kapitel in deiner Liste ein Wort und lies die Wörter.\n\n- *Jagd, Jagd, Streit, Jagd* kann ermüden.\n- *Jagd, Suppe, Streit, Stille* hat Luft.\n\nAuch ruhige Kapitel brauchen eine Veränderung. Im Suppenkapitel könnte jemand merken, dass einer von ihnen nichts isst.\n\nDu kannst auch die Länge ändern, den Ort, die Tageszeit oder wer uns die Geschichte erzählt. Wenn jedes Kapitel mit dem Aufwachen beginnt und mit dem Einschlafen endet, verleg eins davon mitten in die Nacht.\n\nNichts davon musst du planen. Wenn du fünf oder sechs Kapitel hast, schau zurück und sieh dir das Muster an. Vielleicht gefällt es dir genau so, wie es ist."
  },
  {
   "heading": "Hilf Lesern, die eine Woche weg waren",
   "body": "Wer dein Kapitel am Freitag liest, hat seit dem letzten eine ganze Woche erlebt. Der Name der Tante ist vergessen.\n\nEine Zusammenfassung am Anfang ist ein Weg: *Im letzten Kapitel entdeckte Ada ...* Das funktioniert, und manche Leser mögen es. Du kannst die Erinnerung auch in die Szene schmuggeln, wo sie noch eine zweite Aufgabe hat.\n\n> Ada drehte die Uhr um. Der Kratzer war immer noch neben der Sechs, wo sie ihn selbst gemacht hatte, und das war immer noch unmöglich.\n\nIn einem Satz fällt uns die Uhr wieder ein, dass sie dem Großvater gehörte und dass sie nicht hier sein sollte. Wir sehen auch, dass Ada immer wieder nachgesehen hat.\n\nEin paar andere Dinge helfen.\n\n- Nenn einen Namen früh und sag dazu, wer das ist: „ihre Tante Lena“, einmal.\n- Fang mit dem an, worum wir uns beim letzten Mal Sorgen gemacht haben.\n- Heb dir neue Figuren für die zweite Hälfte des Kapitels auf.\n\nJemand anderes findet deine Geschichte in einem Jahr und liest zwölf Kapitel an einem Abend. Dann sind kurze Erinnerungen in der Szene angenehmer als eine Zusammenfassung über jedem Kapitel."
  },
  {
   "heading": "Wie oft solltest du ein Kapitel veröffentlichen?",
   "body": "Such dir einen Rhythmus, den du durchhältst. Eine Geschichte, die in Teilen erscheint, heißt Fortsetzungsgeschichte, und die Leser kommen leichter zu ihr zurück, wenn sie wissen, an welchem Tag. Einmal pro Woche ist üblich. Jeder zweite Sonntag ist genauso gut, wenn du das schaffst, und viel besser als acht Tage lang täglich und dann bis zum Frühling nichts.\n\nVersuch, zwei oder drei weitere Kapitel fertig zu haben, bevor du das erste veröffentlichst. Dann merkt niemand etwas von einer Erkältung, einer Prüfung oder einer schlechten Woche. Auf {{productName}} kannst du ein Kapitel für einen Tag und eine Uhrzeit planen, die du aussuchst, und es erscheint, während du etwas anderes machst.\n\nWenn du eine Pause brauchst, sag es. „Am 14. geht es weiter“ ist netter als Schweigen, und die meisten Leser warten auf eine Geschichte, die sie mögen.\n\nUnd du schuldest niemandem ein Kapitel pro Woche. Wenn dir ein Rhythmus Angst vor deiner eigenen Geschichte macht, werd langsamer, oder schreib erst alles fertig und veröffentliche es danach. Viele gute Bücher sind von Leuten, die bis zum Schluss niemandem davon erzählt haben."
  },
  {
   "heading": "Eine mögliche Lösung der Übung",
   "body": "In der Übung unten teilst du eine Szene in zwei Kapitel. Mach zuerst deine eigene, wenn du kannst. In dieser Szene geht Nadia zum Schlagzeuger nach Hause, weil er nicht ans Telefon geht, und am Samstag ist ihr erstes Konzert.\n\n**Die Szene in Zeilen:** Sie klingelt. Seine Mutter macht auf und fragt, ob er bei ihr ist. Nadia lügt und sagt Ja. In seinem Zimmer sind die Drumsticks weg. Unter dem Bett liegt eine Fahrkarte in die falsche Stadt. Sie ruft Jo an.\n\n**Der Schnitt:** nach der Lüge.\n\n> „Gott sei Dank“, sagte seine Mutter. „Ist er bei dir?“\n>\n> „Ja“, sagte Nadia.\n\n**Warum dort?** Eine Frage ist beantwortet: Er ist nicht zu Hause. Eine größere steht offen, und Nadia hat es selbst schlimmer gemacht. Hätten wir bei der Fahrkarte aufgehört, hätten wir einen Hinweis. Hier haben wir einen Hinweis und ein schlechtes Gewissen.\n\n**So beginnt das nächste Kapitel:**\n\n> In seinem Zimmer roch es nach Orangen. „Ich soll seine Jacke holen“, rief Nadia die Treppe hinunter. Es war schon das Dritte, was sie in fünf Minuten erfunden hatte, und sie wurde immer besser darin.\n\nDie Treppe kommt nicht mehr vor. Niemand wird sie vermissen."
  }
 ],
 "example": {
  "title": "Große Erwartungen",
  "author": "Charles Dickens",
  "text": "Lies Kapitel eins bis vier, das dauert etwa fünfundvierzig Minuten. Klapp das Buch nach jedem Kapitel zu und sag in einem Satz, was sich verändert hat, und in einer Frage, was du wissen willst. Vergleich dann die letzten Zeilen von Kapitel eins und Kapitel vier. Das eine lässt Pip nach Hause rennen. Das andere erwischt ihn an der Tür.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "Eine Szene, zwei Kapitel",
  "text": "Nimm eine Szene, die du geschrieben hast. Wenn du keine hast, nimm zwei Menschen, die auf einen dritten warten.\n\nSchreib in fünf bis acht kurzen Zeilen auf, was passiert. Markier jede Zeile, die eine Frage beantwortet, und jede, die eine öffnet. Schneide dort, wo sich die beiden treffen.\n\nSchreib dann die letzten drei Zeilen des ersten Kapitels und die ersten drei des zweiten. Überspring, was dazwischen passiert.\n\nWenn du die Szene in einem Entwurf auf {{productName}} hast, mach aus der zweiten Hälfte ein neues Kapitel und lies beide in der Vorschau.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Wie lang sollte ein Kapitel sein, und wie schreibt man eins?",
  "description": "Wie lang ein Kapitel sein sollte, mit Zahlen aus vier Klassikern, wie du ihm eine Veränderung gibst, wo du schneidest und wie du jede Woche veröffentlichst.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Écrire un chapitre : longueur, forme et où couper
select pg_temp.publish_guide_translation('writing-in-chapters', 'fr', $json${
 "title": "Écrire un chapitre : longueur, forme et où couper",
 "summary": "Des longueurs de chapitres tirées de livres célèbres, un changement par chapitre et un rythme que tu peux tenir.",
 "subtitle": "Quelle longueur donner à un chapitre, comment sont construits quatre chapitres célèbres, où couper une scène et comment publier semaine après semaine.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Un chapitre est un morceau d’histoire où une chose change. Pour une histoire qu’on lit en ligne, 1 500 à 3 000 mots est une longueur confortable. Il commence près du changement, et il finit quand le changement a eu lieu et qu’une nouvelle question est ouverte.\n\nLes chapitres offrent aussi aux lecteurs un endroit où se reposer, et une raison de revenir. Si tu les publies un par un, chacun doit valoir l’attente à lui seul, même si ce n’est qu’un petit pas dans une longue histoire.\n\nPlus bas, tu trouveras de vraies longueurs de chapitres tirées de livres que tu connais, un coup d’œil dans quatre chapitres de Charles Dickens et une façon de trouver le bon endroit où couper les tiens.",
 "steps": [
  {
   "heading": "Quelle longueur pour un chapitre ?",
   "body": "On a compté les mots de quatre classiques, en anglais. Le premier chiffre est la longueur d’un chapitre ordinaire, puis viennent le plus court et le plus long.\n\n- [*L’Île au trésor*](/s/treasure-island-tiquoi) : environ 2 000 mots. De 1 500 à 2 900.\n- [*Le Magicien d’Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) : environ 1 500 mots. De 900 à 3 700, puis un dernier chapitre plus court que cette étape.\n- [*Anne… la maison aux pignons verts*](/s/anne-of-green-gables-agiggc) : environ 2 500 mots. De 1 200 à 5 300.\n- [*Les Grandes Espérances*](/s/great-expectations-c617c7) : environ 2 900 mots. De 800 à 5 700.\n\nDeux choses sautent aux yeux. Le chapitre ordinaire est plus court qu’on ne l’imagine. Et dans chaque livre, le chapitre le plus long fait environ deux fois le plus court, ou beaucoup plus, parce que l’auteur s’est arrêté quand le chapitre était fini.\n\nChoisis donc une longueur que tu peux écrire dans le temps que tu as, et fais-en une habitude. Les lecteurs s’y habituent aussi. Si tes chapitres se lisent d’ordinaire en dix minutes, un chapitre de deux minutes fera l’effet d’une porte qui claque. Ça peut être très utile, une fois.\n\nDans l’éditeur de {{productName}}, « Plan de ce chapitre » a une case pour le nombre de mots que tu vises. Mets ton chiffre habituel, et tu verras où tu en es. Elle est là pour te situer, rien de plus. Si le chapitre est fini à 1 100, il est fini.\n\n**Combien de chapitres dans un livre ?** Autant qu’il a de changements. Les quatre livres ci-dessus en ont 34, 24, 38 et 59."
  },
  {
   "heading": "Un regard dans quatre chapitres : Les Grandes Espérances",
   "body": "Dickens a publié *Les Grandes Espérances* dans un magazine hebdomadaire : les lecteurs devaient donc attendre sept jours avant la suite. Regarde ce que font les quatre premiers chapitres.\n\n1. **Pip, un petit garçon, tombe sur un prisonnier évadé dans un cimetière.** L’homme lui ordonne d’apporter une lime et de quoi manger, sinon il arrivera quelque chose de terrible. *Nouvelle question : va-t-il le faire ?*\n2. **Pip rentre chez sa sœur, qui fait peur elle aussi.** À l’aube, il vole la nourriture. *Nouvelle question : va-t-il se faire prendre ?*\n3. **Il l’apporte au prisonnier.** Il voit à quel point l’homme a faim et il a pitié de lui. En s’éloignant, Pip entend encore la lime. *Nouvelle question : qui est cet homme ?*\n4. **Le repas de Noël.** Les invités vont manger la tourte que Pip a volée. Il court vers la porte, et dehors il y a des soldats, des menottes à la main. *Nouvelle question : sont-elles pour lui ?*\n\nChaque chapitre répond à la question d’avant et en ouvre une nouvelle. Chacun se passe à peu près dans un seul endroit et a son atmosphère. Et dans chacun, Pip a un peu plus d’ennuis qu’avant.\n\nC’est une seule longue histoire, et tu pourrais aussi raconter le chapitre quatre à table, sans le reste. Pour un chapitre, c’est bon signe."
  },
  {
   "heading": "Donne un changement à chaque chapitre",
   "body": "Pour voir si un chapitre fait quelque chose, termine deux phrases à son sujet.\n\n- Au début, elle... encore\n- À la fin, elle ne... plus\n\nLes voici pour un chapitre où Ada, qui répare des montres, montre à sa mère la montre enterrée avec son grand-père.\n\n- **Au début,** Ada croit encore que sa mère ne sait pas.\n- **À la fin,** elle ne le croit plus.\n\nSi tu n’arrives pas à terminer la seconde phrase, rien n’a encore changé. Tu as peut-être une belle description de l’atelier, qui pourrait déménager dans un chapitre où il se passe quelque chose. Ou bien le changement est là, mais il se cache, parce que tu as voulu ménager tout le monde. Laisse sa mère dire ce qu’elle a à dire.\n\nLe changement peut être minuscule. Quelqu’un fait un peu moins confiance à une personne. Quelqu’un apprend que le dernier bus est parti. Quelqu’un rit pour la première fois depuis mars.\n\nSi tu as trois changements dans un chapitre, tu as probablement trois chapitres. C’est une bonne nouvelle."
  },
  {
   "heading": "Prévois quelques chapitres d’avance, une ligne pour chacun",
   "body": "Tu n’as pas besoin de connaître tout le livre. Connaître les trois ou quatre chapitres suivants suffit pour ne pas tourner en rond. Écris une ligne pour chacun : ce qui change, et ce qu’on se demande ensuite.\n\n1. Le garçon laisse la montre à Ada. *Comment l’a-t-il eue ?*\n2. Ada la montre à sa mère, qui savait déjà qu’elle avait disparu. *Depuis quand ?*\n3. Le garçon revient, et Ada le suit. *Où habite-t-il ?*\n4. Il habite dans la maison où est né son grand-père à elle. *Qui d’autre y habite ?*\n\nLis seulement les questions, de haut en bas. Elles devraient t’entraîner. Si deux d’entre elles posent la même question, un chapitre fait peut-être du surplace.\n\nCertains auteurs détesteraient cette liste. Ils aiment découvrir ce qui se passe en même temps que le lecteur. Si c’est ton cas, écris la ligne après le chapitre, pas avant. Dans dix chapitres, elle te sera bien utile, parce que plus personne ne se souviendra de ce qu’il y avait dans le chapitre trois, pas même la personne qui l’a écrit."
  },
  {
   "heading": "Commence le chapitre tard",
   "body": "Entre deux chapitres, le temps peut passer sans rien te coûter. Tu n’as pas à montrer le trajet, la nuit ou le petit déjeuner.\n\n**Le chapitre d’avant finissait par :** Ada a mis la montre dans sa poche et est montée chercher sa mère.\n\n**Un début lent :**\n\n> L’escalier était vieux et étroit. Ada montait lentement en pensant à ce qu’elle allait dire. La porte de la cuisine était ouverte. Sa mère lisait le journal, assise à la table. « Bonjour », a dit Ada. « Bonjour », a dit sa mère.\n\n**Un début plus tardif :**\n\n> « Range-la, a dit sa mère sans lever les yeux du journal. Avant que je sois obligée de la voir. »\n\nOn a sauté l’escalier, et on a gagné une question. Comment le sait-elle ?\n\nEssaie de supprimer ton premier paragraphe, puis le deuxième. Arrête-toi quand quelque chose manquerait vraiment. Vérifie ensuite qu’en quelques lignes on comprend qui est là, où on est et à peu près quand. Un détail pour chacun suffit largement.\n\nUn début lent est très bien quand c’est la lenteur qui compte. Si ton personnage a peur de ce qu’il y a en haut de l’escalier, donne-nous chaque marche."
  },
  {
   "heading": "Trouve l’endroit où couper",
   "body": "Si un chapitre est devenu trop long, tu peux souvent en faire deux. Cherche le moment où une question vient de recevoir sa réponse et où la suivante vient d’apparaître.\n\nVoici une longue scène en lignes courtes.\n\n1. Ada pose la montre sur la table.\n2. Sa mère lui dit de la ranger.\n3. Elles se disputent.\n4. Sa mère dit que la tombe a été ouverte en avril.\n5. Ada demande qui le sait.\n6. Sa mère lui donne une lettre.\n7. Ada la lit. Elle vient de la grand-mère du garçon.\n\nOù t’arrêterais-tu ? Après la ligne 3, on n’a eu qu’une dispute. Après la ligne 7, tout est dit et on pourrait aller se coucher. Après la ligne 4, une question a sa réponse (elle savait) et une bien plus grande est ouverte. Et après la ligne 6, il y a une lettre que personne n’a encore lue.\n\nLa 4 et la 6 sont bonnes toutes les deux. La ligne 4 est un choc. Un chapitre qui s’arrête sur un choc pareil finit sur un cliffhanger. La ligne 6 est plus calme et nous laisse quelque chose dans les mains. Choisis celle qui va avec le début du chapitre suivant.\n\nLa seconde moitié a maintenant besoin de sa propre petite forme. Elle commence par une lettre que personne n’a lue, donc elle en a déjà une."
  },
  {
   "heading": "Le rythme : change d’atmosphère d’un chapitre à l’autre",
   "body": "Cinq chapitres effrayants de suite font moins peur que deux. On s’habitue à tout. Après un chapitre plein de bruit, un chapitre calme laisse aux lecteurs le temps de sentir ce qui s’est passé, et le bruit suivant paraît plus fort.\n\nMets un mot à côté de chaque chapitre de ta liste et lis-les.\n\n- *poursuite, poursuite, dispute, poursuite* peut fatiguer.\n- *poursuite, soupe, dispute, silence* laisse respirer.\n\nLes chapitres calmes ont besoin d’un changement, eux aussi. Dans le chapitre de la soupe, quelqu’un pourrait remarquer que l’un d’eux ne mange pas.\n\nTu peux aussi changer la longueur, le lieu, le moment de la journée ou la personne qui raconte. Si chaque chapitre commence par un réveil et finit par un coucher, déplaces-en un au milieu de la nuit.\n\nRien de tout ça n’a besoin d’être prévu. Quand tu as cinq ou six chapitres, regarde en arrière et vois quel motif se dessine. Il te plaira peut-être tel quel."
  },
  {
   "heading": "Aide les lecteurs partis depuis une semaine",
   "body": "La personne qui lit ton chapitre vendredi a vécu toute une semaine depuis le dernier. Elle a oublié le nom de la tante.\n\nUn résumé en haut est une solution : *Dans le chapitre précédent, Ada a découvert...* Ça marche, et certains lecteurs aiment ça. Tu peux aussi glisser le rappel dans la scène, où il sert à deux choses à la fois.\n\n> Ada a retourné la montre. La rayure était toujours à côté du six, là où elle l’avait faite elle-même, et c’était toujours impossible.\n\nEn une phrase, on se rappelle la montre, qu’elle était à son grand-père et qu’elle ne devrait pas être là. On voit aussi qu’Ada n’arrête pas de vérifier.\n\nQuelques autres choses aident.\n\n- Donne un nom tôt, et dis qui c’est : « sa tante Lena », une fois.\n- Commence par ce qui nous inquiétait la dernière fois.\n- Garde les nouveaux personnages pour la seconde moitié du chapitre.\n\nQuelqu’un d’autre trouvera ton histoire dans un an et lira douze chapitres en une soirée. Pour cette personne, de courts rappels dans la scène sont plus faciles à vivre qu’un résumé en haut de chaque chapitre."
  },
  {
   "heading": "À quel rythme publier tes chapitres ?",
   "body": "Choisis un rythme que tu peux tenir. Une histoire publiée par épisodes s’appelle un feuilleton, et les lecteurs y reviennent plus facilement quand ils savent quel jour venir. Une fois par semaine est courant. Un dimanche sur deux est tout aussi bien si tu peux t’y tenir, et bien mieux que tous les jours pendant huit jours, puis rien jusqu’au printemps.\n\nAvant de publier le premier chapitre, essaie d’en avoir deux ou trois autres de prêts. Comme ça, un rhume, un examen ou une mauvaise semaine ne se voient pas. Sur {{productName}}, tu peux programmer un chapitre pour le jour et l’heure que tu choisis : il sort pendant que tu fais autre chose.\n\nSi tu as besoin d’une pause, dis-le. « De retour le 14 » est plus gentil que le silence, et la plupart des lecteurs attendront une histoire qu’ils aiment.\n\nEt tu ne dois à personne un chapitre par semaine. Si un rythme te fait redouter ta propre histoire, ralentis, ou écris d’abord tout jusqu’au bout et publie ensuite. Beaucoup de bons livres ont été écrits par des gens qui n’en ont parlé à personne avant la fin."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande de partager une scène en deux chapitres. Fais d’abord la tienne, si tu peux. Dans cette scène, Nadia va chez le batteur parce qu’il ne répond pas au téléphone, et leur premier concert est samedi.\n\n**La scène en lignes :** elle sonne. La mère du batteur ouvre et demande s’il est avec elle. Nadia ment et dit oui. Dans sa chambre, les baguettes ne sont plus là. Sous le lit, il y a un billet de train pour la mauvaise ville. Elle appelle Jo.\n\n**La coupure :** après le mensonge.\n\n> — Dieu merci, a dit sa mère. Il est avec toi ?\n>\n> — Oui, a dit Nadia.\n\n**Pourquoi là ?** Une question a sa réponse : il n’est pas chez lui. Une plus grande est ouverte, et c’est Nadia elle-même qui a aggravé les choses. Si on s’était arrêté au billet de train, on aurait eu un indice. Ici, on a un indice et une mauvaise conscience.\n\n**Comment commence le chapitre suivant :**\n\n> Sa chambre sentait l’orange. « Il m’a demandé de passer prendre sa veste ! » a crié Nadia dans l’escalier. C’était la troisième chose qu’elle inventait en cinq minutes, et elle devenait de plus en plus douée.\n\nLa montée de l’escalier a disparu. Elle ne manquera à personne."
  }
 ],
 "example": {
  "title": "Les Grandes Espérances",
  "author": "Charles Dickens",
  "text": "Lis les chapitres un à quatre, environ quarante-cinq minutes. Après chacun, ferme le livre et dis en une phrase ce qui a changé, et en une question ce que tu veux savoir. Compare ensuite les dernières lignes du chapitre un et du chapitre quatre. L’un laisse Pip courir chez lui. L’autre l’arrête à la porte.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "Une scène, deux chapitres",
  "text": "Prends une scène que tu as écrite. Si tu n’en as pas, prends deux personnes qui en attendent une troisième.\n\nNote ce qui se passe en cinq à huit lignes courtes. Marque chaque ligne qui répond à une question, et chaque ligne qui en ouvre une. Coupe là où les deux se rencontrent.\n\nÉcris ensuite les trois dernières lignes du premier chapitre et les trois premières du second. Saute tout ce qui se passe entre les deux.\n\nSi la scène est dans un brouillon sur {{productName}}, fais de la seconde moitié un nouveau chapitre et lis les deux dans l’Aperçu.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Quelle longueur pour un chapitre, et comment l’écrire ?",
  "description": "La bonne longueur d’un chapitre, avec les chiffres de quatre classiques, comment y mettre un changement, où couper et comment publier chaque semaine.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo escribir un capítulo: longitud, forma y dónde cortar
select pg_temp.publish_guide_translation('writing-in-chapters', 'es', $json${
 "title": "Cómo escribir un capítulo: longitud, forma y dónde cortar",
 "summary": "Cuánto miden los capítulos de libros famosos, un cambio por capítulo y un ritmo que puedas mantener.",
 "subtitle": "Qué extensión debe tener un capítulo, cómo están construidos cuatro capítulos famosos, dónde cortar una escena y cómo publicar semana a semana.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Un capítulo es un trozo de historia en el que cambia una cosa. Para una historia que se lee en internet, entre 1500 y 3000 palabras es una longitud cómoda. Empieza cerca del cambio y termina cuando el cambio ha ocurrido y hay una pregunta nueva abierta.\n\nLos capítulos también dan a los lectores un sitio donde descansar y un motivo para volver. Si los publicas uno por uno, cada capítulo tiene que merecer la espera por sí solo, aunque sea solo un pequeño paso en una historia larga.\n\nMás abajo encontrarás longitudes reales de libros que conoces, un vistazo a cuatro capítulos de Charles Dickens y una manera de encontrar el lugar justo para cortar los tuyos.",
 "steps": [
  {
   "heading": "¿Qué extensión debe tener un capítulo?",
   "body": "Contamos las palabras de cuatro clásicos, en inglés. El primer número es la longitud de un capítulo normal, y después vienen el más corto y el más largo.\n\n- [*La isla del tesoro*](/s/treasure-island-tiquoi): unas 2000 palabras. De 1500 a 2900.\n- [*El mago de Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): unas 1500 palabras. De 900 a 3700, y luego un último capítulo más corto que este paso.\n- [*Ana de las Tejas Verdes*](/s/anne-of-green-gables-agiggc): unas 2500 palabras. De 1200 a 5300.\n- [*Grandes esperanzas*](/s/great-expectations-c617c7): unas 2900 palabras. De 800 a 5700.\n\nDos cosas llaman la atención. El capítulo normal es más corto de lo que la mayoría supone. Y en cada libro el capítulo más largo mide más o menos el doble que el más corto, o mucho más, porque quien lo escribió terminó cuando el capítulo estaba terminado.\n\nAsí que elige una longitud que puedas escribir en el tiempo que tienes y conviértela en costumbre. Los lectores también se acostumbran. Si tus capítulos suelen durar diez minutos, uno de dos minutos parecerá un portazo. Eso puede ser muy útil, una vez.\n\nEn el editor de {{productName}}, “Plan de este capítulo” tiene una casilla para el número de palabras que te propones. Pon tu número habitual y verás cuántas llevas. Está ahí para decirte dónde vas. Si el capítulo está terminado en 1100, está terminado.\n\n**¿Cuántos capítulos debe tener un libro?** Tantos como cambios tenga. Los cuatro libros de arriba tienen 34, 24, 38 y 59."
  },
  {
   "heading": "Mira dentro de cuatro capítulos: Grandes esperanzas",
   "body": "Dickens publicó *Grandes esperanzas* en una revista semanal, así que los lectores tenían que esperar siete días para seguir. Mira lo que hacen los cuatro primeros capítulos.\n\n1. **Pip, un niño pequeño, se topa con un preso fugado en un cementerio.** El hombre le ordena que le lleve una lima y algo de comer, o pasará algo terrible. *Pregunta nueva: ¿lo hará?*\n2. **Pip vuelve a casa con su hermana, que también da miedo.** Al amanecer roba la comida. *Pregunta nueva: ¿lo descubrirán?*\n3. **Se la lleva al preso.** Ve el hambre que tiene el hombre y siente pena por él. Mientras se aleja, Pip todavía oye la lima. *Pregunta nueva: ¿quién es ese hombre?*\n4. **La comida de Navidad.** Los invitados están a punto de comerse el pastel de carne que Pip ha robado. Él corre hacia la puerta, y fuera hay soldados con unas esposas en la mano. *Pregunta nueva: ¿son para él?*\n\nCada capítulo responde a la pregunta anterior y abre una nueva. Cada uno pasa, más o menos, en un solo lugar y tiene su propio ambiente. Y en cada uno Pip está un poco más metido en problemas que antes.\n\nEs una sola historia larga, pero el capítulo cuatro también podrías contárselo a alguien en la cena, sin el resto. En un capítulo, eso es buena señal."
  },
  {
   "heading": "Dale a cada capítulo un cambio",
   "body": "Para ver si un capítulo hace algo, completa dos frases sobre él.\n\n- Al principio, ella todavía...\n- Al final, ella ya no...\n\nAquí están las de un capítulo en el que Ada, que repara relojes, le enseña a su madre el reloj que enterraron con su abuelo.\n\n- **Al principio,** Ada todavía cree que su madre no lo sabe.\n- **Al final,** ya no lo cree.\n\nSi no puedes completar la segunda frase, todavía no ha cambiado nada. Quizá tienes una descripción preciosa del taller, que podría mudarse a un capítulo en el que pase algo. O el cambio está ahí, pero se esconde, porque has querido evitar la discusión. Deja que su madre diga lo que tiene que decir.\n\nEl cambio puede ser diminuto. Alguien confía un poco menos en una persona. Alguien se entera de que el último autobús ya se fue. Alguien se ríe por primera vez desde marzo.\n\nSi tienes tres cambios en un capítulo, probablemente tienes tres capítulos. Es una buena noticia."
  },
  {
   "heading": "Planea unos pocos capítulos, una línea para cada uno",
   "body": "No hace falta que conozcas todo el libro. Basta con conocer los próximos tres o cuatro capítulos para no caminar en círculos. Escribe una línea para cada uno: qué cambia y qué nos preguntamos después.\n\n1. El chico deja el reloj en el taller de Ada. *¿Cómo lo consiguió?*\n2. Ada se lo enseña a su madre, que ya sabía que había desaparecido. *¿Desde cuándo?*\n3. El chico vuelve, y Ada lo sigue. *¿Dónde vive?*\n4. Vive en la casa donde nació el abuelo de Ada. *¿Quién más vive allí?*\n\nLee solo las preguntas, de arriba abajo. Deberían tirar de ti. Si dos de ellas son la misma pregunta, puede que un capítulo no avance.\n\nHay quien odiaría esta lista. Hay quien prefiere descubrir lo que pasa al mismo tiempo que los lectores. Si es tu caso, escribe la línea después del capítulo, no antes. Dentro de diez capítulos agradecerás tenerla, porque entonces nadie recordará qué había en el capítulo tres, ni siquiera quien lo escribió."
  },
  {
   "heading": "Empieza el capítulo tarde",
   "body": "Entre un capítulo y otro, el tiempo puede pasar gratis. No tienes que enseñar el viaje, la noche ni el desayuno.\n\n**El capítulo anterior terminaba así:** Ada se guardó el reloj en el bolsillo y subió a buscar a su madre.\n\n**Un comienzo lento:**\n\n> La escalera era vieja y estrecha. Ada subía despacio, pensando en qué decir. La puerta de la cocina estaba abierta. Su madre leía el periódico sentada a la mesa. “Hola”, dijo Ada. “Hola”, dijo su madre.\n\n**Un comienzo más tardío:**\n\n> “Guárdalo”, dijo su madre sin levantar la vista del periódico. “Antes de que tenga que verlo”.\n\nNos saltamos la escalera y ganamos una pregunta. ¿Cómo lo sabe?\n\nIntenta borrar tu primer párrafo, y luego el segundo. Detente cuando de verdad fuera a faltar algo. Después comprueba que en pocas líneas se entienda quién está ahí, dónde estamos y más o menos cuándo. Con un detalle para cada cosa basta.\n\nUn comienzo lento está bien cuando lo que importa es la lentitud. Si tu personaje tiene miedo de lo que hay en lo alto de la escalera, danos cada escalón."
  },
  {
   "heading": "Encuentra el lugar para cortar",
   "body": "Si un capítulo ha crecido demasiado, muchas veces puedes sacar dos. Busca el momento en que una pregunta ya tiene respuesta y la siguiente acaba de aparecer.\n\nAquí hay una escena larga en líneas cortas.\n\n1. Ada pone el reloj sobre la mesa.\n2. Su madre le dice que lo guarde.\n3. Discuten.\n4. Su madre dice que abrieron la tumba en abril.\n5. Ada pregunta quién lo sabe.\n6. Su madre le da una carta.\n7. Ada la lee. Es de la abuela del chico.\n\n¿Dónde cortarías? Después de la línea 3, solo hemos tenido una discusión. Después de la línea 7, todo está contado y podríamos irnos a dormir. Después de la línea 4, una pregunta tiene respuesta (lo sabía) y hay otra mucho mayor abierta. Y después de la línea 6 hay una carta que nadie ha leído todavía.\n\nLa 4 y la 6 son buenas las dos. La línea 4 es un golpe. Cuando un capítulo se corta en un golpe así, se dice que termina en cliffhanger. La línea 6 es más tranquila y nos deja algo en las manos. Elige la que encaje con el comienzo del capítulo siguiente.\n\nLa segunda parte necesita ahora su propia forma pequeña. Empieza con una carta sin leer, así que ya la tiene."
  },
  {
   "heading": "Ritmo: cambia el ambiente de un capítulo a otro",
   "body": "Cinco capítulos de miedo seguidos dan menos miedo que dos. Nos acostumbramos a todo. Después de un capítulo con mucho ruido, uno tranquilo da tiempo a sentir lo que pasó, y el ruido siguiente suena más fuerte.\n\nPon una palabra al lado de cada capítulo de tu lista y léelas.\n\n- *persecución, persecución, discusión, persecución* puede cansar.\n- *persecución, sopa, discusión, silencio* deja respirar.\n\nLos capítulos tranquilos también necesitan un cambio. En el capítulo de la sopa, alguien podría notar que uno de ellos no come.\n\nTambién puedes cambiar la longitud, el lugar, la hora del día o quién nos lo cuenta. Si cada capítulo empieza al despertar y termina al irse a dormir, lleva uno a mitad de la noche.\n\nNada de esto tiene que estar planeado. Cuando tengas cinco o seis capítulos, míralos y busca qué dibujo forman. Puede que te guste tal como está."
  },
  {
   "heading": "Ayuda a quien lleva una semana sin leerte",
   "body": "Quien lee tu capítulo el viernes ha vivido una semana entera desde el anterior. Ya no recuerda cómo se llamaba la tía.\n\nUn resumen al principio es una manera: *En el capítulo anterior, Ada descubrió...* Funciona, y hay lectores a los que les gusta. También puedes colar el recordatorio dentro de la escena, donde hace un segundo trabajo.\n\n> Ada le dio la vuelta al reloj. El arañazo seguía junto al seis, donde lo había hecho ella misma, y eso seguía siendo imposible.\n\nEn una línea recordamos el reloj, que era de su abuelo y que no debería estar aquí. También vemos que Ada lo ha estado comprobando.\n\nAyudan algunas cosas más.\n\n- Usa un nombre pronto y di quién es: “su tía Lena”, una vez.\n- Empieza con lo que nos preocupaba la última vez.\n- Guarda a los personajes nuevos para la segunda parte del capítulo.\n\nOtra persona encontrará tu historia dentro de un año y leerá doce capítulos en una noche. Para ella, unos recordatorios cortos dentro de la escena son más llevaderos que un resumen encima de cada capítulo."
  },
  {
   "heading": "¿Cada cuánto conviene publicar un capítulo?",
   "body": "Elige un ritmo que puedas mantener. Una historia publicada por partes se llama historia por entregas, y los lectores vuelven a ella con más facilidad cuando saben qué día venir. Una vez por semana es lo habitual. Un domingo sí y otro no es igual de bueno si puedes cumplirlo, y mucho mejor que a diario durante ocho días y luego nada hasta la primavera.\n\nAntes de publicar el primer capítulo, intenta tener dos o tres más terminados. Así un resfriado, un examen o una mala semana no se notan. En {{productName}} puedes programar un capítulo para el día y la hora que elijas, y sale mientras haces otra cosa.\n\nSi necesitas un descanso, avisa. “Vuelvo el 14” es más amable que el silencio, y la mayoría de los lectores sabe esperar una historia que le gusta.\n\nY no le debes a nadie un capítulo por semana. Si un ritmo hace que temas tu propia historia, ve más despacio, o termínala entera primero y publícala después. Muchos buenos libros los escribió gente que no se lo contó a nadie hasta el final."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide que dividas una escena en dos capítulos. Haz primero la tuya, si puedes. En esta escena, Nadia va a casa del baterista porque no contesta al teléfono, y su primer concierto es el sábado.\n\n**La escena en líneas:** llama al timbre. Abre la madre del baterista y pregunta si él está con ella. Nadia miente y dice que sí. En el cuarto de él ya no están las baquetas. Debajo de la cama hay un billete de tren a la ciudad equivocada. Nadia llama a Jo.\n\n**El corte:** después de la mentira.\n\n> —Menos mal —dijo la madre—. ¿Está contigo?\n>\n> —Sí —dijo Nadia.\n\n**¿Por qué ahí?** Una pregunta tiene respuesta: no está en casa. Hay otra mayor abierta, y la propia Nadia la ha empeorado. Si hubiéramos cortado en el billete de tren, tendríamos una pista. Aquí tenemos una pista y mala conciencia.\n\n**Cómo empieza el capítulo siguiente:**\n\n> El cuarto olía a naranjas.\n>\n> —¡Me pidió que le llevara la chaqueta! —gritó Nadia por el hueco de la escalera. Era la tercera cosa que se inventaba en cinco minutos, y cada vez se le daba mejor.\n\nLa subida por la escalera ha desaparecido. Nadie la echará de menos."
  }
 ],
 "example": {
  "title": "Grandes esperanzas",
  "author": "Charles Dickens",
  "text": "Lee los capítulos del uno al cuatro, unos cuarenta y cinco minutos. Después de cada uno, cierra el libro y di en una frase qué ha cambiado, y en una pregunta qué quieres saber. Luego compara las últimas líneas del capítulo uno y del capítulo cuatro. Uno deja que Pip corra a casa. El otro lo atrapa en la puerta.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "Una escena, dos capítulos",
  "text": "Toma una escena que hayas escrito. Si no tienes ninguna, usa a dos personas que esperan a una tercera.\n\nAnota lo que pasa en cinco a ocho líneas cortas. Marca cada línea que responde a una pregunta y cada línea que abre una. Corta donde se encuentran las dos.\n\nDespués escribe las tres últimas líneas del primer capítulo y las tres primeras del segundo. Sáltate lo que pasa en medio.\n\nSi tienes la escena en un borrador en {{productName}}, convierte la segunda parte en un capítulo nuevo y lee los dos en Vista previa.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "¿Qué extensión debe tener un capítulo y cómo se escribe?",
  "description": "Qué extensión debe tener un capítulo, con números de cuatro clásicos, cómo darle un cambio, dónde cortar y cómo publicar cada semana.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come scrivere un capitolo: lunghezza, forma e dove tagliare
select pg_temp.publish_guide_translation('writing-in-chapters', 'it', $json${
 "title": "Come scrivere un capitolo: lunghezza, forma e dove tagliare",
 "summary": "Quanto sono lunghi i capitoli di libri famosi, un cambiamento per capitolo e un ritmo che puoi tenere.",
 "subtitle": "Quanto deve essere lungo un capitolo, come sono costruiti quattro capitoli famosi, dove tagliare una scena e come pubblicare settimana dopo settimana.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Un capitolo è un pezzo di storia in cui cambia una cosa. Per una storia che si legge online, da 1500 a 3000 parole è una lunghezza comoda. Comincia vicino al cambiamento e finisce quando il cambiamento è avvenuto e si è aperta una domanda nuova.\n\nI capitoli danno ai lettori anche un posto dove riposare e un motivo per tornare. Se li pubblichi uno alla volta, ognuno deve valere l’attesa da solo, anche se è soltanto un piccolo passo in una storia lunga.\n\nQui sotto trovi lunghezze vere di capitoli da libri che conosci, uno sguardo dentro quattro capitoli di Charles Dickens e un modo per trovare il punto giusto in cui tagliare i tuoi.",
 "steps": [
  {
   "heading": "Quanto deve essere lungo un capitolo?",
   "body": "Abbiamo contato le parole di quattro classici, in inglese. Il primo numero è la lunghezza di un capitolo tipico, poi vengono il più breve e il più lungo.\n\n- [*L’isola del tesoro*](/s/treasure-island-tiquoi): circa 2000 parole. Da 1500 a 2900.\n- [*Il mago di Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): circa 1500 parole. Da 900 a 3700, e poi un ultimo capitolo più breve di questo passo.\n- [*Anna dai capelli rossi*](/s/anne-of-green-gables-agiggc): circa 2500 parole. Da 1200 a 5300.\n- [*Grandi speranze*](/s/great-expectations-c617c7): circa 2900 parole. Da 800 a 5700.\n\nSaltano all’occhio due cose. Il capitolo tipico è più breve di quanto si pensi. E in ogni libro il capitolo più lungo è circa il doppio del più breve, o molto di più, perché chi scriveva si è fermato quando il capitolo era finito.\n\nScegli quindi una lunghezza che riesci a scrivere nel tempo che hai e fanne un’abitudine. Ci si abituano anche i lettori. Se di solito i tuoi capitoli durano dieci minuti, uno di due minuti sembrerà una porta sbattuta. Può essere molto utile, una volta.\n\nNell’editor di {{productName}}, “Piano di questo capitolo” ha una casella per il numero di parole che ti proponi. Metti il tuo numero abituale e vedrai quante ne hai scritte finora. Serve a dirti a che punto sei. Se il capitolo è finito a 1100, è finito.\n\n**Quanti capitoli deve avere un libro?** Tanti quanti sono i suoi cambiamenti. I quattro libri qui sopra ne hanno 34, 24, 38 e 59."
  },
  {
   "heading": "Guarda dentro quattro capitoli: Grandi speranze",
   "body": "Dickens pubblicò *Grandi speranze* su una rivista settimanale, quindi i lettori dovevano aspettare sette giorni per andare avanti. Guarda che cosa fanno i primi quattro capitoli.\n\n1. **Pip, un bambino, incontra un evaso in un cimitero.** L’uomo gli ordina di portargli una lima e qualcosa da mangiare, altrimenti succederà qualcosa di terribile. *Domanda nuova: lo farà?*\n2. **Pip torna a casa dalla sorella, che fa paura anche lei.** All’alba ruba il cibo. *Domanda nuova: lo scopriranno?*\n3. **Lo porta all’evaso.** Vede quanta fame ha l’uomo e ne ha pietà. Mentre si allontana, Pip sente ancora la lima. *Domanda nuova: chi è quest’uomo?*\n4. **Il pranzo di Natale.** Gli ospiti stanno per mangiare il pasticcio di carne che Pip ha rubato. Lui corre alla porta, e fuori ci sono dei soldati con le manette in mano. *Domanda nuova: sono per lui?*\n\nOgni capitolo risponde alla domanda precedente e ne apre una nuova. Ognuno si svolge più o meno in un solo posto e ha la sua atmosfera. E in ognuno Pip è un po’ più nei guai di prima.\n\nÈ un’unica storia lunga, ma il capitolo quattro potresti anche raccontarlo a qualcuno a cena, senza il resto. Per un capitolo è un buon segno."
  },
  {
   "heading": "Dai a ogni capitolo un cambiamento",
   "body": "Per capire se un capitolo fa qualcosa, completa due frasi che lo riguardano.\n\n- All’inizio lei... ancora\n- Alla fine lei non... più\n\nEccole per un capitolo in cui Ada, che ripara orologi, mostra a sua madre l’orologio sepolto con il nonno.\n\n- **All’inizio** Ada crede ancora che sua madre non lo sappia.\n- **Alla fine** non lo crede più.\n\nSe non riesci a completare la seconda frase, non è ancora cambiato niente. Forse hai una bellissima descrizione della bottega, che potrebbe traslocare in un capitolo dove succede qualcosa. Oppure il cambiamento c’è ma si nasconde, perché hai voluto evitare il litigio. Lascia che sua madre dica quello che deve dire.\n\nIl cambiamento può essere minuscolo. Qualcuno si fida un po’ meno di una persona. Qualcuno scopre che l’ultimo autobus è già passato. Qualcuno ride per la prima volta da marzo.\n\nSe hai tre cambiamenti in un capitolo, probabilmente hai tre capitoli. È una buona notizia."
  },
  {
   "heading": "Pianifica qualche capitolo in anticipo, una riga per ognuno",
   "body": "Non serve conoscere tutto il libro. Basta conoscere i prossimi tre o quattro capitoli per non girare in tondo. Scrivi una riga per ognuno: che cosa cambia, e che cosa ci chiediamo dopo.\n\n1. Il ragazzo lascia l’orologio ad Ada. *Come lo ha avuto?*\n2. Ada lo mostra a sua madre, che sapeva già che era sparito. *Da quando?*\n3. Il ragazzo torna, e Ada lo segue. *Dove abita?*\n4. Abita nella casa in cui è nato il nonno di Ada. *Chi altro ci abita?*\n\nLeggi solo le domande, dall’alto in basso. Dovrebbero trascinarti. Se due di loro sono la stessa domanda, forse un capitolo sta fermo.\n\nC’è chi odierebbe questo elenco e preferisce scoprire che cosa succede insieme ai lettori. Se è il tuo caso, scrivi la riga dopo il capitolo, non prima. Tra dieci capitoli ti farà comodo averla, perché nessuno ricorderà più che cosa c’era nel capitolo tre, nemmeno la persona che l’ha scritto."
  },
  {
   "heading": "Comincia il capitolo tardi",
   "body": "Tra un capitolo e l’altro il tempo può passare gratis. Non devi mostrare il viaggio, la notte o la colazione.\n\n**Il capitolo prima finiva così:** Ada si mise l’orologio in tasca e salì a cercare sua madre.\n\n**Un inizio lento:**\n\n> Le scale erano vecchie e strette. Ada saliva piano, pensando a che cosa dire. La porta della cucina era aperta. Sua madre era seduta al tavolo e leggeva il giornale. “Ciao”, disse Ada. “Ciao”, disse sua madre.\n\n**Un inizio più avanti:**\n\n> “Mettilo via”, disse sua madre senza alzare gli occhi dal giornale. “Prima che mi tocchi vederlo”.\n\nAbbiamo saltato le scale e ci siamo guadagnati una domanda. Come fa a saperlo?\n\nProva a cancellare il primo paragrafo, poi il secondo. Fermati quando mancherebbe davvero qualcosa. Poi controlla che in poche righe si capisca chi c’è, dove siamo e più o meno quando. Un dettaglio per ciascuno basta e avanza.\n\nUn inizio lento va bene quando è proprio la lentezza che conta. Se il tuo personaggio ha paura di quello che c’è in cima alle scale, dacci ogni gradino."
  },
  {
   "heading": "Trova il punto in cui tagliare",
   "body": "Se un capitolo è diventato troppo lungo, spesso puoi farne due. Cerca il momento in cui una domanda ha avuto risposta e quella dopo è appena comparsa.\n\nEcco una scena lunga in righe brevi.\n\n1. Ada mette l’orologio sul tavolo.\n2. Sua madre le dice di metterlo via.\n3. Litigano.\n4. Sua madre dice che la tomba è stata aperta in aprile.\n5. Ada chiede chi lo sa.\n6. Sua madre le dà una lettera.\n7. Ada la legge. È della nonna del ragazzo.\n\nDove ti fermeresti? Dopo la riga 3 abbiamo avuto solo un litigio. Dopo la riga 7 è stato detto tutto e potremmo andare a dormire. Dopo la riga 4 una domanda ha avuto risposta (lo sapeva) e ne è aperta una molto più grande. E dopo la riga 6 c’è una lettera che nessuno ha ancora letto.\n\nLa 4 e la 6 vanno bene tutte e due. La riga 4 è un colpo. Un capitolo che si ferma su un colpo così finisce con un cliffhanger. La riga 6 è più tranquilla e ci lascia qualcosa in mano. Scegli quella che si adatta all’inizio del capitolo dopo.\n\nAdesso la seconda metà ha bisogno di una sua piccola forma. Comincia con una lettera non letta, quindi ce l’ha già."
  },
  {
   "heading": "Ritmo: cambia atmosfera da un capitolo all’altro",
   "body": "Cinque capitoli di paura di fila fanno meno paura di due. Ci abituiamo a tutto. Dopo un capitolo pieno di rumore, uno tranquillo dà ai lettori il tempo di sentire quello che è successo, e il rumore dopo è più forte.\n\nMetti una parola accanto a ogni capitolo del tuo elenco e leggile.\n\n- *inseguimento, inseguimento, litigio, inseguimento* può stancare.\n- *inseguimento, zuppa, litigio, silenzio* lascia respirare.\n\nAnche i capitoli tranquilli hanno bisogno di un cambiamento. Nel capitolo della zuppa qualcuno potrebbe accorgersi che uno di loro non mangia.\n\nPuoi cambiare anche la lunghezza, il luogo, l’ora del giorno o chi ce lo racconta. Se ogni capitolo comincia con un risveglio e finisce con qualcuno che va a dormire, spostane uno nel cuore della notte.\n\nNon serve pianificare niente di tutto questo. Quando hai cinque o sei capitoli, guardali e cerca il disegno che formano. Magari ti piace proprio così com’è."
  },
  {
   "heading": "Aiuta chi manca da una settimana",
   "body": "Chi legge il tuo capitolo venerdì ha vissuto una settimana intera dopo l’ultimo. Ha dimenticato il nome della zia.\n\nUn riassunto in cima è un modo: *Nel capitolo precedente Ada ha scoperto...* Funziona, e ad alcuni lettori piace. Puoi anche infilare il promemoria nella scena, dove fa un secondo lavoro.\n\n> Ada girò l’orologio. Il graffio era ancora accanto al sei, dove l’aveva fatto lei stessa, ed era ancora impossibile.\n\nIn una riga ci ricordiamo dell’orologio, che era del nonno e che non dovrebbe essere lì. Vediamo anche che Ada continua a controllare.\n\nAiutano anche altre cose.\n\n- Usa un nome presto e di’ chi è: “sua zia Lena”, una volta.\n- Comincia da quello che ci preoccupava l’ultima volta.\n- Tieni i personaggi nuovi per la seconda metà del capitolo.\n\nQualcun altro troverà la tua storia tra un anno e leggerà dodici capitoli in una sera. Per questa persona, brevi promemoria dentro la scena pesano meno di un riassunto in cima a ogni capitolo."
  },
  {
   "heading": "Ogni quanto pubblicare un capitolo?",
   "body": "Scegli un ritmo che puoi tenere. Una storia pubblicata a pezzi si chiama storia a puntate, e i lettori ci tornano più facilmente quando sanno in che giorno venire. Una volta alla settimana è comune. Una domenica sì e una no va altrettanto bene se ce la fai, e molto meglio che ogni giorno per otto giorni e poi niente fino a primavera.\n\nPrima di pubblicare il primo capitolo, cerca di averne altri due o tre finiti. Così un raffreddore, un esame o una brutta settimana non si notano. Su {{productName}} puoi programmare un capitolo per il giorno e l’ora che scegli, così esce mentre fai altro.\n\nSe hai bisogno di una pausa, dillo. “Torno il 14” è più gentile del silenzio, e quasi tutti i lettori aspettano una storia che gli piace.\n\nE non devi a nessuno un capitolo alla settimana. Se un ritmo ti fa temere la tua stessa storia, rallenta, oppure finisci prima tutto e pubblicalo dopo. Molti bei libri sono stati scritti da persone che non l’hanno detto a nessuno fino alla fine."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede di dividere una scena in due capitoli. Fai prima la tua, se puoi. In questa scena Nadia va a casa del batterista perché lui non risponde al telefono, e il loro primo concerto è sabato.\n\n**La scena in righe:** suona il campanello. La madre del batterista apre e chiede se lui è con lei. Nadia mente e dice di sì. In camera sua le bacchette non ci sono più. Sotto il letto c’è un biglietto del treno per la città sbagliata. Nadia chiama Jo.\n\n**Il taglio:** dopo la bugia.\n\n> “Meno male”, disse la madre. “È con te?”\n>\n> “Sì”, disse Nadia.\n\n**Perché lì?** Una domanda ha avuto risposta: non è in casa. Ne è aperta una più grande, ed è stata Nadia stessa a peggiorare le cose. Se ci fossimo fermati al biglietto del treno, avremmo avuto un indizio. Qui abbiamo un indizio e la coscienza sporca.\n\n**Come comincia il capitolo dopo:**\n\n> La camera profumava di arance. “Mi ha chiesto di prendergli la giacca”, gridò Nadia giù per le scale. Era la terza cosa che si inventava in cinque minuti, e le riusciva sempre meglio.\n\nLa salita delle scale è sparita. Non mancherà a nessuno."
  }
 ],
 "example": {
  "title": "Grandi speranze",
  "author": "Charles Dickens",
  "text": "Leggi i capitoli dall’uno al quattro, circa quarantacinque minuti. Dopo ognuno chiudi il libro e di’ in una frase che cosa è cambiato, e in una domanda che cosa vuoi sapere. Poi confronta le ultime righe del capitolo uno e del capitolo quattro. Uno lascia che Pip corra a casa. L’altro lo blocca sulla porta.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "Una scena, due capitoli",
  "text": "Prendi una scena che hai scritto. Se non ne hai una, usa due persone che ne aspettano una terza.\n\nScrivi che cosa succede in cinque-otto righe brevi. Segna ogni riga che risponde a una domanda e ogni riga che ne apre una. Taglia dove le due si incontrano.\n\nPoi scrivi le ultime tre righe del primo capitolo e le prime tre del secondo. Salta quello che succede in mezzo.\n\nSe hai la scena in una bozza su {{productName}}, fai della seconda metà un capitolo nuovo e leggili tutti e due in Anteprima.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Quanto deve essere lungo un capitolo e come si scrive?",
  "description": "Quanto deve essere lungo un capitolo, con i numeri di quattro classici, come dargli un cambiamento, dove tagliare e come pubblicare ogni settimana.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como escrever um capítulo: tamanho, forma e onde cortar
select pg_temp.publish_guide_translation('writing-in-chapters', 'pt', $json${
 "title": "Como escrever um capítulo: tamanho, forma e onde cortar",
 "summary": "O tamanho dos capítulos em livros famosos, uma mudança em cada capítulo e um ritmo que dá para manter.",
 "subtitle": "Que tamanho um capítulo deve ter, como são feitos quatro capítulos famosos, onde cortar uma cena e como publicar semana a semana.",
 "area": "serial-writing",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Um capítulo é um pedaço de história em que uma coisa muda. Para uma história lida online, de 1.500 a 3.000 palavras é um tamanho confortável. Ele começa perto da mudança e termina quando a mudança aconteceu e uma nova pergunta está aberta.\n\nOs capítulos também dão aos leitores um lugar para descansar e um motivo para voltar. Se você publica um de cada vez, cada capítulo precisa valer a espera sozinho, mesmo que seja só um pequeno passo numa história longa.\n\nAbaixo há tamanhos reais de capítulos de livros que você conhece, uma olhada em quatro capítulos de Charles Dickens e um jeito de achar o lugar certo para cortar os seus.",
 "steps": [
  {
   "heading": "Que tamanho um capítulo deve ter?",
   "body": "Contamos as palavras de quatro clássicos, em inglês. O primeiro número é o tamanho de um capítulo típico, e depois vêm o mais curto e o mais longo.\n\n- [*A ilha do tesouro*](/s/treasure-island-tiquoi): cerca de 2.000 palavras. De 1.500 a 2.900.\n- [*O Mágico de Oz*](/s/the-wonderful-wizard-of-oz-iit1r3): cerca de 1.500 palavras. De 900 a 3.700, e depois um último capítulo mais curto do que este passo.\n- [*Anne de Green Gables*](/s/anne-of-green-gables-agiggc): cerca de 2.500 palavras. De 1.200 a 5.300.\n- [*Grandes Esperanças*](/s/great-expectations-c617c7): cerca de 2.900 palavras. De 800 a 5.700.\n\nDuas coisas chamam a atenção. O capítulo típico é mais curto do que a maioria imagina. E em cada livro o capítulo mais longo tem cerca do dobro do mais curto, ou muito mais, porque quem escreveu parou quando o capítulo estava pronto.\n\nEntão escolha um tamanho que você consiga escrever no tempo que tem e faça dele um hábito. Os leitores também se acostumam. Se os seus capítulos costumam levar dez minutos, um de dois minutos vai parecer uma porta batendo. Isso pode ser muito útil, uma vez.\n\nNo editor do {{productName}}, o “Plano deste capítulo” tem um campo para o número de palavras que você pretende escrever. Ponha o seu número de costume e veja quantas já tem. Ele está ali para mostrar em que ponto você está. Se o capítulo ficou pronto com 1.100, está pronto.\n\n**Quantos capítulos um livro deve ter?** Tantos quantas forem as mudanças. Os quatro livros acima têm 34, 24, 38 e 59."
  },
  {
   "heading": "Olhe dentro de quatro capítulos: Grandes Esperanças",
   "body": "Dickens publicou *Grandes Esperanças* numa revista semanal, então os leitores tinham de esperar sete dias para continuar. Veja o que fazem os quatro primeiros capítulos.\n\n1. **Pip, um menino pequeno, encontra um preso foragido num cemitério.** O homem manda que ele traga uma lima e alguma comida, senão vai acontecer uma coisa terrível. *Pergunta nova: ele vai fazer isso?*\n2. **Pip volta para a casa da irmã, que também dá medo.** De madrugada, rouba a comida. *Pergunta nova: vão descobrir?*\n3. **Ele leva a comida ao preso.** Vê como o homem está com fome e tem pena dele. Ao ir embora, Pip ainda ouve a lima. *Pergunta nova: quem é esse homem?*\n4. **Almoço de Natal.** Os convidados estão prestes a comer a torta que Pip roubou. Ele corre para a porta, e lá fora há soldados com algemas na mão. *Pergunta nova: são para ele?*\n\nCada capítulo responde à pergunta anterior e abre uma nova. Cada um se passa mais ou menos num só lugar e tem o seu próprio clima. E em cada um Pip está um pouco mais encrencado do que antes.\n\nÉ uma única história longa, mas o capítulo quatro você também poderia contar a alguém no jantar, sem o resto. Num capítulo, isso é bom sinal."
  },
  {
   "heading": "Dê a cada capítulo uma mudança",
   "body": "Para ver se um capítulo faz alguma coisa, complete duas frases sobre ele.\n\n- No começo, ela ainda...\n- No fim, ela já não...\n\nAqui estão elas para um capítulo em que Ada, que conserta relógios, mostra à mãe o relógio que foi enterrado com o avô.\n\n- **No começo,** Ada ainda acha que a mãe não sabe.\n- **No fim,** já não acha.\n\nSe você não consegue completar a segunda frase, nada mudou ainda. Talvez você tenha uma descrição linda da oficina, que poderia se mudar para um capítulo em que alguma coisa acontece. Ou a mudança está ali, mas escondida, porque você quis evitar a briga. Deixe a mãe dizer o que tem a dizer.\n\nA mudança pode ser minúscula. Alguém confia um pouco menos numa pessoa. Alguém descobre que o último ônibus já passou. Alguém ri pela primeira vez desde março.\n\nSe você tem três mudanças num capítulo, provavelmente tem três capítulos. É uma boa notícia."
  },
  {
   "heading": "Planeje alguns capítulos à frente, uma linha para cada um",
   "body": "Você não precisa conhecer o livro inteiro. Conhecer os próximos três ou quatro capítulos basta para não andar em círculos. Escreva uma linha para cada um: o que muda e o que perguntamos depois.\n\n1. O menino deixa o relógio com Ada. *Como foi que ele conseguiu o relógio?*\n2. Ada mostra o relógio à mãe, que já sabia que ele tinha sumido. *Desde quando?*\n3. O menino volta, e Ada vai atrás dele. *Onde ele mora?*\n4. Ele mora na casa onde nasceu o avô de Ada. *Quem mais mora lá?*\n\nLeia só as perguntas, de cima para baixo. Elas devem puxar você. Se duas forem a mesma pergunta, talvez um capítulo esteja parado.\n\nHá quem odiaria esta lista e prefere descobrir o que acontece junto com os leitores. Se é o seu caso, escreva a linha depois do capítulo, não antes. Daqui a dez capítulos vai ser bom ter essa lista, porque ninguém mais vai lembrar o que havia no capítulo três, nem mesmo a pessoa que o escreveu."
  },
  {
   "heading": "Comece o capítulo tarde",
   "body": "Entre um capítulo e outro, o tempo pode passar de graça. Você não precisa mostrar a viagem, a noite nem o café da manhã.\n\n**O capítulo anterior terminou assim:** Ada pôs o relógio no bolso e subiu para procurar a mãe.\n\n**Um começo lento:**\n\n> A escada era velha e estreita. Ada subia devagar, pensando no que dizer. A porta da cozinha estava aberta. A mãe estava à mesa, lendo o jornal. “Oi”, disse Ada. “Oi”, disse a mãe.\n\n**Um começo mais adiante:**\n\n> “Guarde isso”, disse a mãe, sem tirar os olhos do jornal. “Antes que eu tenha de ver.”\n\nPulamos a escada e ganhamos uma pergunta. Como é que ela sabe?\n\nTente apagar o primeiro parágrafo, depois o segundo. Pare quando alguma coisa for mesmo fazer falta. Depois confira se, em poucas linhas, dá para saber quem está ali, onde estamos e mais ou menos quando. Um detalhe para cada coisa já basta.\n\nUm começo lento é ótimo quando o que importa é a lentidão. Se o seu personagem tem medo do que está no alto da escada, mostre cada degrau."
  },
  {
   "heading": "Ache o lugar de cortar",
   "body": "Se um capítulo cresceu demais, muitas vezes dá para fazer dois. Procure o momento em que uma pergunta foi respondida e a próxima acabou de aparecer.\n\nAqui está uma cena longa em linhas curtas.\n\n1. Ada põe o relógio na mesa.\n2. A mãe manda guardar.\n3. As duas discutem.\n4. A mãe diz que o túmulo foi aberto em abril.\n5. Ada pergunta quem sabe disso.\n6. A mãe lhe dá uma carta.\n7. Ada lê a carta. É da avó do menino.\n\nOnde você pararia? Depois da linha 3, só tivemos uma discussão. Depois da linha 7, tudo foi contado e podemos ir dormir. Depois da linha 4, uma pergunta foi respondida (ela sabia) e outra muito maior está aberta. E depois da linha 6 há uma carta que ninguém leu ainda.\n\nA 4 e a 6 são boas. A linha 4 é um choque. Quando um capítulo para num choque desses, dizemos que ele termina num cliffhanger, ou gancho. A linha 6 é mais calma e nos deixa alguma coisa nas mãos. Escolha a que combina com o começo do próximo capítulo.\n\nAgora a segunda metade precisa da sua própria pequena forma. Ela começa com uma carta não lida, então já tem uma."
  },
  {
   "heading": "Ritmo: mude o clima de um capítulo para outro",
   "body": "Cinco capítulos assustadores seguidos assustam menos do que dois. A gente se acostuma com tudo. Depois de um capítulo com muito barulho, um tranquilo dá aos leitores tempo de sentir o que aconteceu, e o próximo barulho soa mais alto.\n\nPonha uma palavra ao lado de cada capítulo da sua lista e leia.\n\n- *perseguição, perseguição, discussão, perseguição* pode cansar.\n- *perseguição, sopa, discussão, silêncio* deixa respirar.\n\nCapítulos tranquilos também precisam de uma mudança. No capítulo da sopa, alguém poderia notar que um deles não está comendo.\n\nVocê também pode mudar o tamanho, o lugar, a hora do dia ou quem nos conta. Se todo capítulo começa com alguém acordando e termina com alguém indo dormir, leve um deles para o meio da noite.\n\nNada disso precisa ser planejado. Quando tiver cinco ou seis capítulos, olhe para trás e veja que desenho eles formam. Pode ser que você goste exatamente como está."
  },
  {
   "heading": "Ajude quem passou uma semana longe",
   "body": "Quem lê o seu capítulo na sexta-feira viveu uma semana inteira desde o último. Já esqueceu o nome da tia.\n\nUm resumo no alto é um jeito: *No capítulo anterior, Ada descobriu...* Funciona, e alguns leitores gostam. Você também pode encaixar o lembrete na cena, onde ele faz mais um trabalho.\n\n> Ada virou o relógio. O arranhão ainda estava ao lado do seis, onde ela mesma o tinha feito, e isso ainda era impossível.\n\nNuma frase, lembramos do relógio, que era do avô e que não deveria estar aqui. Vemos também que Ada anda conferindo.\n\nAlgumas outras coisas ajudam.\n\n- Use um nome cedo e diga quem é: “a tia Lena”, uma vez.\n- Comece com aquilo que nos preocupava da última vez.\n- Guarde personagens novos para a segunda metade do capítulo.\n\nOutra pessoa vai achar a sua história daqui a um ano e ler doze capítulos numa noite. Para ela, lembretes curtos dentro da cena pesam menos do que um resumo no alto de cada capítulo."
  },
  {
   "heading": "De quanto em quanto tempo publicar um capítulo?",
   "body": "Escolha um ritmo que você consiga manter. Uma história publicada em partes se chama folhetim ou história em série, e os leitores voltam com mais facilidade quando sabem em que dia vir. Uma vez por semana é comum. De quinze em quinze dias é tão bom quanto, se você conseguir manter, e muito melhor do que todo dia durante oito dias e depois nada até a primavera.\n\nAntes de publicar o primeiro capítulo, tente ter mais dois ou três prontos. Assim um resfriado, uma prova ou uma semana ruim não aparecem. No {{productName}} você pode programar um capítulo para o dia e a hora que escolher, e ele sai enquanto você faz outra coisa.\n\nSe precisar de uma pausa, avise. “Volto no dia 14” é mais gentil do que o silêncio, e a maioria dos leitores espera por uma história de que gosta.\n\nE você não deve um capítulo por semana a ninguém. Se um ritmo faz você ter medo da própria história, vá mais devagar, ou termine tudo primeiro e publique depois. Muitos livros bons foram escritos por gente que não contou a ninguém até o fim."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede que você divida uma cena em dois capítulos. Faça primeiro a sua, se puder. Nesta cena, Nadia vai à casa do baterista porque ele não atende o telefone, e o primeiro show deles é no sábado.\n\n**A cena em linhas:** ela toca a campainha. A mãe do baterista abre e pergunta se ele está com ela. Nadia mente e diz que sim. No quarto dele, as baquetas sumiram. Debaixo da cama há uma passagem de trem para a cidade errada. Ela liga para Jo.\n\n**O corte:** depois da mentira.\n\n> — Graças a Deus — disse a mãe. — Ele está com você?\n>\n> — Está — disse Nadia.\n\n**Por que ali?** Uma pergunta foi respondida: ele não está em casa. Uma maior está aberta, e foi a própria Nadia que piorou as coisas. Se tivéssemos parado na passagem de trem, teríamos uma pista. Aqui temos uma pista e uma consciência pesada.\n\n**Como começa o próximo capítulo:**\n\n> O quarto dele cheirava a laranja.\n>\n> — Ele pediu para eu pegar a jaqueta! — gritou Nadia da escada. Era a terceira coisa que inventava em cinco minutos, e estava ficando boa nisso.\n\nA subida da escada sumiu. Ninguém vai sentir falta dela."
  }
 ],
 "example": {
  "title": "Grandes Esperanças",
  "author": "Charles Dickens",
  "text": "Leia os capítulos de um a quatro, uns quarenta e cinco minutos. Depois de cada um, feche o livro e diga numa frase o que mudou, e numa pergunta o que você quer saber. Depois compare as últimas linhas do capítulo um e do capítulo quatro. Um deixa Pip correr para casa. O outro o apanha na porta.",
  "link": "/s/great-expectations-c617c7"
 },
 "tryIt": {
  "title": "Uma cena, dois capítulos",
  "text": "Pegue uma cena que você escreveu. Se não tiver nenhuma, use duas pessoas que esperam uma terceira.\n\nAnote o que acontece em cinco a oito linhas curtas. Marque cada linha que responde a uma pergunta e cada linha que abre uma. Corte onde as duas se encontram.\n\nDepois escreva as três últimas linhas do primeiro capítulo e as três primeiras do segundo. Pule o que acontece no meio.\n\nSe a cena está num rascunho no {{productName}}, faça da segunda metade um capítulo novo e leia os dois em Prévia.",
  "minutes": 15
 },
 "related": [
  "hooks-at-the-end-of-a-chapter",
  "your-first-chapter",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Que tamanho um capítulo deve ter, e como escrever um?",
  "description": "Que tamanho um capítulo deve ter, com números de quatro clássicos, como dar a ele uma mudança, onde cortar e como publicar toda semana.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum termini un capitol: cârlige și cliffhangere
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'ro', $json${
 "title": "Cum termini un capitol: cârlige și cliffhangere",
 "summary": "Șapte ultime rânduri adevărate, ce ne face să întrebăm fiecare și cum scrii unul al tău.",
 "subtitle": "Ultime rânduri din „Comoara din insulă”, „Dracula”, „Marile speranțe” și „Anne de la Green Gables”, și un capitol terminat în șase feluri.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "Un cârlig la sfârșit de capitol e orice lucru care îl face pe cititor să-l vrea pe următorul. Cliffhangerul e cel mai zgomotos dintre ele: capitolul se oprește în plin pericol sau în plin șoc, înainte să știm cum iese. Există și cârlige mai liniștite, iar cele mai multe povești bune le folosesc mai mult pe acelea.\n\nCa să scrii unul, găsește întrebarea pe care și-o pune cititorul în ultima scenă și oprește-te înainte să răspunzi.\n\nNu e o păcăleală, atâta timp cât vorbești serios. Îi spui cititorului că e pe cale să se întâmple ceva, iar apoi trebuie să faci să se întâmple.",
 "steps": [
  {
   "heading": "Șapte sfârșituri de capitol din cărți celebre",
   "body": "Sunt ultime rânduri adevărate, traduse de noi. Dezvăluie câte puțin din fiecare poveste.\n\n- **O sosire.** Pip fuge spre ușă și dă peste niște soldați cu cătușe. „Aici erai! Hai, mișcă, vino!” ([*Marile speranțe*](/s/great-expectations-c617c7), capitolul 4)\n- **Un secret auzit pe furiș.** „Din cele câteva vorbe am înțeles că viața tuturor oamenilor cinstiți de la bord atârna numai de mine.” ([*Comoara din insulă*](/s/treasure-island-tiquoi), capitolul 10)\n- **O pierdere.** „Cele șapte sute de mii de lire dispăruseră!” (*Comoara din insulă*, capitolul 32)\n- **Un lucru înțeles.** „Castelul e o adevărată închisoare, iar eu sunt prizonier!” ([*Dracula*](/s/dracula-8yjv39), capitolul 2)\n- **O promisiune.** „Mâine ridicăm ancora!” (*Comoara din insulă*, capitolul 7)\n- **Un sunet.** „M-am oprit în ceață să ascult, și pila încă se mai auzea.” (*Marile speranțe*, capitolul 3)\n- **Un sentiment.** „O copilă singură, fără prieteni și flămândă de dragoste a plâns până a adormit.” ([*Anne de la Green Gables*](/s/anne-of-green-gables-agiggc), capitolul 3)\n\nDoar două sau trei dintre ele sunt cliffhangere. Nimeni nu e în pericol când Anne plânge până adoarme, și tot n-o putem lăsa așa."
  },
  {
   "heading": "De ce prinde un cârlig",
   "body": "Oamenilor nu le place să lase ceva neterminat. Dacă un prieten îți spune „n-o să ghicești cu cine m-am întâlnit” și apoi se duce la baie, îl aștepți în fața ușii. Într-o poveste, așteptarea asta se numește suspans.\n\nCa să meargă, trebuie să fie adevărate două lucruri.\n\n- **Știm destul cât să ne pese.** „Deodată s-a auzit o împușcătură” nu face nimic dacă nu știm în cine s-ar putea trage.\n- **Știm care e întrebarea.** O ceață ciudată e o atmosferă. O ceață ciudată în dimineața în care trebuie să plece vaporul e o întrebare.\n\nIată un cârlig care n-are nici una, nici alta.\n\n> Și atunci a văzut ceva ce avea să schimbe totul.\n\nCel care scrie ține mâna peste partea bună și ne spune că e bună. Ia mâna de acolo.\n\n> Plicul fusese deschis și lipit la loc cu un abțibild cu o balenă.\n\nȘtim abțibildul acela, dacă l-am mai întâlnit. Acum avem la ce să ne gândim până vineri."
  },
  {
   "heading": "Un capitol, șase cârlige",
   "body": "În capitolul ăsta, Vlad află că s-a vândut chitara pe care vrea s-o cumpere înapoi și că omul care a luat-o știa de abțibildul de pe ea. De abțibild știe doar fratele lui. Iată șase locuri unde te poți opri.\n\n- **Un șoc.** „Știa de balenă”, a zis proprietara.\n- **O alegere.** Din oraș veneau două trenuri spre casă, iar Vlad mai putea să-l aștepte la gară pe al doilea. Sau putea să nu fie acasă.\n- **O sosire.** Când a cotit pe strada lui, în camera fratelui era lumină.\n- **O promisiune.** „A zis să-ți spun că te așteaptă”, a zis proprietara. „N-a zis unde.”\n- **Un lucru mic care nu e la locul lui.** Cheia de rezervă nu era sub ghiveci.\n- **Un sentiment.** A dus și ultima pâine. La fiecare ușă a zis bună dimineața, și la fiecare ușă i s-a spus ce băiat bun e.\n\nToate vin din aceleași întâmplări. Ce se schimbă e întrebarea cu care plecăm. După alegere ne întrebăm ce o să facă. După cheie ne întrebăm cine e în casă. După pâine ne întrebăm cât mai poate să rabde.\n\nPentru capitolul tău, scrie trei. Primul e de obicei șocul. Cel pe care era cât pe ce să nu-l scrii poate fi mai bun."
  },
  {
   "heading": "Oprește-te cu un pas mai devreme",
   "body": "Poate ai deja un cârlig. Stă ascuns cu câteva rânduri înainte de sfârșit, sub o încheiere cuminte.\n\n> „Știa de balenă”, a zis proprietara.\n>\n> Vlad i-a mulțumit și a ieșit. Era foarte mirat. A mers acasă cu bicicleta, a mâncat și s-a culcat, dar n-a putut să adoarmă multă vreme. Se întreba ce o să se întâmple a doua zi.\n\nTot ce vine după primul rând lasă să iasă aerul. Ziua se termină și pentru noi, iar noi putem dormi chiar dacă el nu poate.\n\nÎncearcă așa. Pune degetul pe ultima propoziție și urcă, propoziție cu propoziție. La fiecare întreabă-te: *dacă s-ar opri aici, ce aș vrea să știu?* Oprește-te unde răspunsul e cel mai limpede.\n\nPlanul capitolului îți arată același lucru de mai departe. În editorul de pe {{productName}}, „Planul capitolului” are o listă de „Scene”. Scrie-le pe ale tale, de exemplu *magazinul*, *proprietara îi spune*, *lumina din fereastră*, *fratele lui*. Termină capitolul înaintea ultimei scene și deschide-l pe următorul cu ea. N-ai pierdut nimic. Ai mutat doar ușa."
  },
  {
   "heading": "Răspunde repede la întrebare, iar răspunsul să coste ceva",
   "body": "Un cârlig e o mică datorie. Dacă următorul capitol începe cu „era doar pisica”, ai plătit cu bani falși, iar data viitoare cititorul nu-ți mai dă nimic pe datorie.\n\nUite ce face Dickens cu soldații. Pip crede că au venit după el. Pe pagina următoare aflăm de ce sunt acolo: au nevoie de fierar ca să repare cătușele. Deci nu e deloc vorba de Pip, și răsuflăm ușurați. Apoi auzim pe cine caută. E chiar omul căruia Pip i-a dat de mâncare, iar acum Pip trebuie să meargă cu soldații să-l găsească.\n\nRăspunsul a fost *nu, dar e mai rău*. E unul dintre cele mai bune răspunsuri. Iată-le și pe celelalte.\n\n- **Da.** E lumină pentru că fratele lui a ajuns acasă.\n- **Da, și...** A ajuns acasă și nu e singur.\n- **Nu, dar...** E doar mama lui, dar ține în mână husa goală a chitarei.\n\nUn simplu *nu* închide subiectul. Dacă găsești unul la începutul capitolului următor, vezi dacă poți adăuga un *dar*."
  },
  {
   "heading": "Folosește cliffhangerele cu măsură",
   "body": "Dacă la sfârșitul fiecărui capitol atârnă cineva de ceva, cititorii nu-și mai fac griji. Au învățat că îi tragi mereu înapoi sus.\n\nAmestecă-le. După un sfârșit zgomotos încearcă unul liniștit, și lasă din când în când câte un capitol să se încheie ca lumea. Cine citește o poveste lungă vrea uneori să fie lăsat jos cu grijă, mai ales după ceva trist.\n\nFă o listă cu felul în care s-au terminat ultimele tale cinci capitole, câte un cuvânt pentru fiecare.\n\n- *șoc, șoc, șoc, sosire, șoc* obosește.\n- *promisiune, șoc, sentiment, lucru mic, alegere* ne ține curioși și în privința sfârșiturilor tale.\n\nCe se întâmplă între ele contează mai mult. Un capitol care ne plictisește zece pagini și se termină cu un țipăt nu aduce pe nimeni înapoi. Un capitol pe care l-am iubit se poate termina cu doi oameni care spală vasele.\n\nUnele cărți mari aproape că n-au cârlige. Lumea citește mai departe pentru că îi place compania."
  },
  {
   "heading": "Cârlige când publici săptămână de săptămână",
   "body": "Dacă îți apar capitolele pe rând, ultimul rând trebuie să țină zile întregi. Se schimbă câteva lucruri.\n\n- **Alege o întrebare despre care se poate vorbi.** „La cine e cheia de rezervă?” îi pune pe cititori să ghicească în comentarii. „O să cadă?” nu, pentru că știm cu toții că n-o să cadă.\n- **Nu te opri în mijlocul unei propoziții.** E amuzant o dată, și doar într-o carte în care poți da pagina.\n- **Spune când vine următorul,** dacă știi. Cu o dată în față se așteaptă mai ușor.\n- **Ai grijă la ultimul capitol dinaintea unei pauze.** Dacă lipsești o lună, încheie ceva. Lasă deschisă întrebarea mare și răspunde-ne la una mai mică.\n\nȘi fii corect când sperii. Dacă un capitol se termină cu cineva în pericol adevărat, gândește-te cine îl citește la unsprezece noaptea. Clasificarea și etichetele de conținut potrivite îi ajută pe oameni să aleagă, iar atunci poți fi oricât de înfricoșător are nevoie povestea ta."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere trei ultime rânduri pentru un capitol. Scrie-le întâi pe ale tale, dacă poți. Aici Ada i-a arătat mamei ei ceasul îngropat odată cu bunicul. Mama ei tocmai a spus că mormântul a fost deschis în aprilie.\n\n**O dezvăluire**\n\n> „Cine ți-a spus?” a întrebat Ada.\n>\n> „Nu mi-a spus nimeni”, a zis mama ei. „Eram acolo.”\n\n**O alegere**\n\n> Mama ei i-a întins o scrisoare. „Poți s-o citești”, a zis, „sau poți să ții la el în continuare.”\n\n**O schimbare liniștită**\n\n> Mama ei s-a întors la ziar. După un timp Ada a văzut că îl ține cu susul în jos.\n\n**Pe care o alegi?** Prima e șocul cel mai puternic, iar acum trebuie găsit un motiv foarte bun pentru ca o mamă să fie într-un cimitir în aprilie. A doua îi dă Adei ceva de făcut, deci capitolul următor începe singur. A treia e cea mai mică și ar putea veni după oricare dintre celelalte.\n\nPână la urmă a rămas a doua, iar ziarul a fost folosit mai devreme în scenă. Un rând pe care nu-l pui la sfârșit își găsește adesea un loc bun în altă parte."
  }
 ],
 "example": {
  "title": "Dracula",
  "author": "Bram Stoker",
  "text": "Citește primele două capitole cu creionul în mână. Capitolul unu se termină în fața unui castel întunecat, iar capitolul doi, cu descoperirea că toate ușile sunt încuiate. Scrie întrebarea de la fiecare oprire. Uită-te apoi cât din capitolul doi e conversație politicoasă și de ce îți vine totuși să te uiți în spate.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Trei ultime rânduri",
  "text": "Ia un capitol pe care l-ai scris sau unul pe care urmează să-l scrii. Scrie trei ultime rânduri pentru el:\n\n- o dezvăluire: un lucru nou care schimbă ce credeam\n- o alegere: cineva trebuie să hotărască, iar noi ne oprim înainte s-o facă\n- o schimbare liniștită: ceva mic nu mai e cum era\n\nSub fiecare scrie întrebarea cu care ar pleca un cititor. Scrie apoi primul rând din capitolul următor pentru cel care îți place cel mai mult. Dacă vine ușor, ți-ai găsit cârligul.\n\nPăstrează-le pe celelalte două lângă planul capitolului, pe {{productName}}. Poate se potrivesc la un capitol de mai târziu.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum termini un capitol: cârlige și cliffhangere, cu exemple",
  "description": "Cum termini un capitol cu un cârlig sau un cliffhanger: șapte ultime rânduri din cărți celebre, un capitol terminat în șase feluri și un exercițiu.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så avslutar du ett kapitel: krokar och cliffhangers
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'sv', $json${
 "title": "Så avslutar du ett kapitel: krokar och cliffhangers",
 "summary": "Sju riktiga sista rader, vad var och en får oss att undra och hur du skriver en egen.",
 "subtitle": "Sista rader ur Skattkammarön, Dracula, Lysande utsikter och Anne på Grönkulla, och ett kapitel som slutar på sex sätt.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "En krok i slutet av ett kapitel är vad som helst som får läsaren att vilja ha nästa. En cliffhanger är den mest högljudda sorten: kapitlet slutar mitt i faran eller chocken, innan vi vet hur det går. Det finns stillsammare krokar, och de flesta bra berättelser använder fler av dem.\n\nFör att skriva en letar du upp frågan som läsaren ställer sig i sista scenen och slutar innan du svarar på den.\n\nDet är inget knep, så länge du menar det. Du säger till läsaren att något är på väg att hända, och sedan måste du se till att det händer.",
 "steps": [
  {
   "heading": "Sju kapitelslut från kända böcker",
   "body": "Det här är riktiga sista rader, i vår översättning. De avslöjar lite av varje berättelse.\n\n- **Någon kommer.** Pip springer mot dörren och möter soldater med handbojor. ”Där är du ju, rappa på, kom nu!” ([*Lysande utsikter*](/s/great-expectations-c617c7), kapitel 4)\n- **En hemlighet som någon råkar höra.** ”Av de få orden förstod jag att alla hederliga mäns liv ombord hängde på mig ensam.” ([*Skattkammarön*](/s/treasure-island-tiquoi), kapitel 10)\n- **En förlust.** ”De sjuhundratusen punden var borta!” (*Skattkammarön*, kapitel 32)\n- **En insikt.** ”Slottet är ett riktigt fängelse, och jag är fånge!” ([*Dracula*](/s/dracula-8yjv39), kapitel 2)\n- **Ett löfte.** ”Vi seglar i morgon!” (*Skattkammarön*, kapitel 7)\n- **Ett ljud.** ”Jag stannade i dimman och lyssnade, och filen hördes fortfarande.” (*Lysande utsikter*, kapitel 3)\n- **En känsla.** ”Ett ensamt barn utan vänner, med ett hjärta som hungrade, grät sig till sömns.” ([*Anne på Grönkulla*](/s/anne-of-green-gables-agiggc), kapitel 3)\n\nBara två eller tre av dem är cliffhangers. Ingen är i fara när Anne gråter sig till sömns, och ändå kan vi inte lämna henne där."
  },
  {
   "heading": "Därför fungerar en krok",
   "body": "Människor tycker inte om att lämna något halvfärdigt. Om en vän säger ”du anar inte vem jag såg” och sedan går på toaletten, står du kvar utanför dörren. I en berättelse kallas den väntan spänning.\n\nFör att det ska ske måste två saker stämma.\n\n- **Vi vet tillräckligt för att bry oss.** ”Plötsligt hördes ett skott” gör ingenting om vi inte vet vem som kan bli träffad.\n- **Vi vet vad frågan är.** En konstig dimma är en stämning. En konstig dimma samma morgon som båten måste ge sig av är en fråga.\n\nHär är en krok som saknar båda.\n\n> Och då såg han något som skulle förändra allt.\n\nDen som skriver håller handen över det bästa och säger till oss att det är bra. Ta bort handen.\n\n> Kuvertet hade öppnats och klistrats igen med ett klistermärke av en val.\n\nVi känner till det klistermärket, om vi har sett det förut. Nu har vi något att fundera på till fredag."
  },
  {
   "heading": "Ett kapitel, sex krokar",
   "body": "I det här kapitlet får Milo veta att gitarren som han vill köpa tillbaka har sålts, och att köparen kände till klistermärket med valen på den. Det är bara hans bror som vet om klistermärket. Här är sex ställen att sluta på.\n\n- **En chock.** ”Han kände till valen”, sa ägaren.\n- **Ett val.** Två tåg gick hem från stan, och Milo hann fortfarande möta det andra. Eller så kunde han låta bli att vara hemma.\n- **Någon kommer.** När han svängde in på sin gata lyste det i broderns rum.\n- **Ett löfte.** ”Jag skulle hälsa att han väntar”, sa ägaren. ”Han sa inte var.”\n- **En liten sak som är fel.** Reservnyckeln låg inte under krukan.\n- **En känsla.** Han delade ut det sista brödet. Vid varje dörr sa han god morgon, och vid varje dörr sa de vilken fin pojke han var.\n\nAlla kommer ur samma händelser. Det som ändras är frågan vi tar med oss. Efter valet undrar vi vad han ska göra. Efter reservnyckeln undrar vi vem som är där inne. Efter brödet undrar vi hur länge han står ut.\n\nSkriv tre till ditt eget kapitel. Den första är oftast chocken. Den som du nästan lät bli att skriva ner kan vara bättre."
  },
  {
   "heading": "Sluta ett steg tidigare",
   "body": "Du kanske redan har en krok. Den gömmer sig några rader före slutet, under en prydlig liten avrundning.\n\n> ”Han kände till valen”, sa ägaren.\n>\n> Milo tackade henne och gick ut. Han var mycket förvånad. Han cyklade hem, åt middag och gick och lade sig, men han kunde inte somna på länge. Han undrade vad som skulle hända i morgon.\n\nAllt efter första raden släpper ut luften. Dagen tar slut för oss också, och vi kan somna även om han inte kan det.\n\nProva det här. Sätt fingret på sista meningen och flytta det uppåt, en mening i taget. Fråga vid var och en: *om det slutade här, vad skulle jag vilja veta?* Sluta där svaret är tydligast.\n\nEn plan över kapitlet visar samma sak på längre håll. I redigeraren på {{productName}} har ”Plan för kapitlet” en lista med ”Scener”. Skriv ner dina, till exempel *affären*, *ägaren berättar*, *ljuset i fönstret*, *hans bror*. Sluta kapitlet före sista scenen och öppna nästa kapitel med den. Du har inte förlorat något. Du har bara flyttat dörren."
  },
  {
   "heading": "Svara snart på frågan, och låt svaret kosta något",
   "body": "En krok är en liten skuld. Om nästa kapitel börjar med ”det var bara katten” har du betalat med falska pengar, och nästa gång lånar läsaren inte ut något.\n\nSe vad Dickens gör med soldaterna. Pip tror att de har kommit för att ta honom. På nästa sida får vi veta varför de är där: de behöver smeden för att laga handbojorna. Det handlar alltså inte alls om Pip, och vi andas ut. Sedan får vi höra vem de letar efter. Det är mannen som Pip har gett mat, och nu måste Pip gå med soldaterna för att hitta honom.\n\nSvaret var *nej, men det är värre*. Det är ett av de bästa svaren som finns. Här är de andra.\n\n- **Ja.** Det lyser för att hans bror är hemma.\n- **Ja, och ...** Han är hemma, och han är inte ensam.\n- **Nej, men ...** Det är bara mamma, men hon håller i det tomma gitarrfodralet.\n\nEtt rent *nej* stänger ämnet. Hittar du ett i början av nästa kapitel, se om du kan lägga till ett *men*."
  },
  {
   "heading": "Var sparsam med cliffhangers",
   "body": "Om varje kapitel slutar med att någon hänger och dinglar slutar läsarna oroa sig. De har lärt sig att du alltid drar upp folk igen.\n\nBlanda dem. Prova ett stilla slut efter ett högljutt, och låt ett kapitel avslutas ordentligt då och då. Den som läser en lång berättelse vill ibland bli försiktigt nedsläppt på marken, särskilt efter något sorgligt.\n\nGör en lista över hur dina fem senaste kapitel slutade, ett ord för varje.\n\n- *chock, chock, chock, någon kommer, chock* blir tröttsamt.\n- *löfte, chock, känsla, liten sak, val* gör oss nyfikna även på hur du avslutar kapitel.\n\nDet som händer däremellan betyder mer. Ett kapitel som tråkar ut oss i tio sidor och sedan slutar med ett skrik får ingen att komma tillbaka. Ett kapitel vi älskade kan sluta med två personer som diskar.\n\nEn del stora böcker använder knappt några krokar alls. Folk läser vidare för att de trivs i sällskapet."
  },
  {
   "heading": "Krokar när du publicerar vecka för vecka",
   "body": "Om dina kapitel kommer ut ett i taget måste sista raden räcka i flera dagar. Några saker ändras.\n\n- **Välj en fråga som går att prata om.** ”Vem har reservnyckeln?” får läsare att gissa i kommentarerna. ”Kommer han att falla?” gör inte det, för alla vet att han inte gör det.\n- **Sluta inte mitt i en mening.** Det är roligt en gång, och bara i en bok där man kan vända blad.\n- **Säg när nästa kommer,** om du vet. Det är lättare att vänta med ett datum.\n- **Var noga med sista kapitlet före ett uppehåll.** Ska du vara borta i en månad, avsluta något. Lämna den stora frågan öppen och ge oss svar på en mindre.\n\nOch var schyst när du skräms. Om ett kapitel slutar med någon i verklig fara, tänk på vem som läser det klockan elva på kvällen. Rätt åldersgräns och innehållsmärkning hjälper folk att välja, och sedan kan du vara så skrämmande som berättelsen kräver."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "I övningen nedanför skriver du tre sista rader till ett kapitel. Skriv dina egna först, om du kan. I det här har Ada visat sin mamma klockan som begravdes med hennes morfar. Mamma har just sagt att graven öppnades i april.\n\n**Ett avslöjande**\n\n> ”Vem har berättat det för dig?” frågade Ada.\n>\n> ”Ingen har berättat det”, sa mamma. ”Jag var där.”\n\n**Ett val**\n\n> Mamma höll fram ett brev. ”Du kan läsa det”, sa hon, ”eller så kan du fortsätta tycka om honom.”\n\n**En stillsam förändring**\n\n> Mamma återgick till sin tidning. Efter en stund såg Ada att hon höll den upp och ner.\n\n**Vilken ska det bli?** Den första är den starkaste chocken, och nu behövs ett mycket bra skäl till att en mamma är på en kyrkogård i april. Den andra ger Ada något att göra, så nästa kapitel börjar av sig självt. Den tredje är minst och kan komma efter någon av de andra.\n\nDet blev den andra, och tidningen fick komma in tidigare i scenen. En rad som inte får stå sist hittar ofta en bra plats någon annanstans."
  }
 ],
 "example": {
  "title": "Dracula",
  "author": "Bram Stoker",
  "text": "Läs de två första kapitlen med en penna i handen. Kapitel ett slutar framför ett mörkt slott, och kapitel två med upptäckten att varje dörr är låst. Skriv ner frågan vid varje slut. Titta sedan på hur stor del av kapitel två som är artig konversation, och varför du ändå vill se dig om över axeln.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Tre sista rader",
  "text": "Ta ett kapitel som du har skrivit, eller ett som du snart ska skriva. Skriv tre sista rader till det:\n\n- ett avslöjande: ett nytt faktum som ändrar det vi trodde\n- ett val: någon måste bestämma sig, och vi slutar innan det sker\n- en stillsam förändring: något litet är inte som förut\n\nSkriv under var och en frågan som läsaren skulle ta med sig. Skriv sedan första raden i nästa kapitel för den du tycker bäst om. Kommer den lätt har du hittat din krok.\n\nSpara de andra två vid planen för kapitlet på {{productName}}. De kanske passar i ett senare kapitel.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Så avslutar du ett kapitel: krokar och cliffhangers, med exempel",
  "description": "Så avslutar du ett kapitel med en krok eller en cliffhanger: sju sista rader ur kända böcker, ett kapitel som slutar på sex sätt och en övning.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik avslutter du et kapittel: kroker og cliffhangere
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'nb', $json${
 "title": "Slik avslutter du et kapittel: kroker og cliffhangere",
 "summary": "Sju ekte siste linjer, hva hver av dem får oss til å lure på, og hvordan du skriver en selv.",
 "subtitle": "Siste linjer fra Skatten på sjørøverøya, Dracula, Store forventninger og Anne fra Bjørkely, og ett kapittel som slutter på seks måter.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "En krok på slutten av et kapittel er alt som får leseren til å ville ha det neste. En cliffhanger er den mest høylytte typen: Kapittelet stopper midt i faren eller sjokket, før vi vet hvordan det går. Det finnes stillere kroker, og de fleste gode fortellinger bruker flere av dem.\n\nFor å skrive en finner du spørsmålet leseren stiller seg i den siste scenen, og stopper før du svarer på det.\n\nDet er ikke noe triks, så lenge du mener det. Du sier til leseren at noe er i ferd med å skje, og så må du sørge for at det skjer.",
 "steps": [
  {
   "heading": "Sju kapittelslutter fra kjente bøker",
   "body": "Dette er ekte siste linjer, i vår oversettelse. De røper litt av hver fortelling.\n\n- **Noen kommer.** Pip løper mot døra og møter soldater med håndjern. «Der er du jo, få opp farten, kom igjen!» ([*Store forventninger*](/s/great-expectations-c617c7), kapittel 4)\n- **En hemmelighet noen overhører.** «Av de få ordene forsto jeg at livet til alle de hederlige mennene om bord avhang av meg alene.» ([*Skatten på sjørøverøya*](/s/treasure-island-tiquoi), kapittel 10)\n- **Et tap.** «De sju hundre tusen pundene var borte!» (*Skatten på sjørøverøya*, kapittel 32)\n- **Noe som går opp for noen.** «Slottet er et ekte fengsel, og jeg er fange!» ([*Dracula*](/s/dracula-8yjv39), kapittel 2)\n- **Et løfte.** «Vi seiler i morgen!» (*Skatten på sjørøverøya*, kapittel 7)\n- **En lyd.** «Jeg stanset i tåka for å lytte, og filen var fortsatt i gang.» (*Store forventninger*, kapittel 3)\n- **En følelse.** «Et ensomt barn uten venner, med et hjerte som sultet, gråt seg i søvn.» ([*Anne fra Bjørkely*](/s/anne-of-green-gables-agiggc), kapittel 3)\n\nBare to eller tre av dem er cliffhangere. Ingen er i fare når Anne gråter seg i søvn, og likevel klarer vi ikke å forlate henne der."
  },
  {
   "heading": "Hvorfor en krok virker",
   "body": "Folk liker ikke å la noe være uferdig. Hvis en venn sier «du gjetter aldri hvem jeg så» og så går på do, blir du stående utenfor døra. I en fortelling kalles den ventingen spenning.\n\nFor at det skal skje, må to ting stemme.\n\n- **Vi vet nok til å bry oss.** «Plutselig smalt det et skudd» gjør ingenting hvis vi ikke vet hvem som kan bli truffet.\n- **Vi vet hva spørsmålet er.** En merkelig tåke er en stemning. En merkelig tåke den morgenen båten må dra, er et spørsmål.\n\nHer er en krok som mangler begge deler.\n\n> Og da så han noe som skulle forandre alt.\n\nDen som skriver, holder hånden over det beste og sier til oss at det er bra. Ta bort hånden.\n\n> Konvolutten var blitt åpnet og lukket igjen med et klistremerke av en hval.\n\nVi kjenner det klistremerket, hvis vi har sett det før. Nå har vi noe å tenke på til fredag."
  },
  {
   "heading": "Ett kapittel, seks kroker",
   "body": "I dette kapittelet får Milo vite at gitaren han vil kjøpe tilbake, er solgt, og at kjøperen visste om klistremerket på den. Det er bare broren hans som vet om klistremerket. Her er seks steder å stoppe.\n\n- **Et sjokk.** «Han visste om hvalen», sa eieren.\n- **Et valg.** Det gikk to tog hjem fra byen, og Milo kunne fortsatt rekke å møte det andre. Eller han kunne være ute.\n- **Noen kommer.** Da han svingte inn i gata si, lyste det på rommet til broren.\n- **Et løfte.** «Jeg skulle hilse og si at han venter», sa eieren. «Han sa ikke hvor.»\n- **En liten ting som er feil.** Reservenøkkelen lå ikke under blomsterpotta.\n- **En følelse.** Han leverte det siste brødet. Ved hver dør sa han god morgen, og ved hver dør sa de at han var en snill gutt.\n\nAlle kommer fra de samme hendelsene. Det som endrer seg, er spørsmålet vi tar med oss. Etter valget lurer vi på hva han kommer til å gjøre. Etter reservenøkkelen lurer vi på hvem som er der inne. Etter brødet lurer vi på hvor lenge han holder det ut.\n\nSkriv tre til ditt eget kapittel. Den første er som regel sjokket. Den du nesten lot være å skrive ned, kan være bedre."
  },
  {
   "heading": "Stopp ett steg tidligere",
   "body": "Kanskje du allerede har en krok. Den gjemmer seg noen linjer før slutten, under en pen liten avrunding.\n\n> «Han visste om hvalen», sa eieren.\n>\n> Milo takket henne og gikk ut. Han var veldig overrasket. Han syklet hjem, spiste middag og la seg, men han fikk ikke sove på lenge. Han lurte på hva som ville skje i morgen.\n\nAlt etter den første linjen slipper ut lufta. Dagen tar slutt for oss også, og vi får sove selv om han ikke gjør det.\n\nPrøv dette. Sett fingeren på den siste setningen og flytt den oppover, én setning om gangen. Spør ved hver av dem: *Hvis det stoppet her, hva ville jeg lurt på?* Stopp der svaret er tydeligst.\n\nEn plan over kapittelet viser deg det samme på lengre avstand. I redigeringen på {{productName}} har «Plan for dette kapittelet» en liste over «Scener». Skriv ned dine, for eksempel *butikken*, *eieren forteller det*, *lyset i vinduet*, *broren hans*. Avslutt kapittelet før den siste scenen, og åpne det neste med den. Du har ikke mistet noe. Du har bare flyttet døra."
  },
  {
   "heading": "Svar snart på spørsmålet, og la svaret koste noe",
   "body": "En krok er en liten gjeld. Hvis neste kapittel begynner med «det var bare katten», har du betalt med falske penger, og neste gang låner ikke leseren deg noe.\n\nSe hva Dickens gjør med soldatene. Pip tror at de har kommet for å ta ham. På neste side får vi vite hvorfor de er der: De trenger smeden til å reparere håndjernene. Så det handler ikke om Pip i det hele tatt, og vi puster ut. Så får vi høre hvem de leter etter. Det er mannen Pip har gitt mat, og nå må Pip gå sammen med soldatene for å finne ham.\n\nSvaret var *nei, men det er verre*. Det er et av de beste svarene som finnes. Her er de andre.\n\n- **Ja.** Det lyser fordi broren er hjemme.\n- **Ja, og ...** Han er hjemme, og han er ikke alene.\n- **Nei, men ...** Det er bare moren, men hun holder den tomme gitarkassen.\n\nEt rent *nei* lukker saken. Finner du et i begynnelsen av neste kapittel, så se om du kan legge til et *men*."
  },
  {
   "heading": "Vær sparsom med cliffhangere",
   "body": "Hvis hvert kapittel slutter med at noen henger og dingler, slutter leserne å bekymre seg. De har lært at du alltid drar folk opp igjen.\n\nBland dem. Prøv en stille slutt etter en høylytt, og la et kapittel avsluttes ordentlig av og til. Den som leser en lang fortelling, vil noen ganger settes forsiktig ned, særlig etter noe trist.\n\nLag en liste over hvordan de fem siste kapitlene dine sluttet, ett ord til hvert.\n\n- *sjokk, sjokk, sjokk, noen kommer, sjokk* blir slitsomt.\n- *løfte, sjokk, følelse, liten ting, valg* gjør oss nysgjerrige også på hvordan du avslutter kapitlene.\n\nDet som skjer imellom, betyr mer. Et kapittel som kjeder oss i ti sider og så slutter med et skrik, får ingen til å komme tilbake. Et kapittel vi elsket, kan slutte med to mennesker som tar oppvasken.\n\nNoen store bøker bruker nesten ikke kroker i det hele tatt. Folk leser videre fordi de liker selskapet."
  },
  {
   "heading": "Kroker når du publiserer uke for uke",
   "body": "Hvis kapitlene dine kommer ut ett om gangen, må den siste linjen vare i flere dager. Noen ting endrer seg.\n\n- **Velg et spørsmål det går an å snakke om.** «Hvem har reservenøkkelen?» får leserne til å gjette i kommentarene. «Kommer han til å falle?» gjør det ikke, for vi vet alle at han ikke gjør det.\n- **Ikke stopp midt i en setning.** Det er morsomt én gang, og bare i en bok der du kan bla om.\n- **Si når det neste kommer,** hvis du vet det. Det er lettere å vente med en dato.\n- **Vær nøye med det siste kapittelet før en pause.** Hvis du skal være borte i en måned, så avslutt noe. La det store spørsmålet stå åpent, og gi oss svaret på et mindre.\n\nOg vær grei når du skremmer. Hvis et kapittel slutter med noen i virkelig fare, så tenk på hvem som leser det klokka elleve om kvelden. Riktig aldersgrense og innholdsmerking hjelper folk å velge, og da kan du være så skremmende som fortellingen trenger."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "I øvelsen nedenfor skriver du tre siste linjer til ett kapittel. Skriv dine egne først, hvis du kan. I dette har Ada vist moren sin klokka som ble begravd sammen med bestefaren. Moren har nettopp sagt at graven ble åpnet i april.\n\n**En avsløring**\n\n> «Hvem har fortalt deg det?» spurte Ada.\n>\n> «Ingen har fortalt meg det», sa moren. «Jeg var der.»\n\n**Et valg**\n\n> Moren rakte fram et brev. «Du kan lese det», sa hun, «eller du kan fortsette å være glad i ham.»\n\n**En stille forandring**\n\n> Moren vendte tilbake til avisen. Etter en stund så Ada at hun holdt den opp ned.\n\n**Hvilken blir det?** Den første er det sterkeste sjokket, og nå trengs det en veldig god grunn til at en mor er på en kirkegård i april. Den andre gir Ada noe å gjøre, så neste kapittel begynner av seg selv. Den tredje er minst og kan komme etter hvilken som helst av de andre.\n\nDet ble den andre, og avisen fikk komme inn tidligere i scenen. En linje du ikke bruker på slutten, finner ofte en god plass et annet sted."
  }
 ],
 "example": {
  "title": "Dracula",
  "author": "Bram Stoker",
  "text": "Les de to første kapitlene med en blyant i hånden. Kapittel én slutter foran et mørkt slott, og kapittel to med oppdagelsen av at alle dører er låst. Skriv ned spørsmålet ved hver slutt. Se så hvor mye av kapittel to som er høflig samtale, og hvorfor du likevel får lyst til å se deg over skulderen.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Tre siste linjer",
  "text": "Ta et kapittel du har skrevet, eller et du snart skal skrive. Skriv tre siste linjer til det:\n\n- en avsløring: én ny opplysning som endrer det vi trodde\n- et valg: Noen må bestemme seg, og vi stopper før de gjør det\n- en stille forandring: Noe lite er ikke som det var\n\nSkriv under hver av dem spørsmålet leseren ville tatt med seg. Skriv så den første linjen i neste kapittel for den du liker best. Kommer den lett, har du funnet kroken din.\n\nTa vare på de to andre ved planen for kapittelet på {{productName}}. Kanskje de passer i et senere kapittel.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Slik avslutter du et kapittel: kroker og cliffhangere, med eksempler",
  "description": "Slik avslutter du et kapittel med en krok eller en cliffhanger: sju siste linjer fra kjente bøker, ett kapittel med seks slutter og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan slutter du et kapitel: kroge og cliffhangere
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'da', $json${
 "title": "Sådan slutter du et kapitel: kroge og cliffhangere",
 "summary": "Syv rigtige sidste linjer, hvad hver af dem får os til at spørge om, og hvordan du selv skriver en.",
 "subtitle": "Sidste linjer fra Skatteøen, Dracula, Store forventninger og Anne fra Grønnebakken, og ét kapitel, der slutter på seks måder.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "En krog i slutningen af et kapitel er alt det, der får læseren til at ville have det næste. En cliffhanger er den mest højlydte slags: Kapitlet standser midt i faren eller chokket, før vi ved, hvordan det går. Der findes mere stille kroge, og de fleste gode fortællinger bruger flere af dem.\n\nNår du vil skrive en, finder du det spørgsmål, læseren stiller sig i den sidste scene, og holder op, før du svarer på det.\n\nDet er ikke et trick, så længe du mener det. Du siger til læseren, at der er noget på vej, og så skal du sørge for, at det sker.",
 "steps": [
  {
   "heading": "Syv kapitelslutninger fra kendte bøger",
   "body": "Det her er rigtige sidste linjer, i vores oversættelse. De røber lidt af hver fortælling.\n\n- **Nogen kommer.** Pip løber hen mod døren og møder soldater med håndjern. »Der er du jo, lad det nu gå lidt kvikt, kom så!« ([*Store forventninger*](/s/great-expectations-c617c7), kapitel 4)\n- **En hemmelighed, nogen overhører.** »Af de få ord forstod jeg, at alle de hæderlige mænds liv om bord afhang af mig alene.« ([*Skatteøen*](/s/treasure-island-tiquoi), kapitel 10)\n- **Et tab.** »De syv hundrede tusind pund var væk!« (*Skatteøen*, kapitel 32)\n- **Noget, der går op for nogen.** »Slottet er et regulært fængsel, og jeg er fange!« ([*Dracula*](/s/dracula-8yjv39), kapitel 2)\n- **Et løfte.** »Vi sejler i morgen!« (*Skatteøen*, kapitel 7)\n- **En lyd.** »Jeg standsede i tågen for at lytte, og filen var stadig i gang.« (*Store forventninger*, kapitel 3)\n- **En følelse.** »Et ensomt barn uden venner, med et hjerte, der sultede, græd sig i søvn.« ([*Anne fra Grønnebakken*](/s/anne-of-green-gables-agiggc), kapitel 3)\n\nKun to eller tre af dem er cliffhangere. Ingen er i fare, når Anne græder sig i søvn, og alligevel kan vi ikke forlade hende der."
  },
  {
   "heading": "Hvorfor en krog virker",
   "body": "Mennesker kan ikke lide at efterlade noget halvfærdigt. Hvis en ven siger »du gætter aldrig, hvem jeg så« og så går på toilettet, bliver du stående uden for døren. I en fortælling kaldes den venten spænding.\n\nFor at det kan ske, skal to ting være på plads.\n\n- **Vi ved nok til, at det betyder noget for os.** »Pludselig lød der et skud« gør ingenting, hvis vi ikke ved, hvem der kan blive ramt.\n- **Vi ved, hvad spørgsmålet er.** En mærkelig tåge er en stemning. En mærkelig tåge den morgen, hvor båden skal sejle, er et spørgsmål.\n\nHer er en krog, der mangler begge dele.\n\n> Og så fik han øje på noget, der ville forandre alt.\n\nDen, der skriver, holder hånden over det gode og siger til os, at det er godt. Tag hånden væk.\n\n> Kuverten var blevet åbnet og lukket igen med et klistermærke af en hval.\n\nVi kender det klistermærke, hvis vi har mødt det før. Nu har vi noget at tænke på til fredag."
  },
  {
   "heading": "Ét kapitel, seks kroge",
   "body": "I dette kapitel får Milo at vide, at den guitar, han vil købe tilbage, er solgt, og at køberen kendte til klistermærket på den. Det er kun hans bror, der kender til klistermærket. Her er seks steder at standse.\n\n- **Et chok.** »Han kendte til hvalen,« sagde ejeren.\n- **Et valg.** Der kørte to tog hjem fra byen, og Milo kunne stadig nå at møde det andet. Eller han kunne være ude.\n- **Nogen kommer.** Da han drejede ind i sin gade, var der lys på hans brors værelse.\n- **Et løfte.** »Jeg skulle hilse og sige, at han venter,« sagde ejeren. »Han sagde ikke hvor.«\n- **En lille ting, der er forkert.** Ekstranøglen lå ikke under urtepotten.\n- **En følelse.** Han afleverede det sidste brød. Ved hver dør sagde han godmorgen, og ved hver dør sagde de, hvor flink en dreng han var.\n\nDe kommer alle sammen af de samme begivenheder. Det, der skifter, er det spørgsmål, vi tager med os. Efter valget spørger vi, hvad han vil gøre. Efter ekstranøglen spørger vi, hvem der er derinde. Efter brødet spørger vi, hvor længe han kan holde det ud.\n\nSkriv tre til dit eget kapitel. Den første er som regel chokket. Den, du næsten lod være med at skrive ned, kan være bedre."
  },
  {
   "heading": "Hold op ét skridt tidligere",
   "body": "Måske har du allerede en krog. Den gemmer sig nogle linjer før slutningen under en pæn lille afrunding.\n\n> »Han kendte til hvalen,« sagde ejeren.\n>\n> Milo takkede hende og gik ud. Han var meget overrasket. Han cyklede hjem, spiste aftensmad og gik i seng, men han kunne ikke falde i søvn i lang tid. Han spekulerede på, hvad der ville ske i morgen.\n\nAlt efter den første linje lukker luften ud. Dagen er slut for os også, og vi kan sove, selv om han ikke kan.\n\nPrøv det her. Sæt fingeren på den sidste sætning, og flyt den opad, én sætning ad gangen. Spørg ved hver af dem: *Hvis det sluttede her, hvad ville jeg så gerne vide?* Hold op der, hvor svaret er tydeligst.\n\nEn plan over kapitlet viser dig det samme på større afstand. Når du skriver på {{productName}}, har »Plan for dette kapitel« en liste med »Scener«. Skriv dine ned, for eksempel *butikken*, *ejeren fortæller ham det*, *lyset i vinduet*, *hans bror*. Slut kapitlet før den sidste scene, og åbn det næste kapitel med den. Du har ikke mistet noget. Du har kun flyttet døren."
  },
  {
   "heading": "Svar snart på spørgsmålet, og lad svaret koste noget",
   "body": "En krog er en lille gæld. Hvis næste kapitel begynder med »det var bare katten«, har du betalt med falske penge, og næste gang låner læseren dig ikke noget.\n\nSe, hvad Dickens gør med soldaterne. Pip tror, at de er kommet efter ham. På næste side får vi at vide, hvorfor de er der: De har brug for smeden til at reparere håndjernene. Så det handler slet ikke om Pip, og vi ånder ud. Så hører vi, hvem de leder efter. Det er den mand, Pip har givet mad, og nu må Pip gå med soldaterne ud for at finde ham.\n\nSvaret var *nej, men det er værre*. Det er et af de bedste svar, der findes. Her er de andre.\n\n- **Ja.** Lyset er tændt, fordi hans bror er hjemme.\n- **Ja, og ...** Han er hjemme, og han er ikke alene.\n- **Nej, men ...** Det er bare hans mor, men hun står med den tomme guitarkasse.\n\nEt rent *nej* lukker emnet. Finder du et i begyndelsen af dit næste kapitel, så se, om du kan sætte et *men* på."
  },
  {
   "heading": "Spar på cliffhangerne",
   "body": "Hvis hvert kapitel slutter med, at nogen hænger og dingler, holder læserne op med at være bekymrede. De har lært, at du altid trækker folk op igen.\n\nBland dem. Prøv en stille slutning efter en højlydt, og lad et kapitel slutte ordentligt af og til. Den, der læser en lang fortælling, vil nogle gange gerne sættes forsigtigt ned, især efter noget sørgeligt.\n\nLav en liste over, hvordan dine sidste fem kapitler sluttede, ét ord til hvert.\n\n- *chok, chok, chok, nogen kommer, chok* bliver trættende.\n- *løfte, chok, følelse, lille ting, valg* gør os også nysgerrige på, hvordan du slutter kapitler.\n\nDet, der sker ind imellem, betyder mere. Et kapitel, der keder os i ti sider og så slutter med et skrig, får ingen til at komme tilbage. Et kapitel, vi elskede, kan slutte med to mennesker, der vasker op.\n\nNogle store bøger bruger næsten ingen kroge. Folk læser videre, fordi de kan lide selskabet."
  },
  {
   "heading": "Kroge, når du publicerer uge for uge",
   "body": "Hvis dine kapitler kommer ét ad gangen, skal din sidste linje holde i flere dage. Et par ting ændrer sig.\n\n- **Vælg et spørgsmål, man kan tale om.** »Hvem har ekstranøglen?« får læserne til at gætte i kommentarerne. »Falder han ned?« gør ikke, for vi ved alle sammen, at det gør han ikke.\n- **Hold ikke op midt i en sætning.** Det er sjovt én gang, og kun i en bog, hvor man kan vende siden.\n- **Sig, hvornår det næste kommer,** hvis du ved det. Det er nemmere at vente med en dato.\n- **Vær omhyggelig med det sidste kapitel før en pause.** Hvis du skal være væk i en måned, så afslut noget. Lad det store spørgsmål stå åbent, og giv os svaret på et mindre.\n\nOg vær fair, når du skræmmer. Hvis et kapitel slutter med nogen i virkelig fare, så tænk på, hvem der læser det klokken elleve om aftenen. Den rigtige aldersgrænse og de rigtige indholdsmærker hjælper folk med at vælge, og så kan du være så uhyggelig, som din fortælling har brug for."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "I øvelsen herunder skriver du tre sidste linjer til ét kapitel. Skriv dine egne først, hvis du kan. I det her har Ada vist sin mor det ur, der blev begravet sammen med hendes morfar. Hendes mor har lige sagt, at graven blev åbnet i april.\n\n**En afsløring**\n\n> »Hvem har fortalt dig det?« spurgte Ada.\n>\n> »Det er der ingen, der har fortalt mig,« sagde hendes mor. »Jeg var der.«\n\n**Et valg**\n\n> Hendes mor rakte hende et brev. »Du kan læse det,« sagde hun, »eller du kan blive ved med at holde af ham.«\n\n**En stille forandring**\n\n> Hendes mor vendte tilbage til sin avis. Efter et stykke tid så Ada, at hun holdt den på hovedet.\n\n**Hvilken bliver det?** Den første er det stærkeste chok, og nu skal der være en rigtig god grund til, at en mor er på en kirkegård i april. Den anden giver Ada noget at gøre, så næste kapitel begynder af sig selv. Den tredje er den mindste og kan komme efter hver af de to andre.\n\nDet blev den anden, og avisen kom ind tidligere i scenen. En linje, du ikke bruger til sidst, finder tit en god plads et andet sted."
  }
 ],
 "example": {
  "title": "Dracula",
  "author": "Bram Stoker",
  "text": "Læs de første to kapitler med en blyant i hånden. Kapitel et slutter foran et mørkt slot, og kapitel to med opdagelsen af, at alle døre er låst. Skriv spørgsmålet ned ved hver slutning. Se så, hvor meget af kapitel to der er høflig samtale, og hvorfor du alligevel får lyst til at se dig over skulderen.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Tre sidste linjer",
  "text": "Tag et kapitel, du har skrevet, eller et, du snart skal skrive. Skriv tre sidste linjer til det:\n\n- en afsløring: én ny oplysning, der ændrer det, vi troede\n- et valg: Nogen skal beslutte sig, og vi holder op, før de gør det\n- en stille forandring: Noget lille er ikke, som det var\n\nSkriv under hver af dem det spørgsmål, en læser ville tage med sig. Skriv så den første linje i næste kapitel til den, du bedst kan lide. Kommer den let, har du fundet din krog.\n\nGem de to andre ved planen for kapitlet på {{productName}}. Måske passer de til et senere kapitel.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Sådan slutter du et kapitel: kroge og cliffhangere, med eksempler",
  "description": "Sådan slutter du et kapitel med en krog eller en cliffhanger: syv sidste linjer fra kendte bøger, ét kapitel med seks slutninger og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Ein Kapitel beenden: Haken und Cliffhanger
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'de', $json${
 "title": "Ein Kapitel beenden: Haken und Cliffhanger",
 "summary": "Sieben echte letzte Zeilen, welche Frage jede in uns weckt und wie du selbst eine schreibst.",
 "subtitle": "Letzte Zeilen aus „Die Schatzinsel“, „Dracula“, „Große Erwartungen“ und „Anne auf Green Gables“, und ein Kapitel mit sechs verschiedenen Schlüssen.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "Ein Haken am Ende eines Kapitels ist alles, was Leser Lust auf das nächste macht. Ein Cliffhanger ist die lauteste Sorte: Das Kapitel bricht mitten in der Gefahr oder im Schock ab, bevor wir wissen, wie es ausgeht. Es gibt leisere Haken, und die meisten guten Geschichten verwenden mehr von denen.\n\nUm einen zu schreiben, such die Frage, die man sich beim Lesen der letzten Szene stellt, und hör auf, bevor du sie beantwortest.\n\nDas ist kein Trick, solange du es ernst meinst. Du sagst den Lesern, dass gleich etwas passiert, und dann musst du es auch passieren lassen.",
 "steps": [
  {
   "heading": "Sieben Kapitelschlüsse aus berühmten Büchern",
   "body": "Das sind echte letzte Zeilen, von uns übersetzt. Sie verraten ein bisschen von jeder Geschichte.\n\n- **Jemand kommt.** Pip rennt zur Tür und trifft auf Soldaten mit Handschellen. „Da bist du ja, mach schnell, komm!“ ([*Große Erwartungen*](/s/great-expectations-c617c7), Kapitel 4)\n- **Ein belauschtes Geheimnis.** „Aus diesen wenigen Worten verstand ich, dass das Leben aller ehrlichen Männer an Bord allein von mir abhing.“ ([*Die Schatzinsel*](/s/treasure-island-tiquoi), Kapitel 10)\n- **Ein Verlust.** „Die siebenhunderttausend Pfund waren weg!“ (*Die Schatzinsel*, Kapitel 32)\n- **Eine Erkenntnis.** „Das Schloss ist ein wahres Gefängnis, und ich bin ein Gefangener!“ ([*Dracula*](/s/dracula-8yjv39), Kapitel 2)\n- **Ein Versprechen.** „Morgen stechen wir in See!“ (*Die Schatzinsel*, Kapitel 7)\n- **Ein Geräusch.** „Ich blieb im Nebel stehen und horchte, und die Feile war immer noch zu hören.“ (*Große Erwartungen*, Kapitel 3)\n- **Ein Gefühl.** „Ein einsames Kind ohne Freunde, mit einem hungrigen Herzen, weinte sich in den Schlaf.“ ([*Anne auf Green Gables*](/s/anne-of-green-gables-agiggc), Kapitel 3)\n\nNur zwei oder drei davon sind Cliffhanger. Niemand ist in Gefahr, wenn Anne sich in den Schlaf weint, und trotzdem können wir sie dort nicht allein lassen."
  },
  {
   "heading": "Warum ein Haken wirkt",
   "body": "Menschen lassen ungern etwas unfertig. Wenn jemand sagt „Du rätst nie, wen ich gesehen habe“ und dann auf die Toilette geht, bleibst du vor der Tür stehen. In einer Geschichte heißt dieses Warten Spannung.\n\nDamit das passiert, müssen zwei Dinge stimmen.\n\n- **Wir wissen genug, damit es uns nahegeht.** „Plötzlich fiel ein Schuss“ bewirkt nichts, wenn wir nicht wissen, wen er treffen könnte.\n- **Wir wissen, was die Frage ist.** Ein seltsamer Nebel ist eine Stimmung. Ein seltsamer Nebel an dem Morgen, an dem das Schiff ablegen muss, ist eine Frage.\n\nHier ist ein Haken, dem beides fehlt.\n\n> Und dann sah er etwas, das alles verändern würde.\n\nHier hält uns jemand die Hand vor das Beste und sagt, dass es gut ist. Nimm die Hand weg.\n\n> Der Umschlag war geöffnet und mit einem Wal-Aufkleber wieder verschlossen worden.\n\nDiesen Aufkleber kennen wir, wenn er schon einmal vorkam. Jetzt haben wir bis Freitag etwas zum Nachdenken."
  },
  {
   "heading": "Ein Kapitel, sechs Haken",
   "body": "In diesem Kapitel erfährt Milo, dass die Gitarre, die er zurückkaufen will, verkauft ist, und dass der Käufer von dem Aufkleber darauf wusste. Von dem Aufkleber weiß nur sein Bruder. Hier sind sechs Stellen zum Aufhören.\n\n- **Ein Schock.** „Er wusste von dem Wal“, sagte die Besitzerin.\n- **Eine Wahl.** Aus der Stadt fuhren zwei Züge nach Hause, und Milo konnte es noch zum zweiten schaffen und am Bahnsteig warten. Oder er konnte einfach nicht da sein.\n- **Jemand kommt.** Als er in seine Straße einbog, brannte im Zimmer seines Bruders Licht.\n- **Ein Versprechen.** „Ich soll dir ausrichten, dass er wartet“, sagte die Besitzerin. „Wo, hat er nicht gesagt.“\n- **Eine Kleinigkeit, die nicht stimmt.** Der Ersatzschlüssel lag nicht unter dem Blumentopf.\n- **Ein Gefühl.** Er lieferte das letzte Brot aus. An jeder Tür sagte er Guten Morgen, und an jeder Tür sagten sie, was für ein guter Junge er sei.\n\nSie stammen alle aus denselben Ereignissen. Was sich ändert, ist die Frage, die wir mitnehmen. Nach der Wahl fragen wir, was er tun wird. Nach dem Ersatzschlüssel fragen wir, wer im Haus ist. Nach dem Brot fragen wir, wie lange er das noch aushält.\n\nSchreib für dein eigenes Kapitel drei. Der erste ist meistens der Schock. Der, den du fast nicht aufgeschrieben hättest, ist vielleicht besser."
  },
  {
   "heading": "Hör einen Schritt früher auf",
   "body": "Vielleicht hast du schon einen Haken. Er versteckt sich ein paar Zeilen vor dem Ende, unter einem ordentlichen kleinen Abschluss.\n\n> „Er wusste von dem Wal“, sagte die Besitzerin.\n>\n> Milo bedankte sich und ging hinaus. Er war sehr überrascht. Er fuhr nach Hause, aß zu Abend und ging ins Bett, aber er konnte lange nicht einschlafen. Er fragte sich, was morgen passieren würde.\n\nAlles nach der ersten Zeile lässt die Luft heraus. Der Tag ist auch für uns zu Ende, und wir können schlafen, auch wenn er es nicht kann.\n\nVersuch das hier. Leg den Finger auf den letzten Satz und geh Satz für Satz nach oben. Frag dich bei jedem: *Wenn hier Schluss wäre, was würde ich wissen wollen?* Hör dort auf, wo die Antwort am klarsten ist.\n\nEin Plan des Kapitels zeigt dir dasselbe aus größerer Entfernung. Im Editor auf {{productName}} hat „Plan für dieses Kapitel“ eine Liste mit „Szenen“. Schreib deine auf, zum Beispiel *der Laden*, *die Besitzerin erzählt es ihm*, *das Licht im Fenster*, *sein Bruder*. Beende das Kapitel vor der letzten Szene und fang das nächste mit ihr an. Du hast nichts verloren. Du hast nur die Tür versetzt."
  },
  {
   "heading": "Antworte bald, und lass die Antwort etwas kosten",
   "body": "Ein Haken ist eine kleine Schuld. Wenn das nächste Kapitel mit „es war nur die Katze“ anfängt, hast du mit Falschgeld bezahlt, und beim nächsten Mal leihen dir die Leser nichts mehr.\n\nSchau, was Dickens mit den Soldaten macht. Pip glaubt, dass sie seinetwegen gekommen sind. Auf der nächsten Seite erfahren wir, warum sie da sind: Sie brauchen den Schmied, damit er die Handschellen repariert. Es geht also gar nicht um Pip, und wir atmen auf. Dann hören wir, wen sie suchen. Es ist der Mann, dem Pip zu essen gebracht hat, und jetzt muss Pip mit den Soldaten losgehen, um ihn zu finden.\n\nDie Antwort war *nein, aber es ist schlimmer*. Das ist eine der besten Antworten, die es gibt. Hier sind die anderen.\n\n- **Ja.** Das Licht brennt, weil sein Bruder zu Hause ist.\n- **Ja, und ...** Er ist zu Hause, und er ist nicht allein.\n- **Nein, aber ...** Es ist nur seine Mutter, aber sie hält den leeren Gitarrenkoffer in der Hand.\n\nEin einfaches *Nein* beendet das Thema. Wenn du am Anfang deines nächsten Kapitels eins findest, schau, ob du ein *Aber* anhängen kannst."
  },
  {
   "heading": "Geh sparsam mit Cliffhangern um",
   "body": "Wenn am Ende jedes Kapitels jemand irgendwo hängt, machen sich die Leser keine Sorgen mehr. Sie haben gelernt, dass du die Leute immer wieder hochziehst.\n\nMisch die Schlüsse. Versuch nach einem lauten einen leisen, und lass ein Kapitel ab und zu richtig zu Ende gehen. Wer eine lange Geschichte liest, möchte manchmal sanft abgesetzt werden, vor allem nach etwas Traurigem.\n\nMach eine Liste, wie deine letzten fünf Kapitel aufgehört haben, je ein Wort.\n\n- *Schock, Schock, Schock, Ankunft, Schock* wird ermüdend.\n- *Versprechen, Schock, Gefühl, Kleinigkeit, Wahl* hält uns auch bei der Frage in Atem, wie du Kapitel beendest.\n\nWas dazwischen passiert, zählt mehr. Ein Kapitel, das uns zehn Seiten lang langweilt und dann mit einem Schrei endet, bringt niemanden zurück. Ein Kapitel, das wir geliebt haben, darf mit zwei Leuten beim Abwaschen enden.\n\nManche großen Bücher kommen fast ohne Haken aus. Man liest weiter, weil man die Gesellschaft mag."
  },
  {
   "heading": "Haken, wenn du Woche für Woche veröffentlichst",
   "body": "Wenn deine Kapitel einzeln erscheinen, muss deine letzte Zeile tagelang halten. Ein paar Dinge ändern sich.\n\n- **Wähl eine Frage, über die man reden kann.** Bei „Wer hat den Ersatzschlüssel?“ wird in den Kommentaren geraten. Bei „Wird er abstürzen?“ nicht, denn wir wissen alle, dass er es nicht tut.\n- **Hör nicht mitten im Satz auf.** Das ist einmal lustig, und nur in einem Buch, in dem man umblättern kann.\n- **Sag, wann das nächste kommt,** wenn du es weißt. Mit einem Datum wartet es sich leichter.\n- **Achte besonders auf das letzte Kapitel vor einer Pause.** Wenn du einen Monat weg bist, bring etwas zu Ende. Lass die große Frage offen und gib uns die Antwort auf eine kleinere.\n\nUnd sei fair, wenn du Angst machst. Wenn am Ende eines Kapitels jemand in echter Gefahr ist, denk daran, wer das abends um elf liest. Die richtige Altersfreigabe und die richtigen Inhaltshinweise helfen den Leuten bei der Wahl, und dann darfst du so unheimlich sein, wie deine Geschichte es braucht."
  },
  {
   "heading": "Eine mögliche Lösung der Übung",
   "body": "In der Übung unten schreibst du drei letzte Zeilen für ein Kapitel. Schreib zuerst deine eigenen, wenn du kannst. In diesem hier hat Ada ihrer Mutter die Uhr gezeigt, die mit ihrem Großvater begraben wurde. Die Mutter hat gerade gesagt, dass das Grab im April geöffnet wurde.\n\n**Eine Enthüllung**\n\n> „Wer hat dir das erzählt?“, fragte Ada.\n>\n> „Niemand hat es mir erzählt“, sagte ihre Mutter. „Ich war dabei.“\n\n**Eine Wahl**\n\n> Ihre Mutter hielt ihr einen Brief hin. „Du kannst ihn lesen“, sagte sie, „oder du kannst Opa weiter liebhaben.“\n\n**Eine leise Veränderung**\n\n> Ihre Mutter wandte sich wieder der Zeitung zu. Nach einer Weile sah Ada, dass sie sie verkehrt herum hielt.\n\n**Welche soll es sein?** Die erste ist der stärkste Schock, und jetzt braucht es einen sehr guten Grund, warum eine Mutter im April auf einem Friedhof ist. Die zweite gibt Ada etwas zu tun, also fängt das nächste Kapitel von selbst an. Die dritte ist die kleinste und könnte auf jede der beiden anderen folgen.\n\nEs wurde die zweite, und die Zeitung kam schon früher in der Szene vor. Eine Zeile, die du am Ende nicht verwendest, findet oft anderswo einen guten Platz."
  }
 ],
 "example": {
  "title": "Dracula",
  "author": "Bram Stoker",
  "text": "Lies die ersten zwei Kapitel mit einem Stift in der Hand. Kapitel eins endet vor einem dunklen Schloss und Kapitel zwei mit der Entdeckung, dass jede Tür verschlossen ist. Schreib bei jedem Schluss die Frage auf. Schau dann, wie viel von Kapitel zwei höfliches Gespräch ist und warum du dich trotzdem umdrehen möchtest.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Drei letzte Zeilen",
  "text": "Nimm ein Kapitel, das du geschrieben hast, oder eins, das du bald schreibst. Schreib drei letzte Zeilen dafür:\n\n- eine Enthüllung: eine neue Tatsache, die verändert, was wir dachten\n- eine Wahl: Jemand muss sich entscheiden, und wir hören vorher auf\n- eine leise Veränderung: Etwas Kleines ist nicht mehr wie vorher\n\nSchreib unter jede die Frage, die man beim Lesen mitnimmt. Schreib dann zu der, die dir am besten gefällt, die erste Zeile des nächsten Kapitels. Wenn sie leicht kommt, hast du deinen Haken gefunden.\n\nHeb die anderen zwei beim Plan des Kapitels auf {{productName}} auf. Vielleicht passen sie zu einem späteren Kapitel.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ein Kapitel beenden: Haken und Cliffhanger, mit Beispielen",
  "description": "Ein Kapitel mit einem Haken oder Cliffhanger beenden: sieben letzte Zeilen aus berühmten Büchern, ein Kapitel mit sechs Schlüssen und eine Übung.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Finir un chapitre : accroches et cliffhangers
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'fr', $json${
 "title": "Finir un chapitre : accroches et cliffhangers",
 "summary": "Sept vraies dernières phrases, la question que chacune nous laisse et comment écrire la tienne.",
 "subtitle": "Des dernières phrases de L’Île au trésor, Dracula, Les Grandes Espérances et Anne… la maison aux pignons verts, et un chapitre terminé de six façons.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "Une accroche de fin de chapitre, c’est tout ce qui donne envie de lire le suivant. Le cliffhanger est la plus bruyante : le chapitre s’arrête en plein danger ou en plein choc, avant qu’on sache comment ça tourne. Il existe des accroches plus calmes, et la plupart des bonnes histoires en utilisent davantage.\n\nPour en écrire une, trouve la question que le lecteur se pose dans la dernière scène, et arrête-toi avant d’y répondre.\n\nCe n’est pas une ruse, tant que tu es sincère. Tu dis au lecteur qu’il va se passer quelque chose, et ensuite il faut que ça se passe.",
 "steps": [
  {
   "heading": "Sept fins de chapitre tirées de livres célèbres",
   "body": "Ce sont de vraies dernières phrases, traduites par nos soins. Elles dévoilent un peu de chaque histoire.\n\n- **Une arrivée.** Pip court vers la porte et tombe sur des soldats avec des menottes. « Te voilà ! Allez, dépêche-toi, viens ! » ([*Les Grandes Espérances*](/s/great-expectations-c617c7), chapitre 4)\n- **Un secret surpris.** « À ces quelques mots, je compris que la vie de tous les honnêtes gens à bord dépendait de moi seul. » ([*L’Île au trésor*](/s/treasure-island-tiquoi), chapitre 10)\n- **Une perte.** « Les sept cent mille livres avaient disparu ! » (*L’Île au trésor*, chapitre 32)\n- **Une chose comprise.** « Le château est une véritable prison, et je suis prisonnier ! » ([*Dracula*](/s/dracula-8yjv39), chapitre 2)\n- **Une promesse.** « Nous prenons la mer demain ! » (*L’Île au trésor*, chapitre 7)\n- **Un bruit.** « Je m’arrêtai dans la brume pour écouter, et la lime allait toujours. » (*Les Grandes Espérances*, chapitre 3)\n- **Un sentiment.** « Une enfant seule, sans amis, le cœur affamé, s’endormit à force de pleurer. » ([*Anne… la maison aux pignons verts*](/s/anne-of-green-gables-agiggc), chapitre 3)\n\nSeules deux ou trois d’entre elles sont des cliffhangers. Personne n’est en danger quand Anne s’endort en pleurant, et pourtant on ne peut pas la laisser là."
  },
  {
   "heading": "Pourquoi une accroche marche",
   "body": "On n’aime pas laisser quelque chose d’inachevé. Si un ami te dit « tu ne devineras jamais qui j’ai vu », puis part aux toilettes, tu attends derrière la porte. Dans une histoire, cette attente s’appelle le suspense.\n\nPour que ça marche, il faut deux choses.\n\n- **On en sait assez pour que ça nous touche.** « Soudain, un coup de feu retentit » ne fait rien si on ne sait pas qui pourrait être touché.\n- **On sait quelle est la question.** Une brume étrange, c’est une atmosphère. Une brume étrange le matin où le bateau doit partir, c’est une question.\n\nVoici une accroche qui n’a ni l’un ni l’autre.\n\n> Et alors il a vu quelque chose qui allait tout changer.\n\nLa personne qui écrit cache le meilleur avec sa main et nous assure que c’est bon. Enlève la main.\n\n> L’enveloppe avait été ouverte, puis refermée avec un autocollant de baleine.\n\nOn connaît cet autocollant, si on l’a déjà croisé. Maintenant, on a de quoi réfléchir jusqu’à vendredi."
  },
  {
   "heading": "Un chapitre, six accroches",
   "body": "Dans ce chapitre, Milo apprend que la guitare qu’il veut racheter a été vendue, et que l’acheteur était au courant pour l’autocollant. Seul son frère est au courant pour l’autocollant. Voici six endroits où s’arrêter.\n\n- **Un choc.** « Il était au courant pour la baleine », a dit la patronne.\n- **Un choix.** Deux trains revenaient de la ville, et Milo pouvait encore aller attendre le second à la gare. Ou bien il pouvait ne pas être à la maison.\n- **Une arrivée.** Quand il a tourné dans sa rue, il y avait de la lumière dans la chambre de son frère.\n- **Une promesse.** « Il m’a chargée de te dire qu’il t’attend, a dit la patronne. Il n’a pas dit où. »\n- **Une petite chose qui cloche.** La clé de secours n’était plus sous le pot de fleurs.\n- **Un sentiment.** Il a livré le dernier pain. À chaque porte il a dit bonjour, et à chaque porte on lui a dit quel bon garçon il était.\n\nElles viennent toutes des mêmes événements. Ce qui change, c’est la question qu’on emporte. Après le choix, on se demande ce qu’il va faire. Après la clé, on se demande qui est à l’intérieur. Après le pain, on se demande combien de temps il va tenir.\n\nPour ton propre chapitre, écris-en trois. La première est en général le choc. Celle que tu as failli ne pas noter est peut-être meilleure."
  },
  {
   "heading": "Arrête-toi un pas plus tôt",
   "body": "Tu as peut-être déjà une accroche. Elle se cache quelques lignes avant la fin, sous une petite conclusion bien propre.\n\n> « Il était au courant pour la baleine », a dit la patronne.\n>\n> Milo l’a remerciée et il est sorti. Il était très surpris. Il est rentré à vélo, il a dîné et il s’est couché, mais il a mis longtemps à s’endormir. Il se demandait ce qui allait se passer le lendemain.\n\nTout ce qui suit la première phrase laisse l’air s’échapper. La journée se termine pour nous aussi, et nous, on arrive à dormir, même si lui n’y arrive pas.\n\nEssaie ceci. Pose le doigt sur la dernière phrase et remonte, une phrase à la fois. À chacune, demande-toi : *si ça s’arrêtait ici, qu’est-ce que j’aurais envie de savoir ?* Arrête-toi là où la réponse est la plus claire.\n\nUn plan du chapitre te montre la même chose de plus loin. Dans l’éditeur de {{productName}}, « Plan de ce chapitre » a une liste de « Scènes ». Note les tiennes, par exemple *le magasin*, *la patronne le lui dit*, *la lumière à la fenêtre*, *son frère*. Termine le chapitre avant la dernière scène, et ouvre le suivant avec elle. Tu n’as rien perdu. Tu as seulement déplacé la porte."
  },
  {
   "heading": "Réponds vite à la question, et que la réponse coûte quelque chose",
   "body": "Une accroche est une petite dette. Si le chapitre suivant commence par « ce n’était que le chat », tu as payé en fausse monnaie, et la prochaine fois le lecteur ne te prêtera plus rien.\n\nRegarde ce que Dickens fait des soldats. Pip croit qu’ils sont venus pour lui. À la page suivante, on apprend pourquoi ils sont là : ils ont besoin du forgeron pour réparer les menottes. Il ne s’agit donc pas du tout de Pip, et on respire. Puis on entend qui ils cherchent. C’est l’homme que Pip a nourri, et maintenant Pip doit partir avec les soldats pour le retrouver.\n\nLa réponse était *non, mais c’est pire*. C’est l’une des meilleures réponses qui soient. Voici les autres.\n\n- **Oui.** Il y a de la lumière parce que son frère est rentré.\n- **Oui, et...** Il est rentré, et il n’est pas seul.\n- **Non, mais...** Ce n’est que sa mère, mais elle tient l’étui à guitare vide.\n\nUn simple *non* clôt le sujet. Si tu en trouves un au début du chapitre suivant, vois si tu peux ajouter un *mais*."
  },
  {
   "heading": "N’abuse pas des cliffhangers",
   "body": "Si chaque chapitre finit avec quelqu’un suspendu dans le vide, les lecteurs cessent de s’inquiéter. Ils ont appris que tu remontes toujours les gens.\n\nMélange-les. Après une fin bruyante, essaie une fin calme, et laisse de temps en temps un chapitre se terminer pour de bon. Quand on lit une longue histoire, on aime parfois qu’on nous repose en douceur, surtout après quelque chose de triste.\n\nFais une liste de la fin de tes cinq derniers chapitres, un mot pour chacun.\n\n- *choc, choc, choc, arrivée, choc* finit par lasser.\n- *promesse, choc, sentiment, petite chose, choix* nous tient en haleine jusque dans ta façon de finir les chapitres.\n\nCe qui se passe entre les deux compte davantage. Un chapitre qui nous ennuie pendant dix pages puis finit sur un cri ne fait revenir personne. Un chapitre qu’on a adoré peut finir sur deux personnes qui font la vaisselle.\n\nCertains grands livres n’ont presque aucune accroche. On continue à lire parce qu’on s’y sent en bonne compagnie."
  },
  {
   "heading": "Les accroches quand tu publies semaine après semaine",
   "body": "Si tes chapitres sortent un par un, ta dernière phrase doit tenir plusieurs jours. Quelques petites choses changent.\n\n- **Choisis une question dont on peut parler.** « Qui a la clé de secours ? » donne envie de deviner dans les commentaires. « Va-t-il tomber ? » non, parce qu’on sait tous qu’il ne tombera pas.\n- **Ne t’arrête pas au milieu d’une phrase.** C’est drôle une fois, et seulement dans un livre où on peut tourner la page.\n- **Dis quand vient le suivant,** si tu le sais. Avec une date, on attend mieux.\n- **Soigne le dernier chapitre avant une pause.** Si tu pars un mois, termine quelque chose. Laisse la grande question ouverte et réponds à une plus petite.\n\nEt joue franc jeu avec la peur. Si un chapitre finit avec quelqu’un en vrai danger, pense à qui le lit à onze heures du soir. La bonne classification par âge et les bons avertissements aident les gens à choisir, et alors tu peux faire aussi peur que ton histoire le demande."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande trois dernières phrases pour un chapitre. Écris d’abord les tiennes, si tu peux. Dans celui-ci, Ada a montré à sa mère la montre enterrée avec son grand-père. Sa mère vient de dire que la tombe a été ouverte en avril.\n\n**Une révélation**\n\n> — Qui te l’a dit ? a demandé Ada.\n>\n> — Personne ne me l’a dit, a répondu sa mère. J’étais là.\n\n**Un choix**\n\n> Sa mère lui a tendu une lettre. « Tu peux la lire, a-t-elle dit, ou tu peux continuer à l’aimer, ton grand-père. »\n\n**Un changement discret**\n\n> Sa mère s’est remise à son journal. Au bout d’un moment, Ada a vu qu’elle le tenait à l’envers.\n\n**Laquelle choisir ?** La première est le choc le plus fort, et il faut maintenant une très bonne raison pour qu’une mère se trouve dans un cimetière en avril. La deuxième donne à Ada quelque chose à faire, donc le chapitre suivant commence tout seul. La troisième est la plus petite, et elle pourrait suivre l’une ou l’autre.\n\nC’est la deuxième qui est restée, et le journal a servi plus tôt dans la scène. Une phrase que tu n’utilises pas à la fin trouve souvent une bonne place ailleurs."
  }
 ],
 "example": {
  "title": "Dracula",
  "author": "Bram Stoker",
  "text": "Lis les deux premiers chapitres avec un crayon. Le chapitre un finit devant un château sombre, et le chapitre deux sur la découverte que toutes les portes sont fermées à clé. Note la question à chaque arrêt. Regarde ensuite combien de place prend la conversation polie dans le chapitre deux, et pourquoi tu as quand même envie de regarder derrière toi.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Trois dernières phrases",
  "text": "Prends un chapitre que tu as écrit, ou un que tu vas bientôt écrire. Écris-lui trois dernières phrases :\n\n- une révélation : un fait nouveau qui change ce qu’on croyait\n- un choix : quelqu’un doit décider, et on s’arrête avant\n- un changement discret : une petite chose n’est plus comme avant\n\nSous chacune, note la question qu’un lecteur emporterait. Écris ensuite la première phrase du chapitre suivant pour celle que tu préfères. Si elle vient facilement, tu as trouvé ton accroche.\n\nGarde les deux autres avec le plan du chapitre sur {{productName}}. Elles iront peut-être à un autre chapitre.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Finir un chapitre : accroches et cliffhangers, avec exemples",
  "description": "Finir un chapitre par une accroche ou un cliffhanger : sept dernières phrases de livres célèbres, un chapitre terminé de six façons et un exercice.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo terminar un capítulo: ganchos y cliffhangers
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'es', $json${
 "title": "Cómo terminar un capítulo: ganchos y cliffhangers",
 "summary": "Siete últimas frases de verdad, qué pregunta nos deja cada una y cómo escribir la tuya.",
 "subtitle": "Últimas frases de La isla del tesoro, Drácula, Grandes esperanzas y Ana de las Tejas Verdes, y un capítulo terminado de seis maneras.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "Un gancho al final de un capítulo es cualquier cosa que da ganas de leer el siguiente. El cliffhanger es el más ruidoso: el capítulo se corta en pleno peligro o en plena sorpresa, antes de que sepamos cómo sale. Hay ganchos más tranquilos, y la mayoría de las buenas historias usan más de esos.\n\nPara escribir uno, encuentra la pregunta que se hace quien lee la última escena y termina antes de responderla.\n\nNo es un truco, siempre que vaya en serio. Le dices a quien lee que algo está a punto de pasar, y después tienes que hacer que pase.",
 "steps": [
  {
   "heading": "Siete finales de capítulo de libros famosos",
   "body": "Son últimas frases de verdad, en traducción nuestra. Cuentan un poco de cada historia.\n\n- **Una llegada.** Pip corre hacia la puerta y se topa con soldados que llevan unas esposas. “¡Aquí estás! ¡Date prisa, vamos!” ([*Grandes esperanzas*](/s/great-expectations-c617c7), capítulo 4)\n- **Un secreto oído a escondidas.** “Por esas pocas palabras comprendí que la vida de todos los hombres honrados de a bordo dependía solo de mí”. ([*La isla del tesoro*](/s/treasure-island-tiquoi), capítulo 10)\n- **Una pérdida.** “¡Las setecientas mil libras habían desaparecido!” (*La isla del tesoro*, capítulo 32)\n- **Algo que se comprende.** “¡El castillo es una verdadera prisión, y yo soy un prisionero!” ([*Drácula*](/s/dracula-8yjv39), capítulo 2)\n- **Una promesa.** “¡Zarpamos mañana!” (*La isla del tesoro*, capítulo 7)\n- **Un sonido.** “Me detuve en la niebla a escuchar, y la lima seguía sonando”. (*Grandes esperanzas*, capítulo 3)\n- **Un sentimiento.** “Una niña sola, sin amigos y con hambre de cariño, lloró hasta quedarse dormida”. ([*Ana de las Tejas Verdes*](/s/anne-of-green-gables-agiggc), capítulo 3)\n\nSolo dos o tres de ellas son cliffhangers. Nadie está en peligro cuando Ana llora hasta dormirse, y aun así no podemos dejarla ahí."
  },
  {
   "heading": "Por qué funciona un gancho",
   "body": "No nos gusta dejar nada a medias. Si alguien te dice “no te imaginas a quién he visto” y luego se va al baño, te quedas esperando delante de la puerta. En una historia, esa espera se llama suspense.\n\nPara que eso ocurra, tienen que cumplirse dos cosas.\n\n- **Sabemos lo suficiente para que nos importe.** “De pronto sonó un disparo” no hace nada si no sabemos a quién podría darle.\n- **Sabemos cuál es la pregunta.** Una niebla extraña es un ambiente. Una niebla extraña la mañana en que tiene que salir el barco es una pregunta.\n\nAquí hay un gancho que no tiene ni lo uno ni lo otro.\n\n> Y entonces vio algo que lo cambiaría todo.\n\nQuien escribe tapa lo bueno con la mano y nos dice que es bueno. Quita la mano.\n\n> Habían abierto el sobre y lo habían vuelto a cerrar con una pegatina de una ballena.\n\nConocemos esa pegatina, si ya ha salido antes. Ahora tenemos algo en que pensar hasta el viernes."
  },
  {
   "heading": "Un capítulo, seis ganchos",
   "body": "En este capítulo, Milo se entera de que la guitarra que quiere volver a comprar está vendida, y de que el comprador sabía lo de la pegatina. Lo de la pegatina solo lo sabe su hermano. Aquí tienes seis lugares donde terminar.\n\n- **Una sorpresa.** “Sabía lo de la ballena”, dijo la dueña.\n- **Una decisión.** Había dos trenes de vuelta desde la ciudad, y Milo todavía podía ir a la estación a esperar el segundo. O podía no estar en casa.\n- **Una llegada.** Cuando dobló la esquina de su calle, había luz en el cuarto de su hermano.\n- **Una promesa.** “Me pidió que te dijera que te espera”, dijo la dueña. “No dijo dónde”.\n- **Una cosa pequeña que no encaja.** La llave de repuesto no estaba debajo de la maceta.\n- **Un sentimiento.** Entregó el último pan. En cada puerta dijo buenos días, y en cada puerta le dijeron lo buen chico que era.\n\nTodos salen de los mismos hechos. Lo que cambia es la pregunta que nos llevamos. Después de la decisión, nos preguntamos qué hará. Después de la llave, quién está dentro. Después del pan, cuánto tiempo más podrá aguantar.\n\nPara tu propio capítulo, escribe tres. El primero suele ser la sorpresa. El que casi no anotaste puede ser mejor."
  },
  {
   "heading": "Termina un paso antes",
   "body": "Quizá ya tienes un gancho. Se esconde unas líneas antes del final, debajo de un cierre muy ordenado.\n\n> “Sabía lo de la ballena”, dijo la dueña.\n>\n> Milo le dio las gracias y salió. Estaba muy sorprendido. Volvió a casa en bicicleta, cenó y se acostó, pero tardó mucho en dormirse. Se preguntaba qué pasaría al día siguiente.\n\nTodo lo que viene después de la primera línea deja escapar el aire. El día se acaba también para nosotros, y nosotros sí podemos dormir aunque él no pueda.\n\nPrueba esto. Pon el dedo en la última frase y sube, una frase cada vez. En cada una pregúntate: *si terminara aquí, ¿qué querría saber?* Detente donde la respuesta sea más clara.\n\nUn plan del capítulo te enseña lo mismo desde más lejos. En el editor de {{productName}}, “Plan de este capítulo” tiene una lista de “Escenas”. Anota las tuyas, por ejemplo *la tienda*, *la dueña se lo cuenta*, *la luz en la ventana*, *su hermano*. Termina el capítulo antes de la última escena y abre el siguiente con ella. No has perdido nada. Solo has cambiado la puerta de sitio."
  },
  {
   "heading": "Responde pronto, y que la respuesta cueste algo",
   "body": "Un gancho es una pequeña deuda. Si el capítulo siguiente empieza con “era solo el gato”, has pagado con dinero falso, y la próxima vez nadie te prestará nada.\n\nMira lo que hace Dickens con los soldados. Pip cree que han venido a buscarlo a él. En la página siguiente sabemos por qué están allí: necesitan al herrero para que arregle las esposas. Así que no tiene nada que ver con Pip, y respiramos. Luego oímos a quién buscan. Es el hombre al que Pip dio de comer, y ahora Pip tiene que ir con los soldados a buscarlo.\n\nLa respuesta era *no, pero es peor*. Es una de las mejores respuestas que hay. Aquí están las otras.\n\n- **Sí.** Hay luz porque su hermano está en casa.\n- **Sí, y...** Está en casa, y no está solo.\n- **No, pero...** Es solo su madre, pero tiene en las manos la funda vacía de la guitarra.\n\nUn simple *no* cierra el tema. Si encuentras uno al principio del capítulo siguiente, mira si puedes añadir un *pero*."
  },
  {
   "heading": "Usa pocos cliffhangers",
   "body": "Si cada capítulo termina con alguien colgando de algo, los lectores dejan de preocuparse. Han aprendido que siempre vuelves a subir a la gente.\n\nMézclalos. Después de un final ruidoso, prueba uno tranquilo, y deja que de vez en cuando un capítulo se cierre del todo. Quien lee una historia larga agradece que a veces lo dejen en el suelo con cuidado, sobre todo después de algo triste.\n\nHaz una lista de cómo terminaron tus últimos cinco capítulos, una palabra para cada uno.\n\n- *sorpresa, sorpresa, sorpresa, llegada, sorpresa* acaba cansando.\n- *promesa, sorpresa, sentimiento, cosa pequeña, decisión* nos mantiene en vilo también sobre tu manera de terminar.\n\nLo que pasa en medio importa más. Un capítulo que nos aburre diez páginas y termina con un grito no hace volver a nadie. Un capítulo que nos encantó puede terminar con dos personas lavando los platos.\n\nAlgunos grandes libros apenas usan ganchos. La gente sigue leyendo porque le gusta la compañía."
  },
  {
   "heading": "Los ganchos cuando publicas semana a semana",
   "body": "Si tus capítulos salen de uno en uno, tu última frase tiene que durar varios días. Cambian algunas cosas.\n\n- **Elige una pregunta de la que se pueda hablar.** “¿Quién tiene la llave de repuesto?” hace que los lectores prueben respuestas en los comentarios. “¿Se caerá?” no, porque todos sabemos que no.\n- **No cortes a mitad de una frase.** Tiene gracia una vez, y solo en un libro donde se puede pasar la página.\n- **Di cuándo llega el siguiente,** si lo sabes. Con una fecha se espera mejor.\n- **Cuida el último capítulo antes de un descanso.** Si vas a faltar un mes, cierra algo. Deja abierta la gran pregunta y danos la respuesta a una más pequeña.\n\nY juega limpio con el miedo. Si un capítulo termina con alguien en peligro de verdad, piensa en quién lo lee a las once de la noche. La clasificación y los avisos correctos ayudan a elegir, y entonces puedes dar tanto miedo como necesite tu historia."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo pide tres últimas frases para un capítulo. Escribe primero las tuyas, si puedes. En este, Ada le ha enseñado a su madre el reloj que enterraron con su abuelo. Su madre acaba de decir que abrieron la tumba en abril.\n\n**Una revelación**\n\n> —¿Quién te lo contó? —preguntó Ada.\n>\n> —No me lo contó nadie —dijo su madre—. Yo estaba allí.\n\n**Una decisión**\n\n> Su madre le tendió una carta.\n>\n> —Puedes leerla —dijo—, o puedes seguir queriendo a tu abuelo.\n\n**Un cambio discreto**\n\n> Su madre volvió al periódico. Al cabo de un rato, Ada vio que lo tenía al revés.\n\n**¿Con cuál quedarse?** La primera es la sorpresa más fuerte, y ahora hace falta un motivo muy bueno para que una madre esté en un cementerio en abril. La segunda le da a Ada algo que hacer, así que el capítulo siguiente empieza solo. La tercera es la más pequeña, y podría ir detrás de cualquiera de las otras.\n\nSe quedó la segunda, y el periódico salió antes en la escena. Una frase que no usas al final suele encontrar un buen lugar en otra parte."
  }
 ],
 "example": {
  "title": "Drácula",
  "author": "Bram Stoker",
  "text": "Lee los dos primeros capítulos con un lápiz. El capítulo uno termina delante de un castillo oscuro, y el capítulo dos, con el descubrimiento de que todas las puertas están cerradas con llave. Anota la pregunta en cada final. Mira luego cuánto del capítulo dos es conversación educada, y por qué aun así te dan ganas de mirar atrás.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Tres últimas frases",
  "text": "Toma un capítulo que hayas escrito, o uno que estés a punto de escribir. Escribe tres últimas frases para él:\n\n- una revelación: un dato nuevo que cambia lo que pensábamos\n- una decisión: alguien tiene que decidir, y terminamos antes de que lo haga\n- un cambio discreto: algo pequeño ya no está como estaba\n\nDebajo de cada una, anota la pregunta que se llevaría quien lee. Después escribe la primera línea del capítulo siguiente para la que más te guste. Si sale con facilidad, has encontrado tu gancho.\n\nGuarda las otras dos junto al plan del capítulo en {{productName}}. Quizá sirvan para otro capítulo.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cómo terminar un capítulo: ganchos y cliffhangers, con ejemplos",
  "description": "Cómo terminar un capítulo con un gancho o un cliffhanger: siete últimas frases de libros famosos, un capítulo con seis finales y un ejercicio.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come finire un capitolo: agganci e cliffhanger
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'it', $json${
 "title": "Come finire un capitolo: agganci e cliffhanger",
 "summary": "Sette vere ultime frasi, che domanda ci lascia ognuna e come scriverne una tua.",
 "subtitle": "Ultime frasi da L’isola del tesoro, Dracula, Grandi speranze e Anna dai capelli rossi, e un capitolo finito in sei modi.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "Un aggancio alla fine di un capitolo è qualunque cosa faccia venire voglia di leggere il prossimo. Il cliffhanger è il più rumoroso: il capitolo si ferma in pieno pericolo o in pieno shock, prima che sappiamo come va a finire. Ci sono agganci più tranquilli, e quasi tutte le buone storie usano più di quelli.\n\nPer scriverne uno, trova la domanda che si fa chi legge l’ultima scena e fermati prima di rispondere.\n\nNon è un trucco, se fai sul serio. Dici a chi legge che sta per succedere qualcosa, e poi devi farlo succedere.",
 "steps": [
  {
   "heading": "Sette finali di capitolo da libri famosi",
   "body": "Queste sono vere ultime frasi, tradotte da noi. Svelano un pezzetto di ogni storia.\n\n- **Un arrivo.** Pip corre alla porta e si trova davanti dei soldati con le manette. “Eccoti qui! Sbrigati, vieni!” ([*Grandi speranze*](/s/great-expectations-c617c7), capitolo 4)\n- **Un segreto sentito di nascosto.** “Da quelle poche parole capii che la vita di tutti gli uomini onesti a bordo dipendeva soltanto da me”. ([*L’isola del tesoro*](/s/treasure-island-tiquoi), capitolo 10)\n- **Una perdita.** “Le settecentomila sterline erano sparite!” (*L’isola del tesoro*, capitolo 32)\n- **Una cosa capita.** “Il castello è una vera prigione, e io sono un prigioniero!” ([*Dracula*](/s/dracula-8yjv39), capitolo 2)\n- **Una promessa.** “Domani si salpa!” (*L’isola del tesoro*, capitolo 7)\n- **Un suono.** “Mi fermai nella nebbia ad ascoltare, e la lima andava ancora”. (*Grandi speranze*, capitolo 3)\n- **Un sentimento.** “Una bambina sola, senza amici e affamata d’affetto, pianse fino ad addormentarsi”. ([*Anna dai capelli rossi*](/s/anne-of-green-gables-agiggc), capitolo 3)\n\nSolo due o tre di queste sono cliffhanger. Nessuno è in pericolo quando Anna piange fino ad addormentarsi, eppure non riusciamo a lasciarla lì."
  },
  {
   "heading": "Perché un aggancio funziona",
   "body": "Non ci piace lasciare le cose a metà. Se un amico dice “non indovinerai mai chi ho visto” e poi va in bagno, lo aspetti davanti alla porta. In una storia, quell’attesa si chiama suspense.\n\nPerché succeda, devono essere vere due cose.\n\n- **Sappiamo abbastanza perché ci importi.** “All’improvviso si sentì uno sparo” non fa niente se non sappiamo chi potrebbe essere colpito.\n- **Sappiamo qual è la domanda.** Una nebbia strana è un’atmosfera. Una nebbia strana la mattina in cui deve partire la nave è una domanda.\n\nEcco un aggancio che non ha né l’una né l’altra cosa.\n\n> E allora vide qualcosa che avrebbe cambiato tutto.\n\nChi scrive copre con la mano la parte bella e ci dice che è bella. Togli la mano.\n\n> La busta era stata aperta e richiusa con un adesivo di una balena.\n\nConosciamo quell’adesivo, se l’abbiamo già incontrato. Adesso abbiamo qualcosa a cui pensare fino a venerdì."
  },
  {
   "heading": "Un capitolo, sei agganci",
   "body": "In questo capitolo Milo scopre che la chitarra che vuole ricomprare è stata venduta, e che chi l’ha comprata sapeva dell’adesivo. Dell’adesivo sa soltanto suo fratello. Ecco sei punti in cui fermarsi.\n\n- **Uno shock.** “Sapeva della balena”, disse la proprietaria.\n- **Una scelta.** Dalla città tornavano due treni, e Milo faceva ancora in tempo ad andare in stazione ad aspettare il secondo. Oppure poteva non farsi trovare in casa.\n- **Un arrivo.** Quando svoltò nella sua via, in camera di suo fratello la luce era accesa.\n- **Una promessa.** “Mi ha chiesto di dirti che ti aspetta”, disse la proprietaria. “Non ha detto dove”.\n- **Una piccola cosa fuori posto.** La chiave di riserva non era sotto il vaso.\n- **Un sentimento.** Consegnò l’ultimo pane. A ogni porta disse buongiorno, e a ogni porta gli dissero che bravo ragazzo era.\n\nVengono tutti dagli stessi fatti. Quello che cambia è la domanda che portiamo con noi. Dopo la scelta ci chiediamo che cosa farà. Dopo la chiave, chi c’è in casa. Dopo il pane, quanto può resistere ancora.\n\nPer il tuo capitolo scrivine tre. Il primo di solito è lo shock. Quello che stavi per non scrivere può essere migliore."
  },
  {
   "heading": "Fermati un passo prima",
   "body": "Forse hai già un aggancio. Si nasconde qualche riga prima della fine, sotto una chiusura ordinata.\n\n> “Sapeva della balena”, disse la proprietaria.\n>\n> Milo la ringraziò e uscì. Era molto sorpreso. Tornò a casa in bicicletta, cenò e andò a letto, ma ci mise molto ad addormentarsi. Si chiedeva che cosa sarebbe successo il giorno dopo.\n\nTutto quello che viene dopo la prima riga fa uscire l’aria. La giornata finisce anche per noi, e noi riusciamo a dormire anche se lui no.\n\nProva così. Metti il dito sull’ultima frase e sali, una frase alla volta. A ognuna chiediti: *se finisse qui, che cosa vorrei sapere?* Fermati dove la risposta è più chiara.\n\nUn piano del capitolo ti fa vedere la stessa cosa da più lontano. Nell’editor di {{productName}}, “Piano di questo capitolo” ha un elenco di “Scene”. Scrivi le tue, per esempio *il negozio*, *la proprietaria glielo dice*, *la luce alla finestra*, *suo fratello*. Finisci il capitolo prima dell’ultima scena e apri il prossimo con quella. Non hai perso niente. Hai solo spostato la porta."
  },
  {
   "heading": "Rispondi presto, e fa’ che la risposta costi qualcosa",
   "body": "Un aggancio è un piccolo debito. Se il capitolo dopo comincia con “era solo il gatto”, hai pagato con soldi falsi, e la prossima volta i lettori non ti presteranno niente.\n\nGuarda che cosa fa Dickens con i soldati. Pip crede che siano venuti per lui. Alla pagina dopo scopriamo perché sono lì: hanno bisogno del fabbro per riparare le manette. Quindi Pip non c’entra niente, e tiriamo un sospiro di sollievo. Poi sentiamo chi cercano. È l’uomo a cui Pip ha dato da mangiare, e adesso Pip deve andare con i soldati a cercarlo.\n\nLa risposta era *no, ma è peggio*. È una delle risposte migliori che ci siano. Ecco le altre.\n\n- **Sì.** La luce è accesa perché suo fratello è a casa.\n- **Sì, e...** È a casa, e non è solo.\n- **No, ma...** È soltanto sua madre, ma tiene in mano la custodia vuota della chitarra.\n\nUn semplice *no* chiude l’argomento. Se ne trovi uno all’inizio del prossimo capitolo, vedi se puoi aggiungere un *ma*."
  },
  {
   "heading": "Usa pochi cliffhanger",
   "body": "Se ogni capitolo finisce con qualcuno appeso a qualcosa, i lettori smettono di preoccuparsi. Hanno imparato che tiri sempre su tutti.\n\nMescolali. Dopo un finale rumoroso provane uno tranquillo, e ogni tanto lascia che un capitolo si chiuda per bene. A chi legge una storia lunga a volte piace essere posato a terra con delicatezza, soprattutto dopo qualcosa di triste.\n\nFai un elenco di come sono finiti i tuoi ultimi cinque capitoli, una parola per ognuno.\n\n- *shock, shock, shock, arrivo, shock* alla lunga stanca.\n- *promessa, shock, sentimento, piccola cosa, scelta* ci tiene sulle spine anche sul modo in cui finisci i capitoli.\n\nQuello che succede in mezzo conta di più. Un capitolo che ci annoia per dieci pagine e poi finisce con un urlo non fa tornare nessuno. Un capitolo che abbiamo amato può finire con due persone che lavano i piatti.\n\nAlcuni grandi libri quasi non usano agganci. La gente continua a leggere perché sta bene in compagnia."
  },
  {
   "heading": "Gli agganci quando pubblichi settimana dopo settimana",
   "body": "Se i tuoi capitoli escono uno alla volta, l’ultima frase deve durare giorni. Cambiano alcune cose.\n\n- **Scegli una domanda di cui si può parlare.** “Chi ha la chiave di riserva?” spinge i lettori a fare ipotesi nei commenti. “Cadrà?” no, perché sappiamo tutti che non cadrà.\n- **Non fermarti a metà di una frase.** Fa ridere una volta, e solo in un libro dove si può girare pagina.\n- **Di’ quando arriva il prossimo,** se lo sai. Con una data si aspetta meglio.\n- **Cura l’ultimo capitolo prima di una pausa.** Se starai via un mese, chiudi qualcosa. Lascia aperta la domanda grande e rispondi a una più piccola.\n\nE sii leale con la paura. Se un capitolo finisce con qualcuno in pericolo vero, pensa a chi lo legge alle undici di sera. La classificazione e le etichette di contenuto giuste aiutano a scegliere, e allora puoi fare tutta la paura che serve alla tua storia."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto chiede tre ultime frasi per un capitolo. Scrivi prima le tue, se puoi. In questo, Ada ha mostrato a sua madre l’orologio sepolto con il nonno. Sua madre ha appena detto che la tomba è stata aperta in aprile.\n\n**Una rivelazione**\n\n> “Chi te l’ha detto?”, chiese Ada.\n>\n> “Non me l’ha detto nessuno”, disse sua madre. “Io c’ero”.\n\n**Una scelta**\n\n> Sua madre le porse una lettera. “Puoi leggerla”, disse, “oppure puoi continuare a voler bene al nonno”.\n\n**Un cambiamento discreto**\n\n> Sua madre tornò al giornale. Dopo un po’ Ada vide che lo teneva al contrario.\n\n**Quale scegliere?** La prima è lo shock più forte, e adesso serve un motivo molto buono perché una madre sia in un cimitero ad aprile. La seconda dà ad Ada qualcosa da fare, quindi il capitolo dopo comincia da solo. La terza è la più piccola, e potrebbe seguire una qualunque delle altre.\n\nÈ rimasta la seconda, e il giornale è entrato prima nella scena. Una frase che non usi alla fine trova spesso un buon posto altrove."
  }
 ],
 "example": {
  "title": "Dracula",
  "author": "Bram Stoker",
  "text": "Leggi i primi due capitoli con una matita. Il capitolo uno finisce davanti a un castello buio, e il capitolo due con la scoperta che tutte le porte sono chiuse a chiave. Scrivi la domanda a ogni finale. Poi guarda quanta parte del capitolo due è conversazione educata, e perché ti viene lo stesso voglia di guardarti alle spalle.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Tre ultime frasi",
  "text": "Prendi un capitolo che hai scritto, o uno che stai per scrivere. Scrivi tre ultime frasi:\n\n- una rivelazione: un fatto nuovo che cambia quello che pensavamo\n- una scelta: qualcuno deve decidere, e noi ci fermiamo prima\n- un cambiamento discreto: qualcosa di piccolo non è più com’era\n\nSotto ognuna scrivi la domanda che si porterebbe via chi legge. Poi scrivi la prima riga del capitolo dopo per quella che preferisci. Se ti viene facile, hai trovato il tuo aggancio.\n\nTieni le altre due accanto al piano del capitolo su {{productName}}. Forse andranno bene per un altro capitolo.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Come finire un capitolo: agganci e cliffhanger, con esempi",
  "description": "Come finire un capitolo con un aggancio o un cliffhanger: sette ultime frasi da libri famosi, un capitolo con sei finali e un esercizio.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como terminar um capítulo: ganchos e cliffhangers
select pg_temp.publish_guide_translation('hooks-at-the-end-of-a-chapter', 'pt', $json${
 "title": "Como terminar um capítulo: ganchos e cliffhangers",
 "summary": "Sete últimas frases de verdade, que pergunta cada uma nos deixa e como escrever a sua.",
 "subtitle": "Últimas frases de A ilha do tesouro, Drácula, Grandes Esperanças e Anne de Green Gables, e um capítulo terminado de seis jeitos.",
 "area": "serial-writing",
 "level": "going_further",
 "order": 2,
 "minutes": 12,
 "intro": "Um gancho no fim de um capítulo é qualquer coisa que dê vontade de ler o próximo. O cliffhanger é o tipo mais barulhento: o capítulo para no meio do perigo ou do choque, antes de sabermos como aquilo termina. Há ganchos mais calmos, e a maioria das boas histórias usa mais desses.\n\nPara escrever um, ache a pergunta que quem lê está fazendo na última cena e pare antes de responder.\n\nNão é um truque, desde que seja a sério. Você diz a quem lê que algo está para acontecer, e depois tem de fazer acontecer.",
 "steps": [
  {
   "heading": "Sete finais de capítulo de livros famosos",
   "body": "Estas são últimas frases de verdade, em tradução nossa. Elas revelam um pouquinho de cada história.\n\n- **Uma chegada.** Pip corre para a porta e dá de cara com soldados com algemas. “Aí está você! Ande, depressa, venha!” ([*Grandes Esperanças*](/s/great-expectations-c617c7), capítulo 4)\n- **Um segredo ouvido às escondidas.** “Por aquelas poucas palavras entendi que a vida de todos os homens honestos a bordo dependia só de mim.” ([*A ilha do tesouro*](/s/treasure-island-tiquoi), capítulo 10)\n- **Uma perda.** “As setecentas mil libras tinham sumido!” (*A ilha do tesouro*, capítulo 32)\n- **Uma coisa compreendida.** “O castelo é uma verdadeira prisão, e eu sou um prisioneiro!” ([*Drácula*](/s/dracula-8yjv39), capítulo 2)\n- **Uma promessa.** “Zarpamos amanhã!” (*A ilha do tesouro*, capítulo 7)\n- **Um som.** “Parei na névoa para escutar, e a lima continuava.” (*Grandes Esperanças*, capítulo 3)\n- **Um sentimento.** “Uma criança sozinha, sem amigos e com fome de carinho, chorou até dormir.” ([*Anne de Green Gables*](/s/anne-of-green-gables-agiggc), capítulo 3)\n\nSó duas ou três delas são cliffhangers. Ninguém está em perigo quando Anne chora até dormir, e mesmo assim não conseguimos deixá-la ali."
  },
  {
   "heading": "Por que um gancho funciona",
   "body": "Ninguém gosta de deixar uma coisa pela metade. Se um amigo diz “você não imagina quem eu vi” e depois vai ao banheiro, você fica esperando do lado de fora da porta. Numa história, essa espera se chama suspense.\n\nPara isso acontecer, duas coisas precisam ser verdade.\n\n- **Sabemos o bastante para nos importar.** “De repente ouviu-se um tiro” não faz nada se não sabemos quem pode ser atingido.\n- **Sabemos qual é a pergunta.** Uma névoa estranha é um clima. Uma névoa estranha na manhã em que o barco tem de partir é uma pergunta.\n\nAqui está um gancho que não tem nem uma coisa nem outra.\n\n> E então ele viu algo que mudaria tudo.\n\nQuem escreve está tapando a parte boa com a mão e dizendo que ela é boa. Tire a mão.\n\n> O envelope tinha sido aberto e fechado de novo com um adesivo de baleia.\n\nConhecemos esse adesivo, se ele já apareceu antes. Agora temos em que pensar até sexta-feira."
  },
  {
   "heading": "Um capítulo, seis ganchos",
   "body": "Neste capítulo, Milo descobre que o violão que ele quer comprar de volta foi vendido, e que o comprador sabia do adesivo. Só o irmão dele sabe do adesivo. Aqui estão seis lugares para parar.\n\n- **Um choque.** “Ele sabia da baleia”, disse a dona da loja.\n- **Uma escolha.** Havia dois trens de volta da cidade, e Milo ainda podia ir à estação esperar o segundo. Ou podia não estar em casa.\n- **Uma chegada.** Quando ele virou na sua rua, a luz do quarto do irmão estava acesa.\n- **Uma promessa.** “Ele pediu para dizer que está esperando você”, disse a dona. “Não disse onde.”\n- **Uma coisinha fora do lugar.** A chave reserva não estava debaixo do vaso.\n- **Um sentimento.** Ele entregou o último pão. Em cada porta disse bom dia, e em cada porta disseram que bom menino ele era.\n\nTodos vêm dos mesmos acontecimentos. O que muda é a pergunta que levamos conosco. Depois da escolha, perguntamos o que ele vai fazer. Depois da chave, quem está lá dentro. Depois do pão, quanto tempo ele ainda aguenta.\n\nPara o seu capítulo, escreva três. O primeiro costuma ser o choque. Aquele que você quase não anotou pode ser melhor."
  },
  {
   "heading": "Pare um passo antes",
   "body": "Talvez você já tenha um gancho. Ele está escondido algumas linhas antes do fim, debaixo de um fechamento bem-arrumado.\n\n> “Ele sabia da baleia”, disse a dona da loja.\n>\n> Milo agradeceu e saiu. Estava muito surpreso. Voltou para casa de bicicleta, jantou e foi para a cama, mas demorou muito para dormir. Ficou pensando no que aconteceria no dia seguinte.\n\nTudo o que vem depois da primeira linha deixa o ar escapar. O dia termina para nós também, e nós conseguimos dormir, mesmo que ele não consiga.\n\nTente isto. Ponha o dedo na última frase e vá subindo, uma frase de cada vez. Em cada uma, pergunte: *se parasse aqui, o que eu ia querer saber?* Pare onde a resposta for mais clara.\n\nUm plano do capítulo mostra a mesma coisa de mais longe. No editor do {{productName}}, o “Plano deste capítulo” tem uma lista de “Cenas”. Anote as suas, por exemplo *a loja*, *a dona conta a ele*, *a luz na janela*, *o irmão*. Termine o capítulo antes da última cena e abra o próximo com ela. Você não perdeu nada. Só mudou a porta de lugar."
  },
  {
   "heading": "Responda logo, e faça a resposta custar alguma coisa",
   "body": "Um gancho é uma pequena dívida. Se o próximo capítulo começa com “era só o gato”, você pagou com dinheiro falso, e da próxima vez ninguém vai lhe emprestar nada.\n\nVeja o que Dickens faz com os soldados. Pip acha que eles vieram buscá-lo. Na página seguinte descobrimos por que estão ali: precisam do ferreiro para consertar as algemas. Então não tem nada a ver com Pip, e respiramos aliviados. Depois ouvimos quem eles estão procurando. É o homem a quem Pip deu comida, e agora Pip tem de ir com os soldados atrás dele.\n\nA resposta era *não, mas é pior*. É uma das melhores respostas que existem. Aqui estão as outras.\n\n- **Sim.** A luz está acesa porque o irmão está em casa.\n- **Sim, e...** Ele está em casa, e não está sozinho.\n- **Não, mas...** É só a mãe, mas ela está segurando a capa vazia do violão.\n\nUm simples *não* encerra o assunto. Se você achar um no começo do próximo capítulo, veja se dá para acrescentar um *mas*."
  },
  {
   "heading": "Use poucos cliffhangers",
   "body": "Se todo capítulo termina com alguém pendurado em alguma coisa, os leitores param de se preocupar. Aprenderam que você sempre puxa todo mundo de volta.\n\nMisture. Depois de um final barulhento, tente um calmo, e deixe um capítulo se fechar por completo de vez em quando. Quem lê uma história longa às vezes gosta de ser posto no chão com cuidado, principalmente depois de algo triste.\n\nFaça uma lista de como terminaram os seus últimos cinco capítulos, uma palavra para cada um.\n\n- *choque, choque, choque, chegada, choque* acaba cansando.\n- *promessa, choque, sentimento, coisinha, escolha* nos deixa curiosos também sobre o seu jeito de terminar capítulos.\n\nO que acontece no meio importa mais. Um capítulo que nos entedia por dez páginas e termina com um grito não traz ninguém de volta. Um capítulo que amamos pode terminar com duas pessoas lavando a louça.\n\nAlguns grandes livros quase não usam ganchos. As pessoas continuam lendo porque gostam da companhia."
  },
  {
   "heading": "Ganchos quando você publica semana a semana",
   "body": "Se os seus capítulos saem um de cada vez, a última frase tem de durar dias. Algumas coisas mudam.\n\n- **Escolha uma pergunta que renda conversa.** “Quem está com a chave reserva?” faz os leitores darem palpites nos comentários. “Será que ele cai?” não, porque todo mundo sabe que ele não vai cair.\n- **Não pare no meio de uma frase.** Tem graça uma vez, e só num livro em que dá para virar a página.\n- **Diga quando vem o próximo,** se você souber. Com uma data, é mais fácil esperar.\n- **Capriche no último capítulo antes de uma pausa.** Se você vai ficar um mês fora, feche alguma coisa. Deixe a grande pergunta aberta e responda a uma menor.\n\nE jogue limpo com o medo. Se um capítulo termina com alguém em perigo de verdade, pense em quem está lendo às onze da noite. A classificação e os rótulos de conteúdo certos ajudam as pessoas a escolher, e aí você pode assustar tanto quanto a sua história precisar."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede três últimas frases para um capítulo. Escreva primeiro as suas, se puder. Neste, Ada mostrou à mãe o relógio que foi enterrado com o avô. A mãe acabou de dizer que o túmulo foi aberto em abril.\n\n**Uma revelação**\n\n> — Quem contou para você? — perguntou Ada.\n>\n> — Ninguém me contou — disse a mãe. — Eu estava lá.\n\n**Uma escolha**\n\n> A mãe lhe estendeu uma carta.\n>\n> — Você pode ler — disse ela — ou pode continuar gostando do seu avô.\n\n**Uma mudança discreta**\n\n> A mãe voltou ao jornal. Depois de um tempo, Ada viu que ela o segurava de cabeça para baixo.\n\n**Qual escolher?** A primeira é o choque mais forte, e agora é preciso um motivo muito bom para uma mãe estar num cemitério em abril. A segunda dá a Ada alguma coisa para fazer, então o próximo capítulo começa sozinho. A terceira é a menor, e poderia vir depois de qualquer uma das outras.\n\nFicou a segunda, e o jornal entrou mais cedo na cena. Uma frase que você não usa no fim muitas vezes acha um bom lugar em outra parte."
  }
 ],
 "example": {
  "title": "Drácula",
  "author": "Bram Stoker",
  "text": "Leia os dois primeiros capítulos com um lápis na mão. O capítulo um termina diante de um castelo escuro, e o capítulo dois, com a descoberta de que todas as portas estão trancadas. Anote a pergunta em cada final. Depois veja quanto do capítulo dois é conversa educada, e por que mesmo assim dá vontade de olhar para trás.",
  "link": "/s/dracula-8yjv39"
 },
 "tryIt": {
  "title": "Três últimas frases",
  "text": "Pegue um capítulo que você escreveu, ou um que está para escrever. Escreva três últimas frases para ele:\n\n- uma revelação: um fato novo que muda o que pensávamos\n- uma escolha: alguém tem de decidir, e paramos antes disso\n- uma mudança discreta: uma coisa pequena não está mais como era\n\nEmbaixo de cada uma, escreva a pergunta que quem lê levaria. Depois escreva a primeira linha do próximo capítulo para a sua preferida. Se ela vier com facilidade, você achou o seu gancho.\n\nGuarde as outras duas com o plano do capítulo no {{productName}}. Talvez sirvam para outro capítulo.",
  "minutes": 10
 },
 "related": [
  "writing-in-chapters",
  "your-first-chapter",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [
  "home"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Como terminar um capítulo: ganchos e cliffhangers, com exemplos",
  "description": "Como terminar um capítulo com um gancho ou um cliffhanger: sete últimas frases de livros famosos, um capítulo com seis finais e um exercício.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Perspectiva: cum alegi cine spune povestea
select pg_temp.publish_guide_translation('point-of-view', 'ro', $json${
 "title": "Perspectiva: cum alegi cine spune povestea",
 "summary": "O scenă scurtă spusă cu „eu”, cu „tu”, de aproape de un personaj și de un narator care știe tot.",
 "subtitle": "Aceeași scenă spusă în patru feluri, ce poate și ce nu poate fiecare perspectivă și cum o schimbi fără să pierzi pe nimeni.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "Perspectiva înseamnă ochii prin care vedem povestea. La persoana întâi povestește un personaj: *Am deschis ușa.* La persoana a doua, cel care citește e chiar personajul: *deschizi ușa*. La persoana a treia povestește o voce din afară: *ea a deschis ușa*. Vocea asta poate sta aproape de un singur om sau poate ști totul despre toți.\n\nAlegerea hotărăște ce aflăm, ce poți ascunde și cât de aproape stăm. Aceeași ceartă dintr-o bucătărie devine două povești diferite, după partea mesei la care ne așezăm.\n\nCel mai repede alegi dacă scrii o scenă scurtă de mai multe ori. Uite una, spusă în patru feluri.",
 "steps": [
  {
   "heading": "Persoana întâi: „eu”",
   "body": "Vlad, de 16 ani, e într-un magazin unde se vinde chitara fratelui său. El a vândut-o și nu vrea să-l recunoască proprietara. Aici povestește chiar el.\n\n> Am ridicat o lampă, fiindcă oamenii care doar se uită ridică lămpi. M-a văzut. Cred că am fost destul de convingător, până am observat că lampa n-avea ștecăr.\n>\n> – Cât costă chitara? am zis. Așa, de curiozitate.\n\n**Ce câștigi.** O voce. Auzim cum gândește și ne place de el, fiindcă nu e chiar așa de șmecher cum speră.\n\n**Ce pierzi.** Tot ce nu vede și nu știe el. N-avem cum să aflăm ce gândește proprietara, decât dacă arată ea. Iar dacă Vlad își descrie ochii căprui, sună ciudat, pentru că nimeni nu se gândește la ochii lui când ține o lampă în mână.\n\n**Cu ce te poți juca.** Poate să greșească și poate să ne mintă. Un narator pe care nu-l putem crede până la capăt se numește narator necreditabil. Când Vlad zice „așa, de curiozitate”, știm deja că trebuie să fim puțin atenți cu el.\n\nÎncearcă persoana întâi când felul în care povestește cineva e jumătate din plăcere."
  },
  {
   "heading": "Persoana a treia, din capul unui singur personaj",
   "body": "Acum povestește o voce din afară, dar stă chiar în spatele lui Vlad. Se numește persoana a treia limitată.\n\n> Vlad ridică o lampă. Așa făceau oamenii când doar se uitau. Proprietara citi mai departe sau, mă rog, ținu mai departe ziarul în mână. N-avea ștecăr, observă el. Lampa.\n>\n> – Cât costă chitara? zise. Așa, de curiozitate.\n\nMai citește o dată a doua propoziție. Nicăieri nu scrie „se gândi Vlad”. Vocea i-a împrumutat pur și simplu, pentru o clipă, felul de a gândi. Asta se numește stil indirect liber și datorită lui persoana a treia limitată pare aproape la fel de apropiată ca un „eu”.\n\n**Ce câștigi.** Stai aproape de un om și poți totuși să folosești cuvinte pe care el nu le-ar folosi.\n\n**Ce pierzi.** Gândurile celorlalți. Ce nu poate ști Vlad nu știm nici noi.\n\n**Mici scăpări de căutat.** *Vlad se făcu roșu la față* e una: simte că i se încing obrajii, dar nu poate vedea culoarea. *În spatele lui, proprietara zâmbi* e alta. Vlad stă cu spatele la ea.\n\nMulte romane de azi sunt scrise la persoana a treia limitată. Dacă nu știi ce să alegi, începe de aici. Iartă multe."
  },
  {
   "heading": "Naratorul omniscient: o voce care știe tot",
   "body": "Vocea asta stă deasupra magazinului și îi vede pe amândoi. Se numește narator omniscient, iar omniscient înseamnă „care știe tot”.\n\n> Băiatul cu lampa credea că arată ca un client. Proprietara credea că e pe cale să fure ceva. Erau amândoi oameni cinstiți, iar în următoarele zece minute aveau să-și spună unul altuia patru minciuni.\n\n**Ce câștigi.** Poți merge oriunde, ne poți spune ce o să se întâmple vineri și poți face haz de asta. Știm mai mult decât oamenii din scenă și îi vedem cum merg drept spre ce-i așteaptă.\n\n**Ce pierzi.** O parte din apropiere. Ne uităm la Vlad mai mult decât simțim împreună cu el.\n\nAșa face Jane Austen în [*Mândrie și prejudecată*](/s/pride-and-prejudice-6jefuv). Elizabeth e ocupată să-i urmărească pe sora ei și pe domnul Bingley, iar vocea ne spune că ea „era departe de a bănui că devine ea însăși interesantă în ochii prietenului lui”. Multă vreme după aceea știm ceva ce Elizabeth nu știe.\n\nVocea asta are nevoie de un ton al ei. Dacă știe tot, dar nu se aude nimeni în spatele ei, poate suna ca un raport. Dacă îți place să stai de vorbă cu cititorii, s-ar putea să o îndrăgești."
  },
  {
   "heading": "Persoana a doua: „tu”",
   "body": "La persoana a doua, cititorul e pus chiar în magazin.\n\n> Ridici o lampă. În viața ta nu ți-ai dorit o lampă. Ea te urmărește pe deasupra ziarului și te auzi întrebând cât costă chitara, așa, de curiozitate.\n\n**Ce câștigi.** Te ia direct și e puțin incomod, ca și cum ți-ar povesti cineva ce-ai făcut într-un vis.\n\n**Ce pierzi.** Răbdarea. Unii cititori răspund: *ba nu, eu nu.* E mai ușor să-ți placă trei pagini decât trei sute.\n\nMerge bine într-o povestire scurtă, într-o poezie sau într-un capitol care trebuie să pară altfel decât celelalte. E și vocea obișnuită a jocurilor și a poveștilor în care cititorul alege ce urmează.\n\nUneori „tu” nu e deloc cititorul. *Ți-ai uitat haina aici* e cineva care vorbește cu un om care a plecat. De fapt e persoana întâi, cu un „eu” care stă în umbră, și poate fi foarte puternic."
  },
  {
   "heading": "Cum alegi perspectiva",
   "body": "Pune-ți întrebările astea și vezi dacă răspunsurile merg în aceeași direcție.\n\n- **Cine are cel mai mult de pierdut?** De obicei, omul acela ne dă locul cel mai bun.\n- **Cine nu știe secretul?** Dacă povestea ta are unul și naratorul îl știe, va trebui să explici de ce nu ni-l spune.\n- **Cine e de față la scenele importante?** Dacă naratorul tău află totul la telefon, caută pe altcineva.\n- **Vocea cui ai vrea s-o asculți un an întreg?**\n\nLa povestea lui Vlad sunt trei variante. Vlad are cel mai mult de pierdut. Fratele lui știe prea multe, pentru că el a cumpărat chitara. Proprietara magazinului apare doar în două scene și are cele mai bune glume.\n\nDe aici ar ieși Vlad, la persoana întâi sau la a treia limitată. Dar încearc-o și pe proprietară, măcar o pagină. Povestea unui băiat care se simte vinovat, spusă de o femeie care l-a ghicit din primul minut, e altă poveste și poate e chiar cea pe care n-ar scrie-o nimeni altcineva."
  },
  {
   "heading": "Fă proba: scrie același moment de două ori",
   "body": "Uite același minut din partea proprietarei.\n\n> Venea marțea, când era liniște. De fiecare dată ridica lampa. Ea se gândise să-i pună un ștecăr, ca să fie drăguță.\n>\n> – Cât costă chitara? zise el. Așa, de curiozitate.\n>\n> Cu trei săptămâni înainte, același băiat stătuse în același loc și își numărase banii de două ori. Nici atunci nu părea fericit.\n\nAcum pune-le una lângă alta.\n\n- **Din partea lui Vlad** avem o glumă și puțină tensiune. O să-l recunoască?\n- **Din partea ei** tensiunea asta nu există deloc. Știe cine e de la început. În schimb avem ceva mai blând și o întrebare nouă: de ce așteaptă să spună el?\n\nCând ai două versiuni, uită-te la ce nu poate arăta fiecare. Uneori, tocmai ce lipsește face povestea să meargă. Dacă vrei să avem emoții împreună cu Vlad, nu trebuie să știm că proprietara e de treabă. Dacă vrei să ne fie milă de el, lasă-ne să-l vedem prin ochii ei."
  },
  {
   "heading": "Schimbă perspectiva fără să pierzi pe nimeni",
   "body": "Poți avea mai mulți naratori. Robert Louis Stevenson îl lasă pe Jim să povestească [*Comoara din insulă*](/s/treasure-island-tiquoi). Apoi Jim o ia la fugă singur prin insulă, iar pe corabie se întâmplă ceva important. Așa că, timp de trei capitole, povestește doctorul, și fiecare o spune din titlu: „Povestirea continuată de doctor”. Apoi se întoarce Jim.\n\nStevenson a schimbat pentru că avea un motiv, a făcut-o între capitole și ne-a spus imediat.\n\nCe ne încurcă e schimbarea în mijlocul unei scene.\n\n> Vlad spera că nu-l recunoscuse. Bineînțeles că îl recunoscuse și îi era milă de el. El se întrebă dacă ea văzuse cum îi tremură mâinile. Ea se gândi că pare înfrigurat.\n\nÎn engleză i se spune *head-hopping*, adică să sari dintr-un cap în altul. Nu stăm niciodată destul într-un loc ca să simțim ceva. Alege unul dintre ei pentru scena asta. Dacă ai nevoie de celălalt, începe o scenă nouă sau un capitol nou și pune un nume și un gând în primul rând, ca să știm unde suntem.\n\nNaratorul care știe tot are voie să treacă de la unul la altul, pentru că e un al treilea, care se uită la amândoi. Merge atunci când simțim că ne conduce cineva."
  },
  {
   "heading": "Vezi cine ce povestește",
   "body": "Dacă povestea ta are două sau mai multe perspective, fă o listă: un rând pentru fiecare capitol, cu numele celui care povestește. O să vezi lucruri pe care nu le-ai plănuit.\n\n- Cineva povestește șapte capitole la rând, iar când îl regăsim pe celălalt, ne e deja străin.\n- Cineva povestește un singur capitol și nu mai auzim niciodată de el.\n- Capitolul cu marele secret e povestit de singurul om care l-ar putea da de gol.\n\nNimic din toate astea nu e greșit. Toate merită încă o privire.\n\nPe {{productName}} poți face asta în Atlasul poveștii, planul privat care vine cu fiecare poveste. În planul fiecărui capitol, la „Punct de vedere”, alegi personajul care povestește. Apoi deschide Firul poveștii și alege „Perspectivă”. Fiecare personaj are rândul lui, cu capitolele în ordinea din carte. Dacă pe un rând e un singur capitol, întreabă-te ce ar pierde capitolul acela dacă l-ar povesti altcineva.\n\nCu un singur narator n-ai nevoie de nimic din toate astea, iar un narator e de ajuns pentru cele mai multe povești."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos cere un moment văzut din două părți. Scrie-l întâi pe al tău, dacă poți. Aici, un băiat se mută din apartamentul mătușii lui.\n\n**Persoana întâi, băiatul**\n\n> Am coborât singur ultima cutie. Mătușa stătea în ușă și îmi explica regulile de parcare. Eu n-am mașină. Am zis mulțumesc, iar ea a zis că lumina de pe scară se stinge după două minute.\n\n**Persoana a treia limitată, mătușa**\n\n> Trebuia să mai fie ceva. Îi spusese de parcare și de lumină. Dacă îi mai venea în minte încă un lucru, el trebuia să stea acolo și să-l asculte. „Ușa se înțepenește”, zise ea, „iarna.” El știa. Locuise aici șase ani.\n\n**Ce nu poate arăta prima?** Că ea încearcă să-l țină acolo. Băiatului i se pare doar că e ciudată.\n\n**Ce nu poate arăta a doua?** Dacă el a observat.\n\nDacă povestea e despre un băiat care află mai târziu cât de iubit a fost, prima e mai bună, pentru că el trebuie să poată să nu observe. Dacă e despre cum lași pe cineva să plece, e a mătușii."
  }
 ],
 "example": {
  "title": "Mândrie și prejudecată",
  "author": "Jane Austen",
  "text": "Citește capitolele unu până la șase. Fii pe fază când naratorul îți spune ceva ce nu știe nimeni din încăpere și când te uiți prin ochii lui Elizabeth. Trecerea e atât de lină, că poate va trebui să te întorci ca s-o găsești. Întreabă-te ce ai fi crezut despre domnul Darcy dacă ar fi povestit ea totul.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Un moment, două părți",
  "text": "Alege un moment mic cu doi oameni: o despărțire, un cadou care nu e chiar potrivit, o notă de plată la cafenea.\n\nScrie-l de două ori, cam 80 de cuvinte de fiecare dată. Întâi lasă-l pe unul să povestească, cu „eu”. Apoi scrie-l la persoana a treia limitată, din partea celuilalt.\n\nSub fiecare versiune, notează un lucru pe care ea nu-l poate arăta. Hotărăște pe care dintre cele două trebuie să-l țină ascuns povestea ta și ți-ai găsit perspectiva.\n\nDacă vrei să mergi mai departe, începe o poveste pe {{productName}} cu versiunea pe care ai ales-o.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Perspectiva: persoana întâi, a doua sau a treia?",
  "description": "Persoana întâi, a doua sau a treia? O scenă spusă în patru feluri, ca să alegi perspectiva și s-o schimbi fără să pierzi pe nimeni.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Berättarperspektiv: så väljer du vem som berättar
select pg_temp.publish_guide_translation('point-of-view', 'sv', $json${
 "title": "Berättarperspektiv: så väljer du vem som berättar",
 "summary": "En kort scen berättad i jagform, i duform, nära en person och av en berättare som vet allt.",
 "subtitle": "Samma scen berättad på fyra sätt, vad varje perspektiv kan och inte kan, och hur du byter utan att tappa läsarna.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "Berättarperspektivet är vems ögon vi ser berättelsen genom. I första person är det en karaktär som berättar: *Jag öppnade dörren.* I andra person är det läsaren som är karaktären: *du öppnar dörren*. I tredje person är det en berättare: *hon öppnade dörren*. Berättaren kan hålla sig nära en enda person eller veta allt om alla.\n\nValet avgör vad läsaren får veta, vad du kan dölja och hur nära vi står. Samma gräl i ett kök blir två olika berättelser, beroende på vems sida av bordet vi sitter på.\n\nDet snabbaste sättet att välja är att skriva en kort scen mer än en gång. Här är en, berättad på fyra sätt.",
 "steps": [
  {
   "heading": "Första person: ”jag”",
   "body": "Milo, 16 år, står i en butik där hans brors gitarr är till salu. Det var han själv som sålde den, och han vill inte att ägaren ska känna igen honom. Här berättar han själv.\n\n> Jag lyfte upp en lampa, för folk som bara tittar brukar lyfta på lampor. Hon såg när jag gjorde det. Jag tror att jag var ganska övertygande tills jag märkte att den inte hade någon stickpropp.\n>\n> ”Vad kostar gitarren?” sa jag. ”Jag är bara nyfiken.”\n\n**Det här får du.** En röst. Vi hör hur han tänker, och vi tycker om honom för att han inte är så smart som han hoppas.\n\n**Det här ger du upp.** Allt som han inte ser eller vet. Vi får inte veta vad ägaren tänker om hon inte visar det. Och om han beskriver sina egna bruna ögon låter det konstigt, för ingen tänker på sina ögon med en lampa i handen.\n\n**Det här kan du leka med.** Han kan ha fel, och han kan ljuga för oss. En berättare som vi inte riktigt kan tro på kallas opålitlig berättare. När Milo säger ”jag är bara nyfiken” vet vi redan att vi ska vara lite försiktiga med honom.\n\nProva första person när sättet någon berättar på är halva nöjet."
  },
  {
   "heading": "Nära tredje person: ”han” eller ”hon”, inifrån ett huvud",
   "body": "Nu är det en berättare som har ordet, men berättaren står precis bakom Milo. Det brukar kallas nära tredje person, eller tredje person med begränsat perspektiv.\n\n> Milo lyfte upp en lampa. Det var sådant folk gjorde när de bara tittade. Ägaren fortsatte läsa, eller i alla fall fortsatte hon hålla i tidningen. Den hade ingen stickpropp, märkte han. Lampan.\n>\n> ”Vad kostar gitarren?” sa han. ”Jag är bara nyfiken.”\n\nLäs den andra meningen igen. Det står inte ”tänkte Milo” någonstans. Berättaren har bara lånat hans sätt att tänka en stund. Det kallas fri indirekt stil, och det är den som gör att nära tredje person känns nästan lika nära som ”jag”.\n\n**Det här får du.** Du är nära en person, och du kan ändå använda ord som han själv inte skulle använda.\n\n**Det här ger du upp.** Andras tankar. Det Milo inte kan veta får inte vi heller veta.\n\n**Små misstag att leta efter.** *Milo blev röd i ansiktet* är ett: han kan känna att det hettar, men han kan inte se färgen. *Bakom honom log ägaren* är ett annat. Han står med ryggen mot henne.\n\nMånga romaner i dag är skrivna i nära tredje person. Vet du inte vad du ska välja, börja här. Det är ett förlåtande perspektiv."
  },
  {
   "heading": "Den allvetande berättaren",
   "body": "Den här berättaren står ovanför butiken och ser dem båda. Den kallas allvetande, för den vet precis allt.\n\n> Pojken med lampan trodde att han såg ut som en kund. Ägaren trodde att han tänkte stjäla något. De var hederliga människor båda två, och under de närmaste tio minuterna skulle de dra fyra lögner för varandra.\n\n**Det här får du.** Du kan gå vart som helst, berätta vad som ska hända på fredag och vara rolig om det. Vi vet mer än personerna i scenen, och vi ser dem gå rakt mot det.\n\n**Det här ger du upp.** Lite av närheten. Vi tittar mer på Milo än vi känner med honom.\n\nSå gör Jane Austen i [*Stolthet och fördom*](/s/pride-and-prejudice-6jefuv). Elizabeth är upptagen med att iaktta sin syster och Mr. Bingley, och berättaren talar om för oss att hon ”inte hade en aning om att hon själv höll på att bli intressant i hans väns ögon”. Länge efter det vet vi något som Elizabeth inte vet.\n\nDen här berättaren behöver en egen röst. Om den vet allt och låter som ingen alls kan det kännas som en rapport. Tycker du om att prata med läsaren kan det här vara något för dig."
  },
  {
   "heading": "Andra person: ”du”",
   "body": "I andra person är det läsaren som får stå i butiken.\n\n> Du lyfter upp en lampa. Du har aldrig i hela ditt liv velat ha en lampa. Hon tittar på dig över tidningen, och du hör dig själv fråga vad gitarren kostar, bara av nyfikenhet.\n\n**Det här får du.** Det går rakt på och är lite obehagligt, som om någon berättade för dig vad du gjorde i en dröm.\n\n**Det här ger du upp.** Tålamod. En del läsare svarar emot: *nej, det gör jag inte.* Det är lättare att tycka om i tre sidor än i trehundra.\n\nDet passar i en novell, en dikt eller ett kapitel som ska kännas annorlunda än de andra. Det är också den vanliga rösten i spel och i berättelser där läsaren väljer vad som händer härnäst.\n\nIbland är ”du” inte läsaren alls. *Du glömde din jacka här* är någon som talar till en människa som är borta. Egentligen är det första person, med ett ”jag” som står i skuggan, och det kan bli mycket starkt."
  },
  {
   "heading": "Så väljer du perspektiv",
   "body": "Ställ de här frågorna och se om svaren pekar åt samma håll.\n\n- **Vem har mest att förlora?** Den personen ger oss oftast den bästa platsen.\n- **Vem känner inte till hemligheten?** Om din berättelse har en, och berättaren känner till den, måste du förklara varför vi inte får veta den.\n- **Vem är med i de viktiga scenerna?** Om din berättare får höra allt på telefon, leta efter någon annan.\n- **Vems röst skulle du vilja lyssna på i ett år?**\n\nI Milos berättelse finns det tre att välja på. Milo har mest att förlora. Hans bror vet för mycket, för det var han som köpte gitarren. Butiksägaren är med i bara två scener, och hon har de bästa skämten.\n\nDet talar för Milo, i första person eller nära tredje. Men prova ägaren i en sida också. En berättelse om en pojke med dåligt samvete, berättad av en kvinna som genomskådar honom från första minuten, är en annan berättelse, och det kanske är den som ingen annan skulle skriva."
  },
  {
   "heading": "Testa: skriv samma ögonblick två gånger",
   "body": "Här är samma minut från ägarens sida.\n\n> Han kom på tisdagar, när det var lugnt. Han lyfte alltid på lampan. Hon hade funderat på att sätta en stickpropp på den, bara för att vara snäll.\n>\n> ”Vad kostar gitarren?” sa han. ”Jag är bara nyfiken.”\n>\n> Tre veckor tidigare hade samma pojke stått på samma ställe och räknat sina pengar två gånger. Han hade inte sett glad ut då heller.\n\nLägg nu de två bredvid varandra.\n\n- **Från Milos sida** får vi ett skämt och lite spänning. Kommer hon att känna igen honom?\n- **Från hennes sida** finns den spänningen inte alls. Hon har vetat vem han är från början. Det vi får är något mildare, och en ny fråga: varför väntar hon på att han ska säga det?\n\nNär du har två versioner, titta på vad var och en inte kan visa. Ibland är det som saknas just det som får berättelsen att fungera. Vill du att läsaren ska oroa sig med Milo ska den inte veta att ägaren är snäll. Vill du att läsaren ska tycka synd om honom, låt oss se honom genom henne."
  },
  {
   "heading": "Byt perspektiv utan att tappa någon",
   "body": "Du kan ha mer än en berättare. Robert Louis Stevenson låter Jim berätta [*Skattkammarön*](/s/treasure-island-tiquoi). Sedan springer Jim in på ön ensam, och något viktigt händer på skeppet. Då tar doktorn över i tre kapitel, och varje kapitel säger det redan i rubriken: ”Doktorn fortsätter berättelsen”. Sedan kommer Jim tillbaka.\n\nStevenson bytte för att han hade ett skäl, han gjorde det mellan kapitlen, och han talade om det för oss direkt.\n\nDet som förvirrar är att byta mitt i en scen.\n\n> Milo hoppades att hon inte hade känt igen honom. Det hade hon förstås, och hon tyckte synd om honom. Han undrade om hon hade sett att hans händer skakade. Hon tänkte att han såg frusen ut.\n\nPå engelska kallas det *head-hopping*, att hoppa mellan huvuden. Vi är aldrig på samma ställe tillräckligt länge för att känna något. Välj en av dem för scenen. Behöver du den andra, börja en ny scen eller ett nytt kapitel, och ha med ett namn och en tanke i första raden så att vi vet var vi är.\n\nDen allvetande berättaren får röra sig mellan personerna, för den är en tredje person som ser på båda. Det fungerar när vi känner att någon leder oss."
  },
  {
   "heading": "Se vem som berättar vad",
   "body": "Om din berättelse har två eller fler perspektiv, gör en lista: en rad för varje kapitel, med namnet på den som berättar. Då syns mönster som du inte har planerat.\n\n- En person berättar sju kapitel i rad, och sedan möter vi den andra igen som en främling.\n- Någon berättar ett enda kapitel och hörs aldrig mer.\n- Kapitlet med den stora hemligheten berättas av den enda som kan avslöja den.\n\nInget av det är fel. Allt är värt en extra titt.\n\nPå {{productName}} kan du göra det i Story Atlas, den privata planen som följer med varje berättelse. I planen för varje kapitel väljer du vem som har berättarperspektivet. Öppna sedan Handling och välj ”Berättarperspektiv”. Varje karaktär får en egen rad med sina kapitel i bokens ordning. Om en rad bara har ett kapitel, fråga dig vad det kapitlet skulle förlora om någon annan berättade det.\n\nMed en enda berättare behöver du inget av det här, och en berättare räcker gott för de flesta berättelser."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför ber om ett ögonblick från två sidor. Skriv ditt eget först om du kan. Här flyttar en pojke ut från sin mosters lägenhet.\n\n**Första person, pojken**\n\n> Jag bar ner den sista lådan själv. Min moster stod i dörren och berättade om parkeringsreglerna. Jag har ingen bil. Jag sa tack, och hon sa att ljuset i trappan slocknar efter två minuter.\n\n**Nära tredje person, mostern**\n\n> Det måste finnas något mer. Hon hade sagt det om parkeringen och ljuset. Om hon kom på en sak till måste han stå kvar och lyssna på den. ”Dörren kärvar”, sa hon, ”på vintern.” Det visste han. Han hade bott här i sex år.\n\n**Vad kan den första inte visa?** Att hon försöker hålla kvar honom. Pojken tycker bara att hon är konstig.\n\n**Vad kan den andra inte visa?** Om han har märkt det.\n\nOm berättelsen handlar om en pojke som långt senare förstår hur älskad han var är den första bättre, för han måste kunna missa det. Handlar den om att släppa taget om någon är den mosterns."
  }
 ],
 "example": {
  "title": "Stolthet och fördom",
  "author": "Jane Austen",
  "text": "Läs kapitel ett till sex. Lägg märke till när berättaren säger något som ingen i rummet vet, och när du ser genom Elizabeths ögon. Bytet går så mjukt att du kanske måste gå tillbaka för att hitta det. Fråga dig vad du skulle ha trott om Mr. Darcy om hon hade berättat allt själv.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Ett ögonblick, två sidor",
  "text": "Välj ett litet ögonblick med två personer: ett farväl, en present som inte blev riktigt rätt, en nota på ett kafé.\n\nSkriv det två gånger, ungefär 80 ord varje gång. Låt först den ena berätta med ”jag”. Skriv det sedan i nära tredje person från den andra.\n\nSkriv under varje version en sak som den inte kan visa. Bestäm vilken av de två sakerna din berättelse ska hålla dold, så har du ditt perspektiv.\n\nVill du fortsätta, börja en berättelse på {{productName}} med den version du valde.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Berättarperspektiv: första, andra eller tredje person?",
  "description": "Första, andra eller tredje person? Se en scen berättad på fyra sätt, lär dig välja berättarperspektiv och byt perspektiv utan att tappa läsarna.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Synsvinkel: slik velger du hvem som forteller
select pg_temp.publish_guide_translation('point-of-view', 'nb', $json${
 "title": "Synsvinkel: slik velger du hvem som forteller",
 "summary": "En kort scene fortalt i jeg-form, i du-form, tett på én person og av en forteller som vet alt.",
 "subtitle": "Samme scene fortalt på fire måter, hva hver synsvinkel kan og ikke kan, og hvordan du bytter uten å miste leserne.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "Synsvinkelen er hvem sine øyne vi ser fortellingen gjennom. I første person er det en karakter som forteller: *Jeg åpnet døra.* I andre person er det leseren som er karakteren: *du åpner døra*. I tredje person er det en forteller: *hun åpnet døra*. Fortelleren kan holde seg tett på én person eller vite alt om alle.\n\nValget avgjør hva leseren får vite, hva du kan skjule og hvor nær vi står. Den samme krangelen på et kjøkken blir to ulike fortellinger, alt etter hvilken side av bordet vi sitter på.\n\nDen raskeste måten å velge på er å skrive en kort scene mer enn én gang. Her er én, fortalt på fire måter.",
 "steps": [
  {
   "heading": "Første person: «jeg»",
   "body": "Milo, 16 år, står i en butikk der gitaren til broren hans er til salgs. Det var han selv som solgte den, og han vil ikke at eieren skal kjenne ham igjen. Her forteller han selv.\n\n> Jeg løftet opp en lampe, for folk som bare ser seg rundt, pleier å løfte på lamper. Hun så at jeg gjorde det. Jeg tror jeg var ganske overbevisende helt til jeg oppdaget at den ikke hadde støpsel.\n>\n> «Hva koster gitaren?» sa jeg. «Jeg er bare nysgjerrig.»\n\n**Dette får du.** En stemme. Vi hører hvordan han tenker, og vi liker ham fordi han ikke er så smart som han håper.\n\n**Dette gir du opp.** Alt han ikke ser eller vet. Vi får ikke vite hva eieren tenker, hvis hun ikke viser det. Og hvis han beskriver sine egne brune øyne, høres det rart ut, for ingen tenker på øynene sine med en lampe i hånda.\n\n**Dette kan du leke med.** Han kan ta feil, og han kan lyve for oss. En forteller vi ikke helt kan tro på, kalles en upålitelig forteller. Når Milo sier «jeg er bare nysgjerrig», vet vi allerede at vi bør være litt forsiktige med ham.\n\nPrøv første person når måten noen forteller på, er halve gleden."
  },
  {
   "heading": "Nær tredje person: «han» eller «hun», fra ett hode",
   "body": "Nå er det en forteller som har ordet, men fortelleren står rett bak Milo. Dette kalles gjerne nær tredje person, eller tredje person med begrenset synsvinkel.\n\n> Milo løftet opp en lampe. Det var sånt folk gjorde når de bare så seg rundt. Eieren leste videre, eller hun holdt i hvert fall fortsatt i avisen. Den hadde ikke støpsel, la han merke til. Lampen.\n>\n> «Hva koster gitaren?» sa han. «Jeg er bare nysgjerrig.»\n\nLes den andre setningen en gang til. Det står ikke «tenkte Milo» noe sted. Fortelleren har bare lånt hans måte å tenke på et øyeblikk. Dette kalles fri indirekte stil, og det er den som gjør at nær tredje person kjennes nesten like nær som «jeg».\n\n**Dette får du.** Du er tett på én person, og du kan likevel bruke ord han selv ikke ville brukt.\n\n**Dette gir du opp.** Andres tanker. Det Milo ikke kan vite, får ikke vi heller vite.\n\n**Små feil å se etter.** *Milo ble rød i ansiktet* er én: Han kan kjenne at han blir varm, men han kan ikke se fargen. *Bak ham smilte eieren* er en annen. Han står med ryggen til henne.\n\nMange romaner i dag er skrevet i nær tredje person. Vet du ikke hva du skal velge, så begynn her. Det er en synsvinkel som tåler mye."
  },
  {
   "heading": "Den allvitende fortelleren",
   "body": "Denne fortelleren står over butikken og ser dem begge. Den kalles allvitende, for den vet absolutt alt.\n\n> Gutten med lampen trodde at han så ut som en kunde. Eieren trodde at han hadde tenkt å stjele noe. De var ærlige mennesker begge to, og i løpet av de neste ti minuttene skulle de fortelle hverandre fire løgner.\n\n**Dette får du.** Du kan gå hvor som helst, fortelle hva som skal skje på fredag, og være morsom om det. Vi vet mer enn personene i scenen, og vi ser dem gå rett mot det.\n\n**Dette gir du opp.** Litt av nærheten. Vi ser mer på Milo enn vi føler med ham.\n\nDette gjør Jane Austen i [*Stolthet og fordom*](/s/pride-and-prejudice-6jefuv). Elizabeth er opptatt med å følge med på søsteren og Mr. Bingley, og fortelleren sier til oss at hun «slett ikke ante at hun selv var i ferd med å bli interessant i vennens øyne». Lenge etter det vet vi noe som Elizabeth ikke vet.\n\nDenne fortelleren trenger en egen stemme. Hvis den vet alt og høres ut som ingen, kan det kjennes som en rapport. Liker du å snakke med leseren, kan dette være noe for deg."
  },
  {
   "heading": "Andre person: «du»",
   "body": "I andre person er det leseren som må stå i butikken.\n\n> Du løfter opp en lampe. Du har aldri i ditt liv ønsket deg en lampe. Hun ser på deg over avisen, og du hører deg selv spørre hva gitaren koster, bare av nysgjerrighet.\n\n**Dette får du.** Det går rett på og er litt ubehagelig, som om noen fortalte deg hva du gjorde i en drøm.\n\n**Dette gir du opp.** Tålmodighet. Noen lesere svarer tilbake: *nei, det gjør jeg ikke.* Det er lettere å like i tre sider enn i tre hundre.\n\nDet passer i en novelle, et dikt eller et kapittel som skal kjennes annerledes enn de andre. Det er også den vanlige stemmen i spill og i fortellinger der leseren velger hva som skjer videre.\n\nNoen ganger er «du» slett ikke leseren. *Du glemte jakka di her* er noen som snakker til et menneske som er borte. Egentlig er det første person, med et «jeg» som står i skyggen, og det kan bli veldig sterkt."
  },
  {
   "heading": "Slik velger du synsvinkel",
   "body": "Still disse spørsmålene, og se om svarene peker i samme retning.\n\n- **Hvem har mest å tape?** Den personen gir oss som regel den beste plassen.\n- **Hvem kjenner ikke hemmeligheten?** Hvis fortellingen har en, og fortelleren kjenner den, må du forklare hvorfor vi ikke får vite den.\n- **Hvem er til stede i de viktige scenene?** Hvis fortelleren din får høre alt på telefon, så se etter noen andre.\n- **Hvem sin stemme kunne du tenke deg å høre på i et år?**\n\nI fortellingen om Milo er det tre å velge mellom. Milo har mest å tape. Broren vet for mye, for det var han som kjøpte gitaren. Butikkeieren er med i bare to scener, og hun har de morsomste replikkene.\n\nDet taler for Milo, i første person eller nær tredje. Men prøv eieren i en side også. En fortelling om en gutt med dårlig samvittighet, fortalt av en kvinne som gjennomskuer ham fra første minutt, er en annen fortelling, og kanskje er det den ingen andre ville skrevet."
  },
  {
   "heading": "Test det: skriv det samme øyeblikket to ganger",
   "body": "Her er det samme minuttet fra eierens side.\n\n> Han kom på tirsdager, når det var stille. Han løftet alltid på lampen. Hun hadde tenkt på å sette støpsel på den, bare for å være snill.\n>\n> «Hva koster gitaren?» sa han. «Jeg er bare nysgjerrig.»\n>\n> Tre uker tidligere hadde den samme gutten stått på det samme stedet og telt pengene sine to ganger. Han hadde ikke sett glad ut da heller.\n\nLegg nå de to ved siden av hverandre.\n\n- **Fra Milos side** får vi noe morsomt og litt spenning. Kommer hun til å kjenne ham igjen?\n- **Fra hennes side** finnes ikke den spenningen i det hele tatt. Hun har visst hvem han er hele tiden. Det vi får, er noe mildere, og et nytt spørsmål: Hvorfor venter hun på at han skal si det?\n\nNår du har to versjoner, så se på hva hver av dem ikke kan vise. Noen ganger er det som mangler, akkurat det som får fortellingen til å virke. Vil du at leseren skal være urolig sammen med Milo, bør den ikke vite at eieren er snill. Vil du at leseren skal synes synd på ham, så la oss se ham gjennom henne."
  },
  {
   "heading": "Bytt synsvinkel uten å miste noen",
   "body": "Du kan ha mer enn én forteller. Robert Louis Stevenson lar Jim fortelle [*Skatten på sjørøverøya*](/s/treasure-island-tiquoi). Så løper Jim alene inn på øya, og noe viktig skjer på skipet. Da tar doktoren over i tre kapitler, og hvert av dem sier det allerede i tittelen: «Doktoren fortsetter fortellingen». Så kommer Jim tilbake.\n\nStevenson byttet fordi han hadde en grunn, han gjorde det mellom kapitlene, og han sa det til oss med en gang.\n\nDet som forvirrer, er å bytte midt i en scene.\n\n> Milo håpet at hun ikke hadde kjent ham igjen. Det hadde hun selvsagt, og hun syntes synd på ham. Han lurte på om hun hadde sett at hendene hans skalv. Hun tenkte at han så ut til å fryse.\n\nPå engelsk kalles dette *head-hopping*, å hoppe mellom hoder. Vi er aldri lenge nok på ett sted til å føle noe. Velg en av dem for scenen. Trenger du den andre, så begynn en ny scene eller et nytt kapittel, og ha med et navn og en tanke i første linje, så vi vet hvor vi er.\n\nDen allvitende fortelleren kan bevege seg mellom personene, for den er en tredje person som ser på begge. Det virker når vi kjenner at noen leder oss."
  },
  {
   "heading": "Se hvem som forteller hva",
   "body": "Hvis fortellingen din har to eller flere synsvinkler, så lag en liste: én linje for hvert kapittel, med navnet på den som forteller. Da ser du mønstre du ikke har planlagt.\n\n- Én person forteller sju kapitler på rad, og så møter vi den andre igjen som en fremmed.\n- Noen forteller ett eneste kapittel og høres aldri mer.\n- Kapittelet med den store hemmeligheten blir fortalt av den eneste som kan røpe den.\n\nIngenting av dette er feil. Alt er verdt en ekstra titt.\n\nPå {{productName}} kan du gjøre dette i Story Atlas, den private planen som følger med hver fortelling. I planen for hvert kapittel velger du hvem som har synsvinkelen. Åpne så Handling og velg «Synsvinkel». Hver karakter får sin egen rad med kapitlene sine i bokens rekkefølge. Hvis en rad bare har ett kapittel, så spør deg selv hva det kapittelet ville tape hvis noen andre fortalte det.\n\nMed én forteller trenger du ingenting av dette, og én forteller er nok i massevis for de fleste fortellinger."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om ett øyeblikk fra to sider. Skriv ditt eget først hvis du kan. Her flytter en gutt ut fra leiligheten til tanten sin.\n\n**Første person, gutten**\n\n> Jeg bar ned den siste esken selv. Tanten min sto i døra og fortalte om parkeringsreglene. Jeg har ikke bil. Jeg sa takk, og hun sa at lyset i trappa går av etter to minutter.\n\n**Nær tredje person, tanten**\n\n> Det måtte være noe mer. Hun hadde sagt det om parkeringen og lyset. Hvis hun kom på en ting til, måtte han bli stående og høre på den. «Døra setter seg fast», sa hun, «om vinteren.» Det visste han. Han hadde bodd her i seks år.\n\n**Hva kan den første ikke vise?** At hun prøver å holde på ham. Gutten synes bare at hun er rar.\n\n**Hva kan den andre ikke vise?** Om han har merket det.\n\nHvis fortellingen handler om en gutt som langt senere forstår hvor elsket han var, er den første best, for han må kunne overse det. Handler den om å gi slipp på noen, er den tantens."
  }
 ],
 "example": {
  "title": "Stolthet og fordom",
  "author": "Jane Austen",
  "text": "Les kapittel én til seks. Legg merke til når fortelleren sier noe som ingen i rommet vet, og når du ser gjennom øynene til Elizabeth. Overgangen er så myk at du kanskje må gå tilbake for å finne den. Spør deg selv hva du ville trodd om Mr. Darcy hvis hun hadde fortalt alt selv.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Ett øyeblikk, to sider",
  "text": "Velg et lite øyeblikk med to personer: et farvel, en gave som ikke ble helt riktig, en regning på en kafé.\n\nSkriv det to ganger, omtrent 80 ord hver gang. La først den ene fortelle med «jeg». Skriv det så i nær tredje person fra den andre.\n\nSkriv under hver versjon én ting den ikke kan vise. Bestem hvilken av de to tingene fortellingen skal holde skjult, så har du synsvinkelen din.\n\nVil du fortsette, kan du begynne en fortelling på {{productName}} med versjonen du valgte.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Synsvinkel: første, andre eller tredje person?",
  "description": "Første, andre eller tredje person? Se en scene fortalt på fire måter, lær å velge synsvinkel, og bytt uten å miste leserne på veien.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Synsvinkel: sådan vælger du, hvem der fortæller
select pg_temp.publish_guide_translation('point-of-view', 'da', $json${
 "title": "Synsvinkel: sådan vælger du, hvem der fortæller",
 "summary": "En kort scene fortalt i jeg-form, i du-form, tæt på én person og af en fortæller, der ved alt.",
 "subtitle": "Den samme scene fortalt på fire måder, hvad hver synsvinkel kan og ikke kan, og hvordan du skifter uden at miste læserne.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "Synsvinklen er, hvis øjne vi ser fortællingen gennem. I første person er det en karakter, der fortæller: *Jeg åbnede døren.* I anden person er det læseren, der er karakteren: *du åbner døren*. I tredje person er det en fortæller: *hun åbnede døren*. Fortælleren kan holde sig tæt på én person eller vide alt om alle.\n\nValget afgør, hvad læseren får at vide, hvad du kan skjule, og hvor tæt på vi står. Det samme skænderi i et køkken bliver til to forskellige fortællinger, alt efter hvilken side af bordet vi sidder på.\n\nDen hurtigste måde at vælge på er at skrive en kort scene mere end én gang. Her er én, fortalt på fire måder.",
 "steps": [
  {
   "heading": "Første person: »jeg«",
   "body": "Milo, 16 år, står i en butik, hvor hans brors guitar er til salg. Det var ham selv, der solgte den, og han vil ikke have, at ejeren skal genkende ham. Her fortæller han selv.\n\n> Jeg løftede en lampe op, for folk, der bare kigger, plejer at løfte på lamper. Hun så mig gøre det. Jeg tror, jeg var ret overbevisende, lige til jeg opdagede, at den ikke havde noget stik.\n>\n> »Hvad koster guitaren?« sagde jeg. »Jeg er bare nysgerrig.«\n\n**Det får du.** En stemme. Vi hører, hvordan han tænker, og vi kan lide ham, fordi han ikke er så snu, som han håber.\n\n**Det giver du afkald på.** Alt det, han ikke ser eller ved. Vi får ikke at vide, hvad ejeren tænker, medmindre hun viser det. Og hvis han beskriver sine egne brune øjne, lyder det mærkeligt, for ingen tænker på sine øjne med en lampe i hånden.\n\n**Det kan du lege med.** Han kan tage fejl, og han kan lyve for os. En fortæller, vi ikke helt kan tro på, kaldes en upålidelig fortæller. Når Milo siger »jeg er bare nysgerrig«, ved vi allerede, at vi skal være lidt forsigtige med ham.\n\nPrøv første person, når måden, nogen fortæller på, er halvdelen af fornøjelsen."
  },
  {
   "heading": "Tæt tredje person: »han« eller »hun«, inde fra ét hoved",
   "body": "Nu er det en fortæller, der har ordet, men fortælleren står lige bag Milo. Det kaldes tit tæt tredje person eller tredje person med begrænset synsvinkel.\n\n> Milo løftede en lampe op. Det var sådan noget, folk gjorde, når de bare kiggede. Ejeren læste videre, eller i hvert fald holdt hun stadig avisen oppe. Den havde ikke noget stik, lagde han mærke til. Lampen.\n>\n> »Hvad koster guitaren?« sagde han. »Jeg er bare nysgerrig.«\n\nLæs den anden sætning igen. Der står ikke »tænkte Milo« nogen steder. Fortælleren har bare lånt hans måde at tænke på et øjeblik. Det kaldes dækket direkte tale, og det er den, der får tæt tredje person til at føles næsten lige så nær som »jeg«.\n\n**Det får du.** Du er tæt på én person, og du kan alligevel bruge ord, som han ikke selv ville bruge.\n\n**Det giver du afkald på.** Andres tanker. Det, Milo ikke kan vide, får vi heller ikke at vide.\n\n**Små fejl, du kan lede efter.** *Milo blev rød i hovedet* er én: Han kan mærke, at han får varme kinder, men han kan ikke se farven. *Bag ham smilede ejeren* er en anden. Han står med ryggen til hende.\n\nMange romaner i dag er skrevet i tæt tredje person. Er du i tvivl om, hvad du skal vælge, så begynd her. Det er en synsvinkel, der tilgiver meget."
  },
  {
   "heading": "Den alvidende fortæller",
   "body": "Denne fortæller står over butikken og ser dem begge to. Den kaldes alvidende, for den ved simpelthen alt.\n\n> Drengen med lampen troede, at han lignede en kunde. Ejeren troede, at han havde tænkt sig at stjæle noget. De var ærlige mennesker begge to, og i løbet af de næste ti minutter ville de fortælle hinanden fire løgne.\n\n**Det får du.** Du kan gå hvorhen som helst, fortælle, hvad der sker på fredag, og være sjov om det. Vi ved mere end personerne i scenen, og vi ser dem gå lige imod det.\n\n**Det giver du afkald på.** Noget af nærheden. Vi ser mere på Milo, end vi føler med ham.\n\nDet gør Jane Austen i [*Stolthed og fordom*](/s/pride-and-prejudice-6jefuv). Elizabeth har travlt med at holde øje med sin søster og Mr. Bingley, og fortælleren siger til os, at hun »slet ikke anede, at hun selv var ved at blive interessant i hans vens øjne«. I lang tid derefter ved vi noget, som Elizabeth ikke ved.\n\nDenne fortæller har brug for sin egen stemme. Hvis den ved alt og ikke lyder som nogen, kan det føles som en rapport. Kan du lide at tale med læseren, er det måske noget for dig."
  },
  {
   "heading": "Anden person: »du«",
   "body": "I anden person er det læseren, der må stå i butikken.\n\n> Du løfter en lampe op. Du har aldrig i dit liv ønsket dig en lampe. Hun kigger på dig hen over avisen, og du hører dig selv spørge, hvad guitaren koster, bare af nysgerrighed.\n\n**Det får du.** Det går lige på og er lidt ubehageligt, som om nogen fortalte dig, hvad du gjorde i en drøm.\n\n**Det giver du afkald på.** Tålmodighed. Nogle læsere svarer igen: *nej, det gør jeg ikke.* Det er lettere at nyde i tre sider end i tre hundrede.\n\nDet passer til en novelle, et digt eller et kapitel, der skal føles anderledes end de andre. Det er også den almindelige stemme i spil og i fortællinger, hvor læseren vælger, hvad der sker bagefter.\n\nNogle gange er »du« slet ikke læseren. *Du glemte din frakke her* er nogen, der taler til et menneske, der er væk. I virkeligheden er det første person, med et »jeg«, der står i skyggen, og det kan være meget stærkt."
  },
  {
   "heading": "Sådan vælger du synsvinkel",
   "body": "Stil disse spørgsmål, og se, om svarene peger samme vej.\n\n- **Hvem har mest at miste?** Den person giver os som regel den bedste plads.\n- **Hvem kender ikke hemmeligheden?** Hvis fortællingen har en, og fortælleren kender den, skal du forklare, hvorfor vi ikke får den at vide.\n- **Hvem er til stede i de vigtige scener?** Hvis din fortæller hører om alting i telefonen, så led efter en anden.\n- **Hvis stemme kunne du tænke dig at lytte til i et år?**\n\nI fortællingen om Milo er der tre at vælge imellem. Milo har mest at miste. Hans bror ved for meget, for det var ham, der købte guitaren. Butiksejeren er kun med i to scener, og hun har de sjoveste replikker.\n\nDet taler for Milo, i første person eller tæt tredje. Men prøv også ejeren på en side. En fortælling om en dreng med dårlig samvittighed, fortalt af en kvinde, der gennemskuer ham fra det første minut, er en anden fortælling, og måske er det den, ingen andre ville skrive."
  },
  {
   "heading": "Prøv det af: skriv det samme øjeblik to gange",
   "body": "Her er det samme minut fra ejerens side.\n\n> Han kom om tirsdagen, når der var stille. Han løftede altid på lampen. Hun havde overvejet at sætte et stik på den, bare for at være sød.\n>\n> »Hvad koster guitaren?« sagde han. »Jeg er bare nysgerrig.«\n>\n> Tre uger tidligere havde den samme dreng stået på det samme sted og talt sine penge to gange. Han havde heller ikke set glad ud dengang.\n\nLæg nu de to ved siden af hinanden.\n\n- **Fra Milos side** får vi noget sjovt og lidt spænding. Kan hun kende ham igen?\n- **Fra hendes side** er den spænding der slet ikke. Hun har vidst, hvem han er, fra starten. Det, vi får, er noget mildere og et nyt spørgsmål: Hvorfor venter hun på, at han siger det?\n\nNår du har to versioner, så se på, hvad hver af dem ikke kan vise. Nogle gange er det, der mangler, netop det, der får fortællingen til at virke. Hvis læseren skal være nervøs sammen med Milo, må den ikke vide, at ejeren er venlig. Hvis læseren skal have ondt af ham, så lad os se ham gennem hende."
  },
  {
   "heading": "Skift synsvinkel uden at miste nogen",
   "body": "Du kan have mere end én fortæller. Robert Louis Stevenson lader Jim fortælle [*Skatteøen*](/s/treasure-island-tiquoi). Så løber Jim alene ind på øen, og der sker noget vigtigt på skibet. Derfor tager doktoren over i tre kapitler, og hvert af dem siger det allerede i titlen: »Doktoren fortsætter fortællingen«. Så kommer Jim tilbage.\n\nStevenson skiftede, fordi han havde en grund, han gjorde det mellem kapitlerne, og han sagde det til os med det samme.\n\nDet, der forvirrer, er at skifte midt i en scene.\n\n> Milo håbede, at hun ikke havde genkendt ham. Det havde hun selvfølgelig, og hun havde ondt af ham. Han spekulerede på, om hun havde set hans hænder ryste. Hun tænkte, at han så ud til at fryse.\n\nPå engelsk kaldes det *head-hopping*, at hoppe mellem hoveder. Vi er aldrig længe nok på ét sted til at føle noget. Vælg en af dem til scenen. Har du brug for den anden, så begynd en ny scene eller et nyt kapitel, og tag et navn og en tanke med i den første linje, så vi ved, hvor vi er.\n\nDen alvidende fortæller må gerne bevæge sig mellem personerne, for den er en tredje, der ser på dem begge. Det virker, når vi kan mærke, at nogen fører os."
  },
  {
   "heading": "Se, hvem der fortæller hvad",
   "body": "Hvis din fortælling har to eller flere synsvinkler, så lav en liste: én linje for hvert kapitel med navnet på den, der fortæller. Så ser du mønstre, du ikke har planlagt.\n\n- Én person fortæller syv kapitler i træk, og så møder vi den anden igen som en fremmed.\n- Nogen fortæller et enkelt kapitel, og vi hører aldrig fra dem igen.\n- Kapitlet med den store hemmelighed bliver fortalt af den eneste, der kan afsløre den.\n\nIntet af det er forkert. Det hele er værd at se på en ekstra gang.\n\nPå {{productName}} kan du gøre det i Story Atlas, den private plan, der følger med hver fortælling. I planen for hvert kapitel vælger du, hvem der har synsvinklen. Åbn så Handling, og vælg »Synsvinkel«. Hver karakter får sin egen række med sine kapitler i bogens rækkefølge. Hvis en række kun har ét kapitel, så spørg dig selv, hvad det kapitel ville miste, hvis en anden fortalte det.\n\nMed én fortæller har du ikke brug for noget af det her, og én fortæller er rigeligt til de fleste fortællinger."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder om ét øjeblik fra to sider. Skriv dit eget først, hvis du kan. Her flytter en dreng ud af sin tantes lejlighed.\n\n**Første person, drengen**\n\n> Jeg bar selv den sidste kasse ned. Min tante stod i døren og fortalte om parkeringsreglerne. Jeg har ikke nogen bil. Jeg sagde tak, og hun sagde, at lyset på trappen går ud efter to minutter.\n\n**Tæt tredje person, tanten**\n\n> Der måtte være noget mere. Hun havde sagt det med parkeringen og lyset. Hvis hun kom i tanke om en ting til, var han nødt til at blive stående og høre på den. »Døren binder,« sagde hun, »om vinteren.« Det vidste han godt. Han havde boet her i seks år.\n\n**Hvad kan den første ikke vise?** At hun prøver at holde på ham. Drengen synes bare, hun er mærkelig.\n\n**Hvad kan den anden ikke vise?** Om han har lagt mærke til det.\n\nHvis fortællingen handler om en dreng, der langt senere finder ud af, hvor elsket han var, er den første bedst, for han skal kunne overse det. Handler den om at give slip på nogen, er den tantens."
  }
 ],
 "example": {
  "title": "Stolthed og fordom",
  "author": "Jane Austen",
  "text": "Læs kapitel et til seks. Læg mærke til, hvornår fortælleren siger noget, som ingen i rummet ved, og hvornår du ser gennem Elizabeths øjne. Skiftet er så blødt, at du måske må gå tilbage for at finde det. Spørg dig selv, hvad du ville have troet om Mr. Darcy, hvis hun havde fortalt det hele selv.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Ét øjeblik, to sider",
  "text": "Vælg et lille øjeblik med to personer: et farvel, en gave, der ikke er helt rigtig, en regning på en café.\n\nSkriv det to gange, cirka 80 ord hver gang. Lad først den ene fortælle med »jeg«. Skriv det så i tæt tredje person fra den anden.\n\nSkriv under hver version én ting, som den ikke kan vise. Beslut, hvilken af de to ting din fortælling skal holde skjult, så har du din synsvinkel.\n\nVil du fortsætte, kan du begynde en fortælling på {{productName}} med den version, du valgte.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Synsvinkel: første, anden eller tredje person?",
  "description": "Første, anden eller tredje person? Se en scene fortalt på fire måder, lær at vælge synsvinkel, og skift uden at miste læserne undervejs.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Erzählperspektive: Wer erzählt deine Geschichte?
select pg_temp.publish_guide_translation('point-of-view', 'de', $json${
 "title": "Erzählperspektive: Wer erzählt deine Geschichte?",
 "summary": "Eine kurze Szene in der Ich-Form, in der Du-Form, nah an einer Figur und von einer Stimme erzählt, die alles weiß.",
 "subtitle": "Dieselbe Szene auf vier Arten erzählt, was jede Perspektive kann und was nicht, und wie du wechselst, ohne jemanden zu verlieren.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "Die Erzählperspektive sagt, durch wessen Augen wir die Geschichte sehen. In der ersten Person erzählt eine Figur selbst: *Ich öffnete die Tür.* In der zweiten Person ist, wer liest, selbst die Figur: *Du öffnest die Tür*. In der dritten Person erzählt eine Stimme von außen: *Sie öffnete die Tür*. Diese Stimme kann nah bei einer Person bleiben oder alles über alle wissen.\n\nDie Wahl entscheidet, was wir beim Lesen erfahren, was du verbergen kannst und wie nah wir dran sind. Derselbe Streit in einer Küche wird zu zwei verschiedenen Geschichten, je nachdem, auf welcher Seite des Tisches wir sitzen.\n\nAm schnellsten findest du es heraus, wenn du eine kurze Szene mehr als einmal schreibst. Hier ist eine, auf vier Arten erzählt.",
 "steps": [
  {
   "heading": "Erste Person: „ich“",
   "body": "Milo, 16, steht in einem Laden, in dem die Gitarre seines Bruders zum Verkauf steht. Er hat sie selbst verkauft und will nicht, dass die Besitzerin ihn erkennt. Hier erzählt er.\n\n> Ich nahm eine Lampe in die Hand, weil Leute, die sich nur umsehen, immer Lampen in die Hand nehmen. Sie sah mir dabei zu. Ich glaube, ich war ziemlich überzeugend, bis ich merkte, dass die Lampe keinen Stecker hatte.\n>\n> „Was kostet die Gitarre?“, sagte ich. „Nur so aus Neugier.“\n\n**Das bekommst du.** Eine Stimme. Wir hören, wie er denkt, und wir mögen ihn, weil er nicht so schlau ist, wie er hofft.\n\n**Das gibst du auf.** Alles, was er nicht sieht oder weiß. Was die Besitzerin denkt, erfahren wir nur, wenn sie es zeigt. Und wenn er seine eigenen braunen Augen beschreibt, klingt das seltsam, denn mit einer Lampe in der Hand denkt niemand an seine Augen.\n\n**Damit kannst du spielen.** Er kann sich irren, und er kann uns anlügen. Wenn wir einer Erzählstimme nicht ganz glauben können, nennt man das unzuverlässiges Erzählen. Sobald Milo „nur so aus Neugier“ sagt, wissen wir schon, dass wir bei ihm ein bisschen aufpassen sollten.\n\nProbier die erste Person, wenn die Art, wie jemand erzählt, das halbe Vergnügen ist."
  },
  {
   "heading": "Nahe dritte Person: „er“ oder „sie“, aus einem Kopf",
   "body": "Jetzt erzählt eine Stimme von außen, aber sie bleibt dicht hinter Milo. Das heißt personale Erzählperspektive. Viele sagen auch einfach nahe dritte Person.\n\n> Milo nahm eine Lampe in die Hand. Das machte man so, wenn man sich nur umsah. Die Besitzerin las weiter, oder jedenfalls hielt sie weiter ihre Zeitung. Sie hatte keinen Stecker, stellte er fest. Die Lampe.\n>\n> „Was kostet die Gitarre?“, sagte er. „Nur so aus Neugier.“\n\nLies den zweiten Satz noch einmal. Nirgends steht „dachte Milo“. Die Erzählstimme hat sich einfach für einen Moment seine Art zu denken geliehen. Das nennt man erlebte Rede, und sie sorgt dafür, dass sich die nahe dritte Person fast so nah anfühlt wie ein „Ich“.\n\n**Das bekommst du.** Du bist nah an einer Person und kannst trotzdem Wörter benutzen, die sie selbst nicht benutzen würde.\n\n**Das gibst du auf.** Die Gedanken der anderen. Was Milo nicht wissen kann, erfahren wir auch nicht.\n\n**Kleine Ausrutscher, nach denen du suchen kannst.** *Milo wurde rot* ist einer: Er kann spüren, dass sein Gesicht heiß wird, aber die Farbe sieht er nicht. *Hinter ihm lächelte die Besitzerin* ist ein anderer. Er steht mit dem Rücken zu ihr.\n\nViele Romane sind heute in der nahen dritten Person geschrieben. Wenn du nicht weißt, was du nehmen sollst, fang hier an. Sie verzeiht eine Menge."
  },
  {
   "heading": "Allwissend: Eine Stimme, die alles weiß",
   "body": "Diese Stimme steht über dem Laden und sieht beide. Man nennt sie allwissend oder auktorial.\n\n> Der Junge mit der Lampe glaubte, dass er wie ein Kunde aussah. Die Besitzerin glaubte, dass er gleich etwas stehlen würde. Sie waren beide ehrliche Menschen, und in den nächsten zehn Minuten sollten sie einander vier Lügen erzählen.\n\n**Das bekommst du.** Du kannst überallhin, uns verraten, was am Freitag passiert, und dabei lustig sein. Wir wissen mehr als die Leute in der Szene und sehen zu, wie sie darauf zulaufen.\n\n**Das gibst du auf.** Etwas Nähe. Wir sehen Milo eher an, als dass wir mit ihm fühlen.\n\nSo macht es Jane Austen in [*Stolz und Vorurteil*](/s/pride-and-prejudice-6jefuv). Elizabeth ist damit beschäftigt, ihre Schwester und Mr. Bingley zu beobachten, und die Erzählstimme verrät uns, dass sie „nicht im Geringsten ahnte, dass sie selbst in den Augen seines Freundes allmählich interessant wurde“. Danach wissen wir lange etwas, das Elizabeth nicht weiß.\n\nDiese Stimme braucht einen eigenen Klang. Wenn sie alles weiß und nach niemandem klingt, liest sie sich leicht wie ein Bericht. Wenn du gern mit den Leuten plauderst, die dich lesen, liegt sie dir vielleicht."
  },
  {
   "heading": "Zweite Person: „du“",
   "body": "In der zweiten Person stehst du beim Lesen selbst im Laden.\n\n> Du nimmst eine Lampe in die Hand. Du wolltest noch nie im Leben eine Lampe haben. Sie beobachtet dich über die Zeitung hinweg, und du hörst dich fragen, was die Gitarre kostet, nur so aus Neugier.\n\n**Das bekommst du.** Es ist unmittelbar und ein bisschen unangenehm, als würde dir jemand erzählen, was du in einem Traum getan hast.\n\n**Das gibst du auf.** Geduld. Manche widersprechen beim Lesen: *Nein, das tue ich nicht.* Drei Seiten lang macht es leichter Spaß als dreihundert.\n\nEs passt gut zu einer Kurzgeschichte, einem Gedicht oder einem Kapitel, das sich anders anfühlen soll als die übrigen. Es ist auch die übliche Stimme in Spielen und in Geschichten, bei denen man selbst wählt, was als Nächstes passiert.\n\nManchmal ist mit „du“ gar nicht gemeint, wer gerade liest. *Du hast deinen Mantel hier vergessen* sagt jemand zu einem Menschen, der fort ist. Eigentlich ist das die erste Person, mit einem „Ich“, das im Schatten steht, und es kann sehr stark sein."
  },
  {
   "heading": "So wählst du eine Erzählperspektive",
   "body": "Stell dir diese Fragen und schau, ob die Antworten in dieselbe Richtung zeigen.\n\n- **Wer hat am meisten zu verlieren?** Diese Person gibt uns meistens den besten Platz.\n- **Wer kennt das Geheimnis nicht?** Wenn deine Geschichte eins hat und deine Erzählstimme es kennt, musst du erklären, warum sie es uns verschweigt.\n- **Wer ist bei den wichtigen Szenen dabei?** Wenn deine Erzählfigur alles nur am Telefon erfährt, such dir eine andere.\n- **Wessen Stimme würdest du gern ein Jahr lang zuhören?**\n\nBei Milos Geschichte kommen drei infrage. Milo hat am meisten zu verlieren. Sein Bruder weiß zu viel, denn er hat die Gitarre selbst gekauft. Die Besitzerin des Ladens ist nur bei zwei Szenen dabei, und sie hat die besten Witze.\n\nDas spricht für Milo, in der ersten oder der nahen dritten Person. Aber probier auch die Besitzerin eine Seite lang aus. Eine Geschichte über einen Jungen mit schlechtem Gewissen, erzählt von einer Frau, die ihn von der ersten Minute an durchschaut, ist eine andere Geschichte, und vielleicht ist es die, die sonst niemand schreiben würde."
  },
  {
   "heading": "Der Test: Schreib denselben Moment zweimal",
   "body": "Hier ist dieselbe Minute von der Besitzerin aus gesehen.\n\n> Er kam immer dienstags, wenn wenig los war. Jedes Mal nahm er die Lampe in die Hand. Sie hatte schon überlegt, einen Stecker dranzumachen, um nett zu sein.\n>\n> „Was kostet die Gitarre?“, sagte er. „Nur so aus Neugier.“\n>\n> Vor drei Wochen hatte derselbe Junge an derselben Stelle gestanden und zweimal sein Geld gezählt. Glücklich hatte er da auch nicht ausgesehen.\n\nLeg die beiden jetzt nebeneinander.\n\n- **Von Milo aus** haben wir einen Witz und ein bisschen Spannung. Wird sie ihn erkennen?\n- **Von ihr aus** gibt es diese Spannung gar nicht. Sie weiß von Anfang an, wer er ist. Dafür haben wir etwas Sanfteres und eine neue Frage: Warum wartet sie darauf, dass er es sagt?\n\nWenn du zwei Fassungen hast, schau dir an, was jede nicht zeigen kann. Manchmal funktioniert die Geschichte gerade durch das, was fehlt. Wenn wir mit Milo bangen sollen, dürfen wir nicht wissen, dass die Besitzerin nett ist. Wenn er uns leidtun soll, lass uns ihn mit ihren Augen sehen."
  },
  {
   "heading": "Die Perspektive wechseln, ohne jemanden zu verlieren",
   "body": "Du kannst mehr als eine Figur erzählen lassen. Robert Louis Stevenson lässt Jim [*Die Schatzinsel*](/s/treasure-island-tiquoi) erzählen. Dann rennt Jim allein auf die Insel, und auf dem Schiff passiert etwas Wichtiges. Also übernimmt für drei Kapitel der Doktor, und jedes sagt es schon im Titel: „Der Doktor erzählt weiter“. Danach kommt Jim zurück.\n\nStevenson wechselte, weil er einen Grund hatte, er tat es zwischen den Kapiteln, und er sagte es uns sofort.\n\nVerwirrend wird es, wenn du mitten in einer Szene wechselst.\n\n> Milo hoffte, dass sie ihn nicht erkannt hatte. Natürlich hatte sie das, und er tat ihr leid. Er fragte sich, ob sie gesehen hatte, wie seine Hände zitterten. Sie fand, dass er verfroren aussah.\n\nAuf Englisch heißt das *head-hopping*, von Kopf zu Kopf springen. Wir sind nirgends lange genug, um etwas zu fühlen. Entscheide dich in der Szene für einen Kopf. Wenn du den anderen brauchst, fang eine neue Szene oder ein neues Kapitel an und bring in der ersten Zeile einen Namen und einen Gedanken unter, damit wir wissen, wo wir sind.\n\nDie allwissende Stimme darf zwischen den Leuten hin und her gehen, denn sie steht daneben und sieht beide an. Das klappt, wenn wir spüren, dass uns jemand führt."
  },
  {
   "heading": "Sieh nach, wer was erzählt",
   "body": "Wenn deine Geschichte zwei oder mehr Perspektiven hat, mach eine Liste: eine Zeile pro Kapitel, mit dem Namen der Person, die erzählt. Du wirst Muster sehen, die du nicht geplant hast.\n\n- Eine Person erzählt sieben Kapitel hintereinander, und dann ist uns die andere wieder fremd.\n- Jemand erzählt ein einziges Kapitel und meldet sich nie wieder.\n- Das Kapitel mit dem großen Geheimnis erzählt ausgerechnet die einzige Person, die es verraten könnte.\n\nNichts davon ist falsch. Alles davon ist einen zweiten Blick wert.\n\nAuf {{productName}} geht das im Story Atlas, dem privaten Plan, der zu jeder Geschichte gehört. Im Plan jedes Kapitels wählst du, aus wessen Perspektive es erzählt wird. Öffne dann den Handlungsstrang und wähle „Erzählperspektive“. Jede Figur bekommt eine eigene Spur mit ihren Kapiteln in der Reihenfolge des Buches. Wenn in einer Spur nur ein Kapitel steht, frag dich, was dieses Kapitel verlieren würde, wenn jemand anderes es erzählte.\n\nMit nur einer Erzählstimme brauchst du nichts davon, und eine reicht für die meisten Geschichten völlig aus."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "Die Übung unten verlangt einen Moment von zwei Seiten. Schreib erst deinen eigenen, wenn du kannst. Hier zieht ein Junge aus der Wohnung seiner Tante aus.\n\n**Erste Person, der Junge**\n\n> Die letzte Kiste trug ich allein runter. Meine Tante stand in der Tür und erklärte mir die Parkregeln. Ich habe kein Auto. Ich sagte danke, und sie sagte, dass das Licht im Treppenhaus nach zwei Minuten ausgeht.\n\n**Nahe dritte Person, die Tante**\n\n> Es musste doch noch etwas geben. Das mit dem Parken hatte sie ihm gesagt, das mit dem Licht auch. Wenn ihr noch etwas einfiel, musste er stehen bleiben und zuhören. „Die Tür klemmt“, sagte sie, „im Winter.“ Das wusste er. Er hatte sechs Jahre hier gewohnt.\n\n**Was kann die erste Fassung nicht zeigen?** Dass sie versucht, ihn dazubehalten. Der Junge findet sie nur seltsam.\n\n**Was kann die zweite nicht zeigen?** Ob er es gemerkt hat.\n\nWenn es um einen Jungen geht, der erst viel später begreift, wie sehr er geliebt wurde, ist die erste besser, denn er muss es übersehen können. Wenn es darum geht, jemanden gehen zu lassen, gehört die Geschichte der Tante."
  }
 ],
 "example": {
  "title": "Stolz und Vorurteil",
  "author": "Jane Austen",
  "text": "Lies die Kapitel eins bis sechs. Achte darauf, wann die Erzählstimme etwas sagt, das niemand im Raum weiß, und wann du durch Elizabeths Augen siehst. Der Übergang ist so weich, dass du vielleicht zurückblättern musst, um ihn zu finden. Frag dich, was du über Mr. Darcy geglaubt hättest, wenn sie alles selbst erzählt hätte.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Ein Moment, zwei Seiten",
  "text": "Such dir einen kleinen Moment mit zwei Personen: einen Abschied, ein Geschenk, das nicht ganz passt, eine Rechnung im Café.\n\nSchreib ihn zweimal, jeweils ungefähr 80 Wörter. Lass zuerst die eine Person in der Ich-Form erzählen. Schreib ihn dann in der nahen dritten Person von der anderen aus.\n\nNotiere unter jeder Fassung eine Sache, die sie nicht zeigen kann. Entscheide, welche der beiden Sachen deine Geschichte verbergen soll, und du hast deine Erzählperspektive.\n\nWenn du weitermachen willst, fang auf {{productName}} eine Geschichte mit der Fassung an, die du gewählt hast.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Erzählperspektive: erste, zweite oder dritte Person?",
  "description": "Erste, zweite oder dritte Person? Sieh dieselbe Szene in vier Perspektiven, finde die passende und wechsle, ohne jemanden zu verlieren.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Point de vue narratif : choisir qui raconte l’histoire
select pg_temp.publish_guide_translation('point-of-view', 'fr', $json${
 "title": "Point de vue narratif : choisir qui raconte l’histoire",
 "summary": "Une courte scène racontée avec « je », avec « tu », tout près d’un personnage et par quelqu’un qui sait tout.",
 "subtitle": "La même scène racontée de quatre façons, ce que chaque point de vue peut et ne peut pas faire, et comment en changer sans perdre personne.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "Le point de vue, c’est les yeux par lesquels on voit l’histoire. À la première personne, un personnage raconte : *J’ai ouvert la porte.* À la deuxième personne, la personne qui lit est le personnage : *tu ouvres la porte*. À la troisième personne, une voix raconte de l’extérieur : *elle ouvrit la porte*. Cette voix peut rester tout près d’une seule personne ou tout savoir sur tout le monde.\n\nCe choix décide de ce qu’on apprend en lisant, de ce que tu peux cacher et de la distance à laquelle on se trouve. La même dispute dans une cuisine donne deux histoires différentes, selon le côté de la table où l’on est assis.\n\nLe plus rapide pour choisir, c’est d’écrire une courte scène plusieurs fois. En voici une, racontée de quatre façons.",
 "steps": [
  {
   "heading": "La première personne : « je »",
   "body": "Milo, 16 ans, est dans une boutique où la guitare de son frère est à vendre. C’est lui qui l’a vendue, et il ne veut pas que la patronne le reconnaisse. Ici, c’est lui qui raconte.\n\n> J’ai pris une lampe, parce que les gens qui ne font que regarder prennent toujours des lampes. Elle m’a regardé faire. Je crois que j’étais assez convaincant, jusqu’au moment où j’ai vu que la lampe n’avait pas de prise.\n>\n> — Elle coûte combien, la guitare ? j’ai dit. Simple curiosité.\n\n**Ce que tu gagnes.** Une voix. On entend comment il pense, et on l’aime bien parce qu’il n’est pas aussi malin qu’il l’espère.\n\n**Ce que tu perds.** Tout ce qu’il ne voit pas ou ne sait pas. On ne peut pas savoir ce que pense la patronne, sauf si elle le montre. Et s’il décrit ses propres yeux marron, ça sonne bizarre, parce que personne ne pense à ses yeux en tenant une lampe.\n\n**Ce avec quoi tu peux jouer.** Il peut se tromper, et il peut nous mentir. Quand on ne peut pas tout à fait croire la personne qui raconte, on parle de narrateur non fiable. Quand Milo dit « simple curiosité », on sait déjà qu’il vaut mieux se méfier un peu.\n\nEssaie la première personne quand la façon de raconter fait la moitié du plaisir."
  },
  {
   "heading": "La troisième personne limitée : « il » ou « elle », dans une seule tête",
   "body": "Maintenant, une voix raconte de l’extérieur, mais elle reste juste derrière Milo. C’est la troisième personne limitée, qu’on appelle aussi focalisation interne.\n\n> Milo prit une lampe. C’était ce qu’on faisait quand on voulait juste regarder. La patronne continua de lire, ou du moins de tenir son journal. Elle n’avait pas de prise, remarqua-t-il. La lampe.\n>\n> — Elle coûte combien, la guitare ? dit-il. Simple curiosité.\n\nRelis la deuxième phrase. Nulle part il n’est écrit « pensa Milo ». La voix lui a simplement emprunté sa façon de penser pendant un instant. Ça s’appelle le style indirect libre, et c’est grâce à lui que cette troisième personne paraît presque aussi proche qu’un « je ».\n\n**Ce que tu gagnes.** On est tout près d’une personne, et tu peux quand même employer des mots qu’elle n’emploierait pas.\n\n**Ce que tu perds.** Les pensées des autres. Ce que Milo ne peut pas savoir, on ne le sait pas non plus.\n\n**Les petits faux pas à repérer.** *Milo devint tout rouge* en est un : il peut sentir son visage chauffer, mais il ne peut pas voir la couleur. *Derrière lui, la patronne sourit* en est un autre. Il lui tourne le dos.\n\nBeaucoup de romans d’aujourd’hui sont écrits comme ça. Si tu ne sais pas quoi choisir, commence ici. C’est un point de vue qui pardonne beaucoup."
  },
  {
   "heading": "Le narrateur omniscient : une voix qui sait tout",
   "body": "Cette voix se tient au-dessus de la boutique et les voit tous les deux. On l’appelle narrateur omniscient, et omniscient veut dire « qui sait tout ».\n\n> Le garçon à la lampe croyait avoir l’air d’un client. La patronne croyait qu’il allait voler quelque chose. C’étaient deux personnes honnêtes, et dans les dix minutes qui suivirent, elles allaient se dire quatre mensonges.\n\n**Ce que tu gagnes.** Tu peux aller partout, nous dire ce qui se passera vendredi et en rire. On en sait plus que les gens de la scène, et on les regarde aller droit vers ce qui les attend.\n\n**Ce que tu perds.** Un peu de proximité. On regarde Milo plus qu’on ne ressent avec lui.\n\nC’est ce que fait Jane Austen dans [*Orgueil et Préjugés*](/s/pride-and-prejudice-6jefuv). Elizabeth est occupée à observer sa sœur et M. Bingley, et la voix nous dit qu’elle « était loin de se douter qu’elle devenait elle-même un objet d’intérêt aux yeux de son ami ». Pendant longtemps, après ça, on sait quelque chose qu’Elizabeth ignore.\n\nIl faut à cette voix un ton bien à elle. Si elle sait tout mais qu’on n’y entend personne, on peut avoir l’impression de lire un rapport. Si tu aimes parler à ceux qui te lisent, tu vas peut-être l’adorer."
  },
  {
   "heading": "La deuxième personne : « tu »",
   "body": "À la deuxième personne, c’est la personne qui lit qu’on met dans la boutique.\n\n> Tu prends une lampe. Tu n’as jamais eu envie d’une lampe de ta vie. Elle t’observe par-dessus le journal, et tu t’entends demander combien coûte la guitare, simple curiosité.\n\n**Ce que tu gagnes.** C’est immédiat et un peu dérangeant, comme si quelqu’un te racontait ce que tu as fait dans un rêve.\n\n**Ce que tu perds.** De la patience. Certains répondent en lisant : *non, pas du tout.* C’est plus facile à aimer pendant trois pages que pendant trois cents.\n\nÇa va bien à une nouvelle, à un poème ou à un chapitre qui doit paraître différent des autres. C’est aussi la voix habituelle des jeux et des histoires où l’on choisit soi-même la suite. En français, « vous » est possible aussi.\n\nParfois, « tu » n’est pas du tout la personne qui lit. *Tu as laissé ton manteau ici*, c’est quelqu’un qui parle à une personne partie. Au fond, c’est la première personne, avec un « je » qui se tient dans l’ombre, et ça peut être très fort."
  },
  {
   "heading": "Comment choisir un point de vue",
   "body": "Pose-toi ces questions, et regarde si les réponses vont dans le même sens.\n\n- **Qui a le plus à perdre ?** Cette personne nous donne en général la meilleure place.\n- **Qui ne connaît pas le secret ?** Si ton histoire en a un et que la voix qui raconte le connaît, il faudra expliquer pourquoi elle ne nous le dit pas.\n- **Qui est là pendant les scènes importantes ?** Si ton narrateur apprend tout par téléphone, cherche quelqu’un d’autre.\n- **Quelle voix aimerais-tu écouter pendant un an ?**\n\nPour l’histoire de Milo, il y a trois possibilités. Milo a le plus à perdre. Son frère en sait trop, puisque c’est lui qui a acheté la guitare. La patronne de la boutique ne voit que deux scènes, et c’est elle qui a les meilleures blagues.\n\nTout ça fait pencher pour Milo, à la première personne ou à la troisième personne limitée. Mais essaie aussi la patronne, le temps d’une page. L’histoire d’un garçon qui a mauvaise conscience, racontée par une femme qui l’a percé à jour dès la première minute, est une autre histoire, et c’est peut-être celle que personne d’autre n’écrirait."
  },
  {
   "heading": "Fais le test : écris deux fois le même moment",
   "body": "Voici la même minute, du côté de la patronne.\n\n> Il venait le mardi, quand c’était calme. Il prenait toujours la lampe. Elle avait pensé à y mettre une prise, par gentillesse.\n>\n> — Elle coûte combien, la guitare ? dit-il. Simple curiosité.\n>\n> Trois semaines plus tôt, le même garçon s’était tenu au même endroit et avait compté son argent deux fois. Il n’avait pas l’air heureux ce jour-là non plus.\n\nMets maintenant les deux côte à côte.\n\n- **Du côté de Milo,** on a une blague et un peu de tension. Est-ce qu’elle va le reconnaître ?\n- **De son côté à elle,** cette tension n’existe pas du tout. Elle sait depuis le début qui il est. On a quelque chose de plus doux, et une nouvelle question : pourquoi attend-elle qu’il le dise ?\n\nQuand tu as deux versions, regarde ce que chacune ne peut pas montrer. Parfois, c’est justement ce qui manque qui fait marcher l’histoire. Si tu veux qu’on s’inquiète avec Milo, on ne doit pas savoir que la patronne est gentille. Si tu veux qu’on ait de la peine pour lui, montre-le à travers elle."
  },
  {
   "heading": "Changer de point de vue sans perdre personne",
   "body": "Tu peux avoir plusieurs narrateurs. Robert Louis Stevenson laisse Jim raconter [*L’Île au trésor*](/s/treasure-island-tiquoi). Puis Jim part en courant, seul, vers l’intérieur de l’île, et quelque chose d’important se passe sur le bateau. Alors, pendant trois chapitres, c’est le docteur qui prend la parole, et chacun l’annonce dans son titre : « Suite du récit par le docteur ». Ensuite, Jim revient.\n\nStevenson a changé parce qu’il avait une raison, il l’a fait entre deux chapitres, et il nous l’a dit tout de suite.\n\nCe qui embrouille, c’est de changer au milieu d’une scène.\n\n> Milo espérait qu’elle ne l’avait pas reconnu. Bien sûr que si, et il lui faisait de la peine. Il se demanda si elle avait vu ses mains trembler. Elle se dit qu’il avait l’air d’avoir froid.\n\nEn anglais, on appelle ça *head-hopping*, sauter d’une tête à l’autre. On n’est jamais assez longtemps au même endroit pour ressentir quelque chose. Choisis une seule tête pour la scène. Si tu as besoin de l’autre, commence une nouvelle scène ou un nouveau chapitre, et mets un nom et une pensée dès la première ligne pour qu’on sache où on est.\n\nLe narrateur omniscient, lui, a le droit de passer de l’un à l’autre, parce que c’est une troisième personne qui les regarde tous les deux. Ça marche quand on sent que quelqu’un nous guide."
  },
  {
   "heading": "Regarde qui raconte quoi",
   "body": "Si ton histoire a deux points de vue ou plus, fais une liste : une ligne par chapitre, avec le nom de la personne qui raconte. Tu verras des choses que tu n’avais pas prévues.\n\n- Une personne raconte sept chapitres de suite, et quand on retrouve l’autre, on ne la connaît plus.\n- Quelqu’un raconte un seul chapitre, et on ne l’entend plus jamais.\n- Le chapitre du grand secret est raconté par la seule personne qui pourrait le trahir.\n\nRien de tout ça n’est une faute. Tout ça mérite un deuxième coup d’œil.\n\nSur {{productName}}, tu peux le faire dans le Story Atlas, le plan privé qui accompagne chaque histoire. Dans le plan de chaque chapitre, choisis qui a le point de vue. Ouvre ensuite Intrigue et choisis « Point de vue ». Chaque personnage a sa ligne, avec ses chapitres dans l’ordre du livre. Si une ligne ne contient qu’un chapitre, demande-toi ce que ce chapitre perdrait si quelqu’un d’autre le racontait.\n\nAvec un seul narrateur, tu n’as besoin de rien de tout ça, et un seul suffit largement pour la plupart des histoires."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous demande un moment vu de deux côtés. Écris d’abord le tien, si tu peux. Ici, un garçon quitte l’appartement de sa tante.\n\n**Première personne, le garçon**\n\n> J’ai descendu le dernier carton tout seul. Ma tante était sur le pas de la porte et m’expliquait les règles de stationnement. Je n’ai pas de voiture. J’ai dit merci, et elle a dit que la lumière de l’escalier s’éteint au bout de deux minutes.\n\n**Troisième personne limitée, la tante**\n\n> Il devait bien y avoir autre chose. Elle lui avait parlé du stationnement et de la lumière. Si elle trouvait encore une chose, il serait obligé de rester là à l’écouter. « La porte coince, dit-elle, en hiver. » Il le savait. Il avait vécu six ans ici.\n\n**Qu’est-ce que la première ne peut pas montrer ?** Qu’elle essaie de le retenir. Le garçon la trouve seulement bizarre.\n\n**Qu’est-ce que la deuxième ne peut pas montrer ?** S’il l’a remarqué.\n\nSi l’histoire parle d’un garçon qui découvre plus tard à quel point on l’aimait, la première est meilleure, parce qu’il doit pouvoir passer à côté. Si elle parle de laisser partir quelqu’un, elle appartient à la tante."
  }
 ],
 "example": {
  "title": "Orgueil et Préjugés",
  "author": "Jane Austen",
  "text": "Lis les chapitres un à six. Repère les moments où la voix qui raconte te dit une chose que personne dans la pièce ne sait, et ceux où tu regardes par les yeux d’Elizabeth. Le passage est si discret qu’il te faudra peut-être revenir en arrière pour le trouver. Demande-toi ce que tu aurais cru de M. Darcy si elle avait raconté toute l’histoire elle-même.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Un moment, deux côtés",
  "text": "Choisis un petit moment avec deux personnes : un au revoir, un cadeau pas tout à fait réussi, une addition dans un café.\n\nÉcris-le deux fois, environ 80 mots à chaque fois. Laisse d’abord l’une des deux raconter avec « je ». Écris-le ensuite à la troisième personne limitée, du côté de l’autre.\n\nSous chaque version, note une chose qu’elle ne peut pas montrer. Décide laquelle des deux ton histoire doit garder cachée, et tu as ton point de vue.\n\nSi tu veux continuer, commence une histoire sur {{productName}} avec la version que tu as choisie.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Point de vue narratif : première, deuxième ou troisième personne ?",
  "description": "Première, deuxième ou troisième personne ? Une scène racontée de quatre façons, pour choisir ton point de vue et en changer sans perdre personne.",
  "hidden": false
 }
}$json$::jsonb);

-- es: El punto de vista: cómo elegir quién cuenta la historia
select pg_temp.publish_guide_translation('point-of-view', 'es', $json${
 "title": "El punto de vista: cómo elegir quién cuenta la historia",
 "summary": "Una escena corta contada con “yo”, con “tú”, muy cerca de un personaje y por una voz que lo sabe todo.",
 "subtitle": "La misma escena contada de cuatro maneras, qué puede y qué no puede hacer cada punto de vista, y cómo cambiarlo sin perder a nadie.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "El punto de vista son los ojos con los que vemos la historia. En primera persona la cuenta un personaje: *Abrí la puerta.* En segunda persona, quien lee es el personaje: *abres la puerta*. En tercera persona la cuenta una voz desde fuera: *ella abrió la puerta*. Esa voz puede quedarse cerca de una sola persona o saberlo todo de todo el mundo.\n\nLa elección decide qué sabemos al leer, qué puedes esconder y a qué distancia estamos. La misma discusión en una cocina se convierte en dos historias distintas, según el lado de la mesa en que nos sentemos.\n\nLa manera más rápida de elegir es escribir una escena corta más de una vez. Aquí hay una, contada de cuatro maneras.",
 "steps": [
  {
   "heading": "Primera persona: “yo”",
   "body": "Milo, de 16 años, está en una tienda donde se vende la guitarra de su hermano. La vendió él mismo, y no quiere que la dueña lo reconozca. Aquí lo cuenta él.\n\n> Levanté una lámpara, porque la gente que solo está mirando levanta lámparas. Ella me vio hacerlo. Creo que resulté bastante convincente hasta que me di cuenta de que la lámpara no tenía enchufe.\n>\n> —¿Cuánto cuesta la guitarra? —dije—. Es solo curiosidad.\n\n**Lo que ganas.** Una voz. Oímos cómo piensa, y nos cae bien porque no es tan listo como él espera.\n\n**Lo que pierdes.** Todo lo que no ve o no sabe. No podemos saber qué piensa la dueña si ella no lo muestra. Y si describe sus propios ojos marrones, suena raro, porque nadie piensa en sus ojos con una lámpara en la mano.\n\n**Con lo que puedes jugar.** Puede equivocarse, y puede mentirnos. Cuando no podemos creer del todo a quien cuenta, hablamos de un narrador poco fiable. Cuando Milo dice “es solo curiosidad”, ya sabemos que con él conviene tener cuidado.\n\nPrueba la primera persona cuando la manera de contar sea parte de la gracia."
  },
  {
   "heading": "Tercera persona limitada: “él” o “ella”, desde una sola cabeza",
   "body": "Ahora lo cuenta una voz desde fuera, pero se queda justo detrás de Milo. Es la tercera persona limitada, o tercera persona cercana.\n\n> Milo levantó una lámpara. Era lo que hacía la gente cuando solo estaba mirando. La dueña siguió leyendo, o al menos siguió con el periódico en las manos. No tenía enchufe, observó Milo. La lámpara.\n>\n> —¿Cuánto cuesta la guitarra? —dijo—. Es solo curiosidad.\n\nVuelve a leer la segunda frase. En ningún sitio dice “pensó Milo”. La voz se ha limitado a tomar prestada por un momento su manera de pensar. Se llama estilo indirecto libre, y es lo que hace que la tercera persona limitada se sienta casi tan cerca como un “yo”.\n\n**Lo que ganas.** Estás cerca de una persona, y aun así puedes usar palabras que ella no usaría.\n\n**Lo que pierdes.** Los pensamientos de los demás. Lo que Milo no puede saber, nosotros tampoco lo sabemos.\n\n**Pequeños descuidos que buscar.** *Milo se puso rojo* es uno: puede notar que le arde la cara, pero no puede ver el color. *Detrás de él, la dueña sonrió* es otro. Milo le está dando la espalda.\n\nMuchas novelas de hoy usan la tercera persona limitada. Si no sabes cuál elegir, empieza por esta. Perdona mucho."
  },
  {
   "heading": "Tercera persona omnisciente: una voz que lo sabe todo",
   "body": "Esta voz está por encima de la tienda y los ve a los dos. Se llama narrador omnisciente, y omnisciente significa “que lo sabe todo”.\n\n> El chico de la lámpara creía que parecía un cliente. La dueña creía que estaba a punto de robar algo. Los dos eran personas honradas, y en los diez minutos siguientes iban a decirse cuatro mentiras.\n\n**Lo que ganas.** Puedes ir a cualquier parte, contarnos lo que pasará el viernes y hacerlo con gracia. Sabemos más que la gente de la escena, y la vemos caminar directa hacia ello.\n\n**Lo que pierdes.** Un poco de cercanía. Miramos a Milo más de lo que sentimos con él.\n\nEs lo que hace Jane Austen en [*Orgullo y prejuicio*](/s/pride-and-prejudice-6jefuv). Elizabeth está ocupada observando a su hermana y al señor Bingley, y la voz nos dice que “estaba lejos de sospechar que ella misma empezaba a despertar cierto interés a los ojos de su amigo”. Durante mucho tiempo después de eso, sabemos algo que Elizabeth no sabe.\n\nEsta voz necesita un tono propio. Si lo sabe todo y no suena a nadie, puede parecer un informe. Si te gusta hablar con quien te lee, quizá te encante."
  },
  {
   "heading": "Segunda persona: “tú”",
   "body": "En segunda persona, metemos en la tienda a quien lee.\n\n> Levantas una lámpara. No has querido una lámpara en tu vida. Ella te observa por encima del periódico, y te oyes preguntar cuánto cuesta la guitarra, por pura curiosidad.\n\n**Lo que ganas.** Es inmediato y un poco incómodo, como si alguien te contara lo que hiciste en un sueño.\n\n**Lo que pierdes.** Paciencia. Hay quien contesta mientras lee: *no, yo no.* Es más fácil disfrutarlo tres páginas que trescientas.\n\nFunciona bien en un cuento, en un poema o en un capítulo que deba sentirse distinto de los demás. También es la voz habitual de los juegos y de las historias en las que quien lee elige qué pasa después.\n\nA veces “tú” no es quien lee. *Te dejaste el abrigo aquí* es alguien que le habla a una persona que se ha ido. En realidad es primera persona, con un “yo” que se queda en la sombra, y puede tener mucha fuerza."
  },
  {
   "heading": "Cómo elegir un punto de vista",
   "body": "Hazte estas preguntas y mira si las respuestas apuntan en la misma dirección.\n\n- **¿Quién tiene más que perder?** Esa persona suele darnos el mejor asiento.\n- **¿Quién no conoce el secreto?** Si tu historia tiene uno y la voz que cuenta lo conoce, tendrás que explicar por qué no nos lo dice.\n- **¿Quién está presente en las escenas importantes?** Si quien narra se entera de todo por teléfono, busca a otra persona.\n- **¿Qué voz te gustaría escuchar durante un año?**\n\nEn la historia de Milo hay tres posibilidades. Milo es quien más tiene que perder. Su hermano sabe demasiado, porque fue él quien compró la guitarra. La dueña de la tienda solo está en dos escenas, y tiene las mejores bromas.\n\nEso apunta a Milo, en primera persona o en tercera limitada. Pero prueba también con la dueña, aunque sea una página. La historia de un chico con mala conciencia, contada por una mujer que lo ha calado desde el primer minuto, es otra historia, y quizá sea la que nadie más escribiría."
  },
  {
   "heading": "Haz la prueba: escribe dos veces el mismo momento",
   "body": "Este es el mismo minuto desde el lado de la dueña.\n\n> Venía los martes, cuando había poca gente. Siempre levantaba la lámpara. Ella había pensado en ponerle un enchufe, por amabilidad.\n>\n> —¿Cuánto cuesta la guitarra? —dijo él—. Es solo curiosidad.\n>\n> Tres semanas antes, el mismo chico había estado en el mismo sitio y había contado el dinero dos veces. Tampoco entonces parecía contento.\n\nAhora pon las dos juntas.\n\n- **Desde el lado de Milo** tenemos una broma y algo de tensión. ¿Lo reconocerá?\n- **Desde el lado de ella** esa tensión no existe. Sabe quién es desde el principio. Lo que tenemos es algo más suave, y una pregunta nueva: ¿por qué espera a que él lo diga?\n\nCuando tengas dos versiones, mira qué es lo que no puede mostrar cada una. A veces lo que falta es justo lo que hace funcionar la historia. Si quieres que suframos con Milo, no debemos saber que la dueña es amable. Si quieres que nos dé pena, deja que lo veamos a través de ella."
  },
  {
   "heading": "Cambiar de punto de vista sin perder a nadie",
   "body": "Puedes tener más de un narrador. Robert Louis Stevenson deja que Jim cuente [*La isla del tesoro*](/s/treasure-island-tiquoi). Luego Jim echa a correr solo hacia el interior de la isla, y en el barco pasa algo importante. Así que durante tres capítulos toma la palabra el doctor, y cada uno lo dice en el título: “El doctor continúa el relato”. Después vuelve Jim.\n\nStevenson cambió porque tenía un motivo, lo hizo entre capítulos y nos lo dijo enseguida.\n\nLo que confunde es cambiar en plena escena.\n\n> Milo esperaba que ella no lo hubiera reconocido. Claro que lo había reconocido, y le daba pena. Él se preguntó si le habría visto temblar las manos. Ella pensó que parecía tener frío.\n\nEn inglés se llama *head-hopping*, saltar de cabeza en cabeza. Nunca estamos en un sitio el tiempo suficiente para sentir algo. Elige una de las dos para la escena. Si necesitas la otra, empieza una escena o un capítulo nuevo, y pon un nombre y un pensamiento en la primera línea para que sepamos dónde estamos.\n\nLa voz que lo sabe todo sí puede moverse entre las personas, porque es una tercera que mira a las dos. Funciona cuando notamos que alguien nos guía."
  },
  {
   "heading": "Mira quién cuenta qué",
   "body": "Si tu historia tiene dos o más puntos de vista, haz una lista: una línea por capítulo, con el nombre de quien lo cuenta. Verás cosas que no habías planeado.\n\n- Una persona cuenta siete capítulos seguidos, y cuando volvemos a la otra ya nos resulta extraña.\n- Alguien cuenta un solo capítulo y nunca más se sabe de esa persona.\n- El capítulo del gran secreto lo cuenta la única persona que podría revelarlo.\n\nNada de esto está mal. Todo merece una segunda mirada.\n\nEn {{productName}} puedes hacerlo en el Story Atlas, el plan privado que acompaña a cada historia. En el plan de cada capítulo, elige quién tiene el punto de vista. Luego abre Trama y elige “Punto de vista”. Cada personaje tiene su propia fila, con sus capítulos en el orden del libro. Si en una fila hay un solo capítulo, pregúntate qué perdería ese capítulo si lo contara otra persona.\n\nCon un solo narrador no necesitas nada de esto, y uno basta y sobra para la mayoría de las historias."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo pide un momento desde dos lados. Escribe primero el tuyo, si puedes. Aquí, un chico se va del apartamento de su tía.\n\n**Primera persona, el chico**\n\n> Bajé la última caja yo solo. Mi tía estaba en la puerta y me explicaba las normas de estacionamiento. No tengo coche. Le di las gracias, y me dijo que la luz de la escalera se apaga a los dos minutos.\n\n**Tercera persona limitada, la tía**\n\n> Tenía que haber algo más. Ya le había dicho lo del estacionamiento y lo de la luz. Si se le ocurría una cosa más, él tendría que quedarse ahí a escucharla. “La puerta se atasca”, dijo ella, “en invierno”. Él lo sabía. Había vivido allí seis años.\n\n**¿Qué no puede mostrar la primera?** Que ella intenta retenerlo. Al chico solo le parece que está rara.\n\n**¿Qué no puede mostrar la segunda?** Si él se ha dado cuenta.\n\nSi la historia trata de un chico que descubre más tarde cuánto lo querían, la primera es mejor, porque tiene que poder pasarlo por alto. Si trata de dejar marchar a alguien, es de la tía."
  }
 ],
 "example": {
  "title": "Orgullo y prejuicio",
  "author": "Jane Austen",
  "text": "Lee los capítulos del uno al seis. Fíjate en cuándo la voz que narra te dice algo que nadie en la sala sabe, y cuándo estás mirando con los ojos de Elizabeth. El paso es tan suave que quizá tengas que volver atrás para encontrarlo. Pregúntate qué habrías creído del señor Darcy si ella hubiera contado toda la historia.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Un momento, dos lados",
  "text": "Elige un momento pequeño con dos personas: una despedida, un regalo que no acierta del todo, la cuenta en una cafetería.\n\nEscríbelo dos veces, unas 80 palabras cada vez. Primero deja que una de las dos lo cuente con “yo”. Luego escríbelo en tercera persona limitada desde la otra.\n\nDebajo de cada versión, anota una cosa que esa versión no puede mostrar. Decide cuál de las dos debe quedar escondida en tu historia, y ya tienes tu punto de vista.\n\nSi quieres seguir, empieza una historia en {{productName}} con la versión que has elegido.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Punto de vista: ¿primera, segunda o tercera persona?",
  "description": "¿Primera, segunda o tercera persona? Una escena contada de cuatro maneras para elegir tu punto de vista y cambiarlo sin perder a nadie.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Il punto di vista: come scegliere chi racconta la storia
select pg_temp.publish_guide_translation('point-of-view', 'it', $json${
 "title": "Il punto di vista: come scegliere chi racconta la storia",
 "summary": "Una breve scena raccontata con “io”, con “tu”, da vicino a un personaggio e da una voce che sa tutto.",
 "subtitle": "La stessa scena raccontata in quattro modi, che cosa può e non può fare ogni punto di vista, e come cambiarlo senza perdere nessuno.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "Il punto di vista dice con gli occhi di chi vediamo la storia. In prima persona la racconta un personaggio: *Aprii la porta.* In seconda persona il personaggio è chi legge: *apri la porta*. In terza persona la racconta una voce da fuori: *lei aprì la porta*. Questa voce può restare vicina a una sola persona o sapere tutto di tutti.\n\nLa scelta decide che cosa possiamo sapere leggendo, che cosa puoi nascondere e quanto siamo vicini. Lo stesso litigio in una cucina diventa due storie diverse, a seconda del lato del tavolo in cui ci sediamo.\n\nIl modo più veloce per scegliere è scrivere una breve scena più di una volta. Eccone una, raccontata in quattro modi.",
 "steps": [
  {
   "heading": "Prima persona: “io”",
   "body": "Milo, 16 anni, è in un negozio dove è in vendita la chitarra di suo fratello. L’ha venduta lui, e non vuole che la proprietaria lo riconosca. Qui racconta lui.\n\n> Presi in mano una lampada, perché la gente che dà solo un’occhiata prende in mano le lampade. Lei mi guardò mentre lo facevo. Credo di essere stato abbastanza convincente, finché non mi accorsi che la lampada non aveva la spina.\n>\n> “Quanto costa la chitarra?”, dissi. “È solo per curiosità”.\n\n**Che cosa ottieni.** Una voce. Sentiamo come pensa, e ci è simpatico perché non è furbo quanto spera.\n\n**A che cosa rinunci.** A tutto quello che non vede o non sa. Non possiamo sapere che cosa pensa la proprietaria, a meno che non lo mostri lei. E se lui descrive i propri occhi castani, suona strano, perché nessuno pensa ai suoi occhi con una lampada in mano.\n\n**Con che cosa puoi giocare.** Può sbagliarsi, e può mentirci. Quando non riusciamo a credere del tutto a chi racconta, si parla di narratore inaffidabile. Quando Milo dice “è solo per curiosità”, sappiamo già che con lui bisogna stare un po’ attenti.\n\nProva la prima persona quando il modo in cui qualcuno racconta è metà del divertimento."
  },
  {
   "heading": "Terza persona limitata: “lui” o “lei”, da una sola testa",
   "body": "Adesso racconta una voce da fuori, ma resta proprio alle spalle di Milo. È la terza persona limitata, che molti chiamano anche terza persona ravvicinata.\n\n> Milo prese in mano una lampada. Era quello che faceva la gente quando dava solo un’occhiata. La proprietaria continuò a leggere, o almeno continuò a reggere il giornale. Non aveva la spina, notò lui. La lampada.\n>\n> “Quanto costa la chitarra?”, disse. “È solo per curiosità”.\n\nRileggi la seconda frase. Da nessuna parte c’è scritto “pensò Milo”. La voce ha semplicemente preso in prestito per un momento il suo modo di pensare. Si chiama discorso indiretto libero, ed è quello che fa sembrare la terza persona limitata vicina quasi quanto un “io”.\n\n**Che cosa ottieni.** Sei vicino a una persona, e puoi comunque usare parole che lei non userebbe.\n\n**A che cosa rinunci.** Ai pensieri degli altri. Quello che Milo non può sapere, non lo sappiamo neanche noi.\n\n**Piccole sviste da cercare.** *Milo diventò rosso* è una: può sentire la faccia che scotta, ma non può vedere il colore. *Alle sue spalle, la proprietaria sorrise* è un’altra. Milo le dà la schiena.\n\nMolti romanzi di oggi usano la terza persona limitata. Se non sai che cosa scegliere, comincia da qui. Perdona parecchio."
  },
  {
   "heading": "Terza persona onnisciente: una voce che sa tutto",
   "body": "Questa voce sta sopra il negozio e vede tutti e due. Si chiama narratore onnisciente, e onnisciente vuol dire “che sa tutto”.\n\n> Il ragazzo con la lampada credeva di sembrare un cliente. La proprietaria credeva che stesse per rubare qualcosa. Erano due persone oneste, e nei dieci minuti successivi si sarebbero dette quattro bugie.\n\n**Che cosa ottieni.** Puoi andare dappertutto, dirci che cosa succederà venerdì e scherzarci sopra. Sappiamo più delle persone nella scena, e le guardiamo andarci incontro.\n\n**A che cosa rinunci.** A un po’ di vicinanza. Guardiamo Milo più di quanto sentiamo con lui.\n\nÈ quello che fa Jane Austen in [*Orgoglio e pregiudizio*](/s/pride-and-prejudice-6jefuv). Elizabeth è occupata a osservare sua sorella e il signor Bingley, e la voce ci dice che “era ben lontana dal sospettare che lei stessa stava diventando oggetto di un certo interesse agli occhi dell’amico di lui”. Per molto tempo, dopo quel momento, sappiamo una cosa che Elizabeth non sa.\n\nA questa voce serve un tono tutto suo. Se sa tutto ma dietro non si sente nessuno, può sembrare un verbale. Se ti piace parlare con chi ti legge, forse la adorerai."
  },
  {
   "heading": "Seconda persona: “tu”",
   "body": "In seconda persona, nel negozio ci mettiamo chi legge.\n\n> Prendi in mano una lampada. Non hai mai voluto una lampada in vita tua. Lei ti osserva da sopra il giornale, e senti la tua voce chiedere quanto costa la chitarra, solo per curiosità.\n\n**Che cosa ottieni.** È immediata e mette un po’ a disagio, come se qualcuno ti raccontasse che cosa hai fatto in un sogno.\n\n**A che cosa rinunci.** Alla pazienza. C’è chi risponde mentre legge: *no, io no.* È più facile godersela per tre pagine che per trecento.\n\nVa bene per un racconto, una poesia o un capitolo che deve sembrare diverso dagli altri. È anche la voce normale dei giochi e delle storie in cui chi legge sceglie che cosa succede dopo.\n\nA volte “tu” non è affatto chi legge. *Hai lasciato qui il cappotto* è qualcuno che parla a una persona che se n’è andata. In realtà è una prima persona, con un “io” che sta nell’ombra, e può essere fortissima."
  },
  {
   "heading": "Come scegliere un punto di vista",
   "body": "Fatti queste domande, e guarda se le risposte vanno nella stessa direzione.\n\n- **Chi ha più da perdere?** Di solito è la persona che ci dà il posto migliore.\n- **Chi non conosce il segreto?** Se la tua storia ne ha uno e la voce che racconta lo conosce, dovrai spiegare perché non ce lo dice.\n- **Chi è presente nelle scene importanti?** Se chi racconta viene a sapere tutto per telefono, cerca qualcun altro.\n- **Quale voce ti piacerebbe ascoltare per un anno?**\n\nPer la storia di Milo ci sono tre possibilità. Milo è quello che ha più da perdere. Suo fratello sa troppo, perché è stato lui a comprare la chitarra. La proprietaria del negozio c’è solo in due scene, e ha le battute migliori.\n\nTutto questo fa pensare a Milo, in prima persona o in terza limitata. Ma prova anche la proprietaria, almeno per una pagina. La storia di un ragazzo con la coscienza sporca, raccontata da una donna che ha capito tutto dal primo minuto, è un’altra storia, e forse è quella che nessun altro scriverebbe."
  },
  {
   "heading": "Fai la prova: scrivi due volte lo stesso momento",
   "body": "Ecco lo stesso minuto dalla parte della proprietaria.\n\n> Veniva di martedì, quando c’era poca gente. Prendeva sempre in mano la lampada. Lei aveva pensato di metterci una spina, per gentilezza.\n>\n> “Quanto costa la chitarra?”, disse lui. “È solo per curiosità”.\n>\n> Tre settimane prima lo stesso ragazzo era stato in quello stesso punto e aveva contato i soldi due volte. Nemmeno allora era sembrato felice.\n\nAdesso mettile una accanto all’altra.\n\n- **Dalla parte di Milo** abbiamo una battuta e un po’ di tensione. Lei lo riconoscerà?\n- **Dalla parte di lei** quella tensione non c’è per niente. Sa chi è fin dall’inizio. Abbiamo invece qualcosa di più dolce, e una domanda nuova: perché aspetta che sia lui a dirlo?\n\nQuando hai due versioni, guarda che cosa non può mostrare ognuna. A volte è proprio quello che manca a far funzionare la storia. Se vuoi che stiamo in ansia con Milo, non dobbiamo sapere che la proprietaria è gentile. Se vuoi che ci faccia pena, faccelo vedere attraverso di lei."
  },
  {
   "heading": "Cambiare punto di vista senza perdere nessuno",
   "body": "Puoi avere più di un narratore. Robert Louis Stevenson fa raccontare [*L’isola del tesoro*](/s/treasure-island-tiquoi) a Jim. Poi Jim corre da solo verso l’interno dell’isola, e sulla nave succede qualcosa di importante. Così per tre capitoli prende la parola il dottore, e ognuno lo dice già nel titolo: “Il dottore continua il racconto”. Poi torna Jim.\n\nStevenson ha cambiato perché aveva un motivo, l’ha fatto tra un capitolo e l’altro e ce l’ha detto subito.\n\nQuello che confonde è cambiare nel bel mezzo di una scena.\n\n> Milo sperava che lei non l’avesse riconosciuto. L’aveva riconosciuto eccome, e le faceva pena. Lui si chiese se lei gli avesse visto tremare le mani. Lei pensò che sembrava infreddolito.\n\nIn inglese si chiama *head-hopping*, saltare di testa in testa. Non restiamo mai abbastanza a lungo in un posto per sentire qualcosa. Scegli una delle due per la scena. Se ti serve l’altra, comincia una scena o un capitolo nuovo, e metti un nome e un pensiero nella prima riga, così sappiamo dove siamo.\n\nLa voce che sa tutto, invece, può muoversi tra le persone, perché è una terza che le guarda entrambe. Funziona quando sentiamo che qualcuno ci guida."
  },
  {
   "heading": "Guarda chi racconta che cosa",
   "body": "Se la tua storia ha due o più punti di vista, fai un elenco: una riga per ogni capitolo, con il nome di chi racconta. Vedrai cose che non avevi previsto.\n\n- Una persona racconta sette capitoli di fila, e quando ritroviamo l’altra ci sembra un’estranea.\n- Qualcuno racconta un solo capitolo, e poi non lo sentiamo mai più.\n- Il capitolo del grande segreto lo racconta l’unica persona che potrebbe svelarlo.\n\nNiente di tutto questo è sbagliato. Tutto merita una seconda occhiata.\n\nSu {{productName}} puoi farlo nello Story Atlas, il piano privato che accompagna ogni storia. Nel piano di ogni capitolo scegli chi ha il punto di vista. Poi apri Filo narrativo e scegli “Punto di vista”. Ogni personaggio ha la sua fila, con i suoi capitoli nell’ordine del libro. Se in una fila c’è un solo capitolo, chiediti che cosa perderebbe quel capitolo se lo raccontasse qualcun altro.\n\nCon un solo narratore non ti serve niente di tutto questo, e uno solo basta e avanza per la maggior parte delle storie."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto chiede un momento visto da due parti. Scrivi prima il tuo, se puoi. Qui un ragazzo lascia l’appartamento di sua zia.\n\n**Prima persona, il ragazzo**\n\n> Portai giù l’ultimo scatolone da solo. Mia zia stava sulla porta e mi spiegava le regole del parcheggio. Io non ho la macchina. Dissi grazie, e lei disse che la luce delle scale si spegne dopo due minuti.\n\n**Terza persona limitata, la zia**\n\n> Doveva pur esserci qualcos’altro. Del parcheggio e della luce gli aveva già detto. Se le fosse venuta in mente ancora una cosa, lui sarebbe dovuto restare lì ad ascoltarla. “La porta si blocca”, disse, “d’inverno”. Lui lo sapeva. Aveva vissuto lì per sei anni.\n\n**Che cosa non può mostrare la prima?** Che lei sta cercando di trattenerlo. Il ragazzo la trova soltanto strana.\n\n**Che cosa non può mostrare la seconda?** Se lui se n’è accorto.\n\nSe la storia parla di un ragazzo che scopre più tardi quanto era amato, è meglio la prima, perché lui deve poterselo lasciar sfuggire. Se parla di lasciar andare qualcuno, è della zia."
  }
 ],
 "example": {
  "title": "Orgoglio e pregiudizio",
  "author": "Jane Austen",
  "text": "Leggi i capitoli da uno a sei. Fai caso a quando la voce che racconta ti dice qualcosa che nessuno nella stanza sa, e a quando stai guardando con gli occhi di Elizabeth. Il passaggio è così morbido che forse dovrai tornare indietro per trovarlo. Chiediti che cosa avresti pensato del signor Darcy se avesse raccontato tutto lei.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Un momento, due parti",
  "text": "Scegli un piccolo momento con due persone: un addio, un regalo non proprio azzeccato, il conto in un bar.\n\nScrivilo due volte, circa 80 parole ogni volta. Prima fallo raccontare a una delle due con “io”. Poi scrivilo in terza persona limitata dalla parte dell’altra.\n\nSotto ogni versione scrivi una cosa che quella versione non può mostrare. Decidi quale delle due deve restare nascosta nella tua storia, e hai il tuo punto di vista.\n\nSe vuoi continuare, comincia una storia su {{productName}} con la versione che hai scelto.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Punto di vista: prima, seconda o terza persona?",
  "description": "Prima, seconda o terza persona? Una scena raccontata in quattro modi, per scegliere il punto di vista e cambiarlo senza perdere nessuno.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Ponto de vista: como escolher quem conta a história
select pg_temp.publish_guide_translation('point-of-view', 'pt', $json${
 "title": "Ponto de vista: como escolher quem conta a história",
 "summary": "Uma cena curta contada com “eu”, com “você”, bem perto de um personagem e por uma voz que sabe tudo.",
 "subtitle": "A mesma cena contada de quatro jeitos, o que cada ponto de vista pode e não pode fazer, e como mudar sem perder ninguém.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 3,
 "minutes": 13,
 "intro": "O ponto de vista diz com os olhos de quem vemos a história. Na primeira pessoa, quem conta é um personagem: *Eu abri a porta.* Na segunda pessoa, quem lê é o personagem: *você abre a porta*. Na terceira pessoa, quem conta é uma voz de fora: *ela abriu a porta*. Essa voz pode ficar perto de uma pessoa só ou saber tudo sobre todo mundo.\n\nA escolha decide o que podemos saber ao ler, o que você pode esconder e a que distância estamos. A mesma briga numa cozinha vira duas histórias diferentes, dependendo do lado da mesa em que nos sentamos.\n\nO jeito mais rápido de escolher é escrever uma cena curta mais de uma vez. Aqui está uma, contada de quatro jeitos.",
 "steps": [
  {
   "heading": "Primeira pessoa: “eu”",
   "body": "Milo, de 16 anos, está numa loja onde o violão do irmão está à venda. Foi ele mesmo quem vendeu, e ele não quer que a dona o reconheça. Aqui é ele quem conta.\n\n> Peguei um abajur, porque quem está só olhando pega em abajures. Ela me viu fazer isso. Acho que fui bem convincente, até perceber que o abajur não tinha fio.\n>\n> — Quanto custa o violão? — eu disse. — É só curiosidade.\n\n**O que você ganha.** Uma voz. Ouvimos como ele pensa, e gostamos dele porque não é tão esperto quanto espera ser.\n\n**O que você perde.** Tudo o que ele não vê ou não sabe. Não temos como saber o que a dona pensa, a não ser que ela mostre. E se ele descrever os próprios olhos castanhos, vai soar estranho, porque ninguém pensa nos próprios olhos com um abajur na mão.\n\n**Com o que você pode brincar.** Ele pode se enganar, e pode mentir para nós. Quando não dá para acreditar totalmente em quem conta, falamos em narrador não confiável. Quando Milo diz “é só curiosidade”, já sabemos que é bom ter um pouco de cuidado com ele.\n\nTente a primeira pessoa quando o jeito de contar for metade da graça."
  },
  {
   "heading": "Terceira pessoa limitada: “ele” ou “ela”, de dentro de uma cabeça só",
   "body": "Agora quem conta é uma voz de fora, mas ela fica logo atrás de Milo. É a terceira pessoa limitada, que muita gente chama também de terceira pessoa próxima.\n\n> Milo pegou um abajur. Era o que as pessoas faziam quando estavam só olhando. A dona continuou lendo, ou pelo menos continuou segurando o jornal. Não tinha fio, ele reparou. O abajur.\n>\n> — Quanto custa o violão? — ele disse. — É só curiosidade.\n\nLeia a segunda frase de novo. Em nenhum lugar está escrito “pensou Milo”. A voz só pegou emprestado, por um momento, o jeito de pensar dele. Isso se chama discurso indireto livre, e é o que faz a terceira pessoa limitada parecer quase tão próxima quanto um “eu”.\n\n**O que você ganha.** Você está perto de uma pessoa, e ainda pode usar palavras que ela não usaria.\n\n**O que você perde.** Os pensamentos dos outros. O que Milo não pode saber, nós também não sabemos.\n\n**Pequenos deslizes para procurar.** *Milo ficou vermelho* é um: ele pode sentir o rosto esquentar, mas não pode ver a cor. *Atrás dele, a dona sorriu* é outro. Ele está de costas para ela.\n\nMuitos romances de hoje usam a terceira pessoa limitada. Se você não sabe o que escolher, comece por aqui. Ela perdoa muita coisa."
  },
  {
   "heading": "Terceira pessoa onisciente: uma voz que sabe tudo",
   "body": "Esta voz fica acima da loja e vê os dois. Ela se chama narrador onisciente, e onisciente quer dizer “que sabe tudo”.\n\n> O garoto do abajur achava que parecia um cliente. A dona achava que ele estava prestes a roubar alguma coisa. Eram duas pessoas honestas, e nos dez minutos seguintes iam contar quatro mentiras uma à outra.\n\n**O que você ganha.** Você pode ir a qualquer lugar, contar o que vai acontecer na sexta-feira e fazer graça com isso. Sabemos mais do que as pessoas da cena, e as vemos andar direto para o que vem.\n\n**O que você perde.** Um pouco da proximidade. Olhamos para Milo mais do que sentimos com ele.\n\nÉ o que Jane Austen faz em [*Orgulho e Preconceito*](/s/pride-and-prejudice-6jefuv). Elizabeth está ocupada observando a irmã e o sr. Bingley, e a voz nos conta que ela “estava longe de suspeitar que ela mesma começava a despertar certo interesse aos olhos do amigo dele”. Por muito tempo depois disso, sabemos uma coisa que Elizabeth não sabe.\n\nEssa voz precisa de um tom só dela. Se sabe tudo, mas não se ouve ninguém por trás dela, pode parecer um relatório. Se você gosta de conversar com quem lê, talvez adore."
  },
  {
   "heading": "Segunda pessoa: “você”",
   "body": "Na segunda pessoa, quem lê é que vai parar dentro da loja.\n\n> Você pega um abajur. Nunca na vida você quis um abajur. Ela observa você por cima do jornal, e você se ouve perguntar quanto custa o violão, só por curiosidade.\n\n**O que você ganha.** É imediato e um pouco incômodo, como se alguém contasse o que você fez num sonho.\n\n**O que você perde.** Paciência. Há quem responda enquanto lê: *não, eu não.* É mais fácil gostar disso por três páginas do que por trezentas.\n\nFunciona bem num conto, num poema ou num capítulo que deve parecer diferente dos outros. É também a voz normal dos jogos e das histórias em que quem lê escolhe o que acontece depois.\n\nÀs vezes “você” não é quem lê. *Você esqueceu o casaco aqui* é alguém falando com uma pessoa que foi embora. No fundo é primeira pessoa, com um “eu” que fica na sombra, e pode ser muito forte."
  },
  {
   "heading": "Como escolher um ponto de vista",
   "body": "Faça estas perguntas e veja se as respostas apontam para o mesmo lado.\n\n- **Quem tem mais a perder?** Essa pessoa costuma nos dar o melhor lugar.\n- **Quem não sabe do segredo?** Se a sua história tem um, e a voz que conta sabe dele, você vai ter de explicar por que ela não nos diz.\n- **Quem está presente nas cenas importantes?** Se quem narra fica sabendo de tudo por telefone, procure outra pessoa.\n- **Que voz você gostaria de ouvir durante um ano?**\n\nNa história de Milo, há três possibilidades. Milo é quem tem mais a perder. O irmão sabe demais, porque foi ele quem comprou o violão. A dona da loja só está em duas cenas, e tem as melhores piadas.\n\nIsso aponta para Milo, na primeira pessoa ou na terceira limitada. Mas experimente a dona também, nem que seja por uma página. A história de um garoto com a consciência pesada, contada por uma mulher que percebeu tudo desde o primeiro minuto, é outra história, e talvez seja a que ninguém mais escreveria."
  },
  {
   "heading": "Faça o teste: escreva o mesmo momento duas vezes",
   "body": "Aqui está o mesmo minuto do lado da dona.\n\n> Ele vinha às terças, quando o movimento era fraco. Sempre pegava o abajur. Ela tinha pensado em pôr um fio nele, por gentileza.\n>\n> — Quanto custa o violão? — ele disse. — É só curiosidade.\n>\n> Três semanas antes, o mesmo garoto tinha parado no mesmo lugar e contado o dinheiro duas vezes. Também não parecia feliz naquele dia.\n\nAgora ponha as duas lado a lado.\n\n- **Do lado de Milo,** temos uma piada e um pouco de tensão. Será que ela vai reconhecê-lo?\n- **Do lado dela,** essa tensão não existe. Ela sabe quem ele é desde o começo. O que temos é algo mais suave, e uma pergunta nova: por que ela espera que ele conte?\n\nQuando tiver duas versões, veja o que cada uma não consegue mostrar. Às vezes é justamente o que falta que faz a história funcionar. Se você quer que a gente fique aflito com Milo, não podemos saber que a dona é gentil. Se quer que a gente tenha pena dele, deixe que o vejamos pelos olhos dela."
  },
  {
   "heading": "Mudar de ponto de vista sem perder ninguém",
   "body": "Você pode ter mais de um narrador. Robert Louis Stevenson deixa Jim contar [*A ilha do tesouro*](/s/treasure-island-tiquoi). Depois Jim corre sozinho para o interior da ilha, e uma coisa importante acontece no navio. Então, por três capítulos, quem assume é o doutor, e cada um deles avisa já no título: “O doutor continua a narrativa”. Depois Jim volta.\n\nStevenson mudou porque tinha um motivo, fez isso entre um capítulo e outro e nos avisou logo.\n\nO que confunde é mudar no meio de uma cena.\n\n> Milo esperava que ela não o tivesse reconhecido. Claro que tinha, e sentia pena dele. Ele se perguntou se ela tinha visto as mãos dele tremerem. Ela achou que ele parecia estar com frio.\n\nEm inglês isso se chama *head-hopping*, pular de cabeça em cabeça. Nunca ficamos num lugar tempo bastante para sentir alguma coisa. Escolha um dos dois para a cena. Se precisar do outro, comece uma cena ou um capítulo novo, e ponha um nome e um pensamento na primeira linha para sabermos onde estamos.\n\nJá a voz que sabe tudo pode circular entre as pessoas, porque é uma terceira que olha para as duas. Funciona quando sentimos que alguém está nos guiando."
  },
  {
   "heading": "Veja quem conta o quê",
   "body": "Se a sua história tem dois ou mais pontos de vista, faça uma lista: uma linha para cada capítulo, com o nome de quem conta. Você vai ver coisas que não tinha planejado.\n\n- Uma pessoa conta sete capítulos seguidos, e quando reencontramos a outra ela já parece uma estranha.\n- Alguém conta um único capítulo e nunca mais aparece.\n- O capítulo do grande segredo é contado pela única pessoa que poderia revelá-lo.\n\nNada disso está errado. Tudo merece uma segunda olhada.\n\nNo {{productName}} você pode fazer isso no Story Atlas, o plano privado que acompanha cada história. No plano de cada capítulo, escolha quem tem o ponto de vista. Depois abra Enredo e escolha “Ponto de vista”. Cada personagem ganha a sua faixa, com os seus capítulos na ordem do livro. Se uma faixa tiver um capítulo só, pergunte o que esse capítulo perderia se outra pessoa o contasse.\n\nCom um narrador só, você não precisa de nada disso, e um é mais do que suficiente para a maioria das histórias."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede um momento visto de dois lados. Escreva primeiro o seu, se puder. Aqui, um garoto está se mudando do apartamento da tia.\n\n**Primeira pessoa, o garoto**\n\n> Desci sozinho com a última caixa. Minha tia ficou na porta me explicando as regras do estacionamento. Eu não tenho carro. Agradeci, e ela disse que a luz da escada apaga depois de dois minutos.\n\n**Terceira pessoa limitada, a tia**\n\n> Tinha de haver mais alguma coisa. Do estacionamento e da luz ela já tinha falado. Se ela se lembrasse de mais uma coisa, ele teria de ficar ali parado e ouvir. “A porta emperra”, disse ela, “no inverno.” Ele sabia. Tinha morado ali seis anos.\n\n**O que a primeira não consegue mostrar?** Que ela está tentando segurá-lo ali. O garoto só acha que ela está esquisita.\n\n**O que a segunda não consegue mostrar?** Se ele percebeu.\n\nSe a história é sobre um garoto que descobre mais tarde o quanto era amado, a primeira é melhor, porque ele precisa poder não perceber. Se é sobre deixar alguém ir embora, ela é da tia."
  }
 ],
 "example": {
  "title": "Orgulho e Preconceito",
  "author": "Jane Austen",
  "text": "Leia os capítulos de um a seis. Repare em quando a voz que narra diz uma coisa que ninguém na sala sabe, e em quando você está olhando pelos olhos de Elizabeth. A passagem é tão suave que talvez você precise voltar para achá-la. Pergunte o que você teria pensado do sr. Darcy se ela tivesse contado a história toda.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Um momento, dois lados",
  "text": "Escolha um momento pequeno com duas pessoas: uma despedida, um presente que não acertou em cheio, a conta num café.\n\nEscreva duas vezes, umas 80 palavras de cada vez. Primeiro deixe uma delas contar com “eu”. Depois escreva na terceira pessoa limitada, do lado da outra.\n\nEmbaixo de cada versão, anote uma coisa que ela não consegue mostrar. Decida qual das duas a sua história deve manter escondida, e você tem o seu ponto de vista.\n\nSe quiser continuar, comece uma história no {{productName}} com a versão que você escolheu.",
  "minutes": 15
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "writing-dialogue"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ponto de vista: primeira, segunda ou terceira pessoa?",
  "description": "Primeira, segunda ou terceira pessoa? Uma cena contada de quatro jeitos para você escolher o ponto de vista e mudar sem perder ninguém.",
  "hidden": false
 }
}$json$::jsonb);

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.publish_guide_translation(text, text, jsonb);
