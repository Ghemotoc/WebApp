/*
 * Migration: writing guides in the site's other languages (S1-E18-17; Robert, 23 Dec 2026,
 * 06:58 UTC: "Ideally, the guides should also be translated", and 24 Dec 2026, 13:03 UTC).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4). Adding the texts here puts them
 * on every database at once, and staff can still edit, unpublish or restore them.
 * What it does: publishes each translated guide from the day of the release. A guide has one row for
 * each language, so no table changes. A language without a guide keeps showing the English one.
 * The guides in this file: beating-writers-block, finding-a-story-idea and endings-that-land, in nine
 * languages. The English subtitle of the first one says "Five kinds of stuck", because the guide
 * lists five; that text waits for its own day, and the correction waits with it.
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
  jsonb_set(newest.content, '{subtitle}', to_jsonb(replace(newest.content ->> 'subtitle',
    'Four kinds of stuck', 'Five kinds of stuck'))),
  'published', greatest(newest.show_from, public.romania_today()), clock_timestamp()
from (
  select versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = 'beating-writers-block'
    and versions.language_code = 'en' and versions.market_code is null
    and versions.status = 'published'
  order by versions.show_from desc, versions.published_at desc
  limit 1
) as newest
where newest.user_id is null and not newest.is_removal
  and newest.content ->> 'subtitle' like 'Four kinds of stuck%';

/* ---------- The translated guides ---------- */

-- ro: Blocajul scriitorului: cum treci peste el
select pg_temp.publish_guide_translation('beating-writers-block', 'ro', $json${
 "title": "Blocajul scriitorului: cum treci peste el",
 "summary": "Află ce fel de blocaj ai, apoi fă cel mai mic pas care i se potrivește.",
 "subtitle": "Cinci feluri de blocaj, cum a scăpat Mary Shelley de al ei, o scenă repornită pas cu pas și un drum înapoi care ține zece minute.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Blocajul scriitorului e atunci când vrei să scrii și nu poți, deși ai timp. De obicei are o cauză pe care o poți găsi: nu știi ce urmează, pasul următor e prea mare, judeci fiecare propoziție pe măsură ce apare sau te-a ajuns oboseala.\n\nLeacul pentru una dintre ele o poate înrăutăți pe alta. „Scrie mai departe și gata” e un sfat bun pentru cine judecă prea devreme și un sfat prost pentru cine are nevoie de somn. Așa că mai întâi trebuie să afli care e a ta.\n\nLi se întâmplă și oamenilor care au scris treizeci de cărți. Nu spune nimic despre talentul tău.",
 "steps": [
  {
   "heading": "De unde vine blocajul? Găsește-l pe al tău",
   "body": "Deschide pagina la care te-ai oprit și termină cu voce tare propoziția asta: *Nu pot să merg mai departe pentru că...* Spune primul lucru care îți vine. Apoi caută-l aici.\n\n- **„Nu știu ce face ea mai departe.”** Îți lipsește o informație. Mergi la *Pune-i poveștii o întrebare*.\n- **„E atât de mult de făcut.”** Pasul e prea mare. Mergi la *Fă pasul următor cât mai mic*.\n- **„E prost.”** Scrii și judeci în același timp. Mergi la *Scrie dinadins o variantă proastă*.\n- **„Am scris-o de patru ori și tot nu merge.”** Poate că problema e mai în urmă. Mergi la *Întoarce-te până unde s-a stricat*.\n- **„Pur și simplu nu pot.”** Poate că nu mai ai de unde. Mergi la *Când ai obosit*.\n\nSe poate să ai două deodată. Începe cu cea care seamănă cel mai mult cu tine și lasă-le pe celelalte pe mâine.\n\nDacă nu se potrivește niciuna, scrie cum ai termina tu propoziția. O problemă care are un nume e deja mai mică decât o pagină albă."
  },
  {
   "heading": "Cum a scăpat Mary Shelley de blocaj",
   "body": "În vara lui 1816, Mary Shelley avea 18 ani și stătea lângă un lac din Elveția. Ploua de zile întregi și cineva a propus ca fiecare să scrie o poveste cu fantome. Ceilalți s-au apucat. Ei nu-i venea nimic. Peste ani a povestit asta în introducerea la [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Te-ai gândit la o poveste?* mă întrebau în fiecare dimineață, și în fiecare dimineață trebuia să răspund, rușinată, că nu.\n\nApoi a ascultat o discuție lungă despre știință și despre cum ar putea fi creată viața. În noaptea aceea, pe jumătate adormită, a văzut un student îngenuncheat lângă ființa pe care o alcătuise și s-a îngrozit. Dimineața avea ideea.\n\n> Ce m-a îngrozit pe mine îi va îngrozi și pe alții; n-am decât să descriu arătarea care mi-a bântuit perna la miezul nopții.\n\nDouă lucruri de aici ne folosesc și nouă.\n\n- **Nu era goală pe dinăuntru, aștepta altceva decât trebuia.** Încercase să inventeze *o poveste*. I-au venit o imagine și un sentiment puternic. A fost destul ca să înceapă.\n- **N-a început cu începutul.** Cuvintele scrise în ziua aceea au fost „Era o noapte mohorâtă de noiembrie”. În romanul terminat apar abia după mai multe capitole, când creatura deschide ochii. A scris partea pe care o vedea și a făcut după aceea drumul până la ea."
  },
  {
   "heading": "Pune-i poveștii o întrebare",
   "body": "Când nu știi ce urmează, rareori ajută să te forțezi, pentru că răspunsul nu e în propoziție. E în ceva ce n-ai hotărât încă. Așa că oprește-te din scris și ia-i scenei un interviu.\n\nAici, Vlad e în fața unui magazin unde se vinde chitara fratelui său. El a vândut-o, iar fratele lui nu știe. Cine scrie s-a blocat de o săptămână la rândul ăsta.\n\n> Vlad a intrat.\n\nÎncearcă aceste patru întrebări.\n\n- **Ce vrea celălalt om?** Proprietara vrea s-o vândă azi, pentru că trebuie să plătească chiria.\n- **La ce se așteaptă Vlad și ce se întâmplă de fapt?** Se așteaptă să nu fie recunoscut. Ea îl știe imediat.\n- **Ce speră el să nu-l întrebe nimeni?** De ce a vândut-o.\n- **Dacă ar spune cineva nu?** Ea nu i-o păstrează, nici măcar până mâine.\n\nAcum există o scenă și a venit de la proprietară, la care nici nu ne gândiserăm.\n\n> – A, tu ești, a zis proprietara. De data asta ai adus și husa?\n\nPiesa lipsă e adesea la omul de care ai uitat. Dacă îți întrebi personajul principal și nu primești răspuns, întreabă pe altcineva din încăpere."
  },
  {
   "heading": "Fă pasul următor cât mai mic",
   "body": "„Termină capitolul șase” nu e un lucru pe care să-l poți face în seara asta. „Du-l pe Vlad de la ușă până la tejghea” este.\n\nIa lucrul cel mare și taie din el până ajungi la o bucată care te face să te gândești: ei, *asta* aș putea.\n\n- Termină capitolul șase.\n- Scrie scena din magazin.\n- Scrie ce spune proprietara când îl vede.\n- Scrie prima ei replică.\n\nScrie-o pe ultima. Ai voie să te oprești acolo. De cele mai multe ori n-o să te oprești, pentru că al doilea rând e mult mai ușor decât primul.\n\nPe {{productName}}, fiecare capitol are alături un plan pe care îl vezi doar tu. La „Scene”, alege „Adaugă scena” și dă-i un nume scenei următoare. „Proprietara îl știe” ajunge. Mai adaugă două dacă le vezi și nu merge mai departe decât vezi. Apoi pornește „Mod concentrare”, care dă la o parte restul paginii, și scrie-o doar pe prima. Un bilețel lipit pe marginea laptopului are același efect, la fel și o ușă închisă.\n\nMai ajută și să te oprești cât timp încă știi ce urmează, chiar și în mijlocul unei propoziții. Mâine începi prin a o termina."
  },
  {
   "heading": "Scrie dinadins o variantă proastă",
   "body": "Scrisul și judecatul cer stări diferite. Dacă le faci pe amândouă deodată, câștigă judecătorul, pentru că e mereu mai ușor să vezi ce e în neregulă cu o propoziție decât s-o faci pe următoarea. Judecătorului ăstuia i se spune criticul interior.\n\nAșa că dă-i liber în seara asta. Scrie varianta pe care n-ai arăta-o nimănui și pune paranteze acolo unde nu știi ceva.\n\n> Vlad intră. În magazin miroase a [ceva vechi]. Proprietara zice [ceva răutăcios, dar amuzant]. El se face că se uită la [alt lucru], nu știe să se prefacă. Ea zice un preț și e [mult prea mult]. AICI AR TREBUI SĂ PLECE, DAR NU PLEACĂ, de ce??\n\nNu e bine scris, dar e o scenă întreagă. Are un început, o glumă, un preț și o problemă, iar întrebarea cu majuscule e cel mai bun lucru din ea. A doua zi ar putea ajunge așa.\n\n> În magazin mirosea a lumânări și a câine ud.\n>\n> – Iar tu, a zis proprietara. Azi cumperi sau doar aburești geamul?\n>\n> Vlad a luat o lampă și a cercetat-o. N-avea ștecher.\n\nParantezele l-au dus mai departe, peste tot ce nu știa. Fiecare a cerut mai târziu un minut și oricare dintre ele i-ar fi putut mânca seara.\n\nNimeni nu vede o ciornă până nu hotărăști tu s-o publici. Când nu te vede nimeni, ai voie să scrii groaznic. Toată lumea scrie așa."
  },
  {
   "heading": "Găsește regula de care asculți",
   "body": "În 1980, un profesor pe nume Mike Rose a publicat un studiu despre zece studenți. Jumătate se blocau des când scriau, jumătate nu. Cei care se blocau nu scriau mai prost. Urmau reguli mai stricte, ca „primul paragraf trebuie să fie perfect înainte să merg mai departe”. Și ceilalți aveau reguli, dar le încălcau când îi încurcau.\n\nUită-te la ce crezi tu că *trebuie* să faci. Câteva des întâlnite:\n\n- Trebuie să scriu în ordine.\n- Trebuie să scriu în fiecare zi.\n- Trebuie să știu întâi finalul.\n- Trebuie să am o cameră liniștită și două ore libere.\n- Prima frază trebuie să fie grozavă.\n\nFiecare a ajutat pe cineva. Dacă una dintre ele stă între tine și pagină, încalc-o într-o seară și vezi ce se întâmplă. Scrie întâi finalul sau scrie zece minute în autobuz.\n\nE valabil și pentru ghidurile de scriere, inclusiv pentru ăsta."
  },
  {
   "heading": "Întoarce-te până unde s-a stricat",
   "body": "Uneori te blochezi pentru că o parte din tine a observat ceva. Scena nu iese, iar motivul e cu două capitole mai devreme.\n\nCitește înapoi de la locul unde te-ai oprit, câte o scenă, și întreabă-te: *aici încă mă interesa?* Când ajungi la o scenă unde răspunsul e da, uită-te la cea de imediat după ea. De obicei e ceva puțin fals acolo. Cel mai des e unul dintre acestea.\n\n- **Cineva a făcut lucrul de care avea nevoie intriga** și nu ce ar fi făcut omul acela.\n- **O problemă a dispărut prea ușor,** așa că n-a mai rămas nimic de împins.\n- **Un secret a ieșit la iveală prea devreme,** iar acum toată lumea e doar politicoasă.\n\nScena lui Vlad s-a blocat poate pentru că, un capitol mai devreme, el i-a spus tot celui mai bun prieten. Prietenul l-a iertat și presiunea a dispărut. Dacă prietenul află doar jumătate, scena din magazin are iar ceva de făcut.\n\nNu trebuie să rescrii totul azi. Scrie un rând sus pe pagină, *în varianta asta, prietenul știe doar jumătate*, și mergi mai departe de unde erai, ca și cum ai fi reparat deja. Păstrează scena veche într-un dosar. Lucrurile din dosarul ăla au obiceiul să reapară prin capitolul doisprezece."
  },
  {
   "heading": "Când ai obosit",
   "body": "Scrisul consumă ce ai văzut, ai auzit și ai gândit. După o săptămână de examene, cu un bebeluș nou în casă sau după patruzeci de pagini într-o lună, se poate să nu mai fie nimic în cămară. Unii îi spun epuizare creativă. Atunci, cel mai folositor lucru pentru povestea ta e să faci altceva.\n\n- Citește ceva care n-are nicio legătură cu ea.\n- Plimbă-te fără căști și ascultă cum vorbesc oamenii.\n- Fă ceva cu mâinile: gătește, desenează, repară o bicicletă.\n- Dormi. Somnul rezolvă mai multe intrigi decât cafeaua.\n\nPune-i o dată, dacă ți-e teamă că nu te mai întorci. „O deschid duminică și citesc o pagină” e un plan.\n\nIdeea lui Mary Shelley a venit după o seară în care a ascultat. Ea a scris că nu inventăm din nimic, ci „din haos”, din lucruri care sunt deja acolo.\n\nDacă nu e vorba doar de scris și de vreo două săptămâni nu te mai bucură nimic, spune-i cuiva în care ai încredere sau unui medic. Asta contează mai mult decât un capitol."
  },
  {
   "heading": "Înapoi la scris în zece minute",
   "body": "E pentru seara în care ai o oră, o cană de ceai și nicio idee. Poți schimba orice din el.\n\n1. **Două minute.** Citește ultima pagină scrisă. N-o corecta.\n2. **Un minut.** Scrie un rând pentru tine: *urmează ca cineva să vrea...*\n3. **Șase minute.** Pornește un cronometru și scrie asta, prost, cu paranteze unde ai nevoie. Dacă te pierzi, scrie „vreau să spun că” și continuă.\n4. **Un minut.** Oprește-te. Subliniază un lucru care îți place, fie și un singur cuvânt. Scrie un rând despre ce urmează.\n\nApoi alege. Dacă vrei să continui, continuă. Dacă nu, azi ai scris și știi de unde începi mâine.\n\nÎn unele seri, cele șase minute n-or să fie bune de nimic, iar cuvântul subliniat o să fie „lampă”. Se pune și așa. Apoi, într-o altă seară, ridici ochii, ceaiul s-a răcit și e aproape miezul nopții."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere să scrii cea mai proastă variantă a unei scene. Fă-l întâi pe al tău, dacă poți. Aici sunt două surori într-o gară.\n\n> Stau acolo. E TRIST. Ea zice ceva gen nu pleca, dar nu asta, că e plictisitor. Cealaltă e enervantă cu sandvișurile. E și o pasăre sau ceva. Vine trenul [sunet]. Nu știu cum să termin. Sandvișurile sunt tot la ea.\n\n**Ce rând merită păstrat?** „Sandvișurile sunt tot la ea.” A fost scris din întâmplare, de cineva care încerca să se oprească.\n\n**Ce a ieșit din el a doua zi:**\n\n> – O să-ți fie foame de la a doua stație, a zis Mira. Am făcut trei. Unul e cu brânză.\n>\n> – Mira.\n>\n> – Știu că zici că nu-ți place brânza.\n>\n> Ușile s-au închis. Mira a făcut cu mâna până n-a mai fost niciun tren, apoi s-a uitat în jos. Ținea punga în mână.\n\nNimeni nu spune „nu pleca”. S-a dus și pasărea. Nu poți alege care parte dintr-o ciornă proastă se va dovedi cea bună, și de asta o scrii pe toată."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Citește introducerea pe care Mary Shelley a scris-o pentru ediția din 1831, dacă o are exemplarul tău. Are câteva pagini și e una dintre cele mai bune descrieri ale blocajului. Apoi caută în roman „noaptea mohorâtă de noiembrie” și vezi cât din carte a trebuit să inventeze ca să ajungă acolo.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "Cea mai proastă variantă posibilă",
  "text": "Ia scena la care te-ai blocat. Dacă n-ai niciuna, pune doi oameni într-o gară, iar unul dintre ei pleacă.\n\nPornește un cronometru de zece minute și scrie cea mai proastă variantă de care ești în stare. Nu te opri și nu șterge. Asta se numește scriere liberă. Pune paranteze la tot ce nu știi.\n\nCând sună, subliniază un rând care merită păstrat. Mâine scrie scena din nou, pornind doar de la rândul acela.\n\nPoți s-o faci într-o ciornă pe {{productName}}, unde n-o vede nimeni până n-o publici.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Blocajul scriitorului: află cauza și treci peste el",
  "description": "Ce este blocajul scriitorului, de unde vine și cum treci peste el. Găsește cauza, vezi o scenă repornită și încearcă un drum înapoi de zece minute.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Skrivkramp: så kommer du loss
select pg_temp.publish_guide_translation('beating-writers-block', 'sv', $json${
 "title": "Skrivkramp: så kommer du loss",
 "summary": "Ta reda på vilken sorts skrivkramp du har och ta sedan det minsta steget som passar.",
 "subtitle": "Fem sorters skrivkramp, hur Mary Shelley kom loss, en scen som får ny fart steg för steg och en väg tillbaka på tio minuter.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Skrivkramp är när du vill skriva och inte kan, fast du har tid. Oftast finns det en orsak som går att hitta: du vet inte vad som händer härnäst, nästa steg är för stort, du dömer varje mening medan den kommer, eller så är du trött.\n\nDet som hjälper mot det ena kan göra det andra värre. ”Bara fortsätt skriva” är ett bra råd till den som dömer för tidigt och ett dåligt råd till den som behöver sova. Så det första är att ta reda på vilken sort du har.\n\nDet händer folk som har skrivit trettio böcker. Det säger ingenting om ifall du kan skriva eller inte.",
 "steps": [
  {
   "heading": "Vad beror skrivkramp på? Hitta din sort",
   "body": "Öppna sidan där du slutade och avsluta den här meningen högt: *Jag kommer inte vidare för att...* Säg det första som dyker upp. Leta sedan efter det här.\n\n- **”Jag vet inte vad hon gör sen.”** Du saknar information. Gå till *Ställ en fråga till berättelsen*.\n- **”Det är så mycket att göra.”** Steget är för stort. Gå till *Gör nästa steg pyttelitet*.\n- **”Det är dåligt.”** Du skriver och dömer på samma gång. Gå till *Skriv en dålig version med flit*.\n- **”Jag har skrivit den fyra gånger och den funkar ändå inte.”** Felet kan ligga tidigare. Gå till *Gå tillbaka dit det gick fel*.\n- **”Jag kan bara inte.”** Du kan vara tom. Gå till *När du är trött*.\n\nDu kan ha två på en gång. Börja med den som låter mest som du och spara de andra till i morgon.\n\nOm ingen passar, skriv ner ditt eget slut på meningen. Ett problem med ett namn är redan mindre än en vit sida."
  },
  {
   "heading": "Så kom Mary Shelley loss",
   "body": "Sommaren 1816 var Mary Shelley 18 år och bodde vid en sjö i Schweiz. Det regnade i dagar, och någon föreslog att var och en skulle skriva en spökhistoria. De andra satte i gång. Hon kom inte på någonting. Många år senare skrev hon om det i förordet till [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Har du kommit på någon historia?* frågade de mig varje morgon, och varje morgon måste jag till min skam svara nej.\n\nSedan lyssnade hon på ett långt samtal om vetenskap och om man kunde skapa liv. Den natten, halvt i sömn, såg hon en student på knä bredvid det han hade satt ihop, och hon blev skräckslagen. På morgonen hade hon sin idé.\n\n> Det som skrämde mig kommer att skrämma andra; jag behöver bara beskriva den vålnad som hemsökte min kudde vid midnatt.\n\nTvå saker i det här har vi andra nytta av.\n\n- **Hon var inte tom, hon väntade på fel sak.** Hon hade försökt hitta på *en historia*. Det som kom var en enda bild och en enda stark känsla. Det räckte för att börja.\n- **Hon började inte från början.** Orden hon skrev den dagen var ”Det var en dyster natt i november”. I den färdiga romanen kommer de en bra bit in, när varelsen öppnar ögonen. Hon skrev den del hon kunde se och byggde vägen dit efteråt."
  },
  {
   "heading": "Ställ en fråga till berättelsen",
   "body": "När du inte vet vad som händer härnäst hjälper det sällan att ta i hårdare, för svaret finns inte i meningen. Det finns i något du inte har bestämt än. Så sluta skriva på scenen och intervjua den.\n\nHär står Milo utanför en butik där hans brors gitarr är till salu. Han sålde den, och brodern vet inte om det. Den som skriver har suttit fast på den här raden i en vecka.\n\n> Milo gick in.\n\nProva de här fyra frågorna.\n\n- **Vad vill den andra personen?** Ägaren vill sälja den i dag, för hyran ska betalas.\n- **Vad tror Milo ska hända, och vad händer i stället?** Han tror inte att han blir igenkänd. Hon vet genast vem han är.\n- **Vad hoppas han att ingen frågar?** Varför han sålde den.\n- **Tänk om någon sa nej?** Hon lägger inte undan den åt honom, inte ens till i morgon.\n\nNu finns det en scen, och den kom från butiksägaren, som vi inte hade tänkt på alls.\n\n> ”Jaså, det är du”, sa ägaren. ”Har du med dig fodralet den här gången?”\n\nDen saknade biten finns ofta hos den person du har glömt bort. Om du frågar din huvudperson och inte får något svar, fråga någon annan i rummet."
  },
  {
   "heading": "Gör nästa steg pyttelitet",
   "body": "”Skriv klart kapitel sex” är inget du kan göra i kväll. ”Få Milo från dörren till disken” är det.\n\nTa det stora och dela det tills du kommer till en bit som får dig att tänka: ja, *det* skulle jag klara.\n\n- Skriv klart kapitel sex.\n- Skriv scenen i butiken.\n- Skriv vad ägaren säger när hon ser honom.\n- Skriv hennes första replik.\n\nSkriv den sista. Du får sluta där. De flesta dagar gör du inte det, för den andra raden är mycket lättare än den första.\n\nPå {{productName}} har varje kapitel en plan bredvid sig som bara du ser. Under ”Scener” väljer du ”Lägg till scenen” och ger nästa scen ett namn. ”Ägaren känner igen honom” räcker. Lägg till två till om du ser dem, och gå inte längre än du ser. Slå sedan på ”Fokusläge”, som plockar undan resten av sidan, och skriv bara den första. En klisterlapp på datorns kant fungerar likadant, och det gör en stängd dörr också.\n\nDet hjälper också att sluta medan du fortfarande vet vad som kommer, till och med mitt i en mening. I morgon börjar du med att avsluta den."
  },
  {
   "heading": "Skriv en dålig version med flit",
   "body": "Att skriva och att döma kräver olika humör. Gör du båda på en gång vinner domaren, för det är alltid lättare att se vad som är fel med en mening än att göra nästa. Den domaren brukar kallas den inre kritikern.\n\nSå ge domaren ledigt i kväll. Skriv versionen du aldrig skulle visa för någon och sätt hakparenteser där du inte vet.\n\n> Milo går in. Butiken luktar [något gammalt]. Ägaren säger [något elakt men roligt]. Han låtsas titta på [annan sak], han är dålig på att låtsas. Hon säger ett pris och det är [alldeles för mycket]. HAN BORDE GÅ HÄR MEN DET GÖR HAN INTE, varför??\n\nDet här är inte bra, och det är en hel scen. Den har en början, ett skämt, ett pris och ett problem, och frågan med stora bokstäver är det bästa i den. Dagen efter kunde den bli så här.\n\n> Butiken luktade stearinljus och blöt hund.\n>\n> ”Du igen”, sa ägaren. ”Tänker du köpa något i dag, eller bara andas på glaset?”\n>\n> Milo tog upp en lampa och granskade den. Den hade ingen kontakt.\n\nHakparenteserna höll texten i rörelse förbi allt som inte var klart än. Var och en tog en minut att fylla i senare, och vilken som helst av dem kunde ha kostat hela kvällen.\n\nIngen ser ett utkast förrän du bestämmer dig för att publicera det. Du får vara usel i smyg. Det är alla."
  },
  {
   "heading": "Hitta regeln du lyder",
   "body": "1980 gav en lärare som hette Mike Rose ut en studie av tio studenter. Hälften av dem fastnade ofta när de skrev, och hälften gjorde det inte. De som fastnade var inte sämre på att skriva. De följde strängare regler, som ”första stycket måste vara perfekt innan jag går vidare”. De andra hade också regler, men bröt mot dem när de var i vägen.\n\nTitta på vad du tror att du *måste*. Några vanliga:\n\n- Jag måste skriva i rätt ordning.\n- Jag måste skriva varje dag.\n- Jag måste veta slutet först.\n- Jag måste ha ett tyst rum och två lediga timmar.\n- Första meningen måste vara fantastisk.\n\nVar och en av dem har hjälpt någon. Om en av dem står mellan dig och sidan, bryt mot den en kväll och se vad som händer. Skriv slutet först, eller tio minuter på bussen.\n\nDet gäller skrivguider också, den här med."
  },
  {
   "heading": "Gå tillbaka dit det gick fel",
   "body": "Ibland sitter du fast för att en del av dig har märkt något. Scenen vill inte, och orsaken ligger två kapitel tidigare.\n\nLäs bakåt från stället där du slutade, en scen i taget, och fråga: *var jag fortfarande intresserad här?* När du kommer till en scen där svaret är ja, titta på den som kommer direkt efter. Där är det oftast något som skorrar lite. De här är vanliga.\n\n- **Någon gjorde det handlingen behövde** och inte det personen skulle ha gjort.\n- **Ett problem försvann för lätt,** så det finns inget kvar att ta spjärn mot.\n- **En hemlighet kom fram för tidigt,** och nu är alla bara artiga.\n\nMilos scen kanske sitter fast för att han ett kapitel tidigare berättade allt för sin bästa vän. Vännen förlät honom, och trycket försvann. Om vännen bara får veta hälften har scenen i butiken något att göra.\n\nDu behöver inte skriva om allt i dag. Skriv en rad högst upp på sidan, *i den här versionen vet vännen bara hälften*, och fortsätt där du var som om du redan hade lagat det. Spara den gamla scenen i en mapp. Saker ur den mappen har en tendens att dyka upp i kapitel tolv."
  },
  {
   "heading": "När du är trött",
   "body": "Att skriva förbrukar det du har sett, hört och tänkt på. Efter en tentavecka, med en ny bebis i huset eller efter fyrtio sidor på en månad kan skafferiet helt enkelt vara tomt. Vissa kallar det kreativ utmattning. Då är det mest användbara du kan göra för din berättelse något annat.\n\n- Läs något som inte har med den att göra.\n- Gå en promenad utan hörlurar och lyssna på hur folk pratar.\n- Gör något med händerna: laga mat, rita, meka med en cykel.\n- Sov. Sömn löser fler intriger än kaffe.\n\nSätt ett datum på det om du är orolig för att inte komma tillbaka. ”Jag öppnar den på söndag och läser en sida” är en plan.\n\nMary Shelleys idé kom efter en kväll då hon hade lyssnat. Hon skrev att man inte uppfinner ur ingenting utan ”ur kaos”, av sådant som redan finns där.\n\nOm det inte bara gäller skrivandet, och ingenting har känts bra på ett par veckor, berätta det för någon du litar på eller en läkare. Det är viktigare än ett kapitel."
  },
  {
   "heading": "Tillbaka på tio minuter",
   "body": "Det här är för kvällen när du har en timme, en kopp te och ingen idé. Du kan ändra vad du vill i det.\n\n1. **Två minuter.** Läs den sista sidan du skrev. Rätta den inte.\n2. **En minut.** Skriv en rad till dig själv: *härnäst vill någon...*\n3. **Sex minuter.** Ställ en timer och skriv det, dåligt, med hakparenteser där du behöver dem. Om du tappar tråden, skriv ”det jag menar är” och fortsätt.\n4. **En minut.** Sluta. Stryk under en sak du gillar, även om det bara är ett ord. Skriv en rad om vad som kommer sen.\n\nVälj sedan. Vill du fortsätta, fortsätt. Vill du inte det har du skrivit i dag, och du vet var du ska börja i morgon.\n\nVissa kvällar är de sex minuterna värdelösa och det understrukna ordet är ”lampa”. Det räknas. Sedan, någon annan kväll, tittar du upp och teet är kallt och klockan är nästan midnatt."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen nedan ber dig skriva den sämsta versionen av en scen. Gör din egen först om du kan. Den här handlar om två systrar på en tågstation.\n\n> De står där. Det är SORGLIGT. Hon säger typ åk inte men inte det för det är tråkigt. Den andra är jobbig med smörgåsarna. Det är en fågel eller nåt. Tåget kommer [ljud]. Jag vet inte hur jag ska sluta. Hon har smörgåsarna kvar.\n\n**Vilken rad är värd att spara?** ”Hon har smörgåsarna kvar.” Den skrevs av en slump, av någon som försökte sluta.\n\n**Vad det blev av den dagen efter:**\n\n> ”Du blir hungrig redan vid andra stationen”, sa Mira. ”Jag gjorde tre. En är med ost.”\n>\n> ”Mira.”\n>\n> ”Jag vet att du säger att du inte gillar ost.”\n>\n> Dörrarna gick igen. Mira vinkade tills det inte fanns något tåg att vinka åt, och sedan såg hon ner. Hon höll fortfarande i påsen.\n\nIngen säger ”åk inte”. Fågeln är också borta. Du kan inte välja vilken del av ett dåligt utkast som visar sig vara den bra, och det är därför du skriver hela."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Läs förordet som Mary Shelley skrev till utgåvan från 1831, om det finns med i din bok. Det är några sidor långt och en av de bästa beskrivningarna av hur det är att sitta fast. Leta sedan upp den ”dystra natten i november” i romanen och se hur mycket av boken hon fick hitta på för att komma dit.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "Den sämsta möjliga versionen",
  "text": "Ta scenen du sitter fast i. Har du ingen, ta två personer på en tågstation, där den ena ska resa.\n\nStäll en timer på tio minuter och skriv den sämsta version du kan. Sluta inte och sudda inte. Det kallas friskrivning. Sätt hakparenteser runt allt du inte vet.\n\nNär timern ringer, stryk under en rad som är värd att spara. I morgon skriver du scenen igen, bara utifrån den raden.\n\nDu kan göra det i ett utkast på {{productName}}, där ingen ser det förrän du publicerar.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Skrivkramp: hitta orsaken och kom i gång igen",
  "description": "Vad skrivkramp är, vad den beror på och hur du kommer loss. Hitta din sort, se en scen få ny fart och prova en väg tillbaka på tio minuter.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Skrivesperre: slik kommer du løs
select pg_temp.publish_guide_translation('beating-writers-block', 'nb', $json${
 "title": "Skrivesperre: slik kommer du løs",
 "summary": "Finn ut hva slags skrivesperre du har, og ta så det minste steget som passer.",
 "subtitle": "Fem slags skrivesperre, hvordan Mary Shelley kom løs, en scene som får ny fart steg for steg, og en vei tilbake på ti minutter.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Skrivesperre er når du vil skrive og ikke får det til, selv om du har tid. Som regel finnes det en årsak du kan finne: Du vet ikke hva som skjer videre, neste steg er for stort, du dømmer hver setning mens den kommer, eller du er sliten.\n\nDet som hjelper mot den ene, kan gjøre den andre verre. «Bare fortsett å skrive» er et godt råd til en som dømmer for tidlig, og et dårlig råd til en som trenger søvn. Så det første er å finne ut hvilken du har.\n\nDet skjer med folk som har skrevet tretti bøker. Det sier ingenting om du kan skrive eller ikke.",
 "steps": [
  {
   "heading": "Hva kommer skrivesperre av? Finn din type",
   "body": "Åpne siden der du stoppet, og fullfør denne setningen høyt: *Jeg kommer ikke videre fordi ...* Si det første som dukker opp. Se så etter det her.\n\n- **«Jeg vet ikke hva hun gjør nå.»** Du mangler informasjon. Gå til *Still fortellingen et spørsmål*.\n- **«Det er så mye å gjøre.»** Steget er for stort. Gå til *Gjør neste steg bitte lite*.\n- **«Det er dårlig.»** Du skriver og dømmer samtidig. Gå til *Skriv en dårlig versjon med vilje*.\n- **«Jeg har skrevet det fire ganger, og det virker fortsatt ikke.»** Feilen kan ligge lenger bak. Gå til *Gå tilbake dit det gikk galt*.\n- **«Jeg klarer bare ikke.»** Du kan være tom. Gå til *Når du er sliten*.\n\nDu kan ha to på en gang. Begynn med den som ligner mest på deg, og la de andre vente til i morgen.\n\nHvis ingen passer, skriver du ned din egen slutt på setningen. Et problem med et navn er allerede mindre enn en hvit side."
  },
  {
   "heading": "Slik kom Mary Shelley løs",
   "body": "Sommeren 1816 var Mary Shelley 18 år og bodde ved en innsjø i Sveits. Det regnet i dagevis, og noen foreslo at hver av dem skulle skrive en spøkelseshistorie. De andre satte i gang. Hun kom ikke på noe. Mange år senere skrev hun om det i innledningen til [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Har du kommet på en historie?* spurte de meg hver morgen, og hver morgen måtte jeg skamfull svare nei.\n\nSå lyttet hun til en lang samtale om vitenskap og om det gikk an å skape liv. Den natten, halvt i søvne, så hun en student på kne ved siden av det han hadde satt sammen, og hun ble vettskremt. Om morgenen hadde hun ideen sin.\n\n> Det som skremte meg, vil skremme andre; jeg trenger bare å beskrive gjenferdet som hjemsøkte puten min ved midnatt.\n\nTo ting i dette er nyttige for oss andre.\n\n- **Hun var ikke tom, hun ventet på feil ting.** Hun hadde prøvd å finne på *en historie*. Det som kom, var ett bilde og én sterk følelse. Det var nok til å begynne.\n- **Hun begynte ikke med begynnelsen.** Ordene hun skrev den dagen, var «Det var en dyster natt i november». I den ferdige romanen kommer de et godt stykke uti, når skapningen åpner øynene. Hun skrev den delen hun kunne se, og bygde veien dit etterpå."
  },
  {
   "heading": "Still fortellingen et spørsmål",
   "body": "Når du ikke vet hva som skjer videre, hjelper det sjelden å ta i hardere, for svaret ligger ikke i setningen. Det ligger i noe du ikke har bestemt ennå. Så slutt å skrive på scenen, og intervju den.\n\nHer står Milo utenfor en butikk der gitaren til broren er til salgs. Han solgte den, og broren vet det ikke. Den som skriver, har sittet fast på denne linjen i en uke.\n\n> Milo gikk inn.\n\nPrøv disse fire spørsmålene.\n\n- **Hva vil den andre personen?** Eieren vil selge den i dag, for husleia skal betales.\n- **Hva tror Milo kommer til å skje, og hva skjer i stedet?** Han tror ikke at han blir gjenkjent. Hun vet straks hvem han er.\n- **Hva håper han at ingen spør om?** Hvorfor han solgte den.\n- **Hva om noen sa nei?** Hun holder den ikke av til ham, ikke engang til i morgen.\n\nNå finnes det en scene, og den kom fra butikkeieren, som vi ikke hadde tenkt på i det hele tatt.\n\n> «Å, er det deg», sa eieren. «Har du med deg gitarkassen denne gangen?»\n\nBiten som mangler, finnes ofte hos den personen du har glemt. Hvis du spør hovedpersonen og ikke får svar, spør en annen i rommet."
  },
  {
   "heading": "Gjør neste steg bitte lite",
   "body": "«Bli ferdig med kapittel seks» er ikke noe du kan gjøre i kveld. «Få Milo fra døra til disken» er det.\n\nTa det store og del det opp til du kommer til en bit som får deg til å tenke: Ja, *det* kunne jeg klart.\n\n- Bli ferdig med kapittel seks.\n- Skriv scenen i butikken.\n- Skriv hva eieren sier når hun ser ham.\n- Skriv den første replikken hennes.\n\nSkriv den siste. Du har lov til å stoppe der. De fleste dager gjør du ikke det, for den andre linjen er mye lettere enn den første.\n\nPå {{productName}} har hvert kapittel en plan ved siden av seg som bare du ser. Under «Scener» velger du «Legg til scenen» og gir neste scene et navn. «Eieren kjenner ham igjen» er nok. Legg til to til hvis du ser dem, og gå ikke lenger enn du ser. Slå så på «Fokusmodus», som rydder bort resten av siden, og skriv bare den første. En gul lapp på kanten av laptopen har samme virkning, og det har en lukket dør også.\n\nDet hjelper også å stoppe mens du fortsatt vet hva som kommer, til og med midt i en setning. I morgen begynner du med å fullføre den."
  },
  {
   "heading": "Skriv en dårlig versjon med vilje",
   "body": "Å skrive og å dømme krever ulik sinnsstemning. Gjør du begge deler samtidig, vinner dommeren, for det er alltid lettere å se hva som er galt med en setning, enn å lage den neste. Denne dommeren kalles gjerne den indre kritikeren.\n\nSå gi dommeren fri i kveld. Skriv den versjonen du aldri ville vist til noen, og sett klammer der du ikke vet noe.\n\n> Milo går inn. Butikken lukter [noe gammelt]. Eieren sier [noe slemt, men morsomt]. Han later som om han ser på [en annen ting], han er dårlig til å late som. Hun sier en pris, og den er [altfor høy]. HAN BURDE GÅ NÅ, MEN DET GJØR HAN IKKE, hvorfor??\n\nDette er ikke bra, og det er en hel scene. Den har en begynnelse, en spøk, en pris og et problem, og spørsmålet med store bokstaver er det beste i den. Dagen etter kunne den bli slik.\n\n> Butikken luktet stearinlys og våt hund.\n>\n> «Du igjen», sa eieren. «Skal du kjøpe noe i dag, eller bare puste på glasset?»\n>\n> Milo løftet opp en lampe og studerte den. Den hadde ikke støpsel.\n\nKlammene holdt teksten i gang forbi alt som ikke var klart ennå. Hver av dem tok ett minutt å fylle ut senere, og hvilken som helst av dem kunne ha kostet hele kvelden.\n\nIngen ser et utkast før du bestemmer deg for å publisere det. Du har lov til å være elendig i det skjulte. Det er alle."
  },
  {
   "heading": "Finn regelen du adlyder",
   "body": "I 1980 ga en lærer ved navn Mike Rose ut en studie av ti studenter. Halvparten av dem satte seg ofte fast når de skrev, og halvparten gjorde det ikke. De som satte seg fast, skrev ikke dårligere. De fulgte strengere regler, som «det første avsnittet må være perfekt før jeg går videre». De andre hadde også regler, men brøt dem når de var i veien.\n\nSe på hva du tror at du *må*. Noen vanlige:\n\n- Jeg må skrive i rekkefølge.\n- Jeg må skrive hver dag.\n- Jeg må vite slutten først.\n- Jeg må ha et stille rom og to ledige timer.\n- Den første setningen må være fantastisk.\n\nHver av dem har hjulpet noen. Hvis en av dem står mellom deg og siden, så bryt den en kveld og se hva som skjer. Skriv slutten først, eller ti minutter på bussen.\n\nDet gjelder skriveguider også, denne medregnet."
  },
  {
   "heading": "Gå tilbake dit det gikk galt",
   "body": "Noen ganger sitter du fast fordi en del av deg har merket noe. Scenen vil ikke, og grunnen ligger to kapitler tidligere.\n\nLes bakover fra stedet der du stoppet, én scene om gangen, og spør: *Var jeg fortsatt interessert her?* Når du kommer til en scene der svaret er ja, ser du på den som kommer rett etter. Der er det som regel noe som skurrer litt. Disse er vanlige.\n\n- **Noen gjorde det handlingen trengte,** og ikke det den personen ville ha gjort.\n- **Et problem forsvant for lett,** så det er ingenting igjen å ta spenntak i.\n- **En hemmelighet kom fram for tidlig,** og nå er alle bare høflige.\n\nScenen til Milo sitter kanskje fast fordi han ett kapittel tidligere fortalte alt til bestevennen sin. Vennen tilga ham, og presset var borte. Hvis vennen bare får vite halvparten, har scenen i butikken noe å gjøre.\n\nDu trenger ikke å skrive om alt i dag. Skriv én linje øverst på siden, *i denne versjonen vet vennen bare halvparten*, og fortsett der du var, som om du allerede hadde ordnet det. Ta vare på den gamle scenen i en mappe. Ting fra den mappen har det med å dukke opp i kapittel tolv."
  },
  {
   "heading": "Når du er sliten",
   "body": "Skriving bruker opp det du har sett, hørt og tenkt på. Etter en eksamensuke, med en ny baby i huset eller etter førti sider på en måned kan spiskammeret rett og slett være tomt. Noen kaller det kreativ utbrenthet. Da er det nyttigste du kan gjøre for fortellingen din, noe annet.\n\n- Les noe som ikke har noe med den å gjøre.\n- Gå en tur uten hodetelefoner, og hør hvordan folk snakker.\n- Gjør noe med hendene: lag mat, tegn, fiks en sykkel.\n- Sov. Søvn løser flere floker enn kaffe gjør.\n\nSett en dato på det hvis du er redd for ikke å komme tilbake. «Jeg åpner den på søndag og leser én side» er en plan.\n\nIdeen til Mary Shelley kom etter en kveld da hun hadde lyttet. Hun skrev at ingen finner på noe ut av ingenting, men «ut av kaos», av ting som allerede er der.\n\nHvis det ikke bare gjelder skrivingen, og ingenting har føltes godt på et par uker, så si det til en du stoler på, eller til en lege. Det er viktigere enn et kapittel."
  },
  {
   "heading": "Tilbake på ti minutter",
   "body": "Dette er for kvelden da du har en time, en kopp te og ingen idé. Du kan endre hva du vil i det.\n\n1. **To minutter.** Les den siste siden du skrev. Ikke rett på den.\n2. **Ett minutt.** Skriv én linje til deg selv: *Nå vil noen ...*\n3. **Seks minutter.** Still en alarm og skriv det, dårlig, med klammer der du trenger dem. Mister du tråden, skriver du «det jeg mener, er» og fortsetter.\n4. **Ett minutt.** Stopp. Strek under én ting du liker, selv om det bare er et ord. Skriv én linje om hva som kommer videre.\n\nVelg så. Vil du fortsette, så fortsett. Vil du ikke, har du skrevet i dag, og du vet hvor du skal begynne i morgen.\n\nNoen kvelder er de seks minuttene ubrukelige, og det understrekede ordet er «lampe». Det teller. Og så, en annen kveld, ser du opp, og teen er kald og klokka er nesten midnatt."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber deg skrive den dårligste versjonen av en scene. Gjør din egen først hvis du kan. Denne handler om to søstre på en togstasjon.\n\n> De står der. Det er TRIST. Hun sier noe sånt som ikke dra, men ikke det, for det er kjedelig. Den andre er irriterende med de matpakkene. Det er en fugl eller noe. Toget kommer [lyd]. Jeg vet ikke hvordan jeg skal slutte. Hun har fortsatt matpakkene.\n\n**Hvilken linje er verdt å beholde?** «Hun har fortsatt matpakkene.» Den ble skrevet tilfeldig, av en som prøvde å slutte.\n\n**Hva det ble av den dagen etter:**\n\n> «Du blir sulten før andre stopp», sa Mira. «Jeg har smurt tre. Én er med ost.»\n>\n> «Mira.»\n>\n> «Jeg vet at du sier at du ikke liker ost.»\n>\n> Dørene gikk igjen. Mira vinket til det ikke var noe tog å vinke til, og da så hun ned. Hun holdt fortsatt posen.\n\nIngen sier «ikke dra». Fuglen er borte, den også. Du kan ikke velge hvilken del av et dårlig utkast som viser seg å være den gode, og derfor skriver du hele."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Les innledningen som Mary Shelley skrev til utgaven fra 1831, hvis den er med i boka di. Den er på noen få sider og er en av de beste beskrivelsene av å sitte fast. Finn så den «dystre natten i november» i romanen, og se hvor mye av boka hun måtte finne på for å komme dit.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "Den dårligste versjonen som finnes",
  "text": "Ta scenen du sitter fast i. Har du ingen, bruker du to personer på en togstasjon, der den ene skal reise.\n\nStill en alarm på ti minutter, og skriv den dårligste versjonen du klarer. Ikke stopp, og ikke slett. Det kalles friskriving. Sett klammer rundt alt du ikke vet.\n\nNår alarmen ringer, streker du under én linje som er verdt å beholde. I morgen skriver du scenen på nytt, bare ut fra den linjen.\n\nDu kan gjøre det i et utkast på {{productName}}, der ingen ser det før du publiserer.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Skrivesperre: finn årsaken og kom i gang igjen",
  "description": "Hva skrivesperre er, hva den kommer av, og hvordan du kommer løs. Finn din type, se en scene få ny fart og prøv en vei tilbake på ti minutter.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Skriveblokering: sådan kommer du videre
select pg_temp.publish_guide_translation('beating-writers-block', 'da', $json${
 "title": "Skriveblokering: sådan kommer du videre",
 "summary": "Find ud af, hvilken slags skriveblokering du har, og tag så det mindste skridt, der passer.",
 "subtitle": "Fem slags skriveblokering, hvordan Mary Shelley kom ud af sin, en scene, der får ny fart trin for trin, og en vej tilbage på ti minutter.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Skriveblokering er, når du gerne vil skrive og ikke kan, selvom du har tid. Som regel er der en årsag, du kan finde: Du ved ikke, hvad der sker nu, det næste skridt er for stort, du dømmer hver sætning, mens den kommer, eller du er træt.\n\nDet, der hjælper mod den ene, kan gøre den anden værre. »Bare bliv ved med at skrive« er et godt råd til en, der dømmer for tidligt, og et dårligt råd til en, der trænger til søvn. Så det første er at finde ud af, hvilken du har.\n\nDet sker for folk, der har skrevet tredive bøger. Det betyder ikke, at du ikke kan skrive.",
 "steps": [
  {
   "heading": "Hvad skyldes skriveblokering? Find din slags",
   "body": "Åbn siden, hvor du stoppede, og gør denne sætning færdig højt: *Jeg kan ikke komme videre, fordi ...* Sig det første, der falder dig ind. Led så efter det her.\n\n- **»Jeg ved ikke, hvad hun gør nu.«** Du mangler oplysninger. Gå til *Stil fortællingen et spørgsmål*.\n- **»Der er så meget at gøre.«** Skridtet er for stort. Gå til *Gør det næste skridt bittelille*.\n- **»Det er dårligt.«** Du skriver og dømmer på samme tid. Gå til *Skriv en dårlig version med vilje*.\n- **»Jeg har skrevet det fire gange, og det virker stadig ikke.«** Fejlen kan ligge tidligere. Gå til *Gå tilbage til der, hvor det gik galt*.\n- **»Jeg kan bare ikke.«** Måske er du tom. Gå til *Når du er træt*.\n\nDu kan godt have to på én gang. Begynd med den, der ligner dig mest, og gem de andre til i morgen.\n\nHvis ingen af dem passer, så skriv din egen slutning på sætningen ned. Et problem med et navn er allerede mindre end en hvid side."
  },
  {
   "heading": "Sådan kom Mary Shelley videre",
   "body": "I sommeren 1816 var Mary Shelley 18 år og boede ved en sø i Schweiz. Det regnede i dagevis, og nogen foreslog, at hver af dem skulle skrive en spøgelseshistorie. De andre gik i gang. Hun kunne ikke finde på noget. Mange år senere skrev hun om det i sin indledning til [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Har du fundet på en historie?* spurgte de mig hver morgen, og hver morgen måtte jeg skamfuldt svare nej.\n\nSå lyttede hun til en lang samtale om videnskab, og om man kunne skabe liv. Den nat, halvt i søvne, så hun en student knæle ved siden af det, han havde sat sammen, og hun blev rædselsslagen. Om morgenen havde hun sin idé.\n\n> Det, der skræmte mig, vil skræmme andre; jeg behøver kun at beskrive det genfærd, der hjemsøgte min pude ved midnat.\n\nTo ting i det her kan vi andre bruge.\n\n- **Hun var ikke tom, hun ventede på det forkerte.** Hun havde prøvet at finde på *en historie*. Det, der kom, var ét billede og én stærk følelse. Det var nok til at begynde.\n- **Hun begyndte ikke ved begyndelsen.** De ord, hun skrev den dag, var »Det var en trist nat i november«. I den færdige roman kommer de et godt stykke inde, da skabningen åbner øjnene. Hun skrev den del, hun kunne se, og byggede vejen dertil bagefter."
  },
  {
   "heading": "Stil fortællingen et spørgsmål",
   "body": "Når du ikke ved, hvad der sker nu, hjælper det sjældent at presse hårdere på, for svaret ligger ikke i sætningen. Det ligger i noget, du ikke har besluttet endnu. Så hold op med at skrive på scenen, og interview den.\n\nHer står Milo uden for en butik, hvor hans brors guitar er til salg. Han solgte den, og hans bror ved det ikke. Den, der skriver, har siddet fast i denne linje i en uge.\n\n> Milo gik ind.\n\nPrøv disse fire spørgsmål.\n\n- **Hvad vil den anden person?** Ejeren vil sælge den i dag, for huslejen skal betales.\n- **Hvad regner Milo med, der sker, og hvad sker der i stedet?** Han regner ikke med at blive genkendt. Hun ved straks, hvem han er.\n- **Hvad håber han, at ingen spørger om?** Hvorfor han solgte den.\n- **Hvad nu, hvis nogen sagde nej?** Hun lægger den ikke til side til ham, ikke engang til i morgen.\n\nNu er der en scene, og den kom fra butiksejeren, som vi slet ikke havde tænkt på.\n\n> »Nå, er det dig,« sagde ejeren. »Har du guitarkassen med denne gang?«\n\nDen brik, der mangler, findes ofte hos den person, du har glemt. Hvis du spørger din hovedperson og ikke får noget svar, så spørg en anden i rummet."
  },
  {
   "heading": "Gør det næste skridt bittelille",
   "body": "»Gør kapitel seks færdigt« er ikke noget, du kan gøre i aften. »Få Milo fra døren til disken« er.\n\nTag det store, og skær det til, indtil du når et stykke, der får dig til at tænke: Ja, *det* kunne jeg godt.\n\n- Gør kapitel seks færdigt.\n- Skriv scenen i butikken.\n- Skriv, hvad ejeren siger, da hun ser ham.\n- Skriv hendes første replik.\n\nSkriv den sidste. Du må gerne stoppe der. De fleste dage gør du det ikke, for den anden linje er meget lettere end den første.\n\nPå {{productName}} har hvert kapitel en plan ved siden af sig, som kun du kan se. Under »Scener« vælger du »Tilføj scenen« og giver den næste scene et navn. »Ejeren kan kende ham« er nok. Tilføj to mere, hvis du kan se dem, og gå ikke længere, end du kan se. Slå så »Fokustilstand« til, som rydder resten af siden væk, og skriv kun den første. En gul seddel på kanten af computeren virker på samme måde, og det gør en lukket dør også.\n\nDet hjælper også at stoppe, mens du stadig ved, hvad der kommer, også midt i en sætning. I morgen begynder du med at gøre den færdig."
  },
  {
   "heading": "Skriv en dårlig version med vilje",
   "body": "At skrive og at dømme kræver forskelligt humør. Gør du begge dele på én gang, vinder dommeren, for det er altid lettere at se, hvad der er galt med en sætning, end at lave den næste. Den dommer kaldes tit den indre kritiker.\n\nSå giv dommeren fri i aften. Skriv den version, du aldrig ville vise nogen, og sæt kantede parenteser, hvor der er noget, du ikke ved.\n\n> Milo går ind. Butikken lugter af [noget gammelt]. Ejeren siger [noget ondt, men sjovt]. Han lader, som om han kigger på [en anden ting], han er dårlig til at lade som om. Hun siger en pris, og den er [alt for høj]. HAN BURDE GÅ HER, MEN DET GØR HAN IKKE, hvorfor??\n\nDet her er ikke godt, og det er en hel scene. Den har en begyndelse, en joke, en pris og et problem, og spørgsmålet med store bogstaver er det bedste i den. Dagen efter kunne den blive til dette.\n\n> Butikken lugtede af stearinlys og våd hund.\n>\n> »Dig igen,« sagde ejeren. »Køber du noget i dag, eller ånder du bare på ruden?«\n>\n> Milo tog en lampe op og studerede den. Der var ikke noget stik på.\n\nParenteserne holdt teksten i gang forbi alt det, der ikke var klart endnu. Hver af dem tog et minut at udfylde senere, og hvilken som helst af dem kunne have kostet hele aftenen.\n\nIngen ser en kladde, før du beslutter dig for at publicere den. Du må gerne være elendig i det skjulte. Det er alle."
  },
  {
   "heading": "Find den regel, du adlyder",
   "body": "I 1980 udgav en lærer ved navn Mike Rose en undersøgelse af ti studerende. Halvdelen af dem gik tit i stå, når de skrev, og halvdelen gjorde ikke. De, der gik i stå, skrev ikke dårligere. De fulgte strengere regler, for eksempel »det første afsnit skal være perfekt, før jeg går videre«. De andre havde også regler, men brød dem, når de stod i vejen.\n\nKig på, hvad du tror, du *skal*. Nogle almindelige:\n\n- Jeg skal skrive i rækkefølge.\n- Jeg skal skrive hver dag.\n- Jeg skal kende slutningen først.\n- Jeg skal have et stille rum og to ledige timer.\n- Den første sætning skal være fantastisk.\n\nHver af dem har hjulpet nogen. Hvis en af dem står mellem dig og siden, så bryd den en enkelt aften, og se, hvad der sker. Skriv slutningen først, eller ti minutter i bussen.\n\nDet gælder også skriveguider, denne her inklusive."
  },
  {
   "heading": "Gå tilbage til der, hvor det gik galt",
   "body": "Nogle gange sidder du fast, fordi en del af dig har lagt mærke til noget. Scenen vil ikke, og grunden ligger to kapitler tidligere.\n\nLæs baglæns fra det sted, hvor du stoppede, én scene ad gangen, og spørg: *Var jeg stadig interesseret her?* Når du når til en scene, hvor svaret er ja, så kig på den, der kommer lige efter. Der er som regel noget, der skurrer lidt. Disse er almindelige.\n\n- **Nogen gjorde det, handlingen havde brug for,** og ikke det, den person ville have gjort.\n- **Et problem forsvandt for let,** så der er ikke noget tilbage at kæmpe imod.\n- **En hemmelighed kom frem for tidligt,** og nu er alle bare høflige.\n\nMilos scene sidder måske fast, fordi han et kapitel før fortalte sin bedste ven det hele. Vennen tilgav ham, og presset var væk. Hvis vennen kun finder ud af det halve, har scenen i butikken noget at lave.\n\nDu behøver ikke at skrive det hele om i dag. Skriv én linje øverst på siden, *i denne version ved vennen kun det halve*, og fortsæt, hvor du var, som om du allerede havde ordnet det. Gem den gamle scene i en mappe. Ting fra den mappe har det med at dukke op i kapitel tolv."
  },
  {
   "heading": "Når du er træt",
   "body": "Når du skriver, bruger du af det, du har set, hørt og tænkt på. Efter en eksamensuge, med en ny baby i huset eller efter fyrre sider på en måned kan spisekammeret ganske enkelt være tomt. Nogle kalder det kreativ udbrændthed. Så er det mest nyttige, du kan gøre for din historie, noget andet.\n\n- Læs noget, der ikke har noget med den at gøre.\n- Gå en tur uden høretelefoner, og lyt til, hvordan folk taler.\n- Lav noget med hænderne: lav mad, tegn, reparer en cykel.\n- Sov. Søvn løser flere knuder i en handling, end kaffe gør.\n\nSæt en dato på, hvis du er bange for ikke at komme tilbage. »Jeg åbner den på søndag og læser én side« er en plan.\n\nMary Shelleys idé kom efter en aften, hvor hun havde lyttet. Hun skrev, at man ikke opfinder ud af ingenting, men »ud af kaos«, af ting, der allerede er der.\n\nHvis det ikke kun gælder det at skrive, og intet har føltes godt i et par uger, så sig det til en, du stoler på, eller til en læge. Det er vigtigere end et kapitel."
  },
  {
   "heading": "Tilbage på ti minutter",
   "body": "Det her er til den aften, hvor du har en time, en kop te og ingen idé. Du kan lave om på det, som du vil.\n\n1. **To minutter.** Læs den sidste side, du skrev. Ret den ikke.\n2. **Et minut.** Skriv én linje til dig selv: *Nu vil nogen gerne ...*\n3. **Seks minutter.** Sæt et stopur, og skriv det, dårligt, med parenteser, hvor du har brug for dem. Hvis du mister tråden, så skriv »det, jeg mener, er«, og fortsæt.\n4. **Et minut.** Stop. Sæt streg under én ting, du kan lide, også selvom det kun er et ord. Skriv én linje om, hvad der kommer nu.\n\nVælg så. Har du lyst til at fortsætte, så fortsæt. Har du ikke, så har du skrevet i dag, og du ved, hvor du skal begynde i morgen.\n\nNogle aftener er de seks minutter ubrugelige, og det understregede ord er »lampe«. Det tæller. Og så, en anden aften, kigger du op, og teen er kold, og klokken er næsten midnat."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen nedenfor beder dig skrive den dårligste version af en scene. Lav din egen først, hvis du kan. Den her handler om to søstre på en togstation.\n\n> De står der. Det er TRIST. Hun siger noget i retning af lad være med at rejse, men ikke det, for det er kedeligt. Den anden er irriterende med de madder. Der er en fugl eller noget. Toget kommer [lyd]. Jeg ved ikke, hvordan jeg skal slutte. Hun har stadig madderne.\n\n**Hvilken linje er værd at gemme?** »Hun har stadig madderne.« Den blev skrevet ved et tilfælde, af en, der prøvede at stoppe.\n\n**Hvad der kom ud af den dagen efter:**\n\n> »Du bliver sulten ved andet stop,« sagde Mira. »Jeg har smurt tre. En af dem er med ost.«\n>\n> »Mira.«\n>\n> »Jeg ved godt, du siger, du ikke kan lide ost.«\n>\n> Dørene gik i. Mira vinkede, til der ikke var noget tog at vinke til, og så kiggede hun ned. Hun stod stadig med posen.\n\nIngen siger »lad være med at rejse«. Fuglen er også væk. Du kan ikke vælge, hvilken del af en dårlig kladde der viser sig at være den gode, og derfor skriver du det hele."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Læs den indledning, som Mary Shelley skrev til udgaven fra 1831, hvis den er med i din bog. Den er på et par sider og er en af de bedste beskrivelser af at sidde fast. Find så den »triste nat i november« i romanen, og se, hvor meget af bogen hun måtte finde på for at nå dertil.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "Den dårligst mulige version",
  "text": "Tag den scene, du sidder fast i. Har du ingen, så brug to personer på en togstation, hvor den ene skal rejse.\n\nSæt et stopur på ti minutter, og skriv den dårligste version, du kan. Stop ikke, og slet ikke. Det kaldes friskrivning. Sæt kantede parenteser om alt det, du ikke ved.\n\nNår tiden er gået, sætter du streg under én linje, der er værd at gemme. I morgen skriver du scenen igen, kun ud fra den linje.\n\nDu kan gøre det i en kladde på {{productName}}, hvor ingen ser den, før du publicerer.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Skriveblokering: find årsagen, og kom i gang igen",
  "description": "Hvad skriveblokering er, hvad den skyldes, og hvordan du kommer videre. Find din slags, og prøv en vej tilbage på ti minutter.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Schreibblockade überwinden: so kommst du wieder ins Schreiben
select pg_temp.publish_guide_translation('beating-writers-block', 'de', $json${
 "title": "Schreibblockade überwinden: so kommst du wieder ins Schreiben",
 "summary": "Finde heraus, woran es bei dir hängt, und mach dann den kleinsten Schritt, der dazu passt.",
 "subtitle": "Fünf Arten von Schreibblockade, wie Mary Shelley aus ihrer herausfand, eine Szene, die Schritt für Schritt wieder in Gang kommt, und ein Rückweg in zehn Minuten.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Eine Schreibblockade hast du, wenn du schreiben willst und nicht kannst, obwohl du Zeit hast. Meistens gibt es einen Grund, den du finden kannst: Du weißt nicht, wie es weitergeht, der nächste Schritt ist zu groß, du beurteilst jeden Satz, während er entsteht, oder du bist müde.\n\nWas gegen das eine hilft, kann das andere schlimmer machen. „Schreib einfach weiter“ ist ein guter Rat für jemanden, der zu früh urteilt, und ein schlechter für jemanden, der Schlaf braucht. Also musst du zuerst herausfinden, was bei dir los ist.\n\nEs passiert auch Leuten, die dreißig Bücher geschrieben haben. Darüber, ob du schreiben kannst, sagt es nichts.",
 "steps": [
  {
   "heading": "Woher kommt eine Schreibblockade? Finde deine Art",
   "body": "Öffne die Seite, auf der du aufgehört hast, und beende diesen Satz laut: *Ich komme nicht weiter, weil ...* Sag das Erste, was dir einfällt. Dann such es hier.\n\n- **„Ich weiß nicht, was sie als Nächstes tut.“** Dir fehlt eine Information. Geh zu *Stell der Geschichte eine Frage*.\n- **„Es ist so viel zu tun.“** Der Schritt ist zu groß. Geh zu *Mach den nächsten Schritt winzig*.\n- **„Es ist schlecht.“** Du schreibst und urteilst gleichzeitig. Geh zu *Schreib mit Absicht eine schlechte Fassung*.\n- **„Ich habe es viermal geschrieben, und es klappt immer noch nicht.“** Das Problem liegt vielleicht weiter vorn. Geh zu *Geh dahin zurück, wo es schiefging*.\n- **„Ich kann einfach nicht.“** Vielleicht bist du leer. Geh zu *Wenn du müde bist*.\n\nEs können auch zwei auf einmal sein. Fang mit dem an, was am meisten nach dir klingt, und lass den Rest für morgen.\n\nWenn nichts davon passt, schreib dein eigenes Satzende auf. Ein Problem mit einem Namen ist schon kleiner als eine weiße Seite."
  },
  {
   "heading": "Wie Mary Shelley wieder ins Schreiben kam",
   "body": "Im Sommer 1816 war Mary Shelley 18 und wohnte an einem See in der Schweiz. Es regnete tagelang, und jemand schlug vor, dass jeder eine Gespenstergeschichte schreiben sollte. Die anderen fingen an. Ihr fiel nichts ein. Jahre später erzählte sie davon in ihrer Einleitung zu [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Ist dir eine Geschichte eingefallen?*, fragte man mich jeden Morgen, und jeden Morgen musste ich beschämt mit Nein antworten.\n\nDann hörte sie bei einem langen Gespräch über Wissenschaft zu und darüber, ob man Leben erschaffen könne. In jener Nacht, halb im Schlaf, sah sie einen Studenten neben dem Wesen knien, das er zusammengesetzt hatte, und sie erschrak zutiefst. Am Morgen hatte sie ihre Idee.\n\n> Was mich erschreckt hat, wird auch andere erschrecken; ich brauche nur das Gespenst zu beschreiben, das um Mitternacht an meinem Kissen stand.\n\nZwei Dinge daran nützen auch uns.\n\n- **Sie war nicht leer, sie wartete auf das Falsche.** Sie hatte versucht, *eine Geschichte* zu erfinden. Was kam, war ein einziges Bild und ein starkes Gefühl. Das reichte für den Anfang.\n- **Sie fing nicht am Anfang an.** Die Worte, die sie an dem Tag schrieb, waren „Es war in einer trüben Novembernacht“. Im fertigen Roman kommen sie erst ein gutes Stück weiter hinten, wenn das Geschöpf die Augen öffnet. Sie schrieb den Teil, den sie sehen konnte, und baute den Weg dorthin später."
  },
  {
   "heading": "Stell der Geschichte eine Frage",
   "body": "Wenn du nicht weißt, wie es weitergeht, hilft mehr Druck selten, denn die Antwort steckt nicht im Satz. Sie steckt in etwas, das du noch nicht entschieden hast. Hör also auf, an der Szene zu schreiben, und befrag sie.\n\nHier steht Milo vor einem Laden, in dem die Gitarre seines Bruders zum Verkauf steht. Er hat sie verkauft, und sein Bruder weiß nichts davon. Wer das schreibt, hängt seit einer Woche an dieser Zeile.\n\n> Milo ging hinein.\n\nProbier diese vier Fragen.\n\n- **Was will die andere Person?** Die Besitzerin will die Gitarre heute verkaufen, weil die Miete fällig ist.\n- **Womit rechnet Milo, und was passiert stattdessen?** Er rechnet nicht damit, erkannt zu werden. Sie weiß sofort, wer er ist.\n- **Welche Frage soll ihm bloß niemand stellen?** Warum er sie verkauft hat.\n- **Was, wenn jemand Nein sagt?** Sie legt ihm die Gitarre nicht zurück, nicht einmal bis morgen.\n\nJetzt gibt es eine Szene, und sie kam von der Ladenbesitzerin, an die wir gar nicht gedacht hatten.\n\n> „Ach, du bist’s“, sagte die Besitzerin. „Hast du diesmal den Koffer dabei?“\n\nDas fehlende Stück findet sich oft bei der Person, um die du dich nicht gekümmert hast. Wenn du deine Hauptfigur fragst und keine Antwort bekommst, frag jemand anderen im Raum."
  },
  {
   "heading": "Mach den nächsten Schritt winzig",
   "body": "„Kapitel sechs fertig schreiben“ kannst du heute Abend nicht. „Milo von der Tür zur Theke bringen“ schon.\n\nNimm das Große und teile es, bis du bei einem Stück ankommst, bei dem du denkst: Na gut, *das* könnte ich.\n\n- Kapitel sechs fertig schreiben.\n- Die Szene im Laden schreiben.\n- Schreiben, was die Besitzerin sagt, als sie ihn sieht.\n- Ihren ersten Satz schreiben.\n\nSchreib nur das Letzte auf der Liste. Danach darfst du aufhören. An den meisten Tagen tust du es nicht, weil die zweite Zeile viel leichter ist als die erste.\n\nAuf {{productName}} hat jedes Kapitel einen Plan neben sich, den nur du siehst. Wähl unter „Szenen“ den Knopf „Szene hinzufügen“ und gib der nächsten Szene einen Titel. „Besitzerin erkennt ihn“ reicht. Füg noch zwei hinzu, wenn du sie siehst, und geh nicht weiter, als du sehen kannst. Schalte dann „Ablenkungsfrei schreiben“ ein, das den Rest der Seite wegräumt, und schreib nur die erste. Ein Klebezettel am Rand des Laptops wirkt genauso, eine geschlossene Tür auch.\n\nEs hilft auch, aufzuhören, solange du noch weißt, was kommt, sogar mitten im Satz. Morgen fängst du damit an, ihn zu beenden."
  },
  {
   "heading": "Schreib mit Absicht eine schlechte Fassung",
   "body": "Schreiben und Urteilen brauchen verschiedene Stimmungen. Machst du beides zugleich, gewinnt der Richter, denn es ist immer leichter, den Fehler in einem Satz zu sehen, als den nächsten zu schreiben. Diesen Richter nennt man auch den inneren Kritiker.\n\nGib dem Richter also heute Abend frei. Schreib die Fassung, die du niemandem zeigen würdest, und setz eckige Klammern, wo du etwas nicht weißt.\n\n> Milo geht rein. Der Laden riecht nach [irgendwas Altem]. Die Besitzerin sagt [was Gemeines, aber Lustiges]. Er tut so, als würde er sich [was anderes] ansehen, er kann nicht gut so tun. Sie nennt einen Preis, und der ist [viel zu hoch]. HIER SOLLTE ER GEHEN, ABER ER GEHT NICHT, warum??\n\nDas ist nicht gut, und es ist eine ganze Szene. Sie hat einen Anfang, einen Witz, einen Preis und ein Problem, und die Frage in Großbuchstaben ist das Beste daran. Am nächsten Tag könnte das daraus werden.\n\n> Im Laden roch es nach Kerzen und nassem Hund.\n>\n> „Du schon wieder“, sagte die Besitzerin. „Kaufst du heute was, oder hauchst du nur die Scheibe an?“\n>\n> Milo nahm eine Lampe in die Hand und betrachtete sie genau. Sie hatte keinen Stecker.\n\nMit den Klammern ging es weiter, vorbei an allem, was noch offen war. Jede ließ sich später in einer Minute füllen, und jede hätte den ganzen Abend kosten können.\n\nNiemand sieht einen Entwurf, bis du ihn veröffentlichst. Im Stillen darfst du furchtbar schreiben. Das tun alle."
  },
  {
   "heading": "Finde die Regel, der du gehorchst",
   "body": "1980 veröffentlichte ein Lehrer namens Mike Rose eine Studie über zehn Studierende. Die Hälfte blieb beim Schreiben oft stecken, die andere Hälfte nicht. Die mit der Blockade schrieben nicht schlechter. Sie hielten sich an strengere Regeln, zum Beispiel: „Der erste Absatz muss perfekt sein, bevor ich weiterschreibe.“ Die anderen hatten auch Regeln und brachen sie, wenn sie im Weg waren.\n\nSchau dir an, was du glaubst, tun zu *müssen*. Ein paar häufige Regeln:\n\n- Ich muss der Reihe nach schreiben.\n- Ich muss jeden Tag schreiben.\n- Ich muss zuerst das Ende kennen.\n- Ich brauche ein ruhiges Zimmer und zwei freie Stunden.\n- Der erste Satz muss großartig sein.\n\nJede davon hat schon jemandem geholfen. Wenn eine zwischen dir und der Seite steht, brich sie einen Abend lang und schau, was passiert. Schreib das Ende zuerst oder zehn Minuten im Bus.\n\nDas gilt auch für Schreibratgeber, diesen hier eingeschlossen."
  },
  {
   "heading": "Geh dahin zurück, wo es schiefging",
   "body": "Manchmal steckst du fest, weil ein Teil von dir etwas gemerkt hat. Die Szene will nicht, und der Grund liegt zwei Kapitel weiter vorn.\n\nLies von der Stelle, an der du aufgehört hast, rückwärts, eine Szene nach der anderen, und frag: *Hat es mich hier noch interessiert?* Wenn du zu einer Szene kommst, bei der die Antwort Ja ist, sieh dir die direkt danach an. Dort stimmt meistens etwas nicht ganz. Das hier kommt oft vor.\n\n- **Jemand hat getan, was die Handlung brauchte,** und nicht, was dieser Mensch tun würde.\n- **Ein Problem war zu leicht gelöst,** also gibt es nichts mehr, wogegen man sich stemmen kann.\n- **Ein Geheimnis kam zu früh heraus,** und jetzt sind alle nur noch höflich.\n\nMilos Szene steckt vielleicht fest, weil er ein Kapitel vorher seinem besten Freund alles erzählt hat. Der Freund hat ihm verziehen, und der Druck war weg. Wenn der Freund nur die Hälfte erfährt, hat die Szene im Laden etwas zu tun.\n\nDu musst heute nicht alles neu schreiben. Schreib eine Zeile oben auf die Seite, *in dieser Fassung weiß der Freund nur die Hälfte*, und mach da weiter, wo du warst, als wäre es schon repariert. Heb die alte Szene in einem Ordner auf. Was in diesem Ordner liegt, taucht gern in Kapitel zwölf wieder auf."
  },
  {
   "heading": "Wenn du müde bist",
   "body": "Schreiben verbraucht, was du gesehen, gehört und gedacht hast. Nach einer Prüfungswoche, mit einem neuen Baby im Haus oder nach vierzig Seiten in einem Monat ist die Speisekammer vielleicht einfach leer. Manche nennen das kreative Erschöpfung. Dann ist das Nützlichste, was du für deine Geschichte tun kannst, etwas anderes.\n\n- Lies etwas, das nichts mit ihr zu tun hat.\n- Geh ohne Kopfhörer spazieren und hör zu, wie Leute reden.\n- Mach etwas mit den Händen: kochen, zeichnen, ein Fahrrad reparieren.\n- Schlaf. Schlaf löst mehr Handlungsprobleme als Kaffee.\n\nSetz dir ein Datum, wenn du Angst hast, nicht zurückzukommen. „Am Sonntag mache ich sie auf und lese eine Seite“ ist ein Plan.\n\nMary Shelleys Idee kam nach einem Abend, an dem sie zugehört hatte. Sie schrieb, dass wir nicht aus dem Nichts erfinden, sondern „aus dem Chaos“, aus Dingen, die schon da sind.\n\nWenn es nicht nur ums Schreiben geht und sich seit ein paar Wochen nichts mehr gut anfühlt, sag es bitte jemandem, dem du vertraust, oder sprich mit einem Arzt oder einer Ärztin. Das ist wichtiger als ein Kapitel."
  },
  {
   "heading": "In zehn Minuten zurück ins Schreiben",
   "body": "Das hier ist für den Abend, an dem du eine Stunde hast, eine Tasse Tee und keine Idee. Du kannst alles daran ändern.\n\n1. **Zwei Minuten.** Lies die letzte Seite, die du geschrieben hast. Verbessere nichts.\n2. **Eine Minute.** Schreib eine Zeile für dich: *Als Nächstes will jemand ...*\n3. **Sechs Minuten.** Stell einen Wecker und schreib das, schlecht, mit Klammern, wo du sie brauchst. Wenn du den Faden verlierst, schreib „ich meine eigentlich“ und mach weiter.\n4. **Eine Minute.** Hör auf. Unterstreich eine Sache, die dir gefällt, und sei es ein einziges Wort. Schreib eine Zeile dazu, was als Nächstes kommt.\n\nDann entscheide. Wenn du weiterschreiben willst, schreib weiter. Wenn nicht, hast du heute geschrieben und weißt, wo du morgen anfängst.\n\nAn manchen Abenden sind die sechs Minuten nutzlos, und das unterstrichene Wort heißt „Lampe“. Das zählt. Und an irgendeinem anderen Abend schaust du auf, der Tee ist kalt, und es ist fast Mitternacht."
  },
  {
   "heading": "Eine mögliche Lösung der Übung",
   "body": "Die Übung unten bittet dich, die schlechteste Fassung einer Szene zu schreiben. Mach zuerst deine eigene, wenn du kannst. Diese hier handelt von zwei Schwestern am Bahnhof.\n\n> Sie stehen da. Es ist TRAURIG. Sie sagt so was wie fahr nicht, aber nicht das, weil das langweilig ist. Die andere nervt mit den Broten. Da ist ein Vogel oder so. Der Zug kommt [Geräusch]. Ich weiß nicht, wie ich das beenden soll. Sie hat immer noch die Brote.\n\n**Welche Zeile lohnt sich?** „Sie hat immer noch die Brote.“ Sie entstand zufällig, als jemand versuchte aufzuhören.\n\n**Was am nächsten Tag daraus wurde:**\n\n> „Du hast bestimmt schon an der zweiten Station Hunger“, sagte Mira. „Ich habe drei gemacht. Eins ist mit Käse.“\n>\n> „Mira.“\n>\n> „Ich weiß, du sagst, du magst keinen Käse.“\n>\n> Die Türen gingen zu. Mira winkte, bis kein Zug mehr da war, dem man winken konnte, und dann sah sie nach unten. Sie hielt immer noch die Tüte in der Hand.\n\nNiemand sagt „fahr nicht“. Der Vogel ist auch weg. Du kannst dir nicht aussuchen, welcher Teil eines schlechten Entwurfs sich als der gute entpuppt, und deshalb schreibst du alles."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Lies die Einleitung, die Mary Shelley für die Ausgabe von 1831 geschrieben hat, falls sie in deinem Buch steht. Sie ist ein paar Seiten lang und beschreibt das Feststecken so gut wie kaum ein anderer Text. Such dann die „trübe Novembernacht“ im Roman und schau, wie viel vom Buch sie erfinden musste, um dorthin zu kommen.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "Die schlechteste Fassung, die geht",
  "text": "Nimm die Szene, an der du hängst. Wenn du keine hast, nimm zwei Menschen am Bahnhof, und einer von ihnen fährt weg.\n\nStell einen Wecker auf zehn Minuten und schreib die schlechteste Fassung, die du hinbekommst. Hör nicht auf und lösch nichts. Das nennt man Freewriting. Setz eckige Klammern um alles, was du nicht weißt.\n\nWenn der Wecker klingelt, unterstreich eine Zeile, die sich lohnt. Morgen schreibst du die Szene neu, nur von dieser Zeile aus.\n\nDu kannst das in einem Entwurf auf {{productName}} machen, wo ihn niemand sieht, bis du ihn veröffentlichst.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Schreibblockade überwinden: Ursache finden und weiterschreiben",
  "description": "Was eine Schreibblockade ist, woher sie kommt und wie du sie überwindest. Finde deine Art und probier einen Rückweg in zehn Minuten.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Le syndrome de la page blanche : comment en sortir
select pg_temp.publish_guide_translation('beating-writers-block', 'fr', $json${
 "title": "Le syndrome de la page blanche : comment en sortir",
 "summary": "Trouve quel genre de blocage tu as, puis fais le plus petit pas qui lui convient.",
 "subtitle": "Cinq genres de blocage, comment Mary Shelley est sortie du sien, une scène relancée pas à pas et dix minutes pour s’y remettre.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Le syndrome de la page blanche, c’est quand tu veux écrire et que tu n’y arrives pas, alors que tu as le temps. Il y a presque toujours une cause que tu peux trouver : tu ne sais pas ce qui se passe ensuite, le prochain pas est trop grand, tu juges chaque phrase dès qu’elle arrive, ou la fatigue est là.\n\nCe qui soigne l’un peut aggraver l’autre. « Continue d’écrire, c’est tout » est un bon conseil pour quelqu’un qui juge trop tôt, et un mauvais conseil pour quelqu’un qui a besoin de sommeil. Il faut donc commencer par trouver lequel tu as.\n\nÇa arrive à des gens qui ont écrit trente livres. Ça ne dit rien de ton talent.",
 "steps": [
  {
   "heading": "D’où vient le blocage ? Trouve le tien",
   "body": "Ouvre la page où le texte s’arrête et termine cette phrase à voix haute : *Je n’arrive pas à continuer parce que…* Dis la première chose qui vient. Puis cherche-la ici.\n\n- **« Je ne sais pas ce qu’elle fait ensuite. »** Il te manque une information. Va à *Pose une question à l’histoire*.\n- **« Il y a tellement à faire. »** Le pas est trop grand. Va à *Fais un pas minuscule*.\n- **« C’est mauvais. »** Tu écris et tu juges en même temps. Va à *Écris exprès une mauvaise version*.\n- **« Je l’ai écrite quatre fois et ça ne marche toujours pas. »** Le problème est peut-être plus haut. Va à *Reviens là où ça s’est gâté*.\n- **« Je n’y arrive pas, c’est tout. »** Tu es peut-être à sec. Va à *Quand la fatigue est là*.\n\nTu peux en avoir deux à la fois. Commence par celui qui te ressemble le plus et garde les autres pour demain.\n\nSi aucun ne convient, note ta propre fin de phrase. Un problème qui a un nom est déjà plus petit qu’une page blanche."
  },
  {
   "heading": "Comment Mary Shelley s’est débloquée",
   "body": "À l’été 1816, Mary Shelley avait 18 ans et logeait près d’un lac, en Suisse. Il pleuvait depuis des jours, et quelqu’un proposa que chacun écrive une histoire de fantômes. Les autres s’y mirent. Elle ne trouvait rien. Des années plus tard, elle l’a raconté dans son introduction à [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *As-tu trouvé une histoire ?* me demandait-on chaque matin, et chaque matin j’étais forcée de répondre, à ma grande honte, que non.\n\nPuis elle écouta une longue conversation sur la science et sur la possibilité de créer la vie. Cette nuit-là, à moitié endormie, elle vit un étudiant à genoux près de la chose qu’il avait assemblée, et elle fut terrifiée. Au matin, elle avait son idée.\n\n> Ce qui m’a terrifiée en terrifiera d’autres ; je n’ai qu’à décrire le spectre qui a hanté mon oreiller à minuit.\n\nDeux choses là-dedans nous servent aussi.\n\n- **Elle n’était pas vide, elle attendait autre chose que ce qu’il fallait.** Elle essayait d’inventer *une histoire*. Ce qui est venu, c’est une image et une émotion forte. Ça suffisait pour commencer.\n- **Elle n’a pas commencé par le début.** Les mots écrits ce jour-là étaient : « C’était par une lugubre nuit de novembre ». Dans le roman terminé, ils arrivent bien plus loin, quand la créature ouvre les yeux. Elle a écrit la partie qu’elle voyait et a construit ensuite le chemin pour y arriver."
  },
  {
   "heading": "Pose une question à l’histoire",
   "body": "Quand tu ne sais pas ce qui se passe ensuite, forcer n’aide pas beaucoup, parce que la réponse n’est pas dans la phrase. Elle est dans une chose que tu n’as pas encore décidée. Alors arrête d’écrire la scène et interroge-la.\n\nIci, Milo est devant une boutique où la guitare de son frère est à vendre. C’est lui qui l’a vendue, et son frère n’en sait rien. L’histoire est bloquée sur cette ligne depuis une semaine.\n\n> Milo entra.\n\nEssaie ces quatre questions.\n\n- **Que veut l’autre personne ?** La patronne veut vendre la guitare aujourd’hui, parce qu’elle doit payer son loyer.\n- **À quoi Milo s’attend-il, et qu’est-ce qui arrive à la place ?** Il pense qu’on ne le reconnaîtra pas. Elle le reconnaît tout de suite.\n- **Quelle question espère-t-il ne pas entendre ?** Pourquoi il l’a vendue.\n- **Et si quelqu’un disait non ?** Elle ne veut pas la lui garder, même pas jusqu’à demain.\n\nMaintenant il y a une scène, et elle vient de la patronne, à qui on n’avait pas pensé du tout.\n\n> — Ah, c’est toi, dit la patronne. Tu as apporté l’étui, cette fois ?\n\nLa pièce qui manque est souvent chez la personne que tu as négligée. Si tu interroges ton personnage principal et qu’il ne répond pas, interroge quelqu’un d’autre dans la pièce."
  },
  {
   "heading": "Fais un pas minuscule",
   "body": "« Finir le chapitre six », tu ne peux pas le faire ce soir. « Amener Milo de la porte au comptoir », si.\n\nPrends la grande chose et coupe-la jusqu’à tomber sur un morceau qui te fait dire : bon, *ça*, je pourrais.\n\n- Finir le chapitre six.\n- Écrire la scène dans la boutique.\n- Écrire ce que dit la patronne en le voyant.\n- Écrire sa première réplique.\n\nÉcris la dernière de la liste. Tu as le droit de t’arrêter là. La plupart du temps, tu ne le feras pas, parce que la deuxième ligne est bien plus facile que la première.\n\nSur {{productName}}, chaque chapitre a son plan à côté de lui, que personne d’autre ne voit. Sous « Scènes », choisis « Ajouter la scène » et donne un titre à la prochaine. « La patronne le reconnaît » suffit. Ajoutes-en deux autres si tu les vois, et ne va pas plus loin que ce que tu vois. Active ensuite le « Mode concentration », qui range le reste de la page, et n’écris que la première. Un pense-bête collé au bord de l’ordinateur a le même effet, une porte fermée aussi.\n\nC’est bien aussi de s’arrêter quand tu sais encore ce qui vient, même au milieu d’une phrase. Demain, tu commenceras par la finir."
  },
  {
   "heading": "Écris exprès une mauvaise version",
   "body": "Écrire et juger ne demandent pas la même humeur. Si tu fais les deux à la fois, c’est le juge qui gagne, parce qu’il est toujours plus facile de voir ce qui cloche dans une phrase que de faire la suivante. Ce juge, on l’appelle souvent le critique intérieur.\n\nAlors donne-lui sa soirée. Écris la version que tu ne montrerais à personne et mets des crochets quand tu ne sais pas.\n\n> Milo entre. La boutique sent [un truc vieux]. La patronne dit [un truc méchant mais drôle]. Il fait semblant de regarder [autre chose], il fait très mal semblant. Elle dit un prix et c’est [beaucoup trop]. IL DEVRAIT PARTIR LÀ MAIS IL NE PART PAS, pourquoi ??\n\nCe n’est pas bon, et c’est une scène entière. Elle a un début, une blague, un prix et un problème, et la question en majuscules est ce qu’elle a de mieux. Le lendemain, elle pourrait donner ça.\n\n> La boutique sentait la bougie et le chien mouillé.\n>\n> — Encore toi, dit la patronne. Tu achètes, aujourd’hui, ou tu viens juste faire de la buée sur la vitre ?\n>\n> Milo prit une lampe et l’examina. Elle n’avait pas de prise.\n\nGrâce aux crochets, on avance malgré tout ce qu’on ne sait pas. Chacun prend une minute à remplir plus tard, et n’importe lequel aurait pu coûter la soirée.\n\nPersonne ne voit un brouillon tant que tu ne décides pas de le publier. En privé, tu as le droit d’écrire très mal. Tout le monde le fait."
  },
  {
   "heading": "Trouve la règle à laquelle tu obéis",
   "body": "En 1980, un enseignant du nom de Mike Rose a publié une étude sur dix étudiants. La moitié d’entre eux se bloquaient souvent en écrivant, l’autre moitié non. Ceux qui se bloquaient n’écrivaient pas moins bien. Ils suivaient des règles plus strictes, comme « le premier paragraphe doit être parfait avant que je continue ». Les autres aussi avaient des règles, et les laissaient tomber quand elles gênaient.\n\nRegarde ce que tu crois *devoir* faire. En voici quelques-unes qu’on entend souvent :\n\n- Je dois écrire dans l’ordre.\n- Je dois écrire tous les jours.\n- Je dois d’abord connaître la fin.\n- Il me faut une pièce calme et deux heures libres.\n- La première phrase doit être géniale.\n\nChacune a déjà aidé quelqu’un. Si l’une d’elles se met entre toi et la page, oublie-la pour un soir et regarde ce qui se passe. Écris la fin d’abord, ou dix minutes dans le bus.\n\nÇa vaut aussi pour les guides d’écriture, y compris celui-ci."
  },
  {
   "heading": "Reviens là où ça s’est gâté",
   "body": "Parfois tu bloques parce qu’une partie de toi a remarqué quelque chose. La scène ne veut pas, et la raison est deux chapitres plus haut.\n\nRemonte à partir de l’endroit où ça coince, une scène à la fois, et demande-toi : *est-ce que ça m’intéressait encore, là ?* Quand tu arrives à une scène où la réponse est oui, regarde celle qui vient juste après. En général, quelque chose y sonne un peu faux. Voici ce qu’on trouve souvent.\n\n- **Quelqu’un a fait ce dont l’intrigue avait besoin,** et pas ce que cette personne aurait fait.\n- **Un problème a disparu trop facilement,** alors il n’y a plus rien contre quoi lutter.\n- **Un secret s’est su trop tôt,** et maintenant tout le monde est simplement poli.\n\nLa scène de Milo est peut-être bloquée parce que, un chapitre plus tôt, il a tout raconté à son meilleur ami. L’ami lui a pardonné, et la pression est retombée. Si l’ami n’en apprend que la moitié, la scène de la boutique a de quoi faire.\n\nTu n’as pas besoin de tout réécrire aujourd’hui. Écris une ligne en haut de la page, *dans cette version, son ami n’en sait que la moitié*, et reprends où tu en étais, comme si c’était déjà réparé. Garde l’ancienne scène dans un dossier. Ce qui dort dans ce dossier a tendance à ressortir au chapitre douze."
  },
  {
   "heading": "Quand la fatigue est là",
   "body": "Écrire consomme ce que tu as vu, entendu et pensé. Après une semaine d’examens, avec un nouveau bébé à la maison ou au bout de quarante pages en un mois, il n’y a peut-être tout simplement plus rien dans le placard. Certains appellent ça l’épuisement créatif. Alors, le plus utile pour ton histoire, c’est de faire autre chose.\n\n- Lis quelque chose qui n’a rien à voir avec elle.\n- Marche sans écouteurs et écoute comment les gens parlent.\n- Fais quelque chose de tes mains : cuisine, dessine, répare un vélo.\n- Dors. Le sommeil résout plus d’intrigues que le café.\n\nFixe une date si tu as peur de ne pas revenir. « Je l’ouvre dimanche et je lis une page », c’est un plan.\n\nL’idée de Mary Shelley est venue après une soirée passée à écouter. Elle a écrit qu’on n’invente pas à partir de rien, mais « à partir du chaos », avec des matériaux qui sont déjà là.\n\nSi ce n’est pas seulement l’écriture, et que rien ne te fait plus plaisir depuis une ou deux semaines, parles-en à quelqu’un de confiance ou à un médecin. Ça compte plus qu’un chapitre."
  },
  {
   "heading": "Dix minutes pour s’y remettre",
   "body": "C’est pour le soir où tu as une heure, une tasse de thé et aucune idée. Tu peux en changer ce que tu veux.\n\n1. **Deux minutes.** Lis la dernière page que tu as écrite. Ne la corrige pas.\n2. **Une minute.** Écris une ligne pour toi : *ensuite, quelqu’un veut…*\n3. **Six minutes.** Lance un minuteur et écris ça, mal, avec des crochets si tu en as besoin. Si tu perds le fil, écris « ce que je veux dire, c’est » et continue.\n4. **Une minute.** Arrête-toi. Souligne une chose qui te plaît, même un seul mot. Écris une ligne sur ce qui vient ensuite.\n\nPuis choisis. Si tu as envie de continuer, continue. Sinon, tu as écrit aujourd’hui, et tu sais par où commencer demain.\n\nCertains soirs, les six minutes ne vaudront rien et le mot souligné sera « lampe ». Ça compte. Et puis, un autre soir, tu lèves les yeux, le thé est froid et il est presque minuit."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande d’écrire la pire version d’une scène. Fais d’abord la tienne, si tu peux. Celle-ci parle de deux sœurs dans une gare.\n\n> Elles sont là, debout. C’est TRISTE. Elle dit un truc genre ne pars pas mais pas ça parce que c’est nul. L’autre est pénible avec les sandwichs. Il y a un oiseau ou je ne sais quoi. Le train arrive [bruit]. Je ne sais pas comment finir. Elle a encore les sandwichs.\n\n**Quelle ligne vaut la peine d’être gardée ?** « Elle a encore les sandwichs. » Elle a été écrite par hasard, par quelqu’un qui essayait de s’arrêter.\n\n**Ce qu’elle a donné le lendemain :**\n\n> — Tu auras faim dès le deuxième arrêt, dit Mira. J’en ai fait trois. Il y en a un au fromage.\n>\n> — Mira.\n>\n> — Je sais, tu dis que tu n’aimes pas le fromage.\n>\n> Les portes se fermèrent. Mira fit signe de la main jusqu’à ce qu’il n’y ait plus de train, puis elle baissa les yeux. Elle tenait toujours le sac.\n\nPersonne ne dit « ne pars pas ». L’oiseau aussi a disparu. On ne peut pas choisir quelle partie d’un mauvais brouillon se révélera la bonne, et c’est pour ça qu’on l’écrit en entier."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Lis l’introduction que Mary Shelley a écrite pour l’édition de 1831, si ton exemplaire la contient. Elle fait quelques pages, et peu de textes décrivent aussi bien le blocage. Cherche ensuite la « lugubre nuit de novembre » dans le roman, et regarde tout ce qu’elle a dû inventer pour y arriver.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "La pire version possible",
  "text": "Prends la scène qui te bloque. Si tu n’en as pas, prends deux personnes dans une gare, dont l’une s’en va.\n\nRègle un minuteur sur dix minutes et écris la pire version possible. Ne t’arrête pas et n’efface rien. Ça s’appelle l’écriture libre. Mets entre crochets tout ce que tu ne sais pas.\n\nQuand ça sonne, souligne une ligne qui vaut la peine d’être gardée. Demain, réécris la scène à partir de cette seule ligne.\n\nTu peux le faire dans un brouillon sur {{productName}}, où personne ne le voit tant que tu ne publies pas.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Syndrome de la page blanche : trouver la cause et en sortir",
  "description": "Ce qu’est le syndrome de la page blanche, d’où il vient et comment en sortir. Trouve ton blocage et essaie dix minutes pour t’y remettre.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Bloqueo del escritor: cómo superarlo
select pg_temp.publish_guide_translation('beating-writers-block', 'es', $json${
 "title": "Bloqueo del escritor: cómo superarlo",
 "summary": "Averigua qué clase de bloqueo tienes y luego da el paso más pequeño que le sirva.",
 "subtitle": "Cinco clases de bloqueo, cómo salió Mary Shelley del suyo, una escena que vuelve a arrancar paso a paso y diez minutos para volver a escribir.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "El bloqueo del escritor es cuando quieres escribir y no puedes, aunque tengas tiempo. Casi siempre tiene una causa que puedes encontrar: no sabes qué pasa después, el siguiente paso es demasiado grande, juzgas cada frase según sale o te pesa el cansancio.\n\nLo que cura uno puede empeorar otro. “Sigue escribiendo y ya” es un buen consejo para quien juzga demasiado pronto, y un mal consejo para quien necesita dormir. Así que lo primero es averiguar cuál tienes.\n\nLe pasa a gente que ha escrito treinta libros. No dice nada sobre tu talento.",
 "steps": [
  {
   "heading": "¿De dónde viene el bloqueo? Encuentra el tuyo",
   "body": "Abre la página donde te quedaste y termina esta frase en voz alta: *No puedo seguir porque...* Di lo primero que te venga. Luego búscalo aquí.\n\n- **“No sé qué hace ella ahora.”** Te falta información. Ve a *Hazle una pregunta a la historia*.\n- **“Hay muchísimo que hacer.”** El paso es demasiado grande. Ve a *Haz diminuto el siguiente paso*.\n- **“Es malo.”** Estás escribiendo y juzgando a la vez. Ve a *Escribe a propósito una versión mala*.\n- **“Lo he escrito cuatro veces y sigue sin funcionar.”** Puede que el problema esté más atrás. Ve a *Vuelve al punto donde se torció*.\n- **“No puedo y ya está.”** Quizá tengas el tanque vacío. Ve a *Cuando hay cansancio*.\n\nPuedes tener dos a la vez. Empieza por el que más se parezca a ti y deja los demás para mañana.\n\nSi ninguno encaja, apunta tu propio final de la frase. Un problema con nombre ya es más pequeño que una página en blanco."
  },
  {
   "heading": "Cómo se desbloqueó Mary Shelley",
   "body": "En el verano de 1816, Mary Shelley tenía 18 años y se alojaba junto a un lago de Suiza. Llovió durante días, y alguien propuso que cada uno escribiera una historia de fantasmas. Los demás empezaron. A ella no se le ocurría nada. Años después lo contó en su introducción a [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *¿Has pensado ya una historia?*, me preguntaban cada mañana, y cada mañana tenía que responder, avergonzada, que no.\n\nEntonces escuchó una larga conversación sobre la ciencia y sobre si se podía crear vida. Aquella noche, medio dormida, vio a un estudiante de rodillas junto a la cosa que había armado, y se aterró. Por la mañana tenía su idea.\n\n> Lo que me aterró a mí aterrará a otros; solo tengo que describir el espectro que rondó mi almohada a medianoche.\n\nDos cosas de aquí nos sirven a los demás.\n\n- **No estaba vacía, esperaba lo que no era.** Había intentado inventar *una historia*. Lo que llegó fue una imagen y un sentimiento fuerte. Con eso bastó para empezar.\n- **No empezó por el principio.** Las palabras que escribió aquel día fueron “Era una noche lúgubre de noviembre”. En la novela terminada aparecen bastante más adelante, cuando la criatura abre los ojos. Escribió la parte que podía ver y construyó después el camino hasta ella."
  },
  {
   "heading": "Hazle una pregunta a la historia",
   "body": "Cuando no sabes qué pasa después, empujar más fuerte rara vez ayuda, porque la respuesta no está en la frase. Está en algo que todavía no has decidido. Así que deja de escribir la escena y entrevístala.\n\nAquí, Milo está delante de una tienda donde se vende la guitarra de su hermano. La vendió él, y su hermano no lo sabe. Quien escribe lleva una semana sin pasar de esta línea.\n\n> Milo entró.\n\nPrueba con estas cuatro preguntas.\n\n- **¿Qué quiere la otra persona?** La dueña quiere venderla hoy, porque tiene que pagar el alquiler.\n- **¿Qué espera Milo que ocurra, y qué ocurre en su lugar?** Cree que no lo van a reconocer. Ella sabe quién es al instante.\n- **¿Qué desea él que nadie pregunte?** Por qué la vendió.\n- **¿Y si alguien dijera que no?** Ella no se la guarda, ni siquiera hasta mañana.\n\nAhora hay una escena, y salió de la dueña de la tienda, en la que no habíamos pensado para nada.\n\n> —Ah, eres tú —dijo la dueña—. ¿Esta vez has traído el estuche?\n\nLa pieza que falta suele estar en la persona a la que no has hecho caso. Si le preguntas a tu personaje principal y no contesta, pregúntale a otra persona del lugar."
  },
  {
   "heading": "Haz diminuto el siguiente paso",
   "body": "“Terminar el capítulo seis” no es algo que puedas hacer esta noche. “Llevar a Milo de la puerta al mostrador” sí.\n\nToma lo grande y córtalo hasta llegar a un trozo que te haga pensar: bueno, *eso* sí podría.\n\n- Terminar el capítulo seis.\n- Escribir la escena de la tienda.\n- Escribir lo que dice la dueña cuando lo ve.\n- Escribir la primera frase de ella.\n\nEscribe la última. Puedes parar ahí. Casi ningún día lo harás, porque la segunda línea es mucho más fácil que la primera.\n\nEn {{productName}}, cada capítulo tiene al lado un plan que solo ves tú. En “Escenas”, elige “Agregar la escena” y ponle título a la siguiente. “La dueña lo reconoce” es suficiente. Agrega dos más si las ves, y no vayas más allá de lo que ves. Luego activa el “Modo concentración”, que aparta el resto de la página, y escribe solo la primera. Una nota adhesiva en el borde de la computadora tiene el mismo efecto, y cerrar la puerta también.\n\nTambién ayuda parar cuando todavía sabes lo que viene, incluso a mitad de una frase. Mañana empiezas por terminarla."
  },
  {
   "heading": "Escribe a propósito una versión mala",
   "body": "Escribir y juzgar piden estados de ánimo distintos. Si haces las dos cosas a la vez, gana el juez, porque siempre es más fácil ver qué falla en una frase que hacer la siguiente. A ese juez se le suele llamar el crítico interior.\n\nAsí que dale la noche libre. Escribe la versión que nunca le enseñarías a nadie y deja corchetes donde no sepas algo.\n\n> Milo entra. La tienda huele a [algo viejo]. La dueña dice [algo cruel pero gracioso]. Él hace como que mira [otra cosa], disimula fatal. Ella dice un precio y es [muchísimo]. AQUÍ DEBERÍA IRSE PERO NO SE VA, ¿¿por qué??\n\nEsto no es bueno, y es una escena entera. Tiene un principio, un chiste, un precio y un problema, y la pregunta en mayúsculas es lo mejor que tiene. Al día siguiente podría convertirse en esto.\n\n> La tienda olía a velas y a perro mojado.\n>\n> —Otra vez tú —dijo la dueña—. ¿Hoy compras algo, o solo vienes a empañar el cristal?\n>\n> Milo tomó una lámpara y la estudió. No tenía enchufe.\n\nLos corchetes permiten seguir adelante a pesar de todo lo que no se sabe. Cada uno se llena después en un minuto, y cualquiera de ellos podría haber costado la noche entera.\n\nNadie ve un borrador hasta que tú decides publicarlo. En privado puedes escribir fatal. Todo el mundo lo hace."
  },
  {
   "heading": "Encuentra la regla a la que obedeces",
   "body": "En 1980, un profesor llamado Mike Rose publicó un estudio sobre diez estudiantes universitarios. La mitad se bloqueaba a menudo al escribir y la otra mitad no. Los que se bloqueaban no escribían peor. Seguían reglas más estrictas, como “el primer párrafo tiene que ser perfecto antes de seguir”. Los demás también tenían reglas, y se las saltaban cuando estorbaban.\n\nMira qué crees que *tienes* que hacer. Estas son frecuentes:\n\n- Tengo que escribir en orden.\n- Tengo que escribir todos los días.\n- Tengo que saber antes el final.\n- Necesito un cuarto tranquilo y dos horas libres.\n- La primera frase tiene que ser genial.\n\nCada una le ha servido a alguien. Si una de ellas se interpone entre tú y la página, sáltatela una noche y mira qué pasa. Escribe antes el final, o diez minutos en el autobús.\n\nEsto vale también para las guías de escritura, incluida esta."
  },
  {
   "heading": "Vuelve al punto donde se torció",
   "body": "A veces te bloqueas porque una parte de ti ha notado algo. La escena no sale, y la razón está dos capítulos antes.\n\nLee hacia atrás desde el lugar donde te quedaste, de escena en escena, y pregúntate: *¿aquí todavía me interesaba?* Cuando llegues a una escena en la que la respuesta sea sí, mira la que viene justo después. Ahí suele haber algo un poco falso. Estas son las causas más comunes.\n\n- **Alguien hizo lo que la trama necesitaba** y no lo que esa persona haría.\n- **Un problema se resolvió con demasiada facilidad,** así que ya no queda nada contra lo que empujar.\n- **Un secreto salió a la luz demasiado pronto,** y ahora todo el mundo es amable y nada más.\n\nQuizá la escena de Milo esté bloqueada porque, un capítulo antes, se lo contó todo a su mejor amigo. El amigo lo perdonó y se acabó la presión. Si el amigo solo se entera de una parte, la escena de la tienda tiene algo que hacer.\n\nNo hace falta que lo reescribas todo hoy. Escribe una línea arriba en la página, *en esta versión, su amigo solo sabe una parte*, y sigue desde donde estabas como si ya lo hubieras arreglado. Guarda la escena vieja en una carpeta. Lo que hay en esa carpeta tiene la costumbre de reaparecer en el capítulo doce."
  },
  {
   "heading": "Cuando hay cansancio",
   "body": "Escribir gasta lo que has visto, oído y pensado. Después de una semana de exámenes, con un bebé recién llegado a casa o tras cuarenta páginas en un mes, puede que la despensa esté vacía, sin más. Hay quien lo llama agotamiento creativo. Entonces lo más útil que puedes hacer por tu historia es otra cosa.\n\n- Lee algo que no tenga nada que ver con ella.\n- Camina sin audífonos y escucha cómo habla la gente.\n- Haz algo con las manos: cocina, dibuja, arregla una bicicleta.\n- Duerme. Dormir resuelve más tramas que el café.\n\nPonle fecha si te preocupa no volver. “El domingo la abro y leo una página” es un plan.\n\nLa idea de Mary Shelley llegó después de una noche de escuchar. Escribió que no se inventa a partir de la nada, sino “a partir del caos”, con materiales que ya están ahí.\n\nSi no es solo la escritura, y llevas un par de semanas sin que nada te haga sentir bien, cuéntaselo a alguien de confianza o a un médico. Eso importa más que un capítulo."
  },
  {
   "heading": "Diez minutos para volver a escribir",
   "body": "Esto es para la noche en que tienes una hora, una taza de té y ninguna idea. Puedes cambiarle lo que quieras.\n\n1. **Dos minutos.** Lee la última página que escribiste. No la corrijas.\n2. **Un minuto.** Escribe una línea para ti: *ahora alguien quiere...*\n3. **Seis minutos.** Pon un temporizador y escribe eso, mal, con corchetes donde los necesites. Si te pierdes, escribe “lo que quiero decir es” y sigue.\n4. **Un minuto.** Para. Subraya una cosa que te guste, aunque sea una sola palabra. Escribe una línea sobre lo que viene después.\n\nLuego elige. Si quieres seguir, sigue. Si no, hoy has escrito, y sabes por dónde empezar mañana.\n\nAlgunas noches los seis minutos no servirán de nada y la palabra subrayada será “lámpara”. Eso cuenta. Y otra noche cualquiera levantas la vista, el té está frío y es casi medianoche."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide que escribas la peor versión de una escena. Haz antes la tuya, si puedes. Esta trata de dos hermanas en una estación de tren.\n\n> Están ahí de pie. Es TRISTE. Ella dice algo tipo no te vayas pero no eso porque es aburrido. La otra está pesada con los sándwiches. Hay un pájaro o algo. Llega el tren [ruido]. No sé cómo terminar esto. Ella todavía tiene los sándwiches.\n\n**¿Qué línea vale la pena guardar?** “Ella todavía tiene los sándwiches.” Se escribió por casualidad, cuando alguien intentaba parar.\n\n**Lo que salió de ella al día siguiente:**\n\n> —Vas a tener hambre en la segunda parada —dijo Berta—. Hice tres. Uno es de queso.\n>\n> —Berta.\n>\n> —Ya sé que dices que no te gusta el queso.\n>\n> Se cerraron las puertas. Berta agitó la mano hasta que no quedó tren al que decir adiós, y entonces bajó la vista. Todavía tenía la bolsa.\n\nNadie dice “no te vayas”. El pájaro tampoco está. No puedes elegir qué parte de un mal borrador resultará ser la buena, y por eso se escribe entero."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Lee la introducción que Mary Shelley escribió para la edición de 1831, si tu ejemplar la trae. Tiene unas pocas páginas y es una de las mejores descripciones de lo que es un bloqueo. Luego busca en la novela la “noche lúgubre de noviembre” y mira cuánto libro tuvo que inventar para llegar hasta ahí.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "La peor versión posible",
  "text": "Toma la escena en la que te bloqueaste. Si no tienes ninguna, usa a dos personas en una estación de tren, y que una de ellas se marche.\n\nPon un temporizador de diez minutos y escribe la peor versión que puedas. No pares y no borres. A esto se le llama escritura libre. Pon entre corchetes todo lo que no sepas.\n\nCuando suene, subraya una línea que valga la pena guardar. Mañana, escribe la escena otra vez solo a partir de esa línea.\n\nPuedes hacerlo en un borrador en {{productName}}, donde nadie lo ve hasta que publicas.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Bloqueo del escritor: encuentra la causa y supéralo",
  "description": "Qué es el bloqueo del escritor, de dónde viene y cómo superarlo. Encuentra el tuyo y prueba diez minutos para volver a escribir.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Blocco dello scrittore: come superarlo
select pg_temp.publish_guide_translation('beating-writers-block', 'it', $json${
 "title": "Blocco dello scrittore: come superarlo",
 "summary": "Scopri che tipo di blocco hai, poi fai il passo più piccolo che gli si adatta.",
 "subtitle": "Cinque tipi di blocco, come Mary Shelley è uscita dal suo, una scena rimessa in moto passo dopo passo e dieci minuti per ricominciare.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Il blocco dello scrittore è quando vuoi scrivere e non ci riesci, anche se il tempo ce l’hai. Di solito ha una causa che puoi trovare: non sai che cosa succede dopo, il prossimo passo è troppo grande, giudichi ogni frase appena arriva oppure c’è di mezzo la stanchezza.\n\nQuello che cura un blocco può peggiorarne un altro. “Continua a scrivere e basta” è un buon consiglio per chi giudica troppo presto, e un cattivo consiglio per chi ha bisogno di dormire. Quindi per prima cosa bisogna capire qual è il tuo.\n\nSuccede a gente che ha scritto trenta libri. Non dice niente sul tuo talento.",
 "steps": [
  {
   "heading": "Da dove viene il blocco? Trova il tuo",
   "body": "Apri la pagina in cui hai smesso e finisci questa frase ad alta voce: *Non riesco ad andare avanti perché...* Di’ la prima cosa che ti viene. Poi cercala qui.\n\n- **“Non so che cosa fa lei adesso.”** Ti manca un’informazione. Vai a *Fai una domanda alla storia*.\n- **“C’è tantissimo da fare.”** Il passo è troppo grande. Vai a *Rendi minuscolo il prossimo passo*.\n- **“È brutto.”** Stai scrivendo e giudicando insieme. Vai a *Scrivi apposta una brutta versione*.\n- **“L’ho scritta quattro volte e non funziona ancora.”** Forse il problema è più indietro. Vai a *Torna dove le cose sono andate storte*.\n- **“Non ce la faccio e basta.”** Forse sei a secco. Vai a *Quando c’è stanchezza*.\n\nPuoi averne due insieme. Comincia da quello che ti somiglia di più e lascia gli altri a domani.\n\nSe non ne va bene nessuno, scrivi il tuo finale della frase. Un problema con un nome è già più piccolo di una pagina bianca."
  },
  {
   "heading": "Come si è sbloccata Mary Shelley",
   "body": "Nell’estate del 1816 Mary Shelley aveva 18 anni e stava vicino a un lago, in Svizzera. Piovve per giorni, e qualcuno propose che ognuno scrivesse una storia di fantasmi. Gli altri cominciarono. A lei non veniva in mente niente. Anni dopo lo raccontò nella sua introduzione a [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Hai pensato a una storia?* mi chiedevano ogni mattina, e ogni mattina dovevo rispondere, mortificata, di no.\n\nPoi ascoltò una lunga conversazione sulla scienza e sulla possibilità di creare la vita. Quella notte, mezza addormentata, vide uno studente in ginocchio accanto alla cosa che aveva messo insieme, e ne fu atterrita. Al mattino aveva la sua idea.\n\n> Quello che ha atterrito me atterrirà altri; mi basta descrivere lo spettro che ha tormentato il mio cuscino a mezzanotte.\n\nQui ci sono due cose utili anche a noi.\n\n- **Non era vuota, aspettava la cosa sbagliata.** Aveva cercato di inventare *una storia*. Quello che arrivò fu un’immagine e un’emozione forte. Bastava per cominciare.\n- **Non cominciò dall’inizio.** Le parole che scrisse quel giorno furono “Era una cupa notte di novembre”. Nel romanzo finito arrivano parecchio più avanti, quando la creatura apre gli occhi. Scrisse la parte che vedeva, e la strada per arrivarci la costruì dopo."
  },
  {
   "heading": "Fai una domanda alla storia",
   "body": "Quando non sai che cosa succede dopo, spingere più forte serve di rado, perché la risposta non sta nella frase. Sta in qualcosa che non hai ancora deciso. Allora smetti di scrivere la scena e intervistala.\n\nQui Milo è davanti a un negozio dove è in vendita la chitarra di suo fratello. L’ha venduta lui, e suo fratello non lo sa. Chi scrive è fermo da una settimana su questa riga.\n\n> Milo entrò.\n\nProva queste quattro domande.\n\n- **Che cosa vuole l’altra persona?** La proprietaria vuole venderla oggi, perché deve pagare l’affitto.\n- **Che cosa si aspetta Milo, e che cosa succede invece?** Pensa che non lo riconosceranno. Lei capisce subito chi è.\n- **Quale domanda spera che nessuno gli faccia?** Perché l’ha venduta.\n- **E se qualcuno dicesse di no?** Lei non gliela mette da parte, nemmeno fino a domani.\n\nAdesso c’è una scena, ed è arrivata dalla proprietaria del negozio, a cui non avevamo pensato per niente.\n\n> “Ah, sei tu”, disse la proprietaria. “Stavolta hai portato la custodia?”\n\nIl pezzo che manca spesso ce l’ha la persona che hai trascurato. Se fai una domanda al protagonista e non risponde, chiedi a qualcun altro nella stanza."
  },
  {
   "heading": "Rendi minuscolo il prossimo passo",
   "body": "“Finire il capitolo sei” non è una cosa che puoi fare stasera. “Portare Milo dalla porta al bancone” sì.\n\nPrendi la cosa grande e tagliala finché arrivi a un pezzo che ti fa pensare: be’, *questo* potrei farlo.\n\n- Finire il capitolo sei.\n- Scrivere la scena nel negozio.\n- Scrivere che cosa dice la proprietaria quando lo vede.\n- Scrivere la sua prima battuta.\n\nScrivi l’ultima. Lì puoi fermarti. Quasi mai lo farai, perché la seconda riga è molto più facile della prima.\n\nSu {{productName}} ogni capitolo ha accanto un piano che vedi solo tu. Sotto “Scene”, scegli “Aggiungi una scena” e dai un titolo alla prossima. “La proprietaria lo riconosce” è abbastanza. Aggiungine altre due se le vedi, e non andare più in là di quello che vedi. Poi attiva la “Modalità concentrazione”, che mette via il resto della pagina, e scrivi solo la prima. Un foglietto adesivo sul bordo del portatile fa lo stesso effetto, e anche una porta chiusa.\n\nAiuta anche fermarsi quando sai ancora che cosa viene dopo, perfino a metà di una frase. Domani cominci finendola."
  },
  {
   "heading": "Scrivi apposta una brutta versione",
   "body": "Scrivere e giudicare chiedono umori diversi. Se fai le due cose insieme vince il giudice, perché è sempre più facile vedere che cosa non va in una frase che fare la prossima. Questo giudice di solito si chiama critico interiore.\n\nAllora dagli la serata libera. Scrivi la versione che non faresti vedere a nessuno e lascia delle parentesi quadre dove non sai qualcosa.\n\n> Milo entra. Il negozio sa di [qualcosa di vecchio]. La proprietaria dice [una cosa cattiva ma divertente]. Lui fa finta di guardare [un’altra cosa], non è capace di fingere. Lei dice un prezzo ed è [davvero troppo]. QUI DOVREBBE ANDARSENE MA NON SE NE VA, perché??\n\nNon è bello, ed è una scena intera. Ha un inizio, una battuta, un prezzo e un problema, e la domanda in maiuscolo è la cosa migliore che ha. Il giorno dopo potrebbe diventare così.\n\n> Il negozio sapeva di candele e di cane bagnato.\n>\n> “Ancora tu”, disse la proprietaria. “Oggi compri qualcosa o vieni solo ad appannare il vetro?”\n>\n> Milo prese una lampada e la studiò. Non aveva la spina.\n\nCon le parentesi si va avanti nonostante tutto quello che non si sa. Ognuna si riempie dopo in un minuto, e una qualunque avrebbe potuto costare la serata.\n\nNessuno vede una bozza finché non decidi di pubblicarla. In privato puoi scrivere malissimo. Lo fanno tutti."
  },
  {
   "heading": "Trova la regola a cui obbedisci",
   "body": "Nel 1980 un insegnante di nome Mike Rose pubblicò uno studio su dieci studenti universitari. Metà di loro si bloccava spesso quando scriveva, l’altra metà no. Chi si bloccava non scriveva peggio. Seguiva regole più severe, come “il primo paragrafo deve essere perfetto prima che io vada avanti”. Anche gli altri avevano delle regole, e le infrangevano quando davano fastidio.\n\nGuarda che cosa credi di *dover* fare. Alcune regole comuni:\n\n- Devo scrivere in ordine.\n- Devo scrivere tutti i giorni.\n- Devo sapere prima il finale.\n- Mi servono una stanza silenziosa e due ore libere.\n- La prima frase deve essere splendida.\n\nOgnuna ha aiutato qualcuno. Se una di queste sta tra te e la pagina, infrangila per una sera e guarda che cosa succede. Scrivi prima il finale, o dieci minuti in autobus.\n\nQuesto vale anche per le guide di scrittura, compresa questa."
  },
  {
   "heading": "Torna dove le cose sono andate storte",
   "body": "A volte ti blocchi perché una parte di te ha notato qualcosa. La scena non funziona, e il motivo sta due capitoli prima.\n\nLeggi all’indietro dal punto in cui hai smesso, una scena alla volta, e chiediti: *qui mi interessava ancora?* Quando arrivi a una scena in cui la risposta è sì, guarda quella subito dopo. Di solito lì c’è qualcosa di un po’ falso. I casi più comuni sono questi.\n\n- **Qualcuno ha fatto quello che serviva alla trama** e non quello che avrebbe fatto davvero.\n- **Un problema è sparito troppo facilmente,** quindi non c’è più niente contro cui spingere.\n- **Un segreto è venuto fuori troppo presto,** e adesso tutti sono solo gentili.\n\nForse la scena di Milo è bloccata perché, un capitolo prima, ha raccontato tutto al suo migliore amico. L’amico l’ha perdonato, e la pressione è svanita. Se l’amico ne scopre solo metà, la scena nel negozio ha qualcosa da fare.\n\nNon devi riscrivere tutto oggi. Scrivi una riga in cima alla pagina, *in questa versione l’amico sa solo metà*, e riparti da dov’eri come se fosse già sistemato. Conserva la vecchia scena in una cartella. Le cose di quella cartella hanno l’abitudine di rispuntare nel capitolo dodici."
  },
  {
   "heading": "Quando c’è stanchezza",
   "body": "Scrivere consuma quello che hai visto, sentito e pensato. Dopo una settimana di esami, con un neonato in casa o dopo quaranta pagine in un mese, può darsi che la dispensa sia semplicemente vuota. C’è chi lo chiama esaurimento creativo. Allora la cosa più utile che puoi fare per la tua storia è un’altra cosa.\n\n- Leggi qualcosa che non c’entra niente con lei.\n- Cammina senza cuffie e ascolta come parla la gente.\n- Fai qualcosa con le mani: cucina, disegna, aggiusta una bicicletta.\n- Dormi. Il sonno risolve più trame del caffè.\n\nMetti una data, se hai paura di non tornare. “Domenica la apro e leggo una pagina” è un piano.\n\nL’idea di Mary Shelley arrivò dopo una serata passata ad ascoltare. Scrisse che non si inventa dal nulla, ma “dal caos”, con materiali che ci sono già.\n\nSe non è solo la scrittura, e da un paio di settimane niente ti fa stare bene, parlane con una persona di cui ti fidi o con un medico. Conta più di un capitolo."
  },
  {
   "heading": "Dieci minuti per ricominciare",
   "body": "È per la sera in cui hai un’ora, una tazza di tè e nessuna idea. Puoi cambiarne quello che vuoi.\n\n1. **Due minuti.** Leggi l’ultima pagina che hai scritto. Non correggerla.\n2. **Un minuto.** Scrivi una riga per te: *adesso qualcuno vuole...*\n3. **Sei minuti.** Metti un timer e scrivi quello, male, con le parentesi dove ti servono. Se perdi il filo, scrivi “quello che voglio dire è” e continua.\n4. **Un minuto.** Fermati. Sottolinea una cosa che ti piace, anche una parola sola. Scrivi una riga su quello che viene dopo.\n\nPoi scegli. Se vuoi continuare, continua. Se no, oggi hai scritto, e domani sai da dove cominciare.\n\nCerte sere i sei minuti non serviranno a niente e la parola sottolineata sarà “lampada”. Vale lo stesso. Poi, un’altra sera, alzi gli occhi, il tè è freddo ed è quasi mezzanotte."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede di scrivere la versione peggiore di una scena. Fai prima la tua, se puoi. Questa parla di due sorelle in una stazione.\n\n> Stanno lì. È TRISTE. Lei dice una cosa tipo non partire ma non quello perché è noioso. L’altra è fastidiosa con i panini. C’è un uccello o qualcosa. Arriva il treno [rumore]. Non so come finire. Lei ha ancora i panini.\n\n**Quale riga vale la pena di tenere?** “Lei ha ancora i panini.” È stata scritta per caso, da qualcuno che cercava di smettere.\n\n**Che cosa ne è uscito il giorno dopo:**\n\n> “Alla seconda fermata avrai già fame”, disse Mira. “Ne ho fatti tre. Uno è al formaggio.”\n>\n> “Mira.”\n>\n> “Lo so che dici che il formaggio non ti piace.”\n>\n> Le porte si chiusero. Mira salutò con la mano finché non ci fu più nessun treno da salutare, poi abbassò gli occhi. Aveva ancora in mano il sacchetto.\n\nNessuno dice “non partire”. Anche l’uccello è sparito. Non puoi scegliere quale parte di una brutta bozza si rivelerà quella buona, ed è per questo che la si scrive tutta."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Leggi l’introduzione che Mary Shelley scrisse per l’edizione del 1831, se la tua copia ce l’ha. È lunga poche pagine ed è una delle migliori descrizioni di che cosa vuol dire bloccarsi. Poi cerca nel romanzo la “cupa notte di novembre” e guarda quanto libro ha dovuto inventare per arrivarci.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "La peggiore versione possibile",
  "text": "Prendi la scena che ti blocca. Se non ne hai una, usa due persone in una stazione, e una delle due parte.\n\nMetti un timer da dieci minuti e scrivi la versione peggiore che ti riesce. Non fermarti e non cancellare. Si chiama scrittura libera. Metti tra parentesi quadre tutto quello che non sai.\n\nQuando suona, sottolinea una riga che vale la pena di tenere. Domani riscrivi la scena partendo solo da quella riga.\n\nPuoi farlo in una bozza su {{productName}}, dove nessuno la vede finché non pubblichi.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Blocco dello scrittore: trova la causa e superalo",
  "description": "Che cos’è il blocco dello scrittore, da dove viene e come superarlo. Trova il tuo e prova dieci minuti per ricominciare a scrivere.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Bloqueio criativo: como voltar a escrever
select pg_temp.publish_guide_translation('beating-writers-block', 'pt', $json${
 "title": "Bloqueio criativo: como voltar a escrever",
 "summary": "Descubra que tipo de bloqueio você tem e depois dê o menor passo que combine com ele.",
 "subtitle": "Cinco tipos de bloqueio, como Mary Shelley saiu do dela, uma cena que volta a andar passo a passo e dez minutos para recomeçar.",
 "area": "start",
 "level": "first_steps",
 "order": 7,
 "minutes": 12,
 "intro": "Bloqueio criativo é quando você quer escrever e não consegue, mesmo tendo tempo. Quase sempre há uma causa que dá para encontrar: você não sabe o que acontece depois, o próximo passo é grande demais, você julga cada frase assim que ela chega ou é cansaço mesmo.\n\nO que cura um pode piorar o outro. “É só continuar escrevendo” é um bom conselho para quem julga cedo demais e um mau conselho para quem precisa dormir. Então a primeira tarefa é descobrir qual é o seu.\n\nAcontece com gente que escreveu trinta livros. Não diz nada sobre o seu talento.",
 "steps": [
  {
   "heading": "De onde vem o bloqueio? Descubra o seu",
   "body": "Abra a página em que você parou e termine esta frase em voz alta: *Não consigo continuar porque...* Diga a primeira coisa que vier. Depois procure por ela aqui.\n\n- **“Não sei o que ela faz agora.”** Falta uma informação. Vá para *Faça uma pergunta à história*.\n- **“Tem coisa demais para fazer.”** O passo é grande demais. Vá para *Deixe o próximo passo minúsculo*.\n- **“Está ruim.”** Você está escrevendo e julgando ao mesmo tempo. Vá para *Escreva uma versão ruim de propósito*.\n- **“Já escrevi quatro vezes e ainda não funciona.”** O problema pode estar mais atrás. Vá para *Volte até onde deu errado*.\n- **“Simplesmente não consigo.”** Talvez o tanque esteja vazio. Vá para *Quando é cansaço*.\n\nVocê pode ter dois ao mesmo tempo. Comece pelo que mais se parece com você e deixe os outros para amanhã.\n\nSe nenhum servir, anote o seu próprio final para a frase. Um problema com nome já é menor que uma página em branco."
  },
  {
   "heading": "Como Mary Shelley saiu do bloqueio",
   "body": "No verão de 1816, Mary Shelley tinha 18 anos e estava hospedada perto de um lago na Suíça. Choveu por dias, e alguém sugeriu que cada um escrevesse uma história de fantasmas. Os outros começaram. Ela não conseguia pensar em nada. Anos depois, contou isso na introdução de [*Frankenstein*](/s/frankenstein-jlu2oj).\n\n> *Já pensou numa história?*, me perguntavam toda manhã, e toda manhã eu era obrigada a responder, envergonhada, que não.\n\nEntão ela ouviu uma longa conversa sobre ciência e sobre a possibilidade de criar vida. Naquela noite, meio adormecida, viu um estudante ajoelhado ao lado da coisa que ele tinha montado, e ficou apavorada. De manhã, tinha a ideia.\n\n> O que me apavorou vai apavorar outras pessoas; basta que eu descreva o espectro que assombrou o meu travesseiro à meia-noite.\n\nDuas coisas aqui também servem para nós.\n\n- **Ela não estava vazia, esperava a coisa errada.** Tinha tentado inventar *uma história*. O que veio foi uma imagem e um sentimento forte. Isso bastou para começar.\n- **Ela não começou pelo começo.** As palavras que escreveu naquele dia foram “Era uma noite sombria de novembro”. No romance pronto, elas aparecem bem mais adiante, quando a criatura abre os olhos. Ela escreveu a parte que conseguia ver e construiu depois o caminho até lá."
  },
  {
   "heading": "Faça uma pergunta à história",
   "body": "Quando você não sabe o que acontece depois, forçar mais quase nunca ajuda, porque a resposta não está na frase. Está em algo que você ainda não decidiu. Então pare de escrever a cena e entreviste-a.\n\nAqui, Milo está na frente de uma loja onde o violão do irmão está à venda. Foi ele quem vendeu, e o irmão não sabe. Quem escreve está há uma semana sem passar desta linha.\n\n> Milo entrou.\n\nExperimente estas quatro perguntas.\n\n- **O que a outra pessoa quer?** A dona quer vender o violão hoje, porque precisa pagar o aluguel.\n- **O que Milo acha que vai acontecer, e o que acontece no lugar disso?** Ele acha que ninguém vai reconhecê-lo. Ela sabe na hora quem ele é.\n- **Que pergunta ele torce para ninguém fazer?** Por que vendeu o violão.\n- **E se alguém dissesse não?** Ela não guarda o violão para ele, nem até amanhã.\n\nAgora existe uma cena, e ela veio da dona da loja, em quem nem tínhamos pensado.\n\n> — Ah, é você — disse a dona. — Desta vez trouxe o estojo?\n\nA peça que falta costuma estar na pessoa que você deixou de lado. Se você pergunta ao personagem principal e ele não responde, pergunte a outra pessoa da sala."
  },
  {
   "heading": "Deixe o próximo passo minúsculo",
   "body": "“Terminar o capítulo seis” não é algo que você consiga fazer esta noite. “Levar Milo da porta até o balcão” é.\n\nPegue a coisa grande e corte até chegar a um pedaço que faça você pensar: bom, *isso* eu consigo.\n\n- Terminar o capítulo seis.\n- Escrever a cena da loja.\n- Escrever o que a dona diz quando o vê.\n- Escrever a primeira fala dela.\n\nEscreva a última. Você pode parar aí. Na maioria dos dias não vai parar, porque a segunda linha é muito mais fácil que a primeira.\n\nNo {{productName}}, cada capítulo tem ao lado um plano que só você vê. Em “Cenas”, escolha “Adicionar cena” e dê um título à próxima. “A dona o reconhece” já basta. Adicione mais duas se conseguir vê-las, e não vá além do que consegue ver. Depois ative o “Modo foco”, que tira o resto da página da frente, e escreva só a primeira. Um bilhete colado na borda do computador tem o mesmo efeito, e fechar a porta também.\n\nTambém ajuda parar enquanto você ainda sabe o que vem depois, até no meio de uma frase. Amanhã você começa terminando essa frase."
  },
  {
   "heading": "Escreva uma versão ruim de propósito",
   "body": "Escrever e julgar pedem humores diferentes. Se você faz os dois ao mesmo tempo, o juiz ganha, porque é sempre mais fácil ver o que há de errado numa frase do que fazer a próxima. Esse juiz costuma ser chamado de crítico interno.\n\nEntão dê folga a ele esta noite. Escreva a versão que você nunca mostraria a ninguém e deixe colchetes onde não souber alguma coisa.\n\n> Milo entra. A loja tem cheiro de [alguma coisa velha]. A dona fala [uma coisa maldosa mas engraçada]. Ele finge que olha [outra coisa], ele finge muito mal. Ela diz um preço e é [caro demais]. ELE DEVIA IR EMBORA AQUI MAS NÃO VAI, por quê??\n\nIsso não é bom, e é uma cena inteira. Tem um começo, uma piada, um preço e um problema, e a pergunta em maiúsculas é o que há de melhor nela. No dia seguinte, poderia virar isto.\n\n> A loja tinha cheiro de vela e de cachorro molhado.\n>\n> — Você de novo — disse a dona. — Hoje vai comprar ou só embaçar o vidro?\n>\n> Milo pegou um abajur e o examinou. Não tinha fio.\n\nCom os colchetes, dá para seguir em frente apesar de tudo o que não se sabe. Cada um leva um minuto para preencher depois, e qualquer um deles poderia ter custado a noite inteira.\n\nNinguém vê um rascunho até você decidir publicar. Em segredo, você pode escrever muito mal. Todo mundo escreve."
  },
  {
   "heading": "Descubra a regra a que você obedece",
   "body": "Em 1980, um professor chamado Mike Rose publicou um estudo sobre dez estudantes universitários. Metade deles travava com frequência ao escrever, e a outra metade não. Os que travavam não escreviam pior. Seguiam regras mais rígidas, como “o primeiro parágrafo precisa estar perfeito antes de eu continuar”. Os outros também tinham regras, e as quebravam quando elas atrapalhavam.\n\nOlhe para o que você acha que *precisa* fazer. Algumas regras comuns:\n\n- Preciso escrever em ordem.\n- Preciso escrever todos os dias.\n- Preciso saber o final primeiro.\n- Preciso de um quarto silencioso e duas horas livres.\n- A primeira frase precisa ser ótima.\n\nCada uma delas já ajudou alguém. Se uma está entre você e a página, quebre-a por uma noite e veja o que acontece. Escreva o final primeiro, ou dez minutos no ônibus.\n\nIsso vale também para guias de escrita, inclusive este."
  },
  {
   "heading": "Volte até onde deu errado",
   "body": "Às vezes você trava porque uma parte de você notou alguma coisa. A cena não anda, e o motivo está dois capítulos antes.\n\nLeia de trás para a frente a partir do ponto em que parou, uma cena de cada vez, e pergunte: *aqui isso ainda me interessava?* Quando chegar a uma cena em que a resposta é sim, olhe para a que vem logo depois. Em geral, alguma coisa ali está um pouco falsa. Estas são as causas mais comuns.\n\n- **Alguém fez aquilo de que o enredo precisava** e não o que essa pessoa faria.\n- **Um problema sumiu fácil demais,** então não sobrou nada contra o que lutar.\n- **Um segredo apareceu cedo demais,** e agora todo mundo é apenas educado.\n\nA cena de Milo talvez esteja travada porque, um capítulo antes, ele contou tudo ao melhor amigo. O amigo o perdoou, e a pressão acabou. Se o amigo descobre só metade, a cena da loja tem o que fazer.\n\nVocê não precisa reescrever tudo hoje. Escreva uma linha no alto da página, *nesta versão, o amigo só sabe metade*, e siga de onde estava, como se já tivesse consertado. Guarde a cena antiga numa pasta. As coisas dessa pasta têm mania de reaparecer no capítulo doze."
  },
  {
   "heading": "Quando é cansaço",
   "body": "Escrever gasta o que você viu, ouviu e pensou. Depois de uma semana de provas, com um bebê novo em casa ou após quarenta páginas num mês, a despensa pode estar simplesmente vazia. Há quem chame isso de esgotamento criativo. Aí o mais útil que você pode fazer pela sua história é outra coisa.\n\n- Leia algo que não tenha nada a ver com ela.\n- Caminhe sem fones e escute como as pessoas falam.\n- Faça algo com as mãos: cozinhe, desenhe, conserte uma bicicleta.\n- Durma. O sono resolve mais enredos do que o café.\n\nMarque uma data se tiver medo de não voltar. “No domingo eu abro e leio uma página” é um plano.\n\nA ideia de Mary Shelley veio depois de uma noite em que ela escutou. Ela escreveu que não se inventa a partir do nada, mas “a partir do caos”, com materiais que já estão ali.\n\nSe não é só a escrita, e faz umas duas semanas que nada parece bom, conte para alguém de confiança ou procure um médico. Isso importa mais do que um capítulo."
  },
  {
   "heading": "Dez minutos para recomeçar",
   "body": "Isto é para a noite em que você tem uma hora, uma xícara de chá e nenhuma ideia. Pode mudar o que quiser.\n\n1. **Dois minutos.** Leia a última página que você escreveu. Não corrija.\n2. **Um minuto.** Escreva uma linha para você: *agora alguém quer...*\n3. **Seis minutos.** Ligue um temporizador e escreva isso, mal, com colchetes onde precisar. Se você se perder, escreva “o que eu quero dizer é” e siga em frente.\n4. **Um minuto.** Pare. Sublinhe uma coisa de que você gosta, nem que seja uma única palavra. Escreva uma linha sobre o que vem depois.\n\nEntão escolha. Se quiser continuar, continue. Se não quiser, você escreveu hoje e sabe por onde começar amanhã.\n\nEm algumas noites, os seis minutos não vão servir para nada e a palavra sublinhada vai ser “abajur”. Isso conta. E aí, numa outra noite, você levanta os olhos, o chá esfriou e é quase meia-noite."
  },
  {
   "heading": "Uma resposta possível ao exercício",
   "body": "O exercício abaixo pede que você escreva a pior versão de uma cena. Faça a sua primeiro, se puder. Esta é sobre duas irmãs numa estação de trem.\n\n> Elas ficam ali paradas. É TRISTE. Ela fala tipo não vai mas não isso porque é chato. A outra está insuportável com os sanduíches. Tem um passarinho ou sei lá. O trem chega [barulho]. Não sei como terminar isso. Ela ainda está com os sanduíches.\n\n**Que linha vale a pena guardar?** “Ela ainda está com os sanduíches.” Foi escrita por acaso, por alguém que tentava parar.\n\n**O que saiu dela no dia seguinte:**\n\n> — Você vai ter fome já na segunda parada — disse Mira. — Fiz três. Um é de queijo.\n>\n> — Mira.\n>\n> — Eu sei que você diz que não gosta de queijo.\n>\n> As portas se fecharam. Mira acenou até não haver mais trem nenhum à vista, e então olhou para baixo. Ainda estava segurando a sacola.\n\nNinguém diz “não vai”. O passarinho também sumiu. Não dá para escolher qual parte de um rascunho ruim vai acabar sendo a boa, e é por isso que se escreve tudo."
  }
 ],
 "example": {
  "title": "Frankenstein",
  "author": "Mary Shelley",
  "text": "Leia a introdução que Mary Shelley escreveu para a edição de 1831, se o seu exemplar tiver. São poucas páginas, e é uma das melhores descrições de como é travar. Depois procure no romance a “noite sombria de novembro” e veja quanto do livro ela precisou inventar para chegar até lá.",
  "link": "/s/frankenstein-jlu2oj"
 },
 "tryIt": {
  "title": "A pior versão possível",
  "text": "Pegue a cena em que você travou. Se não tiver nenhuma, use duas pessoas numa estação de trem, e uma delas vai embora.\n\nLigue um temporizador de dez minutos e escreva a pior versão que conseguir. Não pare e não apague. Isso se chama escrita livre. Ponha entre colchetes tudo o que não souber.\n\nQuando ele tocar, sublinhe uma linha que valha a pena guardar. Amanhã, escreva a cena de novo a partir só dessa linha.\n\nVocê pode fazer isso num rascunho no {{productName}}, onde ninguém vê até você publicar.",
  "minutes": 10
 },
 "related": [
  "finding-a-story-idea",
  "planning-without-a-plan",
  "keeping-a-writing-habit"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Bloqueio criativo: descubra a causa e volte a escrever",
  "description": "O que é o bloqueio criativo, de onde ele vem e como sair dele. Descubra o seu, veja uma cena voltar a andar e experimente dez minutos para recomeçar.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum găsești o idee de poveste
select pg_temp.publish_guide_translation('finding-a-story-idea', 'ro', $json${
 "title": "Cum găsești o idee de poveste",
 "summary": "Puncte de plecare mici, de zi cu zi, și cum faci dintr-unul o poveste.",
 "subtitle": "Cum a început Comoara din insulă cu o hartă pictată, șapte feluri de a găsi o idee azi și un test scurt ca să vezi dacă e deja o poveste.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "Ca să găsești o idee de poveste, ia ceva obișnuit pe care l-ai observat azi, schimbă un singur lucru și întreabă-te cine ar avea o problemă din cauza asta. Un autobuz plin nu e o idee. Un autobuz plin din care toți coboară la aceeași stație pustie este.\n\nIdeile vin rareori gata făcute. Vin ca o imagine, ca o vorbă spusă de cineva sau ca o stare pe care ai avut-o pe un hol, și cele mai multe par prea mici ca să fie bune de ceva. Oamenii care par plini de idei au învățat, de obicei, să le culeagă pe cele mici.\n\nÎncearcă două sau trei dintre variantele de mai jos. Îți trebuie o singură idee care să te facă să vrei să afli mai mult, iar restul le poți lăsa altcuiva.",
 "steps": [
  {
   "heading": "De unde a venit o idee celebră: o hartă pictată",
   "body": "Într-o vacanță ploioasă din Scoția, Robert Louis Stevenson îi ținea de urât unui școlar. Băiatului îi plăcea să picteze, așa că a pictat și Stevenson. „Am făcut harta unei insule”, a scris el mai târziu, și i-a plăcut atât de mult forma ei, încât i-a dat un nume: Insula Comorii.\n\nNu încerca să scrie o carte. Dar, cum se uita la hartă, printre copacii pictați au început să apară oameni care se băteau și căutau comori.\n\n> Când m-am dezmeticit, aveam niște hârtii în față și scriam o listă de capitole. De câte ori n-am făcut asta, și lucrul n-a mers mai departe!\n\nUltima frază merită ținută minte. Trăia din scris, și totuși cele mai multe idei ale lui n-au ajuns nicăieri. Asta a devenit [*Comoara din insulă*](/s/treasure-island-tiquoi).\n\nȘi piratul Long John Silver a pornit de la ceva cunoscut. Stevenson a luat un prieten pe care îl admira, i-a scos bunătatea și manierele și i-a lăsat puterea, curajul și farmecul.\n\nDeci au fost o hartă, un băiat plictisit și un prieten din care lipsea ceva. Niciuna nu e o idee de roman. S-a jucat cu ele până au devenit."
  },
  {
   "heading": "Întreabă „ce-ar fi dacă”, apoi „pentru cine e o problemă?”",
   "body": "„Ce-ar fi dacă” e cel mai cunoscut fel de a găsi o idee și funcționează. Necazul e că se oprește adesea prea devreme.\n\n> Ce-ar fi dacă s-ar opri toate ceasurile dintr-un oraș?\n\nE un gând frumos și nu se întâmplă nimic în el. Nu e nimeni acolo. Așa că mai pune o întrebare: pentru cine e o problemă? Caută omul pentru care ar fi cea mai mare problemă.\n\n- **Brutarul** ar arde pâinea.\n- **Un băiat** care i-a promis unei fete că se întâlnesc la prânz n-ar mai prinde-o.\n- **Femeia care le-a oprit** ar fi foarte tăcută la cină.\n\nAcum sunt trei povești și nu seamănă între ele. A treia e cea mai ciudată, pentru că ea a vrut să se întâmple. De ce?\n\nPornește de la lucruri atât de normale, că nici nu le mai vezi, și schimbă unul singur.\n\n- Ce-ar fi dacă vecinul cel nou ți-ar ști deja numele?\n- Ce-ar fi dacă rețeta bunicii ar avea pe spate un număr de telefon?\n- Ce-ar fi dacă în poza clasei ar fi un copil în plus?\n\nScrie zece, repede. Primele cinci vin de obicei din filme pe care le-ai văzut. Cam de la a șaptea încep să fie ale tale."
  },
  {
   "heading": "Întoarce pe dos ce știe toată lumea",
   "body": "Alege un om, un loc sau o meserie și notează la ce se așteaptă toată lumea. Apoi întoarce unul dintre lucruri pe dos și explică-l.\n\n**Un far.** Toată lumea știe că stă lângă mare, că e singuratic și că ajută vapoarele.\n\n- Stă în mijlocul unei păduri. Cine l-a construit acolo și ce trebuia să vină?\n- Nu e singuratic. Locuiesc unsprezece oameni în el și toți vor camera de sus.\n- Nu ajută vapoarele. Cineva a schimbat lumina cu câteva secunde.\n\nPovestea e în explicație. „Un far într-o pădure” e un tablou de pus pe perete. „Un far într-o pădure, pentru că celor care l-au construit li se spusese că vine marea” are oameni în el și o așteptare lungă.\n\nPoți face asta cu o zi de naștere, cu un autobuz școlar, cu un doctor sau cu o nuntă. Merge și cu poveștile vechi. Ce știe toată lumea despre lup?"
  },
  {
   "heading": "Adună vorbele oamenilor",
   "body": "La coadă la farmacie, oamenii spun lucruri extraordinare. Nu-și dau seama, pentru că știu despre ce vorbesc. Tu nu știi, și ăsta e norocul tău.\n\n- „I-am zis că e nuntă și tot cu câinele a venit.”\n- „Ușa aia n-o folosim.”\n- „E bine, face asta doar joia.”\n\nNu-ți trebuie explicația adevărată. Probabil e plictisitoare. Inventează-o pe a ta.\n\nE și mai bine când auzi greșit. Dacă auzi „au adus luna” când cineva a zis „au adus lâna”, păstrează varianta ta.\n\nPentru asta ai nevoie de un loc unde să le pui, că într-o oră s-au dus. Folosește o notiță în telefon sau un carnețel și scrie un rând pe zi: o vorbă, un miros, un anunț ciudat, un chip. Nu te întreba dacă e bun de ceva. O dată pe lună, citește toată lista și însemnează rândurile la care încă vrei un răspuns.\n\nSchimbă tot ce ar arăta spre un om adevărat. O vorbă e a tuturor, necazul cuiva nu e."
  },
  {
   "heading": "Pornește de la o emoție și dă-i-o altcuiva",
   "body": "N-ai fost nici detectiv, nici regină, dar știi cum e să intri într-o cameră în care toți tac deodată. Asta face mai mult decât documentarea.\n\nGândește-te la un moment care încă îți aprinde obrajii, de rușine, de mândrie sau de furie. Notează doar emoția și despre ce era vorba. Apoi schimbă restul.\n\n- **Ce ți s-a întâmplat:** i-ai făcut cu mâna cuiva care îi făcea cu mâna persoanei din spatele tău.\n- **Emoția:** ai crezut, o secundă, că pe tine te-a ales.\n- **Dă-o mai departe:** un soldat coboară de pe un vapor. O femeie pe care n-a văzut-o niciodată aleargă spre el cu brațele deschise și îi spune pe alt nume. El n-o corectează.\n\nNimeni n-o să știe de unde vine și o să pară adevărat, pentru că secunda din mijloc e a ta.\n\nE și un fel sigur de a scrie despre ceva care te doare. Îl poți muta pe alt continent și în alt secol și spui tot ce voiai să spui."
  },
  {
   "heading": "Pune laolaltă două lucruri care nu se potrivesc",
   "body": "O singură idee e adesea prea subțire. Două se freacă una de alta. Ia un loc și un eveniment sau un om și o problemă pe care nu le-ai văzut niciodată în aceeași poveste.\n\n- Un concurs de talente și un oraș în care nimeni n-are voie să cânte.\n- O firmă de mutări și o fantomă trecută pe lista de mobilă.\n- O bibliotecară liniștită și o moștenire foarte gălăgioasă: unsprezece cocoși.\n\nDacă ai deja o listă cu vorbe auzite, închide ochii și pune degetul pe două rânduri. *Ușa aia n-o folosim* și *în poza clasei e un copil în plus* deja își șoptesc ceva.\n\nNu-ți face griji dacă iese o prostie. Ideile prostești devin serioase când cineva din poveste le ia în serios. Pentru noi, cei unsprezece cocoși sunt amuzanți. Pentru bibliotecară, care are o vecină cu un bebeluș și un proprietar care a zis fără animale, sunt cea mai rea săptămână din viața ei."
  },
  {
   "heading": "Împrumută forma unei povești dragi",
   "body": "„Dar s-a mai scris.” S-a mai scris. Doi oameni care nu se suportă se îndrăgostesc, un străin vine în oraș, o promisiune se dovedește mai greu de ținut decât de făcut. Formele astea sunt mai vechi decât cărțile și nu sunt ale nimănui.\n\nAl scriitorului e felul în care a umplut forma: frazele, personajele, lumea lui. Lasă-i-le și ia doar scheletul.\n\n1. Scrie într-o singură frază, fără nume, o poveste care îți e dragă. *O fată n-are voie să meargă la o petrecere. Cineva o ajută, dar numai până la miezul nopții.*\n2. Schimbă despre cine e. *O asistentă de noapte nu e invitată la nunta fiicei ei.*\n3. Schimbă ce stă în cale. *Poate să ajungă, dar la miezul nopții intră în tură.*\n\nDacă o cauți pe Cenușăreasa, poate încă o vezi. Dar asistenta are motivele ei și alt miez de noapte. Asta se numește repovestire.\n\nDacă vrei să scrii mai departe despre personaje făcute de altcineva, asta e fan fiction. E un exercițiu bun și e cinstit să spui că asta e."
  },
  {
   "heading": "Când nu vine nimic: folosește o temă",
   "body": "În unele zile te uiți în jur și vezi o masă. Atunci lasă pe altcineva să pună întrebarea. O temă de scris îți ia de pe cap partea cea mai grea, adică toate posibilitățile deodată.\n\nSă zicem că tema e: *Cineva dă înapoi un lucru împrumutat acum douăzeci de ani.* Nu folosi primul răspuns. Notează trei.\n\n1. O carte se întoarce la bibliotecă. La asta se gândesc cei mai mulți.\n2. Un vecin aduce înapoi o scară, iar în casă locuiește altcineva.\n3. O femeie dă înapoi un nume. Îl folosește pe al surorii ei de când aveau amândouă nouăsprezece ani.\n\nA treia are cel mai mult în ea și n-ai fi ajuns acolo fără scară.\n\nÎn fiecare săptămână e o temă nouă în [Spațiul scriitorilor](/hub) de pe {{productName}}. „Scrie pornind de la temă” deschide o poveste nouă cu ea, iar „Altă temă” îți arată una mai veche, dacă cea din săptămâna asta te lasă rece. Ai nevoie de cont ca s-o vezi, iar un creion merge oriunde.\n\nPoți să lași tema baltă la jumătate. Dacă femeia cu numele surorii ei nu mai are nicio legătură cu împrumutatul pe la pagina doi, tema și-a făcut treaba."
  },
  {
   "heading": "E deja o poveste? Patru întrebări",
   "body": "O idee poate fi frumoasă și tot să nu ducă nicăieri. Înainte de capitolul unu, sau când ai cinci idei și nu te hotărăști, pune-ți întrebările astea.\n\n- **Despre cine e?** Un om, chiar dacă nu are încă nume.\n- **Ce vrea?** Ceva ce ai putea vedea că primește.\n- **Ce îi stă în cale?** Un om, o regulă, un secret sau vremea.\n- **De ce azi?** Ce e altfel decât săptămâna trecută?\n\nIată din nou farul.\n\n> În mijlocul unei păduri e un far.\n\nAsta nu răspunde la niciuna. Acum, cu răspunsuri:\n\n> Oda, de 12 ani, e ultima care mai aprinde lampa din farul din pădure. Familia ei face asta de două sute de ani și toată lumea râde de ei. În dimineața asta e sare pe geam.\n\nUn răspuns scurt ca ăsta se numește premisă. Dacă poți răspunde la trei, apucă-te de scris. A patra vine adesea la pagina doi. Dacă poți răspunde la una singură, pune ideea înapoi pe listă. Nu e proastă, își așteaptă a doua jumătate.\n\nCând două idei sunt la fel de bune, ia-o pe cea la care te tot gândești sub duș. O să petreceți mult timp împreună."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos cere zece rânduri cu „ce-ar fi dacă” și un paragraf scurt. Scrie-le întâi pe ale tale, dacă poți. Iată ultimele patru din cele zece ale cuiva.\n\n- Ce-ar fi dacă la biroul de obiecte pierdute ar fi ceva de-al tău pe care nu l-ai pierdut niciodată?\n- Ce-ar fi dacă o casă de pe stradă n-ar avea umbră?\n- Ce-ar fi dacă dentistul ar fredona un cântec pe care îl știe doar familia ta?\n- Ce-ar fi dacă în ultimul autobuz ar fi un pasager care e mereu deja acolo?\n\n**Cel ales:** biroul de obiecte pierdute.\n\n**Pentru cine e o problemă?** Pentru cineva atent, care nu pierde nimic niciodată.\n\n> Ivo n-a pierdut nimic în viața lui. Are o listă. Așa că atunci când îl sună de la obiecte pierdute pentru o haină albastră cu numele lui cusut înăuntru, se duce doar ca să le spună că greșesc. Haina e mărime de copil. E încă udă.\n\nAvem un om, și vrea ceva mic: să aibă dreptate. Haina udă îi stă în cale. Nu știm de ce azi, și ăsta e primul lucru pe care va trebui să-l afle cine scrie.\n\nȘi dintre celelalte trei, unele sunt bune. Se întorc pe listă."
  }
 ],
 "example": {
  "title": "Mașina timpului",
  "author": "H. G. Wells",
  "text": "Toată cartea crește dintr-un singur „ce-ar fi dacă”: dacă un om ar putea călători în viitorul îndepărtat, ca să vadă ce a ieșit? Citește primul capitol și caută a doua întrebare, pentru cine e o problemă? Wells pune câțiva domni cu scaun la cap în fotolii comode, după cină, și niciunul nu-l crede cu totul.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Zece rânduri și un om",
  "text": "Uită-te prin camera în care ești. Scrie zece rânduri care încep cu „ce-ar fi dacă”, fiecare despre ceva ce vezi sau auzi. Nu te opri să le judeci. Dacă o lași mai moale pe la a șasea, continuă, pentru că cele ciudate vin după aceea.\n\nÎncercuiește rândul pe care ai vrea să ți-l termine altcineva. Apoi scrie trei sau patru fraze despre omul pentru care ar fi cea mai mare problemă.\n\nDacă vrei să știi ce face mai departe, începe o poveste nouă pe {{productName}} și pune frazele acelea în caseta care întreabă despre cine e.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum găsești idei de povești: șapte feluri de încercat azi",
  "description": "Cum găsești idei de povești: întreabă „ce-ar fi dacă”, întoarce pe dos ce știe toată lumea, folosește o temă și vezi dacă ideea ta e deja o poveste.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så hittar du en idé till en berättelse
select pg_temp.publish_guide_translation('finding-a-story-idea', 'sv', $json${
 "title": "Så hittar du en idé till en berättelse",
 "summary": "Små, vardagliga startpunkter, och hur du gör en berättelse av en av dem.",
 "subtitle": "Hur Skattkammarön började med en målad karta, sju sätt att hitta en idé i dag och ett snabbt test som visar om det är en berättelse än.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "För att hitta en idé till en berättelse tar du något vanligt som du lade märke till i dag, ändrar en enda sak och frågar vem som skulle få problem av det. En full buss är ingen idé. En full buss där alla går av vid samma öde hållplats är det.\n\nIdéer kommer sällan färdiga. De kommer som en bild, en mening någon sa eller en känsla du fick i en korridor, och de flesta ser för små ut för att vara värda något. De som verkar fulla av idéer har oftast lärt sig att plocka upp de små.\n\nProva två eller tre av sätten här nedanför. Du behöver en enda idé som gör dig nyfiken, och resten kan du lämna till någon annan.",
 "steps": [
  {
   "heading": "Var en berömd idé kom ifrån: en målad karta",
   "body": "En regnig semester i Skottland höll Robert Louis Stevenson en skolpojke sällskap. Pojken tyckte om att måla, så Stevenson målade också. ”Jag gjorde en karta över en ö”, skrev han senare, och han tyckte så mycket om formen att han gav den ett namn: Skattkammarön.\n\nHan försökte inte skriva en bok. Men medan han tittade på kartan började det dyka upp människor mellan de målade träden, som slogs och letade efter skatter.\n\n> Innan jag visste ordet av hade jag några papper framför mig och skrev en lista på kapitel. Hur ofta har jag inte gjort det, och så blev det inte mer!\n\nDen sista meningen är bra att minnas. Han levde på att skriva, och ändå ledde de flesta av hans idéer ingenstans. Den här blev [*Skattkammarön*](/s/treasure-island-tiquoi).\n\nPiraten Long John Silver började också med något välbekant. Stevenson tog en vän han beundrade, plockade bort vänligheten och det fina sättet och behöll styrkan, modet och charmen.\n\nSå det fanns en karta, en uttråkad pojke och en vän med något borttaget. Inget av det är en idé till en roman. Han lekte med dem tills de var det."
  },
  {
   "heading": "Fråga ”tänk om” och sedan ”vem drabbas?”",
   "body": "”Tänk om” är det mest kända sättet att hitta en idé, och det fungerar. Problemet är att det ofta tar slut för tidigt.\n\n> Tänk om alla klockor i en stad stannade?\n\nDet är en fin tanke, och ingenting händer i den. Det är ingen där. Så ställ en fråga till: vem drabbas? Leta efter den som skulle drabbas hårdast.\n\n- **Bagaren** skulle bränna brödet.\n- **En pojke** som har lovat att träffa någon klockan tolv skulle missa henne.\n- **Kvinnan som stannade dem** skulle vara mycket tyst vid middagen.\n\nNu finns det tre berättelser, och de liknar inte varandra. Den tredje är märkligast, för hon ville att det skulle hända. Varför?\n\nBörja med saker som är så vanliga att du inte ser dem längre, och ändra bara en.\n\n- Tänk om den nya grannen redan visste vad du heter?\n- Tänk om mormors recept hade ett telefonnummer på baksidan?\n- Tänk om det fanns ett barn för mycket på klassfotot?\n\nSkriv tio, snabbt. De första fem kommer oftast från filmer du har sett. Från ungefär den sjunde börjar de bli dina."
  },
  {
   "heading": "Vänd på det som alla vet",
   "body": "Välj en person, en plats eller ett yrke och skriv ner vad alla väntar sig. Vänd sedan på en av sakerna och förklara den.\n\n**En fyr.** Alla vet att den står vid havet, att det är ensamt där och att den hjälper fartyg.\n\n- Den står mitt i en skog. Vem byggde den där, och vad var det som skulle komma?\n- Det är inte ensamt där. Elva personer bor i den, och alla vill ha rummet högst upp.\n- Den hjälper inte fartyg. Någon har ändrat ljuset med några sekunder.\n\nDet är i förklaringen berättelsen finns. ”En fyr i en skog” är en tavla att ha på väggen. ”En fyr i en skog, för de som byggde den hade fått höra att havet var på väg” har människor i sig, och en lång väntan.\n\nDu kan göra så här med en födelsedag, en skolbuss, en läkare eller ett bröllop. Det fungerar på gamla sagor också. Vad vet alla om vargen?"
  },
  {
   "heading": "Samla på sådant folk säger",
   "body": "Folk säger helt otroliga saker i kön på apoteket. De märker det inte, för de vet vad de menar. Det vet inte du, och det är din tur.\n\n- ”Jag sa ju att det var ett bröllop, och han tog med hunden ändå.”\n- ”Den dörren använder vi inte.”\n- ”Det är ingen fara med henne, hon gör det bara på torsdagar.”\n\nDu behöver inte den riktiga förklaringen. Den är nog tråkig. Hitta på en egen.\n\nAtt höra fel är ännu bättre. Om du hör ”den sista snön i huset” när någon sa ”den sista sonen i huset”, behåll din.\n\nFör det här behöver du någonstans att lägga dem, för de är borta inom en timme. Använd en anteckning i mobilen eller en liten bok och skriv en rad om dagen: en mening, en lukt, en konstig skylt, ett ansikte. Fråga dig inte om den är bra. En gång i månaden läser du hela listan och markerar raderna som fortfarande gör dig nyfiken.\n\nÄndra det som skulle peka ut en verklig person. En mening tillhör alla, det gör inte någons bekymmer."
  },
  {
   "heading": "Börja med en känsla och ge den till någon annan",
   "body": "Du har inte varit detektiv eller drottning, men du vet hur det är att komma in i ett rum där alla slutar prata. Det är värt mer än research.\n\nTänk på ett ögonblick som fortfarande gör dig het i ansiktet, stolt eller rasande. Skriv bara ner känslan och vad den handlade om. Ändra sedan resten.\n\n- **Det som hände dig:** du vinkade till någon som vinkade till personen bakom dig.\n- **Känslan:** du trodde, i en sekund, att det var du som var utvald.\n- **Ge bort den:** en soldat går av ett fartyg. En kvinna han aldrig har sett springer emot honom med öppna armar och kallar honom vid ett annat namn. Han rättar henne inte.\n\nIngen kommer att veta var det kom ifrån, och det kommer att kännas sant, för sekunden i mitten är din.\n\nDet är också ett tryggt sätt att skriva om något som ligger dig nära. Du kan lägga det på en annan kontinent och i ett annat århundrade och ändå säga det du ville säga."
  },
  {
   "heading": "Sätt ihop två saker som inte hör ihop",
   "body": "En idé är ofta för tunn. Två skaver mot varandra. Ta en plats och en händelse, eller en person och ett problem, som du aldrig har sett i samma berättelse.\n\n- En talangtävling, och en stad där ingen får sjunga.\n- En flyttfirma, och ett spöke som står med på möbellistan.\n- En tystlåten bibliotekarie, och ett mycket högljutt arv: elva tuppar.\n\nOm du har en lista med sådant folk har sagt, blunda och sätt fingret på två rader. *Den dörren använder vi inte* och *ett barn för mycket på klassfotot* viskar redan till varandra.\n\nBry dig inte om ifall det blir fånigt. Fåniga idéer blir allvarliga när någon i berättelsen tar dem på allvar. De elva tupparna är roliga för oss. För bibliotekarien, som har en granne med en nyfödd bebis och en hyresvärd som sa inga husdjur, är de den värsta veckan i hennes liv."
  },
  {
   "heading": "Låna formen från en berättelse du älskar",
   "body": "”Men det är ju redan gjort.” Ja, det är det. Två som inte tål varandra blir kära, en främling kommer till stan, ett löfte visar sig vara svårare att hålla än att ge. De här formerna är äldre än böckerna, och ingen äger dem.\n\nDet som tillhör en författare är hur formen fylldes: meningarna, karaktärerna, världen. Låt dem vara och ta bara skelettet.\n\n1. Skriv ner en berättelse du älskar så kort du kan, utan namn. *En flicka får inte gå på en fest. Någon hjälper henne, men bara till midnatt.*\n2. Ändra vem den handlar om. *En nattsköterska är inte bjuden på sin dotters bröllop.*\n3. Ändra vad som står i vägen. *Hon kan ta sig dit, men hennes pass börjar vid midnatt.*\n\nDu kanske fortfarande ser Askungen om du letar efter henne. Men sköterskan har sina egna skäl, och en annan midnatt. Det kallas en återberättelse.\n\nOm det du vill är att skriva mer om karaktärer som någon annan har skapat, är det fanfiction. Det är ett bra sätt att öva, och det är schyst att säga att det är det."
  },
  {
   "heading": "När ingenting kommer: ta en skrivövning",
   "body": "Vissa dagar ser du dig omkring och ser ett bord. De dagarna kan du låta någon annan ställa frågan. En skrivövning tar bort det svåraste, som är att ha alla möjligheter på en gång.\n\nSäg att övningen är: *Någon lämnar tillbaka en sak som lånades för tjugo år sedan.* Använd inte det första svaret. Skriv ner tre.\n\n1. En bok går tillbaka till ett bibliotek. Det är den de flesta tänker på.\n2. En granne kommer tillbaka med en stege, och det bor någon annan i huset.\n3. En kvinna lämnar tillbaka ett namn. Hon har använt sin systers sedan de båda var nitton.\n\nDen tredje har mest i sig, och du hade inte nått dit utan stegen.\n\nDet kommer en ny skrivövning varje vecka i [Skribenthubben](/hub) på {{productName}}. ”Skriv utifrån övningen” öppnar en ny berättelse med den, och ”En annan skrivövning” visar en tidigare om veckans lämnar dig kall. Du behöver ett konto för att se den, och en penna fungerar var som helst.\n\nDu får lämna övningen halvvägs. Om kvinnan med systerns namn inte har något med lån att göra längre på sidan två, har övningen gjort sitt jobb."
  },
  {
   "heading": "Är det en berättelse än? Fyra frågor",
   "body": "En idé kan vara vacker och ändå inte leda någonstans. Innan du börjar på kapitel ett, eller när du har fem idéer och inte kan välja, ställ de här frågorna.\n\n- **Vem handlar den om?** En person, även om du inte har något namn.\n- **Vad vill personen?** Något du skulle kunna se att den får.\n- **Vad gör det svårt?** En människa, en regel, en hemlighet eller vädret.\n- **Varför i dag?** Vad är annorlunda mot förra veckan?\n\nHär är fyren igen.\n\n> Det står en fyr mitt i en skog.\n\nDet svarar inte på någon av dem. Nu med svar:\n\n> Oda, 12, är den sista som fortfarande tänder lampan i skogsfyren. Hennes familj har gjort det i tvåhundra år, och alla skrattar åt dem. I morse var det salt på rutan.\n\nEtt kort svar som det här kallas premiss. Kan du svara på tre, börja skriva. Den fjärde kommer ofta på sidan två. Kan du bara svara på en, lägg tillbaka idén på listan. Den är inte dålig, den väntar på sin andra halva.\n\nNär två idéer är lika bra, ta den du tänker på i duschen. Ni kommer att tillbringa mycket tid ihop."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen nedan ber om tio rader med ”tänk om” och ett kort stycke. Skriv dina egna först om du kan. Här är de sista fyra av någons tio.\n\n- Tänk om hittegodset hade något av dina saker som du aldrig har tappat?\n- Tänk om ett hus på gatan inte hade någon skugga?\n- Tänk om din tandläkare nynnade på en sång som bara din familj kan?\n- Tänk om den sista bussen hade en passagerare som alltid redan satt där?\n\n**Den som blev vald:** hittegodset.\n\n**Vem drabbas?** Någon som är noggrann och aldrig tappar bort något.\n\n> Ivo har aldrig tappat bort en sak i hela sitt liv. Han har en lista. Så när hittegodset ringer om en blå jacka med hans namn insytt går han dit bara för att tala om att de har fel. Jackan är i barnstorlek. Den är fortfarande våt.\n\nDet finns en person, och han vill något litet: ha rätt. Den våta jackan gör det svårt. Vi vet inte varför i dag, och det är det första den som skriver måste ta reda på.\n\nNågra av de andra tre är också bra. De får gå tillbaka till listan."
  }
 ],
 "example": {
  "title": "Tidsmaskinen",
  "author": "H. G. Wells",
  "text": "Hela boken växer ur ett enda ”tänk om”: tänk om någon kunde resa till en avlägsen framtid och se hur det gick? Läs första kapitlet och leta efter den andra frågan, vem drabbas? Wells sätter några förståndiga herrar i sköna fåtöljer efter middagen, och ingen av dem tror honom riktigt.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Tio rader och en person",
  "text": "Se dig omkring i rummet där du är. Skriv tio rader som börjar med ”tänk om”, var och en om något du kan se eller höra. Stanna inte för att döma dem. Om det går trögare vid den sjätte, fortsätt, för de udda kommer efter det.\n\nRinga in raden som du helst skulle vilja att någon annan skrev klart åt dig. Skriv sedan tre eller fyra meningar om den som skulle drabbas hårdast.\n\nVill du veta vad personen gör sen, börja på en ny berättelse på {{productName}} och lägg meningarna i rutan som frågar vem den handlar om.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Idéer till berättelser: sju sätt att prova i dag",
  "description": "Så hittar du idéer till berättelser: fråga tänk om, vänd på det som alla vet, ta en skrivövning och testa om din idé är en berättelse än.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik finner du en idé til en fortelling
select pg_temp.publish_guide_translation('finding-a-story-idea', 'nb', $json${
 "title": "Slik finner du en idé til en fortelling",
 "summary": "Små, hverdagslige steder å begynne, og hvordan du gjør ett av dem til en fortelling.",
 "subtitle": "Hvordan Skatten på sjørøverøya begynte med et malt kart, sju måter å finne en idé på i dag, og en rask test som viser om det er en fortelling ennå.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "For å finne en idé til en fortelling tar du noe vanlig du la merke til i dag, endrer én ting ved det og spør hvem som ville fått et problem av det. En full buss er ingen idé. En full buss der alle går av på det samme øde stoppet, er det.\n\nIdeer kommer sjelden ferdige. De kommer som et bilde, en setning noen sa, eller en følelse du fikk i en korridor, og de fleste ser for små ut til å være verdt noe. De som virker fulle av ideer, har som regel lært seg å plukke opp de små.\n\nPrøv to eller tre av måtene nedenfor. Du trenger én idé som gjør deg nysgjerrig, og resten kan du la ligge til noen andre.",
 "steps": [
  {
   "heading": "Hvor en berømt idé kom fra: et malt kart",
   "body": "I en regnfull ferie i Skottland holdt Robert Louis Stevenson en skolegutt med selskap. Gutten likte å male, så Stevenson malte også. «Jeg laget et kart over en øy», skrev han senere, og han likte formen så godt at han ga den et navn: Skattøya.\n\nHan prøvde ikke å skrive en bok. Men mens han så på kartet, begynte det å dukke opp folk mellom de malte trærne, som sloss og lette etter skatter.\n\n> Før jeg visste ordet av det, hadde jeg noen papirer foran meg og skrev en liste over kapitler. Hvor ofte har jeg ikke gjort det, og så ble det ikke noe mer!\n\nDen siste setningen er god å huske. Han levde av å skrive, og likevel førte de fleste ideene hans ingen steder. Denne ble til [*Skatten på sjørøverøya*](/s/treasure-island-tiquoi).\n\nPiraten Long John Silver begynte også med noe kjent. Stevenson tok en venn han beundret, fjernet vennligheten og de gode manerene, og beholdt styrken, motet og sjarmen.\n\nSå det var et kart, en gutt som kjedet seg, og en venn det var tatt noe bort fra. Ingen av dem er en romanidé. Han lekte med dem til de ble det."
  },
  {
   "heading": "Spør «hva om», og så «hvem går det ut over?»",
   "body": "«Hva om» er den mest kjente måten å finne en idé på, og den virker. Problemet er at den ofte stopper for tidlig.\n\n> Hva om alle klokkene i en by stoppet?\n\nDet er en fin tanke, og det skjer ingenting i den. Det er ingen der. Så still et spørsmål til: Hvem går det ut over? Let etter den det ville gått mest ut over.\n\n- **Bakeren** ville brent brødet.\n- **En gutt** som har lovet å møte noen klokka tolv, ville gått glipp av henne.\n- **Kvinnen som stoppet dem,** ville vært veldig stille ved middagsbordet.\n\nNå finnes det tre fortellinger, og de ligner ikke på hverandre. Den tredje er den underligste, for hun ville at det skulle skje. Hvorfor?\n\nBegynn med ting som er så vanlige at du ikke ser dem lenger, og endre bare én.\n\n- Hva om den nye naboen allerede visste hva du heter?\n- Hva om oppskriften til bestemor hadde et telefonnummer på baksiden?\n- Hva om det var ett barn for mye på klassebildet?\n\nSkriv ti, fort. De fem første er som regel fra filmer du har sett. Fra omtrent den sjuende begynner de å bli dine."
  },
  {
   "heading": "Snu på det alle vet",
   "body": "Velg en person, et sted eller et yrke, og skriv ned hva alle venter seg. Snu så på én av tingene, og forklar den.\n\n**Et fyrtårn.** Alle vet at det står ved havet, at det er ensomt der, og at det hjelper skip.\n\n- Det står midt i en skog. Hvem bygde det der, og hva var det som skulle komme?\n- Det er ikke ensomt der. Elleve mennesker bor i det, og alle vil ha rommet øverst.\n- Det hjelper ikke skip. Noen har endret lyset med noen få sekunder.\n\nDet er i forklaringen fortellingen ligger. «Et fyrtårn i en skog» er et bilde til å henge på veggen. «Et fyrtårn i en skog, fordi de som bygde det, hadde fått høre at havet var på vei» har mennesker i seg, og mye venting.\n\nDu kan gjøre dette med en bursdag, en skolebuss, en lege eller et bryllup. Det virker på gamle eventyr også. Hva vet alle om ulven?"
  },
  {
   "heading": "Samle på ting folk sier",
   "body": "Folk sier de utroligste ting i køen på apoteket. De merker det ikke, for de vet hva de mener. Det vet ikke du, og det er flaksen din.\n\n- «Jeg sa at det var bryllup, og han tok med hunden likevel.»\n- «Den døra bruker vi ikke.»\n- «Det går fint med henne, hun gjør det bare på torsdager.»\n\nDu trenger ikke den riktige forklaringen. Den er sikkert kjedelig. Finn på din egen.\n\nÅ høre feil er enda bedre. Hører du «den siste snøen i huset» når noen sa «den siste sønnen i huset», så behold din.\n\nTil dette trenger du et sted å legge dem, for de er borte om en time. Bruk et notat på mobilen eller en liten notatbok, og skriv én linje om dagen: en setning, en lukt, et rart skilt, et ansikt. Ikke spør deg selv om den er noe tess. En gang i måneden leser du hele listen og merker av linjene som fortsatt gjør deg nysgjerrig.\n\nEndre det som ville pekt på en virkelig person. En setning tilhører alle, det gjør ikke bekymringene til noen."
  },
  {
   "heading": "Begynn med en følelse, og gi den til en annen",
   "body": "Du har ikke vært detektiv eller dronning, men du vet hvordan det er å komme inn i et rom der alle slutter å snakke. Det er verdt mer enn research.\n\nTenk på et øyeblikk som fortsatt gjør deg varm i ansiktet, stolt eller rasende. Skriv ned bare følelsen og hva den handlet om. Endre så resten.\n\n- **Det som skjedde med deg:** Du vinket til en som vinket til personen bak deg.\n- **Følelsen:** Du trodde, i ett sekund, at det var du som var valgt.\n- **Gi den bort:** En soldat går i land fra et skip. En kvinne han aldri har sett, løper mot ham med åpne armer og kaller ham ved et annet navn. Han retter henne ikke.\n\nIngen kommer til å vite hvor det kom fra, og det kommer til å kjennes sant, for sekundet i midten er ditt.\n\nDette er også en trygg måte å skrive om noe som er nært for deg. Du kan legge det til et annet kontinent og et annet århundre og likevel si det du ville si."
  },
  {
   "heading": "Sett sammen to ting som ikke hører sammen",
   "body": "Én idé er ofte for tynn. To gnisser mot hverandre. Ta et sted og en hendelse, eller en person og et problem, som du aldri har sett i samme fortelling.\n\n- En talentkonkurranse, og en by der ingen har lov til å synge.\n- Et flyttebyrå, og et spøkelse som står på listen over møbler.\n- En stille bibliotekar, og en svært høylytt arv: elleve haner.\n\nHar du en liste over ting folk har sagt, så lukk øynene og sett fingeren på to linjer. *Den døra bruker vi ikke* og *ett barn for mye på klassebildet* hvisker allerede til hverandre.\n\nIkke bry deg om det blir tullete. Tullete ideer blir alvorlige når noen i fortellingen tar dem alvorlig. De elleve hanene er morsomme for oss. For bibliotekaren, som har en nabo med en nyfødt baby og en huseier som sa ingen husdyr, er de den verste uka i livet hennes."
  },
  {
   "heading": "Lån formen fra en fortelling du er glad i",
   "body": "«Men det er jo gjort før.» Det er det. To som ikke tåler hverandre, blir forelsket, en fremmed kommer til byen, et løfte viser seg å være vanskeligere å holde enn å gi. Disse formene er eldre enn bøkene, og ingen eier dem.\n\nDet som tilhører en forfatter, er hvordan formen ble fylt: setningene, karakterene, verdenen. La dem være, og ta bare skjelettet.\n\n1. Skriv ned en fortelling du er glad i, så kort du kan, uten navn. *En jente får ikke gå på fest. Noen hjelper henne, men bare til midnatt.*\n2. Endre hvem den handler om. *En nattsykepleier er ikke bedt i bryllupet til datteren sin.*\n3. Endre hva som står i veien. *Hun kan komme seg dit, men vakten hennes begynner ved midnatt.*\n\nDu ser kanskje fortsatt Askepott hvis du leter etter henne. Men sykepleieren har sine egne grunner, og en annen midnatt. Det kalles en gjenfortelling.\n\nHvis det du vil, er å skrive mer om karakterer en annen har laget, er det fanfiksjon. Det er en god måte å øve på, og det er ryddig å si at det er det."
  },
  {
   "heading": "Når ingenting kommer: ta en skriveøvelse",
   "body": "Noen dager ser du deg rundt og ser et bord. De dagene kan du la en annen stille spørsmålet. En skriveøvelse tar bort det vanskeligste, som er å ha alle muligheter på en gang.\n\nSi at øvelsen er: *Noen leverer tilbake en ting de lånte for tjue år siden.* Ikke bruk det første svaret. Skriv ned tre.\n\n1. En bok går tilbake til et bibliotek. Det er den de fleste tenker på.\n2. En nabo kommer tilbake med en stige, og det bor noen andre i huset.\n3. En kvinne leverer tilbake et navn. Hun har brukt navnet til søsteren siden de begge var nitten.\n\nDen tredje har mest i seg, og du hadde ikke kommet dit uten stigen.\n\nDet kommer en ny skriveøvelse hver uke i [Skribenthuben](/hub) på {{productName}}. «Skriv med denne øvelsen» åpner en ny fortelling med den, og «En annen øvelse» viser en tidligere hvis ukens lar deg kald. Du trenger en konto for å se den, og en blyant virker overalt.\n\nDu kan godt forlate øvelsen halvveis. Hvis kvinnen med navnet til søsteren ikke lenger har noe med lån å gjøre på side to, har øvelsen gjort jobben sin."
  },
  {
   "heading": "Er det en fortelling ennå? Fire spørsmål",
   "body": "En idé kan være vakker og likevel ikke føre noe sted. Før du begynner på kapittel én, eller når du har fem ideer og ikke klarer å velge, stiller du disse spørsmålene.\n\n- **Hvem handler den om?** Én person, selv om du ikke har et navn.\n- **Hva vil personen?** Noe du kunne ha sett at de får.\n- **Hva gjør det vanskelig?** Et menneske, en regel, en hemmelighet eller været.\n- **Hvorfor i dag?** Hva er annerledes enn i forrige uke?\n\nHer er fyrtårnet igjen.\n\n> Det står et fyrtårn midt i en skog.\n\nDet svarer ikke på noen av dem. Nå med svar:\n\n> Oda, 12, er den siste som fortsatt tenner lampen i skogsfyret. Familien hennes har gjort det i to hundre år, og alle ler av dem. I morges var det salt på ruta.\n\nEt kort svar som dette kalles en premiss. Kan du svare på tre, så begynn å skrive. Det fjerde kommer ofte på side to. Kan du bare svare på ett, legger du ideen tilbake på listen. Den er ikke dårlig, den venter på den andre halvdelen sin.\n\nNår to ideer er like gode, tar du den du stadig tenker på i dusjen. Dere kommer til å tilbringe mye tid sammen."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om ti linjer med «hva om» og ett kort avsnitt. Skriv dine egne først hvis du kan. Her er de fire siste av noens ti.\n\n- Hva om hittegodskontoret hadde noe av ditt som du aldri har mistet?\n- Hva om ett av husene i gata ikke hadde skygge?\n- Hva om tannlegen din nynnet på en sang som bare familien din kan?\n- Hva om den siste bussen hadde en passasjer som alltid satt der fra før?\n\n**Den som ble valgt:** hittegodskontoret.\n\n**Hvem går det ut over?** En som er nøye og aldri mister noe.\n\n> Ivo har aldri mistet en ting i hele sitt liv. Han har en liste. Så når hittegodskontoret ringer om en blå jakke med navnet hans sydd inn, drar han dit bare for å si at de tar feil. Jakken er i barnestørrelse. Den er fortsatt våt.\n\nDet finnes en person, og han vil noe lite: ha rett. Den våte jakken gjør det vanskelig. Vi vet ikke hvorfor i dag, og det er det første den som skriver, må finne ut.\n\nNoen av de tre andre er også gode. De går tilbake på listen."
  }
 ],
 "example": {
  "title": "Tidsmaskinen",
  "author": "H. G. Wells",
  "text": "Hele boka vokser ut av ett «hva om»: Hva om en mann kunne reise til en fjern framtid og se hvordan det gikk? Les det første kapittelet, og let etter det andre spørsmålet, hvem går det ut over? Wells plasserer noen fornuftige herrer i gode stoler etter middagen, og ingen av dem tror helt på ham.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Ti linjer og én person",
  "text": "Se deg rundt i rommet du er i. Skriv ti linjer som begynner med «hva om», hver om noe du kan se eller høre. Ikke stopp for å dømme dem. Går det tregere ved den sjette, så fortsett, for de rare kommer etter det.\n\nSett ring rundt den linjen du helst ville at en annen skrev ferdig for deg. Skriv så tre eller fire setninger om den det ville gått mest ut over.\n\nVil du vite hva personen gjør videre, begynner du en ny fortelling på {{productName}} og legger setningene i feltet som spør hvem den handler om.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ideer til fortellinger: sju måter å prøve i dag",
  "description": "Slik finner du ideer til fortellinger: Spør hva om, snu på det alle vet, ta en skriveøvelse og test om ideen din er en fortelling ennå.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan finder du en idé til en fortælling
select pg_temp.publish_guide_translation('finding-a-story-idea', 'da', $json${
 "title": "Sådan finder du en idé til en fortælling",
 "summary": "Små, almindelige steder at begynde, og hvordan du gør et af dem til en fortælling.",
 "subtitle": "Hvordan Skatteøen begyndte med et malet kort, syv måder at finde en idé på i dag og en hurtig test, der viser, om det er en fortælling endnu.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "For at finde en idé til en fortælling tager du noget almindeligt, du lagde mærke til i dag, laver én ting om og spørger, hvem der ville få et problem af det. En fuld bus er ikke en idé. En fuld bus, hvor alle står af ved det samme øde stoppested, er.\n\nIdéer kommer sjældent færdige. De kommer som et billede, en sætning, nogen sagde, eller en følelse, du fik i en korridor, og de fleste ser for små ud til at være noget værd. De, der virker fulde af idéer, har som regel lært at samle de små op.\n\nPrøv to eller tre af måderne herunder. Du har brug for én idé, der gør dig nysgerrig, og resten kan du lade ligge til en anden.",
 "steps": [
  {
   "heading": "Hvor en berømt idé kom fra: et malet kort",
   "body": "I en regnfuld ferie i Skotland holdt Robert Louis Stevenson en skoledreng med selskab. Drengen kunne godt lide at male, så Stevenson malede også. »Jeg lavede et kort over en ø,« skrev han senere, og han holdt så meget af formen, at han gav den et navn: Skatteøen.\n\nHan prøvede ikke at skrive en bog. Men mens han så på kortet, begyndte der at dukke mennesker op mellem de malede træer, som sloges og ledte efter skatte.\n\n> Før jeg vidste af det, havde jeg nogle papirer foran mig og var ved at skrive en liste over kapitler. Hvor ofte har jeg ikke gjort det, og så blev det ikke til mere!\n\nDen sidste sætning er god at huske. Han levede af at skrive, og alligevel førte de fleste af hans idéer ingen steder hen. Denne blev til [*Skatteøen*](/s/treasure-island-tiquoi).\n\nPiraten Long John Silver begyndte også med noget velkendt. Stevenson tog en ven, han beundrede, fjernede venligheden og de gode manerer og beholdt styrken, modet og charmen.\n\nSå der var et kort, en dreng, der kedede sig, og en ven, der var taget noget fra. Ingen af delene er en idé til en roman. Han legede med dem, indtil de var det."
  },
  {
   "heading": "Spørg »hvad nu hvis«, og så »hvem går det ud over?«",
   "body": "»Hvad nu hvis« er den mest kendte måde at finde en idé på, og den virker. Problemet er, at den tit stopper for tidligt.\n\n> Hvad nu hvis alle ure i en by gik i stå?\n\nDet er en fin tanke, og der sker ingenting i den. Der er ingen til stede. Så stil et spørgsmål mere: Hvem går det ud over? Led efter den, det ville gå mest ud over.\n\n- **Bageren** ville brænde brødet på.\n- **En dreng,** der har lovet at møde nogen klokken tolv, ville gå glip af hende.\n- **Kvinden, der stoppede dem,** ville være meget stille til aftensmaden.\n\nNu er der tre fortællinger, og de ligner ikke hinanden. Den tredje er den mærkeligste, for hun ville have, at det skulle ske. Hvorfor?\n\nBegynd med ting, der er så almindelige, at du ikke ser dem længere, og lav kun én af dem om.\n\n- Hvad nu hvis den nye nabo allerede vidste, hvad du hedder?\n- Hvad nu hvis din mormors opskrift havde et telefonnummer på bagsiden?\n- Hvad nu hvis der var ét barn for meget på klassebilledet?\n\nSkriv ti, hurtigt. De første fem er som regel fra film, du har set. Fra omkring den syvende begynder de at blive dine."
  },
  {
   "heading": "Vend op og ned på det, alle ved",
   "body": "Vælg en person, et sted eller et arbejde, og skriv ned, hvad alle forventer. Vend så en af tingene om, og forklar den.\n\n**Et fyrtårn.** Alle ved, at det står ved havet, at der er ensomt, og at det hjælper skibe.\n\n- Det står midt i en skov. Hvem byggede det der, og hvad var det, der skulle komme?\n- Der er ikke ensomt. Elleve mennesker bor i det, og alle vil have værelset øverst oppe.\n- Det hjælper ikke skibe. Nogen har ændret lyset med et par sekunder.\n\nDet er i forklaringen, fortællingen ligger. »Et fyrtårn i en skov« er et billede til væggen. »Et fyrtårn i en skov, fordi de, der byggede det, havde fået at vide, at havet var på vej« har mennesker i sig og en lang ventetid.\n\nDu kan gøre det med en fødselsdag, en skolebus, en læge eller et bryllup. Det virker også på gamle eventyr. Hvad ved alle om ulven?"
  },
  {
   "heading": "Saml på det, folk siger",
   "body": "Folk siger de mest utrolige ting i køen på apoteket. De lægger ikke mærke til det, for de ved, hvad de mener. Det ved du ikke, og det er dit held.\n\n- »Jeg sagde, det var et bryllup, og han tog hunden med alligevel.«\n- »Den dør bruger vi ikke.«\n- »Hun har det fint, hun gør det kun om torsdagen.«\n\nDu har ikke brug for den rigtige forklaring. Den er sikkert kedelig. Find på din egen.\n\nAt høre forkert er endnu bedre. Hvis du hører »den sidste sne i huset«, når nogen sagde »den sidste søn i huset«, så behold din.\n\nTil det har du brug for et sted at lægge dem, for de er væk om en time. Brug en note på telefonen eller en lille notesbog, og skriv én linje om dagen: en sætning, en lugt, et mærkeligt skilt, et ansigt. Spørg ikke dig selv, om den er god. En gang om måneden læser du hele listen og sætter mærke ved de linjer, der stadig gør dig nysgerrig.\n\nLav det om, som ville pege på et virkeligt menneske. En sætning tilhører alle, det gør andres problemer ikke."
  },
  {
   "heading": "Begynd med en følelse, og giv den til en anden",
   "body": "Du har ikke været detektiv eller dronning, men du ved, hvordan det er at komme ind i et rum, hvor alle holder op med at tale. Det er mere værd end research.\n\nTænk på et øjeblik, der stadig gør dig varm i ansigtet, stolt eller rasende. Skriv kun følelsen ned, og hvad den handlede om. Lav så resten om.\n\n- **Det, der skete for dig:** Du vinkede til en, der vinkede til personen bag dig.\n- **Følelsen:** Du troede, i ét sekund, at det var dig, der var valgt.\n- **Giv den væk:** En soldat går i land fra et skib. En kvinde, han aldrig har set, løber imod ham med åbne arme og kalder ham ved et andet navn. Han retter hende ikke.\n\nIngen får at vide, hvor det kom fra, og det vil føles sandt, for sekundet i midten er dit.\n\nDet er også en tryg måde at skrive om noget, der ligger dig nært. Du kan lægge det på et andet kontinent og i et andet århundrede og stadig sige det, du ville sige."
  },
  {
   "heading": "Sæt to ting sammen, der ikke hører sammen",
   "body": "Én idé er tit for tynd. To gnider mod hinanden. Tag et sted og en begivenhed, eller en person og et problem, som du aldrig har set i samme fortælling.\n\n- Et talentshow, og en by, hvor ingen må synge.\n- Et flyttefirma, og et spøgelse, der står på listen over møbler.\n- En stille bibliotekar, og en meget højlydt arv: elleve haner.\n\nHvis du har en liste over ting, folk har sagt, så luk øjnene, og sæt fingeren på to linjer. *Den dør bruger vi ikke* og *ét barn for meget på klassebilledet* hvisker allerede til hinanden.\n\nTag det roligt, hvis det bliver fjollet. Fjollede idéer bliver alvorlige, når nogen i fortællingen tager dem alvorligt. De elleve haner er sjove for os. For bibliotekaren, som har en nabo med en nyfødt baby og en udlejer, der sagde ingen husdyr, er de den værste uge i hendes liv."
  },
  {
   "heading": "Lån formen fra en fortælling, du elsker",
   "body": "»Men det er jo gjort før.« Det er det. To, der ikke kan udstå hinanden, bliver forelskede, en fremmed kommer til byen, et løfte viser sig at være sværere at holde end at give. De former er ældre end bøgerne, og ingen ejer dem.\n\nDet, der tilhører en forfatter, er, hvordan formen blev fyldt ud: sætningerne, karaktererne, verdenen. Lad dem være, og tag kun skelettet.\n\n1. Skriv en fortælling, du elsker, ned, så kort du kan, uden navne. *En pige må ikke komme med til en fest. Nogen hjælper hende, men kun til midnat.*\n2. Lav om på, hvem den handler om. *En natsygeplejerske er ikke inviteret til sin datters bryllup.*\n3. Lav om på, hvad der står i vejen. *Hun kan godt nå frem, men hendes vagt begynder ved midnat.*\n\nMåske ser du stadig Askepot, hvis du leder efter hende. Men sygeplejersken har sine egne grunde og en anden midnat. Det kaldes en genfortælling.\n\nHvis du gerne vil skrive mere om karakterer, en anden har skabt, er det fanfiktion. Det er en god måde at øve sig på, og det er fair at sige, at det er det."
  },
  {
   "heading": "Når der ikke kommer noget: brug en skriveidé",
   "body": "Nogle dage ser du dig omkring og ser et bord. De dage kan du lade en anden stille spørgsmålet. En skriveidé fjerner det sværeste, nemlig at have alle muligheder på én gang.\n\nSig, at skriveidéen er: *Nogen afleverer en ting, de lånte for tyve år siden.* Brug ikke det første svar. Skriv tre ned.\n\n1. En bog kommer tilbage til et bibliotek. Det er den, de fleste tænker på.\n2. En nabo kommer tilbage med en stige, og der bor en anden i huset.\n3. En kvinde afleverer et navn. Hun har brugt sin søsters, siden de begge var nitten.\n\nDen tredje har mest i sig, og du var ikke nået dertil uden stigen.\n\nDer er en ny skriveidé hver uge i [Skribenthubben](/hub) på {{productName}}. »Skriv ud fra denne idé« åbner en ny fortælling med den, og »En anden skriveidé« viser en tidligere, hvis ugens lader dig kold. Du skal have en konto for at se den, og en blyant virker overalt.\n\nDu må gerne gå fra skriveidéen halvvejs. Hvis kvinden med søsterens navn ikke længere har noget med lån at gøre på side to, har skriveidéen gjort sit arbejde."
  },
  {
   "heading": "Er det en fortælling endnu? Fire spørgsmål",
   "body": "En idé kan være smuk og alligevel ikke føre nogen steder hen. Før du begynder på kapitel et, eller når du har fem idéer og ikke kan vælge, så stil disse spørgsmål.\n\n- **Hvem handler den om?** Én person, også selvom du ikke har et navn.\n- **Hvad vil personen?** Noget, du ville kunne se dem få.\n- **Hvad gør det svært?** Et menneske, en regel, en hemmelighed eller vejret.\n- **Hvorfor i dag?** Hvad er anderledes end i sidste uge?\n\nHer er fyrtårnet igen.\n\n> Der står et fyrtårn midt i en skov.\n\nDet svarer ikke på nogen af dem. Nu med svar:\n\n> Oda, 12, er den sidste, der stadig tænder lampen i fyrtårnet i skoven. Hendes familie har gjort det i to hundrede år, og alle griner ad dem. I morges var der salt på ruden.\n\nEt kort svar som dette kaldes en præmis. Kan du svare på tre, så begynd at skrive. Det fjerde kommer tit på side to. Kan du kun svare på ét, så læg idéen tilbage på listen. Den er ikke dårlig, den venter på sin anden halvdel.\n\nNår to idéer er lige gode, så tag den, du bliver ved med at tænke på i badet. I kommer til at tilbringe meget tid sammen."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen nedenfor beder om ti linjer med »hvad nu hvis« og et kort afsnit. Skriv dine egne først, hvis du kan. Her er de sidste fire af en andens ti.\n\n- Hvad nu hvis hittegodskontoret havde noget af dit, som du aldrig har tabt?\n- Hvad nu hvis et af husene på gaden ikke havde nogen skygge?\n- Hvad nu hvis din tandlæge nynnede en sang, som kun din familie kender?\n- Hvad nu hvis den sidste bus havde en passager, der altid sad der i forvejen?\n\n**Den, der blev valgt:** hittegodskontoret.\n\n**Hvem går det ud over?** En, der er omhyggelig og aldrig mister noget.\n\n> Ivo har aldrig mistet noget i hele sit liv. Han har en liste. Så da hittegodskontoret ringer om en blå frakke med hans navn syet ind, tager han kun derhen for at sige, at de tager fejl. Frakken er i børnestørrelse. Den er stadig våd.\n\nDer er en person, og han vil noget småt: have ret. Den våde frakke gør det svært. Vi ved ikke, hvorfor det er i dag, og det er det første, den, der skriver, må finde ud af.\n\nNogle af de tre andre er også gode. De kommer tilbage på listen."
  }
 ],
 "example": {
  "title": "Tidsmaskinen",
  "author": "H. G. Wells",
  "text": "Hele bogen vokser ud af ét »hvad nu hvis«: Hvad nu hvis en mand kunne rejse til en fjern fremtid og se, hvordan det gik? Læs det første kapitel, og led efter det andet spørgsmål, hvem går det ud over? Wells sætter et par fornuftige herrer i gode stole efter middagen, og ingen af dem tror helt på ham.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Ti linjer og én person",
  "text": "Se dig omkring i det rum, du er i. Skriv ti linjer, der begynder med »hvad nu hvis«, hver om noget, du kan se eller høre. Stop ikke for at dømme dem. Går det langsommere ved den sjette, så fortsæt, for de skæve kommer bagefter.\n\nSæt ring om den linje, du helst ville have en anden til at skrive færdig for dig. Skriv så tre eller fire sætninger om den, det ville gå mest ud over.\n\nVil du vide, hvad personen gør nu, så begynd en ny fortælling på {{productName}}, og læg sætningerne i feltet, der spørger, hvem den handler om.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Idéer til fortællinger: syv måder at prøve i dag",
  "description": "Sådan finder du idéer til fortællinger: Spørg hvad nu hvis, vend op og ned på det, alle ved, brug en skriveidé, og test, om din idé er en fortælling endnu.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Ideen für Geschichten finden
select pg_temp.publish_guide_translation('finding-a-story-idea', 'de', $json${
 "title": "Ideen für Geschichten finden",
 "summary": "Kleine, alltägliche Anfänge, und wie aus einem davon eine Geschichte wird.",
 "subtitle": "Wie Die Schatzinsel mit einer gemalten Karte begann, sieben Wege zu einer Idee noch heute und ein schneller Test, ob es schon eine Geschichte ist.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "Um eine Idee für eine Geschichte zu finden, nimm etwas Gewöhnliches, das dir heute aufgefallen ist, ändere eine Sache daran und frag, wer dadurch ein Problem bekäme. Ein voller Bus ist keine Idee. Ein voller Bus, in dem alle an derselben einsamen Haltestelle aussteigen, schon.\n\nIdeen kommen selten fertig an. Sie kommen als Bild, als Satz, den jemand gesagt hat, oder als Gefühl, das du in einem Flur hattest, und die meisten wirken zu klein, um etwas wert zu sein. Wer voller Ideen zu stecken scheint, hat meistens gelernt, die kleinen aufzuheben.\n\nProbier zwei oder drei der Wege weiter unten. Du brauchst eine Idee, die dich neugierig macht, und den Rest kannst du jemand anderem überlassen.",
 "steps": [
  {
   "heading": "Woher eine berühmte Idee kam: eine gemalte Karte",
   "body": "In verregneten Ferien in Schottland leistete Robert Louis Stevenson einem Schuljungen Gesellschaft. Der Junge malte gern, also malte Stevenson mit. „Ich machte die Karte einer Insel“, schrieb er später, und ihre Form gefiel ihm so sehr, dass er ihr einen Namen gab: die Schatzinsel.\n\nEr wollte kein Buch schreiben. Aber während er die Karte ansah, tauchten zwischen den gemalten Bäumen Leute auf, die kämpften und nach Schätzen suchten.\n\n> Ehe ich mich’s versah, hatte ich ein paar Blätter vor mir und schrieb eine Liste von Kapiteln. Wie oft habe ich das getan, und weiter wurde nichts daraus!\n\nDen letzten Satz solltest du dir merken. Er lebte vom Schreiben, und trotzdem führten die meisten seiner Ideen nirgendwohin. Aus dieser wurde [*Die Schatzinsel*](/s/treasure-island-tiquoi).\n\nAuch der Pirat Long John Silver begann mit etwas Vertrautem. Stevenson nahm einen Freund, den er bewunderte, strich die Freundlichkeit und die guten Manieren und behielt die Kraft, den Mut und den Charme.\n\nEs gab also eine Karte, einen gelangweilten Jungen und einen Freund, dem etwas fehlte. Nichts davon ist eine Idee für einen Roman. Er spielte damit, bis es eine war."
  },
  {
   "heading": "Frag „was wäre, wenn“ und dann „wen trifft es?“",
   "body": "„Was wäre, wenn“ ist der bekannteste Weg zu einer Idee, und er funktioniert. Nur hört er oft zu früh auf.\n\n> Was wäre, wenn in einer Stadt alle Uhren stehen blieben?\n\nDas ist ein schöner Gedanke, und es passiert nichts darin. Es ist niemand da. Stell also eine zweite Frage: Wen trifft es? Such den Menschen, den es am härtesten treffen würde.\n\n- **Dem Bäcker** würde das Brot verbrennen.\n- **Ein Junge,** der um zwölf mit einem Mädchen verabredet ist, würde sie verpassen.\n- **Die Frau, die sie angehalten hat,** wäre beim Abendessen sehr still.\n\nJetzt gibt es drei Geschichten, und sie ähneln sich nicht. Die dritte ist die seltsamste, denn die Frau wollte, dass es passiert. Warum?\n\nFang mit Dingen an, die so normal sind, dass du sie nicht mehr siehst, und ändere nur eins.\n\n- Was wäre, wenn der neue Nachbar deinen Namen schon wüsste?\n- Was wäre, wenn auf der Rückseite von Omas Rezept eine Telefonnummer stünde?\n- Was wäre, wenn auf dem Klassenfoto ein Kind zu viel wäre?\n\nSchreib zehn, schnell. Die ersten fünf stammen meistens aus Filmen, die du gesehen hast. Ab der siebten ungefähr werden es deine."
  },
  {
   "heading": "Dreh um, was alle wissen",
   "body": "Nimm einen Menschen, einen Ort oder einen Beruf und schreib auf, was alle erwarten. Dreh dann eins davon um und erklär es.\n\n**Ein Leuchtturm.** Alle wissen, dass er am Meer steht, dass es dort einsam ist und dass er Schiffen hilft.\n\n- Er steht mitten im Wald. Wer hat ihn dort gebaut, und was sollte da kommen?\n- Es ist dort nicht einsam. Elf Leute wohnen darin, und alle wollen das Zimmer ganz oben.\n- Er hilft den Schiffen nicht. Jemand hat das Licht um ein paar Sekunden verstellt.\n\nIn der Erklärung steckt die Geschichte. „Ein Leuchtturm im Wald“ ist ein Bild für die Wand. In „ein Leuchtturm im Wald, weil man den Leuten, die ihn bauten, gesagt hatte, dass das Meer kommt“ stecken Menschen und ein langes Warten.\n\nDas geht auch mit einem Geburtstag, einem Schulbus, einem Arzt oder einer Hochzeit. Es klappt sogar mit alten Märchen. Was wissen alle über den Wolf?"
  },
  {
   "heading": "Sammle, was Leute sagen",
   "body": "In der Schlange in der Apotheke sagen Leute unglaubliche Dinge. Sie merken es nicht, weil sie wissen, was sie meinen. Du weißt es nicht, und das ist dein Glück.\n\n- „Ich hab ihm gesagt, dass es eine Hochzeit ist, und er hat den Hund trotzdem mitgebracht.“\n- „Die Tür benutzen wir nicht.“\n- „Ihr geht’s gut, sie macht das nur donnerstags.“\n\nDie echte Erklärung brauchst du nicht. Sie ist wahrscheinlich langweilig. Denk dir eine eigene aus.\n\nNoch besser ist es, sich zu verhören. Wenn du „das ist der letzte Schnee“ hörst, obwohl jemand „das ist der letzte Schrei“ gesagt hat, behalt deins.\n\nDafür brauchst du einen Platz, denn nach einer Stunde sind die Sätze weg. Nimm eine Notiz im Handy oder ein kleines Heft und schreib eine Zeile am Tag: einen Satz, einen Geruch, ein seltsames Schild, ein Gesicht. Frag dich nicht, ob das was taugt. Einmal im Monat liest du die ganze Liste und markierst die Zeilen, die dich immer noch neugierig machen.\n\nÄndere, was auf einen echten Menschen hinweisen würde. Ein Satz gehört allen, der Kummer von jemandem nicht."
  },
  {
   "heading": "Fang mit einem Gefühl an und gib es jemand anderem",
   "body": "Du hast noch nie einen Mordfall gelöst oder ein Land regiert, aber du weißt, wie es ist, in einen Raum zu kommen, in dem alle verstummen. Das ist mehr wert als Recherche.\n\nDenk an einen Moment, der dich immer noch rot werden lässt, stolz macht oder wütend. Schreib nur das Gefühl auf und worum es dabei ging. Ändere dann den Rest.\n\n- **Was dir passiert ist:** Du hast jemandem zugewinkt, der dem Menschen hinter dir gewinkt hat.\n- **Das Gefühl:** Eine Sekunde lang hast du geglaubt, du wärst gemeint.\n- **Gib es weiter:** Ein Soldat kommt von einem Schiff. Eine Frau, die er noch nie gesehen hat, läuft mit offenen Armen auf ihn zu und nennt ihn bei einem anderen Namen. Er sagt nichts dagegen.\n\nNiemand wird wissen, woher das kommt, und es wird sich wahr anfühlen, weil die Sekunde in der Mitte dir gehört.\n\nSo kannst du auch gefahrlos über etwas schreiben, das dir nahegeht. Du kannst es auf einen anderen Kontinent und in ein anderes Jahrhundert verlegen und trotzdem sagen, was du sagen wolltest."
  },
  {
   "heading": "Bring zwei Dinge zusammen, die nicht zusammengehören",
   "body": "Eine Idee ist oft zu dünn. Zwei reiben sich aneinander. Nimm einen Ort und ein Ereignis oder einen Menschen und ein Problem, die du noch nie in derselben Geschichte gesehen hast.\n\n- Eine Talentshow und eine Stadt, in der niemand singen darf.\n- Eine Umzugsfirma und ein Gespenst, das auf der Möbelliste steht.\n- Eine stille Bibliothekarin und ein sehr lautes Erbe: elf Hähne.\n\nWenn du schon eine Liste mit gehörten Sätzen hast, mach die Augen zu und leg den Finger auf zwei Zeilen. *Die Tür benutzen wir nicht* und *auf dem Klassenfoto ist ein Kind zu viel* flüstern schon miteinander.\n\nMach dir nichts draus, wenn es albern wird. Alberne Ideen werden ernst, wenn jemand in der Geschichte sie ernst nimmt. Für uns sind die elf Hähne lustig. Für die Bibliothekarin, die eine Nachbarin mit einem neugeborenen Baby hat und einen Vermieter, der keine Haustiere erlaubt, sind sie die schlimmste Woche ihres Lebens."
  },
  {
   "heading": "Leih dir die Form einer Geschichte, die du liebst",
   "body": "„Aber das gibt es doch schon.“ Stimmt. Zwei, die sich nicht ausstehen können, verlieben sich, ein Fremder kommt in die Stadt, ein Versprechen ist schwerer zu halten als zu geben. Diese Formen sind älter als Bücher, und sie gehören niemandem.\n\nWer eine Geschichte schreibt, dem gehört, womit die Form gefüllt ist: die Sätze, die Figuren, die Welt. Lass das alles dort und nimm nur das Gerüst.\n\n1. Schreib eine Geschichte, die du liebst, so knapp wie möglich auf, ohne Namen. *Ein Mädchen darf nicht auf ein Fest. Jemand hilft ihr, aber nur bis Mitternacht.*\n2. Ändere, um wen es geht. *Eine Nachtschwester ist nicht zur Hochzeit ihrer Tochter eingeladen.*\n3. Ändere, was im Weg steht. *Sie kann hinkommen, aber ihre Schicht fängt um Mitternacht an.*\n\nVielleicht siehst du immer noch Aschenputtel, wenn du nach ihr suchst. Aber die Nachtschwester hat ihre eigenen Gründe und eine andere Mitternacht. So etwas nennt man eine Neuerzählung.\n\nWenn du lieber mehr über Figuren schreiben willst, die jemand anderes erfunden hat, ist das Fanfiction. Damit übt es sich gut, und es ist fair, dazuzusagen, dass es welche ist."
  },
  {
   "heading": "Wenn nichts kommt: nimm einen Schreibimpuls",
   "body": "An manchen Tagen schaust du dich um und siehst einen Tisch. Dann lass jemand anderen die Frage stellen. Ein Schreibimpuls nimmt dir das Schwerste ab, nämlich alle Möglichkeiten auf einmal zu haben.\n\nSagen wir, der Impuls heißt: *Jemand gibt etwas zurück, das vor zwanzig Jahren geliehen wurde.* Nimm nicht die erste Antwort. Schreib drei auf.\n\n1. Ein Buch kommt in die Bibliothek zurück. Daran denken die meisten.\n2. Ein Nachbar bringt eine Leiter zurück, und im Haus wohnt jemand anderes.\n3. Eine Frau gibt einen Namen zurück. Sie benutzt den ihrer Schwester, seit beide neunzehn waren.\n\nIn der dritten steckt am meisten, und ohne die Leiter wärst du nicht dort angekommen.\n\nIm [Schreib-Hub](/hub) auf {{productName}} gibt es jede Woche einen neuen Schreibimpuls. „Zu diesem Impuls schreiben“ öffnet damit eine neue Geschichte, und „Anderer Schreibimpuls“ zeigt einen früheren, wenn dich der aktuelle kaltlässt. Um ihn zu sehen, brauchst du ein Konto, und ein Bleistift geht überall.\n\nDu darfst den Impuls auf halbem Weg liegen lassen. Wenn die Frau mit dem Namen ihrer Schwester auf Seite zwei nichts mehr mit Leihen zu tun hat, hat er seine Arbeit getan."
  },
  {
   "heading": "Ist es schon eine Geschichte? Vier Fragen",
   "body": "Eine Idee kann schön sein und trotzdem nirgendwohin führen. Bevor du Kapitel eins anfängst, oder wenn du fünf Ideen hast und dich nicht entscheiden kannst, stell diese Fragen.\n\n- **Um wen geht es?** Ein Mensch, auch wenn du noch keinen Namen hast.\n- **Was will dieser Mensch?** Etwas, bei dem man sehen könnte, dass er es bekommt.\n- **Was macht es schwer?** Ein Mensch, eine Regel, ein Geheimnis oder das Wetter.\n- **Warum heute?** Was ist anders als letzte Woche?\n\nHier ist noch einmal der Leuchtturm.\n\n> Mitten im Wald steht ein Leuchtturm.\n\nDas beantwortet keine davon. Jetzt mit Antworten:\n\n> Oda, 12, ist die Letzte, die im Leuchtturm im Wald noch die Lampe anzündet. Ihre Familie macht das seit zweihundert Jahren, und alle lachen über sie. Heute Morgen ist Salz am Fenster.\n\nSo eine kurze Antwort nennt man Prämisse. Wenn du drei beantworten kannst, fang an zu schreiben. Die vierte kommt oft auf Seite zwei. Wenn du nur eine beantworten kannst, setz die Idee wieder auf die Liste. Sie ist nicht schlecht, sie wartet auf ihre zweite Hälfte.\n\nWenn zwei Ideen gleich gut sind, nimm die, an die du unter der Dusche denkst. Ihr werdet viel Zeit miteinander verbringen."
  },
  {
   "heading": "Eine mögliche Lösung der Übung",
   "body": "Die Übung unten verlangt zehn Zeilen mit „was wäre, wenn“ und einen kurzen Absatz. Schreib zuerst deine eigenen, wenn du kannst. Hier sind die letzten vier von zehn, die jemand geschrieben hat.\n\n- Was wäre, wenn im Fundbüro etwas von dir läge, das du nie verloren hast?\n- Was wäre, wenn ein Haus in der Straße keinen Schatten hätte?\n- Was wäre, wenn dein Zahnarzt ein Lied summte, das nur deine Familie kennt?\n- Was wäre, wenn im letzten Bus jemand säße, der immer schon drin ist?\n\n**Ausgewählt wurde:** das Fundbüro.\n\n**Wen trifft es?** Jemanden, der sorgfältig ist und nie etwas verliert.\n\n> Ivo hat in seinem ganzen Leben noch nichts verloren. Er hat eine Liste. Als das Fundbüro wegen eines blauen Mantels anruft, in den sein Name eingenäht ist, geht er nur hin, um ihnen zu sagen, dass sie sich irren. Der Mantel hat Kindergröße. Er ist noch nass.\n\nDa ist ein Mensch, und er will etwas Kleines: recht haben. Der nasse Mantel macht das schwer. Warum heute, wissen wir nicht, und das muss man beim Schreiben als Erstes herausfinden.\n\nAuch von den anderen dreien sind einige gut. Sie kommen zurück auf die Liste."
  }
 ],
 "example": {
  "title": "Die Zeitmaschine",
  "author": "H. G. Wells",
  "text": "Das ganze Buch wächst aus einem „was wäre, wenn“: Was wäre, wenn ein Mann in die ferne Zukunft reisen und nachsehen könnte, was daraus geworden ist? Lies das erste Kapitel und such nach der zweiten Frage: Wen trifft es? Wells setzt ein paar vernünftige Herren nach dem Essen in bequeme Sessel, und keiner glaubt ihm so ganz.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Zehn Zeilen und ein Mensch",
  "text": "Schau dich in dem Raum um, in dem du bist. Schreib zehn Zeilen, die mit „was wäre, wenn“ anfangen, jede über etwas, das du siehst oder hörst. Halt nicht an, um sie zu beurteilen. Wenn es bei der sechsten zäh wird, mach weiter, denn die schrägen kommen danach.\n\nKreis die Zeile ein, die am liebsten jemand anderes für dich zu Ende schreiben sollte. Schreib dann drei oder vier Sätze über den Menschen, den es am härtesten treffen würde.\n\nWenn du wissen willst, was dieser Mensch als Nächstes tut, fang auf {{productName}} eine neue Geschichte an und setz die Sätze in das Feld, das fragt, um wen es geht.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ideen für Geschichten finden: sieben Wege für heute",
  "description": "So findest du Ideen für Geschichten: Frag „was wäre, wenn“, dreh um, was alle wissen, nimm einen Schreibimpuls und teste, ob es schon eine Geschichte ist.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Trouver une idée d’histoire
select pg_temp.publish_guide_translation('finding-a-story-idea', 'fr', $json${
 "title": "Trouver une idée d’histoire",
 "summary": "Des points de départ petits et ordinaires, et comment en tirer une histoire.",
 "subtitle": "Comment L’Île au trésor a commencé par une carte peinte, sept façons de trouver une idée aujourd’hui et un test rapide pour voir si c’est déjà une histoire.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "Pour trouver une idée d’histoire, prends une chose ordinaire que tu as remarquée aujourd’hui, changes-y un seul détail et demande-toi à qui ça poserait un problème. Un bus plein n’est pas une idée. Un bus plein où tout le monde descend au même arrêt désert en est une.\n\nLes idées arrivent rarement toutes faites. Elles arrivent sous la forme d’une image, d’une phrase entendue ou d’une impression dans un couloir, et la plupart ont l’air trop petites pour valoir quelque chose. Les gens qui semblent pleins d’idées ont en général appris à ramasser les petites.\n\nEssaie deux ou trois des façons ci-dessous. Il te faut une seule idée qui t’intrigue, et tu peux laisser le reste à quelqu’un d’autre.",
 "steps": [
  {
   "heading": "D’où est venue une idée célèbre : une carte peinte",
   "body": "Pendant des vacances pluvieuses en Écosse, Robert Louis Stevenson tenait compagnie à un écolier. Le garçon aimait peindre, alors Stevenson peignait aussi. « Je fis la carte d’une île », a-t-il écrit plus tard, et sa forme lui plut tant qu’il lui donna un nom : l’île au trésor.\n\nIl n’essayait pas d’écrire un livre. Mais pendant qu’il regardait la carte, des gens se mirent à apparaître entre les arbres peints, à se battre et à chercher un trésor.\n\n> Avant même de m’en rendre compte, j’avais du papier devant moi et j’écrivais une liste de chapitres. Combien de fois l’ai-je fait, sans que la chose aille plus loin !\n\nCette dernière phrase est bonne à retenir. Écrire était son métier, et la plupart de ses idées n’ont mené nulle part. Celle-ci est devenue [*L’Île au trésor*](/s/treasure-island-tiquoi).\n\nLe pirate Long John Silver est parti, lui aussi, de quelque chose de familier. Stevenson a pris un ami qu’il admirait, lui a retiré la gentillesse et les bonnes manières, et a gardé la force, le courage et le charme.\n\nIl y avait donc une carte, un garçon qui s’ennuyait et un ami à qui il manquait quelque chose. Rien de tout ça n’est une idée de roman. Il a joué avec jusqu’à ce que ça en devienne une."
  },
  {
   "heading": "Demande « et si », puis « à qui ça pose un problème ? »",
   "body": "« Et si » est la façon la plus connue de trouver une idée, et elle marche. L’ennui, c’est qu’on s’arrête souvent trop tôt.\n\n> Et si toutes les horloges d’une ville s’arrêtaient ?\n\nC’est une jolie pensée, et il ne s’y passe rien. Il n’y a personne. Alors pose une deuxième question : à qui ça pose un problème ? Cherche la personne à qui ça poserait le plus gros problème.\n\n- **Le boulanger** ferait brûler le pain.\n- **Un garçon** qui a promis de retrouver quelqu’un à midi la manquerait.\n- **La femme qui les a arrêtées** serait très silencieuse au dîner.\n\nMaintenant il y a trois histoires, et elles ne se ressemblent pas. La troisième est la plus étrange, parce qu’elle voulait que ça arrive. Pourquoi ?\n\nPars de choses si normales que tu ne les vois plus, et n’en change qu’une.\n\n- Et si le nouveau voisin connaissait déjà ton nom ?\n- Et si la recette de ta grand-mère avait un numéro de téléphone au dos ?\n- Et s’il y avait un enfant de trop sur la photo de classe ?\n\nÉcris-en dix, vite. Les cinq premières viennent en général de films que tu as vus. À partir de la septième environ, elles commencent à être à toi."
  },
  {
   "heading": "Retourne ce que tout le monde sait",
   "body": "Choisis une personne, un lieu ou un métier, et note ce à quoi tout le monde s’attend. Retourne ensuite une de ces choses et explique-la.\n\n**Un phare.** Tout le monde sait qu’il est au bord de la mer, qu’on y est seul et qu’il aide les bateaux.\n\n- Il est au milieu d’une forêt. Qui l’a construit là, et qu’est-ce qui devait arriver ?\n- On n’y est pas seul. Onze personnes y habitent, et toutes veulent la chambre du haut.\n- Il n’aide pas les bateaux. Quelqu’un a décalé la lumière de quelques secondes.\n\nC’est dans l’explication que se trouve l’histoire. « Un phare dans une forêt », c’est un tableau à mettre au mur. « Un phare dans une forêt, parce qu’on avait dit à ceux qui l’ont construit que la mer arrivait », il y a des gens là-dedans, et une longue attente.\n\nTu peux faire ça avec un anniversaire, un bus scolaire, un médecin ou un mariage. Ça marche aussi avec les vieux contes. Que sait tout le monde sur le loup ?"
  },
  {
   "heading": "Collectionne ce que disent les gens",
   "body": "Les gens disent des choses extraordinaires dans la file de la pharmacie. Ils ne s’en rendent pas compte, parce qu’ils savent de quoi ils parlent. Toi, tu ne le sais pas, et c’est ta chance.\n\n- « Je lui ai dit que c’était un mariage, et il a quand même amené le chien. »\n- « Cette porte-là, on ne s’en sert pas. »\n- « Elle va bien, elle ne fait ça que le jeudi. »\n\nTu n’as pas besoin de la vraie explication. Elle est sans doute ennuyeuse. Invente la tienne.\n\nEntendre de travers, c’est encore mieux. Si tu entends « il a perdu l’été » alors que quelqu’un a dit « il a perdu les clés », garde ta version.\n\nPour ça, il te faut un endroit où les mettre, parce qu’au bout d’une heure elles ont disparu. Prends une note sur ton téléphone ou un petit carnet, et écris une ligne par jour : une phrase, une odeur, un panneau bizarre, un visage. Ne te demande pas si c’est bon. Une fois par mois, relis toute la liste et marque les lignes qui t’intriguent encore.\n\nChange ce qui désignerait une vraie personne. Une phrase est à tout le monde, les ennuis de quelqu’un, non."
  },
  {
   "heading": "Pars d’une émotion et donne-la à quelqu’un d’autre",
   "body": "Tu n’as jamais mené d’enquête ni porté de couronne, mais tu sais ce que c’est que d’entrer dans une pièce où tout le monde se tait. Ça vaut plus que des recherches.\n\nPense à un moment qui te fait encore rougir, de honte, de fierté ou de colère. Note seulement l’émotion et ce qui l’a provoquée. Puis change le reste.\n\n- **Ce qui t’est arrivé :** tu as fait signe à quelqu’un qui faisait signe à la personne derrière toi.\n- **L’émotion :** tu as cru, une seconde, que ce signe était pour toi.\n- **Donne-la :** un soldat descend d’un bateau. Une femme qu’il n’a jamais vue court vers lui, les bras ouverts, et l’appelle par un autre nom. Il ne la détrompe pas.\n\nPersonne ne saura d’où ça vient, et ça sonnera vrai, parce que la seconde du milieu est à toi.\n\nC’est aussi une façon sûre d’écrire sur quelque chose qui te touche de près. Tu peux le déplacer sur un autre continent et dans un autre siècle, et dire quand même ce que tu voulais dire."
  },
  {
   "heading": "Réunis deux choses qui ne vont pas ensemble",
   "body": "Une seule idée est souvent trop mince. Deux vont se frotter l’une à l’autre. Prends un lieu et un événement, ou une personne et un problème, que tu n’as jamais vus dans la même histoire.\n\n- Un concours de talents, et une ville où personne n’a le droit de chanter.\n- Une entreprise de déménagement, et un fantôme inscrit sur la liste des meubles.\n- Une bibliothécaire discrète, et un héritage très bruyant : onze coqs.\n\nSi tu as une liste de phrases entendues, ferme les yeux et pose le doigt sur deux lignes. *Cette porte-là, on ne s’en sert pas* et *un enfant de trop sur la photo de classe* se parlent déjà à voix basse.\n\nNe t’inquiète pas si le résultat est idiot. Les idées idiotes deviennent sérieuses quand quelqu’un dans l’histoire les prend au sérieux. Pour nous, les onze coqs sont drôles. Pour la bibliothécaire, qui a une voisine avec un nouveau-né et un propriétaire qui a dit pas d’animaux, c’est la pire semaine de sa vie."
  },
  {
   "heading": "Emprunte la forme d’une histoire que tu aimes",
   "body": "« Mais ça a déjà été fait. » Oui. Deux personnes qui ne se supportent pas tombent amoureuses, un inconnu arrive en ville, une promesse se révèle plus difficile à tenir qu’à faire. Ces formes sont plus vieilles que les livres, et elles ne sont à personne.\n\nCe qui appartient à un auteur, c’est la façon dont il a rempli la forme : ses phrases, ses personnages, son monde. Laisse-les-lui et ne prends que le squelette.\n\n1. Résume une histoire que tu aimes le plus court possible, sans aucun nom. *Une fille n’a pas le droit d’aller à une fête. Quelqu’un l’aide, mais seulement jusqu’à minuit.*\n2. Change la personne dont elle parle. *Une infirmière de nuit n’est pas invitée au mariage de sa fille.*\n3. Change ce qui fait obstacle. *Elle peut y aller, mais elle prend son service à minuit.*\n\nTu verras peut-être encore Cendrillon si tu la cherches. Mais l’infirmière a ses propres raisons, et un autre minuit. On appelle ça une réécriture.\n\nSi tu as plutôt envie d’écrire la suite des aventures de personnages créés par quelqu’un d’autre, c’est de la fan fiction. C’est un bon exercice, et il est honnête de dire que c’en est."
  },
  {
   "heading": "Quand rien ne vient : prends une idée toute prête",
   "body": "Certains jours, tu regardes autour de toi et tu vois une table. Ces jours-là, laisse quelqu’un d’autre poser la question. Une idée d’écriture toute prête t’enlève le plus dur, qui est d’avoir toutes les possibilités à la fois.\n\nDisons que l’idée est : *Quelqu’un rend une chose empruntée il y a vingt ans.* Ne prends pas la première réponse. Notes-en trois.\n\n1. Un livre retourne à la bibliothèque. La plupart des gens penseront à celle-là.\n2. Un voisin rapporte une échelle, et quelqu’un d’autre habite la maison.\n3. Une femme rend un nom. Elle se sert de celui de sa sœur depuis leurs dix-neuf ans.\n\nLa troisième est la plus riche, et sans l’échelle, tu ne l’aurais pas trouvée.\n\nIl y a une nouvelle idée chaque semaine dans le [Coin écriture](/hub) de {{productName}}. « Écrire à partir de cette idée » ouvre une nouvelle histoire avec elle, et « Une autre idée » en montre une plus ancienne si celle de la semaine ne te dit rien. Il faut un compte pour la voir, et un crayon marche partout.\n\nTu peux abandonner l’idée en route. Si, à la page deux, la femme au nom de sa sœur n’a plus rien à voir avec un emprunt, l’idée a fait son travail."
  },
  {
   "heading": "Est-ce déjà une histoire ? Quatre questions",
   "body": "Une idée peut être belle et ne mener nulle part. Avant de commencer le chapitre un, ou quand tu as cinq idées et que tu n’arrives pas à choisir, pose ces questions.\n\n- **De qui parle-t-elle ?** D’une personne, même si tu n’as pas encore de nom.\n- **Que veut cette personne ?** Quelque chose qu’on pourrait la voir obtenir.\n- **Qu’est-ce qui rend ça difficile ?** Quelqu’un, une règle, un secret ou la météo.\n- **Pourquoi aujourd’hui ?** Qu’est-ce qui a changé depuis la semaine dernière ?\n\nRevoici le phare.\n\n> Il y a un phare au milieu d’une forêt.\n\nÇa ne répond à aucune. Maintenant, avec des réponses :\n\n> Oda, 12 ans, est la dernière à allumer encore la lampe du phare de la forêt. Sa famille le fait depuis deux cents ans, et tout le monde se moque d’eux. Ce matin, il y a du sel sur la vitre.\n\nUne réponse courte comme celle-ci s’appelle une prémisse. Si tu peux répondre à trois questions, commence à écrire. La quatrième réponse vient souvent à la page deux. Si tu ne peux répondre qu’à une seule, remets l’idée sur la liste. Elle n’est pas mauvaise, elle attend sa seconde moitié.\n\nQuand deux idées se valent, prends celle qui te revient sous la douche. Vous allez passer beaucoup de temps ensemble."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous demande dix lignes qui commencent par « et si », et un court paragraphe. Écris d’abord les tiennes, si tu peux. Voici les quatre dernières des dix lignes de quelqu’un.\n\n- Et si le bureau des objets trouvés avait une chose à toi que tu n’as jamais perdue ?\n- Et si une maison de la rue n’avait pas d’ombre ?\n- Et si ton dentiste fredonnait une chanson que seule ta famille connaît ?\n- Et si, dans le dernier bus, il y avait un passager toujours déjà installé ?\n\n**Celle qui a été choisie :** le bureau des objets trouvés.\n\n**À qui ça pose un problème ?** À quelqu’un de soigneux, qui ne perd jamais rien.\n\n> Ivo n’a jamais rien perdu de sa vie. Il a une liste. Alors, quand les objets trouvés l’appellent pour un manteau bleu avec son nom cousu à l’intérieur, il n’y va que pour leur dire qu’ils se trompent. Le manteau est à la taille d’un enfant. Il est encore mouillé.\n\nIl y a une personne, et elle veut une petite chose : avoir raison. Le manteau mouillé rend ça difficile. On ne sait pas pourquoi aujourd’hui, et c’est la première chose qu’il faudra trouver en écrivant.\n\nParmi les trois autres, il y en a de bonnes aussi. Elles retournent sur la liste."
  }
 ],
 "example": {
  "title": "La Machine à explorer le temps",
  "author": "H. G. Wells",
  "text": "Tout le livre naît d’un seul « et si » : et si un homme pouvait voyager dans un avenir lointain et voir comment les choses ont tourné ? Lis le premier chapitre et cherche la deuxième question, à qui ça pose un problème ? Wells installe quelques messieurs raisonnables dans de bons fauteuils après le dîner, et aucun ne le croit tout à fait.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Dix lignes et une personne",
  "text": "Regarde autour de toi, dans la pièce où tu es. Écris dix lignes qui commencent par « et si », chacune sur une chose que tu peux voir ou entendre. Ne t’arrête pas pour les juger. Si ça ralentit à la sixième, continue, parce que les plus étranges viennent après.\n\nEntoure la ligne que tu aimerais voir terminée par quelqu’un d’autre. Écris ensuite trois ou quatre phrases sur la personne à qui ça poserait le plus gros problème.\n\nSi tu veux savoir ce qu’elle fait ensuite, commence une nouvelle histoire sur {{productName}} et mets ces phrases dans la case qui demande de qui elle parle.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Trouver une idée d’histoire : sept façons à essayer",
  "description": "Comment trouver des idées d’histoires : demande « et si », retourne ce que tout le monde sait, puis vérifie si ton idée est déjà une histoire.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo encontrar una idea para una historia
select pg_temp.publish_guide_translation('finding-a-story-idea', 'es', $json${
 "title": "Cómo encontrar una idea para una historia",
 "summary": "Puntos de partida pequeños y corrientes, y cómo convertir uno en una historia.",
 "subtitle": "Cómo La isla del tesoro empezó con un mapa pintado, siete formas de encontrar una idea hoy y una prueba rápida para ver si ya es una historia.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "Para encontrar una idea, toma algo corriente que te haya llamado la atención hoy, cambia una sola cosa y pregúntate a quién le causaría un problema. Un autobús lleno no es una idea. Un autobús lleno en el que todo el mundo se baja en la misma parada desierta sí lo es.\n\nLas ideas casi nunca llegan hechas. Llegan como una imagen, una frase que dijo alguien o una sensación que tuviste en un pasillo, y la mayoría parecen demasiado pequeñas para valer algo. La gente que parece llena de ideas suele haber aprendido a recoger las pequeñas.\n\nPrueba dos o tres de las formas de abajo. Necesitas una sola idea que te dé curiosidad, y el resto se lo puedes dejar a otra persona.",
 "steps": [
  {
   "heading": "De dónde salió una idea famosa: un mapa pintado",
   "body": "En unas vacaciones lluviosas en Escocia, Robert Louis Stevenson le hacía compañía a un niño en edad escolar. Al niño le gustaba pintar, así que Stevenson también pintaba. “Hice el mapa de una isla”, escribió más tarde, y le gustó tanto su forma que le puso nombre: la isla del tesoro.\n\nNo intentaba escribir un libro. Pero, mientras observaba el mapa, entre los árboles pintados empezó a aparecer gente que peleaba y buscaba un tesoro.\n\n> Cuando quise darme cuenta, tenía unos papeles delante y estaba escribiendo una lista de capítulos. ¡Cuántas veces lo he hecho, y la cosa no pasó de ahí!\n\nVale la pena recordar esa última frase. Vivía de escribir y, aun así, la mayoría de sus ideas no llegaron a nada. Esta se convirtió en [*La isla del tesoro*](/s/treasure-island-tiquoi).\n\nEl pirata Long John Silver también empezó con algo conocido. Stevenson tomó a un amigo al que admiraba, le quitó la bondad y los buenos modales, y le dejó la fuerza, el valor y el encanto.\n\nAsí que había un mapa, un niño aburrido y un amigo al que le faltaba algo. Nada de eso es una idea para una novela. Jugó con todo ello hasta que lo fue."
  },
  {
   "heading": "Pregunta “¿y si…?” y luego “¿a quién le afecta?”",
   "body": "“¿Y si…?” es la forma más conocida de encontrar una idea, y funciona. El problema es que muchas veces se queda corta.\n\n> ¿Y si se detuvieran todos los relojes de una ciudad?\n\nEs un pensamiento bonito, y en él no pasa nada. No hay nadie. Así que haz una segunda pregunta: ¿a quién le afecta? Busca a la persona a la que más le afectaría.\n\n- **Al panadero** se le quemaría el pan.\n- **Un chico** que prometió verse con alguien a las doce no la encontraría.\n- **La mujer que los detuvo** estaría muy callada en la cena.\n\nAhora hay tres historias, y no se parecen. La tercera es la más extraña, porque ella quería que pasara. ¿Por qué?\n\nEmpieza por cosas tan normales que ya no las ves, y cambia solo una.\n\n- ¿Y si el vecino nuevo ya supiera tu nombre?\n- ¿Y si la receta de tu abuela tuviera un número de teléfono por detrás?\n- ¿Y si en la foto de la clase hubiera un niño de más?\n\nEscribe diez, rápido. Las cinco primeras suelen venir de películas que has visto. Más o menos a partir de la séptima empiezan a ser tuyas."
  },
  {
   "heading": "Dale la vuelta a lo que todo el mundo sabe",
   "body": "Elige una persona, un lugar o un trabajo y anota lo que todo el mundo espera. Después dale la vuelta a una de esas cosas y explícala.\n\n**Un faro.** Todo el mundo sabe que está junto al mar, que es un lugar solitario y que ayuda a los barcos.\n\n- Está en medio de un bosque. ¿Quién lo construyó ahí, y qué era lo que tenía que llegar?\n- No es solitario. Viven once personas en él, y todas quieren la habitación de arriba.\n- No ayuda a los barcos. Alguien ha cambiado la luz unos segundos.\n\nLa historia está en la explicación. “Un faro en un bosque” es un cuadro para la pared. “Un faro en un bosque, porque a quienes lo construyeron les habían dicho que venía el mar” tiene gente dentro, y una larga espera.\n\nPuedes hacer esto con un cumpleaños, un autobús escolar, un médico o una boda. También funciona con los cuentos antiguos. ¿Qué sabe todo el mundo del lobo?"
  },
  {
   "heading": "Colecciona lo que dice la gente",
   "body": "La gente dice cosas extraordinarias en la cola de la farmacia. No se da cuenta, porque sabe de qué habla. Tú no lo sabes, y esa es tu suerte.\n\n- “Le dije que era una boda y aun así trajo al perro”.\n- “Esa puerta no la usamos”.\n- “Está bien, solo lo hace los jueves”.\n\nNo necesitas la explicación verdadera. Seguramente es aburrida. Inventa la tuya.\n\nOír mal es todavía mejor. Si oyes “trajeron la luna” cuando alguien dijo “trajeron la cuna”, quédate con la tuya.\n\nPara esto necesitas un sitio donde guardarlas, porque en una hora ya no están. Usa una nota en el teléfono o un cuaderno pequeño y escribe una línea al día: una frase, un olor, un cartel raro, una cara. No te preguntes si es buena. Una vez al mes, lee toda la lista y marca las líneas que todavía te den curiosidad.\n\nCambia lo que señalaría a una persona real. Una frase es de todo el mundo; los problemas de alguien, no."
  },
  {
   "heading": "Empieza por un sentimiento y dáselo a otra persona",
   "body": "Nunca has resuelto un crimen ni has llevado una corona, pero sabes lo que es entrar en un cuarto donde todo el mundo se calla. Eso vale más que documentarse.\n\nPiensa en un momento que todavía te encienda la cara, de vergüenza, de orgullo o de rabia. Anota solo el sentimiento y a qué se debía. Después cambia lo demás.\n\n- **Lo que te pasó:** saludaste con la mano a alguien que saludaba a la persona que tenías detrás.\n- **El sentimiento:** creíste, por un segundo, que el saludo era para ti.\n- **Dáselo a alguien:** un soldado baja de un barco. Una mujer a la que nunca ha visto corre hacia él con los brazos abiertos y lo llama por otro nombre. Él no la corrige.\n\nNadie sabrá de dónde salió, y sonará a verdad, porque el segundo del medio es tuyo.\n\nTambién es una forma segura de escribir sobre algo que te toca de cerca. Puedes ponerlo en otro continente y en otro siglo, y decir igualmente lo que querías decir."
  },
  {
   "heading": "Junta dos cosas que no pegan",
   "body": "Una sola idea suele quedarse en poco. Dos se rozan entre sí. Toma un lugar y un acontecimiento, o una persona y un problema, que nunca hayas visto en la misma historia.\n\n- Un concurso de talentos, y una ciudad donde nadie puede cantar.\n- Una empresa de mudanzas, y un fantasma que figura en la lista de muebles.\n- Una bibliotecaria callada, y una herencia muy ruidosa: once gallos.\n\nSi ya tienes una lista de frases oídas, cierra los ojos y pon el dedo en dos líneas. *Esa puerta no la usamos* y *en la foto de la clase hay un niño de más* ya están cuchicheando.\n\nNo te preocupes si sale una tontería. Las ideas tontas se vuelven serias cuando alguien de la historia se las toma en serio. A nosotros los once gallos nos hacen gracia. Para la bibliotecaria, que tiene una vecina con un bebé recién nacido y un casero que dijo que nada de animales, son la peor semana de su vida."
  },
  {
   "heading": "Toma prestada la forma de una historia que te encanta",
   "body": "“Pero si eso ya está hecho”. Sí, lo está. Dos personas que no se soportan se enamoran, un desconocido llega al pueblo, una promesa resulta más difícil de cumplir que de hacer. Esas formas son más antiguas que los libros, y no son de nadie.\n\nLo que sí es de quien escribió la historia es cómo llenó la forma: las frases, los personajes, el mundo. Déjalo donde está y llévate solo el esqueleto.\n\n1. Resume una historia que te encante en lo mínimo, sin nombres. *A una chica no la dejan ir a una fiesta. Alguien la ayuda, pero solo hasta la medianoche.*\n2. Cambia de quién trata. *A una enfermera del turno de noche no la han invitado a la boda de su hija.*\n3. Cambia lo que se interpone. *Puede llegar, pero su turno empieza a medianoche.*\n\nQuizá todavía veas a Cenicienta si la buscas. Pero la enfermera tiene sus propias razones, y otra medianoche. Eso se llama versión.\n\nSi lo que quieres es escribir más sobre personajes que creó otra persona, eso es fan fiction. Es una buena forma de practicar, y es honesto decir que lo es."
  },
  {
   "heading": "Cuando no sale nada: usa una idea ya hecha",
   "body": "Hay días en que miras alrededor y ves una mesa. Esos días, deja que otra persona haga la pregunta. Una idea para escribir te quita lo más difícil, que es tener todas las posibilidades a la vez.\n\nPongamos que la idea es: *Alguien devuelve algo que le prestaron hace veinte años.* No uses la primera respuesta. Anota tres.\n\n1. Un libro vuelve a una biblioteca. Es la que se le ocurre a casi todo el mundo.\n2. Un vecino devuelve una escalera, y en la casa vive otra persona.\n3. Una mujer devuelve un nombre. Usa el de su hermana desde que las dos tenían diecinueve años.\n\nLa tercera es la que más tiene dentro, y sin la escalera no habrías llegado a ella.\n\nCada semana hay una idea nueva en el [Rincón de escritura](/hub) de {{productName}}. “Escribir con esta idea” abre una historia nueva con ella, y “Otra idea” te enseña una anterior si la de esta semana no te dice nada. Necesitas una cuenta para verla, y un lápiz sirve en cualquier parte.\n\nPuedes dejar la idea a medio camino. Si en la página dos la mujer del nombre de su hermana ya no tiene nada que ver con préstamos, la idea ha hecho su trabajo."
  },
  {
   "heading": "¿Ya es una historia? Cuatro preguntas",
   "body": "Una idea puede ser preciosa y no llevar a ninguna parte. Antes de empezar el capítulo uno, o cuando tengas cinco ideas y no sepas cuál elegir, hazte estas preguntas.\n\n- **¿De quién trata?** De una persona, aunque todavía no tenga nombre.\n- **¿Qué quiere?** Algo que se pudiera ver que consigue.\n- **¿Qué se lo pone difícil?** Una persona, una regla, un secreto o el tiempo que hace.\n- **¿Por qué hoy?** ¿Qué hay distinto de la semana pasada?\n\nAquí está otra vez el faro.\n\n> Hay un faro en medio de un bosque.\n\nEso no responde a ninguna. Ahora, con respuestas:\n\n> Oda, de 12 años, es la última que sigue encendiendo la lámpara del faro del bosque. Su familia lleva doscientos años haciéndolo, y todo el mundo se ríe de ellos. Esta mañana hay sal en el cristal.\n\nUna respuesta corta como esta se llama premisa. Si puedes responder a tres, empieza a escribir. La cuarta suele llegar en la página dos. Si solo puedes responder a una, devuelve la idea a la lista. No es mala, está esperando su otra mitad.\n\nCuando dos ideas son igual de buenas, quédate con la que te viene a la cabeza en la ducha. Te espera mucho tiempo con ella."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo pide diez líneas con “¿y si…?” y un párrafo corto. Escribe primero las tuyas, si puedes. Aquí están las cuatro últimas de las diez de alguien.\n\n- ¿Y si en la oficina de objetos perdidos hubiera algo tuyo que nunca has perdido?\n- ¿Y si una casa de la calle no tuviera sombra?\n- ¿Y si tu dentista tarareara una canción que solo conoce tu familia?\n- ¿Y si en el último autobús hubiera un pasajero que siempre está ya dentro?\n\n**La elegida:** la oficina de objetos perdidos.\n\n**¿A quién le afecta?** A alguien cuidadoso, que nunca pierde nada.\n\n> Ivo no ha perdido nada en su vida. Tiene una lista. Así que, cuando lo llaman de objetos perdidos por un abrigo azul con su nombre cosido dentro, va solo para decirles que se equivocan. El abrigo es de talla infantil. Todavía está mojado.\n\nHay una persona, y quiere algo pequeño: tener razón. El abrigo mojado se lo pone difícil. No sabemos por qué hoy, y eso es lo primero que habrá que averiguar al escribir.\n\nEntre las otras tres también hay alguna buena. Vuelven a la lista."
  }
 ],
 "example": {
  "title": "La máquina del tiempo",
  "author": "H. G. Wells",
  "text": "Todo el libro crece de un solo “¿y si…?”: ¿y si un hombre pudiera viajar a un futuro lejano y ver cómo acabó todo? Lee el primer capítulo y busca la segunda pregunta, ¿a quién le afecta? Wells sienta a unos señores sensatos en buenos sillones después de cenar, y ninguno le cree del todo.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Diez líneas y una persona",
  "text": "Observa la habitación en la que estás. Escribe diez líneas que empiecen por “¿y si…?”, cada una sobre algo que puedas ver u oír. No te detengas a juzgarlas. Si a la sexta te cuesta más, sigue, porque las raras vienen después.\n\nRodea con un círculo la línea que más te gustaría que otra persona terminara por ti. Luego escribe tres o cuatro frases sobre la persona a la que más le afectaría.\n\nSi quieres saber qué hace después, empieza una historia nueva en {{productName}} y pon esas frases en el recuadro que pregunta de quién trata.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ideas para escribir historias: siete formas de encontrarlas",
  "description": "Cómo encontrar ideas para historias: pregunta “¿y si…?”, dale la vuelta a lo que todo el mundo sabe y comprueba si tu idea ya es una historia.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come trovare un’idea per una storia
select pg_temp.publish_guide_translation('finding-a-story-idea', 'it', $json${
 "title": "Come trovare un’idea per una storia",
 "summary": "Punti di partenza piccoli e quotidiani, e come trasformarne uno in una storia.",
 "subtitle": "Come L’isola del tesoro nacque da una mappa dipinta, sette modi per trovare un’idea oggi e una prova veloce per capire se è già una storia.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "Per trovare un’idea, prendi una cosa qualunque che hai notato oggi, cambiane un solo dettaglio e chiediti a chi creerebbe un problema. Un autobus pieno non è un’idea. Un autobus pieno da cui scendono tutti alla stessa fermata deserta sì.\n\nLe idee arrivano di rado già pronte. Arrivano come un’immagine, una frase detta da qualcuno o una sensazione provata in un corridoio, e quasi tutte sembrano troppo piccole per valere qualcosa. Chi sembra pieno di idee di solito ha imparato a raccogliere quelle piccole.\n\nProva due o tre dei modi qui sotto. Ti serve una sola idea che ti incuriosisca, e il resto puoi lasciarlo a qualcun altro.",
 "steps": [
  {
   "heading": "Da dove venne un’idea famosa: una mappa dipinta",
   "body": "Durante una vacanza piovosa in Scozia, Robert Louis Stevenson teneva compagnia a un ragazzino. Al ragazzino piaceva dipingere, e così dipingeva anche Stevenson. “Feci la mappa di un’isola”, scrisse più tardi, e la sua forma gli piacque tanto che le diede un nome: l’isola del tesoro.\n\nNon stava cercando di scrivere un libro. Ma, mentre guardava la mappa, tra gli alberi dipinti cominciò a comparire gente che combatteva e cercava tesori.\n\n> Prima di rendermene conto avevo davanti dei fogli e scrivevo un elenco di capitoli. Quante volte l’ho fatto, e la cosa è finita lì!\n\nVale la pena ricordare l’ultima frase. Viveva di scrittura, eppure la maggior parte delle sue idee non portò da nessuna parte. Questa diventò [*L’isola del tesoro*](/s/treasure-island-tiquoi).\n\nAnche il pirata Long John Silver nacque da qualcosa di familiare. Stevenson prese un amico che ammirava, gli tolse la gentilezza e le buone maniere, e gli lasciò la forza, il coraggio e il fascino.\n\nC’erano quindi una mappa, un ragazzino annoiato e un amico a cui mancava qualcosa. Niente di tutto questo è l’idea per un romanzo. Ci giocò finché non lo diventò."
  },
  {
   "heading": "Chiediti “e se” e poi “per chi è un guaio?”",
   "body": "“E se” è il modo più noto per trovare un’idea, e funziona. Il difetto è che spesso si ferma troppo presto.\n\n> E se tutti gli orologi di una città si fermassero?\n\nÈ un bel pensiero, e non ci succede niente. Non c’è nessuno. Allora fai una seconda domanda: per chi è un guaio? Cerca la persona per cui sarebbe il guaio peggiore.\n\n- **Il fornaio** brucerebbe il pane.\n- **Un ragazzo** che ha promesso di vedersi con qualcuno a mezzogiorno non la troverebbe.\n- **La donna che li ha fermati** a cena sarebbe molto silenziosa.\n\nAdesso ci sono tre storie, e non si somigliano. La terza è la più strana, perché lei voleva che succedesse. Perché?\n\nParti da cose così normali che non le vedi più, e cambiane una sola.\n\n- E se il nuovo vicino sapesse già come ti chiami?\n- E se la ricetta della nonna avesse un numero di telefono sul retro?\n- E se nella foto di classe ci fosse un bambino di troppo?\n\nScrivine dieci, in fretta. Le prime cinque di solito vengono da film che hai visto. Dalla settima circa cominciano a essere tue."
  },
  {
   "heading": "Rovescia quello che tutti sanno",
   "body": "Scegli una persona, un posto o un mestiere e annota quello che tutti si aspettano. Poi rovescia una di queste cose e spiegala.\n\n**Un faro.** Tutti sanno che sta sul mare, che è un posto solitario e che aiuta le navi.\n\n- È in mezzo a un bosco. Chi l’ha costruito lì, e che cosa doveva arrivare?\n- Non è solitario. Ci vivono undici persone, e tutte vogliono la stanza in cima.\n- Non aiuta le navi. Qualcuno ha spostato la luce di qualche secondo.\n\nLa storia sta nella spiegazione. “Un faro in un bosco” è un quadro da appendere. “Un faro in un bosco, perché a chi l’ha costruito avevano detto che stava arrivando il mare” ha dentro delle persone, e una lunga attesa.\n\nPuoi farlo con un compleanno, uno scuolabus, un medico o un matrimonio. Funziona anche con le vecchie fiabe. Che cosa sanno tutti del lupo?"
  },
  {
   "heading": "Colleziona le cose che dice la gente",
   "body": "In fila in farmacia la gente dice cose straordinarie. Non se ne accorge, perché sa di che cosa parla. Tu no, ed è la tua fortuna.\n\n- “Gli ho detto che era un matrimonio, e il cane l’ha portato lo stesso”.\n- “Quella porta non la usiamo”.\n- “Sta bene, lo fa solo il giovedì”.\n\nNon ti serve la spiegazione vera. Probabilmente è noiosa. Inventane una tua.\n\nCapire male è ancora meglio. Se senti “hanno portato la luna” quando qualcuno ha detto “hanno portato la lana”, tieni la tua versione.\n\nPer questo ti serve un posto dove metterle, perché dopo un’ora sono sparite. Usa una nota sul telefono o un quadernetto e scrivi una riga al giorno: una frase, un odore, un cartello strano, una faccia. Non chiederti se è buona. Una volta al mese rileggi tutto l’elenco e segna le righe che ti incuriosiscono ancora.\n\nCambia quello che farebbe riconoscere una persona vera. Una frase è di tutti, i guai di qualcuno no."
  },
  {
   "heading": "Parti da un’emozione e regalala a qualcun altro",
   "body": "Non hai mai risolto un delitto né portato una corona, ma sai com’è entrare in una stanza dove tutti smettono di parlare. Vale più di tante ricerche.\n\nPensa a un momento che ti accende ancora la faccia, di vergogna, di orgoglio o di rabbia. Annota solo l’emozione e che cosa l’ha provocata. Poi cambia il resto.\n\n- **Quello che ti è successo:** hai salutato con la mano qualcuno che salutava la persona dietro di te.\n- **L’emozione:** per un secondo hai creduto che il saluto fosse per te.\n- **Regalala:** un soldato scende da una nave. Una donna che non ha mai visto gli corre incontro a braccia aperte e lo chiama con un altro nome. Lui non la corregge.\n\nNessuno saprà da dove viene, e sembrerà vero, perché il secondo nel mezzo è tuo.\n\nÈ anche un modo sicuro per scrivere di qualcosa che ti tocca da vicino. Puoi metterlo in un altro continente e in un altro secolo, e dire comunque quello che volevi dire."
  },
  {
   "heading": "Metti insieme due cose che non c’entrano",
   "body": "Un’idea sola spesso è troppo sottile. Due fanno attrito. Prendi un luogo e un evento, o una persona e un problema, che non hai mai visto nella stessa storia.\n\n- Una gara di talenti, e una città dove nessuno può cantare.\n- Una ditta di traslochi, e un fantasma che compare nell’elenco dei mobili.\n- Una bibliotecaria silenziosa, e un’eredità molto rumorosa: undici galli.\n\nSe hai già un elenco di frasi sentite, chiudi gli occhi e metti il dito su due righe. *Quella porta non la usiamo* e *nella foto di classe c’è un bambino di troppo* stanno già bisbigliando tra loro.\n\nNon preoccuparti se viene fuori una sciocchezza. Le idee sciocche diventano serie quando qualcuno nella storia le prende sul serio. Per noi gli undici galli sono buffi. Per la bibliotecaria, che ha una vicina con un neonato e un padrone di casa che ha detto niente animali, sono la settimana peggiore della sua vita."
  },
  {
   "heading": "Prendi in prestito la forma di una storia che ami",
   "body": "“Ma l’hanno già fatto”. Sì, è vero. Due persone che non si sopportano si innamorano, uno sconosciuto arriva in città, una promessa si rivela più difficile da mantenere che da fare. Queste forme sono più vecchie dei libri, e non sono di nessuno.\n\nQuello che appartiene a chi ha scritto la storia è il modo in cui ha riempito la forma: le frasi, i personaggi, il mondo. Lascialo dov’è e prendi solo lo scheletro.\n\n1. Riassumi una storia che ami nel minimo indispensabile, senza nomi. *Una ragazza non può andare a una festa. Qualcuno la aiuta, ma solo fino a mezzanotte.*\n2. Cambia di chi parla. *Un’infermiera del turno di notte non è invitata al matrimonio della figlia.*\n3. Cambia che cosa la ostacola. *Può arrivarci, ma il suo turno comincia a mezzanotte.*\n\nForse vedi ancora Cenerentola, se la cerchi. Ma l’infermiera ha le sue ragioni, e un’altra mezzanotte. Si chiama riscrittura.\n\nSe invece vuoi scrivere ancora dei personaggi creati da un’altra persona, quella è fan fiction. È un buon esercizio, ed è onesto dire che lo è."
  },
  {
   "heading": "Quando non viene niente: usa uno spunto",
   "body": "Certi giorni ti guardi intorno e vedi un tavolo. In quei giorni lascia che la domanda la faccia qualcun altro. Uno spunto ti toglie la parte più difficile, cioè avere tutte le possibilità insieme.\n\nMettiamo che lo spunto sia: *Qualcuno restituisce una cosa presa in prestito vent’anni fa.* Non usare la prima risposta. Annotane tre.\n\n1. Un libro torna in biblioteca. È quella a cui pensano quasi tutti.\n2. Un vicino riporta una scala, e nella casa abita qualcun altro.\n3. Una donna restituisce un nome. Usa quello di sua sorella da quando avevano entrambe diciannove anni.\n\nLa terza ha più cose dentro, e senza la scala non sarebbe venuta fuori.\n\nOgni settimana c’è uno spunto nuovo nell’[Angolo della scrittura](/hub) di {{productName}}. “Scrivi partendo da questo spunto” apre una storia nuova con quello, e “Un altro spunto” ne mostra uno precedente se quello della settimana non ti dice niente. Per vederlo serve un account, e una matita funziona ovunque.\n\nPuoi abbandonare lo spunto a metà strada. Se a pagina due la donna col nome della sorella non c’entra più niente con i prestiti, lo spunto ha fatto il suo lavoro."
  },
  {
   "heading": "È già una storia? Quattro domande",
   "body": "Un’idea può essere bellissima e non portare da nessuna parte. Prima di cominciare il capitolo uno, o quando hai cinque idee e non riesci a scegliere, fatti queste domande.\n\n- **Di chi parla?** Di una persona, anche se non ha ancora un nome.\n- **Che cosa vuole?** Qualcosa che la si potrebbe vedere ottenere.\n- **Che cosa lo rende difficile?** Una persona, una regola, un segreto o il tempo che fa.\n- **Perché oggi?** Che cosa c’è di diverso dalla settimana scorsa?\n\nEcco di nuovo il faro.\n\n> C’è un faro in mezzo a un bosco.\n\nNon risponde a nessuna. Ora, con le risposte:\n\n> Oda, 12 anni, è l’ultima che accende ancora la lampada del faro nel bosco. La sua famiglia lo fa da duecento anni, e tutti ridono di loro. Stamattina c’è del sale sul vetro.\n\nUna risposta breve come questa si chiama premessa. Se sai rispondere a tre domande, comincia a scrivere. La quarta risposta spesso arriva a pagina due. Se sai rispondere a una sola, rimetti l’idea nell’elenco. Non è brutta, aspetta la sua altra metà.\n\nQuando due idee sono buone allo stesso modo, prendi quella che ti torna in mente sotto la doccia. Passerete molto tempo insieme."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto chiede dieci righe con “e se” e un breve paragrafo. Scrivi prima le tue, se puoi. Ecco le ultime quattro delle dieci di qualcuno.\n\n- E se l’ufficio oggetti smarriti avesse una cosa tua che non hai mai perso?\n- E se una casa della via non avesse ombra?\n- E se il tuo dentista canticchiasse una canzone che conosce solo la tua famiglia?\n- E se sull’ultimo autobus ci fosse un passeggero che è sempre già seduto?\n\n**Quella scelta:** l’ufficio oggetti smarriti.\n\n**Per chi è un guaio?** Per una persona attenta, che non perde mai niente.\n\n> Ivo non ha mai perso niente in vita sua. Ha un elenco. Così, quando l’ufficio oggetti smarriti lo chiama per un cappotto blu con il suo nome cucito dentro, ci va solo per dire che si sbagliano. Il cappotto è da bambino. È ancora bagnato.\n\nC’è una persona, e vuole una cosa piccola: avere ragione. Il cappotto bagnato lo rende difficile. Non sappiamo perché oggi, ed è la prima cosa da scoprire scrivendo.\n\nAnche tra le altre tre ce n’è di buone. Tornano nell’elenco."
  }
 ],
 "example": {
  "title": "La macchina del tempo",
  "author": "H. G. Wells",
  "text": "Tutto il libro cresce da un solo “e se”: e se un uomo potesse viaggiare in un futuro lontano e vedere com’è andata a finire? Leggi il primo capitolo e cerca la seconda domanda, per chi è un guaio? Wells fa accomodare alcuni signori ragionevoli in buone poltrone dopo cena, e nessuno gli crede fino in fondo.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Dieci righe e una persona",
  "text": "Guardati intorno nella stanza in cui sei. Scrivi dieci righe che cominciano con “e se”, ognuna su qualcosa che vedi o senti. Non fermarti a giudicarle. Se alla sesta rallenti, continua, perché quelle strane vengono dopo.\n\nCerchia la riga che più vorresti far finire a qualcun altro. Poi scrivi tre o quattro frasi sulla persona per cui sarebbe il guaio peggiore.\n\nSe vuoi sapere che cosa fa dopo, comincia una storia nuova su {{productName}} e metti quelle frasi nella casella che chiede di chi parla.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Idee per scrivere una storia: sette modi da provare oggi",
  "description": "Come trovare idee per una storia: chiediti “e se”, rovescia quello che tutti sanno, usa uno spunto e controlla se la tua idea è già una storia.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como encontrar uma ideia para uma história
select pg_temp.publish_guide_translation('finding-a-story-idea', 'pt', $json${
 "title": "Como encontrar uma ideia para uma história",
 "summary": "Pontos de partida pequenos e comuns, e como transformar um deles numa história.",
 "subtitle": "Como A ilha do tesouro começou com um mapa pintado, sete jeitos de encontrar uma ideia hoje e um teste rápido para ver se já é uma história.",
 "area": "start",
 "level": "first_steps",
 "order": 2,
 "minutes": 12,
 "intro": "Para encontrar uma ideia, pegue uma coisa comum que chamou sua atenção hoje, mude um só detalhe e pergunte quem teria um problema por causa disso. Um ônibus cheio não é uma ideia. Um ônibus cheio em que todo mundo desce na mesma parada deserta é.\n\nAs ideias raramente chegam prontas. Chegam como uma imagem, uma frase que alguém disse ou uma sensação que você teve num corredor, e a maioria parece pequena demais para valer alguma coisa. Quem parece cheio de ideias, em geral, aprendeu a recolher as pequenas.\n\nExperimente dois ou três dos jeitos abaixo. Você precisa de uma única ideia que desperte sua curiosidade, e o resto pode deixar para outra pessoa.",
 "steps": [
  {
   "heading": "De onde veio uma ideia famosa: um mapa pintado",
   "body": "Numas férias chuvosas na Escócia, Robert Louis Stevenson fazia companhia a um menino. O menino gostava de pintar, então Stevenson pintava também. “Fiz o mapa de uma ilha”, escreveu ele mais tarde, e gostou tanto da forma que lhe deu um nome: Ilha do Tesouro.\n\nEle não estava tentando escrever um livro. Mas, enquanto olhava o mapa, começou a aparecer gente entre as árvores pintadas, lutando e procurando tesouros.\n\n> Quando dei por mim, tinha uns papéis à frente e escrevia uma lista de capítulos. Quantas vezes fiz isso, e a coisa não foi adiante!\n\nVale a pena guardar essa última frase. Ele vivia de escrever e, mesmo assim, a maioria das suas ideias não deu em nada. Esta virou [*A ilha do tesouro*](/s/treasure-island-tiquoi).\n\nO pirata Long John Silver também começou com algo conhecido. Stevenson pegou um amigo que admirava, tirou dele a bondade e os bons modos, e deixou a força, a coragem e o charme.\n\nHavia, então, um mapa, um menino entediado e um amigo com alguma coisa a menos. Nada disso é ideia para um romance. Ele brincou com tudo até que fosse."
  },
  {
   "heading": "Pergunte “e se” e depois “para quem isso é um problema?”",
   "body": "“E se” é o jeito mais conhecido de encontrar uma ideia, e funciona. O problema é que muitas vezes para cedo demais.\n\n> E se todos os relógios de uma cidade parassem?\n\nÉ um pensamento bonito, e nada acontece nele. Não tem ninguém ali. Então faça uma segunda pergunta: para quem isso é um problema? Procure a pessoa para quem seria o maior problema.\n\n- **O padeiro** queimaria o pão.\n- **Um rapaz** que prometeu encontrar alguém ao meio-dia se desencontraria dela.\n- **A mulher que parou os relógios** ficaria muito calada no jantar.\n\nAgora há três histórias, e elas não se parecem. A terceira é a mais estranha, porque ela queria que acontecesse. Por quê?\n\nComece por coisas tão normais que você já nem vê, e mude só uma.\n\n- E se o vizinho novo já soubesse o seu nome?\n- E se a receita da sua avó tivesse um número de telefone no verso?\n- E se houvesse uma criança a mais na foto da turma?\n\nEscreva dez, depressa. As cinco primeiras costumam vir de filmes que você viu. Mais ou menos a partir da sétima, começam a ser suas."
  },
  {
   "heading": "Vire do avesso o que todo mundo sabe",
   "body": "Escolha uma pessoa, um lugar ou uma profissão e anote o que todo mundo espera. Depois vire uma dessas coisas do avesso e explique.\n\n**Um farol.** Todo mundo sabe que fica à beira do mar, que é um lugar solitário e que ajuda os navios.\n\n- Fica no meio de uma floresta. Quem o construiu ali, e o que é que devia chegar?\n- Não é solitário. Moram onze pessoas nele, e todas querem o quarto lá de cima.\n- Não ajuda os navios. Alguém mudou a luz em alguns segundos.\n\nÉ na explicação que a história está. “Um farol numa floresta” é um quadro para a parede. “Um farol numa floresta, porque tinham dito a quem o construiu que o mar estava vindo” tem gente dentro, e uma longa espera.\n\nVocê pode fazer isso com um aniversário, um ônibus escolar, um médico ou um casamento. Também funciona com os contos antigos. O que todo mundo sabe sobre o lobo?"
  },
  {
   "heading": "Colecione o que as pessoas dizem",
   "body": "As pessoas dizem coisas extraordinárias na fila da farmácia. Nem percebem, porque sabem do que estão falando. Você não sabe, e essa é a sua sorte.\n\n- “Eu disse que era um casamento, e ele levou o cachorro mesmo assim.”\n- “Aquela porta a gente não usa.”\n- “Ela está bem, só faz isso às quintas.”\n\nVocê não precisa da explicação verdadeira. Deve ser chata. Invente a sua.\n\nOuvir errado é ainda melhor. Se você ouvir “apagaram a lua” quando alguém disse “apagaram a luz”, fique com a sua versão.\n\nPara isso, você precisa de um lugar onde guardar as frases, porque em uma hora elas somem. Use uma nota no celular ou um caderninho e escreva uma linha por dia: uma frase, um cheiro, uma placa esquisita, um rosto. Não se pergunte se é boa. Uma vez por mês, leia a lista inteira e marque as linhas que ainda dão curiosidade.\n\nMude o que apontaria para uma pessoa de verdade. Uma frase é de todo mundo, os problemas de alguém não são."
  },
  {
   "heading": "Comece por um sentimento e dê a outra pessoa",
   "body": "Você nunca desvendou um crime nem usou uma coroa, mas sabe como é entrar numa sala em que todo mundo para de falar. Isso vale mais do que pesquisa.\n\nPense num momento que ainda faz o seu rosto arder, de vergonha, de orgulho ou de raiva. Anote só o sentimento e o que o causou. Depois mude o resto.\n\n- **O que aconteceu com você:** você acenou para alguém que acenava para a pessoa atrás de você.\n- **O sentimento:** você achou, por um segundo, que o aceno era para você.\n- **Dê a alguém:** um soldado desce de um navio. Uma mulher que ele nunca viu corre até ele de braços abertos e o chama por outro nome. Ele não a corrige.\n\nNinguém vai saber de onde veio, e vai parecer verdade, porque o segundo do meio é seu.\n\nÉ também um jeito seguro de escrever sobre algo que toca você de perto. Dá para colocar em outro continente e em outro século e, mesmo assim, dizer o que você queria dizer."
  },
  {
   "heading": "Junte duas coisas que não combinam",
   "body": "Uma ideia só costuma ser fina demais. Duas esbarram uma na outra. Pegue um lugar e um acontecimento, ou uma pessoa e um problema, que você nunca viu na mesma história.\n\n- Um show de talentos, e uma cidade onde ninguém pode cantar.\n- Uma empresa de mudanças, e um fantasma que está na lista dos móveis.\n- Uma bibliotecária quieta, e uma herança muito barulhenta: onze galos.\n\nSe você já tem uma lista de frases ouvidas, feche os olhos e ponha o dedo em duas linhas. *Aquela porta a gente não usa* e *uma criança a mais na foto da turma* já estão cochichando.\n\nNão se preocupe se sair uma bobagem. Ideias bobas ficam sérias quando alguém na história as leva a sério. Para nós, os onze galos são engraçados. Para a bibliotecária, que tem uma vizinha com um bebê recém-nascido e um proprietário que disse nada de animais, são a pior semana da vida dela."
  },
  {
   "heading": "Pegue emprestada a forma de uma história que você ama",
   "body": "“Mas isso já foi feito.” Já, sim. Duas pessoas que não se suportam se apaixonam, um estranho chega à cidade, uma promessa se mostra mais difícil de cumprir do que de fazer. Essas formas são mais antigas do que os livros, e não são de ninguém.\n\nO que pertence a quem escreveu é o modo como a forma foi preenchida: as frases, os personagens, o mundo. Deixe isso lá e leve só o esqueleto.\n\n1. Resuma uma história que você ama ao mínimo, sem nomes. *Uma moça não pode ir a uma festa. Alguém a ajuda, mas só até a meia-noite.*\n2. Mude de quem ela fala. *Uma enfermeira do turno da noite não foi convidada para o casamento da filha.*\n3. Mude o que atrapalha. *Ela consegue chegar, mas o turno dela começa à meia-noite.*\n\nTalvez você ainda veja a Cinderela, se procurar. Mas a enfermeira tem os motivos dela, e outra meia-noite. Isso se chama releitura.\n\nSe o que você quer é escrever mais sobre personagens que outra pessoa criou, isso é fanfic. É um bom jeito de praticar, e é honesto dizer que é fanfic."
  },
  {
   "heading": "Quando não vem nada: use uma ideia pronta",
   "body": "Há dias em que você olha em volta e vê uma mesa. Nesses dias, deixe outra pessoa fazer a pergunta. Uma ideia pronta para escrever tira a parte mais difícil, que é ter todas as possibilidades ao mesmo tempo.\n\nDigamos que a ideia seja: *Alguém devolve uma coisa que pegou emprestada há vinte anos.* Não use a primeira resposta. Anote três.\n\n1. Um livro volta para uma biblioteca. É nessa que quase todo mundo pensa.\n2. Um vizinho traz uma escada de volta, e quem mora na casa é outra pessoa.\n3. Uma mulher devolve um nome. Ela usa o da irmã desde que as duas tinham dezenove anos.\n\nA terceira é a que tem mais coisa dentro, e sem a escada você não teria chegado a ela.\n\nToda semana há uma ideia nova no [Cantinho da escrita](/hub) do {{productName}}. “Escrever a partir desta ideia” abre uma história nova com ela, e “Outra ideia” mostra uma mais antiga, se a desta semana não disser nada a você. É preciso ter uma conta para ver a ideia, e um lápis funciona em qualquer lugar.\n\nVocê pode largar a ideia no meio do caminho. Se, na página dois, a mulher com o nome da irmã já não tem nada a ver com empréstimos, a ideia fez o trabalho dela."
  },
  {
   "heading": "Já é uma história? Quatro perguntas",
   "body": "Uma ideia pode ser linda e não levar a lugar nenhum. Antes de começar o capítulo um, ou quando tiver cinco ideias e não conseguir escolher, faça estas perguntas.\n\n- **De quem ela fala?** De uma pessoa, mesmo que ainda não tenha nome.\n- **O que essa pessoa quer?** Algo que desse para ver ela conseguir.\n- **O que torna isso difícil?** Uma pessoa, uma regra, um segredo ou o tempo lá fora.\n- **Por que hoje?** O que está diferente da semana passada?\n\nAqui está o farol de novo.\n\n> Há um farol no meio de uma floresta.\n\nIsso não responde a nenhuma. Agora, com respostas:\n\n> Oda, de 12 anos, é a última que ainda acende a lâmpada do farol da floresta. A família dela faz isso há duzentos anos, e todo mundo ri deles. Hoje de manhã havia sal no vidro.\n\nUma resposta curta como essa se chama premissa. Se você consegue responder a três, comece a escrever. A quarta resposta costuma vir na página dois. Se só consegue responder a uma, ponha a ideia de volta na lista. Ela não é ruim, está esperando a outra metade.\n\nQuando duas ideias são igualmente boas, fique com aquela que volta à sua cabeça no chuveiro. Vocês vão passar muito tempo juntos."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede dez linhas com “e se” e um parágrafo curto. Escreva primeiro as suas, se puder. Aqui estão as quatro últimas das dez de alguém.\n\n- E se a seção de achados e perdidos tivesse uma coisa sua que você nunca perdeu?\n- E se uma casa da rua não tivesse sombra?\n- E se o seu dentista cantarolasse uma música que só a sua família conhece?\n- E se no último ônibus houvesse um passageiro que sempre já está lá?\n\n**A escolhida:** os achados e perdidos.\n\n**Para quem isso é um problema?** Para alguém cuidadoso, que nunca perde nada.\n\n> Ivo nunca perdeu nada na vida. Ele tem uma lista. Por isso, quando os achados e perdidos ligam por causa de um casaco azul com o nome dele costurado por dentro, ele só vai até lá para dizer que se enganaram. O casaco é de tamanho infantil. Ainda está molhado.\n\nHá uma pessoa, e ela quer uma coisa pequena: ter razão. O casaco molhado torna isso difícil. Não sabemos por que hoje, e essa é a primeira coisa a descobrir na escrita.\n\nEntre as outras três também há coisa boa. Elas voltam para a lista."
  }
 ],
 "example": {
  "title": "A Máquina do Tempo",
  "author": "H. G. Wells",
  "text": "O livro inteiro cresce de um só “e se”: e se um homem pudesse viajar para um futuro distante e ver no que tudo deu? Leia o primeiro capítulo e procure a segunda pergunta, para quem isso é um problema? Wells põe alguns senhores sensatos em boas poltronas depois do jantar, e nenhum acredita nele por completo.",
  "link": "/s/the-time-machine-weil3p"
 },
 "tryIt": {
  "title": "Dez linhas e uma pessoa",
  "text": "Olhe em volta, no lugar onde você está. Escreva dez linhas que comecem com “e se”, cada uma sobre algo que você consegue ver ou ouvir. Não pare para julgar. Se ficar mais difícil na sexta, continue, porque as estranhas vêm depois.\n\nCircule a linha que você mais gostaria que outra pessoa terminasse por você. Depois escreva três ou quatro frases sobre a pessoa para quem seria o maior problema.\n\nSe quiser saber o que essa pessoa faz em seguida, comece uma história nova no {{productName}} e ponha as frases na caixa que pergunta de quem ela fala.",
  "minutes": 10
 },
 "related": [
  "how-to-start-a-story",
  "making-characters-people-care-about",
  "beating-writers-block"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ideias para escrever histórias: sete jeitos de encontrar",
  "description": "Como encontrar ideias para histórias: pergunte “e se”, vire do avesso o que todo mundo sabe e veja se a sua ideia já é uma história.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum închei o poveste
select pg_temp.publish_guide_translation('endings-that-land', 'ro', $json${
 "title": "Cum închei o poveste",
 "summary": "Cinci feluri de final, o poveste încheiată în cinci moduri și unde pui ultima frază.",
 "subtitle": "Cinci feluri de final, fiecare cu un clasic, aceeași poveste încheiată de cinci ori și cum știi când să te oprești.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "Ca să închei o poveste, întoarce-te la întrebarea pe care a pus-o la început și răspunde la ea, prin ceva ce face personajul tău principal. Apoi oprește-te mai devreme decât crezi. Răspunsul poate fi da, nu sau „nu așa cum sperai”.\n\nFinalurile par grele pentru că tot ce ai scris înainte stă în spatele lor și așteaptă. Ajută să știi că, de obicei, finalul e deja în poveste. Mai mult îl cauți decât îl inventezi.\n\nCa să arate cum funcționează finalurile, ghidul acesta dezvăluie sfârșitul a șapte cărți vechi. Dacă ești la jumătatea uneia dintre ele, sari peste paragraful acela și întoarce-te mai târziu.",
 "steps": [
  {
   "heading": "Cinci feluri de final, fiecare cu un clasic",
   "body": "- **Închis: întrebarea primește răspuns.** În [*Colind de Crăciun*](/s/a-christmas-carol-classic) ne întrebăm dacă Scrooge se poate schimba. Se schimbă, și îl vedem cum o face, cu un curcan.\n- **Deschis: răspunsul trebuie să-l dăm noi.** În [*Mașina timpului*](/s/the-time-machine-weil3p), călătorul pleacă încă o dată. Prietenul lui așteaptă trei ani, iar el „nu s-a mai întors niciodată”. Rămânem cu două flori uscate din viitor.\n- **În cerc: înapoi de unde am plecat.** [*Vrăjitorul din Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) se termină la aceeași fermă cenușie. Ferma nu s-a schimbat. Dorothy aleargă spre ea.\n- **Cu răsturnare: am înțeles greșit.** În „Darul magilor”, din [*The Four Million*](/s/the-four-million-0nuze4) de O. Henry, o soție tânără își vinde părul ca să-i cumpere soțului un lanț pentru ceas. El și-a vândut ceasul ca să-i cumpere piepteni pentru păr.\n- **Dulce-amar: ceva se câștigă și ceva se pierde.** La sfârșitul cărții [*Anne de la Green Gables*](/s/anne-of-green-gables-agiggc), Anne renunță la locul ei la facultate ca să rămână cu Marilla, care își pierde vederea. E împăcată, iar noi ne bucurăm pentru ea cu un nod în gât.\n\nMulte finaluri sunt două dintre astea deodată. Numele sunt bune doar dacă îți dau o idee pentru finalul tău."
  },
  {
   "heading": "Găsește întrebarea pe care a pus-o povestea ta",
   "body": "Întoarce-te la primul capitol și caută clipa în care un cititor începe să se întrebe ceva. Scrie asta ca pe o singură întrebare. Apoi scrie-le pe cele mai mici, venite mai târziu.\n\nIată-l pe Vlad, de 16 ani. A vândut pe ascuns chitara fratelui său și încearcă s-o cumpere înapoi înainte să vină el acasă.\n\n- **Întrebarea mare:** o să spună adevărul?\n- **Întrebările mai mici:** o să recupereze chitara? Ce a făcut prietenul lui cu banii? De ce a vândut-o, de fapt?\n\nAici s-ar putea să ai o surpriză. Întrebarea care părea cea mare, *o să recupereze chitara?*, s-a dovedit a fi una mai mică. Dacă am încheia cu Vlad ținând chitara în brațe, cititorii ar zice: bine, și?\n\nÎntrebarea mare trebuie să aibă un răspuns, chiar și într-un final deschis, unde răspunsul e că nimeni nu poate ști. Cele mai mici pot primi răspuns pe drum, unele cu mult înainte de sfârșit.\n\nDacă scrii pe {{productName}}, le poți păstra pe fiecare în timp ce scrii. Atlasul poveștii, planul privat al poveștii tale, are o pagină numită „Întrebări și idei”. Adaugă-le ca Întrebare, bifează-le pe rând când un capitol le-a răspuns, iar înainte de ultimul capitol uită-te ce a rămas la „Deschise”. Unele au nevoie de un răspuns. Pe altele poate vrei să le lași deschise. E bine să știi care sunt care."
  },
  {
   "heading": "Lasă personajul principal să provoace finalul",
   "body": "Iată finalul lui Vlad într-o primă ciornă.\n\n> Ușa s-a deschis. „Știu de chitară”, a zis fratele lui. „Mi-a spus proprietara. E în regulă, nu sunt supărat. Nici nu-mi plăcea prea mult.”\n>\n> Vlad s-a simțit atât de ușurat, că a început să plângă.\n\nTotul e rezolvat, iar Vlad n-a făcut nimic. I-a fost frică de o singură frază toată povestea, și a spus-o altcineva în locul lui.\n\nAșa că dă-i fraza înapoi.\n\n> Ușa s-a deschis. Fratele lui a lăsat geanta jos și s-a uitat la suportul gol din colț.\n>\n> „E la reparat”, exersase Vlad. Era o frază bună. Ar fi ținut cel puțin până duminică.\n>\n> – Am vândut-o, a zis el.\n\nRezultatul poate fi același. Poate că fratele lui îl iartă și acum. Dar de data asta Vlad a meritat-o, și l-a costat fraza cea bună.\n\nCititorii se simt trași pe sfoară când norocul apare pe ultima pagină: o scrisoare pierdută, o mătușă bogată, cineva care se trezește din somn. Scriitorii îi spun deus ex machina, în latină „un zeu dintr-o mașinărie”. Ghinionul de la sfârșit pare la fel de ciudat. Dacă îți trebuie ceva din afară, arată-ni-l mult mai devreme, ca să pară o datorie plătită.\n\nExistă povești triste și frumoase în care un om nu poate schimba nimic. Chiar și acolo îl vedem, de obicei, alegând cum să înfrunte lucrurile."
  },
  {
   "heading": "O poveste, cinci finaluri",
   "body": "Dacă nu știi cum se termină povestea ta, scrie mai multe finaluri, de două-trei rânduri fiecare. Merge mai repede decât dacă te tot gândești. Iată-l pe Vlad de cinci ori.\n\n- **Închis.** Fratele lui nu vorbește cu el o săptămână. În a opta zi își pune din nou pantofii lângă ai lui Vlad.\n- **Deschis.** – Am vândut-o, a zis Vlad. Fratele lui și-a ridicat geanta. Apoi a lăsat-o din nou jos, și Vlad n-a știut ce înseamnă asta.\n- **În cerc.** La șase dimineața, Vlad își sprijină bicicleta de vitrina magazinului. În vitrină e acum o tobă.\n- **Cu răsturnare.** – Știu, a zis fratele lui. Eu am rugat-o pe proprietară s-o pună în vitrină. Voiam să văd cât îți ia.\n- **Dulce-amar.** În seara aceea cântă împreună, fratele lui la o chitară împrumutată. Dimineața găsește un bilet. A luat un tren mai devreme.\n\nCitește-le pe ale tale cu voce tare și observă ce face corpul tău. Unul o să te facă să taci sau o să te enerveze, pentru că e cel bun.\n\nNu e mereu cel fericit. Nu e mereu nici cel trist. Un final trist nu e mai serios, iar unul fericit nu e copilăresc. Întrebarea e dacă oamenii ăștia, după tot ce i-am văzut făcând, ar ajunge aici."
  },
  {
   "heading": "O răsturnare trebuie să fie cinstită",
   "body": "O răsturnare bună ne surprinde o secundă, apoi pare că a fost acolo tot timpul. Ne vine să ne întoarcem și să ne uităm.\n\nCea de mai sus merge doar dacă am văzut deja câteva lucruri ciudate.\n\n- Proprietara a șters chitara de praf și a pus-o în mijlocul vitrinei.\n- N-a spus niciun preț până n-a întrebat el.\n- A zis odată: „Are răbdare fratele tău”, iar noi n-am dat importanță.\n\nCând le-am citit, fiecare părea altceva. Așa ascunzi un indiciu: îi dai și altă treabă. Un indiciu care e doar indiciu se observă.\n\nCa să-ți verifici răsturnarea, povestește-i-o unui prieten așa: *Tu crezi că..., dar de fapt..., și puteai să-ți dai seama, pentru că...* Dacă a treia parte e goală, întoarce-te și strecoară două-trei lucruri mici. Se numește prefigurare.\n\nIar dacă răsturnarea îi ia ceva poveștii, de exemplu „totul a fost un vis”, întreabă-te ce primește cititorul în schimb. Ți-a dat seara lui."
  },
  {
   "heading": "Finaluri deschise: lasă o ușă deschisă, cu intenție",
   "body": "Un final deschis nu e un final care lipsește. Cititorul ar trebui să știe care e întrebarea și să aibă destul ca să răspundă în mai multe feluri.\n\nCharles Dickens a scris două finaluri pentru [*Marile speranțe*](/s/great-expectations-c617c7). În primul, Pip și Estella se întâlnesc o clipă pe stradă și se despart pentru totdeauna. Unui prieten i s-a părut prea trist, așa că Dickens a scris altul. Acum pleacă mână în mână dintr-o grădină în ruină, iar Pip spune: „N-am văzut nicio umbră a unei noi despărțiri de ea.” Sună fericit. Dar el spune doar ce *a văzut*, iar Pip s-a înșelat în privința ei toată viața. Lumea încă se ceartă pe tema asta.\n\nUșa e deschisă, și știm exact în ce cameră ne uităm.\n\nDacă cititorii termină și zic „Oare s-a dus?”, acela e un final deschis. Dacă zic „Cred că lipsește o pagină”, altceva e deschis. Roagă-l pe unul să-ți spună despre ce era ultima scenă și o să auzi care din două e."
  },
  {
   "heading": "Adu înapoi ceva de la început",
   "body": "O imagine din primele pagini se poate întoarce la sfârșit cu alt înțeles. Cititorii simt că se închide un cerc, fără să le explice nimeni.\n\nUită-te la primul capitol și fă o listă cu lucrurile din el. La Vlad:\n\n- o bicicletă\n- o pungă cu pâine caldă\n- un suport de chitară gol\n- pantofii fratelui, lângă ușă\n\nAcum întreabă-te care dintre ele ar arăta altfel după tot ce s-a întâmplat.\n\n> **La început:** Vlad mutase suportul gol după perdea, unde nu avea cine să întrebe de el.\n>\n> **La sfârșit:** Vlad a scos suportul de după perdea și l-a pus la loc în colț. Era tot gol. Arăta mai bine acolo.\n\nNimeni n-a spus că nu se mai ascunde. Am văzut noi.\n\nMerge cel mai bine cu un singur lucru. Dacă se întorc și bicicleta, și pâinea, și pantofii, cititorii încep să-l vadă pe scriitor cum mută mobila. Iar dacă nimic din începutul tău nu e de folos, ai voie să te întorci și să pui ceva acolo. Nimeni n-o să știe în ce ordine ai făcut-o."
  },
  {
   "heading": "Să știi când te oprești",
   "body": "După cel mai greu moment, cele mai multe povești au nevoie de puțin timp ca să se așeze. Cineva face un ceai. Vedem cum arată viața de acum înainte. Scriitorii numesc partea asta acțiunea descendentă, iar ultima ei bucată, deznodământ. E adesea mai scurtă decât ne așteptăm.\n\nMulte prime ciorne trec de final și merg mai departe. Iată o ultimă pagină.\n\n> Vlad a pus suportul la loc în colț. Era tot gol. Arăta mai bine acolo.\n>\n> Învățase că sinceritatea e cel mai important lucru. Din ziua aceea nu și-a mai mințit niciodată fratele, și au fost mai apropiați ca oricând.\n\nAcoperă al doilea paragraf cu mâna. Povestea s-a terminat, și e mai bună. Primul paragraf are încredere în noi. Al doilea ne ia de braț și ne explică tabloul.\n\nÎncearcă și cu al tău: scoate ultimul paragraf, apoi pe cel dinaintea lui și oprește-te când începe să doară. Pe acela pune-l la loc.\n\nPoveștile lungi își pot lua rămas-bun mai pe îndelete, mai ales dacă cititorii au trăit patruzeci de capitole cu personajele tale. Atunci chiar vrem să știm cui i-a rămas câinele. Un ultim capitol scurt, care se petrece mai târziu, uneori după ani, se numește epilog."
  },
  {
   "heading": "Cum scrii ultima frază",
   "body": "Ultima frază are o singură treabă: să fie locul în care ne oprim. Nu trebuie să fie înțeleaptă. Iată câteva feluri în care poate suna.\n\n- **Vorbește cineva.** Dorothy încheie cu: „Ce mă bucur că sunt iar acasă!”\n- **Se întâmplă ceva mic.** Și-a pus pantofii lângă ai lui Vlad.\n- **Ne luăm ochii de acolo.** *Frankenstein* se închide cu creatura dusă de valuri, „pierdută în întuneric și depărtare”.\n- **Privim înainte.** Afară, primele biciclete cu pâine erau deja pe drum.\n\nCitește-ți ultimele trei rânduri cu voce tare. Unde îți coboară vocea singură? Adesea acolo e adevărata ultimă frază, iar ce vine după ea poate să plece.\n\nDacă îți publici povestea capitol cu capitol, spune-le cititorilor că acesta e ultimul. O să-l citească altfel și o să vrea să-ți spună ceva la sfârșit.\n\nApoi lasă-l în pace o săptămână înainte să schimbi ceva. În ziua în care termini, orice final pare ori perfect, ori groaznic."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos îți cere să închei o poveste în două feluri. Scrie-le întâi pe ale tale, dacă poți. Aici, pe Ivo l-au sunat de la biroul de obiecte pierdute pentru o haină de copil cu numele lui în ea, iar el e sigur că n-a pierdut nimic, niciodată.\n\n**Primește ce vrea.**\n\n> – Vedeți? a zis Ivo. E de copil. N-are cum să fie a mea. Funcționarul i-a tăiat numele de pe listă. Avusese dreptate și a mers acasă fără haină, prin ploaie.\n\n**Nu primește.**\n\n> Ivo a băgat mâna în buzunarul hainei. Era acolo un bilet de tramvai și o scoică. A stat așa o vreme. – Iertați-mă că am întârziat, a zis.\n\n**La ce întrebare răspund?** La început, el crede că n-a pierdut nimic niciodată. În primul final crede mai departe, iar noi știm că nu e așa. În al doilea își aduce aminte.\n\n**Care e mai adevărat?** Ar putea fi amândouă. Primul e mai rece și puțin amuzant. Al doilea schimbă tot ce credeam despre listele lui atente. Dacă povestea a fost blândă cu el până acum, al doilea o să pară cel bun. Dacă a râs de el, primul.\n\nBiletul de tramvai și scoica trebuie acum să apară undeva mai devreme. Asta e treaba de luni."
  }
 ],
 "example": {
  "title": "Anne de la Green Gables",
  "author": "L. M. Montgomery",
  "text": "Citește ultimul capitol, „The Bend in the Road” (Cotul drumului). Anne pierde ceva pentru care a muncit, și alegerea e a ei. Uită-te la ultima pagină: fereastra, vântul în cireși, lumina din casa prietenei ei. Pe toate le-ai mai văzut. Observă cât de puțin se explică și ce simți totuși.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Două finaluri",
  "text": "Ia o poveste de-a ta, terminată sau nu. Scrie întrebarea pe care o pune la început.\n\nApoi scrie două finaluri, de trei-patru rânduri fiecare. Într-unul, personajul principal primește ce vrea. În celălalt, nu. În amândouă lasă-l să facă ceva, chiar dacă e doar o frază sau un pas.\n\nCitește-le cu voce tare. Păstrează-l pe cel care pare mai adevărat, care poate nu e cel mai plăcut. Salvează-l și pe celălalt. Le poți ține pe amândouă ca ciorne pe {{productName}} până te hotărăști.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum închei o poveste: cinci feluri de final, cu exemple",
  "description": "Cum închei o poveste: cinci feluri de final, fiecare cu un exemplu clasic, cum scrii o răsturnare cinstită și cum știi când să te oprești.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så avslutar du en berättelse
select pg_temp.publish_guide_translation('endings-that-land', 'sv', $json${
 "title": "Så avslutar du en berättelse",
 "summary": "Fem sorters slut, en berättelse som slutar på fem sätt och var sista meningen ska stå.",
 "subtitle": "Fem sorters slut med en klassiker till varje, samma berättelse avslutad fem gånger och hur du vet när det är dags att sluta.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "För att avsluta en berättelse går du tillbaka till frågan den ställde i början och svarar på den, genom något som huvudpersonen gör. Sluta sedan tidigare än du tror. Svaret kan vara ja, nej eller ”inte så som du hoppades”.\n\nSlut känns svåra, för allt du har skrivit tidigare står bakom dem och väntar. Det hjälper att veta att slutet oftast redan finns i berättelsen. Du letar efter det mer än du hittar på det.\n\nFör att visa hur slut fungerar avslöjar den här guiden hur sju gamla böcker slutar. Om du är mitt i en av dem, hoppa över det stycket och kom tillbaka.",
 "steps": [
  {
   "heading": "Fem sorters slut, med en klassiker till varje",
   "body": "- **Avslutat: frågan får ett svar.** I [*En julsaga*](/s/a-christmas-carol-classic) undrar vi om Scrooge kan förändras. Det gör han, och vi ser honom göra det, med en kalkon.\n- **Öppet: vi får svara själva.** I [*Tidsmaskinen*](/s/the-time-machine-weil3p) ger sig tidsresenären av en gång till. Hans vän väntar i tre år, och ”han har aldrig kommit tillbaka”. Vi blir sittande med två torkade blommor från framtiden.\n- **Cirkeln sluts: tillbaka där vi började.** [*Trollkarlen från Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) slutar på samma grå gård. Gården har inte förändrats. Dorothy springer mot den.\n- **En oväntad vändning: vi hade förstått fel.** I ”The Gift of the Magi”, ur [*The Four Million*](/s/the-four-million-0nuze4) av O. Henry, säljer en ung fru sitt hår för att köpa en kedja till sin mans klocka. Han har sålt klockan för att köpa kammar till hennes hår.\n- **Bitterljuvt: något vinns och något går förlorat.** I slutet av [*Anne på Grönkulla*](/s/anne-of-green-gables-agiggc) avstår Anne från sin plats på college för att stanna hos Marilla, som håller på att förlora synen. Hon är till freds, och vi är glada för hennes skull med en klump i halsen.\n\nMånga slut är två av de här på en gång. Namnen är bara till nytta om de ger dig en idé till ditt eget."
  },
  {
   "heading": "Hitta frågan som din berättelse ställde",
   "body": "Gå tillbaka till första kapitlet och leta efter ögonblicket när en läsare börjar undra. Skriv ner det som en enda fråga. Skriv sedan ner de mindre som kom senare.\n\nHär är Milo, 16. Han har sålt sin brors gitarr i hemlighet och försöker köpa tillbaka den innan brodern kommer hem.\n\n- **Den stora frågan:** kommer han att berätta sanningen?\n- **Mindre frågor:** får han tag på gitarren? Vad gjorde hans vän med pengarna? Varför sålde han den över huvud taget?\n\nHär kan du bli förvånad. Frågan som verkade vara den stora, *får han tag på gitarren?*, visade sig vara en av de mindre. Om vi slutade med Milo med gitarren i handen skulle läsarna säga: jaha, och?\n\nDen stora frågan måste ha ett svar, även i ett öppet slut, där svaret är att ingen kan veta. De mindre kan få sina svar på vägen, en del av dem långt före slutet.\n\nOm du skriver på {{productName}} kan du spara var och en medan du skriver. Story Atlas, den privata planen för din berättelse, har en sida som heter ”Frågor och idéer”. Lägg till dem som Fråga, bocka av var och en när ett kapitel har svarat på den, och titta före sista kapitlet på vad som står kvar under ”Öppna”. Några av dem behöver ett svar. Andra kanske du vill lämna öppna. Det är bra att veta vilka."
  },
  {
   "heading": "Låt huvudpersonen orsaka slutet",
   "body": "Här är Milos slut i ett första utkast.\n\n> Dörren öppnades. ”Jag vet om det där med gitarren”, sa hans bror. ”Ägaren berättade det. Det är lugnt, jag är inte arg. Jag har aldrig gillat den särskilt mycket.”\n>\n> Milo blev så lättad att han grät.\n\nAllt är löst, och Milo har inte gjort någonting. Han har varit rädd för en enda mening i en hel berättelse, och någon annan sa den åt honom.\n\nSå ge honom meningen tillbaka.\n\n> Dörren öppnades. Hans bror ställde ner väskan och tittade på det tomma stället i hörnet.\n>\n> ”Den är på lagning”, hade Milo övat. Det var en bra mening. Den skulle hålla åtminstone till söndag.\n>\n> ”Jag har sålt den”, sa han.\n\nResultatet kan bli detsamma. Hans bror kanske förlåter honom ändå. Men nu är det något som Milo har förtjänat, och det kostade honom den bra meningen.\n\nLäsare känner sig lurade när turen dyker upp på sista sidan: ett försvunnet brev, en rik moster, någon som vaknar. Det kallas deus ex machina, latin för ”en gud ur en maskin”. Otur på slutet känns lika konstigt. Om något måste komma utifrån, låt oss se det mycket tidigare, så att det känns som en skuld som betalas.\n\nDet finns sorgliga och vackra berättelser där en människa inte kan ändra något. Även där får vi oftast se henne välja hur hon ska möta det."
  },
  {
   "heading": "En berättelse, fem slut",
   "body": "Om du inte vet hur din berättelse slutar, skriv flera slut, två eller tre rader till varje. Det går fortare än att fundera på det. Här är Milo fem gånger.\n\n- **Avslutat.** Hans bror pratar inte med honom på en vecka. På den åttonde dagen ställer han sina skor bredvid Milos igen.\n- **Öppet.** ”Jag har sålt den”, sa Milo. Hans bror tog upp väskan. Sedan ställde han ner den igen, och Milo kunde inte avgöra vad det betydde.\n- **Cirkeln sluts.** Klockan sex på morgonen lutar Milo cykeln mot skyltfönstret. Någon har ställt en trumma där inne.\n- **En oväntad vändning.** ”Jag vet”, sa hans bror. ”Det var jag som bad henne ställa den i fönstret. Jag ville se hur lång tid det skulle ta för dig.”\n- **Bitterljuvt.** De spelar tillsammans den kvällen, hans bror på en lånad gitarr. På morgonen ligger det en lapp där. Han har tagit ett tidigare tåg.\n\nLäs dina egna högt och lägg märke till vad kroppen gör. Ett av dem kommer att göra dig tyst, eller reta dig för att det är rätt.\n\nDet är inte alltid det lyckliga. Det är inte alltid det sorgliga heller. Ett sorgligt slut är inte mer seriöst, och ett lyckligt är inte barnsligt. Frågan är om de här människorna, efter allt vi har sett dem göra, skulle hamna här."
  },
  {
   "heading": "En oväntad vändning måste vara ärlig",
   "body": "En bra vändning överraskar oss i en sekund och känns sedan som om den hade funnits där hela tiden. Vi vill gå tillbaka och titta.\n\nVändningen här ovanför fungerar bara om vi redan har sett några konstiga saker.\n\n- Ägaren putsade gitarren och ställde den mitt i fönstret.\n- Hon sa aldrig något pris förrän han frågade.\n- Hon sa en gång: ”Han har tålamod, din bror”, och vi tänkte inte mer på det.\n\nVar och en av dem såg ut som något annat när vi läste den. Det är så du gömmer en ledtråd: ge den ett jobb till. Om en ledtråd bara är en ledtråd märker folk den.\n\nTesta din vändning genom att berätta den för en vän så här: *Du tror att ..., men i själva verket ..., och du kunde ha vetat det, för ...* Om den tredje delen är tom, gå tillbaka och lägg in två eller tre små saker. Det kallas att plantera.\n\nOch om vändningen tar något ifrån berättelsen, till exempel ”allt var en dröm”, fråga dig vad läsaren får i stället. Vi har ju gett dig vår kväll."
  },
  {
   "heading": "Öppna slut: lämna en dörr öppen, med flit",
   "body": "Ett öppet slut är inte ett slut som saknas. Läsaren ska veta vilken frågan är och ha tillräckligt för att kunna svara på mer än ett sätt.\n\nCharles Dickens skrev två slut till [*Lysande utsikter*](/s/great-expectations-c617c7). I det första möts Pip och Estella en kort stund på en gata och skiljs för alltid. En vän tyckte att det var för sorgligt, så Dickens skrev ett nytt. Nu lämnar de en förfallen trädgård hand i hand, och Pip säger: ”Jag såg ingen skugga av ett nytt avsked från henne.” Det låter lyckligt. Men han säger bara vad han *såg*, och Pip har haft fel om henne i hela sitt liv. Folk är fortfarande oense om det.\n\nDörren är öppen, och vi vet precis vilket rum vi tittar in i.\n\nOm dina läsare blir klara och säger ”jag undrar om hon åkte”, då är det ett öppet slut. Om de säger ”jag tror att det fattas en sida”, då är det något annat som är öppet. Be en av dem berätta vad sista scenen handlade om, så hör du vilket det är."
  },
  {
   "heading": "Ta tillbaka något från början",
   "body": "En bild från de första sidorna kan komma tillbaka på slutet och betyda något nytt. Läsarna får känslan av att en cirkel sluts, utan att någon förklarar det.\n\nTitta på ditt första kapitel och gör en lista över sakerna i det. För Milo:\n\n- en cykel\n- en påse med varmt bröd\n- ett tomt gitarrställ\n- en brors skor vid dörren\n\nFråga nu vilken av dem som skulle se annorlunda ut efter det som har hänt.\n\n> **I början:** Milo hade flyttat det tomma stället bakom gardinen, där ingen skulle fråga om det.\n>\n> **På slutet:** Milo tog fram stället bakom gardinen och satte tillbaka det i hörnet. Det var fortfarande tomt. Det såg bättre ut där.\n\nIngen har sagt att han har slutat gömma sig. Vi såg det.\n\nDet fungerar bäst med en sak. Om cykeln, brödet och skorna också kommer tillbaka börjar läsarna se hur den som skriver går och möblerar. Och om ingenting i din början går att använda får du gå tillbaka och lägga dit något. Ingen kommer att veta i vilken ordning du gjorde det."
  },
  {
   "heading": "Veta när det är dags att sluta",
   "body": "Efter det svåraste ögonblicket behöver de flesta berättelser lite tid för att landa. Någon kokar te. Vi ser hur det nya vardagslivet ser ut. Det brukar kallas avtoning, och den sista biten av den för upplösningen. Den är ofta kortare än vi väntar oss.\n\nMånga första utkast går förbi slutet och bara fortsätter. Här är en sista sida.\n\n> Milo satte tillbaka stället i hörnet. Det var fortfarande tomt. Det såg bättre ut där.\n>\n> Han hade lärt sig att ärlighet var det viktigaste av allt. Från den dagen ljög han aldrig mer för sin bror, och de stod varandra närmare än någonsin.\n\nTäck det andra stycket med handen. Berättelsen är slut, och den är bättre. Det första stycket litar på oss. Det andra tar oss i armen och förklarar tavlan.\n\nProva med ditt eget: ta bort sista stycket, sedan det före, och sluta när det börjar göra ont. Sätt tillbaka just det.\n\nLånga berättelser kan ta längre tid på sig att säga adjö, särskilt om läsarna har levt med dina karaktärer i fyrtio kapitel. Då vill vi faktiskt veta vem som fick hunden. Ett kort sista kapitel som utspelar sig senare, ibland flera år senare, kallas epilog."
  },
  {
   "heading": "Så skriver du sista meningen",
   "body": "En sista mening har en enda uppgift: att vara platsen där vi stannar. Den behöver inte vara klok. Så här kan den till exempel låta.\n\n- **Någon säger något.** Dorothy slutar med: ”Jag är så glad att vara hemma igen!”\n- **Något litet händer.** Han ställde sina skor bredvid Milos.\n- **Vi tittar bort.** *Frankenstein* slutar med varelsen som förs bort av havet, ”försvunnen i mörker och fjärran”.\n- **Vi ser framåt.** Utanför var de första cykelbuden redan på väg.\n\nLäs dina tre sista rader högt. Var sjunker rösten av sig själv? Det är ofta den riktiga sista meningen, och det som kommer efter kan gå.\n\nOm du publicerar berättelsen kapitel för kapitel, tala om för läsarna att det här är det sista. De kommer att läsa det på ett annat sätt, och de kommer att vilja säga något till dig på slutet.\n\nLåt det sedan vara i en vecka innan du ändrar något. Samma dag som du blir klar ser alla slut antingen perfekta eller hemska ut."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen nedan ber dig avsluta en berättelse på två sätt. Skriv dina egna först om du kan. I den här har hittegodset ringt Ivo om en barnjacka med hans namn i, och han är säker på att han aldrig har tappat bort någonting.\n\n**Han får det han vill.**\n\n> ”Där ser ni”, sa Ivo. ”Den är till ett barn. Den kan inte vara min.” Mannen bakom disken strök hans namn. Ivo hade rätt, och han gick hem utan jacka, i regnet.\n\n**Han får det inte.**\n\n> Ivo stack handen i jackans ficka. Där låg en spårvagnsbiljett och ett snäckskal. Han stod där en stund. ”Förlåt att jag är sen”, sa han.\n\n**Vilken fråga svarar de på?** I början tror han att han aldrig har tappat bort något. I det första slutet fortsätter han att tro det, och vi vet bättre. I det andra minns han.\n\n**Vilket är sannast?** Båda skulle kunna vara det. Det första är kallare och lite roligt. Det andra förändrar allt vi trodde om hans noggranna listor. Om berättelsen har varit snäll mot honom hittills kommer det andra att kännas rätt. Om den har skrattat åt honom gör det första det.\n\nSpårvagnsbiljetten och snäckskalet måste nu dyka upp någonstans tidigare. Det är måndagens jobb."
  }
 ],
 "example": {
  "title": "Anne på Grönkulla",
  "author": "L. M. Montgomery",
  "text": "Läs sista kapitlet, ”The Bend in the Road” (Kröken på vägen). Anne förlorar något som hon har kämpat för, och hon väljer det själv. Titta på sista sidan: fönstret, vinden i körsbärsträden, ljuset hos hennes vän. Du har sett allt det förut. Lägg märke till hur lite som förklaras, och vad du känner ändå.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Två slut",
  "text": "Ta en egen berättelse, färdig eller inte. Skriv ner frågan den ställer i början.\n\nSkriv sedan två slut, tre eller fyra rader till varje. I det ena får huvudpersonen det den vill ha. I det andra inte. Låt huvudpersonen göra något i båda, även om det bara är en mening eller ett steg.\n\nLäs dem högt. Behåll det som känns sannast, vilket kanske inte är det som känns trevligast. Spara det andra också. Du kan ha kvar båda som utkast på {{productName}} tills du är säker.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Avsluta en berättelse: fem sorters slut, med exempel",
  "description": "Så avslutar du en berättelse: fem sorters slut med en klassiker till varje, hur du skriver en ärlig vändning och hur du vet när det är dags att sluta.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik avslutter du en fortelling
select pg_temp.publish_guide_translation('endings-that-land', 'nb', $json${
 "title": "Slik avslutter du en fortelling",
 "summary": "Fem slags slutter, én fortelling avsluttet på fem måter, og hvor den siste setningen skal stå.",
 "subtitle": "Fem slags slutter med en klassiker til hver, den samme fortellingen avsluttet fem ganger, og hvordan du vet når det er på tide å slutte.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "For å avslutte en fortelling går du tilbake til spørsmålet den stilte i begynnelsen, og svarer på det gjennom noe hovedpersonen gjør. Slutt så tidligere enn du tror. Svaret kan være ja, nei eller «ikke slik du håpet».\n\nSlutter kjennes vanskelige, for alt du har skrevet før, står bak dem og venter. Det hjelper å vite at slutten som regel allerede finnes i fortellingen. Du leter etter den mer enn du finner den på.\n\nFor å vise hvordan slutter virker, røper denne guiden hvordan sju gamle bøker ender. Er du midt i en av dem, så hopp over det avsnittet og kom tilbake.",
 "steps": [
  {
   "heading": "Fem slags slutter, med en klassiker til hver",
   "body": "- **Avsluttet: Spørsmålet får et svar.** I [*Et juleeventyr*](/s/a-christmas-carol-classic) lurer vi på om Scrooge kan forandre seg. Det gjør han, og vi ser ham gjøre det, med en kalkun.\n- **Åpen: Vi må svare selv.** I [*Tidsmaskinen*](/s/the-time-machine-weil3p) drar den tidsreisende av gårde en gang til. Vennen hans venter i tre år, og «han har aldri kommet tilbake». Vi sitter igjen med to tørkede blomster fra framtiden.\n- **Ringen sluttes: tilbake der vi begynte.** [*Trollmannen fra Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) slutter på den samme grå gården. Gården har ikke forandret seg. Dorothy løper mot den.\n- **En uventet vending: Vi hadde misforstått.** I «The Gift of the Magi», fra [*The Four Million*](/s/the-four-million-0nuze4) av O. Henry, selger en ung kone håret sitt for å kjøpe en kjede til klokka til mannen sin. Han har solgt klokka for å kjøpe kammer til håret hennes.\n- **Bittersøt: Noe blir vunnet, og noe går tapt.** På slutten av [*Anne fra Bjørkely*](/s/anne-of-green-gables-agiggc) gir Anne fra seg plassen på college for å bli hos Marilla, som er i ferd med å miste synet. Hun har slått seg til ro med det, og vi er glade på hennes vegne med en klump i halsen.\n\nMange slutter er to av disse på en gang. Navnene er bare nyttige hvis de gir deg en idé til din egen."
  },
  {
   "heading": "Finn spørsmålet fortellingen din stilte",
   "body": "Gå tilbake til det første kapittelet og let etter øyeblikket da en leser begynner å lure. Skriv det ned som ett spørsmål. Skriv så ned de mindre, som kom senere.\n\nHer er Milo, 16. Han har solgt gitaren til broren i hemmelighet og prøver å kjøpe den tilbake før broren kommer hjem.\n\n- **Det store spørsmålet:** Kommer han til å fortelle sannheten?\n- **Mindre spørsmål:** Får han tak i gitaren? Hva gjorde vennen hans med pengene? Hvorfor solgte han den i det hele tatt?\n\nHer kan du bli overrasket. Spørsmålet som så ut til å være det store, *får han tak i gitaren?*, viste seg å være et av de mindre. Hvis vi sluttet med Milo med gitaren i hendene, ville leserne si: ja, og?\n\nDet store spørsmålet må ha et svar, også i en åpen slutt, der svaret er at ingen kan vite det. De mindre kan få svar underveis, noen av dem lenge før slutten.\n\nSkriver du på {{productName}}, kan du lagre hvert av dem mens du skriver. Story Atlas, den private planen for fortellingen din, har en side som heter «Spørsmål og ideer». Legg dem til som Spørsmål, kryss av hvert av dem når et kapittel har svart på det, og se før det siste kapittelet på hva som fortsatt står under «Åpne». Noen av dem trenger et svar. Andre vil du kanskje la stå åpne. Det er greit å vite hvilke."
  },
  {
   "heading": "La hovedpersonen forårsake slutten",
   "body": "Her er slutten til Milo i et første utkast.\n\n> Døra gikk opp. «Jeg vet om gitaren», sa broren. «Eieren fortalte det. Det går bra, jeg er ikke sint. Jeg har aldri likt den noe særlig.»\n>\n> Milo ble så lettet at han gråt.\n\nAlt er løst, og Milo har ikke gjort noe. Han har vært redd for én setning gjennom en hel fortelling, og noen andre sa den for ham.\n\nSå gi ham setningen tilbake.\n\n> Døra gikk opp. Broren satte fra seg bagen og så på det tomme stativet i hjørnet.\n>\n> «Den er til reparasjon», hadde Milo øvd på. Det var en god setning. Den ville holde i hvert fall til søndag.\n>\n> «Jeg har solgt den», sa han.\n\nResultatet kan bli det samme. Broren kan fortsatt tilgi ham. Men nå er det noe Milo har fortjent, og det kostet ham den gode setningen.\n\nLesere føler seg lurt når flaksen dukker opp på siste side: et brev som var blitt borte, en rik tante, noen som våkner. Det kalles deus ex machina, latin for «en gud fra en maskin». Uflaks på slutten kjennes like rart. Må noe komme utenfra, så la oss se det mye tidligere, så det kjennes som en gjeld som blir betalt.\n\nDet finnes triste og vakre fortellinger der et menneske ikke kan endre noe. Også der får vi som regel se dem velge hvordan de skal møte det."
  },
  {
   "heading": "Én fortelling, fem slutter",
   "body": "Vet du ikke hvordan fortellingen din slutter, så skriv flere slutter, to eller tre linjer til hver. Det går fortere enn å gruble på det. Her er Milo fem ganger.\n\n- **Avsluttet.** Broren snakker ikke til ham på en uke. Den åttende dagen setter han skoene sine ved siden av Milos igjen.\n- **Åpen.** «Jeg har solgt den», sa Milo. Broren tok opp bagen. Så satte han den ned igjen, og Milo skjønte ikke hva det betydde.\n- **Ringen sluttes.** Klokka seks om morgenen lener Milo sykkelen mot butikkvinduet. Noen har satt en tromme der inne.\n- **En uventet vending.** «Jeg vet det», sa broren. «Det var jeg som ba henne sette den i vinduet. Jeg ville se hvor lang tid du brukte.»\n- **Bittersøt.** De spiller sammen den kvelden, broren på en lånt gitar. Om morgenen ligger det en lapp der. Han har tatt et tidligere tog.\n\nLes dine egne høyt og legg merke til hva kroppen gjør. Én av dem kommer til å gjøre deg stille, eller irritere deg fordi den er riktig.\n\nDet er ikke alltid den lykkelige. Det er ikke alltid den triste heller. En trist slutt er ikke mer seriøs, og en lykkelig er ikke barnslig. Spørsmålet er om disse menneskene, etter alt vi har sett dem gjøre, ville havnet her."
  },
  {
   "heading": "En uventet vending må være ærlig",
   "body": "En god vending overrasker oss i et sekund og kjennes så som om den hadde vært der hele tiden. Vi får lyst til å gå tilbake og se.\n\nVendingen ovenfor virker bare hvis vi allerede har sett noen rare ting.\n\n- Eieren pusset gitaren og satte den midt i vinduet.\n- Hun sa aldri noen pris før han spurte.\n- En gang sa hun: «Han er tålmodig, broren din», og vi tenkte ikke mer over det.\n\nHver av dem så ut som noe annet da vi leste den. Det er slik du gjemmer et spor: Gi det en jobb til. Hvis et spor bare er et spor, legger folk merke til det.\n\nFor å teste vendingen forteller du den til en venn på denne måten: *Du tror at ..., men egentlig ..., og du kunne ha visst det, fordi ...* Er den tredje delen tom, går du tilbake og legger inn to eller tre små ting. På norsk kalles det gjerne et frampek.\n\nOg tar vendingen noe fra fortellingen, for eksempel «alt var en drøm», så spør deg hva leseren får igjen. Vi har jo gitt deg kvelden vår."
  },
  {
   "heading": "Åpne slutter: La en dør stå åpen, med vilje",
   "body": "En åpen slutt er ikke en slutt som mangler. Leseren skal vite hva spørsmålet er, og ha nok til å kunne svare på mer enn én måte.\n\nCharles Dickens skrev to slutter til [*Store forventninger*](/s/great-expectations-c617c7). I den første møtes Pip og Estella et øyeblikk på en gate og skilles for godt. En venn syntes det var for trist, så Dickens skrev en ny. Nå forlater de en forfallen hage hånd i hånd, og Pip sier: «Jeg så ingen skygge av en ny avskjed fra henne.» Det høres lykkelig ut. Men han sier bare hva han *så*, og Pip har tatt feil av henne hele livet. Folk er fortsatt uenige om det.\n\nDøra er åpen, og vi vet nøyaktig hvilket rom vi ser inn i.\n\nHvis leserne dine blir ferdige og sier «jeg lurer på om hun dro», er det en åpen slutt. Sier de «jeg tror det mangler en side», er det noe annet som er åpent. Be en av dem fortelle hva den siste scenen handlet om, så hører du hvilken av dem det er."
  },
  {
   "heading": "Ta tilbake noe fra begynnelsen",
   "body": "Et bilde fra de første sidene kan komme tilbake på slutten og bety noe nytt. Leserne får følelsen av at en ring sluttes, uten at noen forklarer det.\n\nSe på det første kapittelet ditt og lag en liste over tingene i det. For Milo:\n\n- en sykkel\n- en pose med varmt brød\n- et tomt gitarstativ\n- skoene til broren ved døra\n\nSpør nå hvilken av dem som ville sett annerledes ut etter det som har skjedd.\n\n> **I begynnelsen:** Milo hadde flyttet det tomme stativet bak gardinen, der ingen ville spørre om det.\n>\n> **På slutten:** Milo tok fram stativet bak gardinen og satte det tilbake i hjørnet. Det var fortsatt tomt. Det så bedre ut der.\n\nIngen har sagt at han har sluttet å gjemme seg. Vi så det.\n\nDet virker best med én ting. Kommer sykkelen, brødet og skoene også tilbake, begynner leserne å se den som skriver, gå og flytte møbler. Og er det ingenting i begynnelsen din du kan bruke, har du lov til å gå tilbake og legge noe der. Ingen kommer til å vite hvilken rekkefølge du gjorde det i."
  },
  {
   "heading": "Vit når du skal slutte",
   "body": "Etter det vanskeligste øyeblikket trenger de fleste fortellinger litt tid til å lande. Noen lager te. Vi ser hvordan den nye hverdagen ser ut. Det kalles gjerne avtoning, og den siste biten av den kalles avslutningen. Den er ofte kortere enn vi venter.\n\nMange førsteutkast går forbi slutten og bare fortsetter. Her er en siste side.\n\n> Milo satte stativet tilbake i hjørnet. Det var fortsatt tomt. Det så bedre ut der.\n>\n> Han hadde lært at ærlighet var det viktigste av alt. Fra den dagen løy han aldri mer til broren, og de sto hverandre nærmere enn noensinne.\n\nDekk til det andre avsnittet med hånden. Fortellingen er slutt, og den er bedre. Det første avsnittet stoler på oss. Det andre tar oss i armen og forklarer bildet.\n\nPrøv med ditt eget: Ta bort det siste avsnittet, så det før, og stopp når det begynner å gjøre vondt. Sett akkurat det tilbake.\n\nLange fortellinger kan bruke lengre tid på å si farvel, særlig hvis leserne har levd med karakterene dine i førti kapitler. Da vil vi faktisk vite hvem som fikk hunden. Et kort siste kapittel som foregår senere, noen ganger flere år senere, kalles en epilog."
  },
  {
   "heading": "Slik skriver du den siste setningen",
   "body": "En siste setning har én jobb: å være stedet der vi stopper. Den trenger ikke å være klok. Her er noen måter den kan høres ut på.\n\n- **Noen sier noe.** Dorothy slutter med: «Jeg er så glad for å være hjemme igjen!»\n- **Noe lite skjer.** Han satte skoene sine ved siden av Milos.\n- **Vi ser bort.** *Frankenstein* slutter med skapningen som blir ført bort av havet, «forsvunnet i mørket og det fjerne».\n- **Vi ser framover.** Utenfor var de første syklene med brød allerede på veien.\n\nLes de tre siste linjene dine høyt. Hvor synker stemmen av seg selv? Det er ofte den egentlige siste setningen, og det som kommer etter, kan gå.\n\nPubliserer du fortellingen kapittel for kapittel, så si til leserne at dette er det siste. De kommer til å lese det på en annen måte, og de kommer til å ville si noe til deg på slutten.\n\nLa den så ligge i fred en uke før du endrer på den. Den dagen du blir ferdig, ser alle slutter enten perfekte eller forferdelige ut."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber deg avslutte en fortelling på to måter. Skriv dine egne først hvis du kan. I denne har hittegodskontoret ringt Ivo om en barnejakke med navnet hans i, og han er sikker på at han aldri har mistet noe.\n\n**Han får det han vil.**\n\n> «Der ser dere», sa Ivo. «Den er til et barn. Den kan ikke være min.» Mannen bak skranken strøk navnet hans. Ivo hadde rett, og han gikk hjem uten jakke, i regnet.\n\n**Han får det ikke.**\n\n> Ivo stakk hånden i lommen på jakken. Der lå det en trikkebillett og et skjell. Han ble stående en stund. «Beklager at jeg er sen», sa han.\n\n**Hvilket spørsmål svarer de på?** I begynnelsen tror han at han aldri har mistet noe. I den første slutten fortsetter han å tro det, og vi vet bedre. I den andre husker han.\n\n**Hvilken er sannest?** Begge kan være det. Den første er kaldere og litt morsom. Den andre endrer alt vi trodde om de nøye listene hans. Har fortellingen vært snill mot ham til nå, kjennes den andre riktig. Har den ledd av ham, gjør den første det.\n\nTrikkebilletten og skjellet må nå dukke opp et sted tidligere. Det er jobben for mandag."
  }
 ],
 "example": {
  "title": "Anne fra Bjørkely",
  "author": "L. M. Montgomery",
  "text": "Les det siste kapittelet, «The Bend in the Road» (Svingen på veien). Anne mister noe hun har jobbet for, og hun velger det selv. Se på den siste siden: vinduet, vinden i kirsebærtrærne, lyset hos venninnen. Du har sett alt sammen før. Legg merke til hvor lite som blir forklart, og hva du kjenner likevel.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "To slutter",
  "text": "Ta en av dine egne fortellinger, ferdig eller ikke. Skriv ned spørsmålet den stiller i begynnelsen.\n\nSkriv så to slutter, tre eller fire linjer til hver. I den ene får hovedpersonen det hun eller han vil ha. I den andre ikke. La hovedpersonen gjøre noe i begge, selv om det bare er én setning eller ett skritt.\n\nLes dem høyt. Behold den som kjennes sannest, som kanskje ikke er den som kjennes hyggeligst. Lagre den andre også. Du kan ha begge liggende som utkast på {{productName}} til du er sikker.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Avslutte en fortelling: fem slags slutter, med eksempler",
  "description": "Slik avslutter du en fortelling: fem slags slutter med en klassiker til hver, hvordan du skriver en ærlig vending, og hvordan du vet når du skal slutte.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan slutter du en fortælling
select pg_temp.publish_guide_translation('endings-that-land', 'da', $json${
 "title": "Sådan slutter du en fortælling",
 "summary": "Fem slags slutninger, én fortælling, der slutter på fem måder, og hvor den sidste sætning skal stå.",
 "subtitle": "Fem slags slutninger med en klassiker til hver, den samme fortælling sluttet fem gange, og hvordan du ved, hvornår du skal stoppe.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "For at slutte en fortælling går du tilbage til det spørgsmål, den stillede i begyndelsen, og svarer på det gennem noget, hovedpersonen gør. Stop så tidligere, end du tror. Svaret kan være ja, nej eller »ikke sådan, som du håbede«.\n\nSlutninger føles svære, for alt det, du har skrevet før, står bag dem og venter. Det hjælper at vide, at slutningen som regel allerede er i fortællingen. Du leder mere efter den, end du finder på den.\n\nFor at vise, hvordan slutninger virker, afslører denne guide, hvordan syv gamle bøger ender. Er du midt i en af dem, så spring det afsnit over, og kom tilbage.",
 "steps": [
  {
   "heading": "Fem slags slutninger, med en klassiker til hver",
   "body": "- **Lukket: Spørgsmålet får et svar.** I [*Et juleeventyr*](/s/a-christmas-carol-classic) spørger vi os selv, om Scrooge kan forandre sig. Det gør han, og vi ser ham gøre det, med en kalkun.\n- **Åben: Vi må selv svare.** I [*Tidsmaskinen*](/s/the-time-machine-weil3p) tager den tidsrejsende af sted en gang til. Hans ven venter i tre år, og »han er aldrig vendt tilbage«. Vi sidder tilbage med to tørrede blomster fra fremtiden.\n- **Ringen sluttes: tilbage, hvor vi begyndte.** [*Troldmanden fra Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) slutter på den samme grå gård. Gården har ikke forandret sig. Dorothy løber hen mod den.\n- **En uventet drejning: Vi havde forstået det forkert.** I »The Gift of the Magi«, fra [*The Four Million*](/s/the-four-million-0nuze4) af O. Henry, sælger en ung kone sit hår for at købe en kæde til sin mands ur. Han har solgt uret for at købe kamme til hendes hår.\n- **Bittersød: Noget bliver vundet, og noget går tabt.** I slutningen af [*Anne fra Grønnebakken*](/s/anne-of-green-gables-agiggc) opgiver Anne sin plads på college for at blive hos Marilla, som er ved at miste synet. Hun har fred med det, og vi er glade på hendes vegne med en klump i halsen.\n\nMange slutninger er to af dem på én gang. Navnene er kun nyttige, hvis de giver dig en idé til din egen."
  },
  {
   "heading": "Find det spørgsmål, din fortælling stillede",
   "body": "Gå tilbage til dit første kapitel, og led efter det øjeblik, hvor en læser begynder at undre sig. Skriv det ned som ét spørgsmål. Skriv så de mindre ned, der kom senere.\n\nHer er Milo på 16. Han har solgt sin brors guitar i hemmelighed og prøver at købe den tilbage, før broren kommer hjem.\n\n- **Det store spørgsmål:** Fortæller han sandheden?\n- **Mindre spørgsmål:** Får han fat i guitaren? Hvad gjorde hans ven med pengene? Hvorfor solgte han den i det hele taget?\n\nHer bliver du måske overrasket. Det spørgsmål, der så ud til at være det store, *får han fat i guitaren?*, viste sig at være et af de mindre. Hvis vi sluttede med Milo med guitaren i hænderne, ville læserne sige: ja, og hvad så?\n\nDet store spørgsmål skal have et svar, også i en åben slutning, hvor svaret er, at ingen kan vide det. De mindre kan få svar undervejs, nogle af dem længe før slutningen.\n\nHvis du skriver på {{productName}}, kan du gemme hvert af dem, mens du skriver. Story Atlas, den private plan for din fortælling, har en side, der hedder »Spørgsmål og idéer«. Tilføj dem som Spørgsmål, sæt hak ved hvert af dem, når et kapitel har svaret på det, og se før det sidste kapitel på, hvad der stadig står under »Åbne«. Nogle af dem kræver et svar. Andre vil du måske gerne lade stå åbne. Det er godt at vide hvilke."
  },
  {
   "heading": "Lad hovedpersonen skabe slutningen",
   "body": "Her er Milos slutning i en første kladde.\n\n> Døren gik op. »Jeg ved godt det med guitaren,« sagde hans bror. »Ejeren fortalte det. Det er i orden, jeg er ikke vred. Jeg har aldrig været særlig glad for den.«\n>\n> Milo blev så lettet, at han græd.\n\nAlt er løst, og Milo har ikke gjort noget. Han har været bange for én sætning i en hel fortælling, og en anden sagde den for ham.\n\nSå giv ham sætningen tilbage.\n\n> Døren gik op. Hans bror stillede tasken fra sig og så på det tomme stativ i hjørnet.\n>\n> »Den er til reparation,« havde Milo øvet sig på. Det var en god sætning. Den ville holde i det mindste til søndag.\n>\n> »Jeg har solgt den,« sagde han.\n\nResultatet kan blive det samme. Hans bror tilgiver ham måske stadig. Men nu er det noget, Milo har fortjent, og det kostede ham den gode sætning.\n\nLæsere føler sig snydt, når heldet dukker op på sidste side: et brev, der var blevet væk, en rig tante, en, der vågner. Det kaldes deus ex machina, latin for »en gud fra en maskine«. Uheld til sidst føles lige så mærkeligt. Hvis noget skal komme udefra, så lad os se det meget tidligere, så det føles som en gæld, der bliver betalt.\n\nDer findes triste og smukke fortællinger, hvor et menneske ikke kan ændre noget. Også der ser vi som regel, hvordan de vælger at møde det."
  },
  {
   "heading": "Én fortælling, fem slutninger",
   "body": "Hvis du ikke ved, hvordan din fortælling slutter, så skriv flere slutninger, to eller tre linjer til hver. Det går hurtigere end at tænke over det. Her er Milo fem gange.\n\n- **Lukket.** Hans bror taler ikke til ham i en uge. På den ottende dag stiller han sine sko ved siden af Milos igen.\n- **Åben.** »Jeg har solgt den,« sagde Milo. Hans bror tog tasken op. Så satte han den ned igen, og Milo kunne ikke se på ham, hvad det betød.\n- **Ringen sluttes.** Klokken seks om morgenen stiller Milo cyklen op ad butiksvinduet. Nogen har sat en tromme derind.\n- **En uventet drejning.** »Det ved jeg godt,« sagde hans bror. »Det var mig, der bad hende stille den i vinduet. Jeg ville se, hvor lang tid du var om det.«\n- **Bittersød.** De spiller sammen den aften, hans bror på en lånt guitar. Om morgenen ligger der en seddel. Han har taget et tidligere tog.\n\nLæs dine egne højt, og læg mærke til, hvad kroppen gør. En af dem vil gøre dig stille eller irritere dig, fordi den er rigtig.\n\nDet er ikke altid den lykkelige. Det er heller ikke altid den triste. En trist slutning er ikke mere seriøs, og en lykkelig er ikke barnlig. Spørgsmålet er, om disse mennesker ville ende her efter alt det, vi har set dem gøre."
  },
  {
   "heading": "En uventet drejning skal være fair",
   "body": "En god drejning overrasker os i et sekund og føles så, som om den havde været der hele tiden. Vi får lyst til at gå tilbage og se efter.\n\nDrejningen ovenfor virker kun, hvis vi allerede har set et par mærkelige ting.\n\n- Ejeren pudsede guitaren og stillede den midt i vinduet.\n- Hun nævnte aldrig en pris, før han spurgte.\n- Hun sagde engang: »Han er tålmodig, din bror,« og det tænkte vi ikke mere over.\n\nHver af dem lignede noget andet, da vi læste den. Det er sådan, du gemmer et spor: Giv det et job mere. Hvis et spor kun er et spor, lægger folk mærke til det.\n\nTest din drejning ved at fortælle den til en ven på denne måde: *Du tror, at ..., men i virkeligheden ..., og du kunne have vidst det, fordi ...* Hvis den tredje del er tom, så gå tilbage, og læg to eller tre små ting ind. Det kaldes at plante noget.\n\nOg hvis drejningen tager noget fra fortællingen, for eksempel »det hele var en drøm«, så spørg, hvad læseren får i stedet. Vi har jo givet dig vores aften."
  },
  {
   "heading": "Åbne slutninger: Lad en dør stå åben med vilje",
   "body": "En åben slutning er ikke en slutning, der mangler. Læseren skal vide, hvad spørgsmålet er, og have nok til at kunne svare på mere end én måde.\n\nCharles Dickens skrev to slutninger til [*Store forventninger*](/s/great-expectations-c617c7). I den første mødes Pip og Estella et øjeblik på en gade og skilles for altid. En ven syntes, det var for trist, så Dickens skrev en ny. Nu forlader de en forfalden have hånd i hånd, og Pip siger: »Jeg så ingen skygge af endnu en afsked med hende.« Det lyder lykkeligt. Men han siger kun, hvad han *så*, og Pip har taget fejl af hende hele sit liv. Folk er stadig uenige om det.\n\nDøren er åben, og vi ved præcis, hvilket rum vi kigger ind i.\n\nHvis dine læsere bliver færdige og siger »gad vide, om hun tog af sted«, er det en åben slutning. Hvis de siger »jeg tror, der mangler en side«, er det noget andet, der står åbent. Bed en af dem fortælle, hvad den sidste scene handlede om, så hører du, hvad det er."
  },
  {
   "heading": "Tag noget med tilbage fra begyndelsen",
   "body": "Et billede fra de første sider kan vende tilbage til sidst og betyde noget nyt. Læserne får følelsen af en ring, der sluttes, uden at nogen forklarer det.\n\nSe på dit første kapitel, og lav en liste over tingene i det. For Milo:\n\n- en cykel\n- en pose med varmt brød\n- et tomt guitarstativ\n- en brors sko ved døren\n\nSpørg nu, hvilken af dem der ville se anderledes ud efter det, der er sket.\n\n> **I begyndelsen:** Milo havde flyttet det tomme stativ om bag gardinet, hvor ingen ville spørge til det.\n>\n> **Til sidst:** Milo tog stativet frem bag gardinet og stillede det tilbage i hjørnet. Det var stadig tomt. Det så bedre ud der.\n\nIngen har sagt, at han er holdt op med at gemme sig. Vi så det.\n\nDet virker bedst med én ting. Hvis cyklen, brødet og skoene også vender tilbage, begynder læserne at se den, der skriver, gå rundt og flytte møbler. Og hvis der ikke er noget i din begyndelse, du kan bruge, må du gerne gå tilbage og lægge noget der. Ingen får at vide, i hvilken rækkefølge du gjorde det."
  },
  {
   "heading": "Vid, hvornår du skal stoppe",
   "body": "Efter det sværeste øjeblik har de fleste fortællinger brug for lidt tid til at lande. Nogen laver te. Vi ser, hvordan den nye hverdag ser ud. Det kaldes tit udtoning, og den sidste del af den kaldes afrunding. Den er ofte kortere, end vi regner med.\n\nMange første kladder går forbi slutningen og bliver ved. Her er en sidste side.\n\n> Milo stillede stativet tilbage i hjørnet. Det var stadig tomt. Det så bedre ud der.\n>\n> Han havde lært, at ærlighed var det vigtigste af alt. Fra den dag løj han aldrig mere for sin bror, og de var tættere på hinanden end nogensinde.\n\nDæk det andet afsnit med hånden. Fortællingen er slut, og den er bedre. Det første afsnit stoler på os. Det andet tager os i armen og forklarer billedet.\n\nPrøv med dit eget: Tag det sidste afsnit væk, så det før, og stop, når det begynder at gøre ondt. Sæt lige præcis det tilbage.\n\nLange fortællinger må gerne være længere om at sige farvel, især hvis læserne har levet med dine karakterer i fyrre kapitler. Så vil vi faktisk gerne vide, hvem der fik hunden. Et kort sidste kapitel, der foregår senere, nogle gange flere år senere, kaldes en epilog."
  },
  {
   "heading": "Sådan skriver du den sidste sætning",
   "body": "En sidste sætning har ét job: at være det sted, hvor vi stopper. Den behøver ikke at være klog. Her er nogle måder, den kan lyde på.\n\n- **Nogen siger noget.** Dorothy slutter med: »Jeg er så glad for at være hjemme igen!«\n- **Noget lille sker.** Han stillede sine sko ved siden af Milos.\n- **Vi ser væk.** *Frankenstein* slutter med skabningen, der bliver ført bort af havet, »forsvundet i mørke og afstand«.\n- **Vi ser fremad.** Udenfor var de første brødcykler allerede på vej.\n\nLæs dine sidste tre linjer højt. Hvor falder din stemme af sig selv? Det er tit den rigtige sidste sætning, og det, der kommer efter, kan godt ryge ud.\n\nHvis du publicerer din fortælling kapitel for kapitel, så fortæl læserne, at det her er det sidste. De vil læse det på en anden måde, og de vil gerne sige noget til dig til sidst.\n\nLad den så ligge i fred en uge, før du laver om på den. Den dag, du bliver færdig, ser alle slutninger enten perfekte eller forfærdelige ud."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen nedenfor beder dig slutte en fortælling på to måder. Skriv dine egne først, hvis du kan. I denne har hittegodskontoret ringet til Ivo om en børnefrakke med hans navn i, og han er sikker på, at han aldrig har mistet noget.\n\n**Han får det, han vil have.**\n\n> »Der kan I se,« sagde Ivo. »Den er til et barn. Den kan ikke være min.« Manden bag skranken stregede hans navn ud. Ivo havde ret, og han gik hjem uden frakke, i regnen.\n\n**Det gør han ikke.**\n\n> Ivo stak hånden i frakkens lomme. Der lå en sporvognsbillet og en muslingeskal. Han blev stående lidt. »Undskyld, jeg kommer for sent,« sagde han.\n\n**Hvilket spørgsmål svarer de på?** I begyndelsen tror han, at han aldrig har mistet noget. I den første slutning bliver han ved med at tro det, og vi ved bedre. I den anden kan han huske det.\n\n**Hvilken er mest sand?** Det kan de begge være. Den første er koldere og lidt sjov. Den anden ændrer alt det, vi troede om hans omhyggelige lister. Hvis fortællingen har været god ved ham indtil nu, vil den anden føles rigtig. Hvis den har grinet ad ham, vil den første.\n\nSporvognsbilletten og muslingeskallen skal nu dukke op et sted tidligere. Det er arbejdet til mandag."
  }
 ],
 "example": {
  "title": "Anne fra Grønnebakken",
  "author": "L. M. Montgomery",
  "text": "Læs det sidste kapitel, »The Bend in the Road« (Svinget på vejen). Anne mister noget, hun har arbejdet for, og hun vælger det selv. Se på den sidste side: vinduet, vinden i kirsebærtræerne, lyset hos veninden. Du har set det hele før. Læg mærke til, hvor lidt der bliver forklaret, og hvad du føler alligevel.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "To slutninger",
  "text": "Tag en af dine egne fortællinger, færdig eller ej. Skriv det spørgsmål ned, den stiller i begyndelsen.\n\nSkriv så to slutninger, tre eller fire linjer til hver. I den ene får hovedpersonen det, hun eller han vil have. I den anden ikke. Lad hovedpersonen gøre noget i dem begge, selvom det kun er én sætning eller ét skridt.\n\nLæs dem højt. Behold den, der føles mest sand, og som måske ikke er den, der føles rarest. Gem også den anden. Du kan have dem begge liggende som kladder på {{productName}}, indtil du er sikker.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Slut på en fortælling: fem slags slutninger, med eksempler",
  "description": "Sådan slutter du en fortælling: fem slags slutninger med en klassiker til hver, en fair uventet drejning, og hvordan du ved, hvornår du skal stoppe.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Eine Geschichte beenden
select pg_temp.publish_guide_translation('endings-that-land', 'de', $json${
 "title": "Eine Geschichte beenden",
 "summary": "Fünf Arten von Enden, eine Geschichte mit fünf Schlüssen und wo der letzte Satz hingehört.",
 "subtitle": "Fünf Arten von Enden mit je einem Klassiker, dieselbe Geschichte fünfmal beendet und woran du merkst, dass Schluss ist.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "Um eine Geschichte zu beenden, geh zurück zu der Frage, die sie am Anfang gestellt hat, und beantworte sie durch etwas, das deine Hauptfigur tut. Hör dann früher auf, als du denkst. Die Antwort kann ja sein, nein oder „nicht so, wie du gehofft hast“.\n\nEnden fühlen sich schwer an, weil alles, was du vorher geschrieben hast, hinter ihnen steht und wartet. Es hilft zu wissen, dass das Ende meistens schon in der Geschichte steckt. Du suchst es eher, als dass du es erfindest.\n\nUm zu zeigen, wie Enden funktionieren, verrät dieser Ratgeber den Schluss von sieben alten Büchern. Wenn du gerade mitten in einem davon bist, überspring den Absatz und komm später wieder.",
 "steps": [
  {
   "heading": "Fünf Arten von Enden, mit je einem Klassiker",
   "body": "- **Geschlossen: Die Frage ist beantwortet.** In [*Eine Weihnachtsgeschichte*](/s/a-christmas-carol-classic) fragen wir uns, ob Scrooge sich ändern kann. Er kann es, und wir sehen ihm dabei zu, mit einem Truthahn.\n- **Offen: Wir müssen selbst antworten.** In [*Die Zeitmaschine*](/s/the-time-machine-weil3p) bricht der Zeitreisende noch einmal auf. Sein Freund wartet drei Jahre, und „er ist nie zurückgekehrt“. Uns bleiben zwei getrocknete Blumen aus der Zukunft.\n- **Im Kreis: zurück an den Anfang.** [*Der Zauberer von Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) endet auf derselben grauen Farm. Die Farm hat sich nicht verändert. Dorothy läuft auf sie zu.\n- **Mit Twist: Wir haben es falsch verstanden.** In „The Gift of the Magi“ aus [*The Four Million*](/s/the-four-million-0nuze4) von O. Henry verkauft eine junge Frau ihr Haar, um ihrem Mann eine Kette für seine Uhr zu kaufen. Er hat die Uhr verkauft, um Kämme für ihr Haar zu kaufen.\n- **Bittersüß: Etwas ist gewonnen, und etwas ist verloren.** Am Ende von [*Anne auf Green Gables*](/s/anne-of-green-gables-agiggc) gibt Anne ihren Platz am College auf, um bei Marilla zu bleiben, die ihr Augenlicht verliert. Sie ist mit sich im Reinen, und wir freuen uns für sie, mit einem Kloß im Hals.\n\nViele Enden sind zwei davon auf einmal. Die Namen nützen nur etwas, wenn sie dir eine Idee für dein eigenes geben."
  },
  {
   "heading": "Finde die Frage, die deine Geschichte gestellt hat",
   "body": "Geh zurück zu deinem ersten Kapitel und such den Moment, in dem man sich beim Lesen zum ersten Mal etwas fragt. Schreib das als eine einzige Frage auf. Schreib dann die kleineren auf, die später dazukamen.\n\nHier ist Milo, 16. Er hat heimlich die Gitarre seines Bruders verkauft und versucht, sie zurückzukaufen, bevor der Bruder nach Hause kommt.\n\n- **Die große Frage:** Wird er die Wahrheit sagen?\n- **Kleinere Fragen:** Bekommt er die Gitarre? Was hat sein Freund mit dem Geld gemacht? Warum hat er sie überhaupt verkauft?\n\nHier erlebst du vielleicht eine Überraschung. Die Frage, die wie die große aussah, *bekommt er die Gitarre?*, war am Ende eine kleinere. Wenn wir damit aufhörten, dass Milo die Gitarre in der Hand hat, würden die Leser sagen: ja, und?\n\nDie große Frage braucht eine Antwort, auch bei einem offenen Ende, wo die Antwort lautet, dass es niemand wissen kann. Die kleineren lassen sich unterwegs beantworten, manche lange vor dem Schluss.\n\nWenn du auf {{productName}} schreibst, kannst du jede davon beim Schreiben festhalten. Der Story Atlas, der private Plan deiner Geschichte, hat eine Seite namens „Fragen und Ideen“. Füg sie dort als Frage hinzu, hak jede ab, wenn ein Kapitel sie beantwortet hat, und schau vor dem letzten Kapitel nach, was noch unter „Offen“ steht. Manche davon brauchen eine Antwort. Andere möchtest du vielleicht offen lassen. Es ist gut zu wissen, welche."
  },
  {
   "heading": "Lass deine Hauptfigur das Ende auslösen",
   "body": "Hier ist Milos Ende in einem ersten Entwurf.\n\n> Die Tür ging auf. „Ich weiß das mit der Gitarre“, sagte sein Bruder. „Die Besitzerin hat’s mir erzählt. Schon gut, ich bin nicht sauer. Ich mochte sie nie besonders.“\n>\n> Milo war so erleichtert, dass er weinte.\n\nAlles ist gelöst, und Milo hat nichts getan. Eine ganze Geschichte lang hatte er Angst vor einem einzigen Satz, und jemand anderes hat ihn für ihn gesagt.\n\nGib ihm den Satz also zurück.\n\n> Die Tür ging auf. Sein Bruder stellte die Tasche ab und sah auf den leeren Ständer in der Ecke.\n>\n> „Die ist in Reparatur“, hatte Milo geübt. Es war ein guter Satz. Er würde mindestens bis Sonntag halten.\n>\n> „Ich hab sie verkauft“, sagte er.\n\nDas Ergebnis kann dasselbe sein. Vielleicht verzeiht ihm sein Bruder auch jetzt. Aber nun hat Milo es sich verdient, und es hat ihn den guten Satz gekostet.\n\nWer liest, fühlt sich betrogen, wenn auf der letzten Seite das Glück vorbeikommt: ein verlorener Brief, eine reiche Tante, jemand, der aufwacht. Man nennt das Deus ex Machina, lateinisch für „ein Gott aus einer Maschine“. Pech am Schluss fühlt sich genauso seltsam an. Wenn etwas von außen kommen muss, zeig es uns viel früher, damit es sich anfühlt wie eine Schuld, die beglichen wird.\n\nEs gibt traurige und schöne Geschichten, in denen ein Mensch nichts ändern kann. Selbst dort sehen wir meistens, wie sich jemand entscheidet, damit umzugehen."
  },
  {
   "heading": "Eine Geschichte, fünf Enden",
   "body": "Wenn du nicht weißt, wie deine Geschichte endet, schreib mehrere Enden, jedes zwei oder drei Zeilen lang. Das geht schneller als Grübeln. Hier ist Milo fünfmal.\n\n- **Geschlossen.** Sein Bruder redet eine Woche lang nicht mit ihm. Am achten Tag stellt er seine Schuhe wieder neben Milos.\n- **Offen.** „Ich hab sie verkauft“, sagte Milo. Sein Bruder nahm die Tasche. Dann stellte er sie wieder ab, und Milo konnte nicht erkennen, was das hieß.\n- **Im Kreis.** Um sechs Uhr morgens lehnt Milo sein Rad an das Schaufenster. Jemand hat eine Trommel hineingestellt.\n- **Mit Twist.** „Ich weiß“, sagte sein Bruder. „Ich hab die Besitzerin gebeten, sie ins Fenster zu stellen. Ich wollte sehen, wie lange du brauchst.“\n- **Bittersüß.** An dem Abend spielen sie zusammen, sein Bruder auf einer geliehenen Gitarre. Am Morgen liegt ein Zettel da. Er hat einen früheren Zug genommen.\n\nLies deine eigenen laut vor und achte darauf, was dein Körper macht. Bei einem davon wirst du still, oder es ärgert dich, weil es stimmt.\n\nEs ist nicht immer das glückliche. Es ist auch nicht immer das traurige. Ein trauriges Ende ist nicht ernsthafter, und ein glückliches ist nicht kindisch. Die Frage ist, ob diese Menschen nach allem, was wir sie haben tun sehen, hier landen würden."
  },
  {
   "heading": "Ein Twist muss fair sein",
   "body": "Ein guter Twist überrascht uns eine Sekunde lang und fühlt sich dann an, als wäre er die ganze Zeit da gewesen. Wir wollen zurückblättern und nachsehen.\n\nDer Twist von eben funktioniert nur, wenn wir vorher ein paar merkwürdige Dinge gesehen haben.\n\n- Die Besitzerin hat die Gitarre geputzt und mitten ins Fenster gestellt.\n- Sie hat nie einen Preis genannt, bis er danach fragte.\n- Einmal sagte sie: „Geduld hat er ja, dein Bruder“, und wir haben uns nichts dabei gedacht.\n\nJedes davon sah beim Lesen nach etwas anderem aus. So versteckst du einen Hinweis: Gib ihm noch eine zweite Aufgabe. Wenn ein Hinweis nur ein Hinweis ist, fällt er auf.\n\nUm deinen Twist zu prüfen, erzähl ihn jemandem in dieser Form: *Du denkst, dass …, aber in Wirklichkeit …, und du hättest es wissen können, weil …* Wenn der dritte Teil leer ist, geh zurück und bring zwei oder drei Kleinigkeiten unter. Das nennt man Vorausdeutung.\n\nUnd wenn der Twist der Geschichte etwas wegnimmt, zum Beispiel „es war alles nur ein Traum“, frag dich, was man beim Lesen dafür bekommt. Wir haben dir schließlich unseren Abend geschenkt."
  },
  {
   "heading": "Offene Enden: lass mit Absicht eine Tür offen",
   "body": "Ein offenes Ende ist kein Ende, das fehlt. Wer liest, sollte die Frage kennen und genug wissen, um sie auf mehr als eine Art zu beantworten.\n\nCharles Dickens hat zwei Enden für [*Große Erwartungen*](/s/great-expectations-c617c7) geschrieben. Im ersten begegnen sich Pip und Estella kurz auf einer Straße und trennen sich für immer. Ein Freund fand das zu traurig, also schrieb Dickens ein neues. Jetzt verlassen sie Hand in Hand einen verwilderten Garten, und Pip sagt: „Ich sah keinen Schatten einer weiteren Trennung von ihr.“ Das klingt glücklich. Aber er sagt nur, was er *sah*, und Pip hat sich sein Leben lang in ihr getäuscht. Bis heute wird darüber gestritten.\n\nDie Tür ist offen, und wir wissen genau, in welches Zimmer wir schauen.\n\nWenn deine Leser am Schluss sagen „Ob sie wohl gegangen ist?“, ist das ein offenes Ende. Wenn sie sagen „Ich glaube, da fehlt eine Seite“, ist etwas anderes offen. Bitte jemanden, dir zu erzählen, worum es in der letzten Szene ging, dann hörst du, was von beidem es ist."
  },
  {
   "heading": "Hol etwas vom Anfang zurück",
   "body": "Ein Bild von den ersten Seiten kann am Ende wiederkommen und etwas Neues bedeuten. Beim Lesen entsteht das Gefühl, dass sich ein Kreis schließt, ohne dass jemand es erklärt.\n\nSieh dir dein erstes Kapitel an und mach eine Liste der Dinge darin. Bei Milo:\n\n- ein Fahrrad\n- eine Tüte mit warmem Brot\n- ein leerer Gitarrenständer\n- die Schuhe des Bruders an der Tür\n\nFrag dich jetzt, welches davon nach allem, was passiert ist, anders aussehen würde.\n\n> **Am Anfang:** Milo hatte den leeren Ständer hinter den Vorhang gestellt, wo niemand danach fragen würde.\n>\n> **Am Ende:** Milo holte den Ständer hinter dem Vorhang hervor und stellte ihn zurück in die Ecke. Er war immer noch leer. Dort sah er besser aus.\n\nNiemand hat gesagt, dass Milo sich nicht mehr versteckt. Wir haben es gesehen.\n\nAm besten klappt das mit einem einzigen Ding. Wenn auch noch das Fahrrad, das Brot und die Schuhe zurückkommen, sieht man irgendwann, wie da jemand Möbel rückt. Und wenn in deinem Anfang nichts Brauchbares steckt, darfst du zurückgehen und etwas hineinlegen. Niemand wird wissen, in welcher Reihenfolge du es gemacht hast."
  },
  {
   "heading": "Erkenne, wann Schluss ist",
   "body": "Nach dem schwersten Moment brauchen die meisten Geschichten ein bisschen Zeit, um zu landen. Jemand kocht Tee. Wir sehen, wie der neue Alltag aussieht. Man nennt das die fallende Handlung und ihr letztes Stück die Auflösung. Sie ist oft kürzer, als wir erwarten.\n\nViele erste Entwürfe laufen am Ende vorbei und gehen einfach weiter. Hier ist eine letzte Seite.\n\n> Milo stellte den Ständer zurück in die Ecke. Er war immer noch leer. Dort sah er besser aus.\n>\n> Er hatte gelernt, dass Ehrlichkeit das Wichtigste ist. Von diesem Tag an belog er seinen Bruder nie wieder, und sie standen sich näher als je zuvor.\n\nDeck den zweiten Absatz mit der Hand zu. Die Geschichte ist vorbei, und sie ist besser. Der erste Absatz vertraut uns. Der zweite nimmt uns am Arm und erklärt uns das Bild.\n\nProbier es mit deinem eigenen: Nimm den letzten Absatz weg, dann den davor, und hör auf, wenn es anfängt wehzutun. Genau den setzt du wieder ein.\n\nLange Geschichten dürfen sich mit dem Abschied mehr Zeit lassen, vor allem, wenn die Leser vierzig Kapitel lang mit deinen Figuren gelebt haben. Dann wollen wir wirklich wissen, wer den Hund bekommen hat. Ein kurzes letztes Kapitel, das später spielt, manchmal Jahre später, heißt Epilog."
  },
  {
   "heading": "So schreibst du den letzten Satz",
   "body": "Ein letzter Satz hat nur eine Aufgabe: die Stelle zu sein, an der wir anhalten. Weise muss er nicht sein. So kann er zum Beispiel klingen.\n\n- **Jemand spricht.** Dorothy endet mit: „Ich bin so froh, wieder zu Hause zu sein!“\n- **Etwas Kleines passiert.** Er stellte seine Schuhe neben Milos.\n- **Wir schauen weg.** *Frankenstein* schließt mit dem Geschöpf, das vom Meer davongetragen wird, „verloren in Dunkelheit und Ferne“.\n- **Wir schauen nach vorn.** Draußen waren schon die ersten Räder mit Brot unterwegs.\n\nLies deine letzten drei Zeilen laut vor. Wo senkt sich deine Stimme von selbst? Das ist oft der wahre letzte Satz, und was danach kommt, kann weg.\n\nWenn du deine Geschichte Kapitel für Kapitel veröffentlichst, sag den Lesern, dass dies das letzte ist. Sie werden es anders lesen, und am Ende werden sie dir etwas sagen wollen.\n\nLass es dann eine Woche in Ruhe, bevor du etwas änderst. An dem Tag, an dem du fertig wirst, sieht jedes Ende entweder perfekt oder schrecklich aus."
  },
  {
   "heading": "Eine mögliche Lösung der Übung",
   "body": "In der Übung unten beendest du eine Geschichte auf zwei Arten. Schreib zuerst deine eigenen, wenn du kannst. In dieser hier hat das Fundbüro bei Ivo angerufen, wegen eines Kindermantels mit seinem Namen darin, und er ist sicher, dass er noch nie etwas verloren hat.\n\n**Er bekommt, was er will.**\n\n> „Sehen Sie?“, sagte Ivo. „Der ist für ein Kind. Das kann nicht meiner sein.“ Der Mann am Schalter strich seinen Namen durch. Ivo hatte recht, und er ging ohne Mantel nach Hause, durch den Regen.\n\n**Er bekommt es nicht.**\n\n> Ivo griff in die Manteltasche. Darin waren ein Straßenbahnticket und eine Muschel. Er blieb eine Weile so stehen. „Entschuldigung, dass ich so spät komme“, sagte er.\n\n**Welche Frage beantworten sie?** Am Anfang glaubt er, dass er noch nie etwas verloren hat. Im ersten Ende glaubt er es weiter, und wir wissen es besser. Im zweiten erinnert er sich.\n\n**Welches ist wahrer?** Beide könnten es sein. Das erste ist kälter und ein bisschen komisch. Das zweite ändert alles, was wir über seine sorgfältigen Listen dachten. Wenn die Geschichte bisher sanft mit ihm war, fühlt sich das zweite richtig an. Wenn sie über ihn gelacht hat, das erste.\n\nDas Straßenbahnticket und die Muschel müssen jetzt irgendwo früher auftauchen. Das ist die Arbeit für Montag."
  }
 ],
 "example": {
  "title": "Anne auf Green Gables",
  "author": "L. M. Montgomery",
  "text": "Lies das letzte Kapitel, „The Bend in the Road“ (Die Biegung im Weg). Anne verliert etwas, für das sie gearbeitet hat, und sie entscheidet sich selbst dafür. Sieh dir die letzte Seite an: das Fenster, den Wind in den Kirschbäumen, das Licht im Haus der Freundin. Du hast das alles schon einmal gesehen. Achte darauf, wie wenig erklärt wird und was du trotzdem fühlst.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Zwei Enden",
  "text": "Nimm eine eigene Geschichte, fertig oder nicht. Schreib die Frage auf, die sie am Anfang stellt.\n\nSchreib dann zwei Enden, jedes drei oder vier Zeilen lang. Im einen bekommt deine Hauptfigur, was sie will. Im anderen nicht. Lass sie in beiden etwas tun, und sei es nur ein Satz oder ein Schritt.\n\nLies sie laut vor. Behalte das, das sich wahrer anfühlt, auch wenn das andere vielleicht schöner ist. Speichere auch das andere. Du kannst beide als Entwürfe auf {{productName}} behalten, bis du sicher bist.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Eine Geschichte beenden: fünf Arten von Enden mit Beispielen",
  "description": "So beendest du eine Geschichte: fünf Arten von Enden mit je einem Klassiker, wie ein Twist fair bleibt und woran du merkst, dass Schluss ist.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Finir une histoire
select pg_temp.publish_guide_translation('endings-that-land', 'fr', $json${
 "title": "Finir une histoire",
 "summary": "Cinq sortes de fins, une histoire terminée de cinq façons et où placer la dernière phrase.",
 "subtitle": "Cinq sortes de fins, chacune avec un classique, la même histoire terminée cinq fois, et comment savoir quand s’arrêter.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "Pour finir une histoire, reviens à la question qu’elle a posée au début et réponds-y, par quelque chose que fait ton personnage principal. Puis arrête-toi plus tôt que tu ne le crois. La réponse peut être oui, non ou « pas comme tu l’espérais ».\n\nLes fins semblent difficiles parce que tout ce que tu as écrit avant se tient derrière elles et attend. Il est utile de savoir que la fin est en général déjà dans l’histoire. Tu la cherches plus que tu ne l’inventes.\n\nPour montrer comment marchent les fins, ce guide dévoile celle de sept vieux livres. Si tu es au milieu de l’un d’eux, saute ce paragraphe et reviens plus tard.",
 "steps": [
  {
   "heading": "Cinq sortes de fins, chacune avec un classique",
   "body": "- **Fermée : la question a sa réponse.** Dans [*Un chant de Noël*](/s/a-christmas-carol-classic), on se demande si Scrooge peut changer. Il change, et on le voit faire, avec une dinde.\n- **Ouverte : c’est à nous de répondre.** Dans [*La Machine à explorer le temps*](/s/the-time-machine-weil3p), le voyageur repart encore une fois. Son ami attend trois ans, et « il n’est jamais revenu ». Il nous reste deux fleurs séchées venues de l’avenir.\n- **En boucle : retour au point de départ.** [*Le Magicien d’Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) se termine dans la même ferme grise. La ferme n’a pas changé. Dorothy court vers elle.\n- **À retournement : on avait mal compris.** Dans « The Gift of the Magi », tiré de [*The Four Million*](/s/the-four-million-0nuze4) d’O. Henry, une jeune femme vend ses cheveux pour offrir à son mari une chaîne de montre. Lui a vendu la montre pour lui acheter des peignes.\n- **Douce-amère : on gagne une chose et on en perd une autre.** À la fin d’[*Anne… la maison aux pignons verts*](/s/anne-of-green-gables-agiggc), Anne renonce à sa place à l’université pour rester avec Marilla, qui perd la vue. Elle est en paix, et on est heureux pour elle, la gorge serrée.\n\nBeaucoup de fins en sont deux à la fois. Les noms ne servent que s’ils te donnent une idée pour la tienne."
  },
  {
   "heading": "Trouve la question que ton histoire a posée",
   "body": "Reviens à ton premier chapitre et cherche le moment où l’on commence à se demander quelque chose. Note-le sous la forme d’une seule question. Note ensuite les plus petites, venues plus tard.\n\nVoici Milo, 16 ans. Il a vendu en secret la guitare de son frère, et il essaie de la racheter avant que son frère rentre.\n\n- **La grande question :** va-t-il dire la vérité ?\n- **Les plus petites :** va-t-il récupérer la guitare ? Qu’a fait son ami de l’argent ? Et d’abord, pourquoi l’a-t-il vendue ?\n\nIci, tu vas peut-être avoir une surprise. La question qui semblait être la grande, *va-t-il récupérer la guitare ?*, était en fait une des petites. Si on finissait sur Milo, la guitare dans les mains, les lecteurs diraient : oui, et alors ?\n\nLa grande question doit avoir une réponse, même dans une fin ouverte, où la réponse est que personne ne peut savoir. Les plus petites peuvent recevoir la leur en chemin, certaines longtemps avant la fin.\n\nSi tu écris sur {{productName}}, tu peux garder chacune d’elles au fil de l’écriture. Le Story Atlas, le plan privé de ton histoire, a une page appelée « Questions et idées ». Ajoute-les comme Question, coche chacune quand un chapitre y a répondu, et avant le dernier chapitre regarde ce qui est encore « En suspens ». Certaines ont besoin d’une réponse. D’autres, tu peux avoir envie de les laisser ouvertes. L’important est de savoir lesquelles."
  },
  {
   "heading": "Laisse ton personnage principal provoquer la fin",
   "body": "Voici la fin de Milo dans un premier brouillon.\n\n> La porte s’est ouverte. « Je sais, pour la guitare, a dit son frère. La patronne me l’a dit. C’est bon, je ne suis pas fâché. Je ne l’ai jamais beaucoup aimée. »\n>\n> Milo était si soulagé qu’il a pleuré.\n\nTout est réglé, et Milo n’a rien fait. Il a eu peur d’une seule phrase pendant toute l’histoire, et quelqu’un d’autre l’a dite à sa place.\n\nAlors rends-lui la phrase.\n\n> La porte s’est ouverte. Son frère a posé son sac et a regardé le support vide dans le coin.\n>\n> « Elle est en réparation », s’était entraîné à dire Milo. C’était une bonne phrase. Elle tiendrait au moins jusqu’à dimanche.\n>\n> — Je l’ai vendue, a-t-il dit.\n\nLe résultat peut être le même. Son frère peut encore lui pardonner. Mais maintenant Milo l’a mérité, et ça lui a coûté la bonne phrase.\n\nOn se sent floué quand la chance débarque à la dernière page : une lettre perdue, une tante riche, quelqu’un qui se réveille. On appelle ça un deus ex machina, « un dieu sorti d’une machine » en latin. La malchance de dernière minute paraît tout aussi bizarre. S’il faut que quelque chose vienne de l’extérieur, montre-le-nous bien plus tôt, pour qu’on ait l’impression d’une dette qu’on règle.\n\nIl existe des histoires tristes et belles où une personne ne peut rien changer. Même là, on la voit en général choisir comment y faire face."
  },
  {
   "heading": "Une histoire, cinq fins",
   "body": "Si tu ne sais pas comment ton histoire finit, écris plusieurs fins, de deux ou trois lignes chacune. Ça va plus vite que d’y réfléchir. Voici Milo cinq fois.\n\n- **Fermée.** Son frère ne lui parle pas pendant une semaine. Le huitième jour, il remet ses chaussures à côté de celles de Milo.\n- **Ouverte.** — Je l’ai vendue, a dit Milo. Son frère a repris son sac. Puis il l’a reposé, et Milo n’a pas su ce que ça voulait dire.\n- **En boucle.** À six heures du matin, Milo appuie son vélo contre la vitrine du magasin. Quelqu’un y a mis un tambour.\n- **À retournement.** — Je sais, a dit son frère. C’est moi qui ai demandé à la patronne de la mettre en vitrine. Je voulais voir combien de temps tu mettrais.\n- **Douce-amère.** Ils jouent ensemble ce soir-là, son frère sur une guitare empruntée. Le matin, il y a un mot. Il a pris le train d’avant.\n\nLis les tiennes à voix haute et observe ce que fait ton corps. L’une d’elles va te laisser sans voix, ou t’agacer parce qu’elle est juste.\n\nCe n’est pas toujours la fin heureuse. Ce n’est pas toujours la triste non plus. Une fin triste n’est pas plus sérieuse, et une fin heureuse n’est pas puérile. La question est de savoir si ces gens, après tout ce qu’on les a vus faire, en arriveraient là."
  },
  {
   "heading": "Un retournement doit être loyal",
   "body": "Un bon retournement nous surprend une seconde, puis on a l’impression qu’il était là depuis le début. On a envie de revenir en arrière pour vérifier.\n\nCelui d’au-dessus ne marche que si on a déjà vu quelques détails étranges.\n\n- La patronne a nettoyé la guitare et l’a mise au milieu de la vitrine.\n- Elle n’a jamais donné de prix avant qu’il le demande.\n- Elle a dit un jour : « Il est patient, ton frère », et on n’y a pas fait attention.\n\nÀ la lecture, chacun de ces détails ressemblait à autre chose. C’est comme ça qu’on cache un indice : on lui donne un second rôle. Si un indice n’est qu’un indice, on le remarque.\n\nPour tester ton retournement, raconte-le à un ami sous cette forme : *Tu crois que…, mais en fait…, et tu aurais pu le savoir, parce que…* Si la troisième partie est vide, reviens en arrière et sème deux ou trois petites choses. On appelle ça préparer le terrain, ou une préfiguration.\n\nEt si le retournement enlève quelque chose à l’histoire, par exemple « tout ça n’était qu’un rêve », demande-toi ce que le lecteur reçoit en échange. Il t’a donné sa soirée."
  },
  {
   "heading": "Fins ouvertes : laisse une porte ouverte, exprès",
   "body": "Une fin ouverte n’est pas une fin qui manque. Le lecteur doit savoir quelle est la question, et en avoir assez pour y répondre de plus d’une façon.\n\nCharles Dickens a écrit deux fins pour [*Les Grandes Espérances*](/s/great-expectations-c617c7). Dans la première, Pip et Estella se croisent un instant dans une rue et se quittent pour toujours. Un ami a trouvé ça trop triste, alors Dickens en a écrit une autre. Ils quittent maintenant un jardin en ruine main dans la main, et Pip dit : « Je ne vis l’ombre d’aucune nouvelle séparation d’avec elle. » Ça a l’air heureux. Mais il dit seulement ce qu’il *a vu*, et Pip s’est trompé sur elle toute sa vie. On en discute encore.\n\nLa porte est ouverte, et on sait exactement dans quelle pièce on regarde.\n\nSi tes lecteurs finissent en disant « Je me demande si elle est partie », c’est une fin ouverte. S’ils disent « Je crois qu’il manque une page », c’est autre chose qui est resté ouvert. Demande à l’un d’eux de quoi parlait la dernière scène, et tu entendras de quel cas il s’agit."
  },
  {
   "heading": "Fais revenir quelque chose du début",
   "body": "Une image des premières pages peut revenir à la fin et prendre un sens nouveau. On a l’impression qu’une boucle se ferme, sans que personne l’explique.\n\nRegarde ton premier chapitre et fais la liste des choses qui s’y trouvent. Pour Milo :\n\n- un vélo\n- un sac de pain chaud\n- un support de guitare vide\n- les chaussures d’un frère près de la porte\n\nDemande-toi maintenant laquelle aurait l’air différente après ce qui s’est passé.\n\n> **Au début :** Milo avait mis le support vide derrière le rideau, là où personne ne poserait de questions.\n>\n> **À la fin :** Milo a sorti le support de derrière le rideau et l’a remis dans le coin. Il était toujours vide. Il était mieux là.\n\nPersonne n’a dit que Milo avait cessé de se cacher. On l’a vu.\n\nÇa marche mieux avec une seule chose. Si le vélo, le pain et les chaussures reviennent aussi, on commence à voir l’auteur déplacer les meubles. Et si rien dans ton début ne peut servir, tu as le droit d’y retourner et d’y mettre quelque chose. Personne ne saura dans quel ordre tu l’as fait."
  },
  {
   "heading": "Savoir quand s’arrêter",
   "body": "Après le moment le plus dur, la plupart des histoires ont besoin d’un peu de temps pour se poser. Quelqu’un fait du thé. On voit à quoi ressemble la nouvelle vie de tous les jours. On appelle ça l’action descendante, et son dernier morceau, le dénouement. C’est souvent plus court qu’on ne l’imagine.\n\nBeaucoup de premiers brouillons dépassent la fin et continuent à marcher. Voici une dernière page.\n\n> Milo a remis le support dans le coin. Il était toujours vide. Il était mieux là.\n>\n> Il avait appris que l’honnêteté était la chose la plus importante. À partir de ce jour, il n’a plus jamais menti à son frère, et ils ont été plus proches que jamais.\n\nCache le second paragraphe avec ta main. L’histoire est finie, et elle est meilleure. Le premier paragraphe nous fait confiance. Le second nous prend par le bras et nous explique le tableau.\n\nEssaie avec la tienne : enlève le dernier paragraphe, puis celui d’avant, et arrête-toi quand ça commence à faire mal. Celui-là, remets-le.\n\nLes longues histoires peuvent prendre plus de temps pour dire au revoir, surtout si les lecteurs ont vécu quarante chapitres avec tes personnages. Là, on veut vraiment savoir qui a gardé le chien. Un court dernier chapitre qui se passe plus tard, parfois des années après, s’appelle un épilogue."
  },
  {
   "heading": "Comment écrire la dernière phrase",
   "body": "Une dernière phrase n’a qu’un travail : être l’endroit où l’on s’arrête. Elle n’a pas besoin d’être profonde. Voici quelques façons dont elle peut sonner.\n\n- **Quelqu’un parle.** Dorothy finit par : « Je suis si contente d’être de retour à la maison ! »\n- **Il se passe une petite chose.** Il a mis ses chaussures à côté de celles de Milo.\n- **On détourne les yeux.** *Frankenstein* se ferme sur la créature emportée par la mer, « perdue dans les ténèbres et le lointain ».\n- **On regarde devant.** Dehors, les premiers vélos de livraison étaient déjà en route.\n\nLis tes trois dernières lignes à voix haute. Où ta voix descend-elle toute seule ? C’est souvent la vraie dernière phrase, et ce qui vient après peut partir.\n\nSi tu publies ton histoire chapitre par chapitre, dis aux lecteurs que celui-ci est le dernier. Ils le liront autrement, et ils auront envie de te dire quelque chose à la fin.\n\nPuis n’y touche plus pendant une semaine avant de changer quoi que ce soit. Le jour où tu termines, toute fin a l’air soit parfaite, soit affreuse."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous te demande de finir une histoire de deux façons. Écris d’abord les tiennes, si tu peux. Dans celle-ci, le bureau des objets trouvés a appelé Ivo pour un manteau d’enfant avec son nom dedans, et il est sûr de n’avoir jamais rien perdu.\n\n**Il obtient ce qu’il veut.**\n\n> — Vous voyez ? a dit Ivo. C’est à un enfant. Ça ne peut pas être à moi. L’employé a rayé son nom. Ivo avait raison, et il est rentré chez lui sans manteau, sous la pluie.\n\n**Il ne l’obtient pas.**\n\n> Ivo a mis la main dans la poche du manteau. Il y avait un ticket de tram et un coquillage. Il est resté là un moment. — Pardon, je suis en retard, a-t-il dit.\n\n**À quelle question répondent-elles ?** Au début, il croit qu’il n’a jamais rien perdu. Dans la première fin, il continue à le croire, et nous savons que c’est faux. Dans la seconde, il se souvient.\n\n**Laquelle est la plus vraie ?** Les deux pourraient l’être. La première est plus froide et un peu drôle. La seconde change tout ce qu’on pensait de ses listes si soignées. Si l’histoire a été douce avec lui jusqu’ici, la seconde semblera juste. Si elle s’est moquée de lui, ce sera la première.\n\nLe ticket de tram et le coquillage doivent maintenant apparaître quelque part plus tôt. C’est le travail de lundi."
  }
 ],
 "example": {
  "title": "Anne… la maison aux pignons verts",
  "author": "L. M. Montgomery",
  "text": "Lis le dernier chapitre, « The Bend in the Road » (Le tournant de la route). Anne perd une chose pour laquelle elle a travaillé, et c’est elle qui le choisit. Regarde la dernière page : la fenêtre, le vent dans les cerisiers, la lumière chez son amie. Tu as déjà vu chacune de ces choses. Remarque combien peu est expliqué, et ce que tu ressens quand même.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Deux fins",
  "text": "Prends une de tes histoires, finie ou non. Note la question qu’elle pose au début.\n\nÉcris ensuite deux fins, de trois ou quatre lignes chacune. Dans l’une, ton personnage principal obtient ce qu’il veut. Dans l’autre, non. Dans les deux, laisse-le faire quelque chose, même si ce n’est qu’une phrase ou un pas.\n\nLis-les à voix haute. Garde celle qui sonne le plus vrai, qui n’est peut-être pas la plus agréable. Enregistre l’autre aussi. Tu peux garder les deux en brouillon sur {{productName}} jusqu’à ce que ton choix soit fait.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Finir une histoire : cinq sortes de fins, avec exemples",
  "description": "Comment finir une histoire : cinq sortes de fins avec un classique pour chacune, un retournement loyal et comment savoir quand s’arrêter.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo terminar una historia
select pg_temp.publish_guide_translation('endings-that-land', 'es', $json${
 "title": "Cómo terminar una historia",
 "summary": "Cinco tipos de final, una historia terminada de cinco maneras y dónde va la última frase.",
 "subtitle": "Cinco tipos de final, cada uno con un clásico, la misma historia terminada cinco veces y cómo saber cuándo parar.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "Para terminar una historia, vuelve a la pregunta que hizo al principio y respóndela con algo que haga tu personaje principal. Después termina antes de lo que crees. La respuesta puede ser sí, no o “no como esperabas”.\n\nLos finales parecen difíciles porque todo lo que escribiste antes está detrás de ellos, esperando. Ayuda saber que el final suele estar ya dentro de la historia. Más que inventarlo, lo buscas.\n\nPara enseñar cómo funcionan los finales, esta guía cuenta cómo acaban siete libros antiguos. Si estás a medias con uno de ellos, sáltate ese párrafo y vuelve más tarde.",
 "steps": [
  {
   "heading": "Cinco tipos de final, cada uno con un clásico",
   "body": "- **Cerrado: la pregunta tiene respuesta.** En [*Cuento de Navidad*](/s/a-christmas-carol-classic) nos preguntamos si Scrooge puede cambiar. Cambia, y lo vemos hacerlo, con un pavo.\n- **Abierto: tenemos que responder nosotros.** En [*La máquina del tiempo*](/s/the-time-machine-weil3p), el viajero parte una vez más. Su amigo lo espera tres años, y “no ha vuelto nunca”. Nos quedamos con dos flores secas del futuro.\n- **Circular: de vuelta donde empezamos.** [*El mago de Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) termina en la misma granja gris. La granja no ha cambiado. Dorothy corre hacia ella.\n- **Con giro: lo habíamos entendido mal.** En “The Gift of the Magi”, de [*The Four Million*](/s/the-four-million-0nuze4), de O. Henry, una joven vende su pelo para comprarle a su marido una cadena para el reloj. Él ha vendido el reloj para comprarle a ella peinetas para el pelo.\n- **Agridulce: algo se gana y algo se pierde.** Al final de [*Ana de las Tejas Verdes*](/s/anne-of-green-gables-agiggc), Ana renuncia a su plaza en la universidad para quedarse con Marilla, que está perdiendo la vista. Está en paz, y nos alegramos por ella con un nudo en la garganta.\n\nMuchos finales son dos de estos a la vez. Los nombres solo sirven si te dan una idea para el tuyo."
  },
  {
   "heading": "Encuentra la pregunta que hizo tu historia",
   "body": "Vuelve a tu primer capítulo y busca el momento en que quien lee empieza a preguntarse algo. Anótalo como una sola pregunta. Después anota las más pequeñas, que llegaron más tarde.\n\nAquí está Milo, de 16 años. Vendió en secreto la guitarra de su hermano e intenta volver a comprarla antes de que su hermano llegue a casa.\n\n- **La gran pregunta:** ¿dirá la verdad?\n- **Las más pequeñas:** ¿conseguirá la guitarra? ¿Qué hizo su amigo con el dinero? ¿Por qué la vendió, para empezar?\n\nAquí puede que te lleves una sorpresa. La pregunta que parecía la grande, *¿conseguirá la guitarra?*, resultó ser una de las pequeñas. Si termináramos con Milo con la guitarra en las manos, los lectores dirían: sí, ¿y?\n\nLa gran pregunta tiene que tener respuesta, incluso en un final abierto, donde la respuesta es que nadie puede saberlo. Las más pequeñas se pueden responder por el camino, algunas mucho antes del final.\n\nSi escribes en {{productName}}, puedes guardar cada una mientras escribes. Story Atlas, el plan privado de tu historia, tiene una página llamada “Preguntas e ideas”. Agrégalas como Pregunta, marca cada una cuando un capítulo la haya respondido y, antes del último capítulo, mira qué queda en “Abiertas”. Algunas necesitan una respuesta. Otras quizá quieras dejarlas abiertas. Conviene saber cuáles."
  },
  {
   "heading": "Deja que tu personaje principal provoque el final",
   "body": "Este es el final de Milo en un primer borrador.\n\n> Se abrió la puerta. “Sé lo de la guitarra”, dijo su hermano. “Me lo contó la dueña. No pasa nada, no estoy enfadado. Nunca me gustó mucho”.\n>\n> Milo sintió tanto alivio que se echó a llorar.\n\nTodo está resuelto, y Milo no ha hecho nada. Ha tenido miedo de una sola frase durante toda la historia, y otra persona la dijo por él.\n\nAsí que devuélvele la frase.\n\n> Se abrió la puerta. Su hermano dejó la bolsa en el suelo y miró el soporte vacío del rincón.\n>\n> “La están arreglando”, había ensayado Milo. Era una buena frase. Aguantaría por lo menos hasta el domingo.\n>\n> —La vendí —dijo.\n\nEl resultado podría ser el mismo. Quizá su hermano lo perdone igual. Pero ahora es algo que Milo se ha ganado, y le costó la frase buena.\n\nQuien lee se siente estafado cuando la suerte llega en la última página: una carta perdida, una tía rica, alguien que se despierta. A eso se le llama deus ex machina, en latín “un dios salido de una máquina”. La mala suerte al final resulta igual de rara. Si hace falta que algo venga de fuera, enséñanoslo mucho antes, para que parezca una deuda que se paga.\n\nHay historias tristes y hermosas en las que una persona no puede cambiar nada. Incluso ahí, solemos verla elegir cómo afrontarlo."
  },
  {
   "heading": "Una historia, cinco finales",
   "body": "Si no sabes cómo termina tu historia, escribe varios finales, de dos o tres líneas cada uno. Se tarda menos que en darle vueltas. Aquí está Milo cinco veces.\n\n- **Cerrado.** Su hermano no le habla en una semana. Al octavo día vuelve a poner sus zapatos al lado de los de Milo.\n- **Abierto.** —La vendí —dijo Milo. Su hermano levantó la bolsa. Luego la volvió a dejar en el suelo, y Milo no supo qué quería decir eso.\n- **Circular.** A las seis de la mañana Milo apoya la bicicleta en el escaparate de la tienda. Dentro, alguien ha puesto un tambor.\n- **Con giro.** —Ya lo sé —dijo su hermano—. Fui yo quien le pidió a la dueña que la pusiera en el escaparate. Quería ver cuánto tardabas.\n- **Agridulce.** Esa noche tocan juntos, su hermano con una guitarra prestada. Por la mañana hay una nota. Se ha ido en un tren más temprano.\n\nLee los tuyos en voz alta y fíjate en lo que hace tu cuerpo. Uno de ellos te dejará en silencio, o te dará rabia porque es el bueno.\n\nNo siempre es el feliz. Tampoco es siempre el triste. Un final triste no es más serio, y uno feliz no es infantil. La cuestión es si estas personas, después de todo lo que les hemos visto hacer, acabarían aquí."
  },
  {
   "heading": "Un giro final tiene que ser justo",
   "body": "Un buen giro nos sorprende un segundo y luego parece que hubiera estado ahí todo el tiempo. Dan ganas de volver atrás y mirar.\n\nEl giro de arriba solo funciona si ya hemos visto algunas cosas raras.\n\n- La dueña limpió la guitarra y la puso en el centro del escaparate.\n- No dijo ningún precio hasta que él preguntó.\n- Una vez dijo: “Qué paciencia tiene tu hermano”, y no le dimos importancia.\n\nAl leerlas, cada una parecía otra cosa. Así se esconde una pista: dale otro trabajo. Si una pista es solo una pista, la gente la nota.\n\nPara poner a prueba tu giro, cuéntaselo a alguien de esta forma: *Tú crees que..., pero en realidad..., y podías haberlo sabido porque...* Si la tercera parte está vacía, vuelve atrás y siembra dos o tres cosas pequeñas. A eso se le llama anticipación o prefiguración.\n\nY si el giro le quita algo a la historia, por ejemplo “todo fue un sueño”, pregúntate qué recibe a cambio quien lee. Te ha regalado su tarde."
  },
  {
   "heading": "Finales abiertos: deja una puerta abierta, a propósito",
   "body": "Un final abierto no es un final que falta. Quien lee debe saber cuál es la pregunta y tener lo suficiente para responderla de más de una manera.\n\nCharles Dickens escribió dos finales para [*Grandes esperanzas*](/s/great-expectations-c617c7). En el primero, Pip y Estella se encuentran un momento en una calle y se separan para siempre. A un amigo le pareció demasiado triste, así que Dickens escribió otro. Ahora salen de un jardín en ruinas de la mano, y Pip dice: “No vi sombra alguna de otra separación de ella”. Suena feliz. Pero solo dice lo que *vio*, y Pip se ha equivocado con ella toda la vida. Todavía hoy se discute.\n\nLa puerta está abierta, y sabemos exactamente a qué habitación nos asomamos.\n\nSi tus lectores terminan y dicen “¿Se habrá ido?”, eso es un final abierto. Si dicen “Creo que falta una página”, lo que quedó abierto es otra cosa. Pide a uno de ellos que te cuente de qué trataba la última escena y oirás cuál de los dos es."
  },
  {
   "heading": "Trae de vuelta algo del principio",
   "body": "Una imagen de las primeras páginas puede volver al final y significar algo nuevo. Quien lee siente que se cierra un círculo, sin que nadie se lo explique.\n\nMira tu primer capítulo y haz una lista de las cosas que hay en él. En el de Milo:\n\n- una bicicleta\n- una bolsa de pan caliente\n- un soporte de guitarra vacío\n- los zapatos de un hermano junto a la puerta\n\nAhora pregúntate cuál de ellas se vería distinta después de lo que ha pasado.\n\n> **Al principio:** Milo había puesto el soporte vacío detrás de la cortina, donde nadie preguntaría por él.\n>\n> **Al final:** Milo sacó el soporte de detrás de la cortina y lo volvió a poner en el rincón. Seguía vacío. Ahí quedaba mejor.\n\nNadie ha dicho que Milo haya dejado de esconderse. Lo vimos.\n\nFunciona mejor con una sola cosa. Si también vuelven la bicicleta, el pan y los zapatos, se empieza a ver a quien escribe colocando los muebles. Y si nada de tu principio te sirve, puedes volver y poner algo ahí. Nadie sabrá en qué orden lo hiciste."
  },
  {
   "heading": "Saber cuándo parar",
   "body": "Después del momento más difícil, la mayoría de las historias necesitan un poco de tiempo para posarse. Alguien hace té. Vemos cómo es la nueva vida de todos los días. A eso se le llama acción descendente, y a su último trozo, desenlace. Suele ser más corto de lo que imaginamos.\n\nMuchos primeros borradores pasan de largo el final y siguen andando. Aquí va una última página.\n\n> Milo volvió a poner el soporte en el rincón. Seguía vacío. Ahí quedaba mejor.\n>\n> Había aprendido que la sinceridad era lo más importante. Desde aquel día no volvió a mentirle a su hermano, y se llevaron mejor que nunca.\n\nTapa el segundo párrafo con la mano. La historia ha terminado, y es mejor. El primer párrafo confía en nosotros. El segundo nos agarra del brazo y nos explica el cuadro.\n\nPruébalo con el tuyo: quita el último párrafo, luego el anterior, y detente cuando empiece a doler. Ese, vuelve a ponerlo.\n\nLas historias largas pueden tardar más en despedirse, sobre todo si los lectores han vivido cuarenta capítulos con tus personajes. Entonces sí queremos saber quién se quedó con el perro. Un último capítulo corto que pasa más tarde, a veces años después, se llama epílogo."
  },
  {
   "heading": "Cómo escribir la última frase",
   "body": "La última frase tiene un solo trabajo: ser el sitio donde nos detenemos. No hace falta que sea sabia. Estas son algunas formas en que puede sonar.\n\n- **Alguien habla.** Dorothy termina con: “¡Qué contenta estoy de volver a estar en casa!”.\n- **Pasa algo pequeño.** Puso sus zapatos al lado de los de Milo.\n- **Apartamos la mirada.** *Frankenstein* se cierra con la criatura que el mar se lleva, “perdida en la oscuridad y la distancia”.\n- **Miramos adelante.** Fuera, las primeras bicicletas de reparto ya estaban en camino.\n\nLee tus tres últimas líneas en voz alta. ¿Dónde baja la voz por sí sola? Esa suele ser la verdadera última frase, y lo que viene después se puede ir.\n\nSi publicas tu historia capítulo a capítulo, di a los lectores que este es el último. Lo leerán de otra manera, y al final querrán decirte algo.\n\nDespués déjalo en paz una semana antes de cambiarlo. El día en que terminas, cualquier final parece perfecto u horrible."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo te pide que termines una historia de dos maneras. Escribe primero las tuyas, si puedes. En esta, a Ivo lo han llamado de la oficina de objetos perdidos por un abrigo de niño con su nombre dentro, y él está seguro de que nunca ha perdido nada.\n\n**Consigue lo que quiere.**\n\n> —¿Lo ve? —dijo Ivo—. Es de niño. No puede ser mío. El empleado tachó su nombre. Ivo tenía razón, y volvió a casa sin abrigo, bajo la lluvia.\n\n**No lo consigue.**\n\n> Ivo metió la mano en el bolsillo del abrigo. Había un billete de tranvía y una concha. Se quedó allí un rato. —Perdón por llegar tarde —dijo.\n\n**¿A qué pregunta responden?** Al principio cree que nunca ha perdido nada. En el primer final lo sigue creyendo, y nosotros sabemos que no es así. En el segundo se acuerda.\n\n**¿Cuál es más verdadero?** Podrían serlo los dos. El primero es más frío y tiene algo de gracia. El segundo cambia todo lo que pensábamos de sus listas tan cuidadosas. Si la historia ha sido amable con él hasta ahora, el segundo parecerá el bueno. Si se ha reído de él, lo parecerá el primero.\n\nEl billete de tranvía y la concha tienen que aparecer ahora en algún punto anterior. Ese es el trabajo del lunes."
  }
 ],
 "example": {
  "title": "Ana de las Tejas Verdes",
  "author": "L. M. Montgomery",
  "text": "Lee el último capítulo, “The Bend in the Road” (El recodo del camino). Ana pierde algo por lo que ha trabajado, y lo elige ella. Mira la última página: la ventana, el viento en los cerezos, la luz en casa de su amiga. Todo eso ya lo habías visto. Fíjate en lo poco que se explica, y en lo que sientes de todos modos.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Dos finales",
  "text": "Toma una historia tuya, terminada o no. Anota la pregunta que hace al principio.\n\nDespués escribe dos finales, de tres o cuatro líneas cada uno. En uno, tu personaje principal consigue lo que quiere. En el otro, no. En los dos, deja que haga algo, aunque sea solo una frase o un paso.\n\nLéelos en voz alta. Quédate con el que suene más verdadero, que quizá no sea el más agradable. Guarda también el otro. Puedes tener los dos como borradores en {{productName}} hasta que te decidas.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cómo terminar una historia: cinco tipos de final, con ejemplos",
  "description": "Cómo terminar una historia: cinco tipos de final con un clásico para cada uno, cómo escribir un giro justo y cómo saber cuándo parar.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come finire una storia
select pg_temp.publish_guide_translation('endings-that-land', 'it', $json${
 "title": "Come finire una storia",
 "summary": "Cinque tipi di finale, una storia finita in cinque modi e dove mettere l’ultima frase.",
 "subtitle": "Cinque tipi di finale, ognuno con un classico, la stessa storia finita cinque volte e come capire quando fermarsi.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "Per finire una storia, torna alla domanda che ha fatto all’inizio e rispondi, con qualcosa che fa il tuo personaggio principale. Poi fermati prima di quanto pensi. La risposta può essere sì, no o “non come speravi”.\n\nI finali sembrano difficili perché tutto quello che hai scritto prima sta lì dietro e aspetta. Aiuta sapere che di solito il finale è già nella storia. Lo cerchi, più che inventarlo.\n\nPer mostrare come funzionano i finali, questa guida svela la fine di sette vecchi libri. Se sei a metà di uno di questi, salta quel paragrafo e torna più tardi.",
 "steps": [
  {
   "heading": "Cinque tipi di finale, ognuno con un classico",
   "body": "- **Chiuso: la domanda ha una risposta.** In [*Canto di Natale*](/s/a-christmas-carol-classic) ci chiediamo se Scrooge può cambiare. Cambia, e lo vediamo farlo, con un tacchino.\n- **Aperto: dobbiamo rispondere noi.** In [*La macchina del tempo*](/s/the-time-machine-weil3p) il viaggiatore parte ancora una volta. Il suo amico aspetta tre anni, e “non è mai tornato”. Ci restano due fiori secchi venuti dal futuro.\n- **Circolare: di nuovo al punto di partenza.** [*Il mago di Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) finisce nella stessa fattoria grigia. La fattoria non è cambiata. Dorothy le corre incontro.\n- **Con un colpo di scena: avevamo capito male.** In “The Gift of the Magi”, da [*The Four Million*](/s/the-four-million-0nuze4) di O. Henry, una giovane moglie vende i suoi capelli per comprare al marito una catena per l’orologio. Lui ha venduto l’orologio per comprarle dei pettini.\n- **Dolceamaro: qualcosa si vince e qualcosa si perde.** Alla fine di [*Anna dai capelli rossi*](/s/anne-of-green-gables-agiggc), Anna rinuncia al suo posto all’università per restare con Marilla, che sta perdendo la vista. È in pace, e noi siamo felici per lei con un nodo in gola.\n\nMolti finali sono due di questi insieme. I nomi servono solo se ti danno un’idea per il tuo."
  },
  {
   "heading": "Trova la domanda che ha fatto la tua storia",
   "body": "Torna al primo capitolo e cerca il momento in cui chi legge comincia a chiedersi qualcosa. Scrivilo come una sola domanda. Poi scrivi quelle più piccole, arrivate dopo.\n\nEcco Milo, 16 anni. Ha venduto di nascosto la chitarra di suo fratello e cerca di ricomprarla prima che il fratello torni a casa.\n\n- **La domanda grande:** dirà la verità?\n- **Quelle più piccole:** riuscirà ad avere la chitarra? Che cosa ha fatto il suo amico con i soldi? E perché l’ha venduta?\n\nQui potresti avere una sorpresa. La domanda che sembrava quella grande, *riuscirà ad avere la chitarra?*, si è rivelata una di quelle piccole. Se finissimo con Milo con la chitarra in mano, i lettori direbbero: sì, e allora?\n\nLa domanda grande deve avere una risposta, anche in un finale aperto, dove la risposta è che nessuno può saperlo. Quelle più piccole possono riceverla lungo la strada, alcune molto prima della fine.\n\nSe scrivi su {{productName}}, puoi salvarle una per una mentre scrivi. Story Atlas, il piano privato della tua storia, ha una pagina che si chiama “Domande e idee”. Aggiungile come Domanda, spunta ognuna quando un capitolo le ha dato risposta e, prima dell’ultimo capitolo, guarda che cosa resta sotto “Aperte”. Alcune hanno bisogno di una risposta. Altre forse vuoi lasciarle aperte. È utile sapere quali."
  },
  {
   "heading": "Lascia che sia il personaggio principale a causare il finale",
   "body": "Ecco il finale di Milo in una prima bozza.\n\n> La porta si aprì. “So della chitarra”, disse suo fratello. “Me l’ha detto la proprietaria. Tranquillo, non sono arrabbiato. Non mi è mai piaciuta tanto”.\n>\n> Milo provò un tale sollievo che si mise a piangere.\n\nÈ tutto risolto, e Milo non ha fatto niente. Per tutta la storia ha avuto paura di una sola frase, e l’ha detta qualcun altro al posto suo.\n\nAllora restituiscigli la frase.\n\n> La porta si aprì. Suo fratello posò la borsa e guardò il supporto vuoto nell’angolo.\n>\n> “È in riparazione”, si era preparato a dire Milo. Era una buona frase. Avrebbe retto almeno fino a domenica.\n>\n> “L’ho venduta”, disse.\n\nIl risultato può essere lo stesso. Forse suo fratello lo perdona comunque. Ma adesso Milo se l’è guadagnato, e gli è costato la frase buona.\n\nChi legge si sente imbrogliato quando la fortuna arriva all’ultima pagina: una lettera perduta, una zia ricca, qualcuno che si sveglia. Si chiama deus ex machina, in latino “un dio che esce da una macchina”. La sfortuna alla fine suona altrettanto strana. Se ti serve qualcosa che venga da fuori, faccelo vedere molto prima, così sembrerà un debito che viene pagato.\n\nCi sono storie tristi e bellissime in cui una persona non può cambiare niente. Anche lì, di solito, la vediamo scegliere come affrontarlo."
  },
  {
   "heading": "Una storia, cinque finali",
   "body": "Se non sai come finisce la tua storia, scrivi più finali, di due o tre righe ciascuno. Si fa prima che a pensarci su. Ecco Milo cinque volte.\n\n- **Chiuso.** Suo fratello non gli parla per una settimana. L’ottavo giorno mette di nuovo le sue scarpe accanto a quelle di Milo.\n- **Aperto.** “L’ho venduta”, disse Milo. Suo fratello prese la borsa. Poi la posò di nuovo, e Milo non riuscì a capire che cosa volesse dire.\n- **Circolare.** Alle sei del mattino Milo appoggia la bicicletta alla vetrina del negozio. Dentro qualcuno ha messo un tamburo.\n- **Con un colpo di scena.** “Lo so”, disse suo fratello. “Sono stato io a chiedere alla proprietaria di metterla in vetrina. Volevo vedere quanto ci mettevi”.\n- **Dolceamaro.** Quella sera suonano insieme, suo fratello su una chitarra presa in prestito. La mattina c’è un biglietto. Ha preso un treno prima.\n\nLeggi i tuoi ad alta voce e nota che cosa fa il tuo corpo. Uno ti lascerà in silenzio, o ti darà fastidio perché è quello giusto.\n\nNon è sempre quello felice. Non è sempre nemmeno quello triste. Un finale triste non è più serio, e uno felice non è infantile. La domanda è se queste persone, dopo tutto quello che le abbiamo viste fare, finirebbero qui."
  },
  {
   "heading": "Un colpo di scena deve essere leale",
   "body": "Un buon colpo di scena ci sorprende per un secondo e poi sembra che sia stato lì da sempre. Viene voglia di tornare indietro a guardare.\n\nQuello qui sopra funziona solo se abbiamo già visto qualche cosa strana.\n\n- La proprietaria ha pulito la chitarra e l’ha messa al centro della vetrina.\n- Non ha detto nessun prezzo finché lui non l’ha chiesto.\n- Una volta ha detto: “Ne ha di pazienza, tuo fratello”, e noi non ci abbiamo fatto caso.\n\nQuando le abbiamo lette, ognuna sembrava un’altra cosa. È così che si nasconde un indizio: dagli un secondo lavoro. Se un indizio è solo un indizio, la gente lo nota.\n\nPer mettere alla prova il tuo colpo di scena, raccontalo a qualcuno in questa forma: *Tu pensi che..., ma in realtà..., e potevi capirlo perché...* Se la terza parte è vuota, torna indietro e semina due o tre cose piccole. Si chiama prefigurazione.\n\nE se il colpo di scena toglie qualcosa alla storia, per esempio “era tutto un sogno”, chiediti che cosa riceve in cambio chi legge. Ti ha regalato la sua serata."
  },
  {
   "heading": "Finali aperti: lascia una porta aperta, apposta",
   "body": "Un finale aperto non è un finale che manca. Chi legge deve sapere qual è la domanda e avere abbastanza per rispondere in più di un modo.\n\nCharles Dickens scrisse due finali per [*Grandi speranze*](/s/great-expectations-c617c7). Nel primo Pip ed Estella si incontrano per un momento in una strada e si separano per sempre. Un amico lo trovò troppo triste, così Dickens ne scrisse un altro. Adesso escono mano nella mano da un giardino in rovina, e Pip dice: “Non vidi l’ombra di un’altra separazione da lei”. Sembra un lieto fine. Ma Pip dice solo quello che *vide*, e su di lei si è sbagliato per tutta la vita. Se ne discute ancora.\n\nLa porta è aperta, e sappiamo esattamente in quale stanza stiamo guardando.\n\nSe i tuoi lettori finiscono e dicono “Chissà se è partita”, quello è un finale aperto. Se dicono “Credo che manchi una pagina”, è rimasto aperto qualcos’altro. Chiedi a uno di loro di raccontarti di che cosa parlava l’ultima scena, e sentirai quale dei due è."
  },
  {
   "heading": "Riporta qualcosa dall’inizio",
   "body": "Un’immagine delle prime pagine può tornare alla fine e voler dire qualcosa di nuovo. Chi legge ha la sensazione di un cerchio che si chiude, senza che nessuno lo spieghi.\n\nGuarda il tuo primo capitolo e fai un elenco delle cose che ci sono dentro. Per Milo:\n\n- una bicicletta\n- un sacchetto di pane caldo\n- un supporto per chitarra vuoto\n- le scarpe di un fratello accanto alla porta\n\nAdesso chiediti quale sembrerebbe diversa dopo quello che è successo.\n\n> **All’inizio:** Milo aveva spostato il supporto vuoto dietro la tenda, dove nessuno avrebbe fatto domande.\n>\n> **Alla fine:** Milo tirò fuori il supporto da dietro la tenda e lo rimise nell’angolo. Era ancora vuoto. Lì stava meglio.\n\nNessuno ha detto che Milo ha smesso di nascondersi. L’abbiamo visto.\n\nFunziona meglio con una cosa sola. Se tornano anche la bicicletta, il pane e le scarpe, si comincia a vedere chi scrive che sistema i mobili. E se nel tuo inizio non c’è niente di utile, puoi tornare indietro e metterci qualcosa. Nessuno saprà in che ordine l’hai fatto."
  },
  {
   "heading": "Capire quando fermarsi",
   "body": "Dopo il momento più difficile, quasi tutte le storie hanno bisogno di un po’ di tempo per posarsi. Qualcuno prepara il tè. Vediamo com’è la nuova vita di tutti i giorni. Si chiama azione discendente, e il suo ultimo pezzo è lo scioglimento. Spesso è più breve di quanto ci aspettiamo.\n\nMolte prime bozze superano il finale e continuano a camminare. Ecco un’ultima pagina.\n\n> Milo rimise il supporto nell’angolo. Era ancora vuoto. Lì stava meglio.\n>\n> Aveva imparato che la sincerità è la cosa più importante. Da quel giorno non mentì mai più a suo fratello, e furono più uniti che mai.\n\nCopri il secondo paragrafo con la mano. La storia è finita, ed è migliore. Il primo paragrafo si fida di noi. Il secondo ci prende per un braccio e ci spiega il quadro.\n\nProva con il tuo: togli l’ultimo paragrafo, poi quello prima, e fermati quando comincia a fare male. Quello rimettilo.\n\nLe storie lunghe possono metterci di più a salutare, soprattutto se i lettori hanno vissuto quaranta capitoli con i tuoi personaggi. Allora sì che vogliamo sapere chi ha tenuto il cane. Un breve ultimo capitolo ambientato più tardi, a volte anni dopo, si chiama epilogo."
  },
  {
   "heading": "Come scrivere l’ultima frase",
   "body": "L’ultima frase ha un solo lavoro: essere il punto in cui ci fermiamo. Non deve essere saggia. Ecco alcuni modi in cui può suonare.\n\n- **Qualcuno parla.** Dorothy finisce con: “Sono così contenta di essere di nuovo a casa!”.\n- **Succede una cosa piccola.** Mise le scarpe accanto a quelle di Milo.\n- **Distogliamo lo sguardo.** *Frankenstein* si chiude sulla creatura portata via dal mare, “perduta nel buio e nella lontananza”.\n- **Guardiamo avanti.** Fuori, le prime biciclette delle consegne erano già in strada.\n\nLeggi le tue ultime tre righe ad alta voce. Dove si abbassa la voce da sola? Spesso è quella la vera ultima frase, e ciò che viene dopo può andarsene.\n\nSe pubblichi la storia capitolo per capitolo, di’ ai lettori che questo è l’ultimo. Lo leggeranno in un altro modo, e alla fine vorranno dirti qualcosa.\n\nPoi lascialo stare per una settimana prima di cambiarlo. Il giorno in cui finisci, ogni finale sembra perfetto o terribile."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto ti chiede di finire una storia in due modi. Scrivi prima i tuoi, se puoi. In questa, l’ufficio oggetti smarriti ha chiamato Ivo per un cappotto da bambino con dentro il suo nome, e lui è sicuro di non aver mai perso niente.\n\n**Ottiene quello che vuole.**\n\n> “Vede?”, disse Ivo. “È da bambino. Non può essere mio”. L’impiegato cancellò il suo nome. Ivo aveva ragione, e tornò a casa senza cappotto, sotto la pioggia.\n\n**Non lo ottiene.**\n\n> Ivo infilò la mano nella tasca del cappotto. C’erano un biglietto del tram e una conchiglia. Rimase lì per un po’. “Scusate il ritardo”, disse.\n\n**A quale domanda rispondono?** All’inizio crede di non aver mai perso niente. Nel primo finale continua a crederlo, e noi sappiamo che non è così. Nel secondo si ricorda.\n\n**Qual è più vero?** Potrebbero esserlo tutti e due. Il primo è più freddo e un po’ buffo. Il secondo cambia tutto quello che pensavamo dei suoi elenchi così precisi. Se finora la storia è stata gentile con lui, sembrerà giusto il secondo. Se ha riso di lui, il primo.\n\nIl biglietto del tram e la conchiglia adesso devono comparire da qualche parte prima. È il lavoro di lunedì."
  }
 ],
 "example": {
  "title": "Anna dai capelli rossi",
  "author": "L. M. Montgomery",
  "text": "Leggi l’ultimo capitolo, “The Bend in the Road” (La curva della strada). Anna perde una cosa per cui ha lavorato, ed è lei a sceglierlo. Guarda l’ultima pagina: la finestra, il vento tra i ciliegi, la luce nella casa dell’amica. Hai già visto ognuna di queste cose. Nota quanto poco viene spiegato, e che cosa provi lo stesso.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Due finali",
  "text": "Prendi una tua storia, finita o no. Scrivi la domanda che fa all’inizio.\n\nPoi scrivi due finali, di tre o quattro righe ciascuno. In uno il personaggio principale ottiene quello che vuole. Nell’altro no. In tutti e due fagli fare qualcosa, anche solo una frase o un passo.\n\nLeggili ad alta voce. Tieni quello che suona più vero, che forse non è il più piacevole. Salva anche l’altro. Puoi tenerli tutti e due come bozze su {{productName}} finché non hai deciso.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Come finire una storia: cinque tipi di finale, con esempi",
  "description": "Come finire una storia: cinque tipi di finale con un classico per ognuno, come scrivere un colpo di scena leale e come capire quando fermarsi.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como terminar uma história
select pg_temp.publish_guide_translation('endings-that-land', 'pt', $json${
 "title": "Como terminar uma história",
 "summary": "Cinco tipos de final, uma história terminada de cinco jeitos e onde pôr a última frase.",
 "subtitle": "Cinco tipos de final, cada um com um clássico, a mesma história terminada cinco vezes e como saber a hora de parar.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 5,
 "minutes": 13,
 "intro": "Para terminar uma história, volte à pergunta que ela fez no começo e responda, por meio de algo que o personagem principal faz. Depois pare antes do que você imagina. A resposta pode ser sim, não ou “não do jeito que você esperava”.\n\nOs finais parecem difíceis porque tudo o que você escreveu antes está atrás deles, esperando. Ajuda saber que o final, em geral, já está na história. Você mais o procura do que o inventa.\n\nPara mostrar como os finais funcionam, este guia conta como acabam sete livros antigos. Se você está no meio de um deles, pule esse parágrafo e volte depois.",
 "steps": [
  {
   "heading": "Cinco tipos de final, cada um com um clássico",
   "body": "- **Fechado: a pergunta tem resposta.** Em [*Um conto de Natal*](/s/a-christmas-carol-classic), a gente se pergunta se Scrooge pode mudar. Ele muda, e nós o vemos mudar, com um peru.\n- **Aberto: quem responde somos nós.** Em [*A Máquina do Tempo*](/s/the-time-machine-weil3p), o viajante parte mais uma vez. O amigo espera três anos, e “ele nunca voltou”. Ficamos com duas flores secas do futuro.\n- **Circular: de volta ao começo.** [*O Mágico de Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) termina na mesma fazenda cinzenta. A fazenda não mudou. Dorothy corre até ela.\n- **Com reviravolta: tínhamos entendido errado.** Em “The Gift of the Magi”, de [*The Four Million*](/s/the-four-million-0nuze4), de O. Henry, uma jovem vende o cabelo para comprar uma corrente para o relógio do marido. Ele vendeu o relógio para comprar pentes para o cabelo dela.\n- **Agridoce: algo se ganha e algo se perde.** No fim de [*Anne de Green Gables*](/s/anne-of-green-gables-agiggc), Anne abre mão da vaga na faculdade para ficar com Marilla, que está perdendo a visão. Ela está em paz, e ficamos felizes por ela, com um nó na garganta.\n\nMuitos finais são dois desses ao mesmo tempo. Os nomes só servem se derem a você uma ideia para o seu."
  },
  {
   "heading": "Encontre a pergunta que a sua história fez",
   "body": "Volte ao primeiro capítulo e procure o momento em que quem lê começa a se perguntar alguma coisa. Anote isso como uma única pergunta. Depois anote as menores, que vieram mais tarde.\n\nEste é Milo, de 16 anos. Ele vendeu escondido o violão do irmão e tenta comprar o violão de volta antes que o irmão chegue em casa.\n\n- **A grande pergunta:** ele vai contar a verdade?\n- **As menores:** ele vai conseguir o violão? O que o amigo fez com o dinheiro? E por que ele vendeu, afinal?\n\nAqui você pode ter uma surpresa. A pergunta que parecia ser a grande, *ele vai conseguir o violão?*, era, na verdade, uma das menores. Se terminássemos com Milo segurando o violão, os leitores diriam: sim, e daí?\n\nA grande pergunta precisa de uma resposta, mesmo num final aberto, em que a resposta é que ninguém tem como saber. As menores podem ser respondidas pelo caminho, algumas muito antes do fim.\n\nSe você escreve no {{productName}}, pode guardar cada uma enquanto escreve. O Story Atlas, o plano privado da sua história, tem uma página chamada “Perguntas e ideias”. Adicione cada uma como Pergunta, marque quando um capítulo tiver respondido e, antes do último capítulo, veja o que ainda está “Em aberto”. Algumas precisam de resposta. Outras, talvez você queira deixar abertas. É bom saber quais."
  },
  {
   "heading": "Deixe o personagem principal causar o final",
   "body": "Este é o final de Milo num primeiro rascunho.\n\n> A porta se abriu. “Eu sei do violão”, disse o irmão. “A dona da loja me contou. Tudo bem, não estou bravo. Nunca gostei muito dele.”\n>\n> Milo sentiu tanto alívio que chorou.\n\nEstá tudo resolvido, e Milo não fez nada. Ele teve medo de uma única frase durante a história inteira, e outra pessoa a disse no lugar dele.\n\nEntão devolva a frase a ele.\n\n> A porta se abriu. O irmão pôs a mala no chão e olhou para o suporte vazio no canto.\n>\n> “Está no conserto”, Milo tinha ensaiado. Era uma boa frase. Ia durar pelo menos até domingo.\n>\n> — Eu vendi — disse ele.\n\nO resultado pode ser o mesmo. Talvez o irmão ainda o perdoe. Mas agora é algo que Milo conquistou, e isso lhe custou a frase boa.\n\nQuem lê se sente enganado quando a sorte chega na última página: uma carta perdida, uma tia rica, alguém que acorda. Isso se chama deus ex machina, em latim “um deus que sai de uma máquina”. Azar no fim parece igualmente estranho. Se algo precisa vir de fora, mostre isso bem antes, para que pareça uma dívida sendo paga.\n\nHá histórias tristes e lindas em que uma pessoa não consegue mudar nada. Mesmo nelas, em geral, vemos essa pessoa escolher como enfrentar a situação."
  },
  {
   "heading": "Uma história, cinco finais",
   "body": "Se você não sabe como a sua história termina, escreva vários finais, de duas ou três linhas cada um. É mais rápido do que ficar pensando. Aqui está Milo cinco vezes.\n\n- **Fechado.** O irmão passa uma semana sem falar com ele. No oitavo dia, põe os sapatos ao lado dos de Milo de novo.\n- **Aberto.** — Eu vendi — disse Milo. O irmão pegou a mala. Depois a pôs no chão outra vez, e Milo não soube o que aquilo queria dizer.\n- **Circular.** Às seis da manhã, Milo encosta a bicicleta na vitrine da loja. Lá dentro, alguém pôs um tambor.\n- **Com reviravolta.** — Eu sei — disse o irmão. — Fui eu que pedi para a dona pôr o violão na vitrine. Queria ver quanto tempo você ia levar.\n- **Agridoce.** Eles tocam juntos naquela noite, o irmão num violão emprestado. De manhã há um bilhete. Ele pegou um trem mais cedo.\n\nLeia os seus em voz alta e repare no que o seu corpo faz. Um deles vai deixar você em silêncio, ou vai irritar porque é o certo.\n\nNem sempre é o feliz. Também nem sempre é o triste. Um final triste não é mais sério, e um feliz não é infantil. A questão é se essas pessoas, depois de tudo o que vimos elas fazerem, chegariam aqui."
  },
  {
   "heading": "Uma reviravolta tem de ser honesta",
   "body": "Uma boa reviravolta nos surpreende por um segundo e depois parece que esteve ali o tempo todo. Dá vontade de voltar e conferir.\n\nA de cima só funciona se já tivermos visto algumas coisas esquisitas.\n\n- A dona da loja limpou o violão e o pôs no meio da vitrine.\n- Ela não disse preço nenhum até ele perguntar.\n- Uma vez ela disse: “Tem paciência, esse seu irmão”, e nem demos importância.\n\nQuando lemos, cada uma parecia outra coisa. É assim que se esconde uma pista: dê a ela mais um trabalho. Se uma pista é só uma pista, as pessoas percebem.\n\nPara testar a sua reviravolta, conte-a a alguém desta forma: *Você acha que..., mas na verdade..., e dava para saber, porque...* Se a terceira parte estiver vazia, volte e plante duas ou três coisinhas. Isso se chama prenúncio.\n\nE se a reviravolta tira alguma coisa da história, por exemplo “foi tudo um sonho”, pergunte o que quem lê recebe em troca. Essa pessoa deu a noite dela a você."
  },
  {
   "heading": "Finais abertos: deixe uma porta aberta, de propósito",
   "body": "Um final aberto não é um final que falta. Quem lê deve saber qual é a pergunta e ter o bastante para responder de mais de um jeito.\n\nCharles Dickens escreveu dois finais para [*Grandes Esperanças*](/s/great-expectations-c617c7). No primeiro, Pip e Estella se encontram por um momento numa rua e se separam para sempre. Um amigo achou triste demais, então Dickens escreveu outro. Agora eles saem de mãos dadas de um jardim em ruínas, e Pip diz: “Não vi sombra de outra separação dela.” Parece feliz. Mas ele só diz o que *viu*, e Pip se enganou sobre ela a vida toda. Até hoje se discute isso.\n\nA porta está aberta, e sabemos exatamente para que cômodo estamos olhando.\n\nSe os seus leitores terminam e dizem “Será que ela foi?”, isso é um final aberto. Se dizem “Acho que está faltando uma página”, o que ficou aberto é outra coisa. Peça a um deles que conte do que tratava a última cena, e você vai ouvir qual dos dois é."
  },
  {
   "heading": "Traga de volta algo do começo",
   "body": "Uma imagem das primeiras páginas pode voltar no fim e ganhar um sentido novo. Quem lê sente que um círculo se fecha, sem ninguém explicar.\n\nOlhe o seu primeiro capítulo e faça uma lista das coisas que há nele. No de Milo:\n\n- uma bicicleta\n- um saco de pão quente\n- um suporte de violão vazio\n- os sapatos de um irmão junto à porta\n\nAgora pergunte qual delas pareceria diferente depois do que aconteceu.\n\n> **No começo:** Milo tinha posto o suporte vazio atrás da cortina, onde ninguém perguntaria por ele.\n>\n> **No fim:** Milo tirou o suporte de trás da cortina e o pôs de volta no canto. Continuava vazio. Ficava melhor ali.\n\nNinguém disse que Milo parou de se esconder. Nós vimos.\n\nFunciona melhor com uma coisa só. Se a bicicleta, o pão e os sapatos também voltam, começa a dar para ver quem escreve arrumando os móveis. E se nada do seu começo servir, você pode voltar e pôr alguma coisa lá. Ninguém vai saber em que ordem você fez isso."
  },
  {
   "heading": "Saiba a hora de parar",
   "body": "Depois do momento mais difícil, a maioria das histórias precisa de um tempinho para pousar. Alguém faz um chá. Vemos como é a nova vida de todo dia. Isso se chama ação descendente, e o último pedaço dela, desfecho. Costuma ser mais curto do que se imagina.\n\nMuitos primeiros rascunhos passam do final e continuam andando. Aqui está uma última página.\n\n> Milo pôs o suporte de volta no canto. Continuava vazio. Ficava melhor ali.\n>\n> Ele tinha aprendido que a sinceridade era a coisa mais importante. Daquele dia em diante nunca mais mentiu para o irmão, e os dois ficaram mais próximos do que nunca.\n\nCubra o segundo parágrafo com a mão. A história acabou, e está melhor. O primeiro parágrafo confia em nós. O segundo nos pega pelo braço e explica o quadro.\n\nTente com o seu: tire o último parágrafo, depois o anterior, e pare quando começar a doer. Esse, ponha de volta.\n\nHistórias longas podem demorar mais para se despedir, principalmente se os leitores viveram quarenta capítulos com os seus personagens. Aí a gente quer mesmo saber quem ficou com o cachorro. Um último capítulo curto que se passa mais tarde, às vezes anos depois, se chama epílogo."
  },
  {
   "heading": "Como escrever a última frase",
   "body": "A última frase tem um só trabalho: ser o lugar onde paramos. Não precisa ser sábia. Aqui estão alguns jeitos de ela soar.\n\n- **Alguém fala.** Dorothy termina com: “Que bom estar em casa de novo!”\n- **Acontece uma coisa pequena.** Ele pôs os sapatos ao lado dos de Milo.\n- **Desviamos o olhar.** *Frankenstein* se fecha com a criatura levada pelo mar, “perdida na escuridão e na distância”.\n- **Olhamos para a frente.** Lá fora, as primeiras bicicletas de entrega já estavam na rua.\n\nLeia as suas três últimas linhas em voz alta. Onde a voz desce sozinha? Muitas vezes essa é a verdadeira última frase, e o que vem depois pode sair.\n\nSe você publica a história capítulo por capítulo, avise aos leitores que este é o último. Eles vão ler de outro jeito e, no fim, vão querer dizer alguma coisa a você.\n\nDepois deixe o final quieto por uma semana antes de mexer nele. No dia em que você termina, qualquer final parece perfeito ou horrível."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede que você termine uma história de dois jeitos. Escreva primeiro os seus, se puder. Nesta, os achados e perdidos ligaram para Ivo por causa de um casaco de criança com o nome dele, e ele tem certeza de que nunca perdeu nada.\n\n**Ele consegue o que quer.**\n\n> — Está vendo? — disse Ivo. — É de criança. Não pode ser meu. O funcionário riscou o nome dele. Ivo estava certo, e voltou para casa sem casaco, na chuva.\n\n**Ele não consegue.**\n\n> Ivo pôs a mão no bolso do casaco. Havia um bilhete de bonde e uma concha. Ficou ali um tempo. — Desculpe o atraso — disse.\n\n**A que pergunta eles respondem?** No começo, ele acredita que nunca perdeu nada. No primeiro final, continua acreditando, e nós sabemos que não é bem assim. No segundo, ele se lembra.\n\n**Qual é mais verdadeiro?** Os dois podem ser. O primeiro é mais frio e um pouco engraçado. O segundo muda tudo o que pensávamos sobre as listas cuidadosas dele. Se a história foi gentil com ele até aqui, o segundo vai parecer certo. Se riu dele, o primeiro vai.\n\nO bilhete de bonde e a concha agora precisam aparecer em algum ponto anterior. Esse é o trabalho de segunda-feira."
  }
 ],
 "example": {
  "title": "Anne de Green Gables",
  "author": "L. M. Montgomery",
  "text": "Leia o último capítulo, “The Bend in the Road” (A curva da estrada). Anne perde uma coisa pela qual trabalhou, e é ela quem escolhe. Olhe a última página: a janela, o vento nas cerejeiras, a luz na casa da amiga. Você já viu cada uma dessas coisas antes. Repare em como pouco é explicado, e no que você sente mesmo assim.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Dois finais",
  "text": "Pegue uma história sua, terminada ou não. Anote a pergunta que ela faz no começo.\n\nDepois escreva dois finais, de três ou quatro linhas cada um. Em um, o personagem principal consegue o que quer. No outro, não. Nos dois, deixe que ele faça alguma coisa, mesmo que seja só uma frase ou um passo.\n\nLeia os dois em voz alta. Fique com o que parece mais verdadeiro, que talvez não seja o mais agradável. Salve o outro também. Você pode manter os dois como rascunhos no {{productName}} até decidir.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "hooks-at-the-end-of-a-chapter",
  "editing-your-own-draft"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Como terminar uma história: cinco tipos de final, com exemplos",
  "description": "Como terminar uma história: cinco tipos de final com um clássico para cada um, como escrever uma reviravolta honesta e como saber a hora de parar.",
  "hidden": false
 }
}$json$::jsonb);

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.publish_guide_translation(text, text, jsonb);
