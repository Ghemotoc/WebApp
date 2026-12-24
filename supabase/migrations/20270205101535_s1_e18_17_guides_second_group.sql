/*
 * Migration: writing guides in the site's other languages (S1-E18-17; Robert, 23 Dec 2026,
 * 06:58 UTC: "Ideally, the guides should also be translated", and 24 Dec 2026, 13:03 UTC).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4). Adding the texts here puts them
 * on every database at once, and staff can still edit, unpublish or restore them.
 * What it does: publishes each translated guide from the day of the release. A guide has one row for
 * each language, so no table changes. A language without a guide keeps showing the English one.
 * The guides in this file: your-first-chapter and story-structure-in-three-parts in nine languages, and
 * the Romanian texts of three live guides again, because the planner is called "Atlasul poveștii" there.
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

/* ---------- The translated guides ---------- */

-- ro: Cum scrii primul capitol al unui roman sau al unei povești mai lungi
select pg_temp.publish_guide_translation('your-first-chapter', 'ro', $json${
 "title": "Cum scrii primul capitol al unui roman sau al unei povești mai lungi",
 "summary": "Hotărăște ce spui acum, ce păstrezi pentru mai târziu și unde te oprești.",
 "subtitle": "Cât să explici, unde își are locul trecutul, cât de lung să fie și patru feluri de a-l încheia, cu primul capitol din Comoara din insulă.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "Primul capitol al unei povești mai lungi are trei treburi: să le dea cititorilor pe cineva de urmărit, să arate că ceva începe să meargă prost și să lase o întrebare deschisă. Nu trebuie să explice lumea, să prezinte toată familia sau să dezvăluie marea problemă a cărții.\n\nE o veste bună, pentru că probabil nu știi încă toate astea. Mulți scriitori află cum ar fi trebuit să fie primul capitol abia când ajung la ultimul, apoi se întorc și îl schimbă.\n\nGhidul ăsta e despre ce pui în capitol, ce ții pentru tine și unde te oprești. Pentru primele rânduri, citește mai întâi [Cum începi o poveste](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Uită-te din ce e făcut un prim capitol: Comoara din insulă",
   "body": "În primul capitol din [*Comoara din insulă*](/s/treasure-island-tiquoi) de Robert Louis Stevenson nimeni nu pleacă pe mare și nimeni nu găsește vreo hartă. Un marinar bătrân vine să stea la un han singuratic. Jim, băiatul care locuiește acolo, îl urmărește. Iată ce ne dă Stevenson și ce păstrează.\n\n- **Pe cineva de urmărit.** Jim spune chiar el povestea și e speriat și curios în același timp. La fel și noi.\n- **Pe cineva care nu se potrivește.** Marinarul plătește cu aur, întreabă în fiecare zi dacă au trecut oameni ai mării pe drum și pare bucuros când află că nu.\n- **O treabă care ascunde un avertisment.** Îl plătește pe Jim să stea „cu ochii în patru după un marinar cu un singur picior”. Nu spune de ce.\n- **O ladă încuiată.** „Lada cea mare de marinar, pe care niciunul dintre noi n-o văzuse vreodată deschisă.”\n\nAsta înseamnă cel puțin trei întrebări: de cine se ascunde, ce legătură are piciorul și ce e în ladă? Stevenson nu răspunde la niciuna în capitolul ăsta. Nici nu ne tachinează cu ele. Jim nu știe, așa că nu ne poate spune.\n\nCuvântul „comoară” apare chiar în prima frază, așa că știm ce fel de carte e. Putem aștepta, pentru că știm că avem ce."
  },
  {
   "heading": "Ce pui într-un prim capitol? Acum, în curând și mai târziu",
   "body": "Știi mult mai multe despre povestea ta decât știe cititorul și e tentant să-i dai totul pe prima pagină. Încearcă, în schimb, să sortezi. Scrie ce știi, câte un lucru pe rând, și întreabă-te când i-ar lipsi cititorului.\n\nUite o poveste despre Ada, 15 ani, care repară ceasuri în atelierul mamei ei. Într-o sâmbătă, un băiat aduce ceasul cu care a fost înmormântat bunicul ei.\n\n- **Acum.** Lucrează în atelier. Cunoaște ceasul. Ceasul n-are ce căuta aici. Fără astea, scena n-are sens.\n- **În curând.** A învățat-o bunicul. Mama nu vorbește despre el. Astea pot intra în capitolul doi, când începem să ne întrebăm.\n- **Mai târziu.** Cum a ajuns ceasul la băiat. Ce făcea bunicul înainte să aibă atelierul. Astea sunt povestea, deci nu le cheltui în primele zece minute.\n\nGrămada „mai târziu” e cea care doare, fiindcă acolo sunt cele mai bune lucruri pe care le ai. Tocmai de aceea merită așteptate.\n\nNotează-le, ca să nu le pierzi. În Atlasul poveștii, planul privat pe care îl are fiecare poveste de pe {{productName}}, există o pagină numită „Întrebări și idei”. Adaugă fiecare lucru ca Întrebare, pe un singur rând: *Cum a ajuns ceasul la băiat?* Pagina le ține la un loc pe cele deschise, așa că, atunci când scrii capitolul nouă, vezi ce le mai ești dator cititorilor. Merge și o listă pe coperta interioară a unui caiet.\n\nUnii scriitori dezvăluie finalul din primul rând și ne fac să citim ca să aflăm cum s-a ajuns acolo. Dacă povestea ta e una de felul „cum”, mută lucrul acela de la „mai târziu” la „acum” și vezi ce se întâmplă."
  },
  {
   "heading": "Trecutul personajului: o frază, exact când contează",
   "body": "Trecutul e tot ce s-a întâmplat înainte de pagina unu. Cititorii chiar vor să-l afle, dar așa cum vrei și tu să auzi despre copilăria cuiva: după ce v-ați împrietenit.\n\nAici vine prea devreme.\n\n> Băiatul puse ceasul pe tejghea. Bunicul Adei deschisese atelierul cu patruzeci de ani în urmă, după ce venise la oraș fără nimic. O învățase pe Ada să repare ceasuri când avea șase ani. Murise în martie și de atunci mama ei ținea singură atelierul.\n\nBăiatul stă tot acolo. Noi am uitat de el, și la fel și cel care scrie.\n\nAcum același trecut, într-o frază.\n\n> Băiatul puse ceasul pe tejghea.\n>\n> Lângă șase era o zgârietură. O făcuse chiar Ada, la nouă ani, iar bunicul îi spusese că de acum e și al ei.\n\nAflăm că el a învățat-o, că era un om bun și că ea nu se poate înșela în privința ceasului. Aflăm fiindcă se uită la zgârietură, iar zgârietura contează chiar acum.\n\nAșa că, atunci când o bucată de trecut vrea să intre, caută în scenă lucrul care ar aduce-o aminte. Dacă nu există, trecutul poate aștepta, probabil, o scenă în care există."
  },
  {
   "heading": "Arată ce fel de poveste va fi",
   "body": "Cititorii hotărăsc repede dacă o poveste e pentru ei și o fac după cum o simt. Un prim capitol face un fel de promisiune. Dacă primul capitol e amuzant și al doilea e o crimă, unii cititori se vor simți păcăliți, chiar dacă ambele sunt bune.\n\nPoți face promisiunea cu ceva mic.\n\n- **Un mister:** un lucru nu e la locul lui, și cineva îl vede.\n- **O poveste de dragoste:** doi oameni se observă, și pică prost.\n- **Fantasy:** un lucru imposibil, tratat ca și cum ar fi normal.\n- **Horror:** ceva normal, tratat ca și cum n-ar fi.\n- **O poveste de familie:** o masă și un lucru despre care nu vorbește nimeni.\n\nCapitolul Adei ar putea fi oricare dintre ele. Dacă îi zâmbește băiatului în timp ce îl minte, ne așteptăm la o anumită carte. Dacă ceasul pornește din nou când îl atinge, ne așteptăm la alta.\n\nPoți să surprinzi oamenii mai târziu. Merge cel mai bine când se uită înapoi și văd că semnul era acolo."
  },
  {
   "heading": "Adu oamenii pe rând",
   "body": "Gândește-te la o petrecere la care cineva îți spune nouă nume la ușă. Ții minte unul, pe al celui care a vărsat ceva.\n\nÎntr-un prim capitol ajung, de obicei, doi-trei oameni. Lasă-l pe fiecare să facă ceva înainte să apară următorul și dă nume doar celor pe care îi vom mai întâlni. „Un bărbat cu o umbrelă udă” poate rămâne un bărbat cu o umbrelă udă.\n\n- **Greu de ținut minte:** Mama Adei, Ruth, mătușa Lena, prietenul ei cel mai bun, Pim, și Sol, fratele lui Pim, erau toți în atelier în dimineața aceea.\n- **Mai ușor:** „Băiatul ăla mai e aici?”, strigă mama ei din spate.\n\nA doua variantă ne-o dă pe mamă, unde este și faptul că ascultă. Încă n-are nevoie de nume.\n\nLa fel e și cu locurile, și cu vorbele inventate. Dacă povestea ta are șapte regate, lasă-ne să stăm într-unul dintre ele, în bucătăria cuiva, până știm unde e ușa.\n\nExistă cărți minunate care încep cu o mulțime. De obicei ne dau o singură pereche de ochi cu care s-o privim."
  },
  {
   "heading": "Cât de lung e un prim capitol?",
   "body": "Destul de lung încât să se schimbe un lucru și destul de scurt încât să fie citit dintr-o suflare. Pentru o poveste citită online, adesea pe telefon, 1.500 până la 3.000 de cuvinte e o lungime comodă. Romanele tipărite au adesea capitole mai lungi. Un capitol de 600 de cuvinte poate fi perfect, dacă își face treaba.\n\nNumărul contează mai puțin decât ce e înăuntru. Dacă ți se pare lung, caută partea în care nimeni nu vrea nimic. Dacă ți se pare subțire, de multe ori e fiindcă totul a mers ca pe roate, iar cineva ar putea spune nu.\n\n**Ai nevoie de prolog?** Uneori. Un prolog ajută când cititorii trebuie să știe ceva ce personajul principal nu poate ști, de pildă ce s-a îngropat în grădină acum o sută de ani. Dacă e acolo ca să explice istoria lumii tale, încearcă să începi cu primul capitol și vezi dacă întreabă cineva. Îl poți pune oricând la loc.\n\n**Marea problemă trebuie să fie deja acolo?** Doar umbra ei. În *Comoara din insulă*, pirații sosesc mai târziu. În primul capitol e un om care se uită prea des în josul drumului."
  },
  {
   "heading": "Patru feluri de a încheia primul capitol",
   "body": "Multe prime ciorne se termină când merge toată lumea la culcare. E un loc firesc de oprire pentru personaje, dar și pentru cititor. Încearcă să închei puțin mai devreme, cât încă plutește ceva în aer. Uite patru finaluri pentru Ada.\n\n- **Cu o hotărâre.** „E gata luni”, spuse Ada și scrise pe bon un nume care nu era al ei.\n- **Cu ceva nou.** Deschise capacul ceasului. Zgârietura era acolo. Sub ea era un al doilea nume.\n- **Cu o replică ce schimbă ce credeam.** „Nu vreau să-l repari”, spuse băiatul. „Vreau să-mi spui al cui e.”\n- **Cu o liniște care nu e liniște.** Mama ei încuie ușa, stinse lumina și nu întrebă nimic despre ceas.\n\nStevenson îl folosește pe ultimul. Un doctor tocmai i-a spus bătrânului marinar, de față cu toți, că e cu ochii pe el. Apoi capitolul se închide așa: „căpitanul tăcu în seara aceea și în multe seri de atunci încolo”. Nu se întâmplă nimic, iar noi nu credem nicio clipă că s-a terminat.\n\nScrie două sau trei finaluri pentru capitolul tău, câte un rând-două fiecare. Cel potrivit te face, de obicei, să vrei să scrii mai departe.\n\nNu trebuie să lași pe nimeni pe marginea prăpastiei. Ajunge o întrebare de care îi pasă cititorului."
  },
  {
   "heading": "Lista de verificare: citește capitolul ca un străin",
   "body": "Lasă capitolul deoparte o zi, dacă poți. Apoi citește-l o dată de la cap la coadă, fără să schimbi nimic, și răspunde după aceea la întrebările astea.\n\n- Pe cine urmăresc și ce vrea azi?\n- Ce e altfel la sfârșit față de început?\n- Ce întrebare iau cu mine în capitolul doi?\n- Unde am început să sar rânduri?\n- Ce am explicat, deși puteam avea încredere că se ghicește?\n\nUn „nu știu” sincer valorează mai mult decât cinci corecturi mici, pentru că îți arată unde ai de lucru.\n\nCând îl citești în altă formă, îl vezi cu ochi proaspeți. În editorul de pe {{productName}}, „Previzualizare” îți arată capitolul așa cum îl vor vedea cititorii. Același lucru îl face o foaie tipărită.\n\nApoi dă-i drumul. Pe la capitolul cinci îți vei cunoaște personajele mai bine și te poți întoarce să-l schimbi pe primul. Când publici capitol cu capitol, cititorii n-au nevoie de un început perfect. Au nevoie de un al doilea capitol."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos cere trei finaluri pentru același prim capitol. Scrie-l întâi pe al tău, dacă poți. Aici, trupa Nadiei cântă sâmbătă la primul ei concert, iar toboșarul n-a mai răspuns la telefon de marți.\n\n**Cu o hotărâre**\n\n> Nadia se mai uită o dată la afiș. Patru nume. Scoase un pix și sub ultimul scrise *și un invitat*.\n\n**Cu ceva nou**\n\n> Mama lui deschise ușa înainte ca Nadia să apuce să bată. „Slavă Domnului”, zise ea. „E cu tine?”\n\n**Cu o replică ce schimbă ce credeam**\n\n> „Nu e bolnav”, zise Jo. „I-am spus eu că e sâmbăta viitoare.”\n\nFiecare duce la alt capitol doi. După primul vrem să știm cine e invitatul. După al doilea suntem îngrijorați pentru toboșar. După al treilea ne uităm la Jo.\n\nAl treilea costă cel mai mult, fiindcă Jo trebuie să aibă acum un motiv, iar cel care scrie trebuie să-l găsească. Tot de aceea ar putea fi cel mai bun. Ca să alegi, scrie câte o jumătate de pagină din capitolul doi pentru fiecare și păstrează-l pe cel care te surprinde."
  }
 ],
 "example": {
  "title": "Comoara din insulă",
  "author": "Robert Louis Stevenson",
  "text": "Citește primul capitol cu creionul în mână și notează fiecare întrebare pe care ți-o pune în minte. Apoi citește mai departe și scrie lângă fiecare întrebare numărul capitolului care îi răspunde. Vei vedea cât e dispus un cititor să aștepte și că Stevenson își plătește datoriile.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Un capitol, trei finaluri",
  "text": "Ia un prim capitol pe care l-ai scris sau unul pe care îl ai în minte. Scrie-i trei finaluri diferite, de unu până la trei rânduri fiecare:\n\n- unul în care cineva hotărăște ceva\n- unul în care apare ceva nou\n- unul în care o singură frază schimbă ce credeam\n\nSub fiecare, scrie întrebarea pe care un cititor ar lua-o cu el în capitolul doi. Alege-l pe cel al cărui răspuns nu-l știi încă, dacă ai curaj.\n\nPoți scrie capitolul ca ciornă pe {{productName}}. Doar tu îl vezi până îl publici.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum scrii primul capitol: ce spui și ce păstrezi",
  "description": "Cum scrii primul capitol al unui roman sau al unei povești lungi: ce dezvălui, unde pui trecutul, cât de lung să fie și patru feluri de a-l încheia.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så skriver du första kapitlet i en roman eller längre berättelse
select pg_temp.publish_guide_translation('your-first-chapter', 'sv', $json${
 "title": "Så skriver du första kapitlet i en roman eller längre berättelse",
 "summary": "Bestäm vad du berättar nu, vad du sparar till senare och var du slutar.",
 "subtitle": "Hur mycket du ska förklara, var det förflutna hör hemma, hur långt det ska vara och fyra sätt att sluta, med första kapitlet i Skattkammarön.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "Första kapitlet i en längre berättelse har tre uppgifter: att ge läsaren någon att följa, att visa att något börjar gå snett och att lämna en fråga öppen. Det behöver inte förklara världen, presentera hela släkten eller avslöja bokens stora problem.\n\nDet är goda nyheter, för du vet förmodligen inte allt det än. Många som skriver förstår hur första kapitlet borde ha varit först när de kommer till det sista, och går tillbaka och ändrar.\n\nDen här guiden handlar om vad du tar med, vad du håller inne med och var du slutar. Om själva öppningsraderna kan du först läsa [Så börjar du en berättelse](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Plocka isär ett första kapitel: Skattkammarön",
   "body": "I första kapitlet av [*Skattkammarön*](/s/treasure-island-tiquoi) av Robert Louis Stevenson ger sig ingen till sjöss och ingen hittar någon karta. En gammal sjöman tar in på ett ensligt värdshus. Jim, pojken som bor där, håller ögonen på honom. Det här ger Stevenson oss, och det här behåller han.\n\n- **Någon att följa.** Jim berättar själv, och han är rädd och nyfiken på samma gång. Det är vi också.\n- **Någon som inte passar in.** Sjömannen betalar med guld, frågar varje dag om något sjöfolk har gått förbi och verkar glad när svaret är nej.\n- **Ett uppdrag med en varning i.** Han betalar Jim för att ”hålla utkik efter en sjöman med ett ben”. Han säger inte varför.\n- **En låst kista.** ”Den stora sjömanskistan som ingen av oss någonsin hade sett öppen.”\n\nDet blir minst tre frågor: vem gömmer han sig för, vad har benet med saken att göra och vad ligger i kistan? Stevenson svarar inte på någon av dem i det här kapitlet. Han retas inte med oss heller. Jim vet inte, så Jim kan inte berätta.\n\nOrdet ”skatt” finns med redan i första meningen, så vi vet vad det är för sorts bok. Vi kan vänta, för vi vet att det finns något att vänta på."
  },
  {
   "heading": "Vad ska vara med i första kapitlet? Nu, snart och senare",
   "body": "Du vet mycket mer om din berättelse än den som läser, och det är frestande att lämna över alltihop på sidan ett. Prova att sortera i stället. Skriv upp det du vet, en sak per rad, och fråga när en läsare skulle sakna den.\n\nHär är en berättelse om Ada, 15 år, som lagar klockor i sin mammas verkstad. En lördag kommer en pojke in med klockan som hennes morfar begravdes med.\n\n- **Nu.** Hon arbetar i verkstaden. Hon känner igen klockan. Den borde inte vara här. Utan det här går scenen inte att förstå.\n- **Snart.** Morfar lärde henne. Mamma pratar inte om honom. Det kan kapitel två bära, när vi börjar undra.\n- **Senare.** Hur pojken fick tag i klockan. Vad morfar gjorde innan han hade verkstaden. Det här är berättelsen, så gör inte av med det under de första tio minuterna.\n\nDet är högen ”senare” som gör ont, för där ligger det bästa du har. Just därför är det värt att vänta på.\n\nSkriv upp allt, så att du inte tappar bort det. I Story Atlas, den privata planen som hör till varje berättelse på {{productName}}, finns en sida som heter ”Frågor och idéer”. Lägg in varje sak som en Fråga, på en rad: *Hur fick pojken tag i klockan?* Sidan samlar dem som fortfarande är öppna, så när du skriver kapitel nio ser du vad du är skyldig dina läsare. En lista på insidan av ett anteckningsblock fungerar också.\n\nVissa författare avslöjar slutet på första raden och får oss att läsa för att ta reda på hur det gick till. Är din berättelse en ”hur”-berättelse kan du flytta den saken från ”senare” till ”nu” och se vad som händer."
  },
  {
   "heading": "Det som hänt tidigare: en mening, i det ögonblick den behövs",
   "body": "Bakgrunden är allt som hände före sidan ett. Läsare vill gärna ha den, men på samma sätt som du vill höra om en väns barndom: när ni har blivit vänner.\n\nHär kommer den för tidigt.\n\n> Pojken lade klockan på disken. Adas morfar hade öppnat verkstaden fyrtio år tidigare, när han kom till staden utan ett öre. Han hade lärt Ada att laga klockor när hon var sex. Han dog i mars, och sedan dess hade mamma skött verkstaden ensam.\n\nPojken står kvar där. Vi har glömt honom, och det har den som skriver också.\n\nNu samma bakgrund, i en mening.\n\n> Pojken lade klockan på disken.\n>\n> Bredvid sexan fanns en repa. Ada hade gjort den själv, när hon var nio, och då hade morfar sagt att nu var klockan hennes också.\n\nVi får veta att han lärde henne, att han var snäll och att hon inte kan ta fel på klockan. Vi får veta det för att hon tittar på repan, och repan spelar roll just nu.\n\nSå när en bit av det förflutna vill in kan du leta efter den sak i scenen som skulle påminna om den. Finns det ingen kan det förflutna nog vänta till en scen där det gör det."
  },
  {
   "heading": "Visa vad det ska bli för sorts berättelse",
   "body": "Läsare avgör snabbt om en berättelse är något för dem, och de gör det på känsla. Ett första kapitel är ett slags löfte. Om kapitel ett är roligt och kapitel två är ett mord kommer några att känna sig lurade, även om båda är bra.\n\nLöftet kan du ge med något litet.\n\n- **En deckare:** en sak ligger på fel ställe, och någon ser det.\n- **En kärlekshistoria:** två personer lägger märke till varandra, och det är opraktiskt.\n- **Fantasy:** en enda omöjlig sak, som alla behandlar som vanlig.\n- **Skräck:** något vanligt, som behandlas som om det inte vore det.\n- **En familjeberättelse:** en måltid, och en sak som ingen nämner.\n\nAdas kapitel kan bli vilken som helst av dem. Ler hon mot pojken medan hon ljuger för honom väntar vi oss en viss bok. Börjar klockan gå igen när hon rör vid den väntar vi oss en annan.\n\nDu kan överraska folk senare. Det fungerar bäst när de ser tillbaka och upptäcker att tecknet fanns där."
  },
  {
   "heading": "Ta in en person i taget",
   "body": "Tänk dig en fest där någon rabblar nio namn i dörren. Du minns ett, och det är den som spillde.\n\nI ett första kapitel räcker det oftast med två eller tre personer. Låt var och en göra något innan nästa kommer, och ge namn bara åt dem vi ska möta igen. ”En man med ett blött paraply” får gärna förbli en man med ett blött paraply.\n\n- **Svårt att hålla reda på:** Adas mamma Ruth, mostern Lena, bästa vännen Pim och Pims bror Sol var alla i verkstaden den morgonen.\n- **Lättare:** ”Är den där pojken kvar?” ropade mamma inifrån lagret.\n\nDen andra raden ger oss mamman, var hon är och att hon lyssnar. Hon behöver inget namn än.\n\nLikadant är det med platser och påhittade ord. Har din berättelse sju kungariken kan du låta oss stå i ett av dem, i någons kök, tills vi vet var dörren är.\n\nDet finns fantastiska böcker som börjar med en folkmassa. De ger oss oftast ett enda par ögon att se den med."
  },
  {
   "heading": "Hur långt ska första kapitlet vara?",
   "body": "Så långt att en sak hinner förändras, och så kort att man läser det i ett svep. För en berättelse som folk läser på nätet, ofta i mobilen, är 1 500 till 3 000 ord lagom. I tryckta romaner är det ofta längre. Ett kapitel på 600 ord kan vara perfekt om det gör sitt jobb.\n\nSiffran betyder mindre än innehållet. Känns kapitlet långt kan du leta efter stället där ingen vill något. Känns det tunt beror det ofta på att allt gick smidigt, och då kan någon säga nej.\n\n**Behövs en prolog?** Ibland. En prolog hjälper när läsaren måste veta något som huvudpersonen inte kan veta, till exempel vad som grävdes ner i trädgården för hundra år sedan. Finns den där för att förklara din världs historia kan du prova att börja med kapitel ett och se om någon frågar. Du kan alltid sätta tillbaka den.\n\n**Ska det stora problemet redan vara med?** Bara skuggan av det. I *Skattkammarön* kommer piraterna senare. I kapitel ett finns en man som tittar ut mot vägen lite för ofta."
  },
  {
   "heading": "Fyra sätt att sluta första kapitlet",
   "body": "Många första utkast slutar när alla går och lägger sig. Det är ett naturligt ställe att stanna på för personerna, och för läsaren också. Prova att sluta lite tidigare, medan något fortfarande hänger i luften. Här är fyra slut för Ada.\n\n- **Med ett beslut.** ”Den är klar på måndag”, sa Ada, och på lappen skrev hon ett namn som inte var hennes.\n- **Med något nytt.** Hon öppnade klockans baksida. Repan fanns där. Under den stod ett namn till.\n- **Med en replik som ändrar det vi trodde.** ”Jag vill inte ha den lagad”, sa pojken. ”Jag vill att du ska säga vems den är.”\n- **Med ett lugn som inte är lugnt.** Mamma låste dörren, släckte och frågade inte om klockan.\n\nStevenson använder det sista. En läkare har just sagt till den gamle sjömannen, inför alla, att han har ögonen på honom. Sedan slutar kapitlet med att ”kaptenen höll sig tyst den kvällen, och många kvällar framöver”. Inget händer, och vi tror inte en sekund på att det är över.\n\nSkriv två eller tre slut till ditt eget kapitel, en rad eller två var. Det rätta får dig oftast att vilja skriva vidare.\n\nDu behöver ingen cliffhanger. En fråga som läsaren bryr sig om räcker."
  },
  {
   "heading": "Checklista för första kapitlet: läs som en främling",
   "body": "Låt kapitlet ligga en dag om du kan. Läs det sedan en gång från början till slut utan att ändra något, och svara på det här efteråt.\n\n- Vem följer jag, och vad vill den personen i dag?\n- Vad är annorlunda i slutet mot i början?\n- Vilken fråga tar jag med mig in i kapitel två?\n- Var började jag skumma?\n- Vad förklarade jag som läsaren hade kunnat gissa själv?\n\nEtt ärligt ”jag vet inte” är värt mer än fem små rättningar, för det visar var du ska jobba.\n\nDet är lättare att se texten med nya ögon när den har en annan form. I redigeraren på {{productName}} visar ”Förhandsvisa” kapitlet som läsarna kommer att se det. En utskrift gör samma nytta.\n\nSläpp det sedan. I kapitel fem känner du dina personer bättre, och då kan du gå tillbaka och ändra det första. När du publicerar kapitel för kapitel behöver läsarna ingen perfekt början. De behöver ett andra kapitel."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför ber om tre slut på ett och samma första kapitel. Skriv ditt eget först om du kan. I det här ska Nadias band ha sin första spelning på lördag, och trummisen har inte svarat i telefon sedan i tisdags.\n\n**Med ett beslut**\n\n> Nadia tittade på affischen igen. Fyra namn. Hon tog fram en penna, och under det sista skrev hon *med gäst*.\n\n**Med något nytt**\n\n> Hans mamma öppnade dörren innan Nadia hann knacka. ”Tack och lov”, sa hon. ”Är han med dig?”\n\n**Med en replik som ändrar det vi trodde**\n\n> ”Han är inte sjuk”, sa Jo. ”Jag sa till honom att det var nästa lördag.”\n\nVart och ett leder till ett eget kapitel två. Efter det första vill vi veta vem gästen är. Efter det andra är vi oroliga för trummisen. Efter det tredje tittar vi på Jo.\n\nDet tredje kostar mest, för nu måste Jo ha ett skäl, och den som skriver måste hitta det. Därför kan det också vara det bästa. För att välja kan du skriva en halv sida av kapitel två till vart och ett och behålla det som överraskar dig."
  }
 ],
 "example": {
  "title": "Skattkammarön",
  "author": "Robert Louis Stevenson",
  "text": "Läs första kapitlet med en penna och skriv upp varje fråga som det väcker. Läs sedan vidare, och skriv vid varje fråga numret på kapitlet som besvarar den. Då ser du hur länge en läsare är beredd att vänta, och att Stevenson betalar det han är skyldig.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Ett kapitel, tre slut",
  "text": "Ta ett första kapitel som du har skrivit, eller ett som du har i huvudet. Skriv tre olika slut till det, en till tre rader var:\n\n- ett där någon bestämmer något\n- ett där något nytt kommer in\n- ett där en enda mening ändrar det vi trodde\n\nSkriv under varje slut vilken fråga en läsare skulle ta med sig in i kapitel två. Välj det vars svar du inte vet än, om du vågar.\n\nDu kan skriva kapitlet som ett utkast på {{productName}}. Bara du ser det tills du publicerar.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Skriva första kapitlet: vad du berättar och vad du sparar",
  "description": "Så skriver du första kapitlet i en roman eller längre berättelse: vad du avslöjar, var bakgrunden passar, hur långt det ska vara och fyra sätt att sluta.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik skriver du første kapittel i en roman eller lengre fortelling
select pg_temp.publish_guide_translation('your-first-chapter', 'nb', $json${
 "title": "Slik skriver du første kapittel i en roman eller lengre fortelling",
 "summary": "Bestem hva du forteller nå, hva du sparer til senere, og hvor du slutter.",
 "subtitle": "Hvor mye du skal forklare, hvor fortiden hører hjemme, hvor langt det bør være, og fire måter å slutte på, med første kapittel av Skatten på sjørøverøya.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "Første kapittel i en lengre fortelling har tre oppgaver: å gi leseren noen å følge, å vise at noe begynner å gå galt, og å la ett spørsmål stå åpent. Det trenger ikke å forklare verdenen, presentere hele familien eller avsløre det store problemet i boka.\n\nDet er gode nyheter, for du vet sannsynligvis ikke alt det ennå. Mange som skriver, finner ut hvordan første kapittel burde ha vært først når de kommer til det siste, og går tilbake og endrer det.\n\nDenne guiden handler om hva du tar med, hva du holder tilbake, og hvor du slutter. Om selve åpningslinjene kan du først lese [Slik begynner du en fortelling](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Ta et første kapittel fra hverandre: Skatten på sjørøverøya",
   "body": "I første kapittel av [*Skatten på sjørøverøya*](/s/treasure-island-tiquoi) av Robert Louis Stevenson drar ingen til sjøs, og ingen finner noe kart. En gammel sjømann tar inn på et ensomt vertshus. Jim, gutten som bor der, holder øye med ham. Dette gir Stevenson oss, og dette holder han på.\n\n- **Noen å følge.** Jim forteller selv, og han er redd og nysgjerrig på samme tid. Det er vi også.\n- **Noen som ikke passer inn.** Sjømannen betaler med gull, spør hver dag om det har gått sjøfolk forbi, og virker glad når det ikke har det.\n- **Et oppdrag med en advarsel i.** Han betaler Jim for å «holde utkikk etter en sjømann med ett bein». Han sier ikke hvorfor.\n- **En låst kiste.** «Den store skipskista som ingen av oss noen gang hadde sett åpen.»\n\nDet blir minst tre spørsmål: Hvem gjemmer han seg for, hva har beinet med saken å gjøre, og hva er det i kista? Stevenson svarer ikke på noen av dem i dette kapittelet. Han erter oss ikke med det heller. Jim vet det ikke, så Jim kan ikke fortelle det.\n\nOrdet «skatt» står allerede i første setning, så vi vet hva slags bok dette er. Vi kan vente, for vi vet at det er noe å vente på."
  },
  {
   "heading": "Hva skal være med i første kapittel? Nå, snart og senere",
   "body": "Du vet mye mer om fortellingen din enn leseren gjør, og det er fristende å gi fra seg alt på side én. Prøv å sortere i stedet. Skriv ned det du vet, én ting på hver linje, og spør når en leser ville savnet det.\n\nHer er en fortelling om Ada, 15 år, som reparerer klokker i verkstedet til moren. En lørdag kommer en gutt inn med klokka som morfaren hennes ble begravet med.\n\n- **Nå.** Hun jobber i verkstedet. Hun kjenner igjen klokka. Den skulle ikke ha vært her. Uten dette gir scenen ingen mening.\n- **Snart.** Morfaren lærte henne det. Moren snakker ikke om ham. Dette kan kapittel to bære, når vi begynner å lure.\n- **Senere.** Hvordan gutten fikk tak i klokka. Hva morfaren gjorde før han hadde verkstedet. Dette er selve fortellingen, så ikke bruk det opp de første ti minuttene.\n\nDet er bunken «senere» som gjør vondt, for der ligger det beste du har. Nettopp derfor er det verdt å vente på.\n\nSkriv det ned, så du ikke mister det. I Story Atlas, den private planen som følger med hver fortelling på {{productName}}, er det en side som heter «Spørsmål og ideer». Legg inn hver ting som et Spørsmål, på én linje: *Hvordan fikk gutten tak i klokka?* Siden samler de åpne spørsmålene, så når du skriver kapittel ni, ser du hva du fortsatt skylder leserne. En liste på innsiden av permen i en notatbok fungerer også.\n\nNoen forfattere røper slutten på første linje og får oss til å lese for å finne ut hvordan det gikk til. Er din en slik «hvordan»-fortelling, kan du flytte det ene fra «senere» til «nå» og se hva som skjer."
  },
  {
   "heading": "Det som skjedde før: én setning, akkurat når det betyr noe",
   "body": "Forhistorien er alt som skjedde før side én. Lesere vil gjerne ha den, men på samme måte som du vil høre om barndommen til en venn: etter at dere er blitt venner.\n\nHer kommer den for tidlig.\n\n> Gutten la klokka på disken. Morfaren til Ada hadde åpnet verkstedet førti år tidligere, etter at han kom til byen uten noe. Han hadde lært Ada å reparere klokker da hun var seks. Han døde i mars, og siden da hadde moren drevet verkstedet alene.\n\nGutten står der fortsatt. Vi har glemt ham, og det har den som skriver også.\n\nNå den samme fortiden, i én setning.\n\n> Gutten la klokka på disken.\n>\n> Ved siden av sekstallet var det en ripe. Ada hadde laget den selv da hun var ni, og da hadde morfaren sagt at nå var klokka hennes også.\n\nVi får vite at han lærte henne det, at han var snill, og at hun ikke kan ta feil av klokka. Vi får vite det fordi hun ser på ripa, og ripa betyr noe akkurat nå.\n\nSå når en bit av fortiden vil inn, kan du lete etter den tingen i scenen som ville minnet om den. Finnes den ikke, kan fortiden sannsynligvis vente til en scene der den gjør det."
  },
  {
   "heading": "Vis hva slags fortelling det skal bli",
   "body": "Lesere avgjør fort om en fortelling er noe for dem, og de går etter følelsen. Et første kapittel er et slags løfte. Hvis kapittel én er morsomt og kapittel to er et mord, vil noen føle seg lurt, selv om begge er gode.\n\nLøftet kan du gi med noe lite.\n\n- **En krim:** Én ting ligger på feil sted, og noen ser det.\n- **En kjærlighetshistorie:** To mennesker legger merke til hverandre, og det passer dårlig.\n- **Fantasy:** Én umulig ting, som alle behandler som vanlig.\n- **Grøss:** Noe vanlig, som behandles som om det ikke var det.\n- **En familiefortelling:** Et måltid, og én ting ingen nevner.\n\nKapittelet til Ada kan bli hvilken som helst av disse. Smiler hun til gutten mens hun lyver for ham, venter vi oss én bok. Begynner klokka å gå igjen når hun tar på den, venter vi oss en annen.\n\nDu kan overraske folk senere. Det fungerer best når de ser seg tilbake og oppdager at tegnet var der."
  },
  {
   "heading": "Slipp inn én person om gangen",
   "body": "Tenk på en fest der noen lirer av seg ni navn i døra. Du husker ett, og det er den som sølte.\n\nI et første kapittel holder det som regel med to eller tre personer. La hver av dem gjøre noe før den neste kommer, og gi navn bare til dem vi skal møte igjen. «En mann med en våt paraply» kan godt forbli en mann med en våt paraply.\n\n- **Vanskelig å holde styr på:** Moren til Ada, Ruth, tante Lena, bestevennen Pim og Sol, broren til Pim, var alle i verkstedet den morgenen.\n- **Lettere:** «Er den gutten her ennå?» ropte moren fra bakrommet.\n\nDen andre linjen gir oss moren, hvor hun er, og at hun lytter. Hun trenger ikke navn ennå.\n\nSlik er det med steder og oppdiktede ord også. Har fortellingen din sju kongeriker, kan du la oss stå i ett av dem, på kjøkkenet til noen, til vi vet hvor døra er.\n\nDet finnes flotte bøker som begynner med en folkemengde. De gir oss som regel ett par øyne å se den med."
  },
  {
   "heading": "Hvor langt bør første kapittel være?",
   "body": "Så langt at én ting rekker å endre seg, og så kort at man leser det i ett strekk. For en fortelling folk leser på nettet, ofte på mobilen, er 1500 til 3000 ord behagelig. I trykte romaner er det ofte lengre. Et kapittel på 600 ord kan være perfekt hvis det gjør jobben sin.\n\nTallet betyr mindre enn innholdet. Kjennes kapittelet langt, kan du lete etter stedet der ingen vil noe. Kjennes det tynt, er grunnen ofte at alt gikk glatt, og da kan noen si nei.\n\n**Trenger du en prolog?** Noen ganger. En prolog hjelper når leseren må vite noe hovedpersonen ikke kan vite, for eksempel hva som ble gravd ned i hagen for hundre år siden. Er den der for å forklare historien til verdenen din, kan du prøve å begynne med kapittel én og se om noen spør. Du kan alltid sette den tilbake.\n\n**Må det store problemet være der alt?** Bare skyggen av det. I *Skatten på sjørøverøya* kommer piratene senere. I kapittel én er det en mann som ser litt for ofte nedover veien."
  },
  {
   "heading": "Fire måter å avslutte første kapittel på",
   "body": "Mange første utkast slutter når alle går og legger seg. Det er et naturlig sted å stoppe for personene, og for leseren også. Prøv å slutte litt før, mens noe fortsatt henger i lufta. Her er fire slutter for Ada.\n\n- **Med en avgjørelse.** «Den er klar på mandag», sa Ada, og på lappen skrev hun et navn som ikke var hennes.\n- **Med noe nytt.** Hun åpnet baksiden av klokka. Ripa var der. Under den sto det et navn til.\n- **Med en replikk som endrer det vi trodde.** «Jeg vil ikke ha den reparert», sa gutten. «Jeg vil at du skal si hvem den tilhører.»\n- **Med en ro som ikke er rolig.** Moren låste døra, slukket lyset og spurte ikke om klokka.\n\nStevenson bruker den siste. En lege har nettopp sagt til den gamle sjømannen, foran alle, at han holder øye med ham. Så slutter kapittelet med at «kapteinen holdt fred den kvelden, og mange kvelder framover». Ingenting skjer, og vi tror ikke et sekund på at det er over.\n\nSkriv to eller tre slutter til ditt eget kapittel, en linje eller to hver. Den rette gir deg som regel lyst til å skrive videre.\n\nDu trenger ingen cliffhanger. Et spørsmål leseren bryr seg om, er nok."
  },
  {
   "heading": "Sjekkliste for første kapittel: les det som en fremmed",
   "body": "La kapittelet ligge en dag hvis du kan. Les det så én gang fra begynnelse til slutt uten å endre noe, og svar på dette etterpå.\n\n- Hvem følger jeg, og hva vil den personen i dag?\n- Hva er annerledes på slutten enn i begynnelsen?\n- Hvilket spørsmål tar jeg med meg inn i kapittel to?\n- Hvor begynte jeg å skumme?\n- Hva forklarte jeg som leseren kunne ha gjettet selv?\n\nEt ærlig «jeg vet ikke» er verdt mer enn fem små rettelser, for det viser deg hvor du skal jobbe.\n\nDet er lettere å se teksten med nye øyne når den har en annen form. I redigeringen på {{productName}} viser «Forhåndsvis» kapittelet slik leserne kommer til å se det. En utskrift gjør samme nytte.\n\nSlipp det så. I kapittel fem kjenner du personene dine bedre, og da kan du gå tilbake og endre det første. Når du publiserer kapittel for kapittel, trenger ikke leserne en perfekt begynnelse. De trenger et andre kapittel."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om tre slutter på ett og samme første kapittel. Skriv din egen først hvis du kan. I denne skal bandet til Nadia ha sin første konsert på lørdag, og trommeslageren har ikke tatt telefonen siden tirsdag.\n\n**Med en avgjørelse**\n\n> Nadia så på plakaten igjen. Fire navn. Hun fant fram en penn, og under det siste skrev hun *med gjest*.\n\n**Med noe nytt**\n\n> Moren hans åpnet døra før Nadia rakk å banke på. «Gudskjelov», sa hun. «Er han sammen med deg?»\n\n**Med en replikk som endrer det vi trodde**\n\n> «Han er ikke syk», sa Jo. «Jeg sa til ham at det var neste lørdag.»\n\nHver av dem fører til sitt eget kapittel to. Etter den første vil vi vite hvem gjesten er. Etter den andre er vi bekymret for trommeslageren. Etter den tredje ser vi på Jo.\n\nDen tredje koster mest, for nå må Jo ha en grunn, og den som skriver, må finne den. Derfor kan den også være den beste. For å velge kan du skrive en halv side av kapittel to til hver av dem og beholde den som overrasker deg."
  }
 ],
 "example": {
  "title": "Skatten på sjørøverøya",
  "author": "Robert Louis Stevenson",
  "text": "Les første kapittel med blyant og skriv ned hvert spørsmål det vekker. Les så videre, og skriv ved hvert spørsmål nummeret på kapittelet som svarer på det. Da ser du hvor lenge en leser er villig til å vente, og at Stevenson betaler det han skylder.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Ett kapittel, tre slutter",
  "text": "Ta et første kapittel du har skrevet, eller et du har i hodet. Skriv tre ulike slutter til det, én til tre linjer hver:\n\n- én der noen bestemmer noe\n- én der noe nytt kommer inn\n- én der en eneste setning endrer det vi trodde\n\nUnder hver av dem skriver du spørsmålet en leser ville tatt med seg inn i kapittel to. Velg den du ikke vet svaret på ennå, hvis du tør.\n\nDu kan skrive kapittelet som et utkast på {{productName}}. Bare du ser det til du publiserer.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Skrive første kapittel: hva du forteller, og hva du sparer",
  "description": "Slik skriver du første kapittel i en roman eller lengre fortelling: hva du røper, hvor forhistorien passer, hvor langt det bør være, og fire slutter.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan skriver du første kapitel i en roman eller længere fortælling
select pg_temp.publish_guide_translation('your-first-chapter', 'da', $json${
 "title": "Sådan skriver du første kapitel i en roman eller længere fortælling",
 "summary": "Bestem, hvad du fortæller nu, hvad du gemmer til senere, og hvor du slutter.",
 "subtitle": "Hvor meget du skal forklare, hvor fortiden hører til, hvor langt det skal være, og fire måder at slutte på, med første kapitel af Skatteøen.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "Første kapitel i en længere fortælling har tre opgaver: at give læseren nogen at følge, at vise, at noget begynder at gå galt, og at lade ét spørgsmål stå åbent. Det behøver ikke at forklare verdenen, præsentere hele familien eller afsløre bogens store problem.\n\nDet er gode nyheder, for du ved sikkert ikke alt det endnu. Mange, der skriver, finder først ud af, hvordan første kapitel skulle have været, når de når til det sidste, og så går de tilbage og laver det om.\n\nDenne guide handler om, hvad du tager med, hvad du holder tilbage, og hvor du slutter. Om selve åbningslinjerne kan du først læse [Sådan begynder du en fortælling](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Skil et første kapitel ad: Skatteøen",
   "body": "I første kapitel af [*Skatteøen*](/s/treasure-island-tiquoi) af Robert Louis Stevenson tager ingen til søs, og ingen finder et kort. En gammel sømand flytter ind på en ensom kro. Jim, drengen, der bor der, holder øje med ham. Det her giver Stevenson os, og det her beholder han.\n\n- **Nogen at følge.** Jim fortæller selv, og han er bange og nysgerrig på samme tid. Det er vi også.\n- **Nogen, der ikke passer ind.** Sømanden betaler med guld, spørger hver dag, om der er gået søfolk forbi, og virker glad, når der ikke er.\n- **En opgave med en advarsel i.** Han betaler Jim for at »holde udkig efter en sømand med ét ben«. Han siger ikke hvorfor.\n- **En låst kiste.** »Den store skibskiste, som ingen af os nogensinde havde set åben.«\n\nDet giver mindst tre spørgsmål: Hvem gemmer han sig for, hvad har benet med sagen at gøre, og hvad er der i kisten? Stevenson svarer ikke på et eneste af dem i kapitlet. Han driller os heller ikke med dem. Jim ved det ikke, så Jim kan ikke fortælle det.\n\nOrdet »skat« står allerede i første sætning, så vi ved, hvad det er for en slags bog. Vi kan vente, for vi ved, at der er noget at vente på."
  },
  {
   "heading": "Hvad skal med i første kapitel? Nu, snart og senere",
   "body": "Du ved meget mere om din fortælling, end læseren gør, og det er fristende at give det hele fra sig på side ét. Prøv at sortere i stedet. Skriv det ned, du ved, én ting på hver linje, og spørg, hvornår en læser ville savne det.\n\nHer er en fortælling om Ada på 15, der reparerer ure i sin mors værksted. En lørdag kommer en dreng ind med det ur, hendes morfar blev begravet med.\n\n- **Nu.** Hun arbejder i værkstedet. Hun kender uret. Det burde ikke være her. Uden det giver scenen ingen mening.\n- **Snart.** Hendes morfar lærte hende det. Hendes mor taler ikke om ham. Det kan kapitel to bære, når vi begynder at undre os.\n- **Senere.** Hvordan drengen fik fat i uret. Hvad morfaren lavede, før han havde værkstedet. Det er selve fortællingen, så brug det ikke op i de første ti minutter.\n\nDet er bunken »senere«, der gør ondt, for der ligger det bedste, du har. Netop derfor er det værd at vente på.\n\nSkriv det ned, så du ikke mister det. I Story Atlas, den private plan, der hører til hver fortælling på {{productName}}, er der en side, der hedder »Spørgsmål og idéer«. Læg hver ting ind som et Spørgsmål på én linje: *Hvordan fik drengen fat i uret?* Siden samler dem, der stadig er åbne, så når du skriver kapitel ni, kan du se, hvad du skylder dine læsere. En liste på indersiden af omslaget i en notesbog virker også.\n\nNogle forfattere røber slutningen i første linje og får os til at læse for at finde ud af, hvordan det gik til. Er din fortælling sådan en »hvordan«-fortælling, kan du flytte den ting fra »senere« til »nu« og se, hvad der sker."
  },
  {
   "heading": "Det, der skete før: én sætning, lige når det betyder noget",
   "body": "Forhistorien er alt det, der skete før side ét. Læsere vil gerne have den, men på samme måde som du gerne vil høre om en vens barndom: når I er blevet venner.\n\nHer kommer den for tidligt.\n\n> Drengen lagde uret på disken. Adas morfar havde åbnet værkstedet fyrre år tidligere, da han kom til byen uden noget. Han havde lært Ada at reparere ure, da hun var seks. Han døde i marts, og siden da havde hendes mor drevet værkstedet alene.\n\nDrengen står der stadig. Vi har glemt ham, og det har den, der skriver, også.\n\nNu den samme fortid i én sætning.\n\n> Drengen lagde uret på disken.\n>\n> Ved siden af sekstallet var der en ridse. Ada havde selv lavet den, da hun var ni, og dengang havde hendes morfar sagt, at nu var uret også hendes.\n\nVi får at vide, at han lærte hende det, at han var rar, og at hun ikke kan tage fejl af uret. Vi får det at vide, fordi hun ser på ridsen, og ridsen betyder noget lige nu.\n\nSå når et stykke fortid vil ind, kan du lede efter den ting i scenen, der ville minde om det. Er der ikke nogen, kan fortiden nok vente til en scene, hvor der er."
  },
  {
   "heading": "Vis, hvad det bliver for en slags fortælling",
   "body": "Læsere afgør hurtigt, om en fortælling er noget for dem, og de går efter fornemmelsen. Et første kapitel er en slags løfte. Hvis kapitel et er sjovt, og kapitel to er et mord, vil nogle føle sig snydt, selv om begge er gode.\n\nLøftet kan du give med noget småt.\n\n- **En krimi:** Én ting ligger det forkerte sted, og nogen ser det.\n- **En kærlighedshistorie:** To mennesker lægger mærke til hinanden, og det er ubelejligt.\n- **Fantasy:** Én umulig ting, som alle behandler som almindelig.\n- **Gys:** Noget almindeligt, der bliver behandlet, som om det ikke var det.\n- **En familiefortælling:** Et måltid og én ting, som ingen nævner.\n\nAdas kapitel kan blive til hvilken som helst af dem. Smiler hun til drengen, mens hun lyver for ham, venter vi os én bog. Begynder uret at gå igen, når hun rører ved det, venter vi os en anden.\n\nDu kan overraske folk senere. Det virker bedst, når de ser tilbage og opdager, at tegnet var der."
  },
  {
   "heading": "Luk én person ind ad gangen",
   "body": "Tænk på en fest, hvor nogen siger ni navne til dig i døren. Du husker ét, og det er den, der spildte.\n\nI et første kapitel er to eller tre personer som regel nok. Lad hver af dem gøre noget, før den næste kommer, og giv kun navne til dem, vi skal møde igen. »En mand med en våd paraply« må godt blive ved med at være en mand med en våd paraply.\n\n- **Svært at holde styr på:** Adas mor Ruth, hendes moster Lena, hendes bedste ven Pim og Pims bror Sol var alle sammen i værkstedet den morgen.\n- **Lettere:** »Er den dreng her stadig?« råbte hendes mor fra baglokalet.\n\nDen anden linje giver os moren, hvor hun er, og at hun lytter. Hun behøver ikke noget navn endnu.\n\nSådan er det også med steder og opfundne ord. Har din fortælling syv kongeriger, så lad os stå i ét af dem, i et køkken hos nogen, indtil vi ved, hvor døren er.\n\nDer findes fantastiske bøger, der begynder med en menneskemængde. De giver os som regel ét par øjne at se den med."
  },
  {
   "heading": "Hvor langt skal første kapitel være?",
   "body": "Så langt, at én ting når at ændre sig, og så kort, at man læser det i ét stræk. Til en fortælling, som folk læser på nettet, ofte på telefonen, er 1.500 til 3.000 ord behageligt. I trykte romaner er det tit længere. Et kapitel på 600 ord kan være perfekt, hvis det gør sit arbejde.\n\nTallet betyder mindre end indholdet. Føles kapitlet langt, kan du lede efter det sted, hvor ingen vil noget. Føles det tyndt, er grunden tit, at alt gik glat, og så kan nogen sige nej.\n\n**Skal du have en prolog?** Nogle gange. En prolog hjælper, når læseren skal vide noget, som hovedpersonen ikke kan vide, for eksempel hvad der blev gravet ned i haven for hundrede år siden. Er den der for at forklare din verdens historie, kan du prøve at begynde med kapitel et og se, om nogen spørger. Du kan altid sætte den ind igen.\n\n**Skal det store problem allerede være der?** Kun skyggen af det. I *Skatteøen* kommer piraterne senere. I kapitel et er der en mand, der lidt for tit ser ned ad vejen."
  },
  {
   "heading": "Fire måder at slutte første kapitel på",
   "body": "Mange første kladder slutter, når alle går i seng. Det er et naturligt sted at standse for personerne, og for læseren også. Prøv at slutte lidt før, mens noget stadig hænger i luften. Her er fire slutninger til Ada.\n\n- **Med en beslutning.** »Det er klar på mandag,« sagde Ada, og på sedlen skrev hun et navn, der ikke var hendes.\n- **Med noget nyt.** Hun åbnede urets bagside. Ridsen var der. Under den stod der et navn til.\n- **Med en replik, der ændrer det, vi troede.** »Jeg vil ikke have det repareret,« sagde drengen. »Jeg vil have dig til at sige, hvem det tilhører.«\n- **Med en ro, der ikke er rolig.** Hendes mor låste døren, slukkede lyset og spurgte ikke til uret.\n\nStevenson bruger den sidste. En læge har lige sagt til den gamle sømand foran alle, at han holder øje med ham. Så slutter kapitlet med, at »kaptajnen holdt sig i ro den aften og mange aftener frem«. Der sker ingenting, og vi tror ikke et sekund på, at det er forbi.\n\nSkriv to eller tre slutninger til dit eget kapitel, en linje eller to til hver. Den rigtige giver dig som regel lyst til at skrive videre.\n\nDu behøver ikke en cliffhanger. Et spørgsmål, som læseren går op i, er nok."
  },
  {
   "heading": "Tjekliste til første kapitel: læs det som en fremmed",
   "body": "Lad kapitlet ligge en dag, hvis du kan. Læs det så én gang fra start til slut uden at ændre noget, og svar på det her bagefter.\n\n- Hvem følger jeg, og hvad vil den person i dag?\n- Hvad er anderledes til sidst end i begyndelsen?\n- Hvilket spørgsmål tager jeg med ind i kapitel to?\n- Hvor begyndte jeg at skimme?\n- Hvad forklarede jeg, som læseren selv kunne have gættet?\n\nEt ærligt »det ved jeg ikke« er mere værd end fem små rettelser, for det viser dig, hvor du skal arbejde.\n\nDet er lettere at se teksten med friske øjne, når den har en anden form. I editoren på {{productName}} viser »Se, hvordan det ser ud« kapitlet, som læserne kommer til at se det. En udskrift gør samme nytte.\n\nSlip det så. I kapitel fem kender du dine personer bedre, og så kan du gå tilbage og ændre det første. Når du udgiver kapitel for kapitel, har læserne ikke brug for en perfekt begyndelse. De har brug for et kapitel to."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder om tre slutninger på ét og samme første kapitel. Skriv din egen først, hvis du kan. I den her spiller Nadias band sin første koncert på lørdag, og trommeslageren har ikke taget sin telefon siden tirsdag.\n\n**Med en beslutning**\n\n> Nadia så på plakaten igen. Fire navne. Hun fandt en kuglepen frem, og under det sidste skrev hun *med gæst*.\n\n**Med noget nyt**\n\n> Hans mor åbnede døren, før Nadia nåede at banke på. »Gudskelov,« sagde hun. »Er han sammen med dig?«\n\n**Med en replik, der ændrer det, vi troede**\n\n> »Han er ikke syg,« sagde Jo. »Jeg sagde til ham, at det var næste lørdag.«\n\nHver af dem fører til sit eget kapitel to. Efter den første vil vi vide, hvem gæsten er. Efter den anden er vi bekymrede for trommeslageren. Efter den tredje ser vi på Jo.\n\nDen tredje koster mest, for nu skal Jo have en grund, og den, der skriver, skal finde den. Derfor kan den også være den bedste. For at vælge kan du skrive en halv side af kapitel to til hver af dem og beholde den, der overrasker dig."
  }
 ],
 "example": {
  "title": "Skatteøen",
  "author": "Robert Louis Stevenson",
  "text": "Læs første kapitel med en blyant, og skriv hvert spørgsmål ned, som det vækker. Læs så videre, og skriv ud for hvert spørgsmål nummeret på det kapitel, der svarer på det. Så ser du, hvor længe en læser er villig til at vente, og at Stevenson betaler, hvad han skylder.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Ét kapitel, tre slutninger",
  "text": "Tag et første kapitel, du har skrevet, eller et, du har i hovedet. Skriv tre forskellige slutninger til det, en til tre linjer hver:\n\n- en, hvor nogen beslutter noget\n- en, hvor noget nyt kommer ind\n- en, hvor en enkelt sætning ændrer det, vi troede\n\nSkriv under hver af dem det spørgsmål, en læser ville tage med ind i kapitel to. Vælg den, du ikke kender svaret på endnu, hvis du tør.\n\nDu kan skrive kapitlet som en kladde på {{productName}}. Kun du ser det, indtil du udgiver det.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Skriv første kapitel: hvad du fortæller, og hvad du gemmer",
  "description": "Sådan skriver du første kapitel i en roman eller længere fortælling: hvad du røber, hvor forhistorien passer ind, hvor langt det skal være, og fire slutninger.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Das erste Kapitel eines Romans oder einer längeren Geschichte
select pg_temp.publish_guide_translation('your-first-chapter', 'de', $json${
 "title": "Das erste Kapitel eines Romans oder einer längeren Geschichte",
 "summary": "Entscheide, was du gleich erzählst, was du aufhebst und wo du aufhörst.",
 "subtitle": "Wie viel du erklärst, wohin die Vergangenheit gehört, wie lang es sein soll und vier Arten, es zu beenden, mit dem ersten Kapitel der Schatzinsel.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "Das erste Kapitel einer längeren Geschichte hat drei Aufgaben: Es gibt den Lesenden jemanden, dem sie folgen können, es zeigt, dass etwas schiefzugehen beginnt, und es lässt eine Frage offen. Es muss nicht die Welt erklären, die ganze Familie vorstellen oder das große Problem des Buchs verraten.\n\nDas ist eine gute Nachricht, denn wahrscheinlich weißt du das alles noch gar nicht. Viele merken erst beim letzten Kapitel, wie das erste hätte sein sollen, gehen zurück und ändern es.\n\nIn diesem Ratgeber geht es darum, was hineinkommt, was du zurückhältst und wo du aufhörst. Zu den ersten Sätzen selbst lies am besten vorher [Eine Geschichte anfangen](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Nimm ein erstes Kapitel auseinander: Die Schatzinsel",
   "body": "Im ersten Kapitel von [*Die Schatzinsel*](/s/treasure-island-tiquoi) von Robert Louis Stevenson fährt niemand zur See, und niemand findet eine Karte. Ein alter Seemann zieht in ein einsames Gasthaus. Jim, der Junge, der dort wohnt, beobachtet ihn. Das gibt uns Stevenson, und das behält er für sich.\n\n- **Jemand, dem wir folgen.** Jim erzählt selbst, und er ist ängstlich und neugierig zugleich. Wir auch.\n- **Jemand, der nicht dazupasst.** Der Seemann zahlt mit Gold, fragt jeden Tag, ob Seeleute vorbeigekommen sind, und scheint froh zu sein, wenn nicht.\n- **Ein Auftrag, in dem eine Warnung steckt.** Er bezahlt Jim dafür, „die Augen nach einem Seemann mit einem Bein offen zu halten“. Warum, sagt er nicht.\n- **Eine verschlossene Truhe.** „Die große Seekiste, die keiner von uns je offen gesehen hatte.“\n\nDas sind mindestens drei Fragen: Vor wem versteckt er sich, was hat das eine Bein damit zu tun, und was ist in der Kiste? Stevenson beantwortet in diesem Kapitel keine davon. Er zieht uns auch nicht damit auf. Jim weiß es nicht, also kann Jim es uns nicht sagen.\n\nDas Wort „Schatz“ steht schon im ersten Satz, wir wissen also, was für ein Buch das ist. Wir können warten, weil wir wissen, dass es etwas gibt, worauf sich das Warten lohnt."
  },
  {
   "heading": "Was gehört ins erste Kapitel? Jetzt, bald und später",
   "body": "Du weißt viel mehr über deine Geschichte als alle, die sie lesen, und es ist verlockend, auf Seite eins alles herzugeben. Sortiere lieber. Schreib auf, was du weißt, eine Sache pro Zeile, und frag dich, wann sie beim Lesen fehlen würde.\n\nHier ist eine Geschichte über Ada, 15, die in der Werkstatt ihrer Mutter Uhren repariert. An einem Samstag bringt ein Junge die Uhr, mit der ihr Großvater begraben wurde.\n\n- **Jetzt.** Sie arbeitet in der Werkstatt. Sie kennt diese Uhr. Die Uhr sollte gar nicht hier sein. Ohne das ergibt die Szene keinen Sinn.\n- **Bald.** Ihr Großvater hat es ihr beigebracht. Ihre Mutter spricht nicht über ihn. Das kann Kapitel zwei tragen, wenn wir anfangen, uns Fragen zu stellen.\n- **Später.** Wie der Junge an die Uhr kam. Was ihr Großvater machte, bevor er die Werkstatt hatte. Das ist die Geschichte selbst, also verbrauch es nicht schon in den ersten zehn Minuten.\n\nDer Stapel „später“ tut weh, denn dort liegt das Beste, was du hast. Genau deshalb lohnt es sich, darauf zu warten.\n\nSchreib alles auf, damit es nicht verloren geht. Im Story Atlas, dem privaten Plan, der zu jeder Geschichte auf {{productName}} gehört, gibt es eine Seite namens „Fragen und Ideen“. Trag jede Sache als Frage ein, in einer Zeile: *Wie kam der Junge an die Uhr?* Die Seite hält die offenen Fragen zusammen, sodass du bei Kapitel neun siehst, was du noch schuldig bist. Eine Liste vorne im Umschlag eines Notizbuchs tut es auch.\n\nManche verraten das Ende im ersten Satz, und wir lesen weiter, um zu erfahren, wie es dazu kam. Wenn deine Geschichte so eine „Wie“-Geschichte ist, verschieb diese eine Sache von „später“ nach „jetzt“ und schau, was passiert."
  },
  {
   "heading": "Vorgeschichte: ein Satz, und zwar dann, wenn er zählt",
   "body": "Die Vorgeschichte ist alles, was vor Seite eins passiert ist. Beim Lesen will man sie durchaus haben, aber so, wie du etwas über die Kindheit eines Menschen hören willst: wenn ihr euch angefreundet habt.\n\nHier kommt sie zu früh.\n\n> Der Junge legte die Uhr auf den Ladentisch. Adas Großvater hatte die Werkstatt vierzig Jahre zuvor eröffnet, nachdem er mit nichts in die Stadt gekommen war. Er hatte Ada das Reparieren beigebracht, als sie sechs war. Im März war er gestorben, und seitdem führte ihre Mutter die Werkstatt allein.\n\nDer Junge steht immer noch da. Wir haben ihn vergessen, und wer das schreibt, auch.\n\nJetzt dieselbe Vergangenheit in einem Satz.\n\n> Der Junge legte die Uhr auf den Ladentisch.\n>\n> Neben der Sechs war ein Kratzer. Den hatte Ada selbst gemacht, mit neun, und ihr Großvater hatte gesagt, jetzt sei es auch ihre Uhr.\n\nWir erfahren, dass er es ihr beigebracht hat, dass er freundlich war und dass sie sich bei dieser Uhr nicht irren kann. Wir erfahren es, weil sie den Kratzer ansieht, und der Kratzer zählt genau jetzt.\n\nWenn also ein Stück Vergangenheit hineinwill, such in der Szene nach dem Ding, das daran erinnern würde. Gibt es keins, kann die Vergangenheit wohl auf eine Szene warten, in der es eins gibt."
  },
  {
   "heading": "Zeig, was für eine Geschichte es wird",
   "body": "Beim Lesen entscheidet man schnell, ob eine Geschichte etwas für einen ist, und zwar nach Gefühl. Ein erstes Kapitel ist eine Art Versprechen. Wenn Kapitel eins lustig ist und Kapitel zwei ein Mord, werden sich manche betrogen fühlen, selbst wenn beide gut sind.\n\nDas Versprechen kannst du mit etwas Kleinem geben.\n\n- **Ein Krimi:** Eine Sache liegt am falschen Platz, und jemand sieht es.\n- **Eine Liebesgeschichte:** Zwei Menschen fallen einander auf, und es kommt ungelegen.\n- **Fantasy:** Eine einzige unmögliche Sache, die alle ganz normal finden.\n- **Horror:** Etwas Normales, das behandelt wird, als wäre es das nicht.\n- **Eine Familiengeschichte:** Ein Essen und eine Sache, die niemand anspricht.\n\nAdas Kapitel könnte jede davon werden. Wenn sie den Jungen anlächelt, während sie ihn belügt, erwarten wir das eine Buch. Wenn die Uhr wieder läuft, sobald sie sie berührt, erwarten wir ein anderes.\n\nÜberraschen kannst du später. Am besten klappt es, wenn man zurückblickt und sieht, dass das Zeichen da war."
  },
  {
   "heading": "Lass die Leute nacheinander herein",
   "body": "Denk an eine Party, auf der dir jemand an der Tür neun Namen nennt. Du merkst dir einen, nämlich den von der Person, die etwas verschüttet hat.\n\nIn einem ersten Kapitel reichen meistens zwei oder drei Leute. Lass jeden etwas tun, bevor der nächste kommt, und gib nur denen einen Namen, die wir wiedersehen. „Ein Mann mit einem nassen Schirm“ darf ein Mann mit einem nassen Schirm bleiben.\n\n- **Schwer zu behalten:** Adas Mutter Ruth, ihre Tante Lena, ihr bester Freund Pim und Pims Bruder Sol waren an diesem Morgen alle in der Werkstatt.\n- **Leichter:** „Ist der Junge noch da?“, rief ihre Mutter von hinten.\n\nDer zweite Satz gibt uns die Mutter, wo sie ist und dass sie zuhört. Einen Namen braucht sie noch nicht.\n\nMit Orten und erfundenen Wörtern ist es genauso. Wenn deine Geschichte sieben Königreiche hat, lass uns in einem davon stehen, bei jemandem in der Küche, bis wir wissen, wo die Tür ist.\n\nEs gibt großartige Bücher, die mit einer Menschenmenge anfangen. Meistens geben sie uns ein einziges Paar Augen, mit dem wir sie betrachten."
  },
  {
   "heading": "Wie lang sollte ein erstes Kapitel sein?",
   "body": "So lang, dass sich etwas ändern kann, und so kurz, dass man es in einem Zug liest. Für eine Geschichte, die online gelesen wird, oft auf dem Handy, sind 1.500 bis 3.000 Wörter angenehm. In gedruckten Romanen ist es oft länger. Ein Kapitel mit 600 Wörtern kann perfekt sein, wenn es seine Arbeit tut.\n\nDie Zahl ist weniger wichtig als das, was darin steckt. Wirkt dein Kapitel lang, such die Stelle, an der niemand etwas will. Wirkt es dünn, liegt es oft daran, dass alles glattging, und jemand könnte Nein sagen.\n\n**Brauchst du einen Prolog?** Manchmal. Ein Prolog hilft, wenn man beim Lesen etwas wissen muss, was die Hauptfigur nicht wissen kann, zum Beispiel, was vor hundert Jahren im Garten vergraben wurde. Soll er die Geschichte deiner Welt erklären, fang versuchsweise mit Kapitel eins an und schau, ob jemand nachfragt. Du kannst ihn jederzeit wieder einsetzen.\n\n**Muss das große Problem schon da sein?** Nur sein Schatten. In der *Schatzinsel* kommen die Piraten später. In Kapitel eins gibt es einen Mann, der zu oft die Straße hinunterschaut."
  },
  {
   "heading": "Vier Arten, das erste Kapitel zu beenden",
   "body": "Viele erste Entwürfe enden, wenn alle ins Bett gehen. Das ist für die Figuren eine natürliche Stelle zum Aufhören, für die Lesenden leider auch. Versuch, etwas früher zu enden, solange noch etwas in der Luft liegt. Hier sind vier Schlüsse für Ada.\n\n- **Mit einer Entscheidung.** „Am Montag ist sie fertig“, sagte Ada und schrieb einen Namen auf den Zettel, der nicht ihrer war.\n- **Mit etwas Neuem.** Sie öffnete die Rückseite der Uhr. Der Kratzer war da. Darunter stand ein zweiter Name.\n- **Mit einem Satz, der ändert, was wir dachten.** „Ich will sie nicht repariert haben“, sagte der Junge. „Ich will, dass du mir sagst, wem sie gehört.“\n- **Mit einer Ruhe, die keine ist.** Ihre Mutter schloss die Tür ab, machte das Licht aus und fragte nicht nach der Uhr.\n\nStevenson nimmt die letzte Art. Ein Arzt hat dem alten Seemann gerade vor allen gesagt, dass er ihn im Auge behält. Dann endet das Kapitel damit, dass „der Kapitän an diesem Abend Ruhe gab und noch an vielen Abenden danach“. Es passiert nichts, und wir glauben keine Sekunde, dass es vorbei ist.\n\nSchreib zwei oder drei solche Schlüsse für dein eigenes Kapitel, je ein bis zwei Zeilen. Beim richtigen bekommst du meistens Lust weiterzuschreiben.\n\nDu brauchst keinen Cliffhanger. Eine Frage, deren Antwort man wissen will, genügt."
  },
  {
   "heading": "Checkliste fürs erste Kapitel: Lies es wie jemand Fremdes",
   "body": "Lass das Kapitel einen Tag liegen, wenn du kannst. Lies es dann einmal von Anfang bis Ende, ohne etwas zu ändern, und beantworte danach diese Fragen.\n\n- Wem folge ich, und was will diese Person heute?\n- Was ist am Ende anders als am Anfang?\n- Welche Frage nehme ich mit in Kapitel zwei?\n- Wo habe ich angefangen, querzulesen?\n- Was habe ich erklärt, das man auch hätte erraten können?\n\nEin ehrliches „Weiß ich nicht“ ist mehr wert als fünf kleine Korrekturen, denn es zeigt dir, wo du arbeiten musst.\n\nIn einer anderen Form siehst du den Text mit frischen Augen. Im Editor auf {{productName}} zeigt „Vorschau“ das Kapitel so, wie es später gelesen wird. Ein Ausdruck leistet dasselbe.\n\nDann lass es los. Bei Kapitel fünf kennst du deine Figuren besser und kannst zurückgehen und das erste ändern. Wenn du Kapitel für Kapitel veröffentlichst, braucht niemand einen perfekten Anfang. Gebraucht wird ein zweites Kapitel."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "Die Übung unten verlangt drei Schlüsse für ein und dasselbe erste Kapitel. Schreib zuerst deine eigenen, wenn du kannst. Hier spielt Nadias Band am Samstag ihr erstes Konzert, und der Schlagzeuger geht seit Dienstag nicht ans Telefon.\n\n**Mit einer Entscheidung**\n\n> Nadia sah sich das Plakat noch einmal an. Vier Namen. Sie holte einen Stift heraus und schrieb unter den letzten *und Gast*.\n\n**Mit etwas Neuem**\n\n> Seine Mutter öffnete die Tür, bevor Nadia klopfen konnte. „Gott sei Dank“, sagte sie. „Ist er bei dir?“\n\n**Mit einem Satz, der ändert, was wir dachten**\n\n> „Er ist nicht krank“, sagte Jo. „Ich hab ihm gesagt, es ist erst nächsten Samstag.“\n\nJeder führt zu einem anderen zweiten Kapitel. Nach dem ersten wollen wir wissen, wer der Gast ist. Nach dem zweiten machen wir uns Sorgen um den Schlagzeuger. Nach dem dritten schauen wir Jo an.\n\nDer dritte kostet am meisten, denn jetzt braucht Jo einen Grund, und du musst ihn beim Schreiben finden. Auch deshalb könnte er der beste sein. Um dich zu entscheiden, schreib zu jedem eine halbe Seite von Kapitel zwei und behalte den, der dich überrascht."
  }
 ],
 "example": {
  "title": "Die Schatzinsel",
  "author": "Robert Louis Stevenson",
  "text": "Lies das erste Kapitel mit einem Bleistift und schreib jede Frage auf, die es dir in den Kopf setzt. Lies dann weiter und notiere neben jeder Frage die Nummer des Kapitels, das sie beantwortet. Du wirst sehen, wie lange man beim Lesen zu warten bereit ist und dass Stevenson seine Schulden bezahlt.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Ein Kapitel, drei Schlüsse",
  "text": "Nimm ein erstes Kapitel, das du geschrieben hast, oder eins, das du im Kopf hast. Schreib drei verschiedene Schlüsse dafür, jeweils ein bis drei Zeilen:\n\n- einen, in dem jemand etwas entscheidet\n- einen, in dem etwas Neues dazukommt\n- einen, in dem ein einziger Satz ändert, was wir dachten\n\nSchreib unter jeden die Frage, die man in Kapitel zwei mitnehmen würde. Wähl den, dessen Antwort du noch nicht kennst, wenn du dich traust.\n\nDu kannst das Kapitel als Entwurf auf {{productName}} schreiben. Nur du siehst es, bis du es veröffentlichst.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Das erste Kapitel schreiben: was du erzählst, was du aufhebst",
  "description": "So schreibst du das erste Kapitel eines Romans oder einer Geschichte: was du verrätst, wohin die Vorgeschichte gehört, wie lang es sein soll und vier Schlüsse.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Écrire le premier chapitre d’un roman ou d’une longue histoire
select pg_temp.publish_guide_translation('your-first-chapter', 'fr', $json${
 "title": "Écrire le premier chapitre d’un roman ou d’une longue histoire",
 "summary": "Décide ce que tu donnes, ce que tu gardes pour plus tard et où tu t’arrêtes.",
 "subtitle": "Combien expliquer, où placer le passé, quelle longueur viser et quatre façons de finir, avec le premier chapitre de L’Île au trésor.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "Le premier chapitre d’une longue histoire a trois choses à faire : nous donner quelqu’un à suivre, montrer que quelque chose commence à mal tourner et laisser une question ouverte. Il n’a pas à expliquer le monde, à présenter toute la famille ni à révéler le grand problème du livre.\n\nC’est une bonne nouvelle, parce que tu ne sais sans doute pas encore tout ça. Beaucoup de gens qui écrivent découvrent ce qu’aurait dû être leur premier chapitre en arrivant au dernier, puis reviennent le changer.\n\nCe guide parle de ce que tu y mets, de ce que tu gardes et de l’endroit où tu t’arrêtes. Pour les toutes premières lignes, lis d’abord [Commencer une histoire](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Démonte un premier chapitre : L’Île au trésor",
   "body": "Dans le premier chapitre de [*L’Île au trésor*](/s/treasure-island-tiquoi) de Robert Louis Stevenson, personne ne prend la mer et personne ne trouve de carte. Un vieux marin vient loger dans une auberge isolée. Jim, le garçon qui y habite, l’observe. Voici ce que Stevenson nous donne, et ce qu’il garde.\n\n- **Quelqu’un à suivre.** Jim raconte lui-même, et il a peur et il est curieux en même temps. Nous aussi.\n- **Quelqu’un qui détonne.** Le marin paie en or, demande chaque jour si des gens de mer sont passés et a l’air content quand la réponse est non.\n- **Un travail qui contient un avertissement.** Il paie Jim pour « ouvrir l’œil et guetter un marin à une seule jambe ». Il ne dit pas pourquoi.\n- **Un coffre fermé.** « Le grand coffre de marin qu’aucun de nous n’avait jamais vu ouvert. »\n\nÇa fait au moins trois questions : de qui se cache-t-il, que vient faire là cette jambe unique, et qu’y a-t-il dans le coffre ? Stevenson ne répond à aucune dans ce chapitre. Il ne nous taquine pas non plus. Jim ne sait pas, donc Jim ne peut pas nous le dire.\n\nLe mot « trésor » est là dès la première phrase, alors on sait quel genre de livre c’est. On peut attendre, parce qu’on sait qu’il y a quelque chose à attendre."
  },
  {
   "heading": "Que mettre dans un premier chapitre ? Maintenant, bientôt et plus tard",
   "body": "Tu en sais beaucoup plus sur ton histoire que les gens qui la lisent, et c’est tentant de tout donner dès la première page. Essaie plutôt de trier. Note ce que tu sais, une chose par ligne, et demande-toi à quel moment elle manquerait.\n\nVoici une histoire sur Ada, 15 ans, qui répare des montres dans la boutique de sa mère. Un samedi, un garçon apporte la montre avec laquelle on a enterré son grand-père.\n\n- **Maintenant.** Elle travaille à la boutique. Elle connaît cette montre. La montre ne devrait pas être là. Sans ça, la scène n’a pas de sens.\n- **Bientôt.** C’est son grand-père qui lui a appris. Sa mère ne parle pas de lui. Le chapitre deux peut s’en charger, quand on commence à se poser des questions.\n- **Plus tard.** Comment le garçon a eu la montre. Ce que faisait son grand-père avant d’avoir la boutique. C’est ça, l’histoire, alors ne la gaspille pas dans les dix premières minutes.\n\nC’est la pile « plus tard » qui fait mal, parce que c’est là que se trouve ce que tu as de meilleur. C’est bien pour ça que ça vaut la peine d’attendre.\n\nNote ces choses pour ne pas les perdre. Dans Story Atlas, le plan privé qui accompagne chaque histoire sur {{productName}}, il y a une page appelée « Questions et idées ». Ajoute chacune comme une Question, en une ligne : *Comment le garçon a-t-il eu la montre ?* La page rassemble celles qui sont encore ouvertes, et en écrivant le chapitre neuf tu vois ce que tu dois encore à tes lecteurs. Une liste à l’intérieur de la couverture d’un cahier marche aussi.\n\nCertains auteurs révèlent la fin dès la première ligne et nous font lire pour découvrir comment on en est arrivé là. Si ton histoire est de celles qui demandent « comment », fais passer ce fait de « plus tard » à « maintenant » et regarde ce qui se produit."
  },
  {
   "heading": "Le passé d’un personnage : une phrase, au moment où il compte",
   "body": "Le passé, c’est tout ce qui est arrivé avant la première page. On a envie de le connaître, mais comme on a envie d’entendre parler de l’enfance de quelqu’un : une fois qu’on est amis.\n\nIci, il arrive trop tôt.\n\n> Le garçon posa la montre sur le comptoir. Le grand-père d’Ada avait ouvert la boutique quarante ans plus tôt, après être arrivé en ville sans rien. Il avait appris à Ada à réparer des montres quand elle avait six ans. Il était mort en mars, et depuis, sa mère tenait la boutique seule.\n\nLe garçon est toujours là, debout. On l’a oublié, et la personne qui écrit aussi.\n\nMaintenant, le même passé en une phrase.\n\n> Le garçon posa la montre sur le comptoir.\n>\n> Il y avait une rayure à côté du six. C’était Ada qui l’avait faite, à neuf ans, et son grand-père avait dit que maintenant, la montre était à elle aussi.\n\nOn apprend qu’il lui a tout montré, qu’il était gentil et qu’elle ne peut pas se tromper sur cette montre. On l’apprend parce qu’elle regarde la rayure, et que la rayure compte en ce moment même.\n\nAlors, quand un morceau de passé veut entrer, cherche dans la scène la chose qui le rappellerait. S’il n’y en a pas, le passé peut sans doute attendre une scène où il y en a une."
  },
  {
   "heading": "Montre quel genre d’histoire ce sera",
   "body": "On décide vite si une histoire est pour soi, et on le décide au feeling. Un premier chapitre est une sorte de promesse. Si le chapitre un est drôle et que le chapitre deux est un meurtre, certains se sentiront trompés, même si les deux sont bons.\n\nTu peux faire cette promesse avec quelque chose de petit.\n\n- **Un polar :** une chose n’est pas à sa place, et quelqu’un le voit.\n- **Une histoire d’amour :** deux personnes se remarquent, et ça tombe mal.\n- **De la fantasy :** une seule chose impossible, traitée comme si elle était normale.\n- **De l’horreur :** une chose normale, traitée comme si elle ne l’était pas.\n- **Une histoire de famille :** un repas, et une chose dont personne ne parle.\n\nLe chapitre d’Ada pourrait être n’importe laquelle. Si elle sourit au garçon tout en lui mentant, on s’attend à un certain livre. Si la montre se remet en marche quand elle la touche, on s’attend à un autre.\n\nTu pourras surprendre plus tard. Ça marche mieux quand on se retourne et qu’on voit que le signe était là."
  },
  {
   "heading": "Fais entrer les gens un par un",
   "body": "Pense à une fête où quelqu’un te dit neuf prénoms à la porte. Tu en retiens un, celui de la personne qui a renversé son verre.\n\nDans un premier chapitre, deux ou trois personnes suffisent en général. Laisse chacune faire quelque chose avant que la suivante arrive, et ne donne un nom qu’à celles qu’on reverra. « Un homme au parapluie mouillé » peut rester un homme au parapluie mouillé.\n\n- **Difficile à retenir :** Ruth, la mère d’Ada, sa tante Lena, son meilleur ami Pim et Sol, le frère de Pim, étaient tous à la boutique ce matin-là.\n- **Plus facile :** « Ce garçon est encore là ? » lança sa mère depuis l’arrière-boutique.\n\nLa seconde ligne nous donne la mère, l’endroit où elle est et le fait qu’elle écoute. Elle n’a pas encore besoin d’un nom.\n\nC’est pareil pour les lieux et les mots inventés. Si ton histoire a sept royaumes, laisse-nous dans l’un d’eux, dans la cuisine de quelqu’un, jusqu’à ce qu’on sache où est la porte.\n\nIl y a de grands livres qui commencent par une foule. En général, ils nous donnent une seule paire d’yeux pour la regarder."
  },
  {
   "heading": "Quelle longueur pour un premier chapitre ?",
   "body": "Assez long pour qu’une chose change, assez court pour se lire d’une traite. Pour une histoire qu’on lit en ligne, souvent sur un téléphone, 1 500 à 3 000 mots, c’est confortable. Dans les romans imprimés, c’est souvent plus long. Un chapitre de 600 mots peut être parfait s’il fait son travail.\n\nLe nombre compte moins que ce qu’il y a dedans. Si ton chapitre paraît long, cherche le passage où personne ne veut rien. S’il paraît mince, c’est souvent parce que tout s’est passé sans accroc, et quelqu’un pourrait dire non.\n\n**Faut-il un prologue ?** Parfois. Un prologue aide quand on doit savoir une chose que ton personnage principal ne peut pas savoir, comme ce qu’on a enterré dans le jardin il y a cent ans. S’il est là pour expliquer l’histoire de ton monde, essaie de commencer au chapitre un et vois si quelqu’un pose la question. Tu pourras toujours le remettre.\n\n**Le grand problème doit-il déjà être là ?** Seulement son ombre. Dans *L’Île au trésor*, les pirates arrivent plus tard. Au chapitre un, il y a un homme qui regarde trop souvent vers la route."
  },
  {
   "heading": "Quatre façons de finir le premier chapitre",
   "body": "Beaucoup de premiers jets se terminent quand tout le monde va se coucher. C’est un endroit naturel où s’arrêter pour les personnages, et pour nous aussi, hélas. Essaie de finir un peu plus tôt, tant que quelque chose reste en l’air. Voici quatre fins pour Ada.\n\n- **Sur une décision.** « Elle sera prête lundi », dit Ada, et elle écrivit sur le ticket un nom qui n’était pas le sien.\n- **Sur du nouveau.** Elle ouvrit le dos de la montre. La rayure était là. Dessous, il y avait un second nom.\n- **Sur une réplique qui change ce qu’on croyait.** « Je ne veux pas que tu la répares, dit le garçon. Je veux que tu me dises à qui elle est. »\n- **Sur un calme qui n’en est pas un.** Sa mère ferma la porte à clé, éteignit la lumière et ne demanda rien sur la montre.\n\nStevenson utilise la dernière. Un médecin vient de dire au vieux marin, devant tout le monde, qu’il l’a à l’œil. Puis le chapitre se ferme ainsi : « le capitaine se tint tranquille ce soir-là, et bien des soirs encore ». Il ne se passe rien, et on ne croit pas une seconde que ce soit fini.\n\nÉcris-en deux ou trois pour ton propre chapitre, une ligne ou deux chacune. La bonne donne en général envie de continuer à écrire.\n\nPas besoin de laisser les gens au bord du précipice. Une question dont on a envie de connaître la réponse suffit."
  },
  {
   "heading": "Liste de contrôle : lis ton premier chapitre comme un inconnu",
   "body": "Laisse reposer le chapitre une journée si tu peux. Puis lis-le une fois du début à la fin sans rien changer, et réponds ensuite à ces questions.\n\n- Qui est-ce que je suis, et que veut cette personne aujourd’hui ?\n- Qu’est-ce qui est différent à la fin par rapport au début ?\n- Quelle question est-ce que j’emporte dans le chapitre deux ?\n- Où est-ce que j’ai commencé à lire en diagonale ?\n- Qu’est-ce que j’ai expliqué et qu’on aurait pu deviner ?\n\nUn « je ne sais pas » honnête vaut plus que cinq petites corrections, parce qu’il te montre où travailler.\n\nLe lire sous une autre forme aide à le voir d’un œil neuf. Dans l’éditeur de {{productName}}, « Aperçu » montre le chapitre tel qu’on le lira. L’imprimer fait le même effet.\n\nEnsuite, laisse-le partir. Au chapitre cinq, tu connaîtras mieux tes personnages, et tu pourras revenir changer le premier. Quand tu publies chapitre par chapitre, tes lecteurs n’ont pas besoin d’un début parfait. Ils ont besoin d’un deuxième chapitre."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous demande trois fins pour un même premier chapitre. Écris d’abord les tiennes, si tu peux. Ici, le groupe de Nadia donne son premier concert samedi, et le batteur ne répond plus au téléphone depuis mardi.\n\n**Sur une décision**\n\n> Nadia regarda encore une fois l’affiche. Quatre noms. Elle sortit un stylo et, sous le dernier, elle écrivit *et invité*.\n\n**Sur du nouveau**\n\n> La mère du batteur ouvrit la porte avant que Nadia ait pu frapper. « Dieu merci, dit-elle. Il est avec toi ? »\n\n**Sur une réplique qui change ce qu’on croyait**\n\n> « Il n’est pas malade, dit Jo. Je lui ai dit que c’était samedi prochain. »\n\nChacune mène à un autre deuxième chapitre. Après la première, on veut savoir qui est l’invité. Après la deuxième, on s’inquiète pour le batteur. Après la troisième, on regarde Jo.\n\nLa troisième coûte le plus cher, parce que Jo doit maintenant avoir une raison, et que c’est à toi de la trouver. C’est aussi pour ça que c’est peut-être la meilleure. Pour choisir, écris une demi-page du chapitre deux pour chacune et garde celle qui te surprend."
  }
 ],
 "example": {
  "title": "L’Île au trésor",
  "author": "Robert Louis Stevenson",
  "text": "Lis le premier chapitre un crayon à la main et note chaque question qu’il te met en tête. Puis continue ta lecture, et à côté de chaque question, écris le numéro du chapitre qui y répond. Tu verras combien de temps on accepte d’attendre, et que Stevenson paie ce qu’il doit.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Un chapitre, trois fins",
  "text": "Prends un premier chapitre que tu as écrit, ou un que tu as en tête. Écris-lui trois fins différentes, d’une à trois lignes chacune :\n\n- une où quelqu’un décide quelque chose\n- une où quelque chose de nouveau arrive\n- une où une seule phrase change ce qu’on croyait\n\nSous chacune, écris la question qu’on emporterait dans le chapitre deux. Choisis celle dont tu ne connais pas encore la réponse, si tu l’oses.\n\nTu peux écrire le chapitre comme brouillon sur {{productName}}. Tu es la seule personne à le voir jusqu’à ce que tu le publies.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Écrire un premier chapitre : quoi dire, quoi garder",
  "description": "Comment écrire le premier chapitre d’un roman ou d’une longue histoire : que révéler, où placer le passé, quelle longueur viser et quatre façons de finir.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo escribir el primer capítulo de una novela o historia larga
select pg_temp.publish_guide_translation('your-first-chapter', 'es', $json${
 "title": "Cómo escribir el primer capítulo de una novela o historia larga",
 "summary": "Decide qué cuentas ya, qué guardas para después y dónde paras.",
 "subtitle": "Cuánto explicar, dónde va el pasado, qué extensión darle y cuatro maneras de terminarlo, con el primer capítulo de La isla del tesoro.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "El primer capítulo de una historia larga tiene que hacer tres cosas: darnos a alguien a quien seguir, mostrar que algo empieza a ir mal y dejar una pregunta abierta. No tiene que explicar el mundo, presentar a toda la familia ni revelar el gran problema del libro.\n\nEs una buena noticia, porque seguramente todavía no sabes todo eso. Mucha gente que escribe descubre cómo tendría que haber sido su primer capítulo cuando llega al último, y entonces vuelve y lo cambia.\n\nEsta guía trata de qué poner, qué callarte y dónde parar. Para las primeras líneas, lee antes [Cómo empezar una historia](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Desarma un primer capítulo: La isla del tesoro",
   "body": "En el primer capítulo de [*La isla del tesoro*](/s/treasure-island-tiquoi), de Robert Louis Stevenson, nadie se hace a la mar y nadie encuentra un mapa. Un viejo marinero llega a una posada solitaria y se queda. Jim, el chico que vive allí, lo observa. Esto es lo que Stevenson nos da, y lo que se guarda.\n\n- **Alguien a quien seguir.** Lo cuenta el propio Jim, que tiene miedo y curiosidad a la vez. Nosotros también.\n- **Alguien que no encaja.** El marinero paga con oro, pregunta cada día si ha pasado gente de mar y parece alegrarse cuando le dicen que no.\n- **Un encargo con una advertencia dentro.** Le paga a Jim para que tenga “los ojos bien abiertos por si aparece un marinero con una sola pierna”. No dice por qué.\n- **Un baúl cerrado.** “El gran baúl de marinero que ninguno de nosotros había visto jamás abierto.”\n\nSon al menos tres preguntas: de quién se esconde, qué tiene que ver esa pierna y qué hay en el baúl. Stevenson no contesta ninguna en este capítulo. Tampoco juega con nosotros. Jim no lo sabe, así que Jim no puede contárnoslo.\n\nLa palabra “tesoro” está ya en la primera frase, así que sabemos qué clase de libro es. Podemos esperar, porque sabemos que hay algo que esperar."
  },
  {
   "heading": "¿Qué va en un primer capítulo? Ahora, pronto y después",
   "body": "Sabes mucho más de tu historia que quien la lee, y es tentador entregarlo todo en la primera página. Prueba a ordenarlo. Escribe lo que sabes, un dato por línea, y pregunta en qué momento se echaría de menos.\n\nAquí hay una historia sobre Ada, de 15 años, que arregla relojes en el taller de su madre. Un sábado, un chico trae el reloj con el que enterraron a su abuelo.\n\n- **Ahora.** Trabaja en el taller. Conoce ese reloj. El reloj no debería estar aquí. Sin esto, la escena no se entiende.\n- **Pronto.** Le enseñó su abuelo. Su madre no habla de él. De esto puede ocuparse el capítulo dos, cuando empecemos a hacernos preguntas.\n- **Después.** Cómo consiguió el chico el reloj. Qué hacía su abuelo antes de tener el taller. Esto es la historia, así que no lo gastes en los primeros diez minutos.\n\nEl montón de “después” es el que duele, porque ahí está lo mejor que tienes. Por eso mismo vale la pena esperarlo.\n\nApúntalo todo para no perderlo. En Story Atlas, el plan privado que acompaña a cada historia en {{productName}}, hay una página que se llama “Preguntas e ideas”. Añade cada cosa como una Pregunta, en una línea: *¿Cómo consiguió el chico el reloj?* La página reúne las que siguen abiertas, y así, cuando escribas el capítulo nueve, verás lo que todavía le debes a quien te lee. También sirve una lista en la tapa de un cuaderno.\n\nHay quien revela el final en la primera línea y nos hace leer para averiguar cómo se llegó ahí. Si la tuya es una historia de “cómo”, pasa ese dato de “después” a “ahora” y mira qué ocurre."
  },
  {
   "heading": "El pasado: una frase, justo cuando importa",
   "body": "El pasado es todo lo que ocurrió antes de la primera página. Claro que queremos conocerlo, pero igual que quieres oír hablar de la infancia de alguien: cuando ya hay amistad.\n\nAquí llega demasiado pronto.\n\n> El chico puso el reloj en el mostrador. El abuelo de Ada había abierto el taller cuarenta años antes, después de llegar a la ciudad sin nada. Le había enseñado a Ada a arreglar relojes cuando ella tenía seis. Murió en marzo, y desde entonces su madre llevaba sola el taller.\n\nEl chico sigue ahí de pie. Nos hemos olvidado de él, y quien escribe también.\n\nAhora, el mismo pasado en una frase.\n\n> El chico puso el reloj en el mostrador.\n>\n> Junto al seis había un rasguño. Lo había hecho la propia Ada, a los nueve años, y su abuelo le había dicho que ahora el reloj también era de ella.\n\nAveriguamos que él le enseñó, que era bueno y que ella no puede equivocarse con este reloj. Lo averiguamos porque está mirando el rasguño, y el rasguño importa ahora mismo.\n\nAsí que, cuando un trozo del pasado quiera entrar, busca en la escena la cosa que lo traería a la memoria. Si no la hay, seguramente el pasado puede esperar a una escena que la tenga."
  },
  {
   "heading": "Muestra qué clase de historia será",
   "body": "La gente decide rápido si una historia es para ella, y lo decide por lo que siente. Un primer capítulo es una especie de promesa. Si el capítulo uno es gracioso y el dos es un asesinato, habrá quien piense que lo han engañado, aunque los dos sean buenos.\n\nPuedes hacer la promesa con algo pequeño.\n\n- **Un misterio:** una cosa está en el lugar equivocado, y alguien la ve.\n- **Una historia de amor:** dos personas se fijan la una en la otra, y es un mal momento.\n- **Fantasía:** una sola cosa imposible, tratada como si fuera normal.\n- **Terror:** algo normal, tratado como si no lo fuera.\n- **Una historia de familia:** una comida, y una cosa que nadie menciona.\n\nEl capítulo de Ada podría ser cualquiera de ellas. Si le sonríe al chico mientras le miente, nos imaginamos un libro. Si el reloj vuelve a andar cuando ella lo toca, nos imaginamos otro.\n\nYa sorprenderás a la gente más adelante. Funciona mejor cuando mira atrás y ve que la señal estaba ahí."
  },
  {
   "heading": "Haz entrar a las personas de una en una",
   "body": "Piensa en una fiesta en la que alguien te dice nueve nombres en la puerta. Te acuerdas de uno, y es el de quien derramó algo.\n\nEn un primer capítulo suelen bastar dos o tres personas. Deja que cada una haga algo antes de que llegue la siguiente, y ponles nombre solo a las que volveremos a ver. “Un hombre con un paraguas mojado” puede seguir siendo un hombre con un paraguas mojado.\n\n- **Difícil de retener:** Ruth, la madre de Ada, su tía Lena, su mejor amigo, Pim, y Sol, el hermano de Pim, estaban todos en el taller aquella mañana.\n- **Más fácil:** “¿Sigue ahí ese chico?”, gritó su madre desde el fondo.\n\nLa segunda línea nos da a la madre, dónde está y que está escuchando. Todavía no necesita nombre.\n\nCon los lugares y las palabras inventadas pasa lo mismo. Si tu historia tiene siete reinos, déjanos estar en uno de ellos, en la cocina de alguien, hasta que sepamos dónde está la puerta.\n\nHay grandes libros que empiezan con una multitud. Suelen darnos un solo par de ojos para mirarla."
  },
  {
   "heading": "¿Qué extensión debe tener un primer capítulo?",
   "body": "La suficiente para que cambie una cosa, y no más de lo que se lee de una sentada. Para una historia que se lee en línea, a menudo en el teléfono, entre 1500 y 3000 palabras es cómodo. En las novelas impresas suele ser más. Un capítulo de 600 palabras puede ser perfecto si hace su trabajo.\n\nEl número importa menos que lo que hay dentro. Si el capítulo se hace largo, busca la parte en la que nadie quiere nada. Si queda flojo, muchas veces es porque todo salió bien a la primera, y alguien podría decir que no.\n\n**¿Hace falta un prólogo?** A veces. Un prólogo ayuda cuando hay que saber algo que tu personaje principal no puede saber, como qué enterraron en el jardín hace cien años. Si está para explicar la historia de tu mundo, prueba a empezar por el capítulo uno y mira si alguien pregunta. Siempre puedes volver a ponerlo.\n\n**¿Tiene que estar ya el gran problema?** Solo su sombra. En *La isla del tesoro* los piratas llegan más tarde. En el capítulo uno hay un hombre que mira demasiadas veces hacia el camino."
  },
  {
   "heading": "Cuatro maneras de terminar el primer capítulo",
   "body": "Muchos primeros borradores terminan cuando todos se van a dormir. Es un lugar natural para que paren los personajes, y también para dejar de leer. Prueba a terminar un poco antes, mientras algo sigue en el aire. Aquí tienes cuatro finales para Ada.\n\n- **Con una decisión.** “Estará listo el lunes”, dijo Ada, y escribió en el recibo un nombre que no era el suyo.\n- **Con algo nuevo.** Abrió la tapa trasera del reloj. El rasguño estaba allí. Debajo había un segundo nombre.\n- **Con una frase que cambia lo que creíamos.** “No quiero que lo arregles”, dijo el chico. “Quiero que me digas de quién es.”\n- **Con una calma que no es calma.** Su madre cerró la puerta con llave, apagó la luz y no preguntó por el reloj.\n\nStevenson usa el último. Un médico acaba de decirle al viejo marinero, delante de todos, que lo tiene vigilado. Y el capítulo se cierra así: “el capitán se quedó tranquilo aquella noche, y muchas noches más”. No pasa nada, y no creemos ni por un segundo que haya terminado.\n\nEscribe dos o tres para tu propio capítulo, de una línea o dos cada uno. El bueno suele darte ganas de seguir escribiendo.\n\nNo hace falta dejar a nadie al borde del precipicio. Basta con una pregunta que a quien lee le importe."
  },
  {
   "heading": "Lista de control del primer capítulo: léelo como si no lo conocieras",
   "body": "Deja reposar el capítulo un día, si puedes. Luego léelo una vez de principio a fin sin cambiar nada, y al terminar contesta a esto.\n\n- ¿A quién sigo, y qué quiere hoy?\n- ¿Qué es distinto al final de como era al principio?\n- ¿Qué pregunta me llevo al capítulo dos?\n- ¿Dónde empecé a leer por encima?\n- ¿Qué expliqué que se podía adivinar?\n\nUn “no lo sé” sincero vale más que cinco correcciones pequeñas, porque te enseña dónde trabajar.\n\nLeerlo con otra forma ayuda a verlo con ojos nuevos. En el editor de {{productName}}, “Vista previa” muestra el capítulo como lo verá quien lo lea. Imprimirlo consigue lo mismo.\n\nDespués, suéltalo. En el capítulo cinco conocerás mejor a tus personajes, y podrás volver y cambiar el primero. Cuando publicas capítulo a capítulo, nadie necesita un comienzo perfecto. Lo que hace falta es un segundo capítulo."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo pide tres finales para un mismo primer capítulo. Escribe antes los tuyos, si puedes. En este, el grupo de Nadia da su primer concierto el sábado, y el baterista no contesta al teléfono desde el martes.\n\n**Con una decisión**\n\n> Nadia volvió a mirar el cartel. Cuatro nombres. Sacó un bolígrafo y debajo del último escribió *y artista invitado*.\n\n**Con algo nuevo**\n\n> La madre de él abrió la puerta antes de que Nadia pudiera llamar. “Menos mal”, dijo. “¿Está contigo?”\n\n**Con una frase que cambia lo que creíamos**\n\n> “No está enfermo”, dijo Jo. “Le dije que era el sábado que viene.”\n\nCada uno lleva a un segundo capítulo distinto. Después del primero queremos saber quién es el invitado. Después del segundo nos preocupa el baterista. Después del tercero miramos a Jo.\n\nEl tercero es el que más cuesta, porque ahora Jo tiene que tener un motivo, y te toca encontrarlo. También por eso puede ser el mejor. Para elegir, escribe media página del capítulo dos para cada uno y quédate con el que te sorprenda."
  }
 ],
 "example": {
  "title": "La isla del tesoro",
  "author": "Robert Louis Stevenson",
  "text": "Lee el primer capítulo con un lápiz y apunta cada pregunta que te deje en la cabeza. Luego sigue leyendo, y al lado de cada pregunta escribe el número del capítulo que la contesta. Verás cuánto tiempo aceptamos esperar, y que Stevenson paga lo que debe.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Un capítulo, tres finales",
  "text": "Toma un primer capítulo que hayas escrito, o uno que tengas en la cabeza. Escríbele tres finales distintos, de una a tres líneas cada uno:\n\n- uno en el que alguien decide algo\n- uno en el que entra algo nuevo\n- uno en el que una sola frase cambia lo que creíamos\n\nDebajo de cada uno, escribe la pregunta que nos llevaríamos al capítulo dos. Elige el que tenga una respuesta que todavía no conoces, si te atreves.\n\nPuedes escribir el capítulo como borrador en {{productName}}. Solo tú lo ves hasta que lo publiques.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Escribir el primer capítulo: qué contar y qué guardar",
  "description": "Cómo escribir el primer capítulo de una novela o historia larga: qué revelar, dónde va el pasado, qué extensión darle y cuatro maneras de terminarlo.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come scrivere il primo capitolo di un romanzo o di una storia lunga
select pg_temp.publish_guide_translation('your-first-chapter', 'it', $json${
 "title": "Come scrivere il primo capitolo di un romanzo o di una storia lunga",
 "summary": "Decidi che cosa dire subito, che cosa tenere per dopo e dove fermarti.",
 "subtitle": "Quanto spiegare, dove mettere il passato, quanto farlo lungo e quattro modi per chiuderlo, con il primo capitolo dell’Isola del tesoro.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "Il primo capitolo di una storia lunga deve fare tre cose: darci qualcuno da seguire, mostrare che qualcosa comincia ad andare storto e lasciare aperta una domanda. Non deve spiegare il mondo, presentare tutta la famiglia o rivelare il grande problema del libro.\n\nÈ una buona notizia, perché probabilmente tutto questo non lo sai ancora. Molte persone che scrivono scoprono come avrebbe dovuto essere il primo capitolo quando arrivano all’ultimo, e allora tornano indietro e lo cambiano.\n\nQuesta guida parla di che cosa metterci, che cosa tenere per te e dove fermarti. Per le primissime righe, leggi prima [Come iniziare una storia](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Smonta un primo capitolo: L’isola del tesoro",
   "body": "Nel primo capitolo de [*L’isola del tesoro*](/s/treasure-island-tiquoi) di Robert Louis Stevenson nessuno prende il mare e nessuno trova una mappa. Un vecchio marinaio viene a stare in una locanda solitaria. Jim, il ragazzo che ci vive, lo osserva. Ecco che cosa ci dà Stevenson, e che cosa si tiene.\n\n- **Qualcuno da seguire.** È Jim stesso a raccontare, e ha paura ed è curioso nello stesso momento. Anche noi.\n- **Qualcuno che stona.** Il marinaio paga in oro, chiede ogni giorno se è passata gente di mare e sembra contento quando la risposta è no.\n- **Un incarico con dentro un avvertimento.** Paga Jim perché tenga “gli occhi aperti, casomai arrivasse un marinaio con una gamba sola”. Non dice perché.\n- **Una cassa chiusa.** “La grande cassa da marinaio che nessuno di noi aveva mai visto aperta.”\n\nFanno almeno tre domande: da chi si nasconde, che cosa c’entra quella gamba e che cosa c’è nella cassa? In questo capitolo Stevenson non risponde a nessuna. E nemmeno ci stuzzica. Jim non lo sa, quindi Jim non può dircelo.\n\nLa parola “tesoro” c’è già nella prima frase, quindi sappiamo che tipo di libro è. Possiamo aspettare, perché sappiamo che c’è qualcosa da aspettare."
  },
  {
   "heading": "Che cosa mettere in un primo capitolo? Adesso, presto e dopo",
   "body": "Della tua storia sai molto più di chi la legge, e viene voglia di consegnare tutto a pagina uno. Prova invece a dividere. Scrivi quello che sai, una cosa per riga, e chiediti quando se ne sentirebbe la mancanza.\n\nEcco una storia su Ada, 15 anni, che ripara orologi nella bottega della madre. Un sabato un ragazzo porta l’orologio con cui hanno sepolto suo nonno.\n\n- **Adesso.** Lavora nella bottega. Conosce quell’orologio. L’orologio non dovrebbe essere lì. Senza questo, la scena non ha senso.\n- **Presto.** Le ha insegnato il nonno. Sua madre non parla di lui. Di questo può occuparsi il capitolo due, quando cominciamo a farci domande.\n- **Dopo.** Come ha avuto l’orologio il ragazzo. Che cosa faceva il nonno prima di avere la bottega. Questa è la storia, quindi non sprecarla nei primi dieci minuti.\n\nÈ il mucchio del “dopo” quello che fa male, perché lì ci sono le cose migliori che hai. Proprio per questo vale la pena aspettarle.\n\nScrivile, così non le perdi. In Story Atlas, il piano privato che accompagna ogni storia su {{productName}}, c’è una pagina che si chiama “Domande e idee”. Aggiungi ogni cosa come una Domanda, in una riga: *Come ha avuto l’orologio il ragazzo?* La pagina tiene insieme quelle ancora aperte, e quando scrivi il capitolo nove vedi che cosa devi ancora a chi ti legge. Va bene anche un elenco all’interno della copertina di un quaderno.\n\nC’è chi svela il finale nella prima riga e ci fa leggere per scoprire come ci si è arrivati. Se la tua è una storia di “come”, sposta quel fatto da “dopo” ad “adesso” e guarda che cosa succede."
  },
  {
   "heading": "Il passato: una frase, nel momento in cui conta",
   "body": "Il passato è tutto quello che è successo prima di pagina uno. Chi legge vuole conoscerlo, ma come tu vuoi sentire dell’infanzia di qualcuno: dopo che siete diventati amici.\n\nQui arriva troppo presto.\n\n> Il ragazzo mise l’orologio sul banco. Il nonno di Ada aveva aperto la bottega quarant’anni prima, dopo essere arrivato in città senza niente. Aveva insegnato ad Ada a riparare orologi quando lei aveva sei anni. Era morto a marzo, e da allora sua madre mandava avanti la bottega da sola.\n\nIl ragazzo è ancora lì in piedi. Ce lo siamo dimenticato noi, e anche chi scrive.\n\nAdesso lo stesso passato, in una frase.\n\n> Il ragazzo mise l’orologio sul banco.\n>\n> Accanto al sei c’era un graffio. L’aveva fatto proprio Ada, a nove anni, e il nonno le aveva detto che adesso l’orologio era anche suo.\n\nScopriamo che è stato lui a insegnarle, che era buono e che lei non può sbagliarsi su quell’orologio. Lo scopriamo perché sta guardando il graffio, e il graffio conta proprio adesso.\n\nPerciò, quando un pezzo di passato vuole entrare, cerca nella scena la cosa che lo farebbe tornare in mente. Se non c’è, il passato può probabilmente aspettare una scena in cui c’è."
  },
  {
   "heading": "Mostra che tipo di storia sarà",
   "body": "Chi legge decide in fretta se una storia fa al caso suo, e lo decide a sensazione. Un primo capitolo è una specie di promessa. Se il capitolo uno è divertente e il due è un omicidio, qualcuno penserà di essere stato ingannato, anche se sono belli tutti e due.\n\nPuoi fare la promessa con qualcosa di piccolo.\n\n- **Un giallo:** una cosa è nel posto sbagliato, e qualcuno la vede.\n- **Una storia d’amore:** due persone si notano, ed è il momento meno adatto.\n- **Un fantasy:** una sola cosa impossibile, trattata come se fosse normale.\n- **Un horror:** qualcosa di normale, trattato come se non lo fosse.\n- **Una storia di famiglia:** un pranzo, e una cosa di cui nessuno parla.\n\nIl capitolo di Ada potrebbe essere una qualunque di queste. Se sorride al ragazzo mentre gli mente, ci aspettiamo un certo libro. Se l’orologio riparte quando lei lo tocca, ce ne aspettiamo un altro.\n\nPotrai sorprendere più avanti. Funziona meglio quando ci si guarda indietro e si vede che il segno c’era."
  },
  {
   "heading": "Fai entrare le persone una alla volta",
   "body": "Pensa a una festa in cui qualcuno ti dice nove nomi sulla porta. Te ne ricordi uno, ed è quello di chi ha rovesciato qualcosa.\n\nIn un primo capitolo di solito bastano due o tre persone. Lascia che ognuna faccia qualcosa prima che arrivi la prossima, e dai un nome solo a quelle che incontreremo ancora. “Un uomo con l’ombrello bagnato” può restare un uomo con l’ombrello bagnato.\n\n- **Difficile da ricordare:** Ruth, la madre di Ada, sua zia Lena, il suo migliore amico Pim e Sol, il fratello di Pim, erano tutti nella bottega quella mattina.\n- **Più facile:** “È ancora lì quel ragazzo?”, gridò sua madre dal retro.\n\nLa seconda riga ci dà la madre, dov’è e il fatto che sta ascoltando. Non le serve ancora un nome.\n\nLo stesso vale per i luoghi e le parole inventate. Se la tua storia ha sette regni, lasciaci stare in uno solo, nella cucina di qualcuno, finché non sappiamo dov’è la porta.\n\nCi sono grandi libri che cominciano con una folla. Di solito ci danno un solo paio d’occhi con cui guardarla."
  },
  {
   "heading": "Quanto dev’essere lungo un primo capitolo?",
   "body": "Abbastanza lungo perché cambi una cosa, e abbastanza corto da leggerlo in una volta. Per una storia che si legge online, spesso sul telefono, da 1.500 a 3.000 parole è una misura comoda. Nei romanzi stampati spesso è di più. Un capitolo di 600 parole può essere perfetto, se fa il suo lavoro.\n\nIl numero conta meno di quello che c’è dentro. Se il capitolo sembra lungo, cerca la parte in cui nessuno vuole niente. Se sembra esile, spesso è perché è andato tutto liscio, e qualcuno potrebbe dire di no.\n\n**Serve un prologo?** A volte. Un prologo aiuta quando bisogna sapere una cosa che il personaggio principale non può sapere, per esempio che cosa è stato sepolto in giardino cent’anni fa. Se serve a spiegare la storia del tuo mondo, prova a cominciare dal capitolo uno e guarda se qualcuno fa domande. Puoi sempre rimetterlo.\n\n**Il grande problema dev’esserci già?** Solo la sua ombra. Nell’*Isola del tesoro* i pirati arrivano più tardi. Nel capitolo uno c’è un uomo che guarda troppo spesso verso la strada."
  },
  {
   "heading": "Quattro modi per chiudere il primo capitolo",
   "body": "Molte prime bozze finiscono quando vanno tutti a dormire. È un punto naturale in cui fermarsi per i personaggi, e anche per chi legge. Prova a chiudere un po’ prima, mentre qualcosa è ancora nell’aria. Ecco quattro finali per Ada.\n\n- **Con una decisione.** “Sarà pronto lunedì”, disse Ada, e sulla ricevuta scrisse un nome che non era il suo.\n- **Con qualcosa di nuovo.** Aprì il retro dell’orologio. Il graffio c’era. Sotto c’era un secondo nome.\n- **Con una battuta che cambia quello che credevamo.** “Non voglio che lo ripari”, disse il ragazzo. “Voglio che tu mi dica di chi è.”\n- **Con una calma che non è calma.** Sua madre chiuse la porta a chiave, spense la luce e non chiese niente dell’orologio.\n\nStevenson usa l’ultimo. Un medico ha appena detto al vecchio marinaio, davanti a tutti, che lo tiene d’occhio. Poi il capitolo si chiude così: “il capitano se ne stette buono quella sera, e per molte sere a venire”. Non succede niente, e non crediamo neanche per un secondo che sia finita.\n\nScrivine due o tre per il tuo capitolo, una riga o due ciascuno. Quello giusto di solito ti fa venire voglia di continuare a scrivere.\n\nNon serve lasciare nessuno sull’orlo del precipizio. Basta una domanda a cui chi legge tiene."
  },
  {
   "heading": "Lista di controllo: leggi il primo capitolo da estraneo",
   "body": "Lascia riposare il capitolo un giorno, se puoi. Poi leggilo una volta dall’inizio alla fine senza cambiare niente, e alla fine rispondi a queste domande.\n\n- Chi sto seguendo, e che cosa vuole oggi?\n- Che cosa è diverso alla fine rispetto all’inizio?\n- Quale domanda mi porto nel capitolo due?\n- Dove ho cominciato a saltare le righe?\n- Che cosa ho spiegato che si poteva indovinare?\n\nUn “non lo so” sincero vale più di cinque piccole correzioni, perché ti fa vedere dove lavorare.\n\nLeggerlo in un’altra forma aiuta a vederlo con occhi nuovi. Nell’editor di {{productName}}, “Anteprima” mostra il capitolo come lo vedrà chi lo legge. Stamparlo fa lo stesso effetto.\n\nPoi lascialo andare. Al capitolo cinque conoscerai meglio i tuoi personaggi, e potrai tornare a cambiare il primo. Quando pubblichi un capitolo alla volta, a chi ti legge non serve un inizio perfetto. Serve un secondo capitolo."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto chiede tre finali per uno stesso primo capitolo. Scrivi prima i tuoi, se puoi. Qui il gruppo di Nadia fa il suo primo concerto sabato, e il batterista non risponde al telefono da martedì.\n\n**Con una decisione**\n\n> Nadia guardò di nuovo la locandina. Quattro nomi. Tirò fuori una penna e sotto l’ultimo scrisse *e un ospite*.\n\n**Con qualcosa di nuovo**\n\n> La madre di lui aprì la porta prima che Nadia potesse bussare. “Meno male”, disse. “È con te?”\n\n**Con una battuta che cambia quello che credevamo**\n\n> “Non è malato”, disse Jo. “Gli ho detto io che era sabato prossimo.”\n\nOgnuno porta a un secondo capitolo diverso. Dopo il primo vogliamo sapere chi è l’ospite. Dopo il secondo siamo in pensiero per il batterista. Dopo il terzo guardiamo Jo.\n\nIl terzo costa più di tutti, perché adesso Jo deve avere un motivo, e tocca a te trovarlo. Anche per questo potrebbe essere il migliore. Per scegliere, scrivi mezza pagina del capitolo due per ciascuno e tieni quello che ti sorprende."
  }
 ],
 "example": {
  "title": "L’isola del tesoro",
  "author": "Robert Louis Stevenson",
  "text": "Leggi il primo capitolo con una matita e scrivi ogni domanda che ti mette in testa. Poi continua a leggere, e accanto a ogni domanda scrivi il numero del capitolo che le risponde. Vedrai per quanto tempo siamo disposti ad aspettare, e che Stevenson paga quello che deve.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Un capitolo, tre finali",
  "text": "Prendi un primo capitolo che hai scritto, o uno che hai in testa. Scrivi tre finali diversi, da una a tre righe ciascuno:\n\n- uno in cui qualcuno decide qualcosa\n- uno in cui entra qualcosa di nuovo\n- uno in cui una sola frase cambia quello che credevamo\n\nSotto ognuno scrivi la domanda che ci porteremmo nel capitolo due. Scegli quello di cui non sai ancora la risposta, se hai coraggio.\n\nPuoi scrivere il capitolo come bozza su {{productName}}. Lo vedi solo tu finché non lo pubblichi.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Scrivere il primo capitolo: che cosa dire e che cosa tenere",
  "description": "Come scrivere il primo capitolo di un romanzo o di una storia lunga: che cosa rivelare, dove mettere il passato, quanto farlo lungo e quattro finali.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como escrever o primeiro capítulo de um romance ou história longa
select pg_temp.publish_guide_translation('your-first-chapter', 'pt', $json${
 "title": "Como escrever o primeiro capítulo de um romance ou história longa",
 "summary": "Decida o que contar já, o que guardar para depois e onde parar.",
 "subtitle": "Quanto explicar, onde fica o passado, que tamanho dar e quatro jeitos de terminar, com o primeiro capítulo de A ilha do tesouro.",
 "area": "start",
 "level": "first_steps",
 "order": 4,
 "minutes": 12,
 "intro": "O primeiro capítulo de uma história mais longa precisa fazer três coisas: dar a quem lê alguém para acompanhar, mostrar que alguma coisa começa a dar errado e deixar uma pergunta aberta. Ele não precisa explicar o mundo, apresentar a família inteira nem revelar o grande problema do livro.\n\nÉ uma boa notícia, porque provavelmente você ainda não sabe tudo isso. Muita gente que escreve só descobre como o primeiro capítulo deveria ter sido quando chega ao último, e então volta e muda.\n\nEste guia é sobre o que pôr, o que segurar e onde parar. Para as primeiras linhas, leia antes [Como começar uma história](/guides/start/how-to-start-a-story).",
 "steps": [
  {
   "heading": "Desmonte um primeiro capítulo: A ilha do tesouro",
   "body": "No primeiro capítulo de [*A ilha do tesouro*](/s/treasure-island-tiquoi), de Robert Louis Stevenson, ninguém vai para o mar e ninguém acha um mapa. Um velho marinheiro vem se hospedar numa estalagem isolada. Jim, o menino que mora lá, o observa. Aqui está o que Stevenson nos dá, e o que ele guarda.\n\n- **Alguém para acompanhar.** É o próprio Jim quem conta, e ele está com medo e curioso ao mesmo tempo. Nós também.\n- **Alguém que não combina com o lugar.** O marinheiro paga com ouro, pergunta todo dia se passou gente do mar e parece contente quando a resposta é não.\n- **Uma tarefa com um aviso dentro.** Ele paga Jim para ficar “de olho aberto, caso apareça um marinheiro de uma perna só”. Não diz por quê.\n- **Uma arca trancada.** “A grande arca de marinheiro que nenhum de nós jamais tinha visto aberta.”\n\nSão pelo menos três perguntas: de quem ele se esconde, o que essa perna tem a ver com isso e o que há na arca? Stevenson não responde a nenhuma neste capítulo. Também não fica provocando. Jim não sabe, então Jim não pode nos contar.\n\nA palavra “tesouro” já está na primeira frase, então sabemos que tipo de livro é este. Podemos esperar, porque sabemos que há algo para esperar."
  },
  {
   "heading": "O que pôr num primeiro capítulo? Agora, logo e depois",
   "body": "Você sabe muito mais sobre a sua história do que quem lê, e dá vontade de entregar tudo na página um. Experimente separar. Escreva o que você sabe, um fato por linha, e pergunte quando ele faria falta.\n\nAqui está uma história sobre Ada, de 15 anos, que conserta relógios na oficina da mãe. Num sábado, um menino traz o relógio com que o avô dela foi enterrado.\n\n- **Agora.** Ela trabalha na oficina. Ela conhece esse relógio. Ele não deveria estar ali. Sem isso, a cena não faz sentido.\n- **Logo.** Foi o avô que a ensinou. A mãe não fala dele. O capítulo dois pode cuidar disso, quando começamos a fazer perguntas.\n- **Depois.** Como o menino conseguiu o relógio. O que o avô fazia antes de ter a oficina. Isso é a história, então não gaste nos primeiros dez minutos.\n\nA pilha do “depois” é a que dói, porque ali está o melhor que você tem. É por isso mesmo que vale a pena esperar.\n\nAnote tudo para não perder. No Story Atlas, o plano privado que acompanha cada história no {{productName}}, há uma página chamada “Perguntas e ideias”. Acrescente cada coisa como uma Pergunta, numa linha: *Como o menino conseguiu o relógio?* A página reúne as que continuam abertas, e assim, quando estiver escrevendo o capítulo nove, você vê o que ainda deve a quem lê. Uma lista na parte de dentro da capa de um caderno também serve.\n\nHá quem revele o final na primeira linha e nos faça ler para descobrir como se chegou lá. Se a sua é uma história de “como”, passe esse fato de “depois” para “agora” e veja o que acontece."
  },
  {
   "heading": "O passado: uma frase, na hora em que importa",
   "body": "O passado é tudo o que aconteceu antes da página um. Quem lê quer conhecê-lo, sim, mas do jeito que você quer ouvir sobre a infância de alguém: depois que já existe amizade.\n\nAqui ele chega cedo demais.\n\n> O menino pôs o relógio no balcão. O avô de Ada tinha aberto a oficina quarenta anos antes, depois de chegar à cidade sem nada. Tinha ensinado Ada a consertar relógios quando ela tinha seis anos. Morreu em março, e desde então a mãe cuidava sozinha da oficina.\n\nO menino continua ali parado. Nós o esquecemos, e quem escreveu também.\n\nAgora o mesmo passado, numa frase.\n\n> O menino pôs o relógio no balcão.\n>\n> Havia um risco ao lado do seis. A própria Ada o tinha feito, aos nove anos, e o avô tinha dito que agora o relógio também era dela.\n\nDescobrimos que ele a ensinou, que era bondoso e que ela não pode estar enganada sobre esse relógio. Descobrimos porque ela está olhando para o risco, e o risco importa neste instante.\n\nEntão, quando um pedaço do passado quiser entrar, procure na cena a coisa que o traria à memória. Se não houver nenhuma, o passado provavelmente pode esperar por uma cena que tenha."
  },
  {
   "heading": "Mostre que tipo de história vai ser",
   "body": "Quem lê decide depressa se uma história é do seu gosto, e decide pelo que sente. Um primeiro capítulo faz uma espécie de promessa. Se o capítulo um é engraçado e o dois é um assassinato, algumas pessoas vão achar que foram enganadas, mesmo que os dois sejam bons.\n\nDá para fazer a promessa com algo pequeno.\n\n- **Um mistério:** uma coisa está no lugar errado, e alguém vê.\n- **Uma história de amor:** duas pessoas reparam uma na outra, e a hora não é boa.\n- **Fantasia:** uma única coisa impossível, tratada como se fosse normal.\n- **Terror:** uma coisa normal, tratada como se não fosse.\n- **Uma história de família:** uma refeição, e uma coisa que ninguém menciona.\n\nO capítulo de Ada pode ser qualquer uma delas. Se ela sorri para o menino enquanto mente para ele, a gente imagina um livro. Se o relógio volta a andar quando ela o toca, imagina outro.\n\nVocê pode surpreender as pessoas mais tarde. Funciona melhor quando elas olham para trás e veem que o sinal estava ali."
  },
  {
   "heading": "Traga uma pessoa de cada vez",
   "body": "Pense numa festa em que alguém diz nove nomes para você na porta. Você se lembra de um, e é o da pessoa que derrubou alguma coisa.\n\nNum primeiro capítulo, duas ou três pessoas costumam bastar. Deixe cada uma fazer algo antes que a próxima chegue, e dê nome só àquelas que vamos encontrar de novo. “Um homem com um guarda-chuva molhado” pode continuar sendo um homem com um guarda-chuva molhado.\n\n- **Difícil de guardar:** Ruth, a mãe de Ada, a tia Lena, o melhor amigo, Pim, e Sol, o irmão de Pim, estavam todos na oficina naquela manhã.\n- **Mais fácil:** “Esse menino ainda está aí?”, gritou a mãe lá de trás.\n\nA segunda linha nos dá a mãe, onde ela está e que ela está escutando. Ainda não precisa de nome.\n\nCom lugares e palavras inventadas é igual. Se a sua história tem sete reinos, deixe a gente ficar num deles, na cozinha de alguém, até saber onde fica a porta.\n\nHá grandes livros que começam com uma multidão. Eles costumam nos dar um só par de olhos para olhar para ela."
  },
  {
   "heading": "Que tamanho deve ter um primeiro capítulo?",
   "body": "Longo o bastante para uma coisa mudar, e curto o bastante para ser lido de uma vez. Para uma história que se lê online, muitas vezes no celular, de 1.500 a 3.000 palavras é confortável. Nos romances impressos costuma ser mais. Um capítulo de 600 palavras pode ser perfeito, se fizer o seu trabalho.\n\nO número importa menos do que o que está dentro. Se o capítulo parecer comprido, procure a parte em que ninguém quer nada. Se parecer ralo, muitas vezes é porque tudo correu bem, e alguém poderia dizer não.\n\n**Precisa de prólogo?** Às vezes. Um prólogo ajuda quando é preciso saber algo que o seu personagem principal não pode saber, como o que foi enterrado no jardim há cem anos. Se ele existe para explicar a história do seu mundo, experimente começar pelo capítulo um e veja se alguém pergunta. Sempre dá para pôr de volta.\n\n**O grande problema já precisa estar lá?** Só a sombra dele. Em *A ilha do tesouro*, os piratas chegam mais tarde. No capítulo um há um homem que olha vezes demais para a estrada."
  },
  {
   "heading": "Quatro jeitos de terminar o primeiro capítulo",
   "body": "Muitos primeiros rascunhos terminam quando todo mundo vai dormir. É um lugar natural para os personagens pararem, e para quem lê também. Experimente terminar um pouco antes, enquanto alguma coisa ainda está no ar. Aqui estão quatro finais para Ada.\n\n- **Numa decisão.** “Fica pronto na segunda”, disse Ada, e escreveu no recibo um nome que não era o dela.\n- **Em algo novo.** Ela abriu a parte de trás do relógio. O risco estava lá. Embaixo dele havia um segundo nome.\n- **Numa fala que muda o que pensávamos.** “Não quero que você conserte”, disse o menino. “Quero que me diga de quem é.”\n- **Num silêncio que não é calmo.** A mãe trancou a porta, apagou a luz e não perguntou do relógio.\n\nStevenson usa o último. Um médico acabou de dizer ao velho marinheiro, na frente de todos, que está de olho nele. Então o capítulo se fecha assim: “o capitão ficou quieto naquela noite, e por muitas noites ainda”. Nada acontece, e não acreditamos nem por um segundo que acabou.\n\nEscreva dois ou três para o seu capítulo, uma linha ou duas cada. O certo costuma dar vontade de continuar escrevendo.\n\nVocê não precisa deixar ninguém à beira do precipício. Basta uma pergunta que importe para quem lê."
  },
  {
   "heading": "Lista para conferir: leia o primeiro capítulo como se não o conhecesse",
   "body": "Deixe o capítulo descansar um dia, se puder. Depois leia uma vez do começo ao fim sem mudar nada, e só então responda a isto.\n\n- Quem estou acompanhando, e o que essa pessoa quer hoje?\n- O que está diferente no fim em relação ao começo?\n- Que pergunta levo comigo para o capítulo dois?\n- Onde comecei a pular linhas?\n- O que expliquei que dava para adivinhar?\n\nUm “não sei” sincero vale mais do que cinco pequenas correções, porque mostra onde trabalhar.\n\nLer o texto em outro formato ajuda a vê-lo com olhos novos. No editor do {{productName}}, “Prévia” mostra o capítulo como ele vai aparecer para quem lê. Imprimir tem o mesmo efeito.\n\nDepois, deixe-o ir. No capítulo cinco você já vai conhecer melhor os seus personagens, e pode voltar e mudar o primeiro. Quando você publica capítulo por capítulo, quem lê não precisa de um começo perfeito. Precisa de um segundo capítulo."
  },
  {
   "heading": "Uma resposta possível ao exercício",
   "body": "O exercício abaixo pede três finais para um mesmo primeiro capítulo. Escreva os seus primeiro, se puder. Neste, a banda de Nadia faz o primeiro show no sábado, e o baterista não atende o telefone desde terça.\n\n**Numa decisão**\n\n> Nadia olhou de novo para o cartaz. Quatro nomes. Tirou uma caneta e, embaixo do último, escreveu *e convidado*.\n\n**Em algo novo**\n\n> A mãe dele abriu a porta antes que Nadia pudesse bater. “Graças a Deus”, disse ela. “Ele está com você?”\n\n**Numa fala que muda o que pensávamos**\n\n> “Ele não está doente”, disse Jo. “Eu falei para ele que era no outro sábado.”\n\nCada um leva a um segundo capítulo diferente. Depois do primeiro, queremos saber quem é o convidado. Depois do segundo, estamos preocupados com o baterista. Depois do terceiro, estamos olhando para Jo.\n\nO terceiro é o que custa mais, porque agora Jo precisa ter um motivo, e é você quem tem de encontrá-lo. Também por isso pode ser o melhor. Para escolher, escreva meia página do capítulo dois para cada um e fique com o que surpreender você."
  }
 ],
 "example": {
  "title": "A ilha do tesouro",
  "author": "Robert Louis Stevenson",
  "text": "Leia o primeiro capítulo com um lápis e anote cada pergunta que ele puser na sua cabeça. Depois continue lendo e, ao lado de cada pergunta, escreva o número do capítulo que a responde. Você vai ver quanto tempo aceitamos esperar, e que Stevenson paga o que deve.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Um capítulo, três finais",
  "text": "Pegue um primeiro capítulo que você escreveu, ou um que está na sua cabeça. Escreva três finais diferentes para ele, de uma a três linhas cada:\n\n- um em que alguém decide alguma coisa\n- um em que entra algo novo\n- um em que uma única frase muda o que pensávamos\n\nEmbaixo de cada um, escreva a pergunta que levaríamos para o capítulo dois. Escolha aquele cuja resposta você ainda não sabe, se tiver coragem.\n\nVocê pode escrever o capítulo como rascunho no {{productName}}. Só você o vê até publicar.",
  "minutes": 15
 },
 "related": [
  "how-to-start-a-story",
  "hooks-at-the-end-of-a-chapter",
  "writing-in-chapters"
 ],
 "author": "robert",
 "picks": [
  "write"
 ],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Escrever o primeiro capítulo: o que contar e o que guardar",
  "description": "Como escrever o primeiro capítulo de um romance ou de uma história longa: o que revelar, onde fica o passado, que tamanho dar e quatro jeitos de terminar.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Structura în trei acte: cum construiești o poveste în trei părți
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'ro', $json${
 "title": "Structura în trei acte: cum construiești o poveste în trei părți",
 "summary": "Cinci fraze, două cotituri și un mod de a repara un mijloc care trenează.",
 "subtitle": "Cum e construit Vrăjitorul din Oz, o poveste plănuită în cinci fraze și un mijloc care trenează, reparat pas cu pas.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "Structura în trei acte împarte o poveste în început, mijloc și sfârșit. În actul întâi, ceva strică viața obișnuită a cuiva. În actul doi, personajul încearcă să repare lucrurile și îi e din ce în ce mai greu. În actul trei dă piept cu partea cea mai grea și aflăm cum se termină.\n\nForma asta o știi deja. Așa îți povestesc oamenii la cină despre un drum îngrozitor. Nu i-a învățat nimeni.\n\nScriitorii o folosesc mai ales în două momente: înainte să înceapă, ca să vadă dacă au destulă poveste, și când se blochează, ca să afle unde s-a lăsat moale. Dacă azi n-ai niciuna dintre problemele astea, scrie mai departe și întoarce-te când o ai.",
 "steps": [
  {
   "heading": "Vezi cele trei acte în Vrăjitorul din Oz",
   "body": "În [*Vrăjitorul din Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) de L. Frank Baum părțile se văd ușor, pentru că Dorothy vrea același lucru de la început până la sfârșit. Vrea acasă.\n\n- **Actul întâi.** Dorothy trăiește la o fermă cenușie din Kansas. Un ciclon ridică toată casa și o lasă într-o țară ciudată.\n- **Prima cotitură.** Află că Vrăjitorul ar putea s-o trimită acasă. Își pune pantofii de argint și pornește să-l caute.\n- **Actul doi.** Pe drum întâlnește prieteni și primejdii. Ajunge la Vrăjitor, iar el nu ajută pe degeaba. „Omoar-o pe Vrăjitoarea cea Rea din Apus”, îi spune.\n- **A doua cotitură.** O face, aproape din greșeală, și se întoarce după răsplată. Vrăjitorul e un om obișnuit, fără pic de magie.\n- **Actul trei.** A făcut tot ce i s-a cerut și tot n-a ajuns acasă. Trebuie să găsească altă cale, și se dovedește că o poartă în picioare din actul întâi.\n\nCele două cotituri duc greul. După fiecare, la planul vechi nu te mai poți întoarce. Dacă plănuiești doar două lucruri din povestea ta, plănuiește-le pe astea."
  },
  {
   "heading": "Părțile nu trebuie să fie egale",
   "body": "O să citești des că actul întâi e un sfert din poveste, actul doi e jumătate, iar actul trei e ultimul sfert. Pentru un film, e un reper bun. Acum numără capitolele din Oz.\n\nCartea are 24. Dorothy pornește la drum în capitolul trei. Până la capitolul doisprezece Vrăjitoarea a dispărut, iar adevărul despre Vrăjitor iese la iveală în capitolul cincisprezece. Mai rămân nouă capitole, cu un balon, o nouă călătorie și o țară făcută din porțelan.\n\nDupă cifrele obișnuite, finalul e mult prea lung. Copiii îl cer la culcare de mai bine de o sută de ani.\n\nAșa că folosește cifrele ca pe o întrebare. Dacă actul întâi îți ia jumătate de carte, întreabă-te ce așteaptă cititorii. Dacă ai un răspuns bun, las-o așa. Dacă observi că tot te pregăteai, știi ce ai de tăiat."
  },
  {
   "heading": "Cum scrii firul poveștii în cinci fraze",
   "body": "Uite o poveste despre Vlad, 16 ani, care livrează pâine cu bicicleta. Are nevoie de câte o frază pentru fiecare act și de câte una pentru fiecare cotitură.\n\n1. **Actul întâi:** Vlad a vândut pe ascuns chitara fratelui său și, într-o dimineață, o vede în vitrina unui magazin.\n2. **Prima cotitură:** Fratele sună să spună că vine acasă vineri, așa că Vlad se hotărăște s-o cumpere înapoi.\n3. **Actul doi:** Ia tot mai mult de lucru ca să strângă banii și nu poate spune nimănui de ce.\n4. **A doua cotitură:** Joi are banii, iar chitara nu mai e în vitrină.\n5. **Actul trei:** Fratele intră pe ușă, iar Vlad n-are în mâini decât adevărul.\n\nCitește-ți cele cinci fraze și caută lucrurile astea.\n\n- **Fraza a doua pune pe cineva în mișcare?** Dacă aduce doar o veste, întreabă ce face omul cu ea.\n- **Fraza a patra e mai rea decât a doua?** Ar trebui să coste mai mult.\n- **Fraza a cincea îi răspunde primei?** Am început cu un secret, deci finalul trebuie să facă ceva cu secretul.\n\nDurează zece minute, și e mult mai ușor să arunci o frază decât o sută de pagini."
  },
  {
   "heading": "Actul întâi: strică ceva",
   "body": "Actul întâi ne arată o viață și apoi o strică. Scriitorii numesc momentul ăsta incident declanșator. Viața de dinainte contează, fiindcă nu ne poate lipsi ceva ce n-am văzut. Nu trebuie însă să țină mult. O pagină cu Vlad pe bicicletă, făcându-le cu mâna oamenilor care țin la el, ajunge ca să știm ce ar putea pierde.\n\nPoate fi ceva mic. O scrisoare, un coleg nou, un preț într-o vitrină. Trebuie doar să fie un lucru peste care omul acesta nu poate trece.\n\nUrmează partea peste care sar multe prime ciorne: personajul hotărăște. Ciclonul i s-a întâmplat lui Dorothy, dar drumul l-a ales ea. Dacă personajului tău doar i se întâmplă lucruri, cititorii încep să se simtă ca niște pasageri.\n\nO verificare bună e să termini fraza asta: *De acum nu mai e posibil să...* Pentru Vlad, nu mai e posibil să spere că nu va afla nimeni, niciodată. Acolo se încheie actul întâi."
  },
  {
   "heading": "Actul doi: schimbă „și apoi” cu „așa că” și „dar”",
   "body": "La mijloc obosesc cele mai multe povești și există un mod simplu de a vedea de ce. Spune-o cu voce tare și ascultă cuvintele mici dintre întâmplări.\n\n> Vlad ia o tură în plus, **și apoi** ajută la piață, **și apoi** spală duba brutarului.\n\nOrdinea ar putea fi oricare. Ai putea pierde una și n-ar observa nimeni. Acum leagă-le.\n\n> Vlad ia o tură în plus, **așa că** întârzie la școală, **dar** profesoara îl întreabă doar dacă e totul bine acasă, **așa că** acum a mințit-o și pe ea. **Dar** ea îi sună mama.\n\nFiecare lucru îl provoacă pe următorul, iar la capătul rândului Vlad e mai încurcat decât la început. Asta înseamnă, de fapt, „acțiunea crește”.\n\nÎncearcă și cu mijlocul tău. Scrie câte un rând scurt pentru fiecare scenă și pune între ele *așa că*, *dar* sau *și apoi*. Câțiva „și apoi” sunt în regulă, iar uneori o scenă liniștită e exact ce ne trebuie. Patru la rând îți arată, de obicei, locul în care cititorii lasă cartea din mână."
  },
  {
   "heading": "Repară un mijloc care trenează",
   "body": "Să zicem că ai legat totul și mijlocul tot trenează. De multe ori, povestea pune prea mult timp aceeași întrebare. *O să facă rost de bani?* e o întrebare bună pentru trei capitole. Pe la al șaselea vrem alta.\n\nAșa că lasă să se întâmple, pe la jumătate, ceva ce nu mai poate fi întors și care schimbă întrebarea. Asta e cotitura de la mijloc.\n\n- **Înainte:** Miercuri, lui Vlad îi mai lipsesc 200 de lei. Își găsește încă o treabă.\n- **După:** Miercuri, Vlad trece pe lângă magazin și vitrina e goală. Proprietara spune că un tânăr a cumpărat chitara acum o oră. Tânărul știa de abțibildul de pe spate.\n\nFratele lui e deja în oraș. Are chitara, știe tot și n-a scos o vorbă. Întrebarea nu mai e *o să facă rost de bani?* Acum e *ce așteaptă fratele lui?* Tot ce am citit până aici arată altfel.\n\nSchimbarea a mutat și planul. Vitrina goală a venit cu o zi mai devreme, iar a doua cotitură e acum clipa în care Vlad își vede fratele peste drum. E normal. Un plan e făcut ca să fie mutat.\n\nCa s-o găsești pe a ta, scrie lucrurile de care personajul tău e sigur. Apoi fă ca unul dintre ele să nu mai fie adevărat."
  },
  {
   "heading": "Actul trei: fă-l să plătească pentru răspuns",
   "body": "În actul trei, căile ușoare s-au terminat. A rămas lucrul de care personajul tău fuge de la început. Pentru Vlad e o singură frază sinceră.\n\nDouă lucruri ajută un final.\n\n- **Costă ceva.** Dacă fratele zice „Știam de mult, stai liniștit” înainte ca Vlad să deschidă gura, Vlad scapă ieftin, și povestea la fel.\n- **Crește din ce am văzut.** Pantofii de argint merg fiindcă Dorothy i-a purtat toată cartea. Dacă la sfârșit ar fi apărut un străin cu un covor fermecat, ne-am fi simțit păcăliți.\n\nAșa că, după ce îți știi finalul, întoarce-te și lasă ceva din el în actul întâi. Poate fi foarte mic. Dacă frații vor vorbi pe scări, arată-ne scările din timp.\n\nDupă clipa cea mai grea, numită punct culminant, te poți opri destul de repede. Baum ne dă un ultim capitol de câteva rânduri. Mătușa Em udă verzele, ridică ochii și Dorothy e acasă."
  },
  {
   "heading": "Întinde capitolele și uită-te la formă",
   "body": "Până acum ai lucrat cu fraze. Când ai capitole sau o listă de capitole, pune-l pe fiecare pe câte un cartonaș și întinde cartonașele pe trei coloane. Vezi lucruri pe care nu le vezi într-un document lung.\n\n- O coloană cu două cartonașe lângă una cu paisprezece.\n- Trei cartonașe la rând cu aceiași oameni în aceeași cameră.\n- O cotitură despre care ai fi jurat că ai scris-o, și niciun cartonaș pentru ea.\n\nPe {{productName}} poți face asta în Atlasul poveștii, planul privat pe care îl are fiecare poveste. Deschide Firul poveștii, care pornește cu vederea Panou, și alege „Adaugă act” de trei ori. Capitolele tale așteaptă la „Fără act”, iar tu îl muți pe fiecare la locul lui. Poți da nume actelor, și ajută să le numești după ce se întâmplă: „Ascunde”, „Fuge”, „Spune”. Dacă nu găsești un nume pentru actul doi, poate de aceea pare lent.\n\nCând muți acolo un capitol, îi schimbi și locul în poveste, așa că, dacă un capitol e deja publicat, primești mai întâi o întrebare. Merge la fel de bine și o masă cu câteva cartonașe, atâta timp cât nu deschide nimeni geamul."
  },
  {
   "heading": "Când trei acte nu se potrivesc",
   "body": "Multe povești bune au altă formă, iar unii scriitori nu se gândesc niciodată la formă.\n\n- **Episoade.** Fiecare capitol e o mică aventură de sine stătătoare, iar noi ne întoarcem pentru oameni. Multe povești publicate capitol cu capitol merg așa.\n- **Un cerc.** Cineva ajunge de unde a plecat, iar locul arată altfel fiindcă s-a schimbat omul.\n- **Patru părți, cu o răsturnare în a treia.** E o formă veche din China și Japonia: prezinți, dezvolți, întorci, aduni. A treia parte arată ceva ce pare fără legătură, iar a patra ne lasă să vedem legătura. Poate duce o poveste aproape fără nicio luptă în ea.\n- **Aceeași întâmplare, spusă de mai mulți.** Mișcarea vine din ce știe fiecare.\n\nDacă scrii fără plan, lasă prima ciornă să-și găsească singură drumul. După aceea scrie cele cinci fraze despre ce ți-a ieșit. Poate descoperi trei acte pe care nu le-ai plănuit sau vezi exact unde lipsește unul.\n\nCând o poveste merge, nimeni nu-i numără actele."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos cere cinci fraze. Scrie-le întâi pe ale tale, dacă poți. Uite cum ar putea arăta, pentru o femeie pe nume Ilinca, care merge cu autobuzul până la capătul liniei.\n\n1. **Actul întâi:** În fiecare duminică, Ilinca trece cu autobuzul podul vechi ca să fotografieze casa în care a crescut.\n2. **Prima cotitură:** Într-o duminică, pe gard e un anunț: casa va fi demolată peste o săptămână. Coboară acolo pentru prima dată după ani întregi.\n3. **Actul doi:** Încearcă s-o salveze, dar biroul e închis, vecinii vor drumul cel nou, iar sora ei, pe care trebuie s-o sune, se bucură că dispare casa.\n4. **A doua cotitură:** Sora ei îi spune de ce.\n5. **Actul trei:** Ilinca se duce la casă în ultima dimineață, fără aparatul de fotografiat.\n\nFraza a doua o pune în mișcare, așa că actul doi poate începe. Fraza a patra are doar șase cuvinte și schimbă tot ce a fost înainte, pentru că acum ne întrebăm dacă o casă ca asta ar trebui salvată. Fraza a cincea îi răspunde primei: a făcut mereu poze, iar azi nu face.\n\nTot nu știm ce a spus sora. Cel care scrie trebuie să știe, înainte de capitolul întâi."
  }
 ],
 "example": {
  "title": "Vrăjitorul din Oz",
  "author": "L. Frank Baum",
  "text": "Citește capitolele unu, doi și trei și oprește-te când Dorothy pornește la drum. Ăsta e actul întâi și durează vreo douăzeci de minute. Notează ce s-a schimbat față de prima pagină și ce nu se mai poate întoarce. Apoi sari la capitolul cincisprezece, unde Vrăjitorul e dat de gol, și fă la fel.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Cinci fraze",
  "text": "Scrie-ți povestea în cinci fraze: actul întâi, prima cotitură, actul doi, a doua cotitură, actul trei. Dacă n-ai încă o poveste, împrumută pe cineva din autobuz.\n\nApoi verifică trei lucruri. Prima cotitură pune pe cineva să facă ceva? A doua e mai rea decât prima? Ultima frază îi răspunde primei?\n\nDacă una dintre fraze se scrie greu, ai găsit partea care are cea mai mare nevoie de tine. Lasă un gol acolo și scrie scena dinaintea ei.\n\nPoți începe povestea pe {{productName}} și poți folosi cele cinci fraze ca să dai nume actelor.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Structura în trei acte: cum construiești firul poveștii",
  "description": "Ce e structura în trei acte, cu Vrăjitorul din Oz ca exemplu. Scrie firul poveștii în cinci fraze, apoi repară un mijloc care trenează.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Treaktsstruktur: så bygger du en berättelse i tre delar
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'sv', $json${
 "title": "Treaktsstruktur: så bygger du en berättelse i tre delar",
 "summary": "Fem meningar, två vändpunkter och ett sätt att laga en seg mitt.",
 "subtitle": "Hur Trollkarlen från Oz är byggd, en berättelse planerad i fem meningar och en seg mitt som lagas steg för steg.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "Treaktsstrukturen delar en berättelse i början, mitt och slut. I akt ett går något sönder i en människas vanliga liv. I akt två försöker hon ställa det till rätta, och det blir svårare. I akt tre möter hon det allra svåraste, och vi får veta hur det slutar.\n\nDen här formen kan du redan. Det är så folk berättar om en hemsk resa över middagen. Ingen har lärt dem det.\n\nDe som skriver använder den mest vid två tillfällen: innan de börjar, för att se om berättelsen räcker till, och när de har kört fast, för att hitta var det blev slappt. Har du inget av de problemen i dag kan du skriva vidare och komma tillbaka när du har det.",
 "steps": [
  {
   "heading": "Se de tre akterna i Trollkarlen från Oz",
   "body": "I [*Trollkarlen från Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) av L. Frank Baum är delarna lätta att se, för Dorothy vill samma sak från början till slut. Hon vill hem.\n\n- **Akt ett.** Dorothy bor på en grå gård i Kansas. En cyklon lyfter hela huset och släpper ner henne i ett främmande land.\n- **Första vändpunkten.** Hon får höra att Trollkarlen kanske kan skicka hem henne. Hon tar på sig silverskorna och ger sig av för att hitta honom.\n- **Akt två.** Hon möter vänner och faror på vägen. Hon kommer fram till Trollkarlen, och han hjälper ingen gratis. ”Döda den onda häxan i väst”, säger han.\n- **Andra vändpunkten.** Hon gör det, nästan av misstag, och kommer tillbaka för att få sin belöning. Trollkarlen är en vanlig man utan minsta trollkraft.\n- **Akt tre.** Hon har gjort allt de bad om, och ändå är hon inte hemma. Hon måste hitta ett annat sätt, och det visar sig att hon har haft det på fötterna sedan akt ett.\n\nDe två vändpunkterna gör det mesta av jobbet. Efter var och en går det inte att återvända till den gamla planen. Planerar du bara två saker i din berättelse, ta de två."
  },
  {
   "heading": "Delarna behöver inte vara lika långa",
   "body": "Du kommer ofta att läsa att akt ett är en fjärdedel av berättelsen, akt två hälften och akt tre den sista fjärdedelen. För en film är det en rimlig tumregel. Räkna nu kapitlen i Oz.\n\nBoken har 24. Dorothy ger sig av i kapitel tre. Häxan är borta i kapitel tolv, och sanningen om Trollkarlen kommer fram i kapitel femton. Då återstår nio kapitel, med en ballong, en ny resa och ett land av porslin.\n\nEnligt de vanliga siffrorna är slutet alldeles för långt. Barn har bett om det vid läggdags i mer än hundra år.\n\nAnvänd alltså siffrorna som en fråga. Om akt ett tar halva boken, fråga vad läsaren väntar på. Har du ett bra svar kan du låta det vara. Märker du att du mest har gjort dig redo vet du vad du ska stryka."
  },
  {
   "heading": "Så skriver du en handling i fem meningar",
   "body": "Här är en berättelse om Milo, 16 år, som kör ut bröd på cykel. Den behöver en mening för varje akt och en för varje vändpunkt.\n\n1. **Akt ett:** Milo har sålt sin brors gitarr i hemlighet, och en morgon ser han den i ett skyltfönster.\n2. **Första vändpunkten:** Hans bror ringer och säger att han kommer hem på fredag, så Milo bestämmer sig för att köpa tillbaka den.\n3. **Akt två:** Han tar på sig mer och mer jobb för att få ihop pengarna, och han kan inte säga till någon varför.\n4. **Andra vändpunkten:** På torsdagen har han pengarna, och gitarren är borta ur fönstret.\n5. **Akt tre:** Hans bror kliver in, och Milo har ingenting i händerna utom sanningen.\n\nLäs dina fem meningar och titta efter det här.\n\n- **Får mening två någon att göra något?** Om den bara kommer med en nyhet, fråga vad personen gör åt den.\n- **Är mening fyra värre än mening två?** Den ska kosta mer.\n- **Svarar mening fem på mening ett?** Vi började med en hemlighet, så slutet måste göra något med hemligheten.\n\nDet tar tio minuter, och det är mycket lättare att slänga en mening än hundra sidor."
  },
  {
   "heading": "Akt ett: ha sönder något",
   "body": "Akt ett visar oss ett liv och har sedan sönder det. Det brukar kallas den utlösande händelsen. Livet innan spelar roll, för vi kan inte sakna det vi inte har sett. Men det behöver inte ta lång tid. En sida med Milo på cykeln, där han vinkar till folk som tycker om honom, räcker för att vi ska veta vad han kan förlora.\n\nDet som händer kan vara litet. Ett brev, en ny kille i klassen, en prislapp i ett fönster. Det måste bara vara något som just den här personen inte kan strunta i.\n\nSedan kommer den del som många första utkast hoppar över: personen bestämmer sig. Cyklonen råkade Dorothy ut för, men vägen valde hon. Om saker bara händer din person börjar läsaren känna sig som en passagerare.\n\nEtt bra test är att avsluta den här meningen: *Efter det här går det inte längre att ...* För Milo går det inte längre att hoppas att ingen någonsin får veta. Där slutar akt ett."
  },
  {
   "heading": "Akt två: byt ”och sedan” mot ”så” och ”men”",
   "body": "Det är i mitten som de flesta berättelser blir trötta, och det finns ett enkelt sätt att se varför. Berätta högt och lyssna på de små orden mellan händelserna.\n\n> Milo tar en extra tur, **och sedan** hjälper han till på torget, **och sedan** tvättar han bagarens skåpbil.\n\nDe här kan komma i vilken ordning som helst. En av dem kunde försvinna utan att någon märkte det. Koppla nu ihop dem.\n\n> Milo tar en extra tur, **så** han kommer för sent till skolan, **men** läraren frågar bara om allt är bra hemma, **så** nu har han ljugit för henne också. **Men** hon ringer hans mamma.\n\nVarje sak orsakar nästa, och i slutet av raden sitter han värre till än i början. Det är allt som menas med ”stegrad handling”.\n\nProva med din egen mitt. Skriv en kort rad för varje scen och sätt *så*, *men* eller *och sedan* emellan. Några ”och sedan” gör inget, och ibland är en lugn scen precis vad vi behöver. Fyra i rad brukar visa dig stället där läsaren lägger ifrån sig boken."
  },
  {
   "heading": "Laga en seg mitt",
   "body": "Säg att du har kopplat ihop allt och att mitten ändå drar ut på tiden. Då har berättelsen ofta ställt samma fråga för länge. *Får han ihop pengarna?* är en bra fråga i tre kapitel. I det sjätte vill vi ha en ny.\n\nLåt alltså något hända ungefär i mitten som inte går att göra ogjort, och som ändrar frågan. Det kallas mittpunkten.\n\n- **Före:** På onsdagen fattas Milo fortfarande 400 kronor. Han hittar ett jobb till.\n- **Efter:** På onsdagen går Milo förbi affären, och fönstret är tomt. Ägaren säger att en ung man köpte gitarren för en timme sedan. Mannen kände till klistermärket på baksidan.\n\nHans bror är redan i stan. Han har gitarren, han vet, och han har inte sagt ett ord. Frågan är inte längre *får han ihop pengarna?* Den är *vad väntar hans bror på?* Allt vi har läst hittills ser annorlunda ut.\n\nÄndringen flyttade också planen. Det tomma fönstret kom en dag tidigare, och andra vändpunkten är nu ögonblicket när Milo ser sin bror på andra sidan gatan. Det är som det ska. En plan är till för att flyttas.\n\nFör att hitta din egen kan du skriva upp det som din person är säker på. Gör sedan en av de sakerna osann."
  },
  {
   "heading": "Akt tre: låt svaret kosta något",
   "body": "I akt tre är de lätta vägarna slut. Kvar är det som din person har undvikit sedan början. För Milo är det en enda ärlig mening.\n\nTvå saker hjälper ett slut.\n\n- **Det kostar något.** Om brodern säger ”jag har vetat hela tiden, det är lugnt” innan Milo har öppnat munnen kommer Milo undan gratis, och det gör berättelsen också.\n- **Det växer fram ur det vi har sett.** Silverskorna fungerar för att Dorothy har haft dem på sig genom hela boken. Hade en främling dykt upp på slutet med en flygande matta hade vi känt oss lurade.\n\nSå när du vet hur det slutar kan du gå tillbaka och lägga något av det i akt ett. Det kan vara pyttelitet. Ska bröderna prata i trappan, låt oss se trappan tidigt.\n\nEfter det svåraste ögonblicket, som kallas klimax, kan du sluta ganska snart. Baum ger oss ett sista kapitel på några rader. Faster Em vattnar kålen, hon tittar upp, och Dorothy är hemma."
  },
  {
   "heading": "Lägg ut kapitlen och titta på formen",
   "body": "Hittills har du arbetat med meningar. När du har kapitel, eller en lista på dem, kan du skriva vart och ett på ett kort och lägga ut korten i tre kolumner. Då ser du saker som inte syns i ett långt dokument.\n\n- En kolumn med två kort bredvid en kolumn med fjorton.\n- Tre kort i rad med samma personer i samma rum.\n- En vändpunkt som du var säker på att du hade skrivit, och inget kort för den.\n\nPå {{productName}} kan du göra det i Story Atlas, den privata planen som hör till varje berättelse. Öppna Handling, som börjar i vyn Tavla, och välj ”Lägg till en akt” tre gånger. Kapitlen väntar under ”Ingen akt”, och du flyttar varje kort till sin plats. Du kan ge akterna namn, och det hjälper att döpa dem efter vad som händer: ”Han gömmer det”, ”Han flyr”, ”Han berättar”. Hittar du inget namn på akt två kan det vara därför den känns seg.\n\nNär du flyttar ett kapitel där ändras också dess plats i berättelsen, så om ett kapitel redan är publicerat får du en fråga först. Ett bord och några papperskort fungerar också bra, så länge ingen öppnar ett fönster."
  },
  {
   "heading": "När tre akter inte passar",
   "body": "Massor av bra berättelser har en annan form, och en del författare tänker aldrig på formen alls.\n\n- **Avsnitt.** Varje kapitel är ett eget litet äventyr, och vi kommer tillbaka för personernas skull. Många berättelser som publiceras kapitel för kapitel fungerar så.\n- **En cirkel.** Någon slutar där hon började, och platsen ser annorlunda ut för att hon har förändrats.\n- **Fyra delar med en vändning i den tredje.** Det är en gammal form i Kina och Japan: presentera, utveckla, vänd, för samman. Den tredje delen visar något som inte verkar höra dit, och den fjärde låter oss se sambandet. Den kan bära en berättelse nästan helt utan strid.\n- **Samma händelse, berättad av flera.** Rörelsen kommer av vad var och en vet.\n\nSkriver du utan plan kan du låta första utkastet hitta sin egen väg. Skriv de fem meningarna efteråt, om det du har gjort. Kanske upptäcker du tre akter som du aldrig planerade, eller ser precis var en fattas.\n\nNär en berättelse fungerar är det ingen som räknar akterna."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför ber om fem meningar. Skriv dina egna först om du kan. Så här kan det bli, för en kvinna som heter Edda och åker buss till ändhållplatsen.\n\n1. **Akt ett:** Varje söndag åker Edda buss över den gamla bron för att fotografera huset där hon växte upp.\n2. **Första vändpunkten:** En söndag sitter det en skylt på staketet: huset ska rivas om en vecka. Hon kliver av där för första gången på flera år.\n3. **Akt två:** Hon försöker rädda det, men kontoret är stängt, grannarna vill ha den nya vägen, och hennes syster, som hon måste ringa, är glad att det försvinner.\n4. **Andra vändpunkten:** Systern berättar varför.\n5. **Akt tre:** Edda går till huset den sista morgonen, utan kameran.\n\nMening två får henne att göra något, så akt två kan börja. Mening fyra är bara tre ord lång, och den ändrar allt som kom före, för nu undrar vi om huset borde räddas. Mening fem svarar på mening ett: hon har alltid tagit bilder, och i dag gör hon det inte.\n\nVi vet fortfarande inte vad systern sa. Den som skriver måste veta det, före kapitel ett."
  }
 ],
 "example": {
  "title": "Trollkarlen från Oz",
  "author": "L. Frank Baum",
  "text": "Läs kapitel ett till tre och sluta när Dorothy ger sig ut på vägen. Det är akt ett, och det tar ungefär tjugo minuter. Skriv upp vad som har förändrats sedan första sidan och vad som inte går att ändra tillbaka. Hoppa sedan till kapitel femton, där Trollkarlen avslöjas, och gör samma sak.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Fem meningar",
  "text": "Skriv din berättelse i fem meningar: akt ett, första vändpunkten, akt två, andra vändpunkten, akt tre. Har du ingen berättelse än kan du låna någon från bussen.\n\nKontrollera sedan tre saker. Får den första vändpunkten någon att göra något? Är den andra värre än den första? Svarar den sista meningen på den första?\n\nÄr en av meningarna svår att skriva har du hittat den del som behöver dig mest. Lämna en lucka där och skriv scenen före den.\n\nDu kan börja berättelsen på {{productName}} och använda de fem meningarna för att döpa dina akter.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Treaktsstruktur: så skriver du en handling i tre delar",
  "description": "Vad treaktsstruktur är, med Trollkarlen från Oz som exempel. Skriv handlingen i fem meningar och laga sedan en seg mitt steg för steg.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Treaktsstruktur: slik bygger du en fortelling i tre deler
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'nb', $json${
 "title": "Treaktsstruktur: slik bygger du en fortelling i tre deler",
 "summary": "Fem setninger, to vendepunkter og en måte å reparere en treg midtdel på.",
 "subtitle": "Hvordan Trollmannen fra Oz er bygd opp, en fortelling planlagt i fem setninger og en treg midtdel reparert steg for steg.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "Treaktsstrukturen deler en fortelling i begynnelse, midtdel og slutt. I første akt går noe i stykker i det vanlige livet til et menneske. I andre akt prøver hun å rette det opp, og det blir vanskeligere. I tredje akt møter hun det aller vanskeligste, og vi får vite hvordan det ender.\n\nDenne formen kan du allerede. Det er slik folk forteller om en fryktelig reise over middagen. Ingen har lært dem det.\n\nDe som skriver, bruker den mest på to tidspunkter: før de begynner, for å se om det er nok fortelling der, og når de sitter fast, for å finne ut hvor det ble slapt. Har du ingen av de problemene i dag, kan du skrive videre og komme tilbake når du har det.",
 "steps": [
  {
   "heading": "Se de tre aktene i Trollmannen fra Oz",
   "body": "I [*Trollmannen fra Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) av L. Frank Baum er delene lette å se, for Dorothy vil det samme fra begynnelse til slutt. Hun vil hjem.\n\n- **Første akt.** Dorothy bor på en grå gård i Kansas. En syklon løfter hele huset og slipper henne ned i et fremmed land.\n- **Første vendepunkt.** Hun får høre at Trollmannen kanskje kan sende henne hjem. Hun tar på seg sølvskoene og drar for å finne ham.\n- **Andre akt.** Hun møter venner og farer på veien. Hun kommer fram til Trollmannen, og han hjelper ikke gratis. «Drep den onde heksa i vest», sier han.\n- **Andre vendepunkt.** Hun gjør det, nesten ved et uhell, og kommer tilbake for å få belønningen. Trollmannen er en vanlig mann helt uten trolldom.\n- **Tredje akt.** Hun har gjort alt hun ble bedt om, og er fortsatt ikke hjemme. Hun må finne en annen måte, og det viser seg at hun har hatt den på føttene siden første akt.\n\nDe to vendepunktene gjør det meste av jobben. Etter hvert av dem går det ikke an å vende tilbake til den gamle planen. Planlegger du bare to ting i fortellingen din, så planlegg de to."
  },
  {
   "heading": "Delene trenger ikke å være like lange",
   "body": "Du kommer ofte til å lese at første akt er en fjerdedel av fortellingen, andre akt halvparten og tredje akt den siste fjerdedelen. For en film er det en grei rettesnor. Tell nå kapitlene i Oz.\n\nBoka har 24. Dorothy drar av gårde i kapittel tre. Heksa er borte i kapittel tolv, og sannheten om Trollmannen kommer fram i kapittel femten. Da er det ni kapitler igjen, med en ballong, en ny reise og et land av porselen.\n\nEtter de vanlige tallene er slutten altfor lang. Barn har bedt om den ved leggetid i mer enn hundre år.\n\nSå bruk tallene som et spørsmål. Hvis første akt tar halve boka, spør hva leseren venter på. Har du et godt svar, lar du det være. Merker du at du mest har gjort deg klar, vet du hva du skal kutte."
  },
  {
   "heading": "Slik skriver du en handling i fem setninger",
   "body": "Her er en fortelling om Milo, 16 år, som leverer brød på sykkel. Den trenger én setning for hver akt og én for hvert vendepunkt.\n\n1. **Første akt:** Milo har solgt gitaren til broren i hemmelighet, og en morgen ser han den i et butikkvindu.\n2. **Første vendepunkt:** Broren ringer og sier at han kommer hjem på fredag, så Milo bestemmer seg for å kjøpe den tilbake.\n3. **Andre akt:** Han tar på seg mer og mer arbeid for å skaffe pengene, og han kan ikke si til noen hvorfor.\n4. **Andre vendepunkt:** På torsdag har han pengene, og gitaren er borte fra vinduet.\n5. **Tredje akt:** Broren kommer inn døra, og Milo har ingenting i hendene bortsett fra sannheten.\n\nLes de fem setningene dine og se etter dette.\n\n- **Får setning to noen til å gjøre noe?** Hvis den bare kommer med en nyhet, spør hva de gjør med den.\n- **Er setning fire verre enn setning to?** Den bør koste mer.\n- **Svarer setning fem på setning én?** Vi begynte med en hemmelighet, så slutten må gjøre noe med hemmeligheten.\n\nDet tar ti minutter, og det er mye lettere å kaste en setning enn hundre sider."
  },
  {
   "heading": "Første akt: ødelegg noe",
   "body": "Første akt viser oss et liv og ødelegger det så. Det kalles gjerne den utløsende hendelsen. Livet før betyr noe, for vi kan ikke savne det vi ikke har sett. Men det trenger ikke å ta lang tid. En side med Milo på sykkelen, der han vinker til folk som liker ham, er nok til at vi vet hva han kan miste.\n\nDet som skjer, kan være lite. Et brev, en ny gutt i klassen, en pris i et vindu. Det må bare være noe akkurat dette mennesket ikke kan overse.\n\nSå kommer den delen mange første utkast hopper over: Personen bestemmer seg. Syklonen var noe som skjedde med Dorothy, men veien valgte hun. Hvis ting bare skjer med personen din, begynner leserne å føle seg som passasjerer.\n\nEn nyttig prøve er å fullføre denne setningen: *Etter dette går det ikke lenger an å ...* For Milo går det ikke lenger an å håpe at ingen noensinne får vite det. Der slutter første akt."
  },
  {
   "heading": "Andre akt: bytt «og så» med «derfor» og «men»",
   "body": "Det er i midtdelen de fleste fortellinger blir slitne, og det finnes en enkel måte å se hvorfor på. Fortell den høyt og lytt til småordene mellom hendelsene.\n\n> Milo tar en ekstra runde, **og så** hjelper han til på torget, **og så** vasker han varebilen til bakeren.\n\nDisse kunne kommet i hvilken som helst rekkefølge. Du kunne mistet en av dem uten at noen merket det. Nå kobler du dem sammen.\n\n> Milo tar en ekstra runde, **derfor** kommer han for sent på skolen, **men** læreren spør bare om alt er bra hjemme, **derfor** har han nå løyet for henne også. **Men** hun ringer moren hans.\n\nHver ting fører til den neste, og på slutten av linjen sitter han dypere i det enn i begynnelsen. Det er alt «stigende handling» betyr.\n\nPrøv det med din egen midtdel. Skriv én kort linje for hver scene og sett *derfor*, *men* eller *og så* mellom dem. Noen få «og så» er greit, og av og til er en rolig scene akkurat det vi trenger. Fire på rad viser deg som regel stedet der leseren legger fra seg boka."
  },
  {
   "heading": "Reparer en treg midtdel",
   "body": "Si at du har koblet sammen alt, og at midtdelen fortsatt er treg. Da har fortellingen ofte stilt det samme spørsmålet for lenge. *Får han tak i pengene?* er et godt spørsmål i tre kapitler. I det sjette vil vi ha et nytt.\n\nSå la noe skje omtrent på midten som ikke kan gjøres ugjort, og som endrer spørsmålet. Det kalles midtpunktet.\n\n- **Før:** På onsdag mangler Milo fortsatt 400 kroner. Han finner en jobb til.\n- **Etter:** På onsdag går Milo forbi butikken, og vinduet er tomt. Eieren sier at en ung mann kjøpte gitaren for en time siden. Mannen kjente til klistremerket på baksiden.\n\nBroren er allerede i byen. Han har gitaren, han vet alt, og han har ikke sagt et ord. Spørsmålet er ikke lenger *får han tak i pengene?* Det er *hva venter broren hans på?* Alt vi har lest til nå, ser annerledes ut.\n\nEndringen flyttet også planen. Det tomme vinduet kom en dag tidligere, og andre vendepunkt er nå øyeblikket da Milo ser broren på den andre siden av gata. Det er helt normalt. En plan er til for å flyttes.\n\nFor å finne ditt eget midtpunkt kan du skrive opp det personen din er sikker på. Gjør så én av de tingene usann."
  },
  {
   "heading": "Tredje akt: la svaret koste noe",
   "body": "I tredje akt er de lette veiene brukt opp. Det eneste som står igjen, er det personen din har unngått siden begynnelsen. For Milo er det én ærlig setning.\n\nTo ting hjelper en slutt.\n\n- **Den koster noe.** Hvis broren sier «jeg har visst det hele tiden, slapp av» før Milo har åpnet munnen, slipper Milo gratis unna, og det gjør fortellingen også.\n- **Den vokser ut av det vi har sett.** Sølvskoene fungerer fordi Dorothy har gått med dem gjennom hele boka. Hadde det kommet en fremmed på slutten med et flygende teppe, ville vi følt oss lurt.\n\nSå når du kjenner slutten, kan du gå tilbake og legge igjen noe av den i første akt. Det kan være bitte lite. Skal brødrene snakke sammen i trappa, så la oss se trappa tidlig.\n\nEtter det vanskeligste øyeblikket, som kalles klimaks, kan du slutte ganske raskt. Baum gir oss et siste kapittel på noen få linjer. Tante Em vanner kålen, hun ser opp, og Dorothy er hjemme."
  },
  {
   "heading": "Legg ut kapitlene og se på formen",
   "body": "Til nå har du jobbet med setninger. Når du har kapitler, eller en liste over dem, kan du skrive hvert av dem på et kort og legge kortene ut i tre kolonner. Da ser du ting som ikke synes i et langt dokument.\n\n- En kolonne med to kort ved siden av en kolonne med fjorten.\n- Tre kort på rad med de samme menneskene i det samme rommet.\n- Et vendepunkt du var sikker på at du hadde skrevet, og ikke noe kort for det.\n\nPå {{productName}} kan du gjøre dette i Story Atlas, den private planen som følger med hver fortelling. Åpne Handling, som begynner i visningen Tavle, og velg «Legg til akt» tre ganger. Kapitlene venter under «Ingen akt», og du flytter hvert kort dit det skal. Du kan gi aktene navn, og det hjelper å gi dem navn etter det som skjer: «Han skjuler det», «Han stikker av», «Han forteller». Finner du ikke noe navn på andre akt, kan det være derfor den kjennes treg.\n\nNår du flytter et kapittel der, endrer du også plassen det har i fortellingen, så hvis et kapittel allerede er publisert, får du et spørsmål først. Et bord og noen papirkort fungerer også fint, så lenge ingen åpner et vindu."
  },
  {
   "heading": "Når tre akter ikke passer",
   "body": "Mange gode fortellinger har en annen form, og noen forfattere tenker aldri på form i det hele tatt.\n\n- **Episoder.** Hvert kapittel er et lite eventyr for seg, og vi kommer tilbake for menneskenes skyld. Mange fortellinger som publiseres kapittel for kapittel, fungerer slik.\n- **En sirkel.** Noen ender der de begynte, og stedet ser annerledes ut fordi de har forandret seg.\n- **Fire deler med en vending i den tredje.** Dette er en gammel form i Kina og Japan: presentere, utvikle, vende, samle. Den tredje delen viser noe som ikke ser ut til å høre til, og den fjerde lar oss se sammenhengen. Den kan bære en fortelling nesten helt uten kamp.\n- **Den samme hendelsen, fortalt av flere.** Bevegelsen kommer av det hver av dem vet.\n\nSkriver du uten plan, kan du la første utkast finne sin egen vei. Skriv de fem setningene etterpå, om det du har laget. Kanskje oppdager du tre akter du aldri planla, eller ser nøyaktig hvor en mangler.\n\nNår en fortelling fungerer, er det ingen som teller aktene."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om fem setninger. Skriv dine egne først hvis du kan. Slik kan det bli, for en kvinne som heter Edda og tar bussen til endestasjonen.\n\n1. **Første akt:** Hver søndag tar Edda bussen over den gamle brua for å fotografere huset der hun vokste opp.\n2. **Første vendepunkt:** En søndag henger det et skilt på gjerdet: Huset skal rives om en uke. Hun går av der for første gang på mange år.\n3. **Andre akt:** Hun prøver å redde det, men kontoret er stengt, naboene vil ha den nye veien, og søsteren, som hun må ringe til, er glad for at det forsvinner.\n4. **Andre vendepunkt:** Søsteren forteller henne hvorfor.\n5. **Tredje akt:** Edda går til huset den siste morgenen, uten kameraet.\n\nSetning to får henne til å gjøre noe, så andre akt kan begynne. Setning fire er bare fire ord lang, og den endrer alt som kom før, for nå lurer vi på om huset burde reddes. Setning fem svarer på setning én: Hun har alltid tatt bilder, og i dag gjør hun det ikke.\n\nVi vet fortsatt ikke hva søsteren sa. Den som skriver, må vite det, før kapittel én."
  }
 ],
 "example": {
  "title": "Trollmannen fra Oz",
  "author": "L. Frank Baum",
  "text": "Les kapittel én til tre og stopp når Dorothy legger ut på veien. Det er første akt, og det tar omtrent tjue minutter. Skriv ned hva som har endret seg siden første side, og hva som ikke kan endres tilbake. Hopp så til kapittel femten, der Trollmannen blir avslørt, og gjør det samme.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Fem setninger",
  "text": "Skriv fortellingen din i fem setninger: første akt, første vendepunkt, andre akt, andre vendepunkt, tredje akt. Har du ingen fortelling ennå, kan du låne en person fra bussen.\n\nSjekk så tre ting. Får det første vendepunktet noen til å gjøre noe? Er det andre verre enn det første? Svarer den siste setningen på den første?\n\nEr en av setningene vanskelig å skrive, har du funnet den delen som trenger deg mest. La det stå et hull der, og skriv scenen før.\n\nDu kan begynne fortellingen på {{productName}} og bruke de fem setningene til å gi aktene navn.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Treaktsstruktur: slik skriver du en handling i tre deler",
  "description": "Hva treaktsstruktur er, med Trollmannen fra Oz som eksempel. Skriv handlingen i fem setninger, og reparer så en treg midtdel steg for steg.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Treaktsstruktur: sådan bygger du en fortælling i tre dele
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'da', $json${
 "title": "Treaktsstruktur: sådan bygger du en fortælling i tre dele",
 "summary": "Fem sætninger, to vendepunkter og en måde at reparere en træg midte på.",
 "subtitle": "Hvordan Troldmanden fra Oz er bygget op, en fortælling planlagt i fem sætninger og en træg midte repareret trin for trin.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "Treaktsstrukturen deler en fortælling i begyndelse, midte og slutning. I første akt går noget i stykker i et menneskes almindelige liv. I anden akt prøver hun at rette op på det, og det bliver sværere. I tredje akt møder hun det allersværeste, og vi finder ud af, hvordan det ender.\n\nDen form kender du allerede. Det er sådan, folk fortæller om en forfærdelig rejse over middagen. Ingen har lært dem det.\n\nDe fleste, der skriver, bruger den på to tidspunkter: før de begynder, for at se, om der er fortælling nok, og når de sidder fast, for at finde ud af, hvor det blev slapt. Har du ikke nogen af de problemer i dag, så skriv videre, og kom tilbage, når du har.",
 "steps": [
  {
   "heading": "Se de tre akter i Troldmanden fra Oz",
   "body": "I [*Troldmanden fra Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) af L. Frank Baum er delene lette at se, for Dorothy vil det samme fra start til slut. Hun vil hjem.\n\n- **Første akt.** Dorothy bor på en grå gård i Kansas. En cyklon løfter hele huset og sætter hende af i et fremmed land.\n- **Første vendepunkt.** Hun får at vide, at Troldmanden måske kan sende hende hjem. Hun tager sølvskoene på og drager af sted for at finde ham.\n- **Anden akt.** Hun møder venner og farer på vejen. Hun når frem til Troldmanden, og han hjælper ikke gratis. »Dræb den onde heks i vest,« siger han.\n- **Andet vendepunkt.** Hun gør det, næsten ved et uheld, og kommer tilbage efter sin belønning. Troldmanden er en almindelig mand helt uden trolddom.\n- **Tredje akt.** Hun har gjort alt, hvad hun blev bedt om, og er stadig ikke hjemme. Hun må finde en anden vej, og det viser sig, at hun har haft den på fødderne siden første akt.\n\nDe to vendepunkter gør det meste af arbejdet. Efter hvert af dem kan man ikke vende tilbage til den gamle plan. Planlægger du kun to ting i din fortælling, så planlæg de to."
  },
  {
   "heading": "Delene behøver ikke at være lige lange",
   "body": "Du vil tit læse, at første akt er en fjerdedel af fortællingen, anden akt halvdelen og tredje akt den sidste fjerdedel. Til en film er det en fin rettesnor. Tæl nu kapitlerne i Oz.\n\nBogen har 24. Dorothy drager af sted i kapitel tre. Heksen er væk i kapitel tolv, og sandheden om Troldmanden kommer frem i kapitel femten. Så er der ni kapitler tilbage, med en ballon, en ny rejse og et land af porcelæn.\n\nEfter de sædvanlige tal er slutningen alt for lang. Børn har bedt om den ved sengetid i mere end hundrede år.\n\nSå brug tallene som et spørgsmål. Hvis din første akt fylder den halve bog, så spørg, hvad læseren venter på. Har du et godt svar, så lad den være. Opdager du, at du mest har gjort dig klar, ved du, hvad du skal skære væk."
  },
  {
   "heading": "Sådan skriver du en handling i fem sætninger",
   "body": "Her er en fortælling om Milo på 16, der kører brød ud på cykel. Den skal bruge én sætning til hver akt og én til hvert vendepunkt.\n\n1. **Første akt:** Milo har solgt sin brors guitar i hemmelighed, og en morgen ser han den i et butiksvindue.\n2. **Første vendepunkt:** Hans bror ringer og siger, at han kommer hjem på fredag, så Milo beslutter at købe den tilbage.\n3. **Anden akt:** Han tager mere og mere arbejde for at skaffe pengene, og han kan ikke fortælle nogen hvorfor.\n4. **Andet vendepunkt:** Om torsdagen har han pengene, og guitaren er væk fra vinduet.\n5. **Tredje akt:** Hans bror kommer ind ad døren, og Milo har ingenting i hænderne ud over sandheden.\n\nLæs dine fem sætninger, og kig efter det her.\n\n- **Får sætning to nogen til at gøre noget?** Hvis den kun kommer med en nyhed, så spørg, hvad de gør ved den.\n- **Er sætning fire værre end sætning to?** Den bør koste mere.\n- **Svarer sætning fem på sætning et?** Vi begyndte med en hemmelighed, så slutningen skal gøre noget ved hemmeligheden.\n\nDet tager ti minutter, og det er meget lettere at smide en sætning ud end hundrede sider."
  },
  {
   "heading": "Første akt: slå noget i stykker",
   "body": "Første akt viser os et liv og slår det så i stykker. Det kaldes tit den udløsende hændelse. Livet før betyder noget, for vi kan ikke savne det, vi ikke har set. Men det behøver ikke at tage lang tid. En side med Milo på cyklen, hvor han vinker til folk, der kan lide ham, er nok til, at vi ved, hvad han kan miste.\n\nDet, der sker, kan være småt. Et brev, en ny dreng i klassen, en pris i et vindue. Det skal bare være noget, som netop det her menneske ikke kan overse.\n\nSå kommer den del, som mange første kladder springer over: Personen beslutter sig. Cyklonen var noget, der skete for Dorothy, men vejen valgte hun selv. Hvis tingene bare sker for din person, begynder læserne at føle sig som passagerer.\n\nEn god prøve er at gøre den her sætning færdig: *Herefter er det ikke længere muligt at ...* For Milo er det ikke længere muligt at håbe, at ingen nogensinde finder ud af det. Der slutter første akt."
  },
  {
   "heading": "Anden akt: byt »og så« ud med »derfor« og »men«",
   "body": "Det er i midten, de fleste fortællinger bliver trætte, og der er en enkel måde at se hvorfor på. Fortæl den højt, og lyt til de små ord mellem hændelserne.\n\n> Milo tager en ekstra tur, **og så** hjælper han til på torvet, **og så** vasker han bagerens varevogn.\n\nDe kunne komme i en hvilken som helst rækkefølge. Du kunne miste en af dem, uden at nogen opdagede det. Bind dem nu sammen.\n\n> Milo tager en ekstra tur, **derfor** kommer han for sent i skole, **men** hans lærer spørger bare, om alt er i orden derhjemme, **derfor** har han nu også løjet for hende. **Men** hun ringer til hans mor.\n\nHver ting fører til den næste, og for enden af linjen sidder han værre i det end i begyndelsen. Det er alt, hvad »stigende handling« betyder.\n\nPrøv det med din egen midte. Skriv én kort linje for hver scene, og sæt *derfor*, *men* eller *og så* imellem. Et par gange »og så« gør ikke noget, og nogle gange er en stille scene lige det, vi har brug for. Fire i træk viser dig som regel det sted, hvor læseren lægger bogen fra sig."
  },
  {
   "heading": "Reparer en træg midte",
   "body": "Lad os sige, at du har bundet alting sammen, og midten stadig trækker ud. Så har fortællingen tit stillet det samme spørgsmål for længe. *Får han skaffet pengene?* er et godt spørgsmål i tre kapitler. I det sjette vil vi have et nyt.\n\nSå lad der ske noget omkring midten, som ikke kan laves om igen, og som ændrer spørgsmålet. Det kaldes midtpunktet.\n\n- **Før:** Om onsdagen mangler Milo stadig 300 kroner. Han finder et job mere.\n- **Efter:** Om onsdagen går Milo forbi butikken, og vinduet er tomt. Ejeren siger, at en ung mand købte guitaren for en time siden. Manden kendte til klistermærket på bagsiden.\n\nHans bror er allerede i byen. Han har guitaren, han ved det hele, og han har ikke sagt et ord. Spørgsmålet er ikke længere *får han skaffet pengene?* Det er *hvad venter hans bror på?* Alt det, vi har læst indtil nu, ser anderledes ud.\n\nÆndringen flyttede også planen. Det tomme vindue kom en dag tidligere, og andet vendepunkt er nu det øjeblik, hvor Milo ser sin bror på den anden side af gaden. Sådan skal det være. En plan er til for at blive flyttet.\n\nFor at finde dit eget midtpunkt kan du skrive de ting op, din person er sikker på. Gør så en af dem usand."
  },
  {
   "heading": "Tredje akt: lad svaret koste noget",
   "body": "I tredje akt er de lette veje brugt op. Tilbage er det, din person har undgået siden begyndelsen. For Milo er det én ærlig sætning.\n\nTo ting hjælper en slutning.\n\n- **Den koster noget.** Hvis hans bror siger »jeg har vidst det hele tiden, bare rolig«, før Milo har åbnet munden, slipper Milo gratis, og det gør fortællingen også.\n- **Den vokser ud af det, vi har set.** Sølvskoene virker, fordi Dorothy har haft dem på gennem hele bogen. Var der til sidst kommet en fremmed med et flyvende tæppe, ville vi føle os snydt.\n\nSå når du kender din slutning, kan du gå tilbage og lægge noget af den ind i første akt. Det kan være ganske småt. Skal brødrene tale sammen på trappen, så lad os se trappen tidligt.\n\nEfter det sværeste øjeblik, som kaldes klimaks, kan du slutte ret hurtigt. Baum giver os et sidste kapitel på nogle få linjer. Tante Em vander kålen, hun ser op, og Dorothy er hjemme."
  },
  {
   "heading": "Læg kapitlerne ud, og se på formen",
   "body": "Indtil nu har du arbejdet med sætninger. Når du har kapitler eller en liste over dem, kan du skrive hvert af dem på et kort og lægge kortene ud i tre kolonner. Så ser du ting, der ikke kan ses i et langt dokument.\n\n- En kolonne med to kort ved siden af en kolonne med fjorten.\n- Tre kort i træk med de samme mennesker i det samme rum.\n- Et vendepunkt, du var sikker på, du havde skrevet, og intet kort til det.\n\nPå {{productName}} kan du gøre det i Story Atlas, den private plan, der hører til hver fortælling. Åbn Handling, som begynder i visningen Tavle, og vælg »Tilføj en akt« tre gange. Dine kapitler venter under »Ingen akt«, og du flytter hvert kort hen, hvor det hører til. Du kan give akterne navne, og det hjælper at opkalde dem efter det, der sker: »Han skjuler det«, »Han stikker af«, »Han fortæller det«. Kan du ikke finde et navn til anden akt, er det måske derfor, den føles træg.\n\nNår du flytter et kapitel der, flytter du det også i fortællingen, så hvis et kapitel allerede er udgivet, bliver du spurgt først. Et bord og nogle papkort virker også fint, så længe ingen åbner et vindue."
  },
  {
   "heading": "Når tre akter ikke passer",
   "body": "Masser af gode fortællinger har en anden form, og nogle forfattere tænker aldrig på form.\n\n- **Episoder.** Hvert kapitel er sit eget lille eventyr, og vi kommer tilbage for menneskenes skyld. Mange fortællinger, der bliver udgivet kapitel for kapitel, virker sådan.\n- **En cirkel.** Nogen ender, hvor de begyndte, og stedet ser anderledes ud, fordi de har forandret sig.\n- **Fire dele med en vending i den tredje.** Det er en gammel form i Kina og Japan: præsenter, udvikl, vend, saml. Den tredje del viser noget, der ikke ser ud til at høre til, og den fjerde lader os se forbindelsen. Den kan bære en fortælling næsten helt uden kamp.\n- **Den samme hændelse, fortalt af flere.** Bevægelsen kommer af det, hver af dem ved.\n\nSkriver du uden plan, så lad første kladde finde sin egen vej. Skriv de fem sætninger bagefter om det, du har lavet. Måske opdager du tre akter, du aldrig havde planlagt, eller ser præcis, hvor der mangler en.\n\nNår en fortælling virker, er der ingen, der tæller akterne."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder om fem sætninger. Skriv dine egne først, hvis du kan. Sådan kan det blive for en kvinde, der hedder Edda og tager bussen til endestationen.\n\n1. **Første akt:** Hver søndag tager Edda bussen over den gamle bro for at fotografere det hus, hun voksede op i.\n2. **Første vendepunkt:** En søndag hænger der et skilt på hegnet: Huset skal rives ned om en uge. Hun står af der for første gang i årevis.\n3. **Anden akt:** Hun prøver at redde det, men kontoret er lukket, naboerne vil have den nye vej, og hendes søster, som hun må ringe til, er glad for, at det forsvinder.\n4. **Andet vendepunkt:** Hendes søster fortæller hende hvorfor.\n5. **Tredje akt:** Edda går hen til huset den sidste morgen uden sit kamera.\n\nSætning to får hende til at gøre noget, så anden akt kan begynde. Sætning fire er kun fem ord lang, og den ændrer alt det foregående, for nu er vi i tvivl om, hvorvidt huset skal reddes. Sætning fem svarer på sætning et: Hun har altid taget billeder, og i dag gør hun det ikke.\n\nVi ved stadig ikke, hvad søsteren sagde. Det skal den, der skriver, vide, før kapitel et."
  }
 ],
 "example": {
  "title": "Troldmanden fra Oz",
  "author": "L. Frank Baum",
  "text": "Læs kapitel et til tre, og stop, når Dorothy begiver sig ud på vejen. Det er første akt, og det tager omkring tyve minutter. Skriv ned, hvad der har ændret sig siden første side, og hvad der ikke kan laves om igen. Spring så til kapitel femten, hvor Troldmanden bliver afsløret, og gør det samme.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Fem sætninger",
  "text": "Skriv din fortælling i fem sætninger: første akt, første vendepunkt, anden akt, andet vendepunkt, tredje akt. Har du ikke en fortælling endnu, så lån en person fra bussen.\n\nTjek så tre ting. Får det første vendepunkt nogen til at gøre noget? Er det andet værre end det første? Svarer den sidste sætning på den første?\n\nEr en af sætningerne svær at skrive, har du fundet den del, der har mest brug for dig. Lad der være et hul, og skriv scenen før.\n\nDu kan begynde fortællingen på {{productName}} og bruge de fem sætninger til at give dine akter navne.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Treaktsstruktur: sådan skriver du en handling i tre dele",
  "description": "Hvad treaktsstruktur er, med Troldmanden fra Oz som eksempel. Skriv handlingen i fem sætninger, og reparer så en træg midte trin for trin.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Drei-Akt-Struktur: eine Geschichte in drei Teilen aufbauen
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'de', $json${
 "title": "Drei-Akt-Struktur: eine Geschichte in drei Teilen aufbauen",
 "summary": "Fünf Sätze, zwei Wendepunkte und ein Weg, eine zähe Mitte zu reparieren.",
 "subtitle": "Wie Der Zauberer von Oz gebaut ist, eine Geschichte in fünf Sätzen geplant und eine zähe Mitte Schritt für Schritt repariert.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "Die Drei-Akt-Struktur teilt eine Geschichte in Anfang, Mitte und Ende. Im ersten Akt geht im normalen Leben eines Menschen etwas kaputt. Im zweiten Akt versucht er, es wieder in Ordnung zu bringen, und es wird schwieriger. Im dritten Akt stellt er sich dem Schwersten, und wir erfahren, wie es ausgeht.\n\nDiese Form kennst du schon. So erzählen Leute beim Abendessen von einer schrecklichen Reise. Beigebracht hat es ihnen niemand.\n\nBeim Schreiben hilft sie vor allem an zwei Stellen: vor dem Anfang, um zu sehen, ob genug Geschichte da ist, und wenn es hakt, um herauszufinden, wo die Spannung verloren ging. Hast du heute keins von beiden Problemen, schreib weiter und komm wieder, wenn du eins hast.",
 "steps": [
  {
   "heading": "Sieh dir die drei Akte im Zauberer von Oz an",
   "body": "In [*Der Zauberer von Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) von L. Frank Baum sind die Teile leicht zu erkennen, denn Dorothy will von Anfang bis Ende dasselbe. Sie will nach Hause.\n\n- **Erster Akt.** Dorothy lebt auf einer grauen Farm in Kansas. Ein Wirbelsturm hebt das ganze Haus hoch und setzt sie in einem fremden Land ab.\n- **Erster Wendepunkt.** Sie hört, dass der Zauberer sie vielleicht nach Hause schicken kann. Sie zieht die silbernen Schuhe an und macht sich auf die Suche nach ihm.\n- **Zweiter Akt.** Unterwegs trifft sie auf Freunde und Gefahren. Sie erreicht den Zauberer, und umsonst hilft er nicht. „Töte die böse Hexe des Westens“, sagt er.\n- **Zweiter Wendepunkt.** Sie tut es, fast aus Versehen, und kommt zurück, um ihre Belohnung zu holen. Der Zauberer ist ein gewöhnlicher Mann, der überhaupt nicht zaubern kann.\n- **Dritter Akt.** Sie hat alles getan, was verlangt wurde, und ist immer noch nicht zu Hause. Sie muss einen anderen Weg finden, und es stellt sich heraus, dass sie ihn seit dem ersten Akt an den Füßen trägt.\n\nDie beiden Wendepunkte leisten die meiste Arbeit. Nach jedem gibt es kein Zurück zum alten Plan. Wenn du in deiner Geschichte nur zwei Dinge planst, dann diese."
  },
  {
   "heading": "Die Teile müssen nicht gleich lang sein",
   "body": "Du wirst oft lesen, dass der erste Akt ein Viertel der Geschichte ausmacht, der zweite die Hälfte und der dritte das letzte Viertel. Für einen Film ist das ein brauchbarer Anhaltspunkt. Zähl jetzt die Kapitel in Oz.\n\nDas Buch hat 24. Dorothy bricht in Kapitel drei auf. Bis Kapitel zwölf ist die Hexe weg, und in Kapitel fünfzehn kommt die Wahrheit über den Zauberer heraus. Bleiben noch neun Kapitel, mit einem Ballon, einer neuen Reise und einem Land aus Porzellan.\n\nNach den üblichen Zahlen ist der Schluss viel zu lang. Kinder wünschen ihn sich seit über hundert Jahren vor dem Einschlafen.\n\nNimm die Zahlen also als Frage. Wenn dein erster Akt das halbe Buch füllt, frag dich, worauf man beim Lesen wartet. Hast du eine gute Antwort, lass ihn so. Merkst du, dass du nur Anlauf genommen hast, weißt du, was du streichen kannst."
  },
  {
   "heading": "Eine Handlung in fünf Sätzen schreiben",
   "body": "Hier ist eine Geschichte über Milo, 16, der mit dem Fahrrad Brot ausliefert. Sie braucht einen Satz für jeden Akt und einen für jeden Wendepunkt.\n\n1. **Erster Akt:** Milo hat heimlich die Gitarre seines Bruders verkauft, und eines Morgens sieht er sie in einem Schaufenster.\n2. **Erster Wendepunkt:** Sein Bruder ruft an und sagt, dass er am Freitag nach Hause kommt, also beschließt Milo, sie zurückzukaufen.\n3. **Zweiter Akt:** Er nimmt immer mehr Arbeit an, um das Geld zusammenzubekommen, und kann niemandem sagen, warum.\n4. **Zweiter Wendepunkt:** Am Donnerstag hat er das Geld, und die Gitarre steht nicht mehr im Schaufenster.\n5. **Dritter Akt:** Sein Bruder kommt zur Tür herein, und Milo hat nichts in den Händen als die Wahrheit.\n\nLies deine fünf Sätze und achte auf Folgendes.\n\n- **Bringt Satz zwei jemanden zum Handeln?** Wenn er nur eine Nachricht bringt, frag, was die Person damit macht.\n- **Ist Satz vier schlimmer als Satz zwei?** Er sollte mehr kosten.\n- **Antwortet Satz fünf auf Satz eins?** Wir haben mit einem Geheimnis angefangen, also muss der Schluss etwas mit dem Geheimnis machen.\n\nDas dauert zehn Minuten, und ein Satz ist viel leichter weggeworfen als hundert Seiten."
  },
  {
   "heading": "Erster Akt: Mach etwas kaputt",
   "body": "Der erste Akt zeigt uns ein Leben und macht es dann kaputt. Man nennt das den Auslöser oder das auslösende Ereignis. Das Leben davor ist wichtig, denn was wir nie gesehen haben, kann uns nicht fehlen. Lang muss es aber nicht sein. Eine Seite mit Milo auf dem Rad, wie er Leuten zuwinkt, die ihn mögen, reicht, um zu wissen, was er verlieren könnte.\n\nDer Auslöser darf klein sein. Ein Brief, ein Neuer in der Klasse, ein Preis in einem Fenster. Es muss nur etwas sein, das genau dieser Mensch nicht übergehen kann.\n\nDann kommt der Teil, den viele erste Entwürfe überspringen: Die Person entscheidet sich. Der Wirbelsturm ist Dorothy passiert, aber den Weg hat sie gewählt. Wenn deiner Figur immer nur Dinge passieren, fühlt man sich beim Lesen bald wie auf dem Beifahrersitz.\n\nEine gute Probe ist, diesen Satz zu beenden: *Danach ist es nicht mehr möglich, ...* Für Milo ist es nicht mehr möglich zu hoffen, dass es nie jemand erfährt. Dort endet der erste Akt."
  },
  {
   "heading": "Zweiter Akt: Tausch „und dann“ gegen „deshalb“ und „aber“",
   "body": "In der Mitte werden die meisten Geschichten müde, und es gibt einen einfachen Weg zu sehen, warum. Erzähl sie laut und hör auf die kleinen Wörter zwischen den Ereignissen.\n\n> Milo übernimmt eine zusätzliche Tour, **und dann** hilft er auf dem Markt, **und dann** wäscht er den Lieferwagen des Bäckers.\n\nDie Reihenfolge ist egal. Eins davon könnte wegfallen, und niemand würde es merken. Jetzt verbinde sie.\n\n> Milo übernimmt eine zusätzliche Tour, **deshalb** kommt er zu spät zur Schule, **aber** seine Lehrerin fragt nur, ob zu Hause alles in Ordnung ist, **deshalb** hat er jetzt auch sie belogen. **Aber** sie ruft seine Mutter an.\n\nEins führt zum anderen, und am Ende der Zeile steckt er tiefer drin als am Anfang. Mehr ist mit „steigender Handlung“ nicht gemeint.\n\nProbier es mit deiner eigenen Mitte. Schreib für jede Szene eine kurze Zeile und setz *deshalb*, *aber* oder *und dann* dazwischen. Ein paar „und dann“ sind in Ordnung, und manchmal ist eine ruhige Szene genau das, was wir brauchen. Vier hintereinander zeigen dir meistens die Stelle, an der das Buch weggelegt wird."
  },
  {
   "heading": "Eine zähe Mitte reparieren",
   "body": "Angenommen, du hast alles verbunden, und die Mitte zieht sich immer noch. Oft stellt die Geschichte dann zu lange dieselbe Frage. *Bekommt er das Geld zusammen?* ist drei Kapitel lang eine gute Frage. Im sechsten wollen wir eine neue.\n\nLass also ungefähr in der Mitte etwas passieren, das sich nicht zurücknehmen lässt und das die Frage verändert. Das ist der Mittelpunkt.\n\n- **Vorher:** Am Mittwoch fehlen Milo noch 40 Euro. Er findet noch einen Job.\n- **Nachher:** Am Mittwoch geht Milo am Laden vorbei, und das Fenster ist leer. Die Besitzerin sagt, ein junger Mann habe die Gitarre vor einer Stunde gekauft. Der Mann wusste von dem Aufkleber auf der Rückseite.\n\nSein Bruder ist schon in der Stadt. Er hat die Gitarre, er weiß es, und er hat kein Wort gesagt. Die Frage ist nicht mehr: *Bekommt er das Geld zusammen?* Sie heißt jetzt: *Worauf wartet sein Bruder?* Alles, was wir bisher gelesen haben, sieht anders aus.\n\nDie Änderung hat auch den Plan verschoben. Das leere Fenster kam einen Tag früher, und der zweite Wendepunkt ist jetzt der Moment, in dem Milo seinen Bruder auf der anderen Straßenseite sieht. Das ist normal. Ein Plan ist dazu da, verschoben zu werden.\n\nUm deinen eigenen Mittelpunkt zu finden, schreib auf, worin sich deine Figur sicher ist. Dann sorg dafür, dass eins davon nicht mehr stimmt."
  },
  {
   "heading": "Dritter Akt: Die Antwort hat ihren Preis",
   "body": "Im dritten Akt sind die leichten Wege aufgebraucht. Übrig bleibt das, wovor sich deine Figur von Anfang an gedrückt hat. Für Milo ist es ein einziger ehrlicher Satz.\n\nZwei Dinge helfen einem Schluss.\n\n- **Er kostet etwas.** Wenn sein Bruder sagt „Ich wusste es die ganze Zeit, schon gut“, bevor Milo den Mund aufgemacht hat, kommt Milo ungeschoren davon, und die Geschichte auch.\n- **Er wächst aus dem, was wir gesehen haben.** Die silbernen Schuhe funktionieren, weil Dorothy sie das ganze Buch über getragen hat. Käme am Ende ein Fremder mit einem fliegenden Teppich, kämen wir uns betrogen vor.\n\nWenn du deinen Schluss kennst, geh also zurück und leg etwas davon in den ersten Akt. Es darf winzig sein. Wenn die Brüder auf der Treppe miteinander reden werden, zeig uns die Treppe früh.\n\nNach dem schwersten Moment, dem Höhepunkt, kannst du ziemlich bald aufhören. Baum gibt uns ein letztes Kapitel von wenigen Zeilen. Tante Em gießt den Kohl, sie blickt auf, und Dorothy ist zu Hause."
  },
  {
   "heading": "Leg die Kapitel aus und sieh dir die Form an",
   "body": "Bis jetzt hast du mit Sätzen gearbeitet. Wenn du Kapitel hast oder eine Liste davon, schreib jedes auf eine Karte und leg die Karten in drei Spalten aus. Du siehst dann Dinge, die in einem langen Dokument nicht auffallen.\n\n- Eine Spalte mit zwei Karten neben einer Spalte mit vierzehn.\n- Drei Karten hintereinander mit denselben Leuten im selben Zimmer.\n- Ein Wendepunkt, den du ganz sicher geschrieben hattest, und keine Karte dafür.\n\nAuf {{productName}} geht das im Story Atlas, dem privaten Plan, der zu jeder Geschichte gehört. Öffne „Handlungsstrang“, der mit der Ansicht „Tafel“ beginnt, und wähl dreimal „Akt hinzufügen“. Deine Kapitel warten unter „Ohne Akt“, und du verschiebst jede Karte an ihren Platz. Du kannst den Akten Namen geben, und es hilft, sie nach dem zu benennen, was passiert: „Er versteckt es“, „Er läuft weg“, „Er sagt es“. Findest du für den zweiten Akt keinen Namen, wirkt er vielleicht genau deshalb zäh.\n\nWenn du dort ein Kapitel verschiebst, ändert sich auch sein Platz in der Geschichte. Ist es schon veröffentlicht, wirst du deshalb vorher gefragt. Ein Tisch und ein paar Karteikarten tun es auch, solange niemand ein Fenster aufmacht."
  },
  {
   "heading": "Wenn drei Akte nicht passen",
   "body": "Viele gute Geschichten haben eine andere Form, und manche, die schreiben, denken nie über Form nach.\n\n- **Episoden.** Jedes Kapitel ist ein kleines Abenteuer für sich, und wir kommen wegen der Menschen wieder. Viele Geschichten, die Kapitel für Kapitel erscheinen, funktionieren so.\n- **Ein Kreis.** Jemand endet dort, wo alles anfing, und der Ort sieht anders aus, weil sich die Person verändert hat.\n- **Vier Teile mit einer Wendung im dritten.** Das ist eine alte Form aus China und Japan: vorstellen, entwickeln, wenden, zusammenführen. Der dritte Teil zeigt etwas, das scheinbar nicht dazugehört, und der vierte lässt uns den Zusammenhang sehen. So lässt sich eine Geschichte fast ganz ohne Kampf erzählen.\n- **Dasselbe Ereignis, von mehreren erzählt.** Die Bewegung entsteht aus dem, was jeder von ihnen weiß.\n\nWenn du ohne Plan schreibst, lass den ersten Entwurf seinen eigenen Weg finden. Schreib danach die fünf Sätze über das, was entstanden ist. Vielleicht entdeckst du drei Akte, die du nie geplant hast, oder siehst genau, wo einer fehlt.\n\nWenn eine Geschichte funktioniert, zählt niemand ihre Akte."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "Die Übung unten verlangt fünf Sätze. Schreib zuerst deine eigenen, wenn du kannst. So könnte es aussehen, für eine Frau namens Edda, die mit dem Bus bis zur Endstation fährt.\n\n1. **Erster Akt:** Jeden Sonntag fährt Edda mit dem Bus über die alte Brücke, um das Haus zu fotografieren, in dem sie aufgewachsen ist.\n2. **Erster Wendepunkt:** An einem Sonntag hängt ein Schild am Zaun: Das Haus wird in einer Woche abgerissen. Zum ersten Mal seit Jahren steigt sie dort aus.\n3. **Zweiter Akt:** Sie versucht, es zu retten, aber das Amt hat geschlossen, die Nachbarn wollen die neue Straße, und ihre Schwester, die sie anrufen muss, ist froh, dass es verschwindet.\n4. **Zweiter Wendepunkt:** Ihre Schwester sagt ihr, warum.\n5. **Dritter Akt:** Edda geht am letzten Morgen zum Haus, ohne ihre Kamera.\n\nSatz zwei bringt sie zum Handeln, also kann der zweite Akt beginnen. Satz vier ist nur fünf Wörter lang und verändert alles davor, denn jetzt fragen wir uns, ob das Haus gerettet werden sollte. Satz fünf antwortet auf Satz eins: Sie hat immer Fotos gemacht, und heute macht sie keine.\n\nWas die Schwester gesagt hat, wissen wir noch nicht. Du musst es beim Schreiben wissen, und zwar vor Kapitel eins."
  }
 ],
 "example": {
  "title": "Der Zauberer von Oz",
  "author": "L. Frank Baum",
  "text": "Lies die Kapitel eins bis drei und hör auf, wenn Dorothy sich auf den Weg macht. Das ist der erste Akt, und er dauert ungefähr zwanzig Minuten. Schreib auf, was sich seit der ersten Seite geändert hat und was sich nicht mehr zurückdrehen lässt. Spring dann zu Kapitel fünfzehn, wo der Zauberer entlarvt wird, und mach dasselbe.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Fünf Sätze",
  "text": "Schreib deine Geschichte in fünf Sätzen: erster Akt, erster Wendepunkt, zweiter Akt, zweiter Wendepunkt, dritter Akt. Hast du noch keine Geschichte, leih dir jemanden aus dem Bus.\n\nPrüf dann drei Dinge. Bringt der erste Wendepunkt jemanden dazu, etwas zu tun? Ist der zweite schlimmer als der erste? Antwortet der letzte Satz auf den ersten?\n\nFällt dir einer der Sätze schwer, hast du den Teil gefunden, der dich am meisten braucht. Lass dort eine Lücke und schreib die Szene davor.\n\nDu kannst die Geschichte auf {{productName}} anfangen und mit den fünf Sätzen deine Akte benennen.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Drei-Akt-Struktur: eine Geschichte in drei Teilen aufbauen",
  "description": "Was die Drei-Akt-Struktur ist, am Beispiel des Zauberers von Oz. Schreib deine Handlung in fünf Sätzen und reparier eine zähe Mitte Schritt für Schritt.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: La structure en trois actes : construire une histoire en trois parties
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'fr', $json${
 "title": "La structure en trois actes : construire une histoire en trois parties",
 "summary": "Cinq phrases, deux tournants et une façon de réparer un milieu qui traîne.",
 "subtitle": "Comment est construit Le Magicien d’Oz, une histoire prévue en cinq phrases et un milieu qui traîne, réparé pas à pas.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "La structure en trois actes divise une histoire en un début, un milieu et une fin. Au premier acte, quelque chose vient briser la vie normale de quelqu’un. Au deuxième, cette personne essaie d’arranger les choses, et ça devient plus dur. Au troisième, elle affronte le plus difficile, et on découvre comment ça finit.\n\nCette forme, tu la connais déjà. C’est comme ça que les gens racontent, au dîner, un voyage épouvantable. Personne ne la leur a apprise.\n\nOn s’en sert surtout à deux moments : avant de commencer, pour voir s’il y a assez d’histoire, et quand on est bloqué, pour trouver où ça s’est relâché. Si tu n’as aucun de ces problèmes aujourd’hui, continue d’écrire et reviens quand tu en auras un.",
 "steps": [
  {
   "heading": "Repère les trois actes dans Le Magicien d’Oz",
   "body": "Dans [*Le Magicien d’Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) de L. Frank Baum, les parties sont faciles à voir, parce que Dorothy veut la même chose du début à la fin. Elle veut rentrer chez elle.\n\n- **Premier acte.** Dorothy vit dans une ferme grise du Kansas. Un cyclone emporte toute la maison et la dépose dans un pays étrange.\n- **Premier tournant.** On lui dit que le Magicien pourrait la renvoyer chez elle. Elle met les souliers d’argent et part à sa recherche.\n- **Deuxième acte.** En route, elle rencontre des amis et des dangers. Elle arrive chez le Magicien, et il n’aide pas gratuitement. « Tue la Méchante Sorcière de l’Ouest », dit-il.\n- **Second tournant.** Elle le fait, presque par accident, et revient chercher sa récompense. Le Magicien est un homme ordinaire, sans la moindre magie.\n- **Troisième acte.** Elle a fait tout ce qu’on lui demandait, et elle n’est toujours pas rentrée. Elle doit trouver un autre moyen, et il se trouve qu’elle l’a aux pieds depuis le premier acte.\n\nLes deux tournants font l’essentiel du travail. Après chacun, impossible de revenir au plan d’avant. Si tu ne prévois que deux choses dans ton histoire, prévois celles-là."
  },
  {
   "heading": "Les parties n’ont pas besoin d’être égales",
   "body": "Tu liras souvent que le premier acte fait un quart de l’histoire, le deuxième la moitié et le troisième le dernier quart. Pour un film, c’est un bon repère. Maintenant, compte les chapitres d’Oz.\n\nLe livre en a 24. Dorothy se met en route au chapitre trois. Au chapitre douze, la Sorcière a disparu, et la vérité sur le Magicien éclate au chapitre quinze. Il reste encore neuf chapitres, avec un ballon, un nouveau voyage et un pays en porcelaine.\n\nD’après les chiffres habituels, la fin est beaucoup trop longue. Les enfants la réclament à l’heure du coucher depuis plus de cent ans.\n\nAlors sers-toi des chiffres comme d’une question. Si ton premier acte occupe la moitié du livre, demande-toi ce qu’on attend en te lisant. Si tu as une bonne réponse, n’y touche pas. Si tu remarques que tu étais surtout en train de te préparer, tu sais quoi couper."
  },
  {
   "heading": "Écrire une intrigue en cinq phrases",
   "body": "Voici une histoire sur Milo, 16 ans, qui livre du pain à vélo. Il faut une phrase pour chaque acte et une pour chaque tournant.\n\n1. **Premier acte :** Milo a vendu en secret la guitare de son frère, et un matin il la voit dans la vitrine d’un magasin.\n2. **Premier tournant :** Son frère appelle pour dire qu’il rentre vendredi, alors Milo décide de la racheter.\n3. **Deuxième acte :** Il accepte de plus en plus de travail pour réunir l’argent, et il ne peut dire à personne pourquoi.\n4. **Second tournant :** Jeudi, il a l’argent, et la guitare n’est plus dans la vitrine.\n5. **Troisième acte :** Son frère entre, et Milo n’a rien dans les mains, sauf la vérité.\n\nRelis tes cinq phrases et cherche ceci.\n\n- **La phrase deux fait-elle agir quelqu’un ?** Si elle n’apporte qu’une nouvelle, demande-toi ce que la personne en fait.\n- **La phrase quatre est-elle pire que la phrase deux ?** Elle devrait coûter plus cher.\n- **La phrase cinq répond-elle à la phrase un ?** On a commencé par un secret, donc la fin doit faire quelque chose de ce secret.\n\nÇa prend dix minutes, et il est bien plus facile de jeter une phrase que cent pages."
  },
  {
   "heading": "Premier acte : casse quelque chose",
   "body": "Le premier acte nous montre une vie, puis la casse. On appelle ça l’élément déclencheur. La vie d’avant compte, parce que ce qu’on n’a pas vu ne peut pas nous manquer. Mais elle n’a pas besoin d’être longue. Une page avec Milo sur son vélo, qui salue des gens qui l’aiment bien, suffit pour savoir ce qu’il pourrait perdre.\n\nL’événement peut être petit. Une lettre, un nouveau dans la classe, un prix dans une vitrine. Il faut seulement que cette personne-là ne puisse pas l’ignorer.\n\nVient ensuite la partie que beaucoup de premiers jets sautent : la personne décide. Le cyclone est arrivé à Dorothy, mais la route, elle l’a choisie. Si les choses ne font qu’arriver à ton personnage, on finit par se sentir comme un passager.\n\nUn bon test consiste à terminer cette phrase : *Après ça, il n’est plus possible de…* Pour Milo, il n’est plus possible d’espérer que personne ne le saura jamais. C’est la fin du premier acte."
  },
  {
   "heading": "Deuxième acte : remplace « et puis » par « donc » et « mais »",
   "body": "C’est au milieu que la plupart des histoires se fatiguent, et il y a un moyen simple de voir pourquoi. Raconte-la à voix haute et écoute les petits mots entre les événements.\n\n> Milo prend une tournée de plus, **et puis** il aide au marché, **et puis** il lave la camionnette du boulanger.\n\nOn pourrait les mettre dans n’importe quel ordre. On pourrait en perdre un sans que personne ne le remarque. Maintenant, relie-les.\n\n> Milo prend une tournée de plus, **donc** il arrive en retard au lycée, **mais** sa prof lui demande seulement si tout va bien à la maison, **donc** maintenant il lui a menti, à elle aussi. **Mais** elle appelle sa mère.\n\nChaque chose provoque la suivante, et au bout de la ligne il a plus d’ennuis qu’au début. C’est tout ce que veut dire « la tension monte ».\n\nEssaie avec ton propre milieu. Écris une ligne courte par scène et mets *donc*, *mais* ou *et puis* entre elles. Quelques « et puis », ce n’est pas grave, et parfois une scène calme est exactement ce qu’il nous faut. Quatre d’affilée te montrent en général l’endroit où on repose le livre."
  },
  {
   "heading": "Réparer un milieu qui traîne",
   "body": "Imagine que tu as tout relié et que le milieu traîne encore. Souvent, c’est que l’histoire pose la même question depuis trop longtemps. *Va-t-il trouver l’argent ?* est une bonne question pendant trois chapitres. Au sixième, on en veut une nouvelle.\n\nAlors fais arriver, vers le milieu, une chose qu’on ne peut pas défaire et qui change la question. C’est le point médian de l’histoire.\n\n- **Avant :** Mercredi, il manque encore 40 euros à Milo. Il trouve un travail de plus.\n- **Après :** Mercredi, Milo passe devant le magasin et la vitrine est vide. La patronne dit qu’un jeune homme a acheté la guitare il y a une heure. Le jeune homme connaissait l’autocollant au dos.\n\nSon frère est déjà en ville. Il a la guitare, il sait, et il n’a pas dit un mot. La question n’est plus *va-t-il trouver l’argent ?* Elle est devenue *qu’est-ce que son frère attend ?* Tout ce qu’on a lu jusque-là a changé d’allure.\n\nCe changement a aussi déplacé le plan. La vitrine vide est arrivée un jour plus tôt, et le second tournant est maintenant le moment où Milo voit son frère sur le trottoir d’en face. C’est normal. Un plan est fait pour être déplacé.\n\nPour trouver le tien, fais la liste de ce dont ton personnage est sûr. Puis rends une de ces choses fausse."
  },
  {
   "heading": "Troisième acte : la réponse a un prix",
   "body": "Au troisième acte, les solutions faciles sont épuisées. Il reste ce que ton personnage évite depuis le début. Pour Milo, c’est une seule phrase honnête.\n\nDeux choses aident une fin.\n\n- **Elle coûte quelque chose.** Si son frère dit « je le savais depuis le début, t’inquiète » avant que Milo ait ouvert la bouche, Milo s’en tire à bon compte, et l’histoire aussi.\n- **Elle naît de ce qu’on a vu.** Les souliers d’argent fonctionnent parce que Dorothy les a portés pendant tout le livre. Si un inconnu était arrivé à la fin avec un tapis volant, on se sentirait trompés.\n\nAlors, quand tu connais ta fin, reviens en arrière et laisses-en un morceau dans le premier acte. Il peut être minuscule. Si les deux frères doivent se parler dans l’escalier, montre-nous l’escalier assez tôt.\n\nAprès le moment le plus dur, qu’on appelle le point culminant, tu peux t’arrêter assez vite. Baum nous donne un dernier chapitre de quelques lignes. Tante Em arrose les choux, elle lève les yeux, et Dorothy est rentrée."
  },
  {
   "heading": "Étale tes chapitres et regarde la forme",
   "body": "Jusqu’ici, tu as travaillé avec des phrases. Quand tu as des chapitres, ou une liste de chapitres, écris chacun sur une fiche et étale les fiches en trois colonnes. Tu vois alors des choses qu’on ne voit pas dans un long document.\n\n- Une colonne de deux fiches à côté d’une colonne de quatorze.\n- Trois fiches de suite avec les mêmes personnes dans la même pièce.\n- Un tournant que tu croyais bien avoir écrit, et pas de fiche pour lui.\n\nSur {{productName}}, tu peux faire ça dans Story Atlas, le plan privé qui accompagne chaque histoire. Ouvre « Intrigue », qui commence par la vue « Tableau », et choisis trois fois « Ajouter un acte ». Tes chapitres attendent sous « Sans acte », et tu déplaces chaque fiche à sa place. Tu peux donner un nom aux actes, et ça aide de les nommer d’après ce qui s’y passe : « Il le cache », « Il fuit », « Il le dit ». Si tu ne trouves pas de nom pour le deuxième, c’est peut-être pour ça qu’il paraît lent.\n\nLà, déplacer un chapitre change aussi sa place dans l’histoire, donc si un chapitre est déjà publié, on te pose d’abord la question. Une table et quelques fiches en carton marchent bien aussi, tant que personne n’ouvre la fenêtre."
  },
  {
   "heading": "Quand trois actes ne conviennent pas",
   "body": "Beaucoup de bonnes histoires ont une autre forme, et certains auteurs ne pensent jamais à la forme.\n\n- **Des épisodes.** Chaque chapitre est une petite aventure à part entière, et on revient pour les personnages. Beaucoup d’histoires publiées chapitre par chapitre fonctionnent comme ça.\n- **Un cercle.** Quelqu’un finit là où tout a commencé, et l’endroit paraît différent parce que cette personne a changé.\n- **Quatre parties avec un retournement dans la troisième.** C’est une forme ancienne en Chine et au Japon : présenter, développer, retourner, réunir. La troisième partie montre une chose qui semble sans rapport, et la quatrième nous laisse voir le lien. Elle peut porter une histoire presque sans aucun combat.\n- **Le même événement, raconté par plusieurs personnes.** Le mouvement vient de ce que chacune sait.\n\nSi tu écris sans plan, laisse le premier jet trouver son chemin. Ensuite, écris les cinq phrases sur ce que tu as fait. Tu découvriras peut-être trois actes que tu n’avais jamais prévus, ou tu verras exactement où il en manque un.\n\nQuand une histoire fonctionne, personne ne compte ses actes."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous demande cinq phrases. Écris d’abord les tiennes, si tu peux. Voici ce que ça pourrait donner, pour une femme appelée Elsa qui prend le bus jusqu’au terminus.\n\n1. **Premier acte :** Chaque dimanche, Elsa prend le bus qui passe le vieux pont pour photographier la maison où elle a grandi.\n2. **Premier tournant :** Un dimanche, il y a une pancarte sur la clôture : la maison sera démolie dans une semaine. Elle descend là pour la première fois depuis des années.\n3. **Deuxième acte :** Elle essaie de la sauver, mais le bureau est fermé, les voisins veulent la nouvelle route, et sa sœur, qu’elle doit bien appeler, est contente que la maison disparaisse.\n4. **Second tournant :** Sa sœur lui dit pourquoi.\n5. **Troisième acte :** Elsa va à la maison le dernier matin, sans son appareil photo.\n\nLa phrase deux la fait agir, donc le deuxième acte peut commencer. La phrase quatre ne fait que cinq mots, et elle change tout ce qui précède, parce qu’on se demande maintenant s’il faut sauver cette maison. La phrase cinq répond à la phrase un : elle a toujours pris des photos, et aujourd’hui elle n’en prend pas.\n\nOn ne sait toujours pas ce que la sœur a dit. La personne qui écrit doit le savoir, avant le chapitre un."
  }
 ],
 "example": {
  "title": "Le Magicien d’Oz",
  "author": "L. Frank Baum",
  "text": "Lis les chapitres un à trois et arrête-toi quand Dorothy prend la route. C’est le premier acte, et il se lit en vingt minutes environ. Note ce qui a changé depuis la première page et ce qu’on ne peut plus ramener en arrière. Puis saute au chapitre quinze, où le Magicien est démasqué, et fais la même chose.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Cinq phrases",
  "text": "Écris ton histoire en cinq phrases : premier acte, premier tournant, deuxième acte, second tournant, troisième acte. Si tu n’as pas encore d’histoire, emprunte quelqu’un dans le bus.\n\nVérifie ensuite trois choses. Le premier tournant fait-il faire quelque chose à quelqu’un ? Le second est-il pire que le premier ? La dernière phrase répond-elle à la première ?\n\nSi une des phrases est difficile à écrire, tu as trouvé la partie qui a le plus besoin de toi. Laisse un blanc à cet endroit et écris la scène d’avant.\n\nTu peux commencer l’histoire sur {{productName}} et te servir des cinq phrases pour donner un nom à tes actes.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Structure en trois actes : écrire une intrigue en trois parties",
  "description": "La structure en trois actes, avec Le Magicien d’Oz comme exemple. Écris ton intrigue en cinq phrases, puis répare un milieu qui traîne, pas à pas.",
  "hidden": false
 }
}$json$::jsonb);

-- es: La estructura en tres actos: cómo armar una historia en tres partes
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'es', $json${
 "title": "La estructura en tres actos: cómo armar una historia en tres partes",
 "summary": "Cinco frases, dos giros y una manera de arreglar una parte central lenta.",
 "subtitle": "Cómo está hecho El mago de Oz, una historia planeada en cinco frases y una parte central lenta arreglada paso a paso.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "La estructura en tres actos divide una historia en principio, medio y final. En el primer acto, algo rompe la vida normal de una persona. En el segundo, esa persona intenta arreglarlo y cada vez es más difícil. En el tercero se enfrenta a lo más duro, y descubrimos cómo termina.\n\nEsta forma ya la conoces. Así cuenta la gente, en la cena, un viaje horrible. Nadie se la enseñó.\n\nAl escribir se usa sobre todo en dos momentos: antes de empezar, para ver si hay historia suficiente, y cuando te atascas, para averiguar dónde se aflojó. Si hoy no tienes ninguno de esos problemas, sigue escribiendo y vuelve cuando lo tengas.",
 "steps": [
  {
   "heading": "Mira los tres actos en El mago de Oz",
   "body": "En [*El mago de Oz*](/s/the-wonderful-wizard-of-oz-iit1r3), de L. Frank Baum, las partes se ven con facilidad, porque Dorothy quiere lo mismo de principio a fin. Quiere volver a casa.\n\n- **Primer acto.** Dorothy vive en una granja gris de Kansas. Un ciclón levanta la casa entera y la deja en un país extraño.\n- **Primer giro.** Le dicen que quizá el Mago pueda mandarla a casa. Se pone los zapatos de plata y sale a buscarlo.\n- **Segundo acto.** Por el camino encuentra amigos y peligros. Llega hasta el Mago, y el Mago no ayuda gratis. “Mata a la Malvada Bruja del Oeste”, le dice.\n- **Segundo giro.** Lo hace, casi sin querer, y vuelve por su recompensa. El Mago es un hombre corriente sin nada de magia.\n- **Tercer acto.** Ha hecho todo lo que le pidieron y sigue sin estar en casa. Tiene que encontrar otra manera, y resulta que la lleva en los pies desde el primer acto.\n\nLos dos giros hacen casi todo el trabajo. Después de cada uno, ya no se puede volver al plan anterior. Si solo vas a planear dos cosas de tu historia, planea esas."
  },
  {
   "heading": "Las partes no tienen que ser iguales",
   "body": "Leerás a menudo que el primer acto es un cuarto de la historia, el segundo la mitad y el tercero el último cuarto. Para una película es una buena guía. Ahora cuenta los capítulos de Oz.\n\nEl libro tiene 24. Dorothy se pone en marcha en el capítulo tres. En el doce la Bruja ya no está, y la verdad sobre el Mago sale a la luz en el quince. Quedan nueve capítulos más, con un globo, un viaje nuevo y un país hecho de porcelana.\n\nSegún los números de siempre, el final es larguísimo. Los niños llevan más de cien años pidiéndolo a la hora de dormir.\n\nAsí que usa los números como una pregunta. Si tu primer acto ocupa medio libro, pregúntate qué está esperando quien lo lee. Si tienes una buena respuesta, déjalo así. Si te das cuenta de que te estabas preparando, ya sabes qué cortar."
  },
  {
   "heading": "Cómo escribir una trama en cinco frases",
   "body": "Aquí hay una historia sobre Milo, de 16 años, que reparte pan en bicicleta. Lleva una frase por cada acto y una por cada giro.\n\n1. **Primer acto:** Milo vendió en secreto la guitarra de su hermano, y una mañana la ve en el escaparate de una tienda.\n2. **Primer giro:** Su hermano llama para decir que vuelve a casa el viernes, así que Milo decide volver a comprarla.\n3. **Segundo acto:** Acepta cada vez más trabajo para juntar el dinero, y no puede decirle a nadie por qué.\n4. **Segundo giro:** El jueves tiene el dinero, y la guitarra ya no está en el escaparate.\n5. **Tercer acto:** Su hermano entra por la puerta, y Milo no tiene en las manos nada más que la verdad.\n\nLee tus cinco frases y busca esto.\n\n- **¿La frase dos hace que alguien actúe?** Si solo trae una noticia, pregunta qué hace la persona con ella.\n- **¿La frase cuatro es peor que la dos?** Debería costar más.\n- **¿La frase cinco responde a la uno?** Empezamos con un secreto, así que el final tiene que hacer algo con el secreto.\n\nSon diez minutos, y es mucho más fácil tirar una frase que cien páginas."
  },
  {
   "heading": "Primer acto: rompe algo",
   "body": "El primer acto nos enseña una vida y luego la rompe. A eso se le llama incidente desencadenante. La vida de antes importa, porque no podemos echar de menos lo que no hemos visto. Pero no hace falta que sea larga. Una página de Milo en su bicicleta, saludando a gente que lo quiere, basta para saber qué podría perder.\n\nLo que pasa puede ser pequeño. Una carta, un chico nuevo en clase, un precio en un escaparate. Solo tiene que ser algo que esta persona no pueda pasar por alto.\n\nDespués viene la parte que muchos primeros borradores se saltan: la persona decide. El ciclón le ocurrió a Dorothy, pero el camino lo eligió ella. Si a tu personaje solo le pasan cosas, al leer empezamos a sentirnos pasajeros.\n\nUna buena prueba es terminar esta frase: *Después de esto, ya no es posible...* Para Milo, ya no es posible esperar que nadie se entere nunca. Ahí termina el primer acto."
  },
  {
   "heading": "Segundo acto: cambia “y luego” por “así que” y “pero”",
   "body": "En el medio es donde se cansan casi todas las historias, y hay una manera sencilla de ver por qué. Cuéntala en voz alta y escucha las palabritas que hay entre los sucesos.\n\n> Milo hace un reparto más, **y luego** ayuda en el mercado, **y luego** lava la furgoneta del panadero.\n\nPodrían ir en cualquier orden. Podrías perder uno y nadie se daría cuenta. Ahora conéctalos.\n\n> Milo hace un reparto más, **así que** llega tarde a clase, **pero** su profesora solo le pregunta si todo va bien en casa, **así que** ahora también le ha mentido a ella. **Pero** ella llama a su madre.\n\nCada cosa provoca la siguiente, y al final de la línea está en un lío mayor que al principio. Eso es todo lo que significa “la tensión sube”.\n\nPruébalo con tu propia parte central. Escribe una línea corta por cada escena y pon entre ellas *así que*, *pero* o *y luego*. Unos cuantos “y luego” no hacen daño, y a veces una escena tranquila es justo lo que necesitamos. Cuatro seguidos suelen señalar el lugar donde alguien deja el libro."
  },
  {
   "heading": "Arregla una parte central lenta",
   "body": "Supón que lo has conectado todo y la parte central sigue haciéndose larga. Muchas veces la historia lleva demasiado tiempo haciendo la misma pregunta. *¿Conseguirá el dinero?* es una buena pregunta durante tres capítulos. En el sexto queremos otra.\n\nAsí que haz que ocurra, hacia la mitad, algo que no se pueda deshacer y que cambie la pregunta. Es el punto medio.\n\n- **Antes:** El miércoles a Milo todavía le falta una parte del dinero. Encuentra un trabajo más.\n- **Después:** El miércoles Milo pasa por la tienda y el escaparate está vacío. La dueña dice que un joven compró la guitarra hace una hora. El joven sabía lo de la pegatina de atrás.\n\nSu hermano ya está en la ciudad. Tiene la guitarra, lo sabe todo y no ha dicho ni una palabra. La pregunta ya no es *¿conseguirá el dinero?* Ahora es *¿a qué está esperando su hermano?* Todo lo que hemos leído hasta aquí se ve distinto.\n\nEl cambio también movió el plan. El escaparate vacío llegó un día antes, y el segundo giro es ahora el momento en que Milo ve a su hermano al otro lado de la calle. Es normal. Un plan está para moverlo.\n\nPara encontrar el tuyo, haz una lista de las cosas de las que tu personaje está seguro. Luego haz que una de ellas deje de ser verdad."
  },
  {
   "heading": "Tercer acto: que la respuesta cueste",
   "body": "En el tercer acto ya se han gastado las salidas fáciles. Queda lo que tu personaje lleva evitando desde el principio. Para Milo es una sola frase sincera.\n\nDos cosas ayudan a un final.\n\n- **Cuesta algo.** Si su hermano dice “lo sabía desde el principio, tranquilo” antes de que Milo haya abierto la boca, Milo se libra sin pagar nada, y la historia también.\n- **Crece de lo que hemos visto.** Los zapatos de plata funcionan porque Dorothy los ha llevado durante todo el libro. Si al final hubiera aparecido un desconocido con una alfombra voladora, nos parecería una trampa.\n\nAsí que, cuando sepas tu final, vuelve atrás y deja algo de él en el primer acto. Puede ser diminuto. Si los hermanos van a hablar en la escalera, déjanos ver pronto la escalera.\n\nDespués del momento más difícil, que se llama clímax, puedes parar bastante pronto. Baum nos da un último capítulo de unas pocas líneas. La tía Em está regando las coles, levanta la vista, y Dorothy está en casa."
  },
  {
   "heading": "Extiende tus capítulos y mira la forma",
   "body": "Hasta ahora has trabajado con frases. Cuando tengas capítulos, o una lista de ellos, escribe cada uno en una tarjeta y extiende las tarjetas en tres columnas. Verás cosas que no se ven en un documento largo.\n\n- Una columna con dos tarjetas al lado de otra con catorce.\n- Tres tarjetas seguidas con la misma gente en el mismo cuarto.\n- Un giro que creías haber escrito, y ninguna tarjeta para él.\n\nEn {{productName}} puedes hacerlo en Story Atlas, el plan privado que acompaña a cada historia. Abre “Trama”, que empieza en la vista “Tablero”, y elige “Agregar un acto” tres veces. Tus capítulos esperan en “Sin acto”, y tú mueves cada tarjeta a su lugar. Puedes ponerles nombre a los actos, y ayuda llamarlos por lo que ocurre: “Lo esconde”, “Huye”, “Lo cuenta”. Si no encuentras un nombre para el segundo, quizá por eso se siente lento.\n\nAl mover ahí un capítulo también cambia su lugar en la historia, así que, si ya está publicado, antes verás una pregunta. Una mesa y unas tarjetas de papel también sirven, siempre que nadie abra una ventana."
  },
  {
   "heading": "Cuando tres actos no encajan",
   "body": "Muchas buenas historias tienen otra forma, y hay quien escribe sin pensar nunca en la forma.\n\n- **Episodios.** Cada capítulo es una pequeña aventura propia, y volvemos por los personajes. Muchas historias que se publican capítulo a capítulo funcionan así.\n- **Un círculo.** Alguien termina donde empezó, y el lugar se ve distinto porque esa persona ha cambiado.\n- **Cuatro partes con un giro en la tercera.** Es una forma antigua de China y Japón: presentar, desarrollar, girar, reunir. La tercera parte muestra algo que parece no tener relación, y la cuarta nos deja ver el vínculo. Puede sostener una historia casi sin ninguna pelea.\n- **El mismo suceso, contado por varias personas.** El movimiento viene de lo que sabe cada una.\n\nSi escribes sin plan, deja que el primer borrador encuentre su camino. Después escribe las cinco frases sobre lo que has hecho. Quizá descubras tres actos que nunca planeaste, o veas exactamente dónde falta uno.\n\nCuando una historia funciona, nadie le cuenta los actos."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo pide cinco frases. Escribe antes las tuyas, si puedes. Podría quedar así, para una mujer llamada Elsa que va en autobús hasta el final de la línea.\n\n1. **Primer acto:** Todos los domingos Elsa toma el autobús que cruza el puente viejo para fotografiar la casa donde creció.\n2. **Primer giro:** Un domingo hay un letrero en la valla: van a derribar la casa dentro de una semana. Se baja ahí por primera vez en años.\n3. **Segundo acto:** Intenta salvarla, pero la oficina está cerrada, los vecinos quieren la carretera nueva, y su hermana, a la que no le queda más remedio que llamar, se alegra de que la casa desaparezca.\n4. **Segundo giro:** Su hermana le cuenta por qué.\n5. **Tercer acto:** Elsa va a la casa la última mañana, sin la cámara.\n\nLa frase dos la hace actuar, así que puede empezar el segundo acto. La frase cuatro tiene solo seis palabras y cambia todo lo anterior, porque ahora nos preguntamos si esa casa debería salvarse. La frase cinco responde a la uno: siempre tomaba fotos, y hoy no.\n\nSeguimos sin saber qué dijo la hermana. Quien escribe tiene que saberlo, antes del capítulo uno."
  }
 ],
 "example": {
  "title": "El mago de Oz",
  "author": "L. Frank Baum",
  "text": "Lee los capítulos uno a tres y detente cuando Dorothy se ponga en camino. Ese es el primer acto, y lleva unos veinte minutos. Apunta qué ha cambiado desde la primera página y qué ya no se puede deshacer. Luego salta al capítulo quince, donde descubren al Mago, y haz lo mismo.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Cinco frases",
  "text": "Escribe tu historia en cinco frases: primer acto, primer giro, segundo acto, segundo giro, tercer acto. Si todavía no tienes historia, pide prestada a una persona del autobús.\n\nLuego comprueba tres cosas. ¿El primer giro hace que alguien haga algo? ¿El segundo es peor que el primero? ¿La última frase responde a la primera?\n\nSi una de las frases cuesta, has encontrado la parte que más te necesita. Deja un hueco ahí y escribe la escena anterior.\n\nPuedes empezar la historia en {{productName}} y usar las cinco frases para ponerles nombre a tus actos.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Estructura en tres actos: escribir una trama en tres partes",
  "description": "Qué es la estructura en tres actos, con El mago de Oz como ejemplo. Escribe tu trama en cinco frases y arregla una parte central lenta paso a paso.",
  "hidden": false
 }
}$json$::jsonb);

-- it: La struttura in tre atti: come costruire una storia in tre parti
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'it', $json${
 "title": "La struttura in tre atti: come costruire una storia in tre parti",
 "summary": "Cinque frasi, due svolte e un modo per riparare una parte centrale lenta.",
 "subtitle": "Com’è costruito Il mago di Oz, una storia progettata in cinque frasi e una parte centrale lenta riparata passo dopo passo.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "La struttura in tre atti divide una storia in inizio, centro e fine. Nel primo atto qualcosa rompe la vita normale di una persona. Nel secondo questa persona prova a rimettere le cose a posto, e diventa più difficile. Nel terzo affronta la parte più dura, e scopriamo come va a finire.\n\nQuesta forma la conosci già. È così che la gente racconta a cena un viaggio terribile. Nessuno gliel’ha insegnata.\n\nQuando si scrive serve soprattutto in due momenti: prima di cominciare, per vedere se c’è abbastanza storia, e quando ci si blocca, per capire dove si è allentata. Se oggi non hai nessuno dei due problemi, continua a scrivere e torna quando ce l’hai.",
 "steps": [
  {
   "heading": "Guarda i tre atti nel Mago di Oz",
   "body": "Nel [*Mago di Oz*](/s/the-wonderful-wizard-of-oz-iit1r3) di L. Frank Baum le parti si vedono bene, perché Dorothy vuole la stessa cosa dall’inizio alla fine. Vuole tornare a casa.\n\n- **Primo atto.** Dorothy vive in una fattoria grigia del Kansas. Un ciclone solleva tutta la casa e la lascia in un paese strano.\n- **Prima svolta.** Le dicono che forse il Mago può rimandarla a casa. Si mette le scarpette d’argento e parte a cercarlo.\n- **Secondo atto.** Per strada incontra amici e pericoli. Arriva dal Mago, e lui non aiuta gratis. “Uccidi la Malvagia Strega dell’Ovest”, le dice.\n- **Seconda svolta.** Lo fa, quasi senza volerlo, e torna a prendere la ricompensa. Il Mago è un uomo qualunque, senza un briciolo di magia.\n- **Terzo atto.** Ha fatto tutto quello che le hanno chiesto e non è ancora a casa. Deve trovare un’altra strada, e si scopre che ce l’ha ai piedi dal primo atto.\n\nLe due svolte fanno quasi tutto il lavoro. Dopo ognuna, non si può più tornare al piano di prima. Se della tua storia progetti solo due cose, progetta quelle."
  },
  {
   "heading": "Le parti non devono essere uguali",
   "body": "Leggerai spesso che il primo atto è un quarto della storia, il secondo la metà e il terzo l’ultimo quarto. Per un film è una buona indicazione. Adesso conta i capitoli di Oz.\n\nIl libro ne ha 24. Dorothy si mette in cammino nel capitolo tre. Al capitolo dodici la Strega non c’è più, e la verità sul Mago viene fuori nel capitolo quindici. Restano altri nove capitoli, con una mongolfiera, un nuovo viaggio e un paese fatto di porcellana.\n\nSecondo i numeri soliti, il finale è lunghissimo. I bambini lo chiedono all’ora della nanna da più di cent’anni.\n\nPerciò usa i numeri come una domanda. Se il tuo primo atto occupa mezzo libro, chiediti che cosa sta aspettando chi legge. Se hai una buona risposta, lascialo così. Se ti accorgi che ti stavi solo preparando, sai che cosa tagliare."
  },
  {
   "heading": "Come scrivere una trama in cinque frasi",
   "body": "Ecco una storia su Milo, 16 anni, che consegna il pane in bicicletta. Ci vuole una frase per ogni atto e una per ogni svolta.\n\n1. **Primo atto:** Milo ha venduto di nascosto la chitarra di suo fratello, e una mattina la vede nella vetrina di un negozio.\n2. **Prima svolta:** Suo fratello chiama per dire che venerdì torna a casa, così Milo decide di ricomprarla.\n3. **Secondo atto:** Accetta sempre più lavoro per mettere insieme i soldi, e non può dire a nessuno perché.\n4. **Seconda svolta:** Giovedì ha i soldi, e la chitarra non è più in vetrina.\n5. **Terzo atto:** Suo fratello entra, e Milo non ha niente in mano tranne la verità.\n\nLeggi le tue cinque frasi e cerca queste cose.\n\n- **La frase due spinge qualcuno ad agire?** Se porta solo una notizia, chiediti che cosa ne fa quella persona.\n- **La frase quattro è peggio della due?** Dovrebbe costare di più.\n- **La frase cinque risponde alla uno?** Abbiamo cominciato con un segreto, quindi il finale deve farne qualcosa.\n\nCi vogliono dieci minuti, ed è molto più facile buttare via una frase che cento pagine."
  },
  {
   "heading": "Primo atto: rompi qualcosa",
   "body": "Il primo atto ci mostra una vita e poi la rompe. Si chiama incidente scatenante. La vita di prima conta, perché non può mancarci quello che non abbiamo visto. Ma non serve che sia lunga. Una pagina con Milo in bicicletta, che saluta persone che gli vogliono bene, basta per sapere che cosa potrebbe perdere.\n\nQuello che succede può essere piccolo. Una lettera, un nuovo compagno di classe, un prezzo in una vetrina. Deve solo essere qualcosa che questa persona non può ignorare.\n\nPoi viene la parte che molte prime bozze saltano: la persona decide. Il ciclone è capitato a Dorothy, ma la strada l’ha scelta lei. Se al tuo personaggio le cose capitano e basta, chi legge comincia a sentirsi un passeggero.\n\nUna buona prova è finire questa frase: *Dopo questo, non è più possibile...* Per Milo non è più possibile sperare che nessuno lo scopra mai. Lì finisce il primo atto."
  },
  {
   "heading": "Secondo atto: cambia “e poi” con “quindi” e “ma”",
   "body": "È al centro che quasi tutte le storie si stancano, e c’è un modo semplice per capire perché. Raccontala ad alta voce e ascolta le paroline tra un fatto e l’altro.\n\n> Milo fa un giro in più, **e poi** dà una mano al mercato, **e poi** lava il furgone del fornaio.\n\nPotrebbero stare in qualsiasi ordine. Potresti perderne uno e nessuno se ne accorgerebbe. Adesso collegali.\n\n> Milo fa un giro in più, **quindi** arriva tardi a scuola, **ma** la professoressa gli chiede solo se a casa va tutto bene, **quindi** adesso ha mentito anche a lei. **Ma** lei telefona a sua madre.\n\nOgni cosa provoca la successiva, e alla fine della riga è in un guaio più grosso che all’inizio. “La tensione cresce” vuol dire soltanto questo.\n\nProva con la tua parte centrale. Scrivi una riga breve per ogni scena e metti in mezzo *quindi*, *ma* o *e poi*. Qualche “e poi” va bene, e a volte una scena tranquilla è proprio quello che ci serve. Quattro di fila di solito ti mostrano il punto in cui si mette giù il libro."
  },
  {
   "heading": "Ripara una parte centrale lenta",
   "body": "Metti che hai collegato tutto e il centro si trascina ancora. Spesso è perché la storia fa la stessa domanda da troppo tempo. *Troverà i soldi?* è una buona domanda per tre capitoli. Al sesto ne vogliamo una nuova.\n\nAllora fai succedere, verso la metà, qualcosa che non si può disfare e che cambia la domanda. È il punto centrale.\n\n- **Prima:** Mercoledì a Milo mancano ancora 40 euro. Trova un altro lavoretto.\n- **Dopo:** Mercoledì Milo passa davanti al negozio e la vetrina è vuota. La proprietaria dice che un giovane ha comprato la chitarra un’ora fa. Il giovane sapeva dell’adesivo sul retro.\n\nSuo fratello è già in città. Ha la chitarra, sa tutto e non ha detto una parola. La domanda non è più *troverà i soldi?* È diventata *che cosa aspetta suo fratello?* Tutto quello che abbiamo letto finora ha un altro aspetto.\n\nIl cambiamento ha spostato anche il piano. La vetrina vuota è arrivata un giorno prima, e la seconda svolta adesso è il momento in cui Milo vede suo fratello dall’altra parte della strada. È normale. Un piano è fatto per essere spostato.\n\nPer trovare il tuo, elenca le cose di cui il tuo personaggio è sicuro. Poi fai in modo che una non sia più vera."
  },
  {
   "heading": "Terzo atto: la risposta ha un prezzo",
   "body": "Al terzo atto le vie facili sono finite. Resta la cosa che il tuo personaggio evita dall’inizio. Per Milo è una sola frase sincera.\n\nDue cose aiutano un finale.\n\n- **Costa qualcosa.** Se suo fratello dice “lo sapevo da sempre, tranquillo” prima che Milo abbia aperto bocca, Milo se la cava senza pagare niente, e la storia anche.\n- **Nasce da quello che abbiamo visto.** Le scarpette d’argento funzionano perché Dorothy le ha portate per tutto il libro. Se alla fine fosse arrivato uno sconosciuto con un tappeto volante, ci saremmo sentiti imbrogliati.\n\nPerciò, quando conosci il finale, torna indietro e lasciane un pezzetto nel primo atto. Può essere minuscolo. Se i due fratelli si parleranno sulle scale, facci vedere presto le scale.\n\nDopo il momento più difficile, che si chiama climax, puoi fermarti abbastanza in fretta. Baum ci dà un ultimo capitolo di poche righe. Zia Em sta annaffiando i cavoli, alza gli occhi, e Dorothy è a casa."
  },
  {
   "heading": "Stendi i capitoli e guarda la forma",
   "body": "Finora hai lavorato con le frasi. Quando hai dei capitoli, o un elenco di capitoli, scrivi ognuno su un cartoncino e stendi i cartoncini in tre colonne. Vedi cose che in un documento lungo non si vedono.\n\n- Una colonna con due cartoncini accanto a una con quattordici.\n- Tre cartoncini di fila con le stesse persone nella stessa stanza.\n- Una svolta che credevi di avere scritto, e nessun cartoncino per lei.\n\nSu {{productName}} puoi farlo in Story Atlas, il piano privato che accompagna ogni storia. Apri “Filo narrativo”, che comincia con la vista “Lavagna”, e scegli “Aggiungi un atto” tre volte. I tuoi capitoli aspettano sotto “Senza atto”, e tu sposti ogni cartoncino al suo posto. Puoi dare un nome agli atti, e aiuta chiamarli con quello che succede: “Lo nasconde”, “Scappa”, “Lo dice”. Se non trovi un nome per il secondo, forse è per questo che sembra lento.\n\nSpostare lì un capitolo cambia anche il suo posto nella storia, quindi se un capitolo è già pubblicato ti viene chiesta prima una conferma. Vanno bene anche un tavolo e qualche cartoncino, purché nessuno apra una finestra."
  },
  {
   "heading": "Quando tre atti non vanno bene",
   "body": "Tante belle storie hanno un’altra forma, e c’è chi scrive senza pensare mai alla forma.\n\n- **Episodi.** Ogni capitolo è una piccola avventura a sé, e torniamo per i personaggi. Molte storie pubblicate un capitolo alla volta funzionano così.\n- **Un cerchio.** Qualcuno finisce dove aveva cominciato, e il posto sembra diverso perché quella persona è cambiata.\n- **Quattro parti con una svolta nella terza.** È una forma antica in Cina e in Giappone: presentare, sviluppare, girare, riunire. La terza parte mostra qualcosa che sembra non c’entrare, e la quarta ci fa vedere il legame. Può reggere una storia quasi senza nessuno scontro.\n- **Lo stesso fatto, raccontato da più persone.** Il movimento viene da quello che sa ognuna.\n\nSe scrivi senza un piano, lascia che la prima bozza trovi la sua strada. Dopo, scrivi le cinque frasi su quello che hai fatto. Forse scoprirai tre atti che non avevi mai progettato, o vedrai esattamente dove ne manca uno.\n\nQuando una storia funziona, nessuno ne conta gli atti."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto chiede cinque frasi. Scrivi prima le tue, se puoi. Potrebbe andare così, per una donna di nome Edda che prende l’autobus fino al capolinea.\n\n1. **Primo atto:** Ogni domenica Edda prende l’autobus che passa sul vecchio ponte per fotografare la casa in cui è cresciuta.\n2. **Prima svolta:** Una domenica c’è un cartello sul recinto: la casa sarà demolita tra una settimana. Scende lì per la prima volta dopo anni.\n3. **Secondo atto:** Prova a salvarla, ma l’ufficio è chiuso, i vicini vogliono la strada nuova, e sua sorella, che le tocca chiamare, è contenta che la casa sparisca.\n4. **Seconda svolta:** Sua sorella le dice perché.\n5. **Terzo atto:** Edda va alla casa l’ultima mattina, senza la macchina fotografica.\n\nLa frase due la spinge ad agire, quindi il secondo atto può cominciare. La frase quattro è lunga solo cinque parole e cambia tutto quello che viene prima, perché adesso ci chiediamo se quella casa vada salvata. La frase cinque risponde alla uno: ha sempre fatto fotografie, e oggi no.\n\nNon sappiamo ancora che cosa ha detto la sorella. Chi scrive deve saperlo, prima del capitolo uno."
  }
 ],
 "example": {
  "title": "Il mago di Oz",
  "author": "L. Frank Baum",
  "text": "Leggi i capitoli da uno a tre e fermati quando Dorothy si mette in cammino. Quello è il primo atto, e ci vogliono una ventina di minuti. Scrivi che cosa è cambiato dalla prima pagina e che cosa non può più tornare come prima. Poi salta al capitolo quindici, dove il Mago viene smascherato, e fai lo stesso.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Cinque frasi",
  "text": "Scrivi la tua storia in cinque frasi: primo atto, prima svolta, secondo atto, seconda svolta, terzo atto. Se non hai ancora una storia, prendi in prestito una persona dall’autobus.\n\nPoi controlla tre cose. La prima svolta fa fare qualcosa a qualcuno? La seconda è peggio della prima? L’ultima frase risponde alla prima?\n\nSe una delle frasi è difficile da scrivere, hai trovato la parte che ha più bisogno di te. Lascia lì un vuoto e scrivi la scena prima.\n\nPuoi cominciare la storia su {{productName}} e usare le cinque frasi per dare un nome ai tuoi atti.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Struttura in tre atti: come scrivere una trama in tre parti",
  "description": "Che cos’è la struttura in tre atti, con Il mago di Oz come esempio. Scrivi la trama in cinque frasi, poi ripara una parte centrale lenta.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Estrutura em três atos: como montar uma história em três partes
select pg_temp.publish_guide_translation('story-structure-in-three-parts', 'pt', $json${
 "title": "Estrutura em três atos: como montar uma história em três partes",
 "summary": "Cinco frases, duas viradas e um jeito de consertar um meio que se arrasta.",
 "subtitle": "Como O Mágico de Oz é construído, uma história planejada em cinco frases e um meio que se arrasta, consertado passo a passo.",
 "area": "scenes-and-structure",
 "level": "going_further",
 "order": 4,
 "minutes": 13,
 "intro": "A estrutura em três atos divide uma história em começo, meio e fim. No primeiro ato, alguma coisa quebra a vida normal de uma pessoa. No segundo, ela tenta consertar, e fica mais difícil. No terceiro, enfrenta a parte mais dura, e descobrimos como termina.\n\nEssa forma você já conhece. É assim que as pessoas contam, no jantar, uma viagem horrível. Ninguém ensinou.\n\nQuem escreve a usa principalmente em dois momentos: antes de começar, para ver se há história suficiente, e quando empaca, para descobrir onde ela afrouxou. Se hoje você não tem nenhum desses problemas, continue escrevendo e volte quando tiver.",
 "steps": [
  {
   "heading": "Veja os três atos em O Mágico de Oz",
   "body": "Em [*O Mágico de Oz*](/s/the-wonderful-wizard-of-oz-iit1r3), de L. Frank Baum, é fácil ver as partes, porque Dorothy quer a mesma coisa do começo ao fim. Ela quer voltar para casa.\n\n- **Primeiro ato.** Dorothy mora numa fazenda cinzenta do Kansas. Um ciclone levanta a casa inteira e a deixa num país estranho.\n- **Primeira virada.** Dizem a ela que talvez o Mágico possa mandá-la para casa. Ela calça os sapatos de prata e sai para procurá-lo.\n- **Segundo ato.** No caminho, encontra amigos e perigos. Chega até o Mágico, e ele não ajuda de graça. “Mate a Bruxa Má do Oeste”, diz.\n- **Segunda virada.** Ela faz isso, quase sem querer, e volta para buscar a recompensa. O Mágico é um homem comum, sem magia nenhuma.\n- **Terceiro ato.** Ela fez tudo o que pediram e ainda não está em casa. Precisa achar outro jeito, e descobre que ele está nos seus pés desde o primeiro ato.\n\nAs duas viradas fazem a maior parte do trabalho. Depois de cada uma, não dá mais para voltar ao plano antigo. Se você só for planejar duas coisas na sua história, planeje essas."
  },
  {
   "heading": "As partes não precisam ser iguais",
   "body": "Você vai ler muitas vezes que o primeiro ato é um quarto da história, o segundo é metade e o terceiro é o último quarto. Para um filme, é uma boa referência. Agora conte os capítulos de Oz.\n\nO livro tem 24. Dorothy se põe a caminho no capítulo três. No capítulo doze a Bruxa já não existe, e a verdade sobre o Mágico aparece no capítulo quinze. Sobram mais nove capítulos, com um balão, uma nova viagem e um país feito de porcelana.\n\nPelos números de sempre, o final é comprido demais. As crianças pedem por ele na hora de dormir há mais de cem anos.\n\nEntão use os números como uma pergunta. Se o seu primeiro ato ocupa metade do livro, pergunte o que se espera ao ler. Se tiver uma boa resposta, deixe assim. Se notar que você estava só se preparando, já sabe o que cortar."
  },
  {
   "heading": "Como escrever um enredo em cinco frases",
   "body": "Aqui está uma história sobre Milo, de 16 anos, que entrega pão de bicicleta. Ela leva uma frase para cada ato e uma para cada virada.\n\n1. **Primeiro ato:** Milo vendeu escondido o violão do irmão e, certa manhã, vê o instrumento na vitrine de uma loja.\n2. **Primeira virada:** O irmão liga para dizer que volta para casa na sexta, então Milo decide comprar o violão de volta.\n3. **Segundo ato:** Ele aceita cada vez mais trabalho para juntar o dinheiro, e não pode contar a ninguém por quê.\n4. **Segunda virada:** Na quinta ele tem o dinheiro, e o violão sumiu da vitrine.\n5. **Terceiro ato:** O irmão entra pela porta, e Milo não tem nada nas mãos, a não ser a verdade.\n\nLeia as suas cinco frases e procure isto.\n\n- **A frase dois faz alguém agir?** Se ela só traz uma notícia, pergunte o que a pessoa faz com ela.\n- **A frase quatro é pior que a dois?** Deveria custar mais.\n- **A frase cinco responde à um?** Começamos com um segredo, então o final precisa fazer alguma coisa com o segredo.\n\nLeva dez minutos, e é muito mais fácil jogar fora uma frase do que cem páginas."
  },
  {
   "heading": "Primeiro ato: quebre alguma coisa",
   "body": "O primeiro ato mostra uma vida e depois a quebra. Isso se chama incidente incitante. A vida de antes importa, porque não dá para sentir falta do que não vimos. Mas não precisa ser longa. Uma página com Milo na bicicleta, acenando para pessoas que gostam dele, basta para sabermos o que ele pode perder.\n\nO que acontece pode ser pequeno. Uma carta, um menino novo na turma, um preço numa vitrine. Só precisa ser algo que essa pessoa não consegue ignorar.\n\nDepois vem a parte que muitos primeiros rascunhos pulam: a pessoa decide. O ciclone aconteceu com Dorothy, mas a estrada foi ela quem escolheu. Se as coisas só acontecem com o seu personagem, quem lê começa a se sentir passageiro.\n\nUm bom teste é terminar esta frase: *Depois disso, não é mais possível...* Para Milo, não é mais possível torcer para que ninguém descubra nunca. Ali termina o primeiro ato."
  },
  {
   "heading": "Segundo ato: troque “e depois” por “então” e “mas”",
   "body": "É no meio que a maioria das histórias se cansa, e há um jeito simples de ver por quê. Conte em voz alta e escute as palavrinhas entre os acontecimentos.\n\n> Milo pega uma entrega a mais, **e depois** ajuda na feira, **e depois** lava a van do padeiro.\n\nEssas coisas poderiam vir em qualquer ordem. Você poderia perder uma e ninguém notaria. Agora ligue uma à outra.\n\n> Milo pega uma entrega a mais, **então** chega atrasado à escola, **mas** a professora só pergunta se está tudo bem em casa, **então** agora ele mentiu para ela também. **Mas** ela liga para a mãe dele.\n\nCada coisa causa a seguinte, e no fim da linha ele está mais encrencado do que no começo. É só isso que quer dizer “a tensão aumenta”.\n\nExperimente com o seu próprio meio. Escreva uma linha curta para cada cena e ponha entre elas *então*, *mas* ou *e depois*. Alguns “e depois” não fazem mal, e às vezes uma cena calma é exatamente o que precisamos. Quatro seguidos costumam mostrar o lugar onde alguém larga o livro."
  },
  {
   "heading": "Conserte um meio que se arrasta",
   "body": "Imagine que você ligou tudo e o meio continua arrastado. Muitas vezes a história está fazendo a mesma pergunta há tempo demais. *Ele vai conseguir o dinheiro?* é uma boa pergunta por três capítulos. No sexto, queremos outra.\n\nEntão faça acontecer, lá pelo meio, algo que não possa ser desfeito e que mude a pergunta. É o ponto médio.\n\n- **Antes:** Na quarta ainda falta a Milo uma parte do dinheiro. Ele arruma mais um trabalho.\n- **Depois:** Na quarta Milo passa pela loja e a vitrine está vazia. A dona diz que um rapaz comprou o violão há uma hora. O rapaz sabia do adesivo atrás.\n\nO irmão já está na cidade. Está com o violão, sabe de tudo e não disse uma palavra. A pergunta não é mais *ele vai conseguir o dinheiro?* Agora é *o que o irmão dele está esperando?* Tudo o que lemos até aqui parece diferente.\n\nA mudança também mexeu no plano. A vitrine vazia veio um dia antes, e a segunda virada agora é o momento em que Milo vê o irmão do outro lado da rua. É normal. Um plano existe para ser mexido.\n\nPara achar o seu, faça uma lista das coisas de que o seu personagem tem certeza. Depois faça uma delas deixar de ser verdade."
  },
  {
   "heading": "Terceiro ato: a resposta tem um preço",
   "body": "No terceiro ato, os caminhos fáceis acabaram. Sobra aquilo que o seu personagem evita desde o começo. Para Milo, é uma única frase sincera.\n\nDuas coisas ajudam um final.\n\n- **Ele custa alguma coisa.** Se o irmão diz “eu sempre soube, relaxa” antes de Milo abrir a boca, Milo escapa sem pagar nada, e a história também.\n- **Ele nasce do que já vimos.** Os sapatos de prata funcionam porque Dorothy os usou o livro inteiro. Se no fim aparecesse um estranho com um tapete voador, acharíamos que era trapaça.\n\nEntão, quando souber o seu final, volte e deixe um pedaço dele no primeiro ato. Pode ser minúsculo. Se os irmãos vão conversar na escada, mostre a escada cedo.\n\nDepois do momento mais difícil, que se chama clímax, você pode parar bem depressa. Baum nos dá um último capítulo de poucas linhas. Tia Em está regando os repolhos, levanta os olhos, e Dorothy está em casa."
  },
  {
   "heading": "Espalhe os capítulos e olhe para a forma",
   "body": "Até agora você trabalhou com frases. Quando tiver capítulos, ou uma lista deles, escreva cada um num cartão e espalhe os cartões em três colunas. Você vê coisas que não aparecem num documento longo.\n\n- Uma coluna com dois cartões ao lado de outra com quatorze.\n- Três cartões seguidos com as mesmas pessoas na mesma sala.\n- Uma virada que você jurava ter escrito, e nenhum cartão para ela.\n\nNo {{productName}} você pode fazer isso no Story Atlas, o plano privado que acompanha cada história. Abra “Enredo”, que começa na visão “Quadro”, e escolha “Adicionar ato” três vezes. Os seus capítulos esperam em “Sem ato”, e você move cada cartão para o lugar dele. Dá para pôr nome nos atos, e ajuda chamá-los pelo que acontece: “Ele esconde”, “Ele foge”, “Ele conta”. Se não achar um nome para o segundo, talvez seja por isso que ele parece lento.\n\nMover um capítulo ali também muda o lugar dele na história, então, se um capítulo já está publicado, aparece antes uma pergunta. Uma mesa e uns cartões de papel também funcionam, desde que ninguém abra a janela."
  },
  {
   "heading": "Quando três atos não servem",
   "body": "Muitas boas histórias têm outra forma, e há quem escreva sem nunca pensar em forma.\n\n- **Episódios.** Cada capítulo é uma pequena aventura própria, e voltamos por causa das pessoas. Muitas histórias publicadas capítulo por capítulo funcionam assim.\n- **Um círculo.** Alguém termina onde começou, e o lugar parece diferente porque essa pessoa mudou.\n- **Quatro partes com uma reviravolta na terceira.** É uma forma antiga na China e no Japão: apresentar, desenvolver, virar, reunir. A terceira parte mostra algo que parece não ter relação, e a quarta nos deixa ver a ligação. Ela consegue levar uma história quase sem luta nenhuma.\n- **O mesmo acontecimento, contado por várias pessoas.** O movimento vem do que cada uma sabe.\n\nSe você escreve sem plano, deixe o primeiro rascunho achar o próprio caminho. Depois escreva as cinco frases sobre o que fez. Talvez descubra três atos que nunca planejou, ou veja exatamente onde falta um.\n\nQuando uma história funciona, ninguém conta os atos."
  },
  {
   "heading": "Uma resposta possível ao exercício",
   "body": "O exercício abaixo pede cinco frases. Escreva as suas primeiro, se puder. Poderia ficar assim, para uma mulher chamada Elisa que vai de ônibus até o fim da linha.\n\n1. **Primeiro ato:** Todo domingo Elisa pega o ônibus que passa pela ponte velha para fotografar a casa onde cresceu.\n2. **Primeira virada:** Num domingo há uma placa na cerca: a casa vai ser demolida daqui a uma semana. Ela desce ali pela primeira vez em anos.\n3. **Segundo ato:** Ela tenta salvá-la, mas o escritório está fechado, os vizinhos querem a estrada nova, e a irmã, para quem ela precisa ligar, está feliz que a casa suma.\n4. **Segunda virada:** A irmã conta por quê.\n5. **Terceiro ato:** Elisa vai até a casa na última manhã, sem a câmera.\n\nA frase dois a faz agir, então o segundo ato pode começar. A frase quatro tem só cinco palavras e muda tudo o que veio antes, porque agora nos perguntamos se aquela casa deveria ser salva. A frase cinco responde à um: ela sempre tirou fotos, e hoje não tira.\n\nAinda não sabemos o que a irmã disse. Quem escreve precisa saber, antes do capítulo um."
  }
 ],
 "example": {
  "title": "O Mágico de Oz",
  "author": "L. Frank Baum",
  "text": "Leia os capítulos um a três e pare quando Dorothy pegar a estrada. Esse é o primeiro ato, e leva uns vinte minutos. Anote o que mudou desde a primeira página e o que não dá mais para desfazer. Depois pule para o capítulo quinze, em que o Mágico é desmascarado, e faça a mesma coisa.",
  "link": "/s/the-wonderful-wizard-of-oz-iit1r3"
 },
 "tryIt": {
  "title": "Cinco frases",
  "text": "Escreva a sua história em cinco frases: primeiro ato, primeira virada, segundo ato, segunda virada, terceiro ato. Se ainda não tem uma história, pegue emprestada uma pessoa do ônibus.\n\nDepois confira três coisas. A primeira virada faz alguém fazer algo? A segunda é pior que a primeira? A última frase responde à primeira?\n\nSe uma das frases for difícil de escrever, você achou a parte que mais precisa de você. Deixe um espaço ali e escreva a cena anterior.\n\nVocê pode começar a história no {{productName}} e usar as cinco frases para dar nome aos atos.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "planning-without-a-plan",
  "endings-that-land"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Estrutura em três atos: como escrever um enredo em três partes",
  "description": "O que é a estrutura em três atos, com O Mágico de Oz como exemplo. Escreva o enredo em cinco frases e conserte um meio que se arrasta passo a passo.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum rămâne un personaj același
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'ro', $json${
 "title": "Cum rămâne un personaj același",
 "summary": "Prinde detaliile care se schimbă singure, ține o pagină pentru fiecare om și vezi ce e greșeală și ce e schimbare.",
 "subtitle": "Rana doctorului Watson se mută din umăr în picior. Vezi cum o iau personajele razna, cum le prinzi și când o schimbare e cea mai bună scenă din carte.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Un cititor crede într-un personaj pentru că omul acela rămâne același și când scriitorul nu e atent. Ochii își păstrează culoarea. Sora mai mică rămâne mai mică. Cineva care urăște marea nu intră în apă doar pentru că povestea îl vrea ud.\n\nPersonajele se schimbă pe nesimțite pentru că o poveste se scrie în săptămâni și se citește într-o după-amiază. Tu ai uitat capitolul doi acum o lună. Cititorul l-a terminat acum o oră.\n\nGhidul ăsta îți arată o greșeală celebră, apoi patru greșeli într-o singură scenă scurtă. Una dintre cele patru se dovedește a fi cel mai bun lucru din poveste.",
 "steps": [
  {
   "heading": "Uite cum se întâmplă: glonțul doctorului Watson",
   "body": "Doctorul Watson povestește întâmplările lui Sherlock Holmes. A fost medic militar și a fost împușcat în Afganistan. Iată ce ne spune despre asta autorul lui, Arthur Conan Doyle, în ordinea în care au apărut poveștile.\n\n- **„Acolo m-a lovit în umăr un glonț de Jezail, care a sfărâmat osul și a atins artera subclaviculară.”** ([*Un studiu în roșu*](/s/a-study-in-scarlet-183b4p), 1887.) Un glonț, un loc și cuvântul pe care l-ar folosi un medic pentru arteră. E atât de exact, că îl credem.\n- **„... ci am rămas pe scaun, îngrijindu-mi piciorul rănit. Cu ceva timp înainte îl străpunsese un glonț de Jezail ...”** (*Semnul celor patru*, 1890.) Același fel de glonț, acum într-un picior. Cine își amintește de umăr se oprește din citit și începe să-l verifice pe scriitor.\n- **„... mă durea chinuitor la fiecare schimbare a vremii.”** (Aceeași frază.) Asta e partea bună. Rana face ceva. Cititorii țin minte un detaliu care are urmări, așa că trebuie să-l ții minte și tu.\n- **„Sau ai vrea mai degrabă să-l trimit pe James la culcare?”** (*Omul cu buza răsucită*, 1891.) Soția lui Watson vorbește despre Watson. Pe el îl cheamă John.\n\nCititorii l-au iertat pe Doyle, pentru că lucrul care contează nu s-a clintit niciodată: felul în care se poartă oamenii lui. Un personaj e făcut, deci, din două feluri de lucruri.\n\n- **Date:** ochi, vârstă, nume, familie, cicatrici. Cititorul le verifică. Trebuie să se potrivească.\n- **Purtare:** ce face omul ăsta mereu, ce nu face niciodată și ce nu poate spune. Cititorul o simte. Se poate schimba doar când ceva o schimbă."
  },
  {
   "heading": "Găsește greșelile",
   "body": "Ines are 16 ani. Fratele ei, Teo, are 13. Cele două fragmente sunt din aceeași poveste, la opt capitole distanță. Citește-le pe amândouă și numără ce s-a schimbat.\n\n**Capitolul 2**\n\n> Ines stătea pe zidul portului, cu spatele la apă. Așa stătea mereu.\n>\n> Avea ochii cenușii ai bunicii și trei ani în plus față de Teo, iar de ăștia trei ani pomenea des.\n>\n> – Hai, atunci, a zis Teo. Sari.\n>\n> – Taci.\n\n**Capitolul 10, prima ciornă**\n\n> Ines a plonjat de pe zidul portului. Sarea îi ustura ochii căprui. Când a ieșit din apă, fratele ei mai mare, Teo, o aștepta cu un prosop.\n>\n> – Mulțumesc, Teo, a zis Ines. Îți sunt extrem de recunoscătoare.\n\nSunt patru și sunt de patru feluri diferite.\n\n- **Ochii cenușii sunt acum căprui.** Date. Repară. Nimănui nu i se schimbă ochii.\n- **Teo era mai mic și acum e fratele mai mare.** O legătură de familie. Repară. Strică și toate glumele cu cei trei ani.\n- **„Taci” a devenit „Îți sunt extrem de recunoscătoare”.** O voce. Repară, dacă nu cumva e ironică. Atunci ai grijă să se audă.\n- **Nu stătea niciodată cu fața la apă și acum plonjează.** O frică. Oprește-te. Asta s-ar putea să nu fie o greșeală."
  },
  {
   "heading": "Întreabă-te dacă e greșeală sau schimbare",
   "body": "Pe cititori nu-i supără că oamenii se schimbă. Pentru asta există cele mai multe povești. Îi supără când se întâmplă fără să vadă nimeni. Așa că pune-ți o singură întrebare: **a văzut cititorul ce a provocat schimbarea?**\n\nDacă între capitolul 2 și capitolul 10 nu s-a întâmplat nimic, plonjonul e o greșeală. Dacă s-a întâmplat ceva, poate fi scena spre care mergea toată povestea. Atunci prima ciornă a irosit-o, pentru că Ines intră în apă de parcă ar fi ușor.\n\nIată din nou capitolul 10. Datele se potrivesc cu capitolul 2. Frica e tot acolo, așa că o costă ceva să intre.\n\n> Ines s-a ridicat pe zidul portului și s-a întors cu fața la apă. Îi clănțăneau dinții.\n>\n> – Nu ești obligată, a zis Teo.\n>\n> – Taci.\n>\n> A sărit cu picioarele înainte, ținându-se de nas ca un copil mic. A ieșit cu ochii roșii, înjurând. Teo era deja acolo cu prosopul. Avea treisprezece ani și arăta de vreo patruzeci.\n\nAsta e varianta mea, iar a ta poate merge în altă parte. Ines s-ar putea opri pe margine și ar putea coborî la loc. Uite ce face aici fiecare rând.\n\n- **„S-a întors cu fața la apă.”** Îi răspunde lui „cu spatele la apă” din capitolul 2. Cititorul care ține minte tresare puțin.\n- **„Taci.”** Același cuvânt. În capitolul 2 însemna „niciodată”. Aici înseamnă „o fac”. Vocea ei a rămas la fel, așa că auzim că ea s-a schimbat.\n- **„Ținându-se de nas.”** Încă îi e frică. O frică care dispare n-a fost niciodată frică.\n- **„Avea treisprezece ani și arăta de vreo patruzeci.”** Vârsta e corectă și are și o treabă de făcut. Lui i-a fost frică pentru ea."
  },
  {
   "heading": "Ține câte o pagină pentru fiecare om",
   "body": "Cei care verifică manuscrise ca meserie nu se bazează pe memorie. O redactoare de la Random House ia notițe tot timpul cât citește, cu date, vârste și cum arată oamenii. Poți face la fel cu șase rânduri. Dacă îți ajung trei sau un desen cu săgeți, folosește-le pe acelea.\n\nNotează fiecare lucru **după** ce apare în poveste, cu numărul capitolului. Pe listă stă doar ce știe deja un cititor, pentru că doar cu asta te poate prinde. Iată pagina lui Ines.\n\n- **Ce se vede:** ochi cenușii, ca ai bunicii (cap. 2)\n- **Cine îi e aproape:** Teo, frate, cu trei ani mai mic. Bunica (cap. 2)\n- **Mereu și niciodată:** stă cu spatele la mare (cap. 2)\n- **Cum vorbește:** scurt. „Taci” poate însemna orice (cap. 2, 10)\n- **Ce știe și de când:** deocamdată niciun secret\n- **Ce a schimbat-o:** a intrat în apă, cu Teo de față (cap. 10)\n\nUltimele două rânduri sunt cele pe care le sar scriitorii. Tot ele prind greșelile cel mai greu de văzut."
  },
  {
   "heading": "Pune pagina acolo unde e povestea",
   "body": "E bun și un caiet. Important e ca pagina să existe înainte de capitolul zece.\n\nFiecare poveste de pe {{productName}} are și un plan privat, numit Atlasul poveștii, așa că pagina poate sta lângă poveste. Deschide Scrie, apasă titlul poveștii, apoi apasă **Deschide planul**. Deschide Personaje și apasă **Personaj nou**. Cele șase rânduri își au locul acolo.\n\n- **Ce se vede:** Înfățișare, Semne distinctive\n- **Cine îi e aproape:** Relații. O adaugi o dată și apare pe paginile amândurora\n- **Mereu și niciodată:** Valori și principii, Frică sau rană\n- **Cum vorbește:** Voce și ticuri\n- **Ce știe:** Secrete\n- **Ce a schimbat-o:** Arc\n\nCât scrii un capitol, apasă numele celor care apar în el, la Personaje prezente. Pagina fiecărui personaj îți arată apoi în ce capitole apare, ca să știi pe care să le recitești. Ține pagina deschisă în altă filă în timp ce scrii. Cititorii nu văd nimic din toate astea, decât dacă alegi tu să le arăți."
  },
  {
   "heading": "Fii cu ochii pe patru greșeli greu de văzut",
   "body": "**Cineva știe un lucru pe care nu i l-a spus nimeni.**\n\n> – Îmi pare rău pentru tatăl tău, a zis Mara.\n\nDacă Mara n-a fost acolo și n-a sunat-o nimeni, cititorul se întreabă de unde știe. Las-o să afle de față cu noi.\n\n> – Unde e haina tatălui tău? a zis Mara, cu ochii la cuierul de lângă ușă.\n\n**O rană se vindecă peste noapte.** În capitolul 5 își aude încheietura pocnind. În capitolul 6 se cațără peste un zid. Păstrează zidul și fă ca încheietura să-l coste ceva.\n\n> A trecut zidul cu o singură mână. I-au trebuit trei încercări, iar la a treia a scos un sunet pe care l-a auzit un câine.\n\n**Vârstele nu se mai leagă.** O fată are nouă ani în capitolul 1. Două veri mai târziu are tot nouă. Notează anul în care s-a născut omul, nu vârsta, și pune câte un anotimp la fiecare capitol. Așa poți calcula oricând.\n\n**Personajul e prea la fel.**\n\n> Ines, care ura marea, se uita la mare cu ură.\n\nAici scriitorul citește cu voce tare de pe pagină. Spune o trăsătură o dată, apoi las-o să aibă urmări.\n\n> Ines o lua pe drumul lung spre școală. Făcea douăsprezece minute în plus și nu trecea pe lângă nicio barcă."
  },
  {
   "heading": "Repară o poveste deja începută",
   "body": "Dacă citești de la prima pagină la ultima, greșelile se ascund, pentru că te ia povestea cu ea. Citește personaj cu personaj.\n\n1. Alege personajul care apare cel mai des.\n2. Caută-i numele și citește doar părțile în care apare, în ordine.\n3. Completează cele șase rânduri pe măsură ce citești, cu numerele capitolelor.\n4. Când două rânduri se contrazic, notează **greșeală** sau **schimbare**.\n5. Repară greșeala în capitolul de mai târziu, dacă nu cumva varianta de acolo e mai bună. Atunci schimbă capitolul de dinainte.\n6. Pentru fiecare schimbare, caută momentul care a provocat-o. Dacă nu există, tocmai ai găsit o scenă de scris.\n\nPentru ultimul punct merită să-ți dai o seară. Ai venit să verifici culoarea ochilor și pleci cu un capitol care lipsea."
  },
  {
   "heading": "Verifică-ți personajul",
   "body": "Fiecare „nu” îți arată la ce să lucrezi.\n\n- Se potrivesc ochii, părul, cicatricile și numele în toate capitolele?\n- Ies vârstele la socoteală dacă numeri anotimpurile?\n- Pentru tot ce știe omul ăsta, poți arăta de unde a aflat?\n- O rană sau o zi proastă mai contează și în capitolul următor?\n- Cu numele acoperit, îți dai seama cine vorbește?\n- La fiecare schimbare, a văzut cititorul cauza?\n\nApoi întreabă un cititor. Publică primele două capitole și pune sub al doilea o singură întrebare: „Ce știți despre ea până acum?” Dacă răspunsurile se potrivesc cu pagina ta, personajul ține. Dacă doi cititori spun lucruri diferite, ai găsit rândul de reparat."
  },
  {
   "heading": "Compară scena ta de pe feribot cu asta",
   "body": "Fă întâi exercițiul de mai jos, apoi întoarce-te aici. Acesta e un răspuns posibil.\n\n> Locurile de la geam erau libere. Ines s-a așezat pe cel de la culoar.\n>\n> – Sunt patruzeci de minute, a zis Teo.\n>\n> – Știu să număr.\n>\n> El și-a pus rucsacul pe locul de la geam, ca să nu se așeze nimeni acolo. Dincolo de zidul portului podeaua s-a înclinat, iar Ines l-a apucat de mânecă, cum o ținea el pe ea odată în autobuzul școlii.\n>\n> – Patruzeci de minute, a zis ea.\n>\n> – Treizeci și șase.\n\nO singură baie în mare n-a vindecat-o, așa că stă departe de apă. Cu el vorbește la fel de scurt. S-a schimbat cine pe cine ține de mânecă. Înainte avea ea grijă de el, fiindcă e mai mare. De la port încoace, au grijă unul de altul. Scena nu spune asta nicăieri."
  }
 ],
 "example": {
  "title": "Aventurile lui Sherlock Holmes",
  "author": "Arthur Conan Doyle",
  "text": "„Vezi, dar nu observi. Deosebirea e limpede.” Holmes îi spune asta lui Watson în prima poveste din carte. E tăios, puțin nepoliticos și foarte sigur pe el, și așa sună poveste după poveste. Acoperă-i numele și tot știi cine vorbește. De asta pot cititorii să ierte un glonț care se mută.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "Feribotul",
  "text": "Suntem la capitolul 11. Ines și Teo trebuie să ia un feribot. Drumul ține patruzeci de minute și altă cale nu e. Folosește cele șase rânduri despre Ines din pasul 4. Scrie cel mult zece rânduri. Păstrează o dată despre ea, un obicei și vocea ei. Arată că în capitolul 10 s-a schimbat ceva, dar nimeni n-are voie să spună ce. La final, compară cu varianta din pasul 9.",
  "minutes": 20
 },
 "related": [
  "making-characters-people-care-about",
  "writing-dialogue",
  "goals-conflict-and-stakes"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-23",
 "search": {
  "title": "Cum rămâne un personaj același: găsește greșelile și repară-le",
  "description": "Rana lui Watson se mută din umăr în picior. Vezi cum se schimbă pe nesimțite un personaj, cum prinzi greșelile și când o schimbare face scena mai bună.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum scrii un dialog
select pg_temp.publish_guide_translation('writing-dialogue', 'ro', $json${
 "title": "Cum scrii un dialog",
 "summary": "Vezi o conversație celebră desfăcută replică cu replică, apoi repară o scenă plată din trei treceri.",
 "subtitle": "Oamenii spun rar ce au în minte. Vezi cum se folosește Jane Austen de asta, repară o scenă plată din trei treceri și pune corect liniile de dialog.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "Ca să scrii un dialog bun, pune față în față doi oameni care vor lucruri diferite și nu-l lăsa pe niciunul să o spună pe față. Fiecare replică e o încercare de a obține ceva. Celălalt ajută, refuză, se eschivează sau schimbă vorba. Până la ultima replică, ceva între ei s-a mișcat.\n\nDe asta nu merge să copiezi vorbirea adevărată. E plină de „bună, ce faci”, pentru că acolo încă nu are nimeni nevoie de nimic. Într-o poveste, cineva are mereu.\n\nGhidul ăsta îți arată cum merge într-o scenă celebră, apoi repară una slabă prin aceeași metodă. Austen avea felul ei. Împrumută ce-ți place și, după câteva scene, o să-l ai pe al tău.",
 "steps": [
  {
   "heading": "Uite cum merge: o soție, un soț și un vecin bogat",
   "body": "Aceasta e prima conversație din [*Mândrie și prejudecată*](/s/pride-and-prejudice-6jefuv) de Jane Austen. Un tânăr bogat, pe nume Bingley, a închiriat casa cea mare din apropiere. Doamna Bennet are cinci fete de măritat, așa că vrea ca soțul ei să meargă să se prezinte. Asta nu o spune.\n\n- **„Dragă domnule Bennet”, îi spuse într-o zi soția lui, „ai auzit că Netherfield Park s-a închiriat, în sfârșit?”** Știe deja răspunsul. Întrebarea e o momeală: vrea ca el să ceară amănunte.\n- **Domnul Bennet răspunse că nu auzise.** Nu mușcă. Austen nu-i dă nici măcar ghilimele, așa că răspunsul sună exact atât de sec pe cât vrea el.\n- **„Ba da”, îi întoarse ea vorba, „pentru că doamna Long tocmai a fost aici și mi-a povestit tot.”** A doua încercare. „Tot” îl invită să întrebe ce anume.\n- **Domnul Bennet nu răspunse nimic.** Și tăcerea e o replică. Asta e un refuz.\n- **„Nu vrei să știi cine a luat-o?” strigă soția lui, nerăbdătoare.** El a împins-o să întrebe direct. Ea a pierdut puțin teren.\n- **„*Tu* vrei să-mi spui, iar eu n-am nimic împotrivă să ascult.”** Spune cu voce tare ce ascundea ea și îi place. Asta e gluma, și tot ea îți arată căsnicia lor.\n\nÎi ia o pagină întreagă să ajungă la ce voia de la început: „așa că trebuie să-i faci o vizită imediat ce vine.” El răspunde: „Nu văd de ce.”"
  },
  {
   "heading": "Vezi ce a făcut scena",
   "body": "Dialogul are trei treburi într-o poveste, iar scena asta le face pe toate odată.\n\n- **Arată ce vrea fiecare.** Știi, deși niciunul dintre ei nu explică.\n- **Arată ce sunt cei doi unul pentru altul.** Nimeni nu descrie căsnicia. Ai dedus-o din cine întreabă, cine se eschivează și cine tace.\n- **Mișcă ceva.** La început, ea face aluzii. La sfârșit, i-a cerut-o pe față, iar el a spus nu.\n\nDacă o conversație din povestea ta nu face niciuna dintre cele trei, cititorul poate sări peste ea. Dacă face una, mai caută una.\n\nAcum, partea cea mai bună. La începutul capitolului următor, Austen ne spune că domnul Bennet „avusese dintotdeauna de gând să-i facă o vizită”. Urma să spună da de la bun început. A lungit cearta pentru că se distra. Mai citește o dată replicile lui și fiecare se schimbă."
  },
  {
   "heading": "Răspunde la patru întrebări înainte să scrii",
   "body": "Cele mai multe dialoguri plate sunt așa pentru că scriitorul s-a apucat de scris înainte să știe ce vor oamenii. Două minute de notițe rezolvă de obicei problema. Dacă preferi să scrii întâi și să afli după, așa să faci, și ia întrebările când scena devine plată.\n\n1. Ce vrea primul om de la celălalt?\n2. De ce nu vrea să spună direct?\n3. Ce vrea, în schimb, al doilea?\n4. Ce e altfel la ultima replică?\n\nPentru scena lui Austen, notițele arată așa.\n\n1. Doamna Bennet vrea ca soțul ei să-i facă o vizită lui Bingley.\n2. Știe că el o să râdă de ea.\n3. Domnul Bennet vrea să se amuze.\n4. Ea a fost nevoită să i-o ceară pe față, iar el a spus nu.\n\nA doua întrebare contează cel mai mult. Motivul pentru care un om nu poate spune ceva e, de obicei, mai interesant decât lucrul în sine.\n\nUită-te și la a treia. Într-o conversație, oamenii răspund rar la întrebarea primită. Răspund la ce îi frământă pe ei.\n\nȚine notițele lângă capitol. Pe {{productName}} au loc la **Planul capitolului**, pe care îl vezi doar tu."
  },
  {
   "heading": "Repară o scenă slabă, prima trecere: taie ce știu amândoi",
   "body": "Maia a aflat că Dan s-a înscris la o facultate departe și nu i-a spus. Sunt prieteni de la șase ani. Iată o primă ciornă. Cei mai mulți dintre noi am scris ceva asemănător.\n\n> – Bună, Dan, a zis Maia.\n>\n> – Bună, Maia. Ce mai faci? a întrebat Dan.\n>\n> – Bine. După cum știi, suntem cei mai buni prieteni de la șase ani și mereu am zis că mergem împreună la facultate.\n>\n> – Da, așa am zis, a fost de acord Dan.\n>\n> – Dar am aflat că te-ai înscris la Timișoara fără să-mi spui și sunt foarte rănită! a exclamat Maia furioasă.\n>\n> – Îmi pare rău, a zis Dan vinovat. Mi-a fost teamă că te superi.\n\nTotul e limpede, iar cititorului nu-i mai rămâne nimic de făcut. Ni se spun trecutul, vestea, amândouă sentimentele și motivul. Apoi el își cere iertare și gata.\n\nÎncepe cu trecutul. Maia și Dan știu de când sunt prieteni. Replica aceea e pusă acolo pentru cititor, iar cititorii simt. Pot dispărea și saluturile, pentru că încă nu vrea nimeni nimic. Începe de la prima replică în care cineva are ceva de pierdut.\n\n> – Te-ai înscris la Timișoara fără să-mi spui. Sunt foarte rănită! a exclamat Maia furioasă.\n>\n> – Îmi pare rău, a zis Dan vinovat. Mi-a fost teamă că te superi.\n\nE mai scurt. Încă îți dă fiecare sentiment cu eticheta pe el."
  },
  {
   "heading": "A doua trecere: ascunde lucrul care doare",
   "body": "Întoarce-te la cele patru întrebări. Maia vrea ca Dan să recunoască. Nu-l acuză, pentru că atunci el ar putea să-și ceară iertare, iar ea ar trebui să-l ierte. Dan vrea să treacă de după-amiaza asta fără să ajungă la discuție.\n\nAșa că Maia o ia pe ocolite, cu o întrebare despre ceva mărunt.\n\n> – Câte trenuri trebuie să iei până la Timișoara? a zis Maia.\n>\n> – Poftim?\n>\n> – De aici. M-am uitat. Trei.\n>\n> – Două, a zis Dan. Dacă îl prinzi pe cel de dimineață.\n\nDan tocmai s-a dat de gol. Știe de trenul de dimineață, deci și-a făcut deja planul de drum. Nu recunoaște nimic. O corectează, iar asta e mărturisirea.\n\nCa să faci la fel în scena ta, notează propoziția pe care personajul tău n-o poate spune. Apoi interzice-o. Lasă-i să vorbească despre cel mai apropiat lucru mic și practic: trenul, vasele, cine a luat încărcătorul. Subiectul adevărat o să se vadă prin el."
  },
  {
   "heading": "A treia trecere: pune-i undeva și dă-le ceva în mână",
   "body": "Deocamdată sunt două voci într-o cameră albă. Un loc și un obiect le dau ceva de făcut cât se ocolesc. Alege un obiect care poate duce o parte din sentiment.\n\n> Dan s-a întors cu două ceaiuri și i-a pus unul în față.\n>\n> – Câte trenuri trebuie să iei până la Timișoara? a zis Maia.\n>\n> – Poftim?\n>\n> – De aici. M-am uitat. Trei.\n>\n> – Două, a zis el. Dacă îl prinzi pe cel de dimineață.\n>\n> Ea a scos capacul de la ceai și l-a pus la loc.\n>\n> – Voiam să-ți spun.\n>\n> – Când?\n>\n> El a împins zahărul spre ea, peste masă. Ea nu mai punea zahăr de la treisprezece ani.\n\nNimeni nu spune rănită, vinovat, iertare sau prieten. Le simți oricum pe toate. Zahărul face două treburi: Dan încearcă să fie drăguț și n-a observat că și ea s-a schimbat.\n\nCapacul e o pauză pe care o vezi. Când vrei liniște, dă-i cuiva de lucru cu mâinile, în loc să scrii „s-a lăsat o tăcere lungă”. Ajunge un singur gest. Dacă cineva soarbe, oftează și se uită pe geam după fiecare replică, cititorul începe să privească mâinile și nu mai ascultă."
  },
  {
   "heading": "Fă-l pe fiecare să sune ca el însuși",
   "body": "Acoperă numele într-una dintre scenele tale. Dacă nu-ți dai seama cine vorbește, vocile seamănă prea mult.\n\nAccentele și expresiile fetiș sunt soluția rapidă și se tocesc repede. Întreabă-te cum se poartă fiecare când o întrebare îl pune în încurcătură. Iată trei răspunsuri la „Vii diseară?”\n\n- **Cineva emoționat:** „E lume multă? Că am ceva de dimineață. Nu chiar de dimineață-dimineață.”\n- **Cineva mândru:** „Oricum aveam drum prin oraș.”\n- **Cineva hotărât:** „Nu.”\n\nNiciunul n-a avut nevoie de explicații ca să-ți spună ce simte.\n\nCa să încerci o voce, copiază pe o pagină replicile unui personaj din toată povestea, fără ale celorlalți. Citește-le cu voce tare, de sus până jos. O să auzi replica ce aparține altcuiva, pentru că o să te împiedici de ea.\n\nCând afli ce face un om, notează, ca să facă la fel și în capitolul zece. În Atlasul poveștii are loc la **Voce și ticuri**, pe pagina personajului."
  },
  {
   "heading": "Fii cu ochii pe trei greșeli",
   "body": "**Își spun lucruri pe care le știu amândoi.**\n\n> – După cum știi, mamă, tata ne-a părăsit acum doi ani.\n\nDă-i informația cuiva care se ceartă pentru ea. Oamenii chiar repetă lucruri pe care le știu amândoi când se bat pe ele.\n\n> – Doi ani, mamă. Poți să-i iei haina din cuier.\n\nCititorul află același lucru, plus o haină care atârnă acolo de doi ani.\n\n**Explicațiile joacă în locul actorilor.**\n\n> – Nu merg, a izbucnit ea mânioasă.\n\nDacă replica e puternică, cititorul aude izbucnirea. Dacă nu e, „mânioasă” n-o salvează. Folosește „a zis”, pe care cititorii abia îl văd, sau renunță la explicație și pune un gest.\n\n> – Nu merg. S-a așezat pe valiză.\n\n**Nimeni nu spune niciodată nimic pe față.** După ce înveți să ascunzi lucruri, îți vine să ascunzi tot, iar cititorul se pierde. O replică directă lovește cel mai tare după o tăcere lungă. Caseta de mai jos îți arată una pe care Austen o păstrează pentru mijlocul cărții. Păstreaz-o pe a ta pentru clipa în care omul nu mai poate ține în el."
  },
  {
   "heading": "Cum pui liniile și semnele la dialog",
   "body": "- **Începe o replică.** Pune o linie de dialog și un spațiu la început de rând: – Sunt bine.\n- **După replică vine cine vorbește.** Pune virgulă și scrie cu literă mică: – Sunt bine, a zis ea.\n- **După replică vine un gest.** Pune punct, pentru că gestul e o propoziție nouă: – Sunt bine. A închis ușa.\n- **Replica e o întrebare.** Păstrează semnul întrebării și continuă tot cu literă mică: – Ești bine? a zis ea.\n- **Explicația stă în mijlocul propoziției.** Pune două virgule: – Sunt bine, a zis ea, dar nu vin. Dacă urmează o propoziție nouă, pune punct după ea: – Sunt bine, a zis ea. Du-te fără mine.\n- **Cineva e întrerupt.** Încheie cu o linie: – Voiam doar să –\n- **Cineva își pierde vorba.** Încheie cu trei puncte: – Voiam doar să...\n- **Vorbește altcineva.** Începe un rând nou, chiar dacă replica are un singur cuvânt.\n\nGreșeala cea mai obișnuită e virgula înaintea unui gest: – Sunt bine, a închis ușa. Nimeni nu poate închide o ușă ca fel de a vorbi. Dacă nu poți pune „a zis” în locul cuvântului, pune punct.\n\nCărțile românești folosesc mai ales linia de dialog. Ghilimelele „ ” sunt pentru gânduri, citate și replici prinse în mijlocul unui paragraf. Alte limbi au semnele lor. Alege un singur fel și ține-l toată povestea."
  },
  {
   "heading": "Verifică-ți scena, apoi compar-o cu asta",
   "body": "Fă întâi exercițiul de mai jos. Apoi citește-ți scena cu voce tare. Fiecare „nu” îți arată la ce replică să lucrezi.\n\n- Poți spune ce vrea fiecare, într-o propoziție scurtă?\n- Măcar unul dintre ei evită să spună ce vrea?\n- Fiecare informație e o noutate pentru cineva sau motiv de ceartă?\n- Cu numele acoperite, îți dai seama cine vorbește?\n- Știi unde sunt și ce au în mâini?\n- La ultima replică s-a schimbat ceva?\n- Ai tăiat toate replicile de început fără de care scena trăiește?\n\nIată un răspuns posibil la exercițiu.\n\n> – Puteai s-o trimiți prin poștă.\n>\n> – S-ar fi pierdut.\n>\n> – Oricum mi-am făcut una nouă. Se blochează.\n>\n> – Trebuie să ridici ușa. O ridici și abia apoi învârți.\n>\n> – Știu cum merge ușa mea.\n>\n> – Bine. I-a întins cheia. Ea n-a luat-o.\n>\n> – Asta făceai? În tot timpul ăsta? O ridicai?\n>\n> – Cam din martie.\n\nEl vrea să fie de folos pentru ultima oară. Ea vrea ca el să plece repede. Se schimbă faptul că ea află că el avusese grijă, în tăcere, de ceva stricat, iar ea n-a știut niciodată. Scena nu spune ce au fost unul pentru altul. Cei mai mulți cititori ghicesc.\n\nAcum publică scena ta și pune o întrebare sub ea: „Ce credeți că descuia cheia?” Dacă cititorii pot răspunde, partea ascunsă se vede. Dacă nu pot, mai dă-le un indiciu și întreabă din nou."
  }
 ],
 "example": {
  "title": "Mândrie și prejudecată",
  "author": "Jane Austen",
  "text": "„Degeaba m-am împotrivit. Nu se mai poate. Sentimentele mele nu se lasă înăbușite. Trebuie să-mi dați voie să vă spun cu câtă ardoare vă admir și vă iubesc.” Darcy îi spune asta lui Elizabeth în capitolul 34. Până atunci a fost rece și nepoliticos, așa că nimeni din carte nu se așteaptă, iar ea cel mai puțin. Replica e spusă pe față. Are efect pentru că el a ținut-o în el jumătate de carte.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Cheia",
  "text": "Cineva a venit să dea înapoi o cheie. Celălalt deschide ușa. Hotărăște a cui era cheia și de ce se întoarce, dar nu pune motivul în scenă. Răspunde la cele patru întrebări din pasul 3, câte un rând la fiecare. Apoi scrie cel mult 12 replici. Nimeni n-are voie să numească un sentiment. Oprește-te când s-a schimbat ceva, chiar dacă e mărunt. La final, compară cu varianta din pasul 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "making-characters-people-care-about",
  "keeping-a-character-consistent"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2028-01-01",
 "search": {
  "title": "Cum scrii un dialog: exemple, linia de dialog și un exercițiu",
  "description": "Cum scrii un dialog care sună adevărat: o scenă de Jane Austen replică cu replică, o scenă plată reparată, regulile liniei de dialog și un exercițiu.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum începi o poveste
select pg_temp.publish_guide_translation('how-to-start-a-story', 'ro', $json${
 "title": "Cum începi o poveste",
 "summary": "Desfă în bucăți un început celebru, apoi vezi cum unul slab se face bun pas cu pas.",
 "subtitle": "Găsește momentul potrivit de început, desfă în bucăți începutul din Jane Eyre și repară pas cu pas o primă pagină slabă.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Începe povestea chiar înainte ca cineva să trebuiască să aleagă. Azi e ceva altfel, un om vrea ceva și peste un minut va trebui să facă ceva. Tot ce s-a întâmplat înainte poate aștepta până când cititorul e destul de curios ca să întrebe.\n\nÎnceputul pare greu pentru că cei mai mulți dintre noi încearcă să explice toată lumea înainte ca în ea să se poată întâmpla ceva. Nu e nevoie. Pe cititori nu-i deranjează să fie puțin pierduți, cât timp sunt cu cineva.\n\nSunt tot atâtea feluri de a începe câte povești există și o să vezi câteva care se contrazic. Încearcă-le pe o pagină de-a ta și păstrează-l pe cel care îți face poftă să scrii pagina următoare.",
 "steps": [
  {
   "heading": "Desfă în bucăți un început celebru: Jane Eyre",
   "body": "Aproape toate sfaturile spun să nu începi niciodată cu vremea. Charlotte Brontë începe [*Jane Eyre*](/s/jane-eyre-dyogyg) cu ploaie. Jane are zece ani și stă la o mătușă care n-o vrea acolo. Uite la ce folosește ploaia.\n\n- **„În ziua aceea nu era chip să mergem la plimbare.”** Vremea închide o ușă. Nimeni nu poate ieși, așa că toți sunt blocați în aceeași casă.\n- **„Mă bucuram: niciodată nu mi-au plăcut plimbările lungi, mai ales în după-amiezile reci.”** Acum e un om în ploaia asta și are o părere. Asculți pe cineva.\n- **„Pe mine mă scutise să stau cu ceilalți.”** Mătușa stă la gura sobei cu cei trei copii ai ei. Lui Jane i s-a spus să stea deoparte. Propoziția începe cu „pe mine”, iar ea e în afara ei.\n- **„Ce zice Bessie că am făcut?”** Prima ei replică. Întreabă de ce, și exact asta n-are voie să facă un copil în casa aceea.\n- **„Nu mă temeam decât să nu fiu întreruptă, și asta s-a întâmplat prea curând. Ușa micii sufragerii s-a deschis.”** Jane s-a ascuns cu o carte după o perdea. Are singurul lucru pe care îl voia, cam o pagină.\n\nIntră vărul ei, o lovește și, pentru prima oară, ea lovește înapoi. Pentru asta e trimisă de acasă, iar restul cărții vine de aici.\n\nPovestea începe, deci, într-o după-amiază ploioasă obișnuită, cu câteva minute înainte ca ziua să nu mai fie obișnuită. Ploaia nu e decor. Ea încuie camera."
  },
  {
   "heading": "Găsește clipa dinaintea unei alegeri",
   "body": "Înainte să cauți o primă propoziție bună, caută minutul potrivit. Spune întâi despre cine e povestea și ce se întâmplă, în una sau două propoziții. Când începi o poveste nouă pe {{productName}}, câmpul pentru descrierea scurtă te întreabă același lucru: despre cine este și ce se întâmplă? Merită să răspunzi înainte de capitolul unu, pentru că vezi repede dacă ai deja o poveste sau doar un loc și o atmosferă.\n\n> Ada, 15 ani, repară ceasuri în atelierul mamei ei. Într-o sâmbătă, un băiat aduce ceasul cu care a fost îngropat bunicul ei.\n\nApoi scrie ce se întâmplă, ca o listă simplă, în ordine, și pune și ce a fost înainte de pagina unu.\n\n1. Bunicul o învață să repare ceasuri.\n2. El moare în martie și e îngropat cu ceasul la mână.\n3. Ada începe să lucreze sâmbăta în atelierul mamei.\n4. Un băiat aduce un ceas la reparat. E al bunicului.\n5. Ea trebuie să hotărască ce îi spune.\n6. Află de unde îl are.\n\nPune acum trei întrebări la fiecare rând.\n\n- E ceva altfel decât ieri?\n- Trebuie cineva să facă ceva în privința asta?\n- S-ar înțelege povestea dacă ar începe aici?\n\nRândul 2 e trist și important, dar nu-i cere nimic Adei. Rândul 6 vine prea târziu, pentru că am pierde șocul. Rândul 4 răspunde da de trei ori, iar rândul 5 așteaptă chiar în spatele lui.\n\nPoți ține lista pe hârtie sau ca evenimente în Atlasul poveștii, planul privat care vine cu fiecare poveste de pe {{productName}}. Deschide Firul poveștii, apoi Cronologie, și dă fiecărui eveniment un număr, aici de la 1 la 6. Numerele păstrează ordinea, așa că poți începe cartea cu rândul 4 și vezi în continuare rândurile 1, 2 și 3 înaintea lui.\n\nDacă merg două rânduri, scrie câteva propoziții din fiecare. O să simți care vrea să continue."
  },
  {
   "heading": "Desenează cine de cine e legat",
   "body": "Tensiunea unui început vine de la oameni, așa că uită-te la ei înainte să-l scrii. Ia o foaie, scrie numele și trage o linie între cei care înseamnă ceva unul pentru altul. Pe linie scrie ce e între ei.\n\n- Bunicul **a învățat-o meserie pe** Ada.\n- Mama Adei **e fiica** bunicului.\n- Ada **ascunde ceasul de** mama ei (în curând).\n- Băiatul și bunicul: **nicio linie**.\n\nUită-te la ultimul rând. Băiatul are ceasul, deci trebuie să existe o linie, iar în atelier nimeni nu știe care. Golul acela e povestea. Dacă harta ta are un gol ca ăsta, încearcă să începi cât mai aproape de el.\n\nÎn Atlasul poveștii, desenul ăsta se numește harta relațiilor. Adaugă personajele, întâi pe Ada și pe bunicul, apoi alege „Adaugă o relație” și un fel, de exemplu părinte, prieten sau dușman. Dacă nu se potrivește niciunul, alege „Personalizată” și scrie cu cuvintele tale, cum ar fi „îi datorează lui”. Cine n-are nicio linie apare sub hartă, la „Încă nu sunt pe hartă”, și acolo ar fi băiatul cu ceasul. Familia, dragostea și conflictul au linii diferite, așa că observi și dacă toți din povestea ta se înțeleg puțin prea bine.\n\nDeschide apoi pagina fiecăruia și completează două câmpuri la „Pe dinăuntru”: „Ce își dorește” și „Secrete”. Ada vrea acasă. Băiatul vrea ceasul reparat azi și nu spune de ce tocmai azi. Ai doi oameni care nu pot reuși amândoi și n-ai scris încă nicio propoziție.\n\nUnii scriitori nu plănuiesc niciodată așa ceva. Scriu întâi scena și îi cunosc pe oameni acolo. Dacă și tu faci la fel, desenează harta după aceea și vezi ce ți-a ieșit."
  },
  {
   "heading": "Începuturi de ocolit și de ce",
   "body": "Prima idee de început e adesea cea pe care o are toată lumea. Scrie mai multe, repede, câte două rânduri, și taie-le pe cele care nu-și merită locul. Iată șapte pentru Ada, cu motivul pentru care șase au căzut.\n\n- **Se trezește și se îmbracă.** Nu s-a întâmplat încă nimic și ar putea fi orice fată din orice poveste.\n- **O descriere a străzii și a atelierului.** Nu e nimeni acolo căruia să-i pese de ele.\n- **Un vis cu bunicul.** Cititorul începe să-și facă griji, apoi află că n-a fost adevărat și are un pic mai puțină încredere în tine.\n- **Cum a ajuns atelierul al familiei.** Interesant mai târziu, când o să vrem să știm. Încă nu-i cunoaștem pe oamenii ăștia.\n- **„Dă-mi-l înapoi!”, fără nume.** Zgomotos, dar nu știm cine strigă și de partea cui să fim.\n- **Înmormântarea.** O scenă puternică. Locul ei e mai departe, când știm ce înseamnă ceasul.\n- **Băiatul pune ceasul pe tejghea.** Rămâne. Ada trebuie să facă ceva în următoarele zece secunde.\n\nOricare dintre primele șase poate merge în mâini pricepute. *Jane Eyre* tocmai ți-a arătat unul care începe cu ploaie. Contează ca în acel început ceva să apese pe cineva.\n\nNu le arunca pe celelalte. Înmormântarea și istoria familiei o să-ți fie de folos chiar în capitolul trei. Scrie câte un rând despre fiecare la Idei, în planul tău, și o să fie acolo când ai nevoie de ele."
  },
  {
   "heading": "Repară un început slab: taie încălzirea, apoi adaugă o dorință",
   "body": "Iată o primă ciornă. Nu e proastă. E un scriitor care se pregătește să scrie.\n\n> Ada s-a trezit la șapte. Era o sâmbătă rece și cenușie. S-a uitat în oglindă la părul ei lung și castaniu. Avea cincisprezece ani și locuia cu mama ei deasupra unui atelier de reparații. Bunicul, care o învățase totul despre ceasuri, murise în martie și fusese îngropat cu ceasul lui preferat, iar ei îi era tare dor de el.\n>\n> A mâncat și a coborât în atelier. Era o zi normală, până când a intrat un băiat.\n\nUltima propoziție o dă de gol. Când citești „era o zi normală, până când”, povestea începe după „până când”. Așa că taie până la băiat.\n\n> A intrat un băiat și a pus un ceas pe tejghea. Era ceasul bunicului ei. Ada a fost șocată, pentru că bunicul fusese îngropat cu el în martie.\n\nSe întâmplă ceva încă din a doua propoziție. Rândurile tăiate n-au fost degeaba, pentru că trebuia să le scrii ca s-o cunoști pe Ada.\n\nLipsește un lucru. Cititorii merg după un om care vrea ceva, chiar înainte să știe cine e. Poate fi ceva mărunt. Pe pagina ei din plan, Ada vrea acasă. Pune asta.\n\n> Era unu fără patru minute și Ada întorsese deja plăcuța de pe ușă când băiatul a pus un ceas pe tejghea.\n>\n> – S-a oprit, a zis el.\n>\n> – E închis.\n>\n> – Pe ușă scrie unu.\n\nN-avem vârsta ei, nici părul, nici bunicul. Știm însă că mai calcă puțin regulile și că băiatul e încăpățânat. E întinsă și o capcană: încearcă să scape tocmai de omul pe care, în curând, n-o să mai vrea să-l lase să plece."
  },
  {
   "heading": "Repară-l din nou: lasă lucrul ciudat să intre încet",
   "body": "Prima ciornă avea o singură surpriză și a dat-o cu etichetă cu tot: „șocată”. Dacă o spui dintr-odată, se și termină dintr-odată. Lasă-ți personajul să ajungă acolo pas cu pas, iar cititorul să ajungă odată cu ea.\n\n> L-a luat în mână, ca să plece odată băiatul. Era greu și cineva avusese grijă de el. Lângă șase era o zgârietură.\n>\n> Ada știa zgârietura aceea. O făcuse ea, la nouă ani, cu o șurubelniță pe care n-avea voie s-o atingă.\n>\n> – De unde îl ai?\n>\n> – Poți să-l repari sau nu?\n>\n> Ultima oară când văzuse ceasul, era la mâna bunicului, iar omul de la pompe funebre o întreba pe mama ei dacă poate să închidă capacul.\n\nUită-te la ordine: greu, îngrijit, o zgârietură, zgârietura *ei*, mâna bunicului, capacul. Fiecare pas îl face mai rău pe următorul. Cuvântul „șocată” a dispărut și n-o să-i ducă nimeni dorul.\n\nTot ce conta în prima ciornă e aici. Știm că a existat un bunic, că o lăsa lângă uneltele lui și că a murit. Am aflat în timp ce se întâmpla ceva, așa că n-a părut niciodată o informație.\n\nAlt scriitor ar începe cu capacul și ar merge înapoi. E altă poveste și ar putea fi una bună."
  },
  {
   "heading": "Scrie prima propoziție la urmă",
   "body": "Prima propoziție pare grea pentru că îi ceri să prezinte o poveste pe care încă n-ai cunoscut-o. Pune una oarecare și mergi mai departe. Când termini ciorna, știi despre ce e povestea și te poți întoarce să alegi.\n\nScrie atunci cinci și ascultă-le. Iată trei pentru Ada.\n\n- **„Era unu fără patru minute și Ada întorsese deja plăcuța de pe ușă.”** Liniștită. Promite o poveste despre oameni.\n- **„Ceasul se oprise la două și zece, ceea ce era ciudat, pentru că stătea sub pământ din martie.”** Promite un mister și poate o fantomă.\n- **„Bunicul meu a fost îngropat cu trei lucruri, iar unul dintre ele e pe tejgheaua mea.”** Acum povestește chiar Ada și pare furioasă.\n\nNiciuna nu e cea corectă. Fiecare deschide altă carte, așa că alege-o pe cea pe care vrei s-o scrii. Prima propoziție e o promisiune, iar singura proastă e aceea pe care povestea n-o ține. Dacă prima pagină e cu fantome și restul e despre teme, cititorul se simte păcălit, oricât de bune ar fi temele."
  },
  {
   "heading": "Alte trei feluri de a începe o poveste",
   "body": "Începuturile bune nu seamănă între ele. Iată trei din cărți care se citesc și azi.\n\n- **Un lucru care nu poate fi adevărat.** „Marley murise, asta ca să începem cu începutul.” E din [*Colind de Crăciun*](/s/a-christmas-carol-classic) de Charles Dickens. Șmecheria e în „ca să începem”. Ce mai poate urma după moarte?\n- **Un om pe care nu-l place nimeni.** „Când Mary Lennox a fost trimisă la Misselthwaite Manor, să stea la unchiul ei, toată lumea a spus că nu se mai văzuse un copil atât de nesuferit. Și chiar așa era.” E din [*Grădina secretă*](/s/the-secret-garden-ajflvk) de Frances Hodgson Burnett. Un copil e trimis departe, iar autoarea refuză să fie politicoasă cu ea.\n- **O ușă care se închide.** „În ziua aceea nu era chip să mergem la plimbare.” Pe asta o știi deja.\n\nUna e o glumă despre moarte, una e o bârfă și una e o după-amiază ploioasă. Au în comun faptul că fiecare te lasă cu ceva ce vrei să afli.\n\nIa o carte la care ții, copiază de mână primul paragraf și scrie lângă fiecare propoziție ce te face să te întrebi. Zece minute de felul ăsta te învață mai mult decât o listă de reguli, iar profesorul ți-l alegi tu."
  },
  {
   "heading": "Verifică-ți începutul",
   "body": "Fă întâi exercițiul de mai jos. Apoi citește-ți pagina cu voce tare și vezi la care dintre întrebări poți răspunde.\n\n- Ce e altfel azi?\n- Ce vrea cineva în primele rânduri, chiar dacă e ceva mărunt?\n- Ce îi stă în cale?\n- Ce propoziție l-ar face pe un necunoscut s-o citească pe următoarea? Marcheaz-o. Dacă e a patra, încearcă să începi de acolo.\n- E vreun lucru pe care cititorul l-ar putea afla mai târziu?\n- Restul poveștii ține promisiunea de pe prima pagină?\n\nUn „nu” nu e o greșeală. Dacă știi de ce ai făcut așa, lasă-l.\n\nPe {{productName}} nu-ți vede nimeni povestea până nu publici un capitol, așa că un început prost poate rămâne cât ai nevoie de el. Dacă tai ceva și îl vrei înapoi, Istoric, în editor, păstrează versiunile mai vechi 90 de zile. O propoziție la care ții deja e mai în siguranță la Idei. Când vrei să lași pe cineva să intre, publică prima pagină în [forumul Primele capitole](/forums) și pune o întrebare sub ea: „Ce credeți că se întâmplă mai departe?” Dacă oamenii încearcă să ghicească, sunt curioși. Dacă nu ghicește nimeni, poate că povestea începe puțin mai jos."
  },
  {
   "heading": "Compară geaca ta cu asta",
   "body": "Acesta e un răspuns posibil la exercițiu. Al tău o să fie altfel, și tocmai asta e ideea.\n\nÎnceputurile tăiate au fost Sam la petrecere (încă n-a mers nimic prost) și Sam acasă, golind buzunarele (în siguranță, cu toată noaptea înainte). Acesta a rămas pentru că aici are cam două minute.\n\n> Geaca avea culoarea care trebuia și greutatea care nu trebuia.\n>\n> Sam și-a dat seama în autobuz, când a băgat mâinile în buzunare să și le încălzească. În stângul erau niște chei și nu erau ale lui. În dreptul era o fotografie împăturită în patru.\n>\n> A desfăcut-o sub becul de lângă ușă.\n>\n> Era o poză cu casa lui. Cineva o făcuse de peste drum, vara, și desenase un cerculeț în jurul ferestrei de la camera lui.\n>\n> – Coborâți la prima? a zis șoferul.\n>\n> Sam s-a uitat la buton. S-a uitat la ceilalți patru oameni din autobuz.\n>\n> – Nu, a zis. Mergeți mai departe.\n\nPrima propoziție nu e aproape nimic, o geacă în care ceva nu e în regulă. Apoi vine câte un lucru pe rând: cheile, fotografia, casa lui, cerculețul. Se termină cu o alegere. Nu știm a cui e geaca. Pe hartă, între Sam și omul acela nu e încă nicio linie."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "„Mă bucuram: niciodată nu mi-au plăcut plimbările lungi, mai ales în după-amiezile reci.” Așa începe al doilea paragraf. Primul vorbea doar despre vreme. Cu „mă bucuram” intră un om în ea și nu simte ce te așteptai. Dacă începutul tău are o priveliște sau o furtună, adaugă un rând despre ce simte cineva când o vede și fă din el o surpriză.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "Geaca greșită",
  "text": "Cineva vine acasă de la o petrecere într-o geacă ce nu e a lui. În buzunar e ceva. Scrie trei începuturi de două sau trei rânduri, fiecare în alt moment al serii. Înainte să alegi, desenează harta: a cui e geaca și ce legătură are cu cel care o poartă? Taie două începuturi și notează de ce. Apoi mergi mai departe cu cel rămas, până pe la 150 de cuvinte, și oprește-te când omul trebuie să hotărască ceva. La final, compară cu varianta din pasul 10.",
  "minutes": 20
 },
 "related": [
  "finding-a-story-idea",
  "your-first-chapter",
  "goals-conflict-and-stakes"
 ],
 "author": "robert",
 "picks": [
  "guides_home"
 ],
 "reviewBy": "2028-01-08",
 "search": {
  "title": "Cum începi o poveste: exemple și un început slab reparat",
  "description": "Cum începi o poveste: de unde pornești, începutul din Jane Eyre rând cu rând, o primă pagină slabă reparată pas cu pas și un exercițiu.",
  "hidden": false
 }
}$json$::jsonb);

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.publish_guide_translation(text, text, jsonb);
