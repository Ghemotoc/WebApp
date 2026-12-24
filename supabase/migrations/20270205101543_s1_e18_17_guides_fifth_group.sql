/*
 * Migration: writing guides in the site's other languages (S1-E18-17; Robert, 23 Dec 2026,
 * 06:58 UTC: "Ideally, the guides should also be translated", and 24 Dec 2026, 13:03 UTC).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4). Adding the texts here puts them
 * on every database at once, and staff can still edit, unpublish or restore them.
 * What it does: publishes each translated guide from the day of the release. A guide has one row for
 * each language, so no table changes. A language without a guide keeps showing the English one.
 * The guides in this file, in nine languages: writing-villains,
 *   goals-conflict-and-stakes,
 *   planning-without-a-plan.
 * One English sentence in planning-without-a-plan changes too, because
 * a woman who watches a boy from her window could be misread. That text waits for its own day,
 * and the correction waits with it.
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
    newest.content #>> '{steps,3,body}',
    'She has been watching him from the window, and she left the papers there because',
    'She left the papers there because'))),
  'published', greatest(newest.show_from, public.romania_today()), clock_timestamp()
from (
  select versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = 'planning-without-a-plan'
    and versions.language_code = 'en' and versions.market_code is null
    and versions.status = 'published'
  order by versions.show_from desc, versions.published_at desc
  limit 1
) as newest
where newest.user_id is null and not newest.is_removal
  and strpos(newest.content #>> '{steps,3,body}',
    'She has been watching him from the window, and she left the papers there because') > 0;

/* ---------- The translated guides ---------- */

-- ro: Cum scrii un personaj negativ credibil
select pg_temp.publish_guide_translation('writing-villains', 'ro', $json${
 "title": "Cum scrii un personaj negativ credibil",
 "summary": "Dă-i un motiv, un talent și un pic de dreptate și vezi cum un personaj negativ plat devine om.",
 "subtitle": "Ce face un personaj negativ să sperie, prin ce diferă de antagonist și unul plat, rescris până când aproape că îi dai dreptate.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "Ca să scrii un personaj negativ bun, dă-i o dorință, un motiv care lui i se pare întemeiat și priceperea să obțină ce vrea. Apoi pune-l exact acolo unde trebuie să treacă personajul tău principal.\n\nRar ne e frică de cineva doar pentru că ni se spune că e rău. Ne e frică atunci când se pricepe la ce face, când nu are de gând să se oprească și când, pentru o secundă incomodă, îl înțelegem.\n\nDespre secunda asta e ghidul de față. O să ne uităm la un pirat pe care ți-e greu să nu-l placi, o să construim un personaj negativ de la zero și o să-l lăsăm să se explice.",
 "steps": [
  {
   "heading": "Ce face ca un personaj negativ să fie reușit? Long John Silver",
   "body": "În [*Comoara din insulă*](/s/treasure-island-tiquoi), Robert Louis Stevenson ne dă un bucătar de corabie cu un singur picior și un papagal. Jim, băiatul care povestește, îl adoră. Silver e „neobosit de bun cu mine și mereu bucuros să mă vadă în bucătăria corabiei”. Îi zice lui Jim că e „isteț ca o vulpe”.\n\nApoi Jim se bagă într-un butoi cu mere, ațipește și îl aude pe Silver vorbind cu un marinar tânăr. Silver vrea să pună mâna pe corabie. Și îi mai spune marinarului că e isteț ca o vulpe. Jim observă că sunt „exact aceleași lingușeli pe care le folosise și cu mine”.\n\nDoare mai tare decât un cuțit. Uite ce a făcut Stevenson.\n\n- **Întâi ne-a plăcut de el.** Trădarea ne lovește și pe noi, nu doar pe Jim.\n- **Vrea ceva obișnuit.** Are cincizeci de ani și, după drumul ăsta, vrea să trăiască boierește.\n- **Se pricepe.** Bunătatea era o unealtă și a mers și la noi.\n- **Rămâne simpatic.** Mai târziu îl apără pe Jim și nu aflăm niciodată până la capăt de ce.\n\nAl tău poate fi cu totul altfel, dar astea patru merită furate."
  },
  {
   "heading": "Personaj negativ sau antagonist: care e diferența?",
   "body": "Antagonistul e cel care îi stă în cale personajului principal, numit și protagonist. Un personaj negativ e un antagonist gata să facă rău cu adevărat ca să obțină ce vrea.\n\n- Cea mai bună prietenă, care vrea același loc la școala de muzică, e o antagonistă. Nimeni n-a greșit cu nimic.\n- O prietenă care ascunde scrisoarea cu data audiției e pe cale să devină personajul negativ.\n- Și o furtună, o boală sau o regulă pot fi antagoniști, dar cu o furtună nu te poți certa.\n\nUn personaj principal care face lucruri rele și pe care îl urmărim totuși se numește antierou.\n\nMulte povești minunate n-au niciun personaj negativ. Dacă a ta e despre două surori care se iubesc și vor lucruri diferite, un vecin crud n-ar face decât să încurce.\n\nAșa că întreabă-te întâi de ce are nevoie povestea ta. Dacă îi trebuie cineva care alege să facă rău, citește mai departe."
  },
  {
   "heading": "Motivul: începe cu ce vrea",
   "body": "Hai să construim unul. Ada, de 15 ani, repară ceasuri în atelierul mamei ei. Cineva vrea ca atelierul să dispară. O să-i spunem Voss, iar clădirea e a lui.\n\n„Vrea să distrugă atelierul” nu ne ajută, pentru că nimeni nu se trezește dimineața cu gândul să distrugă un atelier de ceasuri. Întreabă mai departe ce ar câștiga din asta.\n\n- Vrea atelierul afară. De ce?\n- Vrea să vândă toată clădirea. De ce acum?\n- Fratele lui e bolnav, iar îngrijirea costă tot mai mult în fiecare lună. De ce nu spune?\n- Îi e rușine, fiindcă s-a împrumutat deja la toți cunoscuții.\n\nAcum e un om cu o dată în calendar. Vrea ceva ce am putea vrea și noi, iar răul stă în felul cum o face. I-ar putea spune mamei Adei adevărul. În schimb, lasă căldura să se strice și n-o repară.\n\nCe vrea, de ce și ce limită e gata să treacă. Atât ajunge ca să începi un personaj negativ."
  },
  {
   "heading": "Lasă-l să explice de ce are dreptate",
   "body": "Dă-i personajului negativ o pagină și lasă-l să vorbească. Nu trebuie neapărat s-o folosești în poveste. Uite-l pe Voss.\n\n> De patruzeci de ani mă port frumos cu familia asta. V-au spus? Bunicul a plătit o iarnă întreagă jumătate de chirie și nu i-am trecut-o niciodată la datorii. Ea are o meserie. Ceasuri poate să repare oriunde. Frate-meu nu poate să fie bolnav oriunde. Are un pat, lângă o fereastră, și cineva trebuie să-l plătească. N-am stricat eu căldura. Doar că n-am chemat pe nimeni.\n\nEl nu se crede personaj negativ. E obosit și ține o listă cu propriile fapte bune.\n\nPe deasupra, aproape tot ce spune e adevărat. De asta poate ieși o ceartă bună între el și Ada. Dacă greșește în toate, ei îi ajunge să i-o spună. Dacă are dreptate pe jumătate, ea trebuie să se gândească.\n\nCaută propoziția în care se vede scuza. Aici e ultima."
  },
  {
   "heading": "De la un personaj plat la un om",
   "body": "Uite cum ar putea ieși Voss din prima.\n\n> Voss râse cu răceală. „Ai timp până vineri, fetiță jalnică”, zise el, iar ochii lui negri sclipeau de răutate. „Apoi atelierul ăsta va fi al meu!”\n\nNe spune ce să simțim și nu ne lasă nimic de descoperit. Și, oricum, clădirea e deja a lui. Acum, aceeași vizită încă o dată.\n\n> Voss își șterse pantofii, deși podeaua era mai murdară decât strada. Adusese ceasul pe care bunicul Adei i-l reparase cândva și o rugă să-l potrivească.\n>\n> – E frig aici, zise el.\n>\n> – S-a stricat căldura, zise Ada. V-am scris.\n>\n> – Da?\n>\n> Întinse brațul, ca ea să-i pună ceasul la loc.\n>\n> – N-ar trebui să lucrezi cu mâinile reci. Așa se fac greșelile.\n\n**Ce s-a schimbat?** E politicos. Știe de căldură și știe că și ea știe. Ce spune poate fi o amenințare sau un sfat bun, iar Ada n-are cui să se plângă.\n\nDacă ți-e dor de primul Voss, nu-i nimic. E loc și pentru personaje negative care râd. Ai grijă doar să fie amuzante intenționat."
  },
  {
   "heading": "Cum faci un personaj negativ să sperie",
   "body": "Frica crește în spațiul dintre ce face un personaj negativ și ce ar putea face. Uite câteva feluri de a mări spațiul ăsta.\n\n**Fă-l bun la ceva.** Voss ține minte tot. Știe când a întârziat chiria și ce a spus doctorul.\n\n**Lasă-l să câștige devreme.** Dacă eroina ta îl învinge de trei ori, nu ne mai facem griji. Lasă-l pe Voss să obțină ce vrea o dată, la mijloc, și fă ca asta s-o coste pe Ada ceva ce nu poate repara.\n\n**Arată că ceilalți se feresc.** Femeia de la brutărie tace când intră el. Încă nu l-am văzut făcând nimic și deja vrem să plecăm.\n\n**Ține-l calm.** Cine țipă și-a pierdut controlul. Un personaj negativ liniștit îl are încă.\n\n**Păstrează ceva pentru tine.** Spune ce le-a făcut celor care au avut atelierul înainte sau arată-ne vitrina goală și lasă-ne să ne întrebăm. Încearcă amândouă și păstreaz-o pe cea care nu te lasă să dormi."
  },
  {
   "heading": "Un motiv nu e o scuză",
   "body": "În [*Frankenstein*](/s/frankenstein-jlu2oj), creatura îl întâlnește pe omul care a făcut-o și a părăsit-o. „Eram blând și bun; nefericirea m-a făcut demon”, spune ea. Am văzut cum s-au purtat oamenii cu ea și o credem. A și ucis un copil. Mary Shelley nu ne cere să alegem între cele două. Le lasă pe amândouă să fie adevărate.\n\nEchilibrul ăsta îl cauți când îi dai unui personaj negativ un trecut. Trecutul explică de ce tocmai drumul ăsta i s-a părut deschis. Altcineva, cu același trecut, a luat-o pe alt drum, și poate fi foarte puternic să-l ai și pe omul acela în poveste.\n\nAi grijă și la scurtături. O cicatrice, o boală sau un accent nu sunt un motiv ca să faci rău, iar cititorii care au așa ceva s-au săturat să se regăsească mereu în rolul celui rău. O alegere spune mult mai mult.\n\nIar uneori poți hotărî să nu explici nimic. În basm, lupului îi e foame, și îl înțelegem de sute de ani."
  },
  {
   "heading": "Dă-i personajului negativ pagina lui",
   "body": "Pe eroi îi plănuim săptămâni întregi, iar personajul negativ îl inventăm în ziua în care intră pe ușă. Încearcă invers și notează patru lucruri.\n\n- Ce vrea și până când?\n- Ce crede, de i se pare că totul e în regulă?\n- Ce n-ar face niciodată?\n- Ce are în comun cu personajul principal?\n\nA treia e un cadou. Voss nu minte niciodată când vine vorba de bani. Așa că, în ziua în care minte, știm cât de rău stau lucrurile.\n\nÎn Atlasul poveștii de pe {{productName}}, planul privat care vine cu fiecare poveste, personajul negativ are aceeași pagină ca eroul. Adaugă un personaj, alege rolul „Antagonist” și completează „Ce își dorește” și „Valori și principii”. Apoi deschide pagina Adei și citește-le una lângă alta. Dacă vor același lucru din motive diferite, probabil ai găsit inima poveștii.\n\nDouă pagini într-un caiet sunt la fel de bune."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos e despre seara dinainte. Scrie întâi seara ta, apoi întoarce-te aici. Uite una cu un personaj nou, o fată pe care o cheamă Petra și care urmează să mintă la școală.\n\n> N-o să zic că Lena a luat banii. O să zic că am văzut-o lângă secretariat. Chiar era lângă secretariat. Eram toți acolo. Lumea n-are decât să creadă ce vrea.\n>\n> N-o să pățească nimic. Pe Lena o iubește toată lumea. O să fie supărați o săptămână, apoi o să vină tatăl ei, în paltonul ăla frumos, și gata. Dacă sunt eu, nu vine nimeni. Așa stau lucrurile. Nu eu am hotărât așa.\n>\n> I-am pus la loc fularul, ăla pe care îl împrumutasem. L-am spălat înainte.\n\n**Ce vrea?** Să nu fie prinsă, pentru că nimeni nu i-ar lua apărarea.\n\n**De ce are dreptate, în ochii ei?** Pe Lena o costă mai puțin. Spune chiar și cât o să țină.\n\n**Unde se vede?** La fular. Cineva cu conștiința împăcată nu l-ar fi spălat.\n\nPetra nu spune nicio clipă că e rea sau că îi pare rău. Face doar ceva cu un fular, iar noi înțelegem mai mult decât voia să ne spună."
  }
 ],
 "example": {
  "title": "Comoara din insulă",
  "author": "Robert Louis Stevenson",
  "text": "Citește capitolul 10, unde Jim se împrietenește cu bucătarul, apoi capitolul 11, unde îl aude din butoiul cu mere. Subliniază în primul tot ce te-a făcut să-l placi pe Silver. Apoi vezi care dintre lucrurile astea te sperie în al doilea. De multe ori sunt aceleași, iar Stevenson aproape că nu mai are nimic de adăugat.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Seara dinainte",
  "text": "Mâine, personajul tău negativ o să facă cel mai rău lucru din toată povestea. Scrie vreo 150 de cuvinte cu vocea lui, în seara asta.\n\nLasă-l să explice de ce are dreptate. N-are voie să-și spună „rău” și n-are voie să-și ceară iertare. Un gest mic să arate că o parte din el știe.\n\nApoi citește textul ca omul pe care urmează să-l rănească. Dacă ți-e puțin milă de personajul negativ și tot vrei să-l oprești, merge.\n\nPoți păstra pagina pentru tine sau o poți face prima pagină a unei povești noi pe {{productName}}. Unele povești sunt mai bune văzute din partea aia.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum scrii un personaj negativ credibil, cu exemple",
  "description": "Cum scrii un personaj negativ bun: o dorință, un motiv și un talent. Unul plat, rescris, antagonist sau personaj negativ și un exercițiu.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så skriver du en skurk som läsaren tror på
select pg_temp.publish_guide_translation('writing-villains', 'sv', $json${
 "title": "Så skriver du en skurk som läsaren tror på",
 "summary": "Ge skurken ett skäl, en talang och en poäng, och se en platt skurk bli en människa.",
 "subtitle": "Vad som gör en skurk skrämmande, skillnaden mellan skurk och antagonist, och en platt skurk omskriven tills du nästan håller med.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "För att skriva en bra skurk behöver du ge personen något att vilja ha, ett skäl som låter rimligt i de egna öronen och förmågan att lyckas. Ställ sedan skurken precis där din huvudkaraktär måste fram.\n\nVi blir sällan rädda för någon bara för att vi får höra att personen är ond. Vi blir rädda när skurken är skicklig, när den inte tänker sluta och när vi, i en obehaglig sekund, förstår hur den tänker.\n\nDen sekunden är vad den här guiden handlar om. Vi ska titta på en pirat som är svår att inte gilla, bygga en skurk från grunden och låta honom förklara sig.",
 "steps": [
  {
   "heading": "Vad är det som gör en skurk bra? Long John Silver",
   "body": "I [*Skattkammarön*](/s/treasure-island-tiquoi) ger Robert Louis Stevenson oss en skeppskock med ett ben och en papegoja. Jim, pojken som berättar, avgudar honom. Silver är ”outtröttligt vänlig och alltid glad att se mig i kabyssen”. Han säger att Jim är ”klipsk som få”.\n\nSedan kryper Jim ner i en äppeltunna, slumrar nästan till och hör Silver prata med en ung sjöman. Silver tänker ta över skeppet. Han säger också till sjömannen att han är klipsk som få. Jim lägger märke till att det är ”exakt samma smicker som han hade använt på mig”.\n\nDet gör ondare än en kniv. Se vad Stevenson har gjort.\n\n- **Vi gillade honom först.** Sveket drabbar oss lika mycket som Jim.\n- **Han vill ha något vanligt.** Han är femtio, och efter den här resan tänker han leva som en fin herre.\n- **Han är bra på det.** Vänligheten var ett verktyg, och det fungerade på oss.\n- **Han fortsätter vara lätt att tycka om.** Senare skyddar han Jim, och vi får aldrig riktigt veta varför.\n\nDin skurk kan bli en helt annan, men de fyra är värda att stjäla."
  },
  {
   "heading": "Skurk eller antagonist: vad är skillnaden?",
   "body": "En antagonist är den som står i vägen för huvudkaraktären, som också kallas protagonist. En skurk är en antagonist som är beredd att göra verklig skada för att få som den vill.\n\n- En bästa vän som söker samma plats på musikskolan är en antagonist. Ingen har gjort något fel.\n- En vän som gömmer brevet med datumet för provspelningen är på väg att bli en skurk.\n- En storm, en sjukdom eller en regel kan också vara en antagonist, men man kan inte gräla med en storm.\n\nEn huvudkaraktär som gör dåliga saker, och som vi ändå följer, kallas antihjälte.\n\nMånga underbara berättelser har ingen skurk alls. Handlar din berättelse om två systrar som älskar varandra och vill olika saker, så är en elak granne bara i vägen.\n\nFråga därför först vad din berättelse behöver. Behöver den någon som väljer att skada, läs vidare."
  },
  {
   "heading": "Skurkens motiv: börja med vad skurken vill ha",
   "body": "Vi bygger en. Ada, 15 år, lagar klockor i sin mammas butik. Någon vill bli av med butiken. Vi kallar honom Voss, och han äger huset.\n\n”Han vill förstöra butiken” hjälper oss inte, för ingen vaknar på morgonen och vill förstöra en klockbutik. Fortsätt fråga vad han skulle få ut av det.\n\n- Han vill ha bort butiken. Varför?\n- Han vill sälja hela huset. Varför just nu?\n- Hans bror är sjuk, och vården kostar mer för varje månad. Varför säger han inte det?\n- Han skäms, för han har redan lånat av alla han känner.\n\nNu är han en människa med ett datum i kalendern. Han vill ha något som vi själva skulle kunna vilja, och skadan ligger i hur han går till väga. Han kunde berätta sanningen för Adas mamma. I stället låter han värmen gå sönder och lagar den inte.\n\nVad han vill, varför, och vilken gräns han är beredd att gå över. Det räcker för att börja på en skurk."
  },
  {
   "heading": "Låt skurken förklara varför det är rätt",
   "body": "Ge din skurk en sida och låt den prata. Du behöver inte använda den i berättelsen. Här är Voss.\n\n> I fyrtio år har jag varit snäll mot den familjen. Har de berättat det? Morfadern betalade halva hyran en hel vinter, och jag skrev aldrig upp det. Hon har ett yrke. Hon kan laga klockor var som helst. Min bror kan inte vara sjuk var som helst. Han har en säng, vid ett fönster, och någon måste betala för den. Jag har inte haft sönder värmen. Jag har bara inte ringt någon.\n\nHan tycker inte att han är en skurk. Han är trött, och han för lista över sina egna goda gärningar.\n\nDet mesta han säger är dessutom sant. Det är därför han och Ada kan ha ett riktigt bra gräl. Har han fel i allt behöver hon bara säga det. Har han rätt till hälften måste hon tänka efter.\n\nLyssna efter meningen där bortförklaringen lyser igenom. Här är det den sista."
  },
  {
   "heading": "Från platt skurk till människa",
   "body": "Så här kan Voss bli på första försöket.\n\n> Voss skrattade kallt. ”Du har till fredag på dig, din patetiska lilla unge”, sa han, och hans svarta ögon glänste av ondska. ”Sedan är butiken min!”\n\nDen talar om för oss vad vi ska känna och lämnar inget kvar att upptäcka. Och huset är ju redan hans. Här är samma besök igen.\n\n> Voss torkade av skorna, fast golvet var smutsigare än gatan. Han hade med sig klockan som Adas morfar en gång hade lagat åt honom, och han bad henne ställa den.\n>\n> ”Det är kallt här inne”, sa han.\n>\n> ”Värmen är trasig”, sa Ada. ”Vi har skrivit till dig.”\n>\n> ”Har ni?” Han sträckte fram armen så att hon kunde sätta på honom klockan igen. ”Du borde inte arbeta med kalla händer. Det är då det blir fel.”\n\n**Vad har ändrats?** Han är artig. Han vet om det där med värmen, och han vet att hon vet det. Det han säger kan vara ett hot eller ett gott råd, och Ada kan inte klaga på det hos någon.\n\nSaknar du den första Voss är det helt i sin ordning. Det finns plats för skurkar som skrattar. Se bara till att de är roliga med flit."
  },
  {
   "heading": "Så blir en skurk skrämmande",
   "body": "Rädslan växer i utrymmet mellan det skurken gör och det skurken skulle kunna göra. Här är några sätt att göra utrymmet större.\n\n**Låt skurken vara bra på något.** Voss kommer ihåg allt. Han vet när hyran var sen och vad läkaren sa.\n\n**Låt skurken vinna tidigt.** Om din hjälte vinner tre gånger slutar vi oroa oss. Låt Voss få som han vill en gång, mitt i berättelsen, och låt det kosta Ada något som hon inte kan laga.\n\n**Visa att andra är försiktiga.** Kvinnan från bageriet tystnar när han kommer in. Vi har inte sett honom göra något än, och vi vill redan gå därifrån.\n\n**Håll skurken lugn.** Den som skriker har tappat kontrollen. En tyst skurk har den kvar.\n\n**Håll inne med något.** Berätta vad han gjorde med dem som hade butiken före, eller låt oss se det tomma skyltfönstret och undra. Prova båda, och behåll den som följer med dig in i natten."
  },
  {
   "heading": "Ett skäl är ingen ursäkt",
   "body": "I [*Frankenstein*](/s/frankenstein-jlu2oj) möter varelsen mannen som skapade honom och övergav honom. ”Jag var mild och god; eländet gjorde mig till en djävul”, säger han. Vi har sett hur människor har behandlat honom, och vi tror honom. Han har också dödat ett barn. Mary Shelley ber oss inte välja mellan de två. Hon låter båda vara sanna.\n\nDet är den balansen du letar efter när du ger en skurk ett förflutet. Det förklarar varför just den här vägen verkade öppen. Någon annan med samma bakgrund tog en annan väg, och det kan bli starkt att ha med den personen i berättelsen.\n\nSe också upp med genvägar. Ett ärr, en sjukdom eller en brytning är inget skäl att skada någon, och läsare som har något av det är trötta på att träffa sig själva som den onda. Ett val säger mycket mer.\n\nOch ibland kan du välja att inte förklara något alls. I sagan är vargen hungrig, och det har vi förstått i hundratals år."
  },
  {
   "heading": "Ge skurken en egen sida",
   "body": "Vi planerar hjältar i veckor och hittar sedan på skurken samma dag som den kliver in. Prova tvärtom, och skriv ner fyra saker.\n\n- Vad vill skurken ha, och när senast?\n- Vad tror skurken på som gör att allt känns rätt?\n- Vad skulle skurken aldrig göra?\n- Vad har skurken och huvudkaraktären gemensamt?\n\nDen tredje är en gåva. Voss ljuger aldrig om pengar. Så den dag han gör det förstår vi hur illa det är.\n\nI Story Atlas på {{productName}}, den privata planen som följer med varje berättelse, får skurken samma slags sida som hjälten. Lägg till en karaktär, välj ”Antagonist” som roll och fyll i ”Vad karaktären vill ha” och ”Värderingar och principer”. Öppna sedan Adas sida och läs de två bredvid varandra. Vill de ha samma sak av olika skäl har du nog hittat hjärtat i din berättelse.\n\nTvå sidor i ett anteckningsblock fungerar lika bra."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför handlar om kvällen före. Skriv din egen först och kom sedan tillbaka. Här är en med en ny skurk, en flicka som heter Petra och som snart ska ljuga i skolan.\n\n> Jag tänker inte säga att Lena tog pengarna. Jag tänker säga att jag såg henne i närheten av expeditionen. Hon var i närheten av expeditionen. Det var vi alla. Folk får tro vad de vill.\n>\n> Hon klarar sig. Alla älskar Lena. De är arga i en vecka, och sedan kommer hennes pappa dit, i den fina rocken, och så är det över. Är det jag så kommer ingen. Det är bara så det är. Det är inte jag som har bestämt det.\n>\n> Jag har lagt tillbaka hennes halsduk, den jag lånade. Jag tvättade den först.\n\n**Vad vill hon?** Slippa åka fast, för ingen skulle ställa upp för henne.\n\n**Varför har hon rätt i sina egna ögon?** Det kostar Lena mindre. Hon säger till och med hur länge det kommer att vara.\n\n**Var märks det?** På halsduken. Den som tyckte att allt var som det skulle hade inte tvättat den.\n\nPetra säger aldrig att hon är dålig eller att hon ångrar sig. Hon gör bara något med en halsduk, och vi förstår mer än hon ville berätta."
  }
 ],
 "example": {
  "title": "Skattkammarön",
  "author": "Robert Louis Stevenson",
  "text": "Läs kapitel 10, där Jim blir vän med kocken, och sedan kapitel 11, där han hör honom inifrån äppeltunnan. Stryk under allt som fick dig att tycka om Silver i det första. Se sedan vilka av de sakerna som skrämmer dig i det andra. Ofta är det samma, och Stevenson behöver knappt lägga till något nytt.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Kvällen före",
  "text": "I morgon ska din skurk göra det värsta den gör i hela berättelsen. Skriv ungefär 150 ord med skurkens egen röst, i kväll.\n\nLåt skurken förklara varför det är rätt. Ordet ”ond” är förbjudet, och det är ”förlåt” också. Låt en liten handling visa att en del av skurken vet.\n\nLäs det sedan som den som snart ska bli sårad. Tycker du lite synd om skurken och ändå vill stoppa den, då fungerar det.\n\nDu kan behålla sidan för dig själv eller låta den bli första sidan i en ny berättelse på {{productName}}. En del berättelser är bättre från det hållet.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Så skriver du en skurk som läsaren tror på, med exempel",
  "description": "Så skriver du en bra skurk: ge den en vilja, ett skäl och en talang. Se en platt skurk skrivas om, plus skurk eller antagonist och en övning.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik skriver du en skurk leserne tror på
select pg_temp.publish_guide_translation('writing-villains', 'nb', $json${
 "title": "Slik skriver du en skurk leserne tror på",
 "summary": "Gi skurken en grunn, et talent og et poeng, og se en flat skurk bli til et menneske.",
 "subtitle": "Hva som gjør en skurk skremmende, forskjellen på en skurk og en antagonist, og en flat skurk skrevet om til du nesten er enig.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "For å skrive en god skurk må du gi personen noe å ville ha, en grunn som høres rimelig ut i egne ører, og evnen til å få det til. Sett så skurken akkurat der hovedkarakteren din må fram.\n\nVi blir sjelden redde for noen bare fordi vi får høre at de er onde. Vi blir redde når skurken er dyktig, når den ikke har tenkt å gi seg, og når vi i ett ubehagelig sekund skjønner hvordan den tenker.\n\nDet sekundet er det denne guiden handler om. Vi skal se på en pirat det er vanskelig ikke å like, bygge en skurk fra bunnen av og la ham forklare seg.",
 "steps": [
  {
   "heading": "Hva kjennetegner en god skurk? Long John Silver",
   "body": "I [*Skatten på sjørøverøya*](/s/treasure-island-tiquoi) gir Robert Louis Stevenson oss en skipskokk med ett bein og en papegøye. Jim, gutten som forteller, forguder ham. Silver er «utrettelig vennlig og alltid glad for å se meg i byssa». Han sier at Jim er «kvikk som et ekorn».\n\nSå klatrer Jim opp i en epletønne, sovner nesten og hører Silver snakke med en ung sjømann. Silver har tenkt å ta over skipet. Han sier også til sjømannen at han er kvikk som et ekorn. Jim legger merke til at det er «nøyaktig den samme smigeren som han hadde brukt på meg».\n\nDet gjør vondere enn en kniv. Se hva Stevenson har gjort.\n\n- **Vi likte ham først.** Sviket rammer oss like mye som Jim.\n- **Han vil ha noe vanlig.** Han er femti, og etter denne turen har han tenkt å leve som en fin herre.\n- **Han er god til det.** Vennligheten var et verktøy, og det virket på oss.\n- **Han er lett å like hele veien.** Senere beskytter han Jim, og vi får aldri helt vite hvorfor.\n\nDin skurk kan bli en helt annen, men disse fire er verdt å stjele."
  },
  {
   "heading": "Skurk eller antagonist: Hva er forskjellen?",
   "body": "En antagonist, eller motstander, er den som står i veien for hovedkarakteren, som også kalles protagonisten. En skurk er en antagonist som er villig til å gjøre virkelig skade for å få det som den vil.\n\n- En bestevenn som søker på den samme plassen på musikkskolen, er en antagonist. Ingen har gjort noe galt.\n- En venn som gjemmer brevet med datoen for prøvespillet, er på vei til å bli en skurk.\n- En storm, en sykdom eller en regel kan også være en antagonist, men det går ikke an å krangle med en storm.\n\nEn hovedkarakter som gjør dårlige ting, og som vi følger likevel, kalles en antihelt.\n\nMange fantastiske fortellinger har ingen skurk i det hele tatt. Handler fortellingen din om to søstre som er glad i hverandre og vil ulike ting, er en slem nabo bare i veien.\n\nSpør derfor først hva fortellingen din trenger. Trenger den noen som velger å gjøre skade, så les videre."
  },
  {
   "heading": "Skurkens motiv: Begynn med hva skurken vil ha",
   "body": "Vi bygger en. Ada, 15 år, reparerer klokker i butikken til moren sin. Noen vil ha butikken bort. Vi kaller ham Voss, og han eier bygningen.\n\n«Han vil ødelegge butikken» hjelper oss ikke, for ingen våkner om morgenen og har lyst til å ødelegge en klokkebutikk. Fortsett å spørre hva han ville få ut av det.\n\n- Han vil ha butikken ut. Hvorfor?\n- Han vil selge hele bygningen. Hvorfor akkurat nå?\n- Broren hans er syk, og pleien koster mer for hver måned. Hvorfor sier han ikke det?\n- Han skammer seg, for han har allerede lånt av alle han kjenner.\n\nNå er han et menneske med en dato i kalenderen. Han vil ha noe vi selv kunne ha ønsket oss, og skaden ligger i hvordan han går fram. Han kunne fortalt moren til Ada sannheten. I stedet lar han varmen gå i stykker og reparerer den ikke.\n\nHva han vil, hvorfor, og hvilken grense han er villig til å gå over. Det er nok til å begynne på en skurk."
  },
  {
   "heading": "La skurken forklare hvorfor det er riktig",
   "body": "Gi skurken din en side, og la den snakke. Du trenger ikke å bruke den i fortellingen. Her er Voss.\n\n> I førti år har jeg vært snill mot den familien. Har de fortalt deg det? Bestefaren betalte halv husleie en hel vinter, og jeg skrev det aldri ned. Hun har et yrke. Hun kan reparere klokker hvor som helst. Broren min kan ikke være syk hvor som helst. Han har én seng, ved ett vindu, og noen må betale for den. Jeg har ikke ødelagt varmen. Jeg har bare ikke ringt til noen.\n\nHan synes ikke selv at han er en skurk. Han er sliten, og han fører liste over sine egne gode gjerninger.\n\nDet meste av det han sier, er dessuten sant. Det er derfor han og Ada kan ha en virkelig god krangel. Tar han feil i alt, er det bare å si det. Har han halvveis rett, må hun tenke seg om.\n\nLytt etter setningen der unnskyldningen skinner gjennom. Her er det den siste."
  },
  {
   "heading": "Fra flat skurk til menneske",
   "body": "Slik kan Voss bli på første forsøk.\n\n> Voss lo kaldt. «Du har frist til fredag, din patetiske jentunge», sa han, og de svarte øynene hans lyste av ondskap. «Da er butikken min!»\n\nDen forteller oss hva vi skal føle, og lar det ikke være noe igjen å oppdage. Og bygningen er jo hans fra før. Her er det samme besøket en gang til.\n\n> Voss tørket av skoene, enda gulvet var skitnere enn gata. Han hadde med seg klokka som bestefaren til Ada en gang hadde reparert for ham, og han ba henne stille den.\n>\n> «Det er kaldt her inne», sa han.\n>\n> «Varmen er ødelagt», sa Ada. «Vi har skrevet til deg.»\n>\n> «Har dere?» Han rakte fram armen så hun kunne feste klokka på ham igjen. «Du burde ikke jobbe med kalde hender. Det er da feilene skjer.»\n\n**Hva er forandret?** Han er høflig. Han vet om varmen, og han vet at hun vet det. Det han sier, kan være en trussel eller et godt råd, og Ada kan ikke klage på det til noen.\n\nSavner du den første Voss, er det helt greit. Det er plass til skurker som ler. Bare sørg for at de er morsomme med vilje."
  },
  {
   "heading": "Slik blir en skurk skremmende",
   "body": "Frykten vokser i rommet mellom det skurken gjør, og det skurken kunne gjort. Her er noen måter å gjøre det rommet større på.\n\n**La skurken være god til noe.** Voss husker alt. Han vet når husleia kom for sent, og hva legen sa.\n\n**La skurken vinne tidlig.** Hvis helten din vinner tre ganger, slutter vi å være urolige. La Voss få det som han vil én gang, midt i fortellingen, og la det koste Ada noe hun ikke kan reparere.\n\n**Vis at andre er forsiktige.** Kvinnen fra bakeriet blir stille når han kommer inn. Vi har ikke sett ham gjøre noe ennå, og vi har allerede lyst til å gå.\n\n**Hold skurken rolig.** Den som roper, har mistet kontrollen. En stille skurk har den fortsatt.\n\n**Hold noe tilbake.** Fortell hva han gjorde med dem som hadde butikken før, eller la oss se det tomme butikkvinduet og lure. Prøv begge deler, og behold den som følger deg inn i natten."
  },
  {
   "heading": "En grunn er ingen unnskyldning",
   "body": "I [*Frankenstein*](/s/frankenstein-jlu2oj) møter skapningen mannen som laget ham og forlot ham. «Jeg var mild og god; elendigheten gjorde meg til en djevel», sier han. Vi har sett hvordan mennesker har behandlet ham, og vi tror ham. Han har også drept et barn. Mary Shelley ber oss ikke velge mellom de to. Hun lar begge være sanne.\n\nDet er den balansen du leter etter når du gir en skurk en fortid. Fortiden forklarer hvorfor akkurat denne veien så åpen ut. Noen andre med den samme fortiden tok en annen vei, og det kan bli sterkt å ha med den personen i fortellingen.\n\nVær også forsiktig med snarveier. Et arr, en sykdom eller en aksent er ingen grunn til å gjøre skade, og lesere som har noe av dette, er lei av å møte seg selv som den slemme. Et valg sier mye mer.\n\nOg noen ganger kan du velge å ikke forklare noe som helst. I eventyret er ulven sulten, og det har vi forstått i hundrevis av år."
  },
  {
   "heading": "Gi skurken sin egen side",
   "body": "Vi planlegger helter i ukevis og finner så på skurken den dagen den kommer inn døra. Prøv omvendt, og skriv ned fire ting.\n\n- Hva vil skurken ha, og innen når?\n- Hva tror skurken på som gjør at alt er i orden?\n- Hva vil skurken aldri gjøre?\n- Hva har skurken og hovedkarakteren til felles?\n\nDen tredje er en gave. Voss lyver aldri om penger. Så den dagen han gjør det, skjønner vi hvor ille det er.\n\nI Story Atlas på {{productName}}, den private planen som følger med hver fortelling, får skurken samme slags side som helten. Legg til en karakter, velg «Motstander» som rolle, og fyll ut «Hva karakteren vil» og «Verdier og prinsipper». Åpne så siden til Ada, og les de to ved siden av hverandre. Vil de ha det samme av ulike grunner, har du nok funnet hjertet i fortellingen.\n\nTo sider i en notatbok gjør samme nytten."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor handler om kvelden før. Skriv din egen først, og kom så tilbake. Her er en med en ny skurk, ei jente som heter Petra, og som snart skal lyve på skolen.\n\n> Jeg skal ikke si at Lena tok pengene. Jeg skal si at jeg så henne i nærheten av kontoret. Hun var i nærheten av kontoret. Det var vi alle sammen. Folk får tro hva de vil.\n>\n> Det går bra med henne. Alle elsker Lena. De er sinte i en uke, og så kommer faren hennes, i den fine frakken, og så er det over. Hvis det er meg, kommer det ingen. Det er bare sånn det er. Det er ikke jeg som har bestemt det.\n>\n> Jeg har lagt tilbake skjerfet hennes, det jeg lånte. Jeg vasket det først.\n\n**Hva vil hun?** Slippe å bli tatt, for ingen ville stille opp for henne.\n\n**Hvorfor har hun rett i egne øyne?** Det koster Lena mindre. Hun sier til og med hvor lenge det kommer til å vare.\n\n**Hvor merkes det?** På skjerfet. En som syntes at alt var som det skulle, ville ikke ha vasket det.\n\nPetra sier aldri at hun er slem, eller at hun er lei seg. Hun gjør bare noe med et skjerf, og vi forstår mer enn hun ville fortelle."
  }
 ],
 "example": {
  "title": "Skatten på sjørøverøya",
  "author": "Robert Louis Stevenson",
  "text": "Les kapittel 10, der Jim blir venn med kokken, og så kapittel 11, der han hører ham fra innsiden av epletønna. Strek under alt som fikk deg til å like Silver i det første. Se så hvilke av de tingene som skremmer deg i det andre. Ofte er det de samme, og Stevenson trenger nesten ikke å legge til noe nytt.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Kvelden før",
  "text": "I morgen skal skurken din gjøre det verste den gjør i hele fortellingen. Skriv omtrent 150 ord med skurkens egen stemme, i kveld.\n\nLa skurken forklare hvorfor det er riktig. Ordet «ond» er forbudt, og det er «unnskyld» også. La en liten handling vise at en del av skurken vet det.\n\nLes det så som den som snart skal bli såret. Synes du litt synd på skurken og likevel vil stoppe den, da virker det.\n\nDu kan beholde siden for deg selv eller la den bli første side i en ny fortelling på {{productName}}. Noen fortellinger er bedre fra den kanten.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Slik skriver du en skurk leserne tror på, med eksempler",
  "description": "Slik skriver du en god skurk: gi den en vilje, en grunn og et talent. Se en flat skurk skrevet om, pluss skurk mot antagonist og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan skriver du en skurk, læserne tror på
select pg_temp.publish_guide_translation('writing-villains', 'da', $json${
 "title": "Sådan skriver du en skurk, læserne tror på",
 "summary": "Giv skurken en grund, et talent og en pointe, og se en flad skurk blive til et menneske.",
 "subtitle": "Hvad der gør en skurk skræmmende, forskellen på en skurk og en antagonist, og en flad skurk skrevet om, til du næsten er enig.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "For at skrive en god skurk skal du give personen noget at ville have, en grund, der lyder rimelig i egne ører, og evnen til at få det. Stil så skurken præcis der, hvor din hovedkarakter skal frem.\n\nVi bliver sjældent bange for nogen, bare fordi vi får at vide, at de er onde. Vi bliver bange, når skurken er dygtig, når den ikke har tænkt sig at stoppe, og når vi i ét ubehageligt sekund godt kan se pointen.\n\nDet sekund er det, denne guide handler om. Vi skal se på en pirat, som det er svært ikke at kunne lide, bygge en skurk op fra bunden og lade ham forklare sig.",
 "steps": [
  {
   "heading": "Hvad kendetegner en god skurk? Long John Silver",
   "body": "I [*Skatteøen*](/s/treasure-island-tiquoi) giver Robert Louis Stevenson os en skibskok med ét ben og en papegøje. Jim, drengen, der fortæller, forguder ham. Silver er »utrætteligt venlig og altid glad for at se mig i kabyssen«. Han siger, at Jim er »kvik som et egern«.\n\nSå kravler Jim ned i en æbletønde, falder halvt i søvn og hører Silver tale med en ung sømand. Silver har tænkt sig at overtage skibet. Han siger også til sømanden, at han er kvik som et egern. Jim lægger mærke til, at det er »nøjagtig den samme smiger, som han havde brugt på mig«.\n\nDet gør mere ondt end en kniv. Se, hvad Stevenson har gjort.\n\n- **Vi kunne lide ham først.** Forræderiet rammer os lige så meget som Jim.\n- **Han vil have noget almindeligt.** Han er halvtreds, og efter denne tur har han tænkt sig at leve som en fin herre.\n- **Han er god til det.** Venligheden var et redskab, og det virkede på os.\n- **Han bliver ved med at være let at holde af.** Senere beskytter han Jim, og vi får aldrig helt at vide hvorfor.\n\nDin skurk kan blive en helt anden, men de fire er værd at stjæle."
  },
  {
   "heading": "Skurk eller antagonist: Hvad er forskellen?",
   "body": "En antagonist, eller modstander, er den, der står i vejen for hovedkarakteren, som også kaldes protagonisten. En skurk er en antagonist, der er parat til at gøre virkelig skade for at få sin vilje.\n\n- En bedste ven, der søger den samme plads på musikskolen, er en antagonist. Ingen har gjort noget forkert.\n- En ven, der skjuler brevet med datoen for optagelsesprøven, er på vej til at blive en skurk.\n- En storm, en sygdom eller en regel kan også være en antagonist, men man kan ikke skændes med en storm.\n\nEn hovedkarakter, der gør dårlige ting, og som vi alligevel følger, kaldes en antihelt.\n\nMange vidunderlige fortællinger har slet ingen skurk. Hvis din fortælling handler om to søstre, der elsker hinanden og vil noget forskelligt, er en ond nabo bare i vejen.\n\nSpørg derfor først, hvad din fortælling har brug for. Har den brug for en, der vælger at gøre skade, så læs videre."
  },
  {
   "heading": "Skurkens motiv: Begynd med, hvad skurken vil have",
   "body": "Lad os bygge en. Ada på 15 år reparerer ure i sin mors butik. Nogen vil have butikken væk. Vi kalder ham Voss, og han ejer bygningen.\n\n»Han vil ødelægge butikken« hjælper os ikke, for ingen vågner om morgenen med lyst til at ødelægge en urbutik. Bliv ved med at spørge, hvad han ville få ud af det.\n\n- Han vil have butikken ud. Hvorfor?\n- Han vil sælge hele bygningen. Hvorfor lige nu?\n- Hans bror er syg, og plejen koster mere for hver måned. Hvorfor siger han det ikke?\n- Han skammer sig, for han har allerede lånt af alle, han kender.\n\nNu er han et menneske med en dato i kalenderen. Han vil have noget, som vi selv kunne ønske os, og skaden ligger i, hvordan han griber det an. Han kunne fortælle Adas mor sandheden. I stedet lader han varmen gå i stykker og reparerer den ikke.\n\nHvad han vil, hvorfor, og hvilken grænse han er parat til at gå over. Det er nok til at begynde på en skurk."
  },
  {
   "heading": "Lad skurken forklare, hvorfor det er rigtigt",
   "body": "Giv din skurk en side, og lad den tale. Du behøver ikke at bruge den i fortællingen. Her er Voss.\n\n> I fyrre år har jeg været god ved den familie. Har de fortalt dig det? Bedstefaren betalte halv husleje en hel vinter, og jeg skrev det aldrig ned. Hun har et fag. Hun kan reparere ure hvor som helst. Min bror kan ikke være syg hvor som helst. Han har én seng ved ét vindue, og nogen skal betale for den. Jeg har ikke ødelagt varmen. Jeg har bare ikke ringet til nogen.\n\nHan synes ikke selv, at han er en skurk. Han er træt, og han fører liste over sine egne gode gerninger.\n\nDet meste af det, han siger, er også sandt. Det er derfor, han og Ada kan have et virkelig godt skænderi. Hvis han tager fejl i alt, skal hun bare sige det. Hvis han har halvt ret, er hun nødt til at tænke sig om.\n\nLyt efter den sætning, hvor undskyldningen skinner igennem. Her er det den sidste."
  },
  {
   "heading": "Fra flad skurk til menneske",
   "body": "Sådan her kan Voss blive i første forsøg.\n\n> Voss lo koldt. »Du har til på fredag, din patetiske lille tøs,« sagde han, og hans sorte øjne lyste af ondskab. »Så er butikken min!«\n\nDet fortæller os, hvad vi skal føle, og efterlader ikke noget, vi selv kan finde ud af. Og bygningen er jo hans i forvejen. Her er det samme besøg igen.\n\n> Voss tørrede skoene af, selv om gulvet var mere beskidt end gaden. Han havde taget det ur med, som Adas bedstefar engang havde repareret for ham, og han bad hende stille det.\n>\n> »Her er koldt,« sagde han.\n>\n> »Varmen er gået i stykker,« sagde Ada. »Vi har skrevet til dig.«\n>\n> »Har I det?« Han rakte armen frem, så hun kunne give ham uret på igen. »Du burde ikke arbejde med kolde hænder. Det er sådan, der sker fejl.«\n\n**Hvad er forandret?** Han er høflig. Han ved det med varmen, og han ved, at hun ved det. Det, han siger, kan være en trussel eller et godt råd, og Ada kan ikke klage over det til nogen.\n\nSavner du den første Voss, er det helt i orden. Der er plads til skurke, der ler. Sørg bare for, at de er sjove med vilje."
  },
  {
   "heading": "Sådan bliver en skurk skræmmende",
   "body": "Frygten vokser i rummet mellem det, skurken gør, og det, skurken kunne gøre. Her er nogle måder at gøre det rum større på.\n\n**Lad skurken være god til noget.** Voss husker alt. Han ved, hvornår huslejen kom for sent, og hvad lægen sagde.\n\n**Lad skurken vinde tidligt.** Hvis din helt vinder tre gange, holder vi op med at være nervøse. Lad Voss få sin vilje én gang, midt i fortællingen, og lad det koste Ada noget, hun ikke kan reparere.\n\n**Vis, at andre er forsigtige.** Kvinden fra bageriet bliver tavs, når han kommer ind. Vi har ikke set ham gøre noget endnu, og vi har allerede lyst til at gå.\n\n**Hold skurken rolig.** Den, der råber, har mistet kontrollen. En stille skurk har den stadig.\n\n**Hold noget tilbage.** Fortæl, hvad han gjorde ved dem, der havde butikken før, eller lad os se det tomme butiksvindue og gætte. Prøv begge dele, og behold den, der følger dig ind i natten."
  },
  {
   "heading": "En grund er ikke en undskyldning",
   "body": "I [*Frankenstein*](/s/frankenstein-jlu2oj) møder væsenet den mand, der skabte ham og forlod ham. »Jeg var mild og god; elendigheden gjorde mig til en djævel,« siger han. Vi har set, hvordan mennesker har behandlet ham, og vi tror ham. Han har også dræbt et barn. Mary Shelley beder os ikke vælge mellem de to. Hun lader begge dele være sande.\n\nDet er den balance, du leder efter, når du giver en skurk en fortid. Fortiden forklarer, hvorfor netop den vej så åben ud. En anden med den samme fortid gik en anden vej, og det kan være stærkt at have den person med i fortællingen.\n\nVær også forsigtig med genveje. Et ar, en sygdom eller en accent er ikke en grund til at gøre skade, og læsere, der har noget af det, er trætte af at møde sig selv som den onde. Et valg siger meget mere.\n\nOg nogle gange kan du beslutte ikke at forklare noget som helst. I eventyret er ulven sulten, og det har vi forstået i hundredvis af år."
  },
  {
   "heading": "Giv skurken sin egen side",
   "body": "Vi planlægger helte i ugevis og finder så på skurken den dag, den træder ind ad døren. Prøv omvendt, og skriv fire ting ned.\n\n- Hvad vil skurken have, og hvornår senest?\n- Hvad tror skurken på, som gør det hele i orden?\n- Hvad vil skurken aldrig gøre?\n- Hvad har skurken og hovedkarakteren til fælles?\n\nDen tredje er en gave. Voss lyver aldrig om penge. Så den dag han gør det, ved vi, hvor slemt det står til.\n\nI Story Atlas på {{productName}}, den private plan, der følger med hver fortælling, får skurken samme slags side som helten. Tilføj en karakter, vælg »Modstander« som rolle, og udfyld »Det, karakteren vil have« og »Værdier og principper«. Åbn så Adas side, og læs de to ved siden af hinanden. Hvis de vil have det samme af forskellige grunde, har du nok fundet hjertet i din fortælling.\n\nTo sider i en notesbog gør samme gavn."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder handler om aftenen før. Skriv din egen først, og kom så tilbage. Her er en med en ny skurk, en pige, der hedder Petra, og som snart skal lyve i skolen.\n\n> Jeg har ikke tænkt mig at sige, at Lena tog pengene. Jeg siger, at jeg så hende i nærheden af kontoret. Hun var i nærheden af kontoret. Det var vi alle sammen. Folk må tro, hvad de vil.\n>\n> Hun skal nok klare den. Alle elsker Lena. De er vrede i en uge, og så kommer hendes far derhen i den pæne frakke, og så er det overstået. Hvis det er mig, kommer der ingen. Sådan er det bare. Det er ikke mig, der har bestemt det.\n>\n> Jeg har lagt hendes halstørklæde tilbage, det, jeg lånte. Jeg vaskede det først.\n\n**Hvad vil hun?** Ikke opdages, for ingen ville tage hende i forsvar.\n\n**Hvorfor har hun ret i sine egne øjne?** Det koster Lena mindre. Hun siger endda, hvor længe det vil vare.\n\n**Hvor kan man mærke det?** På halstørklædet. En, der syntes, at alt var i orden, havde ikke vasket det.\n\nPetra siger aldrig, at hun er ond, eller at hun fortryder. Hun gør bare noget med et halstørklæde, og vi forstår mere, end hun ville fortælle os."
  }
 ],
 "example": {
  "title": "Skatteøen",
  "author": "Robert Louis Stevenson",
  "text": "Læs kapitel 10, hvor Jim bliver ven med kokken, og så kapitel 11, hvor han hører ham inde fra æbletønden. Sæt streg under alt det, der fik dig til at kunne lide Silver i det første. Se så, hvilke af de ting der skræmmer dig i det andet. Tit er det de samme, og Stevenson behøver næsten ikke at tilføje noget nyt.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Aftenen før",
  "text": "I morgen gør din skurk det værste, den gør i hele fortællingen. Skriv cirka 150 ord med skurkens egen stemme, i aften.\n\nLad skurken forklare, hvorfor det er rigtigt. Ordet »ond« er forbudt, og det er »undskyld« også. Lad én lille handling vise, at en del af skurken godt ved det.\n\nLæs det så som den, der snart bliver såret. Hvis du har lidt ondt af skurken og stadig vil stoppe den, så virker det.\n\nDu kan beholde siden for dig selv eller lade den blive første side i en ny fortælling på {{productName}}. Nogle fortællinger er bedre fra den side.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Sådan skriver du en skurk, læserne tror på, med eksempler",
  "description": "Sådan skriver du en god skurk: giv den en vilje, en grund og et talent. Se en flad skurk skrevet om, plus skurk eller antagonist og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Bösewichte schreiben, an die man glaubt
select pg_temp.publish_guide_translation('writing-villains', 'de', $json${
 "title": "Bösewichte schreiben, an die man glaubt",
 "summary": "Gib deinem Bösewicht einen Grund, ein Talent und ein gutes Argument, und aus einer Pappfigur wird ein Mensch.",
 "subtitle": "Was einen Bösewicht unheimlich macht, was ihn vom Antagonisten unterscheidet, und eine flache Figur, umgeschrieben, bis du ihr fast recht gibst.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "Für einen guten Bösewicht brauchst du etwas, das er will, einen Grund, der ihm selbst einleuchtet, und das Können, es zu bekommen. Dann stell ihn genau dorthin, wo deine Hauptfigur durchmuss.\n\nWir fürchten uns selten vor jemandem, nur weil man uns sagt, dass er böse ist. Wir fürchten uns, wenn er gut ist in dem, was er tut, wenn er nicht aufhört und wenn wir ihn eine unangenehme Sekunde lang verstehen.\n\nUm diese Sekunde geht es in diesem Ratgeber. Wir sehen uns einen Piraten an, den man einfach mögen muss, bauen einen Bösewicht aus dem Nichts und lassen ihn zu Wort kommen.",
 "steps": [
  {
   "heading": "Was macht einen guten Bösewicht aus? Long John Silver",
   "body": "In [*Die Schatzinsel*](/s/treasure-island-tiquoi) gibt uns Robert Louis Stevenson einen Schiffskoch mit einem Bein und einem Papagei. Jim, der Junge, der erzählt, vergöttert ihn. Silver ist „unermüdlich freundlich und immer froh, mich in der Kombüse zu sehen“. Er nennt Jim „schlau wie ein Fuchs“.\n\nDann klettert Jim in ein Apfelfass, schläft halb ein und hört Silver mit einem jungen Matrosen reden. Silver will das Schiff an sich reißen. Und er sagt dem Matrosen, er sei schlau wie ein Fuchs. Jim merkt, dass es „genau dieselben Schmeicheleien“ sind, „die er bei mir benutzt hatte“.\n\nDas tut mehr weh als ein Messer. Schau, was Stevenson gemacht hat.\n\n- **Wir mochten Silver zuerst.** Der Verrat trifft uns genauso wie Jim.\n- **Er will etwas ganz Normales.** Er ist fünfzig, und nach dieser Reise möchte er leben wie ein feiner Herr.\n- **Er ist gut darin.** Die Freundlichkeit war ein Werkzeug, und bei uns hat es gewirkt.\n- **Er bleibt sympathisch.** Später beschützt er Jim, und wir erfahren nie so ganz, warum.\n\nDein Bösewicht kann völlig anders werden, aber diese vier Dinge darfst du ruhig stehlen."
  },
  {
   "heading": "Bösewicht oder Antagonist: Was ist der Unterschied?",
   "body": "Antagonist, auf Deutsch auch Gegenfigur, ist, wer der Hauptfigur im Weg steht. Die Hauptfigur heißt auch Protagonist. Ein Bösewicht ist ein Antagonist, der bereit ist, echten Schaden anzurichten, um zu bekommen, was er will.\n\n- Eine beste Freundin, die sich um denselben Platz an der Musikschule bewirbt, ist eine Antagonistin. Niemand hat etwas falsch gemacht.\n- Eine Freundin, die den Brief mit dem Termin fürs Vorspielen versteckt, ist auf dem besten Weg zum Bösewicht.\n- Auch ein Sturm, eine Krankheit oder eine Vorschrift kann Antagonist sein, aber mit einem Sturm kann man nicht streiten.\n\nEine Hauptfigur, die Schlechtes tut und der wir trotzdem folgen, heißt Antiheld.\n\nViele wunderbare Geschichten haben gar keinen Bösewicht. Wenn deine von zwei Schwestern handelt, die sich lieben und Verschiedenes wollen, stört ein grausamer Nachbar nur.\n\nFrag also zuerst, was deine Geschichte braucht. Wenn sie jemanden braucht, der sich dafür entscheidet, Schaden anzurichten, lies weiter."
  },
  {
   "heading": "Das Motiv: Fang mit dem an, was er will",
   "body": "Bauen wir einen. Ada, 15, repariert Uhren im Laden ihrer Mutter. Jemand will den Laden weghaben. Wir nennen ihn Voss, und ihm gehört das Haus.\n\n„Er will den Laden zerstören“ hilft uns nicht, denn niemand wacht morgens auf und will ein Uhrengeschäft zerstören. Frag weiter, was er davon hätte.\n\n- Er will den Laden raushaben. Warum?\n- Er will das ganze Haus verkaufen. Warum jetzt?\n- Sein Bruder ist krank, und die Pflege wird jeden Monat teurer. Warum sagt er das nicht?\n- Er schämt sich, weil er sich schon bei allen, die er kennt, Geld geliehen hat.\n\nJetzt ist er ein Mann mit einem Datum im Kalender. Er will etwas, das wir auch wollen könnten, und der Schaden liegt darin, wie er es anstellt. Er könnte Adas Mutter die Wahrheit sagen. Stattdessen lässt er die Heizung kaputtgehen und repariert sie nicht.\n\nWas er will, warum, und welche Grenze er dafür überschreiten würde. Das reicht für den Anfang eines Bösewichts."
  },
  {
   "heading": "Lass ihn erklären, warum er recht hat",
   "body": "Gib deinem Bösewicht eine Seite und lass ihn reden. In die Geschichte muss sie nicht. Hier ist Voss.\n\n> Seit vierzig Jahren bin ich gut zu dieser Familie. Hat man Ihnen das gesagt? Der Großvater hat einen ganzen Winter lang die halbe Miete gezahlt, und ich habe es nie aufgeschrieben. Sie hat einen Beruf. Uhren reparieren kann sie überall. Mein Bruder kann nicht überall krank sein. Er hat ein Bett an einem Fenster, und irgendjemand muss es bezahlen. Ich habe die Heizung nicht kaputtgemacht. Ich habe nur niemanden angerufen.\n\nEr hält sich nicht für einen Bösewicht. Er ist müde, und er führt eine Liste seiner guten Taten.\n\nDas meiste, was er sagt, stimmt sogar. Deshalb können er und Ada richtig gut streiten. Wenn er mit allem falschliegt, muss sie es nur sagen. Wenn er halb recht hat, muss sie nachdenken.\n\nAchte auf den Satz, in dem die Ausrede durchscheint. Hier ist es der letzte."
  },
  {
   "heading": "Von der flachen Figur zum Menschen",
   "body": "So könnte Voss beim ersten Versuch aussehen.\n\n> Voss lachte kalt. „Du hast Zeit bis Freitag, du erbärmliches kleines Ding“, sagte er, und seine schwarzen Augen glänzten vor Bosheit. „Dann gehört der Laden mir!“\n\nDas sagt uns, was wir fühlen sollen, und lässt uns nichts zu entdecken. Außerdem gehört ihm das Haus schon. Jetzt derselbe Besuch noch einmal.\n\n> Voss putzte sich die Schuhe ab, obwohl der Boden schmutziger war als die Straße. Er hatte die Uhr mitgebracht, die Adas Großvater ihm einmal repariert hatte, und bat sie, sie zu stellen.\n>\n> „Kalt hier drin“, sagte er.\n>\n> „Die Heizung ist kaputt“, sagte Ada. „Wir haben Ihnen geschrieben.“\n>\n> „Ach ja?“ Er hielt ihr den Arm hin, damit sie ihm die Uhr wieder umlegen konnte. „Mit kalten Händen sollte man nicht arbeiten. So passieren Fehler.“\n\n**Was hat sich verändert?** Er ist höflich. Er weiß von der Heizung, und er weiß, dass sie es weiß. Was er sagt, kann eine Drohung sein oder ein guter Rat, und Ada kann sich bei niemandem darüber beschweren.\n\nFalls dir der erste Voss fehlt, ist das völlig in Ordnung. Für Bösewichte, die lachen, ist auch Platz. Sorg nur dafür, dass sie mit Absicht komisch sind."
  },
  {
   "heading": "Wie ein Bösewicht unheimlich wird",
   "body": "Angst wächst in der Lücke zwischen dem, was ein Bösewicht tut, und dem, was er tun könnte. Ein paar Wege, diese Lücke größer zu machen.\n\n**Lass ihn etwas gut können.** Voss merkt sich alles. Er weiß, wann die Miete zu spät kam und was der Arzt gesagt hat.\n\n**Lass ihn früh gewinnen.** Wenn deine Heldin ihn dreimal schlägt, machen wir uns keine Sorgen mehr. Lass Voss einmal seinen Willen bekommen, mitten in der Geschichte, und lass es Ada etwas kosten, das sie nicht reparieren kann.\n\n**Zeig, dass andere vorsichtig sind.** Die Frau aus der Bäckerei verstummt, wenn er hereinkommt. Wir haben ihn noch nichts tun sehen, und trotzdem wollen wir schon gehen.\n\n**Lass ihn ruhig bleiben.** Wer schreit, hat die Kontrolle verloren. Ein leiser Bösewicht hat sie noch.\n\n**Halte etwas zurück.** Sag, was er mit den Leuten gemacht hat, die den Laden vorher hatten, oder zeig uns das leere Schaufenster und lass uns rätseln. Probier beides und behalte, was dich nachts nicht loslässt."
  },
  {
   "heading": "Ein Grund ist keine Entschuldigung",
   "body": "In [*Frankenstein*](/s/frankenstein-jlu2oj) trifft das Geschöpf den Mann, der es gemacht und verlassen hat. „Ich war gütig und gut; das Elend hat mich zum Teufel gemacht“, sagt es. Wir haben gesehen, wie die Menschen mit ihm umgegangen sind, und wir glauben ihm. Es hat auch ein Kind getötet. Mary Shelley verlangt nicht, dass wir uns zwischen beidem entscheiden. Sie lässt beides wahr sein.\n\nDiese Balance suchst du, wenn du einem Bösewicht eine Vergangenheit gibst. Sie erklärt, warum ihm gerade dieser Weg offen schien. Jemand anderes mit derselben Vergangenheit ist einen anderen Weg gegangen, und es kann stark sein, diese Person in der Geschichte zu haben.\n\nSei auch vorsichtig mit Abkürzungen. Eine Narbe, eine Krankheit oder ein Akzent ist kein Grund, Schaden anzurichten, und wer so etwas hat, ist es leid, sich beim Lesen immer als Bösewicht zu begegnen. Eine Entscheidung sagt viel mehr.\n\nUnd manchmal entscheidest du vielleicht, gar nichts zu erklären. Im Märchen hat der Wolf Hunger, und das verstehen wir seit Hunderten von Jahren."
  },
  {
   "heading": "Gib dem Bösewicht eine eigene Seite",
   "body": "Hauptfiguren planen wir wochenlang, und den Bösewicht erfinden wir an dem Tag, an dem er zur Tür hereinkommt. Mach es mal umgekehrt und schreib vier Dinge auf.\n\n- Was will er, und bis wann?\n- Woran glaubt er, sodass für ihn alles in Ordnung ist?\n- Was würde er niemals tun?\n- Was haben er und die Hauptfigur gemeinsam?\n\nDie dritte Frage ist ein Geschenk. Voss lügt nie, wenn es um Geld geht. An dem Tag, an dem er es doch tut, wissen wir also, wie schlimm es steht.\n\nIm Story Atlas auf {{productName}}, dem privaten Plan, der zu jeder Geschichte gehört, bekommt der Bösewicht die gleiche Seite wie die Hauptfigur. Füge eine Figur hinzu, wähle als Rolle „Gegenfigur“ und füll „Was die Figur will“ und „Werte und Grundsätze“ aus. Öffne dann Adas Seite und lies die beiden nebeneinander. Wenn sie aus verschiedenen Gründen dasselbe wollen, hast du wahrscheinlich das Herz deiner Geschichte gefunden.\n\nZwei Seiten in einem Notizbuch leisten dasselbe."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "In der Übung unten geht es um den Abend davor. Schreib erst deinen eigenen Text und komm dann zurück. Hier ist einer mit einem neuen Bösewicht, einem Mädchen namens Petra, das morgen in der Schule lügen wird.\n\n> Ich sage nicht, dass Lena das Geld genommen hat. Ich sage, dass ich sie beim Sekretariat gesehen habe. Sie war beim Sekretariat. Da waren wir alle. Die Leute können denken, was sie wollen.\n>\n> Sie kommt schon klar. Alle lieben Lena. Eine Woche lang sind sie sauer, und dann kommt ihr Vater in dem schicken Mantel, und die Sache ist vom Tisch. Wenn ich es bin, kommt keiner. So ist das eben. Ich habe mir das nicht ausgesucht.\n>\n> Ihren Schal habe ich wieder an seinen Platz gelegt, den geliehenen. Ich habe ihn vorher gewaschen.\n\n**Was will sie?** Nicht erwischt werden, weil niemand für sie eintreten würde.\n\n**Warum hat sie in ihren eigenen Augen recht?** Lena kostet es weniger. Petra sagt sogar, wie lange es dauern wird.\n\n**Wo zeigt es sich?** Am Schal. Wer damit im Reinen wäre, hätte ihn nicht gewaschen.\n\nPetra sagt nie, dass sie böse ist oder dass es ihr leidtut. Sie macht nur etwas mit einem Schal, und wir verstehen mehr, als sie uns erzählen wollte."
  }
 ],
 "example": {
  "title": "Die Schatzinsel",
  "author": "Robert Louis Stevenson",
  "text": "Lies Kapitel 10, in dem Jim sich mit dem Koch anfreundet, und dann Kapitel 11, in dem er ihn aus dem Apfelfass heraus belauscht. Unterstreiche im ersten alles, weswegen du Silver magst. Schau dann, was davon dir im zweiten Angst macht. Oft ist es dasselbe, und Stevenson muss kaum etwas Neues hinzufügen.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Der Abend davor",
  "text": "Morgen tut dein Bösewicht das Schlimmste, was er in deiner Geschichte tut. Schreib heute Abend ungefähr 150 Wörter mit seiner Stimme.\n\nLass ihn erklären, warum er recht hat. Er darf sich nicht böse nennen und sich nicht entschuldigen. Zeig mit einer kleinen Handlung, dass ein Teil von ihm es weiß.\n\nLies es dann als die Person, der er gleich wehtun wird. Wenn er dir ein bisschen leidtut und du ihn trotzdem aufhalten willst, funktioniert es.\n\nDu kannst die Seite für dich behalten oder sie zur ersten Seite einer neuen Geschichte auf {{productName}} machen. Manche Geschichten sind von dieser Seite aus besser.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Bösewichte schreiben, an die man glaubt: mit Beispielen",
  "description": "Einen guten Bösewicht schreiben: Er braucht einen Wunsch, einen Grund und ein Talent. Mit umgeschriebenem Beispiel und einer Übung.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Écrire un méchant auquel on croit
select pg_temp.publish_guide_translation('writing-villains', 'fr', $json${
 "title": "Écrire un méchant auquel on croit",
 "summary": "Donne à ton méchant une raison, un talent et un argument, et regarde un méchant tout plat prendre vie.",
 "subtitle": "Ce qui rend un méchant effrayant, la différence avec un antagoniste, et un méchant tout plat réécrit jusqu’à ce qu’on soit presque d’accord avec lui.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "Pour écrire un bon méchant, donne-lui une chose à vouloir, une raison qui se tient à ses propres yeux et le talent pour l’obtenir. Puis place-le exactement là où ton personnage principal doit passer.\n\nOn a rarement peur de quelqu’un parce qu’on nous dit qu’il est mauvais. On a peur quand il est doué dans ce qu’il fait, quand il ne s’arrêtera pas et quand, pendant une seconde désagréable, on le comprend.\n\nC’est de cette seconde que parle ce guide. On va regarder un pirate qu’il est difficile de ne pas aimer, construire un méchant à partir de rien et le laisser s’expliquer.",
 "steps": [
  {
   "heading": "Qu’est-ce qui fait un bon méchant ? Long John Silver",
   "body": "Dans [*L’Île au trésor*](/s/treasure-island-tiquoi), Robert Louis Stevenson nous présente un cuisinier de bord à une seule jambe, avec un perroquet. Jim, le garçon qui raconte, l’adore. Silver est « d’une gentillesse infatigable, et toujours content de me voir dans la cuisine du bord ». Il dit que Jim est « malin comme un singe ».\n\nPuis Jim grimpe dans un tonneau de pommes, s’endort à moitié et entend Silver parler à un jeune marin. Silver compte s’emparer du bateau. Il dit aussi au marin qu’il est malin comme un singe. Jim remarque que ce sont « exactement les mêmes flatteries qu’avec moi ».\n\nÇa fait plus mal qu’un couteau. Regarde ce que Stevenson a fait.\n\n- **On a d’abord aimé Silver.** On est trahis autant que Jim.\n- **Il veut une chose ordinaire.** Il a cinquante ans, et après ce voyage, il compte vivre comme un monsieur.\n- **Il est doué.** La gentillesse était un outil, et ça a marché sur nous.\n- **Il reste attachant.** Plus tard, il protège Jim, et on ne sait jamais tout à fait pourquoi.\n\nTon méchant peut être très différent, mais ces quatre idées valent la peine d’être volées."
  },
  {
   "heading": "Méchant ou antagoniste : quelle différence ?",
   "body": "L’antagoniste, c’est celui ou celle qui barre la route au personnage principal, qu’on appelle aussi protagoniste. Un méchant est un antagoniste prêt à faire vraiment du mal pour obtenir ce qu’il veut.\n\n- Une meilleure amie qui demande la même place à l’école de musique est une antagoniste. Personne n’a rien fait de mal.\n- Une amie qui cache la lettre avec la date de l’audition est en train de devenir la méchante.\n- Une tempête, une maladie ou un règlement peuvent aussi être des antagonistes, mais on ne se dispute pas avec une tempête.\n\nUn personnage principal qui fait de mauvaises choses, et qu’on suit quand même, s’appelle un antihéros.\n\nBeaucoup de merveilleuses histoires n’ont pas de méchant du tout. Si la tienne parle de deux sœurs qui s’aiment et ne veulent pas la même chose, un voisin cruel ne ferait que gêner.\n\nDemande-toi donc d’abord ce qu’il faut à ton histoire. S’il lui faut quelqu’un qui choisit de faire du mal, continue à lire."
  },
  {
   "heading": "La motivation du méchant : commence par ce qu’il veut",
   "body": "Construisons-en un. Ada, 15 ans, répare des montres dans la boutique de sa mère. Quelqu’un veut voir partir la boutique. On va l’appeler Voss, et l’immeuble est à lui.\n\n« Il veut détruire la boutique » ne nous aide pas, parce que personne ne se réveille avec l’envie de détruire une boutique de montres. Continue à demander ce qu’il y gagnerait.\n\n- Il veut que la boutique s’en aille. Pourquoi ?\n- Il veut vendre tout l’immeuble. Pourquoi maintenant ?\n- Son frère est malade, et les soins coûtent plus cher chaque mois. Pourquoi ne le dit-il pas ?\n- Il a honte, parce qu’il a déjà emprunté à tous les gens qu’il connaît.\n\nMaintenant, c’est un homme avec une date dans son agenda. Il veut une chose qu’on pourrait vouloir aussi, et le mal est dans sa façon de s’y prendre. Il pourrait dire la vérité à la mère d’Ada. Au lieu de ça, il laisse le chauffage tomber en panne et ne le répare pas.\n\nCe qu’il veut, pourquoi, et la limite qu’il est prêt à franchir. Ça suffit pour commencer un méchant."
  },
  {
   "heading": "Laisse-le expliquer pourquoi il a raison",
   "body": "Donne une page à ton méchant et laisse-le parler. Rien ne t’oblige à la mettre dans l’histoire. Voici Voss.\n\n> Ça fait quarante ans que je suis gentil avec cette famille. On vous l’a dit, ça ? Le grand-père a payé la moitié du loyer pendant tout un hiver, et je ne l’ai jamais noté. Elle a un métier. Des montres, elle peut en réparer n’importe où. Mon frère, lui, ne peut pas être malade n’importe où. Il a un lit, près d’une fenêtre, et il faut bien que quelqu’un le paie. Je n’ai pas cassé le chauffage. Je n’ai juste appelé personne.\n\nIl ne se prend pas pour un méchant. Il est fatigué, et il tient la liste de ses bonnes actions.\n\nEn plus, presque tout ce qu’il dit est vrai. C’est ce qui rend possible une bonne dispute entre Ada et lui. S’il a tort sur tout, elle n’a qu’à le dire. S’il a à moitié raison, elle doit réfléchir.\n\nCherche la phrase où l’excuse se voit. Ici, c’est la dernière."
  },
  {
   "heading": "Du méchant tout plat au personnage vivant",
   "body": "Voici Voss tel qu’il pourrait sortir du premier coup.\n\n> Voss eut un rire glacial.\n>\n> — Tu as jusqu’à vendredi, pauvre gamine, dit-il, et ses yeux noirs brillaient de méchanceté. Ensuite, cette boutique sera à moi !\n\nÇa nous dit quoi ressentir et ne nous laisse rien à découvrir. Et puis, l’immeuble est déjà à lui. Voici la même visite, une deuxième fois.\n\n> Voss essuya ses chaussures, alors que le sol était plus sale que la rue. Il avait apporté la montre que le grand-père d’Ada lui avait réparée autrefois, et il lui demanda de la mettre à l’heure.\n>\n> — Il fait froid ici, dit-il.\n>\n> — Le chauffage est en panne, dit Ada. On vous a écrit.\n>\n> — Ah oui ?\n>\n> Il tendit le bras pour qu’elle lui remette la montre.\n>\n> — Tu ne devrais pas travailler avec les mains froides. C’est comme ça qu’on fait des erreurs.\n\n**Qu’est-ce qui a changé ?** Il est poli. Il est au courant pour le chauffage, et il sait qu’elle le sait. Ce qu’il dit peut être une menace ou un bon conseil, et Ada ne peut s’en plaindre à personne.\n\nSi le premier Voss te manque, aucun problème. Il y a de la place pour les méchants qui rient. Veille juste à ce qu’ils soient drôles exprès."
  },
  {
   "heading": "Comment rendre un méchant effrayant",
   "body": "La peur grandit dans l’espace entre ce que fait un méchant et ce qu’il pourrait faire. Voici quelques façons d’agrandir cet espace.\n\n**Rends-le doué pour quelque chose.** Voss se souvient de tout. Il sait quand le loyer est arrivé en retard et ce que le médecin a dit.\n\n**Laisse-le gagner tôt.** Si ton héroïne le bat trois fois, on arrête de s’inquiéter. Laisse Voss obtenir ce qu’il veut une fois, au milieu, et que ça coûte à Ada une chose qu’elle ne peut pas réparer.\n\n**Montre que les autres font attention.** La femme de la boulangerie se tait quand il entre. On ne l’a encore rien vu faire, et on a déjà envie de partir.\n\n**Garde-le calme.** Quand quelqu’un crie, c’est qu’il ne se maîtrise plus. Un méchant tranquille se maîtrise encore.\n\n**Garde quelque chose pour toi.** Dis ce qu’il a fait aux gens qui tenaient la boutique avant, ou montre-nous la vitrine vide et laisse-nous imaginer la suite. Essaie les deux, et garde la version qui t’empêche de dormir."
  },
  {
   "heading": "Une raison n’est pas une excuse",
   "body": "Dans [*Frankenstein*](/s/frankenstein-jlu2oj), la créature retrouve l’homme qui l’a faite et abandonnée. « J’étais bienveillant et bon ; le malheur a fait de moi un démon », dit-elle. On a vu comment les gens l’ont traitée, et on la croit. Elle a aussi tué un enfant. Mary Shelley ne nous demande pas de choisir entre les deux. Elle laisse les deux être vrais.\n\nC’est cet équilibre qu’il faut chercher quand tu donnes un passé à ton méchant. Le passé explique pourquoi ce chemin-là lui a paru ouvert. Quelqu’un d’autre, avec le même passé, a pris un autre chemin, et ça peut être très fort d’avoir cette personne dans l’histoire.\n\nFais aussi attention aux raccourcis. Une cicatrice, une maladie ou un accent ne sont pas des raisons de faire du mal, et les lecteurs concernés en ont assez de se retrouver toujours dans le rôle du méchant. Un choix en dit bien plus.\n\nEt parfois, tu peux décider de ne rien expliquer. Dans le conte, le loup a faim, et on le comprend depuis des centaines d’années."
  },
  {
   "heading": "Donne au méchant une page à lui",
   "body": "On prépare les héros pendant des semaines, et on invente le méchant le jour où il passe la porte. Essaie l’inverse, et note quatre choses.\n\n- Que veut-il, et pour quand ?\n- Que croit-il, pour que tout ça lui paraisse normal ?\n- Que ne fera-t-il jamais ?\n- Qu’a-t-il en commun avec le personnage principal ?\n\nLa troisième est un cadeau. Voss ne ment jamais sur l’argent. Alors, le jour où il le fait, on sait à quel point ça va mal.\n\nDans le Story Atlas sur {{productName}}, le plan privé qui accompagne chaque histoire, le méchant a la même page que le héros. Ajoute un personnage, choisis « Antagoniste » comme rôle et remplis « Ce que veut le personnage » et « Valeurs et principes ». Ouvre ensuite la page d’Ada et lis les deux côte à côte. S’ils veulent la même chose pour des raisons différentes, tu as sans doute trouvé le cœur de ton histoire.\n\nDeux pages dans un carnet font aussi bien l’affaire."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous parle de la veille au soir. Écris d’abord le tien, puis reviens. En voici un avec un nouveau personnage, une fille qui s’appelle Petra et qui va mentir à l’école.\n\n> Je ne vais pas dire que Lena a pris l’argent. Je vais dire que je l’ai vue près du bureau. Elle était près du bureau. On y était tous. Les gens penseront ce qu’ils voudront.\n>\n> Elle s’en sortira. Tout le monde adore Lena. Ils seront fâchés une semaine, et puis son père viendra, avec son beau manteau, et ce sera fini. Si c’est moi, personne ne viendra. C’est comme ça. Ce n’est pas moi qui l’ai décidé.\n>\n> J’ai remis son écharpe à sa place, celle que j’avais empruntée. Je l’ai lavée avant.\n\n**Que veut-elle ?** Ne pas se faire prendre, parce que personne ne la défendrait.\n\n**Pourquoi a-t-elle raison, à ses propres yeux ?** Lena a moins à y perdre. Elle dit même combien de temps ça va durer.\n\n**Où est-ce que ça se voit ?** À l’écharpe. Quelqu’un qui aurait la conscience tranquille ne l’aurait pas lavée.\n\nPetra ne dit jamais qu’elle est mauvaise ni qu’elle regrette. Elle fait seulement quelque chose avec une écharpe, et on comprend plus que ce qu’elle voulait nous dire."
  }
 ],
 "example": {
  "title": "L’Île au trésor",
  "author": "Robert Louis Stevenson",
  "text": "Lis le chapitre 10, où Jim devient ami avec le cuisinier, puis le chapitre 11, où il l’entend depuis l’intérieur du tonneau de pommes. Souligne tout ce qui t’a fait aimer Silver dans le premier. Regarde ensuite lesquelles de ces choses te font peur dans le deuxième. Ce sont souvent les mêmes, et Stevenson n’a presque rien de nouveau à ajouter.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "La veille au soir",
  "text": "Demain, ton méchant va faire la pire chose qu’il fait dans ton histoire. Écris environ 150 mots avec sa voix, ce soir.\n\nLaisse-le expliquer pourquoi il a raison. Il n’a pas le droit de se dire mauvais, ni de demander pardon. Qu’un petit geste montre qu’une part de lui le sait.\n\nRelis ensuite le texte comme si tu étais la personne à qui il va faire du mal. Si le méchant te fait un peu de peine et que tu veux quand même l’arrêter, ça marche.\n\nTu peux garder cette page pour toi ou en faire la première page d’une nouvelle histoire sur {{productName}}. Certaines histoires sont meilleures vues de ce côté-là.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Écrire un méchant auquel on croit, avec des exemples",
  "description": "Écrire un bon méchant : une envie, une raison, un talent. Un méchant tout plat réécrit, la différence avec un antagoniste et un exercice.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo escribir un villano creíble
select pg_temp.publish_guide_translation('writing-villains', 'es', $json${
 "title": "Cómo escribir un villano creíble",
 "summary": "Dale a tu villano un motivo, un talento y algo de razón, y mira cómo un villano plano se convierte en persona.",
 "subtitle": "Qué hace que un villano dé miedo, en qué se diferencia de un antagonista, y un villano plano reescrito hasta que casi le das la razón.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "Para escribir un buen villano, dale algo que quiera, un motivo que a él le parezca sensato y el talento para conseguirlo. Luego ponlo justo donde tu protagonista necesita pasar.\n\nRara vez nos da miedo alguien porque nos digan que es malvado. Nos da miedo cuando hace bien lo que hace, cuando no va a detenerse y cuando, durante un segundo incómodo, lo entendemos.\n\nDe ese segundo trata esta guía. Vamos a mirar a un pirata que cuesta que no te caiga bien, a construir un villano desde cero y a dejar que se explique.",
 "steps": [
  {
   "heading": "¿Qué hace que un villano funcione? Long John Silver",
   "body": "En [*La isla del tesoro*](/s/treasure-island-tiquoi), Robert Louis Stevenson nos da un cocinero de barco con una sola pierna y un loro. Jim, el chico que cuenta la historia, lo adora. Silver es “de una amabilidad incansable, y siempre se alegraba de verme en la cocina”. Le dice a Jim que es “listo como un zorro”.\n\nLuego Jim se mete en un barril de manzanas, se queda medio dormido y oye a Silver hablar con un marinero joven. Silver planea quedarse con el barco. También le está diciendo al marinero que es listo como un zorro. Jim se da cuenta de que son “exactamente los mismos halagos que había usado conmigo”.\n\nEso duele más que un cuchillo. Mira lo que ha hecho Stevenson.\n\n- **Primero nos cayó bien.** La traición es tan nuestra como de Jim.\n- **Quiere algo corriente.** Tiene cincuenta años, y después de este viaje piensa vivir como un señor.\n- **Se le da bien.** La amabilidad era una herramienta, y con nosotros funcionó.\n- **Nos sigue cayendo bien.** Más tarde protege a Jim, y nunca sabemos del todo por qué.\n\nTu villano puede ser muy distinto, pero vale la pena robar estas cuatro ideas."
  },
  {
   "heading": "Villano o antagonista: ¿cuál es la diferencia?",
   "body": "Un antagonista es quien se interpone en el camino del personaje principal, que también se llama protagonista. Un villano es un antagonista dispuesto a hacer daño de verdad para conseguir lo que quiere.\n\n- Una mejor amiga que pide la mismo lugar en la escuela de música es una antagonista. Nadie ha hecho nada malo.\n- Una amiga que esconde la carta con la fecha de la prueba va camino de ser la villana.\n- Una tormenta, una enfermedad o una norma también pueden ser antagonistas, pero no se puede discutir con una tormenta.\n\nUn personaje principal que hace cosas malas, y al que seguimos de todos modos, se llama antihéroe.\n\nMuchas historias maravillosas no tienen ningún villano. Si la tuya trata de dos hermanas que se quieren y desean cosas distintas, un vecino cruel solo estorbará.\n\nAsí que pregúntate primero qué necesita tu historia. Si necesita a alguien que elige hacer daño, sigue leyendo."
  },
  {
   "heading": "La motivación del villano: empieza por lo que quiere",
   "body": "Vamos a construir uno. Ada, de 15 años, arregla relojes en la tienda de su madre. Alguien quiere que la tienda desaparezca. Lo llamaremos Voss, y es el dueño del edificio.\n\n“Quiere destruir la tienda” no nos ayuda, porque nadie se despierta con ganas de destruir una relojería. Sigue preguntando qué ganaría con eso.\n\n- Quiere que la tienda se vaya. ¿Por qué?\n- Quiere vender el edificio entero. ¿Por qué ahora?\n- Su hermano está enfermo, y los cuidados cuestan más cada mes. ¿Por qué no lo dice?\n- Le da vergüenza, porque ya les ha pedido dinero prestado a todos sus conocidos.\n\nAhora es un hombre con una fecha en el calendario. Quiere algo que podríamos querer nosotros, y el daño está en la manera de conseguirlo. Podría contarle la verdad a la madre de Ada. En vez de eso, deja que la calefacción se estropee y no la arregla.\n\nQué quiere, por qué, y qué límite está dispuesto a cruzar. Con eso basta para empezar un villano."
  },
  {
   "heading": "Deja que explique por qué tiene razón",
   "body": "Dale una página a tu villano y deja que hable. No hace falta que la uses en la historia. Aquí está Voss.\n\n> Cuarenta años llevo siendo bueno con esa familia. ¿Se lo han contado? El abuelo pagó medio alquiler durante un invierno entero, y nunca lo apunté. Ella tiene un oficio. Puede arreglar relojes en cualquier parte. Mi hermano no puede estar enfermo en cualquier parte. Tiene una cama, junto a una ventana, y alguien tiene que pagarla. Yo no he roto la calefacción. Es solo que no he llamado a nadie.\n\nNo cree que sea un villano. Está cansado, y lleva la cuenta de sus buenas obras.\n\nAdemás, casi todo lo que dice es verdad. Por eso Ada y él pueden tener una buena discusión. Si se equivoca en todo, a ella le basta con decirlo. Si tiene parte de razón, ella tiene que pensar.\n\nBusca la frase en la que se nota la excusa. Aquí es la última."
  },
  {
   "heading": "De villano plano a persona",
   "body": "Así podría salir Voss en el primer intento.\n\n> Voss soltó una risa helada.\n>\n> —Tienes hasta el viernes, niña patética —dijo, y sus ojos negros brillaban de maldad—. ¡Entonces esta tienda será mía!\n\nNos dice qué debemos sentir y no nos deja nada por descubrir. Y el edificio ya es suyo. Ahora, la misma visita otra vez.\n\n> Voss se limpió los zapatos, aunque el suelo estaba más sucio que la calle. Había traído el reloj que el abuelo de Ada le arregló una vez, y le pidió que se lo pusiera en hora.\n>\n> —Hace frío aquí —dijo.\n>\n> —La calefacción está rota —dijo Ada—. Le hemos escrito.\n>\n> —¿Ah, sí? —Extendió el brazo para que ella volviera a ponerle el reloj—. No deberías trabajar con las manos frías. Así es como se cometen errores.\n\n**¿Qué ha cambiado?** Es educado. Sabe lo de la calefacción, y sabe que ella lo sabe. Lo que dice puede ser una amenaza o un buen consejo, y Ada no puede quejarse a nadie.\n\nSi extrañas al primer Voss, no pasa nada. Hay sitio para villanos que se ríen. Solo procura que hagan gracia a propósito."
  },
  {
   "heading": "Cómo hacer que un villano dé miedo",
   "body": "El miedo crece en el espacio entre lo que un villano hace y lo que podría hacer. Aquí tienes algunas maneras de agrandar ese espacio.\n\n**Que se le dé bien algo.** Voss se acuerda de todo. Sabe cuándo se pagó tarde el alquiler y qué dijo el médico.\n\n**Que gane pronto.** Si tu heroína lo vence tres veces, dejamos de preocuparnos. Deja que Voss se salga con la suya una vez, hacia la parte central, y que a Ada le cueste algo que no pueda arreglar.\n\n**Muestra que los demás van con cuidado.** La mujer de la panadería se calla cuando él entra. Todavía no lo hemos visto hacer nada, y ya queremos irnos.\n\n**Que no pierda la calma.** Los gritos nos dicen que alguien ha perdido el control. Un villano tranquilo todavía lo tiene.\n\n**Guárdate algo.** Cuenta qué les hizo a los que tenían la tienda antes, o deja que veamos la vitrina vacía y nos lo preguntemos. Prueba las dos cosas y quédate con la que no te deje dormir."
  },
  {
   "heading": "Un motivo no es una excusa",
   "body": "En [*Frankenstein*](/s/frankenstein-jlu2oj), la criatura se encuentra con el hombre que la hizo y la abandonó. “Yo era bondadoso; la desdicha me convirtió en un demonio”, dice. Hemos visto cómo la trata la gente, y la creemos. También ha matado a un niño. Mary Shelley no nos pide que elijamos entre las dos cosas. Deja que las dos sean verdad.\n\nEse es el equilibrio que conviene buscar cuando le das un pasado a un villano. El pasado explica por qué ese camino le pareció abierto. Otra persona con el mismo pasado tomó otro camino, y tenerla en la historia puede dar mucha fuerza.\n\nTambién conviene tener cuidado con los atajos. Una cicatriz, una enfermedad o un acento no son un motivo para hacer daño, y a los lectores que los tienen les cansa encontrarse siempre en el papel del malo. Una decisión dice mucho más.\n\nY a veces puedes decidir no explicar nada. En el cuento, el lobo tiene hambre, y llevamos cientos de años entendiéndolo."
  },
  {
   "heading": "Dale al villano una página propia",
   "body": "Planeamos a los héroes durante semanas y luego inventamos al villano el día en que entra por la puerta. Prueba al revés, y anota cuatro cosas.\n\n- ¿Qué quiere, y para cuándo?\n- ¿Qué cree, para que todo le parezca bien?\n- ¿Qué no hará nunca?\n- ¿Qué tiene en común con el personaje principal?\n\nLa tercera es un regalo. Voss nunca miente sobre el dinero. Así que el día en que lo hace, sabemos lo mal que están las cosas.\n\nEn el Story Atlas de {{productName}}, el plan privado que acompaña a cada historia, el villano tiene la misma página que el héroe. Agrega un personaje, elige “Antagonista” como papel y rellena “Qué quiere” y “Valores y principios”. Luego abre la página de Ada y lee las dos juntas. Si quieren lo mismo por motivos distintos, seguramente has encontrado el corazón de tu historia.\n\nDos páginas en un cuaderno sirven igual de bien."
  },
  {
   "heading": "Una respuesta posible al ejercicio",
   "body": "El ejercicio de abajo trata de la noche anterior. Escribe primero la tuya y luego vuelve. Aquí hay una con una villana nueva, una chica llamada Petra que está a punto de mentir en la escuela.\n\n> No voy a decir que Lena se llevó el dinero. Voy a decir que la vi cerca de la secretaría. Estaba cerca de la secretaría. Estábamos todos. Que la gente piense lo que quiera.\n>\n> No le va a pasar nada. A Lena la adora todo el mundo. Estarán molestos una semana, y luego vendrá su padre, con el abrigo bueno, y se acabó. Si soy yo, no viene nadie. Las cosas son así. No lo he decidido yo.\n>\n> Le he devuelto la bufanda, la que me prestó. La lavé antes.\n\n**¿Qué quiere?** Que no la descubran, porque nadie daría la cara por ella.\n\n**¿Por qué tiene razón, a sus propios ojos?** A Lena le cuesta menos. Hasta dice cuánto va a durar.\n\n**¿Dónde se nota?** En la bufanda. Alguien con la conciencia tranquila no la habría lavado.\n\nPetra nunca dice que sea mala ni que lo sienta. Solo hace algo con una bufanda, y entendemos más de lo que ella quería contarnos."
  }
 ],
 "example": {
  "title": "La isla del tesoro",
  "author": "Robert Louis Stevenson",
  "text": "Lee el capítulo 10, donde Jim se hace amigo del cocinero, y luego el capítulo 11, donde lo oye desde dentro del barril de manzanas. Marca en el primero todo lo que hizo que Silver te cayera bien. Mira luego cuáles de esas cosas te dan miedo en el segundo. Muchas veces son las mismas, y Stevenson apenas tiene que añadir nada nuevo.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "La noche anterior",
  "text": "Mañana tu villano va a hacer lo peor que hace en toda la historia. Escribe unas 150 palabras con su voz, esta noche.\n\nDeja que explique por qué tiene razón. No puede llamarse malvado, y no puede pedir perdón. Que un gesto pequeño muestre que una parte de él lo sabe.\n\nLuego léelo como la persona a la que está a punto de hacer daño. Si el villano te da un poco de pena y aun así quieres impedírselo, funciona.\n\nPuedes guardarte la página o usarla como primera página de una historia nueva en {{productName}}. Algunas historias son mejores vistas desde ese lado.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cómo escribir un villano creíble, con ejemplos",
  "description": "Cómo escribir un buen villano: un deseo, un motivo y un talento. Un villano plano reescrito, villano o antagonista, y un ejercicio.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come scrivere un cattivo credibile
select pg_temp.publish_guide_translation('writing-villains', 'it', $json${
 "title": "Come scrivere un cattivo credibile",
 "summary": "Dai al tuo cattivo un motivo, un talento e un po’ di ragione, e guarda un cattivo senza spessore diventare una persona.",
 "subtitle": "Che cosa rende un cattivo spaventoso, in che cosa è diverso da un antagonista, e un cattivo senza spessore riscritto finché quasi gli dai ragione.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "Per scrivere un buon cattivo, dagli un desiderio, un motivo che ai suoi occhi ha senso e il talento per ottenerlo. Poi mettilo proprio dove deve passare il tuo personaggio principale.\n\nÈ raro che qualcuno ci faccia paura perché ci dicono che è malvagio. Ci fa paura quando è bravo in quello che fa, quando non si fermerà e quando, per un secondo scomodo, lo capiamo.\n\nQuesta guida parla di quel secondo. Guarderemo un pirata che è difficile non trovare simpatico, costruiremo un cattivo da zero e lo lasceremo spiegarsi.",
 "steps": [
  {
   "heading": "Che cosa rende riuscito un cattivo? Long John Silver",
   "body": "Nell’[*Isola del tesoro*](/s/treasure-island-tiquoi) Robert Louis Stevenson ci dà un cuoco di bordo con una gamba sola e un pappagallo. Jim, il ragazzo che racconta, lo adora. Silver è “di una gentilezza instancabile, e sempre contento di vedermi in cambusa”. Dice che Jim è “sveglio come un grillo”.\n\nPoi Jim si infila in un barile di mele, quasi si addormenta e sente Silver che parla con un giovane marinaio. Silver ha intenzione di prendersi la nave. Sta anche dicendo al marinaio che è sveglio come un grillo. Jim si accorge che sono “esattamente le stesse lusinghe che aveva usato con me”.\n\nFa più male di un coltello. Guarda che cosa ha fatto Stevenson.\n\n- **Prima ci è piaciuto.** Il tradimento colpisce noi quanto Jim.\n- **Vuole una cosa normale.** Ha cinquant’anni, e dopo questo viaggio conta di vivere da signore.\n- **È bravo.** La gentilezza era uno strumento, e con noi ha funzionato.\n- **Resta simpatico.** Più avanti protegge Jim, e non sappiamo mai del tutto perché.\n\nIl tuo cattivo può essere molto diverso, ma queste quattro idee vale la pena di rubarle."
  },
  {
   "heading": "Cattivo o antagonista: qual è la differenza?",
   "body": "L’antagonista è chi si mette sulla strada del personaggio principale, che si chiama anche protagonista. Un cattivo è un antagonista pronto a fare davvero del male per ottenere quello che vuole.\n\n- Una migliore amica che chiede lo stesso posto alla scuola di musica è un’antagonista. Nessuno ha fatto niente di sbagliato.\n- Un’amica che nasconde la lettera con la data dell’audizione sta per diventare la cattiva.\n- Anche una tempesta, una malattia o una regola possono essere antagoniste, ma con una tempesta non si può litigare.\n\nUn personaggio principale che fa cose brutte, e che seguiamo lo stesso, si chiama antieroe.\n\nMolte storie bellissime non hanno nessun cattivo. Se la tua parla di due sorelle che si vogliono bene e desiderano cose diverse, un vicino crudele sarà solo d’intralcio.\n\nQuindi chiediti prima che cosa serve alla tua storia. Se le serve qualcuno che sceglie di fare del male, continua a leggere."
  },
  {
   "heading": "La motivazione del cattivo: comincia da quello che vuole",
   "body": "Costruiamone uno. Ada, 15 anni, ripara orologi nel negozio di sua madre. Qualcuno vuole che il negozio sparisca. Lo chiameremo Voss, ed è il padrone dell’edificio.\n\n“Vuole distruggere il negozio” non ci aiuta, perché nessuno si sveglia con la voglia di distruggere un negozio di orologi. Continua a chiedere che cosa ci guadagnerebbe.\n\n- Vuole che il negozio se ne vada. Perché?\n- Vuole vendere tutto l’edificio. Perché proprio adesso?\n- Suo fratello è malato, e le cure costano di più ogni mese. Perché non lo dice?\n- Si vergogna, perché ha già chiesto soldi in prestito a tutti quelli che conosce.\n\nAdesso è un uomo con una data sul calendario. Vuole qualcosa che potremmo volere anche noi, e il male sta nel modo in cui se lo prende. Potrebbe dire la verità alla madre di Ada. Invece lascia che il riscaldamento si rompa e non lo ripara.\n\nChe cosa vuole, perché, e quale limite è disposto a superare. Basta questo per cominciare un cattivo."
  },
  {
   "heading": "Lascia che spieghi perché ha ragione",
   "body": "Dai una pagina al tuo cattivo e lascialo parlare. Non devi per forza usarla nella storia. Ecco Voss.\n\n> Sono quarant’anni che sono buono con quella famiglia. Gliel’hanno detto? Il nonno ha pagato metà affitto per un inverno intero, e io non l’ho mai segnato. Lei ha un mestiere. Gli orologi li può riparare ovunque. Mio fratello non può essere malato ovunque. Ha un letto, vicino a una finestra, e qualcuno lo deve pagare. Non l’ho rotto io, il riscaldamento. È solo che non ho chiamato nessuno.\n\nNon pensa di essere un cattivo. È stanco, e tiene l’elenco delle sue buone azioni.\n\nQuasi tutto quello che dice, poi, è vero. È per questo che lui e Ada possono avere una bella discussione. Se ha torto su tutto, a lei basta dirlo. Se ha ragione a metà, lei deve pensarci.\n\nCerca la frase in cui si vede la scusa. Qui è l’ultima."
  },
  {
   "heading": "Da cattivo senza spessore a persona",
   "body": "Ecco Voss come potrebbe uscire al primo tentativo.\n\n> Voss fece una risata gelida. “Hai tempo fino a venerdì, patetica ragazzina”, disse, e i suoi occhi neri brillavano di malvagità. “Poi questo negozio sarà mio!”\n\nCi dice che cosa provare e non ci lascia niente da scoprire. E l’edificio è già suo. Adesso la stessa visita un’altra volta.\n\n> Voss si pulì le scarpe, anche se il pavimento era più sporco della strada. Aveva portato l’orologio che il nonno di Ada gli aveva riparato una volta, e le chiese di rimetterlo all’ora giusta.\n>\n> “Fa freddo qui dentro”, disse.\n>\n> “Il riscaldamento è rotto”, disse Ada. “Le abbiamo scritto”.\n>\n> “Ah, sì?” Tese il braccio perché lei gli riallacciasse l’orologio. “Non dovresti lavorare con le mani fredde. È così che si fanno gli errori”.\n\n**Che cosa è cambiato?** È educato. Sa del riscaldamento, e sa che lei lo sa. Quello che dice può essere una minaccia o un buon consiglio, e Ada non può lamentarsene con nessuno.\n\nSe ti manca il primo Voss, va benissimo. C’è posto anche per i cattivi che ridono. Fai solo in modo che siano buffi apposta."
  },
  {
   "heading": "Come rendere spaventoso un cattivo",
   "body": "La paura cresce nello spazio tra quello che un cattivo fa e quello che potrebbe fare. Ecco qualche modo per allargare quello spazio.\n\n**Fallo bravo in qualcosa.** Voss si ricorda di tutto. Sa quando l’affitto è arrivato in ritardo e che cosa ha detto il medico.\n\n**Fallo vincere presto.** Se la tua eroina lo batte tre volte, smettiamo di preoccuparci. Fai in modo che Voss l’abbia vinta una volta, a metà storia, e che ad Ada costi qualcosa che non può riparare.\n\n**Mostra che gli altri stanno attenti.** La donna della panetteria smette di parlare quando lui entra. Non gli abbiamo ancora visto fare niente, e vogliamo già andarcene.\n\n**Tienilo calmo.** Chi urla ha perso il controllo. Un cattivo tranquillo ce l’ha ancora.\n\n**Tieni qualcosa per te.** Racconta che cosa ha fatto a chi aveva il negozio prima, oppure facci vedere la vetrina vuota e lasciaci con il dubbio. Prova tutte e due le cose, e tieni quella che non ti fa dormire."
  },
  {
   "heading": "Un motivo non è una scusa",
   "body": "In [*Frankenstein*](/s/frankenstein-jlu2oj) la creatura incontra l’uomo che l’ha fatta e abbandonata. “Ero benevolo e buono; l’infelicità ha fatto di me un demonio”, dice. Abbiamo visto come l’ha trattata la gente, e le crediamo. Ha anche ucciso un bambino. Mary Shelley non ci chiede di scegliere tra le due cose. Lascia che siano vere entrambe.\n\nÈ questo l’equilibrio da cercare quando dai un passato a un cattivo. Il passato spiega perché proprio quella strada gli è sembrata aperta. Qualcun altro, con lo stesso passato, ha preso un’altra strada, e averlo nella storia può essere molto forte.\n\nConviene anche stare attenti alle scorciatoie. Una cicatrice, una malattia o un accento non sono un motivo per fare del male, e i lettori che ne hanno uno sono stanchi di ritrovarsi sempre nella parte del cattivo. Una scelta dice molto di più.\n\nE a volte puoi decidere di non spiegare niente. Nella fiaba il lupo ha fame, e lo capiamo da centinaia di anni."
  },
  {
   "heading": "Dai al cattivo una pagina tutta sua",
   "body": "Prepariamo gli eroi per settimane e poi inventiamo il cattivo il giorno in cui entra dalla porta. Prova al contrario, e scrivi quattro cose.\n\n- Che cosa vuole, ed entro quando?\n- Che cosa crede, perché tutto gli sembri giusto?\n- Che cosa non farà mai?\n- Che cosa ha in comune con il personaggio principale?\n\nLa terza è un regalo. Voss non mente mai sui soldi. Così, il giorno in cui lo fa, sappiamo quanto si è messa male.\n\nNello Story Atlas di {{productName}}, il piano privato che accompagna ogni storia, il cattivo ha la stessa pagina dell’eroe. Aggiungi un personaggio, scegli “Antagonista” come ruolo e compila “Che cosa vuole” e “Valori e regole”. Poi apri la pagina di Ada e leggi le due una accanto all’altra. Se vogliono la stessa cosa per motivi diversi, probabilmente hai trovato il cuore della tua storia.\n\nDue pagine di un quaderno vanno bene lo stesso."
  },
  {
   "heading": "Una risposta possibile all’esercizio",
   "body": "L’esercizio qui sotto parla della sera prima. Scrivi prima la tua, e poi torna qui. Eccone una con una cattiva nuova, una ragazza che si chiama Petra e che sta per dire una bugia a scuola.\n\n> Non dirò che Lena ha preso i soldi. Dirò che l’ho vista vicino alla segreteria. Era vicino alla segreteria. C’eravamo tutti. La gente può pensare quello che vuole.\n>\n> Se la caverà. Lena la adorano tutti. Saranno arrabbiati per una settimana, poi verrà suo padre, con il cappotto bello, e sarà tutto finito. Se tocca a me, non viene nessuno. È così e basta. Non l’ho deciso io.\n>\n> Le ho rimesso a posto la sciarpa, quella che mi aveva prestato. Prima l’ho lavata.\n\n**Che cosa vuole?** Non farsi scoprire, perché nessuno prenderebbe le sue difese.\n\n**Perché ha ragione, ai suoi occhi?** A Lena costa meno. Dice perfino quanto durerà.\n\n**Dove si vede?** Nella sciarpa. Chi ha la coscienza a posto non l’avrebbe lavata.\n\nPetra non dice mai di essere cattiva, né che le dispiace. Fa solo qualcosa con una sciarpa, e noi capiamo più di quanto volesse dirci."
  }
 ],
 "example": {
  "title": "L’isola del tesoro",
  "author": "Robert Louis Stevenson",
  "text": "Leggi il capitolo 10, dove Jim fa amicizia con il cuoco, e poi il capitolo 11, dove lo sente da dentro il barile di mele. Sottolinea nel primo tutto quello che ti ha reso simpatico Silver. Poi guarda quali di quelle cose ti fanno paura nel secondo. Spesso sono le stesse, e Stevenson non deve aggiungere quasi niente di nuovo.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "La sera prima",
  "text": "Domani il tuo cattivo farà la cosa peggiore che fa in tutta la storia. Scrivi circa 150 parole con la sua voce, stasera.\n\nLascia che spieghi perché ha ragione. Non può dirsi malvagio, e non può chiedere scusa. Un piccolo gesto deve mostrare che una parte di lui lo sa.\n\nPoi leggilo come la persona a cui sta per fare del male. Se il cattivo ti fa un po’ pena e vuoi fermarlo lo stesso, funziona.\n\nPuoi tenere la pagina per te o farne la prima pagina di una nuova storia su {{productName}}. Certe storie sono migliori viste da quella parte.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Come scrivere un cattivo credibile, con esempi",
  "description": "Come scrivere un buon cattivo: un desiderio, un motivo e un talento. Un cattivo senza spessore riscritto, cattivo o antagonista, e un esercizio.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como escrever um vilão convincente
select pg_temp.publish_guide_translation('writing-villains', 'pt', $json${
 "title": "Como escrever um vilão convincente",
 "summary": "Dê ao seu vilão um motivo, um talento e um pouco de razão, e veja um vilão raso virar gente.",
 "subtitle": "O que faz um vilão dar medo, qual é a diferença entre vilão e antagonista, e um vilão raso reescrito até você quase concordar com ele.",
 "area": "characters",
 "level": "going_further",
 "order": 3,
 "minutes": 14,
 "intro": "Para escrever um bom vilão, dê a ele algo para querer, um motivo que faça sentido para ele e o talento para conseguir. Depois, ponha-o exatamente por onde o seu personagem principal precisa passar.\n\nÉ raro termos medo de alguém só porque nos dizem que é mau. Temos medo quando ele é bom no que faz, quando não vai parar e quando, por um segundo incômodo, entendemos o lado dele.\n\nÉ desse segundo que este guia trata. Vamos olhar para um pirata de quem é difícil não gostar, montar um vilão do zero e deixar que ele se explique.",
 "steps": [
  {
   "heading": "O que faz um bom vilão? Long John Silver",
   "body": "Em [*A ilha do tesouro*](/s/treasure-island-tiquoi), Robert Louis Stevenson nos dá um cozinheiro de navio com uma perna só e um papagaio. Jim, o garoto que conta a história, adora o homem. Silver é “de uma gentileza incansável, e sempre contente de me ver na cozinha do navio”. Ele diz que Jim é “esperto como uma raposa”.\n\nDepois Jim entra num barril de maçãs, fica meio adormecido e ouve Silver conversando com um jovem marinheiro. Silver está planejando tomar o navio. Está também dizendo ao marinheiro que ele é esperto como uma raposa. Jim percebe que são “exatamente os mesmos elogios que ele tinha usado comigo”.\n\nIsso dói mais do que uma faca. Veja o que Stevenson fez.\n\n- **Primeiro gostamos dele.** A traição é tão nossa quanto de Jim.\n- **Ele quer uma coisa comum.** Tem cinquenta anos, e depois desta viagem pretende viver como um senhor.\n- **Ele é bom nisso.** A gentileza era uma ferramenta, e conosco funcionou.\n- **Ele continua simpático.** Mais tarde protege Jim, e nunca sabemos direito por quê.\n\nO seu vilão pode ser bem diferente, mas essas quatro ideias vale a pena roubar."
  },
  {
   "heading": "Vilão ou antagonista: qual é a diferença?",
   "body": "Antagonista é quem fica no caminho do personagem principal, que também se chama protagonista. Um vilão é um antagonista disposto a causar mal de verdade para conseguir o que quer.\n\n- Uma melhor amiga que se candidata à mesma vaga na escola de música é uma antagonista. Ninguém fez nada de errado.\n- Uma amiga que esconde a carta com a data da audição está a caminho de virar vilã.\n- Uma tempestade, uma doença ou uma regra também podem ser antagonistas, mas não dá para discutir com uma tempestade.\n\nUm personagem principal que faz coisas ruins, e que seguimos mesmo assim, se chama anti-herói.\n\nMuitas histórias maravilhosas não têm vilão nenhum. Se a sua fala de duas irmãs que se amam e querem coisas diferentes, um vizinho cruel só vai atrapalhar.\n\nEntão pergunte primeiro do que a sua história precisa. Se ela precisa de alguém que escolhe fazer mal, continue lendo."
  },
  {
   "heading": "A motivação do vilão: comece pelo que ele quer",
   "body": "Vamos montar um. Ada, de 15 anos, conserta relógios na loja da mãe. Alguém quer que a loja suma dali. Vamos chamá-lo de Voss, e ele é o dono do prédio.\n\n“Ele quer destruir a loja” não nos ajuda, porque ninguém acorda com vontade de destruir uma relojoaria. Continue perguntando o que ele ganharia com isso.\n\n- Ele quer a loja fora dali. Por quê?\n- Ele quer vender o prédio inteiro. Por que agora?\n- O irmão dele está doente, e os cuidados custam mais a cada mês. Por que ele não diz isso?\n- Ele tem vergonha, porque já pediu dinheiro emprestado a todo mundo que conhece.\n\nAgora ele é um homem com uma data no calendário. Quer uma coisa que nós também poderíamos querer, e o mal está no jeito como vai atrás dela. Ele poderia contar a verdade à mãe de Ada. Em vez disso, deixa o aquecimento quebrar e não conserta.\n\nO que ele quer, por quê, e qual limite está disposto a ultrapassar. Isso basta para começar um vilão."
  },
  {
   "heading": "Deixe que ele explique por que tem razão",
   "body": "Dê uma página ao seu vilão e deixe que ele fale. Você não precisa usá-la na história. Aqui está Voss.\n\n> Faz quarenta anos que sou bom para aquela família. Contaram isso? O avô pagou meio aluguel um inverno inteiro, e eu nunca anotei. Ela tem uma profissão. Relógio ela conserta em qualquer lugar. Meu irmão não pode estar doente em qualquer lugar. Ele tem uma cama, perto de uma janela, e alguém tem de pagar por ela. Eu não quebrei o aquecimento. Eu só não chamei ninguém.\n\nEle não se acha um vilão. Está cansado, e mantém uma lista das próprias boas ações.\n\nAlém disso, quase tudo o que ele diz é verdade. É por isso que ele e Ada podem ter uma boa discussão. Se ele estiver errado em tudo, basta ela dizer. Se tiver metade da razão, ela precisa pensar.\n\nProcure a frase em que a desculpa aparece. Aqui é a última."
  },
  {
   "heading": "De vilão raso a pessoa",
   "body": "Aqui está Voss como poderia sair na primeira tentativa.\n\n> Voss deu uma risada gelada.\n>\n> — Você tem até sexta-feira, garotinha patética — disse ele, com os olhos negros brilhando de maldade. — Aí esta loja vai ser minha!\n\nIsso nos diz o que sentir e não deixa nada para descobrirmos. E o prédio já é dele. Agora, a mesma visita outra vez.\n\n> Voss limpou os sapatos, embora o chão estivesse mais sujo do que a rua. Tinha trazido o relógio que o avô de Ada um dia consertou para ele, e pediu que ela o acertasse.\n>\n> — Está frio aqui — disse ele.\n>\n> — O aquecimento está quebrado — disse Ada. — Nós escrevemos para o senhor.\n>\n> — Escreveram? — Ele estendeu o braço para que ela pusesse o relógio de volta. — Você não devia trabalhar com as mãos frias. É assim que os erros acontecem.\n\n**O que mudou?** Ele é educado. Sabe do aquecimento, e sabe que ela sabe. O que ele diz pode ser uma ameaça ou um bom conselho, e Ada não tem a quem reclamar.\n\nSe você sentir falta do primeiro Voss, tudo bem. Há lugar para vilões que dão risada. Só cuide para que sejam engraçados de propósito."
  },
  {
   "heading": "Como fazer um vilão dar medo",
   "body": "O medo cresce no espaço entre o que um vilão faz e o que ele poderia fazer. Aqui estão alguns jeitos de aumentar esse espaço.\n\n**Faça dele alguém bom em alguma coisa.** Voss se lembra de tudo. Sabe quando o aluguel atrasou e o que o médico disse.\n\n**Deixe que ele ganhe cedo.** Se a sua heroína o vencer três vezes, paramos de nos preocupar. Deixe Voss conseguir o que quer uma vez, no meio, e que isso custe a Ada algo que ela não possa consertar.\n\n**Mostre outras pessoas tomando cuidado.** A mulher da padaria para de falar quando ele entra. Ainda não o vimos fazer nada, e já queremos ir embora.\n\n**Mantenha-o calmo.** Quem grita perdeu o controle. Um vilão tranquilo ainda o tem.\n\n**Guarde alguma coisa.** Conte o que ele fez com as pessoas que tinham a loja antes, ou deixe que a gente veja a vitrine vazia e imagine. Tente as duas coisas e fique com a que não deixa você dormir."
  },
  {
   "heading": "Um motivo não é uma desculpa",
   "body": "Em [*Frankenstein*](/s/frankenstein-jlu2oj), a criatura encontra o homem que a fez e a abandonou. “Eu era benevolente e bom; o sofrimento fez de mim um demônio”, diz ela. Vimos como as pessoas a trataram, e acreditamos nela. Ela também matou uma criança. Mary Shelley não nos pede para escolher entre as duas coisas. Deixa que as duas sejam verdade.\n\nÉ esse o equilíbrio a procurar quando você dá um passado a um vilão. O passado explica por que aquele caminho pareceu aberto para ele. Outra pessoa com o mesmo passado seguiu outro caminho, e pode ser muito forte ter essa pessoa na história.\n\nTambém ajuda ter cuidado com os atalhos. Uma cicatriz, uma doença ou um sotaque não são motivo para fazer mal, e os leitores que têm algum deles estão cansados de se encontrar sempre no papel do vilão. Uma escolha diz muito mais.\n\nE às vezes você pode decidir não explicar nada. No conto de fadas, o lobo está com fome, e nós o entendemos há centenas de anos."
  },
  {
   "heading": "Dê ao vilão uma página só dele",
   "body": "Planejamos heróis durante semanas e depois inventamos o vilão no dia em que ele entra pela porta. Tente o contrário, e anote quatro coisas.\n\n- O que ele quer, e até quando?\n- Em que ele acredita, para que tudo pareça certo?\n- O que ele nunca vai fazer?\n- O que ele e o personagem principal têm em comum?\n\nA terceira é um presente. Voss nunca mente sobre dinheiro. Então, no dia em que mente, sabemos como a situação está ruim.\n\nNo Story Atlas do {{productName}}, o plano privado que acompanha cada história, o vilão ganha a mesma página que o herói. Adicione um personagem, escolha “Antagonista” como papel e preencha “O que quer” e “Valores e código”. Depois abra a página de Ada e leia as duas lado a lado. Se eles querem a mesma coisa por motivos diferentes, você provavelmente achou o coração da sua história.\n\nDuas páginas num caderno fazem o mesmo trabalho."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo trata da noite anterior. Escreva primeiro a sua, e depois volte. Aqui está uma com uma vilã nova, uma garota chamada Petra que está prestes a mentir na escola.\n\n> Eu não vou dizer que a Lena pegou o dinheiro. Vou dizer que a vi perto da secretaria. Ela estava perto da secretaria. Todo mundo estava. As pessoas que pensem o que quiserem.\n>\n> Ela vai ficar bem. Todo mundo ama a Lena. Vão ficar bravos por uma semana, e aí o pai dela vem, com aquele casaco bonito, e tudo se resolve. Se for eu, não vem ninguém. É assim que é. Não fui eu que fiz ser assim.\n>\n> Pus o cachecol dela de volta no lugar, aquele que ela me emprestou. Lavei antes.\n\n**O que ela quer?** Não ser descoberta, porque ninguém a defenderia.\n\n**Por que ela tem razão, aos próprios olhos?** Para a Lena custa menos. Ela até diz quanto tempo vai durar.\n\n**Onde aparece?** No cachecol. Quem estivesse com a consciência tranquila não o teria lavado.\n\nPetra nunca diz que é má nem que está arrependida. Ela só faz uma coisa com um cachecol, e entendemos mais do que ela queria nos contar."
  }
 ],
 "example": {
  "title": "A ilha do tesouro",
  "author": "Robert Louis Stevenson",
  "text": "Leia o capítulo 10, em que Jim fica amigo do cozinheiro, e depois o capítulo 11, em que ele o ouve de dentro do barril de maçãs. Marque no primeiro tudo o que fez você gostar de Silver. Depois veja quais dessas coisas dão medo no segundo. Muitas vezes são as mesmas, e Stevenson quase não precisa acrescentar nada de novo.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "A noite anterior",
  "text": "Amanhã o seu vilão vai fazer a pior coisa que faz na história toda. Escreva umas 150 palavras com a voz dele, hoje à noite.\n\nDeixe que ele explique por que tem razão. Ele não pode se chamar de mau, e não pode pedir desculpas. Que um pequeno gesto mostre que uma parte dele sabe.\n\nDepois leia como a pessoa que ele está prestes a machucar. Se você sentir um pouco de pena do vilão e ainda assim quiser impedi-lo, funciona.\n\nVocê pode guardar a página só para você ou usá-la como primeira página de uma nova história no {{productName}}. Algumas histórias são melhores vistas desse lado.",
  "minutes": 15
 },
 "related": [
  "goals-conflict-and-stakes",
  "making-characters-people-care-about",
  "point-of-view"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Como escrever um vilão convincente, com exemplos",
  "description": "Como escrever um bom vilão: um desejo, um motivo e um talento. Um vilão raso reescrito, vilão ou antagonista, e um exercício.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Scop, conflict și miză: ce-i trebuie oricărei povești
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'ro', $json${
 "title": "Scop, conflict și miză: ce-i trebuie oricărei povești",
 "summary": "Fă dintr-o idee vagă o poveste cu trei întrebări, un înainte și un după, și o scenă care le are pe toate trei.",
 "subtitle": "Ce vrea personajul tău, ce îi stă în cale și ce pierde dacă nu reușește, cu o poveste construită pas cu pas.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "Scopul e ce vrea un personaj. Conflictul e ce îi stă în cale. Miza e ce pierde dacă nu reușește. Când le simți pe toate trei, dai pagina mai departe, fiindcă vrei să afli cum se termină.\n\nLe poți scrie pe toate într-o singură propoziție: *Cineva vrea ceva, dar ceva îi stă în cale, iar dacă nu reușește, se întâmplă asta.*\n\nArată ca o formulă și poți s-o folosești așa într-o zi în care nu merge nimic. De cele mai multe ori seamănă mai mult cu o lanternă. Când o poveste ți se pare lentă și nu știi de ce, de obicei una dintre cele trei s-a ascuns, iar așa o găsești.",
 "steps": [
  {
   "heading": "Scop, conflict și miză într-o poveste celebră",
   "body": "În [*Anne de la Green Gables*](/s/anne-of-green-gables-agiggc) de L. M. Montgomery, Matthew și Marilla Cuthbert cer de la un orfelinat un băiat care să ajute la fermă. Din greșeală, primesc o fată, pe Anne, care are unsprezece ani și s-a îndrăgostit deja de loc pe drumul de la gară.\n\n> – Nu mă vreți! strigă ea. Nu mă vreți pentru că nu sunt băiat! Trebuia să mă aștept. Nu m-a vrut nimeni, niciodată.\n\n- **Scopul ei:** să rămână.\n- **Conflictul:** ei au nevoie de un băiat, iar Marilla a hotărât s-o trimită înapoi.\n- **Miza:** la început, orfelinatul. Apoi, după trei capitole, ceva mai rău. Mrs. Blewett ar lua-o la ea, și vrea o fată care să muncească mult și să coste puțin.\n\nNimeni nu e în pericol de moarte și nimeni nu fugărește pe nimeni. Și totuși, când Mrs. Blewett o măsoară pe Anne „din cap până-n picioare”, e greu să lași cartea din mână. Știm ce vrea Anne, știm cine poate să spună nu și tocmai am făcut cunoștință cu ce urmează atunci."
  },
  {
   "heading": "Scopul: ceva ce poate să obțină sau nu",
   "body": "Scopul unui personaj ar trebui să fie ceva ce putem vedea că reușește sau că nu reușește.\n\n- *Nadia vrea să trăiască din muzică.* Nu putem spune când a reușit.\n- *Nadia vrea ca trupa ei să cânte sâmbătă la concertul de vară.* Acum avem o zi, un loc și o clipă în care vom ști.\n\nÎn spatele scopului care se vede e aproape mereu unul mai tăcut. Sora Nadiei a fost într-o trupă despre care vorbește și azi toată lumea, iar Nadia ar vrea să fie mai mult decât sora mai mică. Își dorește concertul. Are nevoie să nu se mai compare.\n\nPe al doilea nu trebuie să ni-l spui. Lasă-ne să-l vedem când se uită puțin prea mult la afișul cel vechi.\n\nUnele personaje nu vor nimic la început sau vor doar să fie lăsate în pace. Și ăsta e un scop, unul minunat, fiindcă acum oricine sună la ușă e o problemă."
  },
  {
   "heading": "Tipuri de conflict: ce îi stă în cale?",
   "body": "Într-o poveste, conflictul nu trebuie să fie o bătaie. E orice face scopul greu de atins. Iată câteva tipuri, încercate pe Nadia.\n\n- **Alt om:** Jo, cea mai bună prietenă a ei din trupă, i-a spus bateristului altă zi, intenționat.\n- **Ea însăși:** nu poate să ceară ajutor, fiindcă le-a spus tuturor că are totul sub control.\n- **Lumea din jurul ei:** o trupă din care lipsește cineva nu are voie să cânte. Așa scrie în regulament.\n- **Natura sau întâmplarea:** sâmbătă vine furtuna.\n\nAl doilea se numește conflict interior, fiindcă vine dinăuntru. Celelalte trei sunt conflicte exterioare. La școală s-ar putea să le întâlnești ca om contra om, om contra lui însuși, om contra societății și om contra naturii.\n\nCele mai bune necazuri vin adesea din ambele părți deodată. Nadia ar putea rezolva problema cu Jo într-o singură discuție, dacă ar putea să recunoască că are o problemă.\n\nN-ai nevoie de toate patru. Alege unul din afară și unul dinăuntru, lasă-le să se înrăutățească unul pe altul și ai destul pentru o poveste lungă."
  },
  {
   "heading": "Conflictul e mai puternic când ambele părți au un motiv",
   "body": "Uită-te din nou la primul rând din listă. De ce ar face o prietenă bună așa ceva?\n\n> – Nu e bolnav, zise Jo. I-am spus că e abia sâmbăta viitoare.\n>\n> – De ce?\n>\n> – Ai mai acceptat patru concerte. Pe noi nu ne-ai întrebat. Am examene, Nadia. Ți-am zis de trei ori, iar tu ai zis „super”.\n\nAcum avem doi oameni care vor lucruri ce nu se pot întâmpla amândouă. Nadia vrea să cânte. Jo vrea să fie întrebată. Niciuna nu e rea și s-ar putea chiar să trecem de partea cealaltă la jumătatea scenei.\n\nDacă o ceartă din povestea ta pare subțire, notează ce vrea fiecare de la ea și verifică dacă ai putea să iei apărarea oricăruia dintre cei doi. Când poți, cearta începe să se scrie singură.\n\nMerge la fel de bine și cu un personaj negativ cât se poate de clar. Al lui e doar un motiv pe care îl înțelegem și nu îl acceptăm."
  },
  {
   "heading": "Miza: ce pierde dacă nu reușește?",
   "body": "Ca să găsești miza, întreabă „și ce dacă?” până când doare puțin.\n\n- Trupa nu cântă sâmbătă. Și ce dacă?\n- Își pierd locul și îl ia altă trupă. Și ce dacă?\n- Jo zice că poate e timpul să se oprească. Și ce dacă?\n- Trupa e singurul loc în care Nadia nu e sora mai mică a cuiva.\n\nUite-o. În afara trupei nu și-ar da seama nimeni, iar pentru Nadia e totul.\n\nDe asta miza nu trebuie să fie mare. „Vine sfârșitul lumii” e greu de simțit, fiindcă nu l-am văzut niciodată. În schimb, cei mai mulți dintre noi am pierdut un loc în care ne simțeam acasă.\n\nDacă povestea ta chiar pune lumea în pericol, dă-ne un lucru mic din ea de care ne-ar fi dor. O bucătărie, un câine, un frate care cântă fals.\n\nȘi spune-ne miza devreme. Dacă aflăm în ultimul capitol ce ar fi putut să piardă, am stat liniștiți toată cartea."
  },
  {
   "heading": "Cum crești miza",
   "body": "Să crești miza înseamnă că un eșec costă acum mai mult decât costa cu un capitol în urmă. Se poate și fără explozii.\n\n- **Fă-o să se afle.** Nadia spune în toată școala că o să cânte.\n- **Închide ieșirea.** Trupa care i-ar fi putut înlocui spune nu.\n- **Pune pe altcineva să plătească.** Bateristul a plecat mai devreme de la ziua bunicului său pentru asta.\n- **Fă ca și încercarea să coste.** O minte pe mama bateristului, iar acum are și o minciună de care să aibă grijă.\n- **Oferă-i ceva tentant.** Altă trupă o cheamă să cânte cu ei sâmbătă, fără ceilalți.\n\nUltima se uită ușor. Lucrurile nu trebuie să meargă tot mai rău. Pot să meargă mai bine în direcția greșită.\n\nÎntre pași, lasă-ne să ne tragem sufletul. Dacă totul e groaznic tot timpul, groaznicul devine normal. O scenă liniștită, în care doi oameni împart o pungă de cireșe, ne arată exact ce s-ar putea pierde."
  },
  {
   "heading": "O scenă fără miză și aceeași scenă încă o dată",
   "body": "Iat-o pe Nadia înainte de concert.\n\n> Nadia se duse la sala de repetiții și montă microfoanele. Avea emoții. Veni Jo și vorbiră despre piese. Hotărâră să înceapă cu piesa lentă. Apoi repetară până la opt.\n\nPropozițiile astea n-au nimic rău. Dar dacă le-am scoate, și-ar da seama cineva? Dă-i acum un scop pentru ora asta: vrea ca Jo să-i spună că sunt iar în regulă.\n\n> Nadia montase și microfonul lui Jo, la înălțimea potrivită. Jo se uită la el și îl coborî puțin.\n>\n> – M-am gândit să începem cu a ta, zise Nadia. Cu aia lentă.\n>\n> – Ai zis că aia lentă nu-i place nimănui.\n>\n> – Asta am zis în martie.\n>\n> Jo își conectă chitara.\n>\n> – Mai bine facem cum ai plănuit tu, zise ea. E concertul tău.\n\nE aceeași sală și tot despre piese vorbesc. Dar Nadia a încercat ceva, n-a mers, iar *concertul tău* e mai rău decât orice țipăt.\n\nO scenă poate fi mică și lentă și să le aibă tot pe toate trei. Trebuie doar să conteze pentru cineva din ea."
  },
  {
   "heading": "Caută conflictul dintre personajele tale",
   "body": "Când o poveste stă pe loc, uită-te la personaje, nu la acțiune. Scrie-le numele pe o foaie și trage o linie între cei care au vreo legătură unul cu altul. Scrie pe linie ce anume.\n\nÎn Atlasul poveștii de pe {{productName}}, planul privat care vine cu fiecare poveste, harta relațiilor le desenează pentru tine. Apasă pe „Adaugă o relație”, alege două personaje și spune ce sunt unul pentru celălalt. Ai la îndemână variante ca „Prieten(ă) cu” și „Are resentimente față de” sau poți să scrii tu una, de exemplu *îi datorează scuze lui*. Liniile de conflict sunt întrerupte.\n\nApoi uită-te la tot desenul.\n\n- **Nu există nicio linie întreruptă.** Toată lumea se înțelege bine. Poate de asta nu se întâmplă nimic.\n- **Toate liniile întrerupte duc la personajul negativ.** Încearcă și un necaz între doi prieteni.\n- **Doi oameni n-au nicio linie.** Ce s-ar întâmpla dacă ar rămâne singuri într-un lift?\n\nNadia și Jo au două linii, prietenie și conflict. Pe astfel de perechi să le pui împreună într-o cameră."
  },
  {
   "heading": "Și dacă povestea mea n-are un conflict mare?",
   "body": "Unele dintre cele mai iubite povești sunt liniștite. Un copil își petrece vara la bunica. Doi bătrâni joacă șah. Poveștile liniștite despre viața de zi cu zi se numesc adesea *slice of life*, „o felie de viață”. Sunt tradiții de povestit care se bazează pe surpriză sau pe contrast și care aproape că n-au nevoie de o luptă.\n\nDacă asta vrei să scrii, scrie. Caută ceva care trage ușor de poveste: o întrebare, o schimbare care se apropie, un lucru pe care nu-l pomenește nimeni. Vara o să se termine. Unul dintre bătrâni a început să uite regulile, iar celălalt îl lasă să câștige.\n\nLe-ai putea spune conflict și miză, rostite foarte încet. Sau poți să uiți de cuvinte și să te întrebi dacă tu ai da pagina. E singurul test pe care îl face cine citește."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos cere o propoziție și apoi trei întrebări. Încearcă întâi cu a ta. Iată una despre un băiat care lucrează în bucătăria unui hotel.\n\n**Propoziția**\n\n> Sami vrea să gătească un fel de mâncare al lui pentru cina aniversară a hotelului, dar bucătăreasa-șefă nu l-a lăsat niciodată să facă altceva decât să spele cratițe, iar dacă nu reușește, se întoarce acasă și preia atelierul auto al unchiului său.\n\n**Am putea vedea dacă reușește sau nu?** Da. Farfuria ori iese din bucătărie, ori nu iese.\n\n**Are și cealaltă parte un motiv?** Încă nu. Așa că iată-l: odată, bucătăreasa-șefă a lăsat un începător să gătească, iar unui client i s-a făcut foarte rău. N-a spus nimănui de ce e atât de strictă.\n\n**Și ce dacă?** Atelierul nu e groaznic. Unchiul e un om bun, iar asta îngreunează lucrurile. Dacă Sami se întoarce, nu se supără nimeni. Doar că n-o să-l mai întrebe nimeni de gătit.\n\n**Cu o treaptă mai sus:** unchiul și-a rezervat o masă la cină.\n\nUltimul rând a durat zece secunde, iar acum e în sală un om pe care Sami n-ar suporta să-l dezamăgească. Poate că asta e prima scenă de scris."
  }
 ],
 "example": {
  "title": "Anne de la Green Gables",
  "author": "L. M. Montgomery",
  "text": "Citește capitolul 3 și apoi capitolul 6. În primul, Anne află că nu e dorită. În al doilea, Marilla trebuie să hotărască. Caută clipa în care miza nu mai e un loc, ci un om, și observă al cui e conflictul în momentul acela. Marilla îl are pe al ei și se vede înainte să spună un cuvânt.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "O propoziție, trei întrebări",
  "text": "Completează propoziția asta pentru povestea ta: *Cineva vrea ceva, dar ceva îi stă în cale, iar dacă nu reușește, se întâmplă asta.*\n\nPune-ți apoi trei întrebări și scrie câte un rând pentru fiecare.\n\n- Am putea vedea dacă reușește sau nu?\n- Are și cealaltă parte un motiv?\n- Și ce dacă? Întreabă până când doare puțin.\n\nLa final, crește miza cu o treaptă, fără să fie rănit cineva.\n\nCând începi o poveste pe {{productName}}, prima căsuță întreabă despre cine e și ce se întâmplă. Acolo se potrivește propoziția ta.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Scop, conflict și miză într-o poveste, cu exemple",
  "description": "Ce sunt scopul, conflictul și miza într-o poveste? Le vezi pe toate trei într-un clasic, cu conflict interior și exterior și cinci feluri de a crește miza.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Mål, konflikt och insats: det varje berättelse behöver
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'sv', $json${
 "title": "Mål, konflikt och insats: det varje berättelse behöver",
 "summary": "Gör en vag idé till en berättelse med tre frågor, ett före och efter, och en scen som har alla tre.",
 "subtitle": "Vad din karaktär vill, vad som står i vägen och vad som går förlorat om det misslyckas, med en berättelse byggd steg för steg.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "Målet är vad en karaktär vill. Konflikten är det som står i vägen. Insatsen är vad karaktären förlorar om det går fel. När läsaren känner alla tre vänder den blad, för den vill veta hur det går.\n\nDu kan skriva de tre som en enda mening: *Någon vill något, men något står i vägen, och om det misslyckas händer det här.*\n\nDet ser ut som en formel, och du kan använda det som en den dag då inget fungerar. För det mesta är det mer som en ficklampa. När en berättelse känns seg och du inte vet varför brukar en av de tre gömma sig, och så här hittar du den.",
 "steps": [
  {
   "heading": "Mål, konflikt och insats i en berömd berättelse",
   "body": "I [*Anne på Grönkulla*](/s/anne-of-green-gables-agiggc) av L. M. Montgomery ber Matthew och Marilla Cuthbert ett barnhem om en pojke som kan hjälpa till på gården. Av misstag får de Anne, som är elva och redan har förälskat sig i platsen på vägen från stationen.\n\n> ”Ni vill inte ha mig!” ropade hon. ”Ni vill inte ha mig för att jag inte är en pojke! Det kunde jag ha väntat mig. Ingen har någonsin velat ha mig.”\n\n- **Hennes mål:** att få stanna.\n- **Konflikten:** de behöver en pojke, och Marilla har bestämt sig för att skicka tillbaka henne.\n- **Insatsen:** först barnhemmet. Sedan, tre kapitel senare, något värre. Mrs. Blewett skulle kunna ta henne, och hon vill ha en flicka som arbetar hårt och kostar lite.\n\nIngen svävar i livsfara, och ingen jagar någon. Ändå är det svårt att lägga ifrån sig boken när Mrs. Blewett synar Anne ”från topp till tå”. Vi vet vad Anne vill, vi vet vem som kan säga nej, och vi har precis träffat det som händer då."
  },
  {
   "heading": "Målet: något som går att få eller inte få",
   "body": "En karaktärs mål ska vara något vi kan se lyckas eller misslyckas.\n\n- *Nadia vill bli musiker.* Vi kan inte säga när hon har klarat det.\n- *Nadia vill att hennes band ska spela på sommarkonserten på lördag.* Nu finns det en dag, en plats och ett ögonblick då vi får veta.\n\nBakom det synliga målet finns det nästan alltid ett tystare. Nadias syster var med i ett band som alla fortfarande pratar om, och Nadia skulle vilja vara mer än lillasystern. Hon vill ha konserten. Hon behöver sluta jämföra sig.\n\nDu behöver inte berätta det andra för läsaren. Låt oss se det när hon tittar lite för länge på den gamla affischen.\n\nEn del karaktärer vill inget alls i början, eller bara vara i fred. Det är också ett mål, och ett härligt sådant, för nu är varje människa som ringer på dörren ett problem."
  },
  {
   "heading": "Olika slags konflikter: vad står i vägen?",
   "body": "En konflikt i en berättelse behöver inte vara ett bråk. Det är allt som gör målet svårt att nå. Här är några sorter, prövade på Nadia.\n\n- **En annan människa:** Jo, hennes bästa vän i bandet, sa fel dag till trummisen, med flit.\n- **Hon själv:** hon kan inte be om hjälp, för hon har sagt till alla att hon har full koll.\n- **Världen runt henne:** ett band där någon saknas får inte spela. Det står i reglerna.\n- **Naturen eller slumpen:** på lördag blir det storm.\n\nDen andra kallas inre konflikt, för den kommer inifrån. De andra tre är yttre konflikter. I skolan kan du möta dem som människa mot människa, människa mot sig själv, människa mot samhället och människa mot naturen.\n\nDet bästa trasslet kommer ofta från båda hållen på en gång. Nadia skulle kunna lösa problemet med Jo på ett enda samtal, om hon kunde erkänna att hon har ett problem.\n\nDu behöver inte alla fyra. Välj en utifrån och en inifrån och låt dem förvärra varandra, så räcker det till en lång berättelse."
  },
  {
   "heading": "Konflikten blir starkare när båda har ett skäl",
   "body": "Titta på första raden i listan igen. Varför skulle en bästa vän göra så?\n\n> ”Han är inte sjuk”, sa Jo. ”Jag sa till honom att det var nästa lördag.”\n>\n> ”Varför?”\n>\n> ”Du har bokat fyra konserter till. Du frågade oss inte. Jag har prov, Nadia. Jag har sagt det tre gånger, och du sa ’toppen’.”\n\nNu har vi två människor som vill saker som inte båda kan hända. Nadia vill spela. Jo vill bli tillfrågad. Ingen av dem är elak, och vi kanske till och med byter sida halvvägs genom scenen.\n\nKänns ett gräl i din berättelse tunt, skriv ner vad var och en vill få ut av det och kolla att du skulle kunna försvara vem som helst av dem. När du kan det börjar grälet skriva sig självt.\n\nDet fungerar lika bra med en tydlig skurk. Då är det bara ett skäl som vi förstår men inte godtar."
  },
  {
   "heading": "Insatsen: vad går förlorat om det misslyckas?",
   "body": "För att hitta insatsen frågar du ”än sen då?” tills det gör lite ont.\n\n- Bandet får inte spela på lördag. Än sen då?\n- De förlorar sin plats, och ett annat band får den. Än sen då?\n- Jo säger att det kanske är dags att sluta. Än sen då?\n- Bandet är det enda stället där Nadia inte är någons lillasyster.\n\nDär är den. Ingen utanför bandet skulle märka något, och för Nadia betyder det allt.\n\nDärför behöver insatsen inte vara stor. ”Världen går under” är svårt att känna, för det har vi aldrig sett. De flesta av oss har förlorat en plats där vi hörde hemma.\n\nOm din berättelse ändå sätter världen på spel, ge oss en liten sak i den som vi skulle sakna. Ett kök, en hund, en bror som sjunger falskt.\n\nOch låt oss få veta insatsen tidigt. Om vi först i sista kapitlet får reda på vad hon kunde ha förlorat, så har vi varit lugna hela boken."
  },
  {
   "heading": "Så höjer du insatsen",
   "body": "Att höja insatsen betyder att det kostar mer att misslyckas nu än för ett kapitel sedan. Det går att göra på fler sätt än med en explosion.\n\n- **Gör det offentligt.** Nadia berättar för hela skolan att de ska spela.\n- **Ta bort utvägen.** Bandet som kunde ha hoppat in säger nej.\n- **Låt någon annan betala.** Trummisen har åkt hem tidigt från sin morfars födelsedag för det här.\n- **Låt försöket kosta.** Hon ljuger för trummisens mamma, och nu har hon en lögn att hålla reda på också.\n- **Erbjud något lockande.** Ett annat band frågar om hon vill sjunga med dem på lördag, utan de andra.\n\nDen sista är lätt att glömma. Det behöver inte bli värre. Det kan bli bättre åt fel håll.\n\nLåt läsaren vila mellan stegen. Om allt är hemskt hela tiden blir det hemska vanligt. En lugn scen där två personer delar på en påse körsbär visar oss precis vad som kan gå förlorat."
  },
  {
   "heading": "En scen där inget står på spel, och samma scen igen",
   "body": "Här är Nadia före konserten.\n\n> Nadia gick till replokalen och ställde upp mikrofonerna. Hon var nervös. Jo kom in, och de pratade om låtarna. De bestämde sig för att spela den långsamma först. Sedan övade de till åtta.\n\nDet är inget fel på de här meningarna. Men skulle någon märka det om vi tog bort dem? Ge henne nu ett mål för just den här timmen: hon vill att Jo ska säga att allt är bra mellan dem igen.\n\n> Nadia hade ställt upp Jos mikrofon också, i rätt höjd. Jo tittade på den och sänkte den lite.\n>\n> ”Jag tänkte att vi kunde börja med din”, sa Nadia. ”Den långsamma.”\n>\n> ”Du sa att ingen gillar den långsamma.”\n>\n> ”Det sa jag i mars.”\n>\n> Jo kopplade in sin gitarr. ”Vi gör väl som du har planerat”, sa hon. ”Det är din konsert.”\n\nDet är samma rum, och de pratar fortfarande om låtarna. Men hon försökte något, det gick inte, och *din konsert* är värre än vilket skrik som helst.\n\nEn scen kan vara liten och långsam och ändå ha alla tre. Den behöver bara betyda något för någon i den."
  },
  {
   "heading": "Leta efter konflikten mellan dina karaktärer",
   "body": "När en berättelse står stilla, titta på karaktärerna i stället för handlingen. Skriv deras namn på ett papper och dra ett streck mellan alla som har med varandra att göra. Skriv på strecket vad det är.\n\nI Story Atlas på {{productName}}, den privata planen som följer med varje berättelse, ritar relationskartan det här åt dig. Välj ”Lägg till en relation”, ta två karaktärer och säg vad de är för varandra. Det finns ord som ”Vän till” och ”Hyser agg mot”, eller så skriver du egna, till exempel *är skyldig en ursäkt till*. Konflikter får streckade linjer.\n\nTitta sedan på hela bilden.\n\n- **Det finns inga streckade linjer.** Alla kommer överens. Det kan vara därför inget händer.\n- **Alla streckade linjer går till skurken.** Prova lite trassel mellan två vänner.\n- **Två personer har ingen linje alls.** Vad skulle hända om de var ensamma i en hiss?\n\nNadia och Jo har två linjer, vänskap och konflikt. Det är sådana par du ska sätta i ett rum tillsammans."
  },
  {
   "heading": "Och om min berättelse inte har någon stor konflikt?",
   "body": "Några av de mest älskade berättelserna är stillsamma. Ett barn är hos sin mormor en hel sommar. Två gamla män spelar schack. Stillsamma berättelser om vardagen kallas ofta *slice of life*. Det finns berättartraditioner som bygger på överraskning eller kontrast och knappt behöver någon strid alls.\n\nÄr det en sådan du vill skriva, skriv den. Leta efter något som drar försiktigt: en fråga, en förändring på väg, en sak som ingen nämner. Sommaren tar slut. En av de gamla männen har börjat glömma reglerna, och den andre låter honom vinna.\n\nMan kan kalla det konflikt och insats, uttalat mycket tyst. Eller så glömmer du orden och frågar dig om du själv skulle vända blad. Det är det enda provet som läsare använder."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför ber om en mening och sedan tre frågor. Prova din egen först. Här är en om en pojke som jobbar i ett hotellkök.\n\n**Meningen**\n\n> Sami vill laga en egen rätt till hotellets jubileumsmiddag, men köksmästaren har aldrig låtit honom göra mer än att diska kastruller, och om han misslyckas åker han hem och tar över sin farbrors bilverkstad.\n\n**Kan vi se det lyckas eller misslyckas?** Ja. Antingen lämnar tallriken köket eller så gör den det inte.\n\n**Har motparten ett skäl?** Inte än. Så här kommer det: köksmästaren lät en gång en nybörjare laga maten, och en gäst blev mycket sjuk. Hon har aldrig berättat för någon varför hon är så sträng.\n\n**Än sen då?** Bilverkstaden är inte hemsk. Farbrodern är snäll, och det gör det svårare. Om Sami åker tillbaka blir ingen arg. De slutar bara fråga honom om matlagningen.\n\n**Ett steg högre:** farbrodern har bokat bord till middagen.\n\nDen sista raden tog tio sekunder, och nu sitter det en människa i matsalen som Sami inte står ut med att göra besviken. Det kanske är den scenen du ska skriva först."
  }
 ],
 "example": {
  "title": "Anne på Grönkulla",
  "author": "L. M. Montgomery",
  "text": "Läs kapitel 3 och sedan kapitel 6. I det första får Anne veta att hon inte är önskad. I det andra måste Marilla bestämma sig. Leta efter ögonblicket då insatsen går från att vara en plats till att vara en människa, och lägg märke till vems konflikten är då. Marilla har en egen, och du ser den innan hon säger ett ord.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "En mening, tre frågor",
  "text": "Skriv färdigt den här meningen för din berättelse: *Någon vill något, men något står i vägen, och om det misslyckas händer det här.*\n\nStäll sedan tre frågor och skriv en rad om var och en.\n\n- Kan vi se det lyckas eller misslyckas?\n- Har motparten ett skäl?\n- Än sen då? Fråga tills det gör lite ont.\n\nHöj till sist insatsen ett steg utan att någon blir skadad.\n\nNär du börjar på en berättelse på {{productName}} frågar den första rutan vem den handlar om och vad som händer. Där passar din mening.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Mål, konflikt och insats i en berättelse, med exempel",
  "description": "Vad är mål, konflikt och insats i en berättelse? Se alla tre i en klassiker, inre och yttre konflikt och fem sätt att höja insatsen.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Mål, konflikt og innsats: det alle fortellinger trenger
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'nb', $json${
 "title": "Mål, konflikt og innsats: det alle fortellinger trenger",
 "summary": "Gjør en vag idé til en fortelling med tre spørsmål, et før og etter, og en scene som har alle tre.",
 "subtitle": "Hva karakteren din vil, hva som står i veien, og hva som går tapt hvis det ikke lykkes, med en fortelling bygd steg for steg.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "Målet er det en karakter vil. Konflikten er det som står i veien. Innsatsen er det karakteren taper hvis det går galt. Når leserne kjenner alle tre, blar de om, for de vil vite hvordan det går.\n\nDu kan skrive de tre som én setning: *Noen vil noe, men noe står i veien, og hvis det ikke lykkes, skjer dette.*\n\nDet ser ut som en formel, og du kan bruke det som en den dagen ingenting fungerer. Som oftest er det mer som en lommelykt. Når en fortelling kjennes treg og du ikke vet hvorfor, er det gjerne en av de tre som gjemmer seg, og slik finner du den.",
 "steps": [
  {
   "heading": "Mål, konflikt og innsats i en berømt fortelling",
   "body": "I [*Anne fra Bjørkely*](/s/anne-of-green-gables-agiggc) av L. M. Montgomery ber Matthew og Marilla Cuthbert et barnehjem om en gutt som kan hjelpe til på gården. Ved en feil får de Anne, som er elleve og allerede har forelsket seg i landskapet på veien fra stasjonen.\n\n> «Dere vil ikke ha meg!» ropte hun. «Dere vil ikke ha meg fordi jeg ikke er en gutt! Det kunne jeg ha ventet meg. Ingen har noen gang villet ha meg.»\n\n- **Målet hennes:** å få bli.\n- **Konflikten:** De trenger en gutt, og Marilla har bestemt seg for å sende henne tilbake.\n- **Innsatsen:** først barnehjemmet. Så, tre kapitler senere, noe verre. Mrs. Blewett kunne tatt henne, og hun vil ha ei jente som jobber hardt og koster lite.\n\nIngen er i livsfare, og ingen jager noen. Likevel er det vanskelig å legge fra seg boka når Mrs. Blewett ser på Anne «fra topp til tå». Vi vet hva Anne vil, vi vet hvem som kan si nei, og vi har akkurat møtt det som skjer da."
  },
  {
   "heading": "Målet: noe det går an å få eller ikke få",
   "body": "Målet til en karakter bør være noe vi kan se lykkes eller mislykkes.\n\n- *Nadia vil bli musiker.* Vi kan ikke si når hun har klart det.\n- *Nadia vil at bandet hennes skal spille på sommerkonserten på lørdag.* Nå finnes det en dag, et sted og et øyeblikk da vi får vite det.\n\nBak det synlige målet er det nesten alltid et stillere. Søsteren til Nadia var med i et band som alle fortsatt snakker om, og Nadia vil gjerne være mer enn lillesøsteren. Hun vil ha konserten. Hun trenger å slutte å sammenligne seg.\n\nDu trenger ikke å fortelle leserne om det andre målet. La dem se det når hun ser litt for lenge på den gamle plakaten.\n\nNoen karakterer vil ingenting i begynnelsen, eller bare være i fred. Det er også et mål, og et herlig et, for nå er alle som ringer på døra, et problem."
  },
  {
   "heading": "Ulike slags konflikter: Hva står i veien?",
   "body": "En konflikt i en fortelling trenger ikke å være en slåsskamp. Det er alt som gjør målet vanskelig å nå. Her er noen typer, prøvd ut på Nadia.\n\n- **Et annet menneske:** Jo, bestevennen hennes i bandet, sa feil dag til trommeslageren, med vilje.\n- **Hun selv:** Hun kan ikke be om hjelp, for hun har sagt til alle at hun har full kontroll.\n- **Verden rundt henne:** Et band der noen mangler, får ikke spille. Det står i reglene.\n- **Naturen eller tilfeldighetene:** På lørdag blir det storm.\n\nDen andre kalles indre konflikt, for den kommer innenfra. De tre andre er ytre konflikter. På skolen kan du møte dem som menneske mot menneske, menneske mot seg selv, menneske mot samfunnet og menneske mot naturen.\n\nDe beste vanskelighetene kommer ofte fra begge kanter samtidig. Nadia kunne løst problemet med Jo på én samtale, hvis hun kunne innrømme at hun har et problem.\n\nDu trenger ikke alle fire. Velg én utenfra og én innenfra, og la dem gjøre hverandre verre, så har du nok til en lang fortelling."
  },
  {
   "heading": "Konflikten blir sterkere når begge har en grunn",
   "body": "Se på den første linja i lista en gang til. Hvorfor skulle en bestevenn gjøre noe sånt?\n\n> «Han er ikke syk», sa Jo. «Jeg sa til ham at det var neste lørdag.»\n>\n> «Hvorfor det?»\n>\n> «Du har booket fire konserter til. Du spurte oss ikke. Jeg har eksamen, Nadia. Jeg har sagt det tre ganger, og du sa ’supert’.»\n\nNå har vi to mennesker som vil ting som ikke kan skje begge to. Nadia vil spille. Jo vil bli spurt. Ingen av dem er slemme, og kanskje bytter vi til og med side midt i scenen.\n\nKjennes en krangel i fortellingen din tynn ut, så skriv ned hva hver av dem vil ha ut av den, og sjekk at du kunne forsvart hvem som helst av dem. Når du kan det, begynner krangelen å skrive seg selv.\n\nDet virker like godt med en tydelig skurk. Da er det bare en grunn vi forstår, men ikke godtar."
  },
  {
   "heading": "Innsatsen: Hva går tapt hvis det ikke lykkes?",
   "body": "For å finne innsatsen spør du «hva så?» til det gjør litt vondt.\n\n- Bandet får ikke spille på lørdag. Hva så?\n- De mister plassen, og et annet band får den. Hva så?\n- Jo sier at det kanskje er på tide å slutte. Hva så?\n- Bandet er det eneste stedet der Nadia ikke er lillesøsteren til noen.\n\nDer er den. Ingen utenfor bandet ville merket noe, og for Nadia betyr det alt.\n\nDerfor trenger ikke innsatsen å være stor. «Verden går under» er vanskelig å føle, for det har vi aldri sett. De fleste av oss har mistet et sted der vi hørte til.\n\nHvis fortellingen din likevel setter verden i fare, så gi oss én liten ting i den som vi ville savnet. Et kjøkken, en hund, en bror som synger falskt.\n\nOg la oss få vite innsatsen tidlig. Hvis vi først i siste kapittel får høre hva hun kunne ha mistet, har vi vært rolige gjennom hele boka."
  },
  {
   "heading": "Slik høyner du innsatsen",
   "body": "Å høyne innsatsen betyr at det koster mer å mislykkes nå enn for ett kapittel siden. Det går an å gjøre det på flere måter enn med en eksplosjon.\n\n- **Gjør det offentlig.** Nadia forteller hele skolen at de skal spille.\n- **Ta bort utveien.** Bandet som kunne tatt over, sier nei.\n- **La noen andre betale.** Trommeslageren har dratt tidlig hjem fra bestefarens bursdag for dette.\n- **La det koste å prøve.** Hun lyver for moren til trommeslageren, og nå har hun en løgn å passe på også.\n- **Tilby noe fristende.** Et annet band spør om hun vil synge med dem på lørdag, uten de andre.\n\nDen siste er lett å glemme. Ting trenger ikke å bli verre. De kan bli bedre i feil retning.\n\nLa leserne hvile mellom stegene. Hvis alt er forferdelig hele tiden, blir det forferdelige vanlig. En rolig scene der to personer deler en pose kirsebær, viser oss akkurat hva som kan gå tapt."
  },
  {
   "heading": "En scene der ingenting står på spill, og den samme scenen igjen",
   "body": "Her er Nadia før konserten.\n\n> Nadia gikk til øvingslokalet og satte opp mikrofonene. Hun var nervøs. Jo kom inn, og de snakket om låtene. De bestemte seg for å spille den rolige først. Så øvde de til klokka åtte.\n\nDet er ingenting galt med disse setningene. Men ville noen merket det hvis vi tok dem bort? Gi henne nå et mål for akkurat denne timen: Hun vil at Jo skal si at alt er bra mellom dem igjen.\n\n> Nadia hadde satt opp mikrofonen til Jo også, i riktig høyde. Jo så på den og flyttet den litt ned.\n>\n> «Jeg tenkte vi kunne begynne med din», sa Nadia. «Den rolige.»\n>\n> «Du sa at ingen liker den rolige.»\n>\n> «Det sa jeg i mars.»\n>\n> Jo plugget i gitaren sin. «Vi får vel gjøre det slik du har planlagt», sa hun. «Det er din konsert.»\n\nDet er det samme rommet, og de snakker fortsatt om låtene. Men hun prøvde noe, det gikk ikke, og *din konsert* er verre enn noe skrik.\n\nEn scene kan være liten og langsom og likevel ha alle tre. Den må bare bety noe for noen i den."
  },
  {
   "heading": "Let etter konflikten mellom karakterene dine",
   "body": "Når en fortelling står stille, så se på karakterene i stedet for handlingen. Skriv navnene på et ark, og trekk en strek mellom alle som har noe med hverandre å gjøre. Skriv på streken hva det er.\n\nI Story Atlas på {{productName}}, den private planen som følger med hver fortelling, tegner relasjonskartet dette for deg. Velg «Legg til en relasjon», ta to karakterer og si hva de er for hverandre. Det finnes ord som «Venn av» og «Bærer nag til», eller du kan skrive dine egne, for eksempel *skylder en unnskyldning til*. Konflikter får stiplede linjer.\n\nSe så på hele bildet.\n\n- **Det er ingen stiplede linjer.** Alle kommer godt overens. Kanskje er det derfor ingenting skjer.\n- **Alle de stiplede linjene går til skurken.** Prøv litt trøbbel mellom to venner.\n- **To personer har ingen linje i det hele tatt.** Hva ville skjedd hvis de var alene i en heis?\n\nNadia og Jo har to linjer, vennskap og konflikt. Det er slike par du skal sette i et rom sammen."
  },
  {
   "heading": "Hva om fortellingen min ikke har noen stor konflikt?",
   "body": "Noen av de mest elskede fortellingene er stillferdige. Et barn er hos bestemoren en hel sommer. To gamle menn spiller sjakk. Stillferdige fortellinger om hverdagen kalles gjerne *slice of life*. Det finnes fortellertradisjoner som bygger på overraskelse eller kontrast, og som knapt trenger noen strid i det hele tatt.\n\nEr det en slik du vil skrive, så skriv den. Se etter noe som drar forsiktig: et spørsmål, en forandring som er på vei, en ting ingen nevner. Sommeren tar slutt. En av de gamle mennene har begynt å glemme reglene, og den andre lar ham vinne.\n\nDu kan kalle det konflikt og innsats, sagt med svært lav stemme. Eller du kan glemme ordene og spørre deg selv om du ville bladd om. Det er den eneste testen leserne bruker."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om én setning og så tre spørsmål. Prøv din egen først. Her er en om en gutt som jobber på et hotellkjøkken.\n\n**Setningen**\n\n> Sami vil lage en egen rett til jubileumsmiddagen på hotellet, men kjøkkensjefen har aldri latt ham gjøre mer enn å vaske kjelene, og hvis han mislykkes, drar han hjem og tar over bilverkstedet til onkelen sin.\n\n**Kan vi se det lykkes eller mislykkes?** Ja. Enten forlater tallerkenen kjøkkenet, eller så gjør den det ikke.\n\n**Har den andre siden en grunn?** Ikke ennå. Så her er den: Kjøkkensjefen lot en gang en nybegynner lage maten, og en gjest ble veldig syk. Hun har aldri fortalt noen hvorfor hun er så streng.\n\n**Hva så?** Bilverkstedet er ikke forferdelig. Onkelen er snill, og det gjør det vanskeligere. Hvis Sami drar tilbake, blir ingen sinte. De slutter bare å spørre ham om matlagingen.\n\n**Ett steg høyere:** Onkelen har bestilt bord til middagen.\n\nDen siste linja tok ti sekunder, og nå sitter det et menneske i spisesalen som Sami ikke orker å skuffe. Kanskje er det den scenen du bør skrive først."
  }
 ],
 "example": {
  "title": "Anne fra Bjørkely",
  "author": "L. M. Montgomery",
  "text": "Les kapittel 3 og så kapittel 6. I det første får Anne vite at hun ikke er ønsket. I det andre må Marilla bestemme seg. Let etter øyeblikket da innsatsen går fra å være et sted til å være et menneske, og legg merke til hvem konflikten tilhører da. Marilla har sin egen, og du kan se den før hun sier et ord.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Én setning, tre spørsmål",
  "text": "Skriv ferdig denne setningen for fortellingen din: *Noen vil noe, men noe står i veien, og hvis det ikke lykkes, skjer dette.*\n\nStill så tre spørsmål, og skriv en linje om hvert av dem.\n\n- Kan vi se det lykkes eller mislykkes?\n- Har den andre siden en grunn?\n- Hva så? Spør til det gjør litt vondt.\n\nHøyn til slutt innsatsen med ett steg uten at noen blir skadet.\n\nNår du begynner på en fortelling på {{productName}}, spør den første ruta hvem den handler om, og hva som skjer. Der passer setningen din.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Mål, konflikt og innsats i en fortelling, med eksempler",
  "description": "Hva er mål, konflikt og innsats i en fortelling? Se alle tre i en klassiker, indre og ytre konflikt og fem måter å høyne innsatsen på.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Mål, konflikt og indsats: det, enhver fortælling har brug for
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'da', $json${
 "title": "Mål, konflikt og indsats: det, enhver fortælling har brug for",
 "summary": "Gør en vag idé til en fortælling med tre spørgsmål, et før og efter, og en scene, der har alle tre.",
 "subtitle": "Hvad din karakter vil, hvad der står i vejen, og hvad der går tabt, hvis det mislykkes, med en fortælling bygget op trin for trin.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "Målet er det, en karakter vil. Konflikten er det, der står i vejen. Indsatsen er det, karakteren mister, hvis det går galt. Når læserne kan mærke alle tre, bladrer de videre, for de vil vide, hvordan det ender.\n\nDu kan skrive de tre som én sætning: *Nogen vil noget, men noget står i vejen, og hvis det mislykkes, sker der det her.*\n\nDet ligner en formel, og du kan bruge den som en på en dag, hvor intet virker. For det meste er den mere som en lommelygte. Når en fortælling føles træg, og du ikke ved hvorfor, er det som regel en af de tre, der gemmer sig, og sådan finder du den.",
 "steps": [
  {
   "heading": "Mål, konflikt og indsats i en berømt fortælling",
   "body": "I [*Anne fra Grønnebakken*](/s/anne-of-green-gables-agiggc) af L. M. Montgomery beder Matthew og Marilla Cuthbert et børnehjem om en dreng, der kan hjælpe til på gården. Ved en fejl får de Anne, som er elleve og allerede har forelsket sig i landskabet på vejen fra stationen.\n\n> »I vil ikke have mig!« råbte hun. »I vil ikke have mig, fordi jeg ikke er en dreng! Det kunne jeg have sagt mig selv. Ingen har nogensinde villet have mig.«\n\n- **Hendes mål:** at få lov at blive.\n- **Konflikten:** De har brug for en dreng, og Marilla har besluttet at sende hende tilbage.\n- **Indsatsen:** først børnehjemmet. Så, tre kapitler senere, noget værre. Mrs. Blewett kunne tage hende, og hun vil have en pige, der arbejder hårdt og koster lidt.\n\nIngen er i livsfare, og ingen jagter nogen. Alligevel er det svært at lægge bogen fra sig, når Mrs. Blewett ser på Anne »fra top til tå«. Vi ved, hvad Anne vil, vi ved, hvem der kan sige nej, og vi har lige mødt det, der så sker."
  },
  {
   "heading": "Målet: noget, man kan få eller ikke få",
   "body": "En karakters mål skal være noget, vi kan se lykkes eller mislykkes.\n\n- *Nadia vil være musiker.* Vi kan ikke sige, hvornår hun har nået det.\n- *Nadia vil have, at hendes band spiller til sommerkoncerten på lørdag.* Nu er der en dag, et sted og et øjeblik, hvor vi får svaret.\n\nBag det synlige mål er der næsten altid et mere stille. Nadias søster var med i et band, som alle stadig taler om, og Nadia vil gerne være mere end lillesøsteren. Hun vil have koncerten. Hun har brug for at holde op med at sammenligne sig.\n\nDu behøver ikke at fortælle læserne om det andet. Lad dem se det, når hun kigger lidt for længe på den gamle plakat.\n\nNogle karakterer vil ingenting i begyndelsen eller bare være i fred. Det er også et mål, og et dejligt et, for nu er hvert menneske, der ringer på døren, et problem."
  },
  {
   "heading": "Forskellige slags konflikter: Hvad står i vejen?",
   "body": "En konflikt i en fortælling behøver ikke at være et slagsmål. Det er alt det, der gør målet svært at nå. Her er nogle slags, prøvet af på Nadia.\n\n- **Et andet menneske:** Jo, hendes bedste veninde i bandet, sagde den forkerte dag til trommeslageren, med vilje.\n- **Hende selv:** Hun kan ikke bede om hjælp, for hun har sagt til alle, at hun har styr på det hele.\n- **Verden omkring hende:** Et band, der mangler et medlem, må ikke spille. Det står i reglerne.\n- **Naturen eller tilfældet:** På lørdag bliver det storm.\n\nDen anden kaldes en indre konflikt, for den kommer indefra. De tre andre er ydre konflikter. I skolen kan du møde dem som menneske mod menneske, menneske mod sig selv, menneske mod samfundet og menneske mod naturen.\n\nDe bedste problemer kommer ofte fra begge sider på samme tid. Nadia kunne løse problemet med Jo med en enkelt samtale, hvis hun kunne indrømme, at hun har et problem.\n\nDu behøver ikke alle fire. Vælg en udefra og en indefra, og lad dem gøre hinanden værre, så har du nok til en lang fortælling."
  },
  {
   "heading": "Konflikten er stærkere, når begge har en grund",
   "body": "Se på den første linje i listen igen. Hvorfor skulle en bedste veninde gøre sådan noget?\n\n> »Han er ikke syg,« sagde Jo. »Jeg sagde til ham, at det var næste lørdag.«\n>\n> »Hvorfor?«\n>\n> »Du har booket fire koncerter mere. Du spurgte os ikke. Jeg har eksamen, Nadia. Jeg har sagt det tre gange, og du sagde ’super’.«\n\nNu har vi to mennesker, der vil noget, som ikke kan ske på samme tid. Nadia vil spille. Jo vil gerne spørges. Ingen af dem er onde, og måske skifter vi endda side midt i scenen.\n\nFøles et skænderi i din fortælling tyndt, så skriv ned, hvad hver af dem vil have ud af det, og tjek, at du kunne forsvare dem begge. Når du kan det, begynder skænderiet at skrive sig selv.\n\nDet virker lige så godt med en tydelig skurk. Så er det bare en grund, vi forstår, men ikke accepterer."
  },
  {
   "heading": "Indsatsen: Hvad går tabt, hvis det mislykkes?",
   "body": "For at finde indsatsen spørger du »og hvad så?«, indtil det gør lidt ondt.\n\n- Bandet kommer ikke til at spille på lørdag. Og hvad så?\n- De mister deres plads, og et andet band får den. Og hvad så?\n- Jo siger, at det måske er på tide at stoppe. Og hvad så?\n- Bandet er det eneste sted, hvor Nadia ikke er nogens lillesøster.\n\nDer er den. Ingen uden for bandet ville lægge mærke til noget, og for Nadia betyder det alt.\n\nDerfor behøver indsatsen ikke at være stor. »Verden går under« er svært at føle, for det har vi aldrig set. De fleste af os har mistet et sted, hvor vi hørte til.\n\nHvis din fortælling alligevel bringer verden i fare, så giv os én lille ting i den, som vi ville savne. Et køkken, en hund, en bror, der synger falsk.\n\nOg lad os kende indsatsen tidligt. Hvis vi først i sidste kapitel finder ud af, hvad hun kunne have mistet, har vi været rolige hele bogen igennem."
  },
  {
   "heading": "Sådan hæver du indsatsen",
   "body": "At hæve indsatsen betyder, at det koster mere at fejle nu, end det gjorde for et kapitel siden. Der er flere måder at gøre det på end med en eksplosion.\n\n- **Gør det offentligt.** Nadia fortæller hele skolen, at de skal spille.\n- **Tag udvejen væk.** Bandet, der kunne have overtaget, siger nej.\n- **Lad en anden betale.** Trommeslageren er taget tidligt hjem fra sin bedstefars fødselsdag på grund af det her.\n- **Lad det koste at prøve.** Hun lyver for trommeslagerens mor, og nu har hun også en løgn at holde styr på.\n- **Tilbyd noget fristende.** Et andet band spørger, om hun vil synge med dem på lørdag, uden de andre.\n\nDen sidste er let at glemme. Det behøver ikke at blive værre. Det kan blive bedre i den forkerte retning.\n\nGiv læserne en pause mellem trinene. Hvis alt er forfærdeligt hele tiden, bliver det forfærdelige normalt. En stille scene, hvor to mennesker deler en pose kirsebær, viser os præcis, hvad der kan gå tabt."
  },
  {
   "heading": "En scene, hvor intet står på spil, og den samme scene igen",
   "body": "Her er Nadia før koncerten.\n\n> Nadia gik hen til øvelokalet og satte mikrofonerne op. Hun var nervøs. Jo kom ind, og de talte om sangene. De besluttede at spille den langsomme først. Så øvede de til klokken otte.\n\nDer er ikke noget galt med de her sætninger. Men ville nogen lægge mærke til det, hvis vi tog dem ud? Giv hende nu et mål for lige netop denne time: Hun vil have Jo til at sige, at alt er godt mellem dem igen.\n\n> Nadia havde også sat Jos mikrofon op i den rigtige højde. Jo kiggede på den og flyttede den lidt ned.\n>\n> »Jeg tænkte, at vi kunne begynde med din,« sagde Nadia. »Den langsomme.«\n>\n> »Du sagde, at ingen kan lide den langsomme.«\n>\n> »Det sagde jeg i marts.«\n>\n> Jo satte stikket i sin guitar. »Vi gør det bare, som du har planlagt,« sagde hun. »Det er din koncert.«\n\nDet er det samme rum, og de taler stadig om sangene. Men hun prøvede noget, det gik ikke, og *din koncert* er værre end noget råb.\n\nEn scene kan være lille og langsom og alligevel have alle tre. Den skal bare betyde noget for nogen i den."
  },
  {
   "heading": "Led efter konflikten mellem dine karakterer",
   "body": "Når en fortælling står stille, så se på karaktererne i stedet for handlingen. Skriv deres navne på et stykke papir, og tegn en streg mellem alle, der har noget med hinanden at gøre. Skriv på stregen, hvad det er.\n\nI Story Atlas på {{productName}}, den private plan, der følger med hver fortælling, tegner kortet over relationer det for dig. Vælg »Tilføj en relation«, tag to karakterer, og sig, hvad de er for hinanden. Der er ord som »Ven med« og »Bærer nag til«, eller du kan skrive dine egne, for eksempel *skylder en undskyldning til*. Konflikter får stiplede linjer.\n\nSe så på hele billedet.\n\n- **Der er ingen stiplede linjer.** Alle kommer godt ud af det med hinanden. Måske er det derfor, der ikke sker noget.\n- **Alle de stiplede linjer går til skurken.** Prøv lidt ballade mellem to venner.\n- **To personer har slet ingen linje.** Hvad ville der ske, hvis de var alene i en elevator?\n\nNadia og Jo har to linjer, venskab og konflikt. Det er den slags par, du skal sætte i et rum sammen."
  },
  {
   "heading": "Hvad hvis min fortælling ikke har nogen stor konflikt?",
   "body": "Nogle af de mest elskede fortællinger er stille. Et barn er hos sin bedstemor en hel sommer. To gamle mænd spiller skak. Stille fortællinger om hverdagen kaldes tit *slice of life*. Der er fortælletraditioner, der bygger på overraskelse eller kontrast og næsten ikke har brug for en kamp.\n\nEr det sådan en, du vil skrive, så skriv den. Led efter noget, der trækker blidt: et spørgsmål, en forandring på vej, en ting, som ingen nævner. Sommeren får en ende. En af de gamle mænd er begyndt at glemme reglerne, og den anden lader ham vinde.\n\nMan kan kalde det konflikt og indsats, sagt med meget lav stemme. Eller du kan glemme ordene og spørge dig selv, om du ville bladre videre. Det er den eneste prøve, læserne bruger."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder om én sætning og så tre spørgsmål. Prøv din egen først. Her er en om en dreng, der arbejder i et hotelkøkken.\n\n**Sætningen**\n\n> Sami vil lave sin egen ret til hotellets jubilæumsmiddag, men køkkenchefen har aldrig ladet ham gøre andet end at vaske gryder, og hvis det mislykkes, tager han hjem og overtager sin onkels bilværksted.\n\n**Kan vi se det lykkes eller mislykkes?** Ja. Enten forlader tallerkenen køkkenet, eller også gør den ikke.\n\n**Har den anden side en grund?** Ikke endnu. Så her er den: Køkkenchefen lod engang en begynder lave maden, og en gæst blev meget syg. Hun har aldrig fortalt nogen, hvorfor hun er så streng.\n\n**Og hvad så?** Bilværkstedet er ikke forfærdeligt. Onklen er venlig, og det gør det sværere. Hvis Sami tager tilbage, bliver ingen vrede. De holder bare op med at spørge ham om madlavningen.\n\n**Et trin højere:** Onklen har bestilt bord til middagen.\n\nDen sidste linje tog ti sekunder, og nu sidder der et menneske i spisesalen, som Sami ikke kan holde ud at skuffe. Måske er det den scene, du skal skrive først."
  }
 ],
 "example": {
  "title": "Anne fra Grønnebakken",
  "author": "L. M. Montgomery",
  "text": "Læs kapitel 3 og så kapitel 6. I det første finder Anne ud af, at hun ikke er ønsket. I det andet skal Marilla beslutte sig. Led efter det øjeblik, hvor indsatsen går fra at være et sted til at være et menneske, og læg mærke til, hvis konflikt det er på det tidspunkt. Marilla har sin egen, og du kan se den, før hun siger et ord.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Én sætning, tre spørgsmål",
  "text": "Skriv denne sætning færdig til din fortælling: *Nogen vil noget, men noget står i vejen, og hvis det mislykkes, sker der det her.*\n\nStil så tre spørgsmål, og skriv en linje til hvert.\n\n- Kan vi se det lykkes eller mislykkes?\n- Har den anden side en grund?\n- Og hvad så? Spørg, indtil det gør lidt ondt.\n\nHæv til sidst indsatsen med ét trin, uden at nogen kommer til skade.\n\nNår du begynder på en fortælling på {{productName}}, spørger det første felt, hvem den handler om, og hvad der sker. Der passer din sætning.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Mål, konflikt og indsats i en fortælling, med eksempler",
  "description": "Hvad er mål, konflikt og indsats i en fortælling? Se alle tre i en klassiker, indre og ydre konflikt og fem måder at hæve indsatsen på.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Ziel, Konflikt, Einsatz: Was jede Geschichte braucht
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'de', $json${
 "title": "Ziel, Konflikt, Einsatz: Was jede Geschichte braucht",
 "summary": "Mach aus einer vagen Idee eine Geschichte: mit drei Fragen, einem Vorher und Nachher und einer Szene, die alles drei hat.",
 "subtitle": "Was deine Figur will, was sie aufhält und was sie verliert, wenn es schiefgeht, mit einer Geschichte, Schritt für Schritt gebaut.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "Das Ziel ist, was eine Figur will. Der Konflikt ist, was sie aufhält. Der Einsatz ist, was sie verliert, wenn es schiefgeht. Wer beim Lesen alles drei spürt, blättert um, weil man wissen will, wie es ausgeht.\n\nDu kannst alles drei in einen Satz packen: *Jemand will etwas, aber etwas ist im Weg, und wenn es schiefgeht, passiert das hier.*\n\nDas sieht aus wie eine Formel, und an einem Tag, an dem nichts klappt, darfst du es auch so benutzen. Meistens ist es eher eine Taschenlampe. Wenn sich eine Geschichte zäh anfühlt und du nicht weißt, warum, versteckt sich fast immer eins der drei, und so findest du es.",
 "steps": [
  {
   "heading": "Ziel, Konflikt und Einsatz in einer berühmten Geschichte",
   "body": "In [*Anne auf Green Gables*](/s/anne-of-green-gables-agiggc) von L. M. Montgomery bitten Matthew und Marilla Cuthbert ein Waisenhaus um einen Jungen, der auf dem Hof hilft. Aus Versehen bekommen sie Anne, die elf ist und ihr Herz schon auf dem Weg vom Bahnhof an diesen Ort verloren hat.\n\n> „Ihr wollt mich nicht!“, rief sie. „Ihr wollt mich nicht, weil ich kein Junge bin! Ich hätte es mir denken können. Mich hat noch nie jemand gewollt.“\n\n- **Ihr Ziel:** bleiben dürfen.\n- **Der Konflikt:** Sie brauchen einen Jungen, und Marilla hat beschlossen, sie zurückzuschicken.\n- **Der Einsatz:** zuerst das Waisenhaus. Drei Kapitel später dann etwas Schlimmeres. Mrs. Blewett würde sie nehmen, und die will ein Mädchen, das hart arbeitet und wenig kostet.\n\nNiemand ist in Lebensgefahr, und niemand wird gejagt. Trotzdem kann man das Buch kaum weglegen, wenn Mrs. Blewett Anne „von Kopf bis Fuß“ mustert. Wir wissen, was Anne will, wir wissen, wer Nein sagen kann, und wir haben gerade gesehen, was dann passiert."
  },
  {
   "heading": "Das Ziel: etwas, das man bekommen kann oder nicht",
   "body": "Das Ziel einer Figur sollte etwas sein, das wir gelingen oder scheitern sehen können.\n\n- *Nadia will Musikerin werden.* Wir können nicht sagen, wann sie es geschafft hat.\n- *Nadia will, dass ihre Band am Samstag beim Sommerkonzert spielt.* Jetzt gibt es einen Tag, einen Ort und einen Moment, in dem wir es wissen.\n\nHinter dem sichtbaren Ziel steckt fast immer ein leiseres. Nadias Schwester war in einer Band, von der alle heute noch reden, und Nadia wäre gern mehr als die kleine Schwester. Sie will das Konzert. Sie muss aufhören, sich zu vergleichen.\n\nDas zweite Ziel musst du uns nicht verraten. Zeig es uns, wenn sie das alte Plakat ein bisschen zu lange ansieht.\n\nManche Figuren wollen am Anfang gar nichts oder nur ihre Ruhe. Auch das ist ein Ziel, und ein herrliches, denn jetzt ist jeder Mensch, der klingelt, ein Problem."
  },
  {
   "heading": "Arten von Konflikten: Was steht im Weg?",
   "body": "Ein Konflikt in einer Geschichte muss kein Kampf sein. Es ist alles, was das Ziel schwer macht. Hier sind ein paar Arten, ausprobiert an Nadia.\n\n- **Ein anderer Mensch:** Jo, ihre beste Freundin in der Band, hat dem Schlagzeuger den falschen Tag gesagt, mit Absicht.\n- **Sie selbst:** Sie kann nicht um Hilfe bitten, weil sie allen erzählt hat, dass sie alles im Griff hat.\n- **Die Welt um sie herum:** Eine Band, bei der jemand fehlt, darf nicht spielen. So steht es in den Regeln.\n- **Die Natur oder der Zufall:** Am Samstag gibt es Sturm.\n\nDas zweite heißt innerer Konflikt, weil es von innen kommt. Die anderen drei sind äußere Konflikte. In der Schule begegnen sie dir vielleicht als Mensch gegen Mensch, Mensch gegen sich selbst, Mensch gegen Gesellschaft und Mensch gegen Natur.\n\nDer beste Ärger kommt oft von beiden Seiten zugleich. Nadia könnte das Problem mit Jo in einem einzigen Gespräch lösen, wenn sie zugeben könnte, dass sie ein Problem hat.\n\nDu brauchst nicht alle vier. Nimm einen Konflikt von außen und einen von innen, lass sie einander verschlimmern, und du hast genug für eine lange Geschichte."
  },
  {
   "heading": "Stärker wird der Konflikt, wenn beide einen Grund haben",
   "body": "Sieh dir die erste Zeile der Liste noch einmal an. Warum sollte eine beste Freundin so etwas tun?\n\n> „Er ist nicht krank“, sagte Jo. „Ich habe ihm gesagt, es ist nächste Woche Samstag.“\n>\n> „Warum?“\n>\n> „Du hast vier weitere Konzerte zugesagt. Uns hast du nicht gefragt. Ich habe Prüfungen, Nadia. Ich habe es dir dreimal gesagt, und du hast ‚super‘ gesagt.“\n\nJetzt haben wir zwei Menschen, deren Wünsche nicht beide in Erfüllung gehen können. Nadia will spielen. Jo will gefragt werden. Keine von beiden ist böse, und vielleicht wechseln wir mitten in der Szene sogar die Seite.\n\nWenn ein Streit in deiner Geschichte dünn wirkt, schreib auf, was jede Person darin will, und prüf, ob du beide verteidigen könntest. Wenn du das kannst, schreibt sich der Streit fast von allein.\n\nDas klappt genauso gut mit einem klaren Bösewicht. Dann ist es eben ein Grund, den wir verstehen, aber nicht hinnehmen."
  },
  {
   "heading": "Der Einsatz: Was geht verloren, wenn es schiefgeht?",
   "body": "Um den Einsatz zu finden, frag „Na und?“, bis es ein bisschen wehtut.\n\n- Die Band spielt am Samstag nicht. Na und?\n- Sie verlieren ihren Platz, und eine andere Band bekommt ihn. Na und?\n- Jo sagt, dass es vielleicht Zeit ist, aufzuhören. Na und?\n- Die Band ist der einzige Ort, an dem Nadia nicht die kleine Schwester von jemandem ist.\n\nDa ist er. Außerhalb der Band würde es niemand merken, und für Nadia ist es alles.\n\nDeshalb muss der Einsatz nicht groß sein. „Die Welt geht unter“ ist schwer zu fühlen, weil wir es noch nie gesehen haben. Aber die meisten von uns haben schon einmal einen Ort verloren, an den sie gehörten.\n\nWenn in deiner Geschichte doch die Welt in Gefahr ist, gib uns eine kleine Sache darin, die uns fehlen würde. Eine Küche, einen Hund, einen Bruder, der schief singt.\n\nUnd verrate uns den Einsatz früh. Wenn wir erst im letzten Kapitel erfahren, was sie hätte verlieren können, waren wir das ganze Buch lang entspannt."
  },
  {
   "heading": "So erhöhst du den Einsatz",
   "body": "Den Einsatz erhöhen heißt: Scheitern kostet jetzt mehr als noch ein Kapitel zuvor. Dafür braucht es nicht unbedingt eine Explosion.\n\n- **Mach es öffentlich.** Nadia erzählt der ganzen Schule, dass sie spielen.\n- **Nimm den Ausweg weg.** Die Band, die hätte einspringen können, sagt Nein.\n- **Lass jemand anderen bezahlen.** Der Schlagzeuger ist dafür früher vom Geburtstag seines Opas nach Hause gekommen.\n- **Lass schon den Versuch etwas kosten.** Sie belügt die Mutter des Schlagzeugers und muss sich jetzt auch noch um eine Lüge kümmern.\n- **Biete etwas Verlockendes an.** Eine andere Band fragt, ob sie am Samstag bei ihnen singen will, ohne die anderen.\n\nDas letzte vergisst man leicht. Es muss nicht schlimmer werden. Es kann auch in die falsche Richtung besser werden.\n\nGönn uns zwischen den Schritten eine Pause. Wenn immer alles furchtbar ist, wird furchtbar normal. Eine ruhige Szene, in der sich zwei Leute eine Tüte Kirschen teilen, zeigt genau, was verloren gehen könnte."
  },
  {
   "heading": "Eine Szene, in der nichts auf dem Spiel steht, und dieselbe noch einmal",
   "body": "Hier ist Nadia vor dem Konzert.\n\n> Nadia ging in den Proberaum und baute die Mikrofone auf. Sie war nervös. Jo kam herein, und sie redeten über die Songs. Sie beschlossen, den langsamen zuerst zu spielen. Dann probten sie bis acht.\n\nAn diesen Sätzen ist nichts falsch. Aber würde es jemand merken, wenn wir sie streichen? Gib ihr jetzt ein Ziel für diese eine Stunde: Sie will von Jo hören, dass zwischen ihnen wieder alles gut ist.\n\n> Nadia hatte auch Jos Mikrofon aufgebaut, in der richtigen Höhe. Jo sah es an und schob es ein Stück runter.\n>\n> „Ich dachte, wir fangen mit deinem an“, sagte Nadia. „Mit dem langsamen.“\n>\n> „Du hast gesagt, den langsamen mag keiner.“\n>\n> „Das war im März.“\n>\n> Jo steckte das Kabel in ihre Gitarre. „Wir machen es besser so, wie du es geplant hast“, sagte sie. „Ist ja dein Konzert.“\n\nEs ist derselbe Raum, und sie reden immer noch über die Songs. Aber Nadia hat etwas versucht, es hat nicht geklappt, und *dein Konzert* ist schlimmer als jedes Schreien.\n\nEine Szene kann klein und langsam sein und trotzdem alles drei haben. Sie muss nur jemandem darin etwas bedeuten."
  },
  {
   "heading": "Such den Konflikt zwischen deinen Figuren",
   "body": "Wenn eine Geschichte stillsteht, sieh dir die Figuren an und nicht die Handlung. Schreib ihre Namen auf ein Blatt und zieh eine Linie zwischen allen, die etwas miteinander zu tun haben. Schreib an die Linie, was es ist.\n\nIm Story Atlas auf {{productName}}, dem privaten Plan, der zu jeder Geschichte gehört, zeichnet dir das die Beziehungskarte. Wähl „Beziehung hinzufügen“, nimm zwei Figuren und sag, was sie füreinander sind. Es gibt Wörter wie „Befreundet mit“ und „Hegt Groll gegen“, oder du schreibst eigene, zum Beispiel *schuldet eine Entschuldigung*. Konflikte sind gestrichelt.\n\nDann sieh dir das ganze Bild an.\n\n- **Es gibt keine gestrichelten Linien.** Alle verstehen sich. Vielleicht passiert deshalb nichts.\n- **Alle gestrichelten Linien führen zum Bösewicht.** Probier es mal mit Ärger zwischen zwei Freunden.\n- **Zwei Leute haben gar keine Linie.** Was würde passieren, wenn sie allein in einem Aufzug wären?\n\nNadia und Jo haben zwei Linien, Freundschaft und Konflikt. Solche Paare gehören zusammen in ein Zimmer."
  },
  {
   "heading": "Und wenn meine Geschichte keinen großen Konflikt hat?",
   "body": "Einige der beliebtesten Geschichten sind still. Ein Kind verbringt einen Sommer bei der Großmutter. Zwei alte Männer spielen Schach. Stille Geschichten über den Alltag heißen oft *Slice of Life*. Es gibt Erzähltraditionen, die auf Überraschung oder Gegensatz beruhen und kaum einen Kampf brauchen.\n\nWenn du so etwas schreiben willst, schreib es. Such nach etwas, das sanft zieht: einer Frage, einer Veränderung, die kommt, einer Sache, die niemand erwähnt. Der Sommer wird enden. Einer der alten Männer vergisst allmählich die Regeln, und der andere lässt ihn gewinnen.\n\nDu könntest das Konflikt und Einsatz nennen, sehr leise ausgesprochen. Oder du vergisst die Wörter und fragst dich, ob du umblättern würdest. Einen anderen Test macht beim Lesen niemand."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "Die Übung unten verlangt einen Satz und dann drei Fragen. Probier zuerst deinen eigenen. Hier geht es um einen Jungen, der in einer Hotelküche arbeitet.\n\n**Der Satz**\n\n> Sami will für das Jubiläumsessen des Hotels ein eigenes Gericht kochen, aber die Küchenchefin hat ihn nie mehr machen lassen als Töpfe spülen, und wenn er scheitert, fährt er nach Hause und übernimmt die Autowerkstatt seines Onkels.\n\n**Könnten wir es gelingen oder scheitern sehen?** Ja. Entweder verlässt der Teller die Küche oder nicht.\n\n**Hat die andere Seite einen Grund?** Noch nicht. Also bitte: Die Küchenchefin hat einmal einen Anfänger kochen lassen, und ein Gast wurde sehr krank. Sie hat nie jemandem erzählt, warum sie so streng ist.\n\n**Na und?** Die Werkstatt ist nicht furchtbar. Der Onkel ist nett, und das macht es schwerer. Wenn Sami zurückgeht, ist niemand böse. Sie fragen ihn nur nicht mehr nach dem Kochen.\n\n**Einen Schritt höher:** Der Onkel hat für das Essen einen Tisch bestellt.\n\nDie letzte Zeile hat zehn Sekunden gedauert, und jetzt sitzt da jemand, den Sami auf keinen Fall enttäuschen will. Vielleicht ist das die Szene, die du zuerst schreibst."
  }
 ],
 "example": {
  "title": "Anne auf Green Gables",
  "author": "L. M. Montgomery",
  "text": "Lies Kapitel 3 und dann Kapitel 6. Im ersten erfährt Anne, dass man sie nicht will. Im zweiten muss sich Marilla entscheiden. Such den Moment, in dem aus dem Einsatz ein Mensch wird statt ein Ort, und achte darauf, wessen Konflikt es dann ist. Marilla hat ihren eigenen, und du siehst ihn, bevor sie ein Wort sagt.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Ein Satz, drei Fragen",
  "text": "Schreib diesen Satz für deine Geschichte zu Ende: *Jemand will etwas, aber etwas ist im Weg, und wenn es schiefgeht, passiert das hier.*\n\nStell dann drei Fragen und schreib zu jeder eine Zeile.\n\n- Könnten wir es gelingen oder scheitern sehen?\n- Hat die andere Seite einen Grund?\n- Na und? Frag, bis es ein bisschen wehtut.\n\nErhöh zum Schluss den Einsatz um einen Schritt, ohne dass jemand verletzt wird.\n\nWenn du auf {{productName}} eine Geschichte anfängst, fragt das erste Feld, um wen es geht und was passiert. Da passt dein Satz hinein.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Ziel, Konflikt und Einsatz in einer Geschichte, mit Beispielen",
  "description": "Was sind Ziel, Konflikt und Einsatz? Alles drei an einem Klassiker gezeigt, mit innerem und äußerem Konflikt und fünf Wegen zu mehr Spannung.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: But, conflit et enjeu : ce qu’il faut à chaque histoire
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'fr', $json${
 "title": "But, conflit et enjeu : ce qu’il faut à chaque histoire",
 "summary": "Transforme une idée vague en histoire avec trois questions, un avant et un après, et une scène où les trois sont là.",
 "subtitle": "Ce que veut ton personnage, ce qui l’arrête et ce qu’il perd s’il échoue, avec une histoire construite étape par étape.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "Le but, c’est ce que veut un personnage. Le conflit, c’est ce qui l’arrête. L’enjeu, c’est ce qu’il perd s’il échoue. Quand on sent les trois en lisant, on tourne la page, parce qu’on veut savoir comment ça finit.\n\nTu peux écrire les trois en une seule phrase : *Quelqu’un veut quelque chose, mais il y a un obstacle, et en cas d’échec, voici ce qui arrive.*\n\nÇa ressemble à une formule, et tu peux t’en servir comme d’une formule un jour où rien ne marche. Le plus souvent, c’est plutôt une lampe de poche. Quand une histoire te semble lente sans que tu saches pourquoi, l’un des trois se cache presque toujours, et voici comment le trouver.",
 "steps": [
  {
   "heading": "But, conflit et enjeu dans une histoire célèbre",
   "body": "Dans [*Anne… la maison aux pignons verts*](/s/anne-of-green-gables-agiggc) de L. M. Montgomery, Matthew et Marilla Cuthbert demandent à un orphelinat un garçon pour aider à la ferme. Par erreur, on leur envoie Anne, qui a onze ans et qui est déjà tombée amoureuse de l’endroit sur le chemin de la gare.\n\n> « Vous ne voulez pas de moi ! s’écria-t-elle. Vous ne voulez pas de moi parce que je ne suis pas un garçon ! J’aurais dû m’y attendre. Personne n’a jamais voulu de moi. »\n\n- **Son but :** rester.\n- **Le conflit :** il leur faut un garçon, et Marilla a décidé de la renvoyer.\n- **L’enjeu :** d’abord, l’orphelinat. Puis, trois chapitres plus loin, quelque chose de pire. Mrs. Blewett serait prête à la prendre, et elle veut une fille qui travaille dur et coûte peu.\n\nPersonne ne risque de mourir, et personne ne poursuit personne. Pourtant, quand Mrs. Blewett examine Anne « de la tête aux pieds », on a du mal à poser le livre. On sait ce que veut Anne, on sait qui peut dire non, et on vient de rencontrer ce qui arrive dans ce cas."
  },
  {
   "heading": "Le but : quelque chose qu’on peut obtenir ou non",
   "body": "Le but d’un personnage doit être une chose qu’on peut voir réussir, ou voir échouer.\n\n- *Nadia veut être musicienne.* On ne peut pas dire quand elle y est arrivée.\n- *Nadia veut que son groupe joue au concert d’été samedi.* Maintenant, il y a un jour, un lieu et un moment où on saura.\n\nDerrière le but visible, il y en a presque toujours un autre, plus discret. La sœur de Nadia était dans un groupe dont tout le monde parle encore, et Nadia aimerait être autre chose que la petite sœur. Elle veut le concert. Ce qu’il lui faut, c’est arrêter de se comparer.\n\nPas besoin de nous dire le second. Laisse-nous le voir quand elle regarde la vieille affiche un peu trop longtemps.\n\nCertains personnages ne veulent rien au début, ou veulent juste qu’on les laisse tranquilles. C’est aussi un but, et un très joli, parce que chaque personne qui sonne à la porte devient un problème."
  },
  {
   "heading": "Les types de conflit : qu’est-ce qui fait obstacle ?",
   "body": "Dans une histoire, un conflit n’est pas forcément une bagarre. C’est tout ce qui rend le but difficile à atteindre. En voici quelques types, essayés sur Nadia.\n\n- **Une autre personne :** Jo, sa meilleure amie dans le groupe, a donné le mauvais jour au batteur, exprès.\n- **Elle-même :** elle n’arrive pas à demander de l’aide, parce qu’elle a dit à tout le monde qu’elle maîtrisait la situation.\n- **Le monde autour d’elle :** un groupe à qui il manque un membre ne peut pas jouer. C’est écrit dans le règlement.\n- **La nature ou le hasard :** samedi, il y aura une tempête.\n\nLe deuxième s’appelle un conflit intérieur, parce qu’il vient du dedans. Les trois autres sont des conflits extérieurs. En classe, tu les croiseras peut-être sous d’autres noms : l’être humain contre un autre, contre lui-même, contre la société et contre la nature.\n\nLes meilleurs ennuis viennent souvent des deux côtés à la fois. Nadia pourrait régler le problème avec Jo en une seule conversation, si elle arrivait à avouer qu’elle a un problème.\n\nTu n’as pas besoin des quatre. Choisis-en un du dehors et un du dedans, laisse-les s’aggraver l’un l’autre, et tu as de quoi écrire une longue histoire."
  },
  {
   "heading": "Le conflit est plus fort quand chacun a ses raisons",
   "body": "Relis la première ligne de cette liste. Pourquoi une meilleure amie ferait-elle ça ?\n\n> — Il n’est pas malade, dit Jo. Je lui ai dit que c’était samedi de la semaine prochaine.\n>\n> — Pourquoi ?\n>\n> — Tu as accepté quatre autres concerts. Tu ne nous as rien demandé. J’ai des examens, Nadia. Je te l’ai dit trois fois, et tu as répondu « super ».\n\nMaintenant, on a deux personnes qui veulent des choses impossibles à avoir en même temps. Nadia veut jouer. Jo veut qu’on lui demande son avis. Aucune des deux n’est méchante, et on pourrait même changer de camp au milieu de la scène.\n\nSi une dispute de ton histoire te semble un peu mince, note ce que chaque personne veut y gagner, et vérifie que tu pourrais défendre l’une comme l’autre. Quand c’est le cas, la dispute commence à s’écrire toute seule.\n\nÇa marche aussi bien avec un vrai méchant. Sa raison à lui, on la comprend sans l’accepter."
  },
  {
   "heading": "L’enjeu : qu’est-ce qu’on perd en cas d’échec ?",
   "body": "Pour trouver l’enjeu, demande « et alors ? » jusqu’à ce que ça fasse un peu mal.\n\n- Le groupe ne joue pas samedi. Et alors ?\n- Il perd sa place, et un autre groupe la prend. Et alors ?\n- Jo dit qu’il est peut-être temps d’arrêter. Et alors ?\n- Le groupe est le seul endroit où Nadia n’est pas la petite sœur de quelqu’un.\n\nLe voilà. En dehors du groupe, personne ne remarquerait rien, et pour Nadia, ça représente tout.\n\nC’est pour ça que l’enjeu n’a pas besoin d’être énorme. « Le monde va disparaître », c’est difficile à ressentir, parce qu’on ne l’a jamais vu. Un endroit où on était chez soi et qu’on a perdu, la plupart d’entre nous connaissent.\n\nSi ton histoire met quand même le monde en danger, donne-nous une petite chose de ce monde qui nous manquerait. Une cuisine, un chien, un frère qui chante faux.\n\nEt fais-nous connaître l’enjeu tôt. Si on apprend au dernier chapitre ce qu’elle aurait pu perdre, on aura été tranquille pendant tout le livre."
  },
  {
   "heading": "Comment faire monter l’enjeu",
   "body": "Faire monter l’enjeu, ça veut dire qu’un échec coûte plus cher maintenant qu’il y a un chapitre. Pour ça, il n’y a pas que les explosions.\n\n- **Rends la chose publique.** Nadia annonce à tout le lycée que le groupe va jouer.\n- **Supprime la porte de sortie.** Le groupe qui aurait pu les remplacer dit non.\n- **Fais payer quelqu’un d’autre.** Le batteur est rentré plus tôt de l’anniversaire de son grand-père pour ça.\n- **Fais-lui payer ses efforts.** Elle ment à la mère du batteur, et maintenant, elle a aussi un mensonge à surveiller.\n- **Propose quelque chose de tentant.** Un autre groupe lui demande de chanter avec eux samedi, sans les siens.\n\nLa dernière idée s’oublie facilement. Les choses ne doivent pas forcément empirer. Elles peuvent s’améliorer dans la mauvaise direction.\n\nEntre deux étapes, laisse-nous souffler. Si tout est terrible tout le temps, le terrible devient normal. Une scène calme où deux personnes partagent un sachet de cerises nous montre exactement ce qu’on pourrait perdre."
  },
  {
   "heading": "Une scène sans enjeu, puis la même scène",
   "body": "Voici Nadia avant le concert.\n\n> Nadia alla à la salle de répétition et installa les micros. Elle était nerveuse. Jo arriva et elles parlèrent des chansons. Elles décidèrent de jouer la lente en premier. Puis elles répétèrent jusqu’à huit heures.\n\nCes phrases n’ont rien de mauvais. Mais si on les enlevait, est-ce que quelqu’un s’en apercevrait ? Donne-lui maintenant un but pour cette heure-là : elle veut que Jo lui dise que tout va de nouveau bien entre elles.\n\n> Nadia avait aussi installé le micro de Jo, à la bonne hauteur. Jo le regarda et le descendit un peu.\n>\n> — Je me suis dit qu’on pourrait commencer par la tienne, dit Nadia. La lente.\n>\n> — Tu as dit que personne n’aimait la lente.\n>\n> — J’ai dit ça en mars.\n>\n> Jo brancha sa guitare.\n>\n> — On n’a qu’à faire comme tu l’as prévu, dit-elle. C’est ton concert.\n\nC’est la même salle, et elles parlent toujours des chansons. Mais Nadia a tenté quelque chose, ça n’a pas marché, et *ton concert* est pire que n’importe quel cri.\n\nUne scène peut être petite et lente et avoir quand même les trois. Il suffit qu’elle compte pour quelqu’un."
  },
  {
   "heading": "Cherche le conflit entre tes personnages",
   "body": "Quand une histoire n’avance plus, regarde les personnages plutôt que l’intrigue. Écris leurs noms sur une feuille et trace une ligne entre tous ceux qui ont quelque chose à voir ensemble. Sur la ligne, écris quoi.\n\nDans le Story Atlas de {{productName}}, le plan privé qui accompagne chaque histoire, la carte des relations dessine tout ça pour toi. Choisis « Ajouter une relation », prends deux personnages et dis ce qu’ils sont l’un pour l’autre. Il y a des mots tout prêts, comme « Ami ou amie de » et « En veut à », ou tu écris les tiens, par exemple *doit des excuses à*. Les lignes de conflit sont en pointillés.\n\nEnsuite, regarde l’ensemble.\n\n- **Il n’y a aucune ligne en pointillés.** Tout le monde s’entend bien. C’est peut-être pour ça qu’il ne se passe rien.\n- **Toutes les lignes en pointillés mènent au méchant.** Essaie un peu de tension entre deux amis.\n- **Deux personnes n’ont aucune ligne.** Que se passerait-il si elles se retrouvaient seules dans un ascenseur ?\n\nNadia et Jo ont deux lignes, l’amitié et le conflit. Ce sont ces duos-là qu’il faut mettre dans une même pièce."
  },
  {
   "heading": "Et si mon histoire n’a pas de grand conflit ?",
   "body": "Certaines des histoires les plus aimées sont calmes. Un enfant passe l’été chez sa grand-mère. Deux vieux messieurs jouent aux échecs. Les histoires calmes sur la vie de tous les jours s’appellent souvent *tranches de vie*. Il existe des traditions de récit bâties sur la surprise ou le contraste, qui se passent presque de tout affrontement.\n\nSi c’est ça que tu veux écrire, écris-le. Cherche une chose qui tire doucement : une question, un changement qui approche, un sujet que personne n’aborde. L’été finira. L’un des deux vieux messieurs commence à oublier les règles, et l’autre le laisse gagner.\n\nOn pourrait appeler ça un conflit et un enjeu, dits à voix très basse. Ou tu peux oublier les mots et te demander si toi, tu tournerais la page. C’est le seul test qu’on fait en lisant."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous demande une phrase, puis trois questions. Essaie d’abord la tienne. En voici une sur un garçon qui travaille dans la cuisine d’un hôtel.\n\n**La phrase**\n\n> Sami veut préparer un plat à lui pour le dîner d’anniversaire de l’hôtel, mais la cheffe ne l’a jamais laissé faire autre chose que laver les casseroles, et s’il échoue, il rentrera chez lui et reprendra le garage de son oncle.\n\n**Est-ce qu’on pourrait voir ça réussir ou échouer ?** Oui. Soit l’assiette sort de la cuisine, soit elle n’en sort pas.\n\n**Est-ce que l’autre côté a une raison ?** Pas encore. Alors la voici : la cheffe a laissé un jour quelqu’un qui débutait faire la cuisine, et un client est tombé très malade. Elle n’a jamais dit à personne pourquoi elle est si sévère.\n\n**Et alors ?** Le garage n’a rien de terrible. Son oncle est gentil, et ça rend les choses plus difficiles. Si Sami y retourne, personne ne lui en voudra. On arrêtera juste de lui poser des questions sur la cuisine.\n\n**Un cran plus haut :** son oncle a réservé une table pour le dîner.\n\nCette dernière ligne a pris dix secondes, et maintenant, il y a dans la salle une personne que Sami ne supporterait pas de décevoir. C’est peut-être la première scène à écrire."
  }
 ],
 "example": {
  "title": "Anne… la maison aux pignons verts",
  "author": "L. M. Montgomery",
  "text": "Lis le chapitre 3, puis le chapitre 6. Dans le premier, Anne apprend qu’on ne veut pas d’elle. Dans le second, Marilla doit se décider. Cherche le moment où l’enjeu n’est plus un lieu mais une personne, et regarde à qui appartient alors le conflit. Marilla a le sien, et on le voit avant qu’elle dise un mot.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Une phrase, trois questions",
  "text": "Complète cette phrase pour ton histoire : *Quelqu’un veut quelque chose, mais il y a un obstacle, et en cas d’échec, voici ce qui arrive.*\n\nPose ensuite trois questions et écris une ligne pour chacune.\n\n- Est-ce qu’on pourrait voir ça réussir ou échouer ?\n- Est-ce que l’autre côté a une raison ?\n- Et alors ? Demande-le jusqu’à ce que ça fasse un peu mal.\n\nPour finir, fais monter l’enjeu d’un cran sans que personne soit blessé.\n\nQuand tu commences une histoire sur {{productName}}, la première case demande de qui elle parle et ce qui se passe. Ta phrase y a sa place.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "But, conflit et enjeu dans une histoire, avec des exemples",
  "description": "Que sont le but, le conflit et l’enjeu d’une histoire ? Les trois dans un classique, le conflit intérieur et extérieur, et cinq façons de faire monter l’enjeu.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Objetivo, conflicto y qué está en juego: lo que toda historia necesita
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'es', $json${
 "title": "Objetivo, conflicto y qué está en juego: lo que toda historia necesita",
 "summary": "Convierte una idea vaga en una historia con tres preguntas, un antes y un después, y una escena que lo tiene todo.",
 "subtitle": "Qué quiere tu personaje, qué se lo impide y qué pierde si fracasa, con una historia construida paso a paso.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "El objetivo es lo que quiere un personaje. El conflicto es lo que se lo impide. Lo que está en juego es lo que pierde si fracasa. Cuando al leer se sienten las tres cosas, pasamos la página, porque queremos saber cómo acaba.\n\nPuedes escribir las tres en una sola frase: *Alguien quiere algo, pero hay algo que se lo impide y, si fracasa, pasa esto.*\n\nParece una fórmula, y puedes usarla como tal un día en que nada funcione. Casi siempre es más bien una linterna. Cuando una historia se siente lenta y no sabes por qué, suele haber una de las tres escondida, y así se encuentra.",
 "steps": [
  {
   "heading": "Objetivo, conflicto y qué está en juego en una historia famosa",
   "body": "En [*Ana de las Tejas Verdes*](/s/anne-of-green-gables-agiggc), de L. M. Montgomery, Matthew y Marilla Cuthbert le piden a un orfanato un chico que ayude en la granja. Por error les llega Ana, que tiene once años y ya se ha enamorado del lugar en el camino desde la estación.\n\n> “¡No me quieren!”, exclamó. “¡No me quieren porque no soy un chico! Tendría que habérmelo imaginado. Nadie me ha querido nunca.”\n\n- **Su objetivo:** quedarse.\n- **El conflicto:** necesitan un chico, y Marilla ha decidido devolverla.\n- **Lo que está en juego:** al principio, el orfanato. Después, tres capítulos más adelante, algo peor. Mrs. Blewett se la llevaría, y lo que busca es una chica que trabaje mucho y cueste poco.\n\nNadie está en peligro de muerte y nadie persigue a nadie. Aun así, cuando Mrs. Blewett mira a Ana “de la cabeza a los pies”, cuesta dejar el libro. Sabemos qué quiere Ana, sabemos quién puede decir que no y acabamos de conocer lo que pasa entonces."
  },
  {
   "heading": "El objetivo: algo que se pueda conseguir o no",
   "body": "El objetivo de un personaje debería ser algo que podamos ver cumplirse o fracasar.\n\n- *Nadia quiere dedicarse a la música.* No podemos decir cuándo lo ha logrado.\n- *Nadia quiere que su grupo toque en el concierto de verano del sábado.* Ahora hay un día, un lugar y un momento en que lo sabremos.\n\nDetrás del objetivo visible hay casi siempre otro más callado. La hermana de Nadia estuvo en un grupo del que todo el mundo sigue hablando, y a Nadia le gustaría ser algo más que la hermana pequeña. Quiere el concierto. Lo que necesita es dejar de compararse.\n\nEl segundo no hace falta que nos lo cuentes. Deja que lo veamos cuando mira el viejo cartel un poco más de la cuenta.\n\nHay personajes que al principio no quieren nada, o solo quieren que los dejen en paz. Eso también es un objetivo, y uno precioso, porque ahora cada persona que toca el timbre es un problema."
  },
  {
   "heading": "Tipos de conflicto: ¿qué se interpone?",
   "body": "En una historia, el conflicto no tiene por qué ser una pelea. Es cualquier cosa que haga difícil el objetivo. Aquí van algunos tipos, probados con Nadia.\n\n- **Otra persona:** Jo, su mejor amiga del grupo, le dijo al baterista un día equivocado, a propósito.\n- **Ella misma:** no es capaz de pedir ayuda, porque le ha dicho a todo el mundo que lo tiene todo controlado.\n- **El mundo que la rodea:** un grupo al que le falta alguien no puede tocar. Lo dicen las normas.\n- **La naturaleza o el azar:** el sábado habrá tormenta.\n\nEl segundo se llama conflicto interno, porque viene de dentro. Los otros tres son conflictos externos. En clase quizá los veas como persona contra persona, persona contra sí misma, persona contra la sociedad y persona contra la naturaleza.\n\nLos mejores problemas suelen venir de los dos lados a la vez. Nadia podría resolver lo de Jo con una sola conversación, si fuera capaz de admitir que tiene un problema.\n\nNo necesitas los cuatro. Elige uno de fuera y uno de dentro, deja que se empeoren el uno al otro y tendrás suficiente para una historia larga."
  },
  {
   "heading": "El conflicto es más fuerte cuando las dos partes tienen un motivo",
   "body": "Vuelve a mirar la primera línea de esa lista. ¿Por qué haría algo así una mejor amiga?\n\n> —No está enfermo —dijo Jo—. Le dije que era el sábado de la semana que viene.\n>\n> —¿Por qué?\n>\n> —Has aceptado cuatro conciertos más. No nos preguntaste. Tengo exámenes, Nadia. Te lo dije tres veces, y tú dijiste “genial”.\n\nAhora tenemos a dos personas que quieren cosas que no pueden pasar a la vez. Nadia quiere tocar. Jo quiere que le pregunten. Ninguna de las dos es mala, y puede que hasta cambiemos de bando a media escena.\n\nSi una discusión de tu historia parece floja, apunta qué quiere cada persona en ella y comprueba que podrías defender a cualquiera de las dos. Cuando puedas, la discusión empezará a escribirse sola.\n\nFunciona igual de bien con un villano claro. El suyo es solo un motivo que entendemos y no aceptamos."
  },
  {
   "heading": "Qué está en juego: ¿qué se pierde si sale mal?",
   "body": "Para saber qué está en juego, pregunta “¿y qué?” hasta que duela un poco.\n\n- El grupo no toca el sábado. ¿Y qué?\n- Pierden su sitio y se lo dan a otro grupo. ¿Y qué?\n- Jo dice que quizá sea hora de dejarlo. ¿Y qué?\n- El grupo es el único lugar donde Nadia no es la hermana pequeña de alguien.\n\nAhí está. Fuera del grupo nadie notaría nada, y para Nadia lo es todo.\n\nPor eso no hace falta que esté en juego algo enorme. “Se acaba el mundo” es difícil de sentir, porque no lo hemos visto nunca. En cambio, casi todos hemos perdido un lugar que sentíamos nuestro.\n\nSi tu historia sí pone el mundo en peligro, danos una cosa pequeña de ese mundo que extrañaríamos. Una cocina, un perro, un hermano que canta desafinado.\n\nY haz que lo sepamos pronto. Si nos enteramos en el último capítulo de lo que ella podía perder, habremos pasado todo el libro tan tranquilos."
  },
  {
   "heading": "Cómo poner más en juego",
   "body": "Poner más en juego significa que fracasar cuesta más ahora que hace un capítulo. Hay más maneras de lograrlo que añadir una explosión.\n\n- **Hazlo público.** Nadia le cuenta a toda la escuela que van a tocar.\n- **Quita la salida.** El grupo que podría haberlos sustituido dice que no.\n- **Haz que pague otra persona.** El baterista ha vuelto antes de tiempo del cumpleaños de su abuelo por esto.\n- **Haz que intentarlo tenga un precio.** Le miente a la madre del baterista, y ahora también tiene una mentira que vigilar.\n- **Ofrécele algo tentador.** Otro grupo le pide que cante con ellos el sábado, sin los demás.\n\nEl último se olvida con facilidad. Las cosas no tienen que ir a peor. Pueden ir a mejor en la dirección equivocada.\n\nDanos un descanso entre un paso y otro. Si todo es terrible todo el tiempo, lo terrible se vuelve normal. Una escena tranquila en la que dos personas comparten una bolsa de cerezas nos enseña exactamente lo que se podría perder."
  },
  {
   "heading": "Una escena en la que no hay nada en juego, y la misma escena otra vez",
   "body": "Aquí está Nadia antes del concierto.\n\n> Nadia fue al local de ensayo y colocó los micrófonos. Estaba nerviosa. Llegó Jo y hablaron de las canciones. Decidieron tocar primero la lenta. Después ensayaron hasta las ocho.\n\nEstas frases no tienen nada de malo. Pero, si las quitáramos, ¿se daría cuenta alguien? Dale ahora un objetivo para esta única hora: quiere que Jo le diga que vuelven a estar bien.\n\n> Nadia había colocado también el micrófono de Jo, a la altura justa. Jo lo miró y lo bajó un poco.\n>\n> —He pensado que podríamos empezar por la tuya —dijo Nadia—. La lenta.\n>\n> —Dijiste que la lenta no le gusta a nadie.\n>\n> —Eso lo dije en marzo.\n>\n> Jo enchufó la guitarra.\n>\n> —Mejor lo hacemos como lo tenías planeado —dijo—. Es tu concierto.\n\nEs la misma sala, y siguen hablando de las canciones. Pero Nadia ha intentado algo, no ha funcionado, y *tu concierto* es peor que cualquier grito.\n\nUna escena puede ser pequeña y lenta y tener las tres cosas. Solo hace falta que le importe a alguien que esté en ella."
  },
  {
   "heading": "Busca el conflicto entre tus personajes",
   "body": "Cuando una historia no avanza, mira a los personajes y no a la trama. Escribe sus nombres en una hoja y traza una línea entre los que tengan algo que ver entre sí. En la línea, escribe qué es.\n\nEn el Story Atlas de {{productName}}, el plan privado que acompaña a cada historia, el mapa de relaciones te lo dibuja. Elige “Agregar una relación”, toma dos personajes y di qué son el uno para el otro. Hay opciones como “Tiene amistad con” y “Guarda rencor a”, o puedes escribir las tuyas, por ejemplo *le debe una disculpa a*. Las líneas de conflicto son discontinuas.\n\nDespués mira el dibujo completo.\n\n- **No hay ninguna línea discontinua.** Todo el mundo se lleva bien. Quizá por eso no pasa nada.\n- **Todas las líneas discontinuas van al villano.** Prueba con algún problema entre dos amigos.\n- **Dos personas no tienen ninguna línea.** ¿Qué pasaría si se quedaran a solas en un ascensor?\n\nNadia y Jo tienen dos líneas, amistad y conflicto. Esas son las parejas que hay que meter juntas en una sala."
  },
  {
   "heading": "¿Y si mi historia no tiene un gran conflicto?",
   "body": "Algunas de las historias más queridas son tranquilas. Una niña pasa el verano con su abuela. Dos ancianos juegan al ajedrez. A las historias tranquilas sobre la vida diaria se las suele llamar *slice of life*, “un trozo de vida”. Hay tradiciones narrativas que se basan en la sorpresa o el contraste y apenas necesitan una lucha.\n\nSi eso es lo que quieres escribir, escríbelo. Busca algo suave que tire de la historia: una pregunta, un cambio que se acerca, una cosa que nadie menciona. El verano se acabará. Uno de los ancianos ha empezado a olvidar las reglas, y el otro lo deja ganar.\n\nPodrías llamar a eso conflicto y algo en juego, dicho en voz muy baja. O puedes olvidarte de las palabras y preguntarte si tú pasarías la página. Es la única prueba que se hace al leer."
  },
  {
   "heading": "Una posible respuesta al ejercicio",
   "body": "El ejercicio de abajo pide una frase y después tres preguntas. Prueba primero con la tuya. Aquí va una sobre un chico que trabaja en la cocina de un hotel.\n\n**La frase**\n\n> Sami quiere cocinar un plato suyo para la cena de aniversario del hotel, pero la chef nunca lo ha dejado hacer más que lavar las ollas y, si fracasa, volverá a casa y se quedará con el taller mecánico de su tío.\n\n**¿Podríamos ver si se cumple o fracasa?** Sí. El plato sale de la cocina o no sale.\n\n**¿La otra parte tiene un motivo?** Todavía no. Pues aquí está: una vez la chef dejó cocinar a un principiante, y un cliente se puso muy enfermo. Nunca le ha contado a nadie por qué es tan estricta.\n\n**¿Y qué?** El taller no es nada terrible. Su tío es amable, y eso lo hace más difícil. Si Sami vuelve, nadie se molestará. Solo dejarán de preguntarle por la cocina.\n\n**Un paso más:** su tío ha reservado una mesa para la cena.\n\nEsa última línea llevó diez segundos, y ahora hay en el comedor una persona a la que Sami no soportaría decepcionar. Quizá sea la primera escena que conviene escribir."
  }
 ],
 "example": {
  "title": "Ana de las Tejas Verdes",
  "author": "L. M. Montgomery",
  "text": "Lee el capítulo 3 y después el capítulo 6. En el primero, Ana descubre que no la quieren. En el segundo, Marilla tiene que decidir. Busca el momento en que lo que está en juego deja de ser un lugar y pasa a ser una persona, y fíjate de quién es el conflicto a esas alturas. Marilla tiene el suyo, y se ve antes de que diga una palabra.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Una frase, tres preguntas",
  "text": "Completa esta frase para tu historia: *Alguien quiere algo, pero hay algo que se lo impide y, si fracasa, pasa esto.*\n\nDespués haz tres preguntas y escribe una línea para cada una.\n\n- ¿Podríamos ver si se cumple o fracasa?\n- ¿La otra parte tiene un motivo?\n- ¿Y qué? Pregúntalo hasta que duela un poco.\n\nPara terminar, pon un poco más en juego sin que nadie salga herido.\n\nCuando empiezas una historia en {{productName}}, el primer cuadro pregunta de quién trata y qué pasa. Ahí cabe tu frase.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Objetivo, conflicto y qué está en juego en una historia",
  "description": "Qué son el objetivo, el conflicto y lo que está en juego en una historia: un clásico, conflicto interno y externo y cinco maneras de poner más en juego.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Obiettivo, conflitto e posta in gioco: quello che serve a ogni storia
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'it', $json${
 "title": "Obiettivo, conflitto e posta in gioco: quello che serve a ogni storia",
 "summary": "Trasforma un’idea vaga in una storia con tre domande, un prima e un dopo, e una scena che ha tutte e tre le cose.",
 "subtitle": "Che cosa vuole il tuo personaggio, che cosa lo ferma e che cosa perde se fallisce, con una storia costruita passo per passo.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "L’obiettivo è quello che un personaggio vuole. Il conflitto è quello che lo ferma. La posta in gioco è quello che perde se fallisce. Quando chi legge sente tutte e tre le cose, gira pagina, perché vuole sapere come va a finire.\n\nPuoi scriverle in una sola frase: *Qualcuno vuole qualcosa, ma c’è un ostacolo, e se fallisce succede questo.*\n\nSembra una formula, e puoi usarla come una formula in un giorno in cui non funziona niente. Il più delle volte è piuttosto una torcia. Quando una storia ti sembra lenta e non sai perché, di solito una delle tre si nasconde, e così la trovi.",
 "steps": [
  {
   "heading": "Obiettivo, conflitto e posta in gioco in una storia famosa",
   "body": "In [*Anna dai capelli rossi*](/s/anne-of-green-gables-agiggc) di L. M. Montgomery, Matthew e Marilla Cuthbert chiedono a un orfanotrofio un ragazzo che aiuti nella fattoria. Per errore arriva Anna, che ha undici anni e si è già innamorata del posto lungo la strada dalla stazione.\n\n> “Non mi volete!” esclamò. “Non mi volete perché non sono un maschio! Avrei dovuto aspettarmelo. Nessuno mi ha mai voluta.”\n\n- **Il suo obiettivo:** restare.\n- **Il conflitto:** a loro serve un ragazzo, e Marilla ha deciso di rimandarla indietro.\n- **La posta in gioco:** all’inizio, l’orfanotrofio. Poi, tre capitoli dopo, qualcosa di peggio. Mrs. Blewett la prenderebbe, e vuole una ragazza che lavori sodo e costi poco.\n\nNessuno rischia di morire e nessuno insegue nessuno. Eppure, quando Mrs. Blewett squadra Anna “da capo a piedi”, è difficile posare il libro. Sappiamo che cosa vuole Anna, sappiamo chi può dire di no e abbiamo appena conosciuto quello che succede in quel caso."
  },
  {
   "heading": "L’obiettivo: qualcosa che si può ottenere oppure no",
   "body": "L’obiettivo di un personaggio dovrebbe essere qualcosa che possiamo veder riuscire, o veder fallire.\n\n- *Nadia vuole fare la musicista.* Non sappiamo dire quando ci è riuscita.\n- *Nadia vuole che il suo gruppo suoni al concerto d’estate di sabato.* Adesso ci sono un giorno, un posto e un momento in cui lo sapremo.\n\nDietro l’obiettivo visibile ce n’è quasi sempre uno più silenzioso. La sorella di Nadia era in un gruppo di cui parlano ancora tutti, e a Nadia piacerebbe essere qualcosa di più della sorellina. Vuole il concerto. Ha bisogno di smettere di fare confronti.\n\nIl secondo non devi dircelo. Faccelo vedere quando guarda il vecchio manifesto un po’ troppo a lungo.\n\nCerti personaggi all’inizio non vogliono niente, o vogliono solo essere lasciati in pace. Anche questo è un obiettivo, e uno bellissimo, perché adesso ogni persona che suona il campanello è un problema."
  },
  {
   "heading": "Tipi di conflitto: che cosa c’è in mezzo?",
   "body": "In una storia il conflitto non deve per forza essere una lite. È tutto quello che rende difficile l’obiettivo. Ecco alcuni tipi, provati su Nadia.\n\n- **Un’altra persona:** Jo, la sua migliore amica nel gruppo, ha detto al batterista il giorno sbagliato, apposta.\n- **Lei stessa:** non riesce a chiedere aiuto, perché ha detto a tutti di avere tutto sotto controllo.\n- **Il mondo intorno a lei:** un gruppo a cui manca un componente non può suonare. Lo dice il regolamento.\n- **La natura o il caso:** sabato ci sarà una tempesta.\n\nIl secondo si chiama conflitto interiore, perché viene da dentro. Gli altri tre sono conflitti esterni. A scuola forse li incontrerai come persona contro persona, persona contro sé stessa, persona contro la società e persona contro la natura.\n\nI guai migliori spesso vengono da tutte e due le parti insieme. Nadia potrebbe risolvere il problema con Jo in una sola conversazione, se riuscisse ad ammettere di avere un problema.\n\nNon ti servono tutti e quattro. Scegline uno da fuori e uno da dentro, lascia che si peggiorino a vicenda e hai abbastanza per una storia lunga."
  },
  {
   "heading": "Il conflitto è più forte quando tutti e due hanno un motivo",
   "body": "Riguarda la prima riga di quell’elenco. Perché una migliore amica farebbe una cosa così?\n\n> “Non è malato”, disse Jo. “Gli ho detto che era sabato della settimana prossima.”\n>\n> “Perché?”\n>\n> “Hai preso altri quattro concerti. Non ce l’hai chiesto. Io ho gli esami, Nadia. Te l’ho detto tre volte, e tu hai risposto ‘fantastico’.”\n\nAdesso abbiamo due persone che vogliono cose che non possono succedere insieme. Nadia vuole suonare. Jo vuole che le si chieda un parere. Nessuna delle due è cattiva, e magari a metà scena cambiamo pure idea su chi ha ragione.\n\nSe una lite nella tua storia ti sembra debole, scrivi che cosa ne vuole ricavare ogni persona e controlla se potresti difendere l’una e l’altra. Quando ci riesci, la lite comincia a scriversi da sola.\n\nFunziona altrettanto bene con un vero cattivo. Il suo è solo un motivo che capiamo e non accettiamo."
  },
  {
   "heading": "La posta in gioco: che cosa si perde se va male?",
   "body": "Per trovare la posta in gioco, chiedi “e allora?” finché non fa un po’ male.\n\n- Il gruppo sabato non suona. E allora?\n- Perdono il posto, e lo prende un altro gruppo. E allora?\n- Jo dice che forse è ora di smettere. E allora?\n- Il gruppo è l’unico posto dove Nadia non è la sorellina di qualcuno.\n\nEccola. Fuori dal gruppo non se ne accorgerebbe nessuno, e per Nadia vuol dire tutto.\n\nPer questo la posta in gioco non deve essere enorme. “Il mondo finirà” è difficile da immaginare, perché non l’abbiamo mai visto. Un posto dove stavamo bene e che abbiamo perso, invece, ce l’abbiamo quasi tutti.\n\nSe la tua storia mette davvero in pericolo il mondo, dacci una piccola cosa di quel mondo che ci mancherebbe. Una cucina, un cane, un fratello che canta stonato.\n\nE facci sapere presto qual è la posta in gioco. Se scopriamo nell’ultimo capitolo che cosa avrebbe potuto perdere, siamo stati tranquilli per tutto il libro."
  },
  {
   "heading": "Come alzare la posta in gioco",
   "body": "Alzare la posta significa che fallire adesso costa più di un capitolo fa. Ci sono altri modi per farlo, oltre ad aggiungere un’esplosione.\n\n- **Rendilo pubblico.** Nadia dice a tutta la scuola che suoneranno.\n- **Togli la via d’uscita.** Il gruppo che avrebbe potuto sostituirli dice di no.\n- **Fai pagare qualcun altro.** Per questo il batterista è tornato prima dalla festa di compleanno di suo nonno.\n- **Falle pagare il tentativo.** Mente alla madre del batterista, e adesso ha anche una bugia a cui badare.\n- **Offrile qualcosa che la tenta.** Un altro gruppo le chiede di cantare con loro sabato, senza gli altri.\n\nL’ultimo è facile da dimenticare. Le cose non devono per forza peggiorare. Possono migliorare nella direzione sbagliata.\n\nTra un passo e l’altro, facci riposare. Se è tutto terribile tutto il tempo, il terribile diventa normale. Una scena tranquilla in cui due persone si dividono un sacchetto di ciliegie ci mostra esattamente che cosa si potrebbe perdere."
  },
  {
   "heading": "Una scena senza niente in gioco, e la stessa scena un’altra volta",
   "body": "Ecco Nadia prima del concerto.\n\n> Nadia andò in sala prove e sistemò i microfoni. Era nervosa. Arrivò Jo e parlarono delle canzoni. Decisero di suonare per prima quella lenta. Poi provarono fino alle otto.\n\nIn queste frasi non c’è niente di sbagliato. Ma se le togliessimo, se ne accorgerebbe qualcuno? Adesso dalle un obiettivo per quest’unica ora: vuole che Jo le dica che tra loro è tornato tutto a posto.\n\n> Nadia aveva sistemato anche il microfono di Jo, all’altezza giusta. Jo lo guardò e lo abbassò un po’.\n>\n> “Pensavo che potremmo cominciare con la tua”, disse Nadia. “Quella lenta.”\n>\n> “Hai detto che quella lenta non piace a nessuno.”\n>\n> “L’ho detto a marzo.”\n>\n> Jo collegò la chitarra. “Facciamo come avevi deciso tu”, disse. “Tanto il concerto è tuo.”\n\nÈ la stessa stanza, e parlano ancora delle canzoni. Ma Nadia ha provato a fare qualcosa, non ha funzionato, e *il concerto è tuo* è peggio di qualsiasi urlo.\n\nUna scena può essere piccola e lenta e avere lo stesso tutte e tre le cose. Basta che importi a qualcuno che c’è dentro."
  },
  {
   "heading": "Cerca il conflitto tra i tuoi personaggi",
   "body": "Quando una storia sta ferma, guarda i personaggi invece della trama. Scrivi i loro nomi su un foglio e tira una linea tra quelli che hanno a che fare l’uno con l’altro. Sulla linea scrivi di che cosa si tratta.\n\nNello Story Atlas di {{productName}}, il piano privato che accompagna ogni storia, la mappa delle relazioni lo disegna per te. Scegli “Aggiungi una relazione”, prendi due personaggi e di’ che cosa sono l’uno per l’altro. Ci sono espressioni come “Ha un’amicizia con” e “Prova rancore per”, oppure puoi scriverne di tue, per esempio *deve delle scuse a*. Le linee di conflitto sono tratteggiate.\n\nPoi guarda il disegno intero.\n\n- **Non ci sono linee tratteggiate.** Vanno tutti d’accordo. Forse è per questo che non succede niente.\n- **Tutte le linee tratteggiate vanno al cattivo.** Prova con qualche guaio tra due amici.\n- **Due persone non hanno nessuna linea.** Che cosa succederebbe se fossero da sole in un ascensore?\n\nNadia e Jo hanno due linee, amicizia e conflitto. Sono queste le coppie da mettere insieme in una stanza."
  },
  {
   "heading": "E se la mia storia non ha un grande conflitto?",
   "body": "Alcune delle storie più amate sono tranquille. Una bambina passa l’estate dalla nonna. Due vecchi giocano a scacchi. Le storie tranquille sulla vita di tutti i giorni si chiamano spesso *slice of life*, “fetta di vita”. Ci sono tradizioni narrative costruite sulla sorpresa o sul contrasto, che di uno scontro non hanno quasi bisogno.\n\nSe è questo che vuoi scrivere, scrivilo. Cerca qualcosa che tira piano: una domanda, un cambiamento in arrivo, una cosa di cui nessuno parla. L’estate finirà. Uno dei due vecchi ha cominciato a dimenticare le regole, e l’altro lo lascia vincere.\n\nPotresti chiamarli conflitto e posta in gioco, detti a voce molto bassa. Oppure puoi dimenticare le parole e chiederti se tu gireresti pagina. È l’unica prova che si fa leggendo."
  },
  {
   "heading": "Una possibile risposta all’esercizio",
   "body": "L’esercizio qui sotto chiede una frase e poi tre domande. Prova prima con la tua. Eccone una su un ragazzo che lavora nella cucina di un albergo.\n\n**La frase**\n\n> Sami vuole cucinare un piatto tutto suo per la cena d’anniversario dell’albergo, ma la chef non gli ha mai fatto fare altro che lavare le pentole, e se fallisce tornerà a casa a mandare avanti l’officina di suo zio.\n\n**Potremmo vederlo riuscire o fallire?** Sì. O il piatto esce dalla cucina, o non esce.\n\n**L’altra parte ha un motivo?** Non ancora. Allora eccolo: una volta la chef ha lasciato cucinare un principiante, e un cliente è stato molto male. Non ha mai detto a nessuno perché è così severa.\n\n**E allora?** L’officina non è terribile. Lo zio è gentile, e questo rende tutto più difficile. Se Sami torna, nessuno si arrabbierà. Smetteranno solo di chiedergli della cucina.\n\n**Un gradino più su:** lo zio ha prenotato un tavolo per la cena.\n\nQuell’ultima riga ha richiesto dieci secondi, e adesso in sala c’è una persona che Sami non sopporterebbe di deludere. Forse è la prima scena da scrivere."
  }
 ],
 "example": {
  "title": "Anna dai capelli rossi",
  "author": "L. M. Montgomery",
  "text": "Leggi il capitolo 3 e poi il capitolo 6. Nel primo Anna scopre che non la vogliono. Nel secondo Marilla deve decidere. Cerca il momento in cui la posta in gioco non è più un posto ma una persona, e nota di chi è il conflitto a quel punto. Marilla ne ha uno suo, e si vede prima che dica una parola.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Una frase, tre domande",
  "text": "Completa questa frase per la tua storia: *Qualcuno vuole qualcosa, ma c’è un ostacolo, e se fallisce succede questo.*\n\nPoi fai tre domande e scrivi una riga per ognuna.\n\n- Potremmo vederlo riuscire o fallire?\n- L’altra parte ha un motivo?\n- E allora? Chiedilo finché non fa un po’ male.\n\nPer finire, alza la posta di un gradino senza che nessuno si faccia male.\n\nQuando cominci una storia su {{productName}}, la prima casella chiede di chi parla e che cosa succede. La tua frase va lì.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Obiettivo, conflitto e posta in gioco in una storia, con esempi",
  "description": "Che cosa sono obiettivo, conflitto e posta in gioco? Tutti e tre in un classico, con conflitto interiore ed esterno e cinque modi per alzare la posta.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Objetivo, conflito e o que está em jogo: o que toda história precisa ter
select pg_temp.publish_guide_translation('goals-conflict-and-stakes', 'pt', $json${
 "title": "Objetivo, conflito e o que está em jogo: o que toda história precisa ter",
 "summary": "Transforme uma ideia vaga em história com três perguntas, um antes e depois, e uma cena que tem as três coisas.",
 "subtitle": "O que o seu personagem quer, o que o impede e o que ele perde se fracassar, com uma história construída passo a passo.",
 "area": "characters",
 "level": "going_further",
 "order": 2,
 "minutes": 13,
 "intro": "O objetivo é o que um personagem quer. O conflito é o que o impede. O que está em jogo é o que ele perde se fracassar. Quando a gente sente as três coisas na leitura, vira a página, porque quer saber como termina.\n\nDá para escrever as três em uma frase só: *Alguém quer alguma coisa, mas algo está no caminho e, se fracassar, acontece isto.*\n\nParece uma fórmula, e você pode usar como fórmula em um dia em que nada funciona. Na maior parte do tempo, é mais uma lanterna. Quando uma história parece lenta e você não sabe por quê, quase sempre uma das três está escondida, e é assim que se encontra.",
 "steps": [
  {
   "heading": "Objetivo, conflito e o que está em jogo em uma história famosa",
   "body": "Em [*Anne de Green Gables*](/s/anne-of-green-gables-agiggc), de L. M. Montgomery, Matthew e Marilla Cuthbert pedem a um orfanato um menino para ajudar na fazenda. Por engano, recebem Anne, que tem onze anos e já se apaixonou pelo lugar no caminho da estação.\n\n> “Vocês não me querem!”, exclamou ela. “Vocês não me querem porque eu não sou um menino! Eu devia ter imaginado. Ninguém nunca me quis.”\n\n- **O objetivo dela:** ficar.\n- **O conflito:** eles precisam de um menino, e Marilla decidiu mandá-la de volta.\n- **O que está em jogo:** no começo, o orfanato. Depois, três capítulos adiante, algo pior. Mrs. Blewett ficaria com ela, e quer uma menina que trabalhe muito e custe pouco.\n\nNinguém corre risco de morrer, e ninguém persegue ninguém. Mesmo assim, quando Mrs. Blewett examina Anne “da cabeça aos pés”, é difícil largar o livro. A gente sabe o que Anne quer, sabe quem pode dizer não e acabou de conhecer o que acontece nesse caso."
  },
  {
   "heading": "O objetivo: algo que dá para conseguir ou não",
   "body": "O objetivo de um personagem deve ser algo que a gente possa ver dar certo, ou ver dar errado.\n\n- *Nadia quer viver de música.* Não dá para dizer quando ela conseguiu.\n- *Nadia quer que a banda dela toque no show de verão no sábado.* Agora há um dia, um lugar e um momento em que vamos saber.\n\nPor trás do objetivo visível, quase sempre há outro mais quieto. A irmã de Nadia foi de uma banda de que todo mundo fala até hoje, e Nadia gostaria de ser mais do que a irmã mais nova. Ela quer o show. Ela precisa parar de se comparar.\n\nO segundo você não precisa contar. Deixe a gente perceber quando ela olha para o cartaz antigo por um pouco mais de tempo do que devia.\n\nAlguns personagens começam sem querer nada, ou só querendo sossego. Isso também é um objetivo, e dos bons, porque agora cada pessoa que toca a campainha é um problema."
  },
  {
   "heading": "Tipos de conflito: o que está no caminho?",
   "body": "Em uma história, conflito não precisa ser briga. É tudo o que torna o objetivo difícil. Veja alguns tipos, testados em Nadia.\n\n- **Outra pessoa:** Jo, a melhor amiga dela na banda, disse o dia errado ao baterista, de propósito.\n- **Ela mesma:** não consegue pedir ajuda, porque disse a todo mundo que está com tudo sob controle.\n- **O mundo em volta dela:** uma banda com alguém faltando não pode tocar. Está no regulamento.\n- **A natureza ou o acaso:** no sábado vai ter temporal.\n\nO segundo se chama conflito interno, porque vem de dentro. Os outros três são conflitos externos. Na escola, eles podem aparecer como pessoa contra pessoa, pessoa contra si mesma, pessoa contra a sociedade e pessoa contra a natureza.\n\nOs melhores problemas costumam vir dos dois lados ao mesmo tempo. Nadia poderia resolver a questão com Jo em uma única conversa, se conseguisse admitir que tem um problema.\n\nVocê não precisa dos quatro. Escolha um de fora e um de dentro, deixe que um piore o outro, e já tem o bastante para uma história longa."
  },
  {
   "heading": "O conflito fica mais forte quando os dois lados têm um motivo",
   "body": "Olhe de novo para a primeira linha daquela lista. Por que uma melhor amiga faria isso?\n\n> — Ele não está doente — disse Jo. — Eu falei para ele que era no outro sábado.\n>\n> — Por quê?\n>\n> — Você marcou mais quatro shows. Você não perguntou para a gente. Eu tenho provas, Nadia. Eu falei três vezes, e você disse “ótimo”.\n\nAgora temos duas pessoas que querem coisas que não podem acontecer juntas. Nadia quer tocar. Jo quer que perguntem a opinião dela. Nenhuma das duas é má, e pode ser que a gente até mude de lado no meio da cena.\n\nSe uma discussão na sua história parece fraca, anote o que cada pessoa quer com ela e veja se você conseguiria defender qualquer uma das duas. Quando conseguir, a discussão começa a se escrever sozinha.\n\nFunciona igualmente bem com um vilão declarado. O dele é só um motivo que a gente entende e não aceita."
  },
  {
   "heading": "O que está em jogo: o que se perde se der errado?",
   "body": "Para descobrir o que está em jogo, pergunte “e daí?” até doer um pouco.\n\n- A banda não toca no sábado. E daí?\n- Eles perdem o lugar, e outra banda fica com ele. E daí?\n- Jo diz que talvez seja hora de parar. E daí?\n- A banda é o único lugar em que Nadia não é a irmã mais nova de alguém.\n\nAí está. Fora da banda, ninguém notaria nada, e para Nadia isso significa tudo.\n\nPor isso, o que está em jogo não precisa ser enorme. “O mundo vai acabar” é difícil de sentir, porque a gente nunca viu. Já um lugar que era nosso e que a gente perdeu, quase todo mundo conhece.\n\nSe a sua história coloca mesmo o mundo em perigo, mostre uma coisa pequena desse mundo que faria falta. Uma cozinha, um cachorro, um irmão que canta desafinado.\n\nE conte cedo o que está em jogo. Se a gente descobre no último capítulo o que ela poderia ter perdido, passou o livro inteiro sem se preocupar."
  },
  {
   "heading": "Como colocar mais em jogo",
   "body": "Colocar mais em jogo quer dizer que fracassar custa mais agora do que custava um capítulo atrás. Há mais maneiras de fazer isso do que incluir uma explosão.\n\n- **Torne público.** Nadia conta para a escola inteira que eles vão tocar.\n- **Feche a saída.** A banda que poderia substituí-los diz que não.\n- **Faça outra pessoa pagar.** O baterista voltou mais cedo do aniversário do avô por causa disso.\n- **Faça a tentativa ter um preço.** Ela mente para a mãe do baterista, e agora também tem uma mentira para vigiar.\n- **Ofereça algo tentador.** Outra banda a convida para cantar com eles no sábado, sem os outros.\n\nO último é fácil de esquecer. As coisas não precisam piorar. Elas podem melhorar na direção errada.\n\nEntre um passo e outro, deixe a gente descansar. Se tudo é terrível o tempo todo, o terrível vira normal. Uma cena calma em que duas pessoas dividem um saquinho de cerejas mostra exatamente o que pode ser perdido."
  },
  {
   "heading": "Uma cena sem nada em jogo, e a mesma cena de novo",
   "body": "Aqui está Nadia antes do show.\n\n> Nadia foi para a sala de ensaio e montou os microfones. Estava nervosa. Jo chegou e elas conversaram sobre as músicas. Decidiram tocar a lenta primeiro. Depois ensaiaram até as oito.\n\nNão há nada de errado com essas frases. Mas, se a gente as tirasse, alguém notaria? Agora dê a ela um objetivo para esta única hora: ela quer que Jo diga que está tudo bem entre as duas de novo.\n\n> Nadia tinha montado também o microfone de Jo, na altura certa. Jo olhou para ele e baixou um pouco.\n>\n> — Pensei em começar com a sua — disse Nadia. — A lenta.\n>\n> — Você disse que ninguém gosta da lenta.\n>\n> — Eu disse isso em março.\n>\n> Jo ligou a guitarra.\n>\n> — Melhor fazer do jeito que você planejou — disse ela. — É o seu show.\n\nÉ a mesma sala, e elas ainda falam das músicas. Mas Nadia tentou alguma coisa, não deu certo, e *o seu show* é pior do que qualquer grito.\n\nUma cena pode ser pequena e lenta e ainda ter as três coisas. Ela só precisa importar para alguém que está nela."
  },
  {
   "heading": "Procure o conflito entre os seus personagens",
   "body": "Quando uma história não anda, olhe para os personagens e não para o enredo. Escreva os nomes deles em uma folha e trace uma linha entre os que têm alguma coisa a ver um com o outro. Na linha, escreva o que é.\n\nNo Story Atlas do {{productName}}, o plano privado que acompanha cada história, o mapa de relações desenha isso para você. Escolha “Adicionar uma relação”, pegue dois personagens e diga o que eles são um para o outro. Há opções como “Tem amizade com” e “Guarda rancor de”, ou você pode escrever as suas, por exemplo *deve desculpas a*. As linhas de conflito são tracejadas.\n\nDepois olhe para o desenho inteiro.\n\n- **Não há linhas tracejadas.** Todo mundo se dá bem. Talvez seja por isso que nada acontece.\n- **Todas as linhas tracejadas vão para o vilão.** Experimente um problema entre dois amigos.\n- **Duas pessoas não têm linha nenhuma.** O que aconteceria se elas ficassem sozinhas em um elevador?\n\nNadia e Jo têm duas linhas, amizade e conflito. São essas as duplas para colocar juntas em uma sala."
  },
  {
   "heading": "E se a minha história não tiver um grande conflito?",
   "body": "Algumas das histórias mais amadas são calmas. Uma criança passa o verão com a avó. Dois velhos jogam xadrez. Histórias calmas sobre o dia a dia costumam ser chamadas de *slice of life*, “fatia de vida”. Existem tradições narrativas que se apoiam na surpresa ou no contraste e quase não precisam de luta.\n\nSe é isso que você quer escrever, escreva. Procure alguma coisa suave que puxe a leitura: uma pergunta, uma mudança chegando, um assunto que ninguém menciona. O verão vai acabar. Um dos velhos começou a esquecer as regras, e o outro o deixa ganhar.\n\nDá para chamar isso de conflito e de algo em jogo, ditos bem baixinho. Ou dá para esquecer as palavras e se perguntar se você viraria a página. É o único teste que se faz durante a leitura."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede uma frase e depois três perguntas. Tente a sua primeiro. Aqui vai uma sobre um garoto que trabalha na cozinha de um hotel.\n\n**A frase**\n\n> Sami quer fazer um prato dele para o jantar de aniversário do hotel, mas a chef nunca o deixou fazer mais do que lavar as panelas e, se fracassar, ele vai voltar para casa e assumir a oficina mecânica do tio.\n\n**Dá para ver se dá certo ou não?** Sim. Ou o prato sai da cozinha ou não sai.\n\n**O outro lado tem um motivo?** Ainda não. Então aqui está: uma vez, a chef deixou um iniciante cozinhar, e um cliente passou muito mal. Ela nunca contou a ninguém por que é tão rígida.\n\n**E daí?** A oficina não é terrível. O tio é gentil, e isso torna tudo mais difícil. Se Sami voltar, ninguém vai ficar com raiva. Só vão parar de perguntar a ele sobre a cozinha.\n\n**Um degrau acima:** o tio reservou uma mesa para o jantar.\n\nEssa última linha levou dez segundos, e agora há no salão uma pessoa que Sami não suportaria decepcionar. Talvez seja a primeira cena a escrever."
  }
 ],
 "example": {
  "title": "Anne de Green Gables",
  "author": "L. M. Montgomery",
  "text": "Leia o capítulo 3 e depois o capítulo 6. No primeiro, Anne descobre que não a querem. No segundo, Marilla tem que decidir. Procure o momento em que o que está em jogo deixa de ser um lugar e passa a ser uma pessoa, e repare de quem é o conflito a essa altura. Marilla tem o dela, e dá para ver antes que ela diga uma palavra.",
  "link": "/s/anne-of-green-gables-agiggc"
 },
 "tryIt": {
  "title": "Uma frase, três perguntas",
  "text": "Complete esta frase para a sua história: *Alguém quer alguma coisa, mas algo está no caminho e, se fracassar, acontece isto.*\n\nDepois faça três perguntas e escreva uma linha para cada uma.\n\n- Dá para ver se dá certo ou não?\n- O outro lado tem um motivo?\n- E daí? Pergunte até doer um pouco.\n\nPara terminar, coloque um pouco mais em jogo sem que ninguém se machuque.\n\nQuando você começa uma história no {{productName}}, o primeiro campo pergunta de quem a história fala e o que acontece. A sua frase cabe ali.",
  "minutes": 15
 },
 "related": [
  "making-characters-people-care-about",
  "writing-villains",
  "story-structure-in-three-parts"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Objetivo, conflito e o que está em jogo em uma história",
  "description": "O que são objetivo, conflito e o que está em jogo em uma história? Um clássico, conflito interno e externo e cinco maneiras de colocar mais em jogo.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum îți faci planul unei povești, chiar dacă nu-ți plac planurile
select pg_temp.publish_guide_translation('planning-without-a-plan', 'ro', $json${
 "title": "Cum îți faci planul unei povești, chiar dacă nu-ți plac planurile",
 "summary": "Un plan în patru puncte, gata completat, și ce faci când povestea ta iese din el.",
 "subtitle": "De cât plan are nevoie o poveste, o schiță în patru puncte pe care o poți completa azi și un fel de a face planul de la coadă la cap, după ce ai scris.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "Ca să-ți planifici povestea, ai nevoie de patru lucruri: unde începe, ce vrea personajul principal, o întorsătură pe la mijloc și un final care s-ar putea să fie cel bun. Le poți scrie pe spatele unui plic și poți schimba oricare dintre ele mai târziu.\n\nAtât ajunge ca să începi. Unii au nevoie de mult mai mult, cu câte un cartonaș pentru fiecare scenă, iar alții de mai puțin. Când ții în mână o carte terminată, nu poți ghici ce fel de om a scris-o.\n\nAșa că ia ghidul ăsta ca pe un set de planuri de mărimi diferite. Probează-l întâi pe cel mai mic.",
 "steps": [
  {
   "heading": "Comoara din insulă a început cu o hartă",
   "body": "Într-o vară ploioasă, Robert Louis Stevenson s-a așezat să picteze împreună cu un școlar. A desenat o insulă, a colorat-o și i-a scris un nume: Insula Comorii. Uitându-se la ea, a început să vadă oameni mișcându-se printre copaci.\n\n> Până să-mi dau seama, aveam niște hârtii în față și scriam o listă de capitole.\n\nA scris cincisprezece capitole în cincisprezece zile. Apoi, la al șaisprezecelea, n-a mai rămas nimic. „Gura mea era goală”, spune el. A pus povestea deoparte, a plecat într-o călătorie și a citit romanele altora. Într-o dimineață s-a așezat din nou, iar restul a venit cu câte un capitol pe zi.\n\nPovestește chiar el toate astea, într-un eseu despre cum a scris [*Comoara din insulă*](/s/treasure-island-tiquoi). Găsești acolo aproape tot ce merită știut despre planuri.\n\n- Planul lui era un desen și o listă.\n- L-a ajutat să pornească și l-a dus cam până la jumătate.\n- Când s-a terminat planul, povestea nu era stricată. Stevenson avea nevoie de odihnă și de încă o privire.\n\nMai spune și de câte ori făcuse înainte o listă de capitole, „iar lucrul nu mersese mai departe”. Așa că, dacă ai și tu câteva într-un sertar, ești în companie bună."
  },
  {
   "heading": "Arhitect sau grădinar: tu cum scrii?",
   "body": "Celor care scriu le place să se împartă în două tabere. Romancierul George R. R. Martin le spune arhitecți și grădinari: unii desenează întâi casa, iar alții pun o sămânță în pământ și așteaptă să vadă ce iese. În engleză se mai spune *plotter*, adică cine își face planul înainte să scrie, și *pantser*, adică cine inventează pe parcurs, după ureche.\n\nMerg amândouă și amândouă au un punct slab.\n\n- **Cu un plan mare** te rătăcești rar. Dar povestea poate să semene cu o temă pentru acasă, fiindcă știi deja tot.\n- **Fără plan** ai parte de aceleași surprize ca și cititorii tăi. Dar s-ar putea să scrii șaizeci de pagini într-o direcție care se oprește într-un zid.\n\nCei mai mulți sunt undeva între cele două și se tot mută. Poate că planifici cu grijă o poveste cu mistere, fiindcă indiciile trebuie să se potrivească, și scrii o poveste de dragoste pornind doar de la prima propoziție.\n\nDacă nu știi din ce tabără faci parte, gândește-te cum călătorești. Rezervi hotelul sau vezi unde te duce seara? Începe de acolo și împrumută puțin și din partea cealaltă."
  },
  {
   "heading": "Cum faci schița unei povești în patru puncte",
   "body": "Iată un plan care încape pe un cartonaș.\n\n1. **Începutul.** Despre cine e povestea și ce se schimbă pentru omul acela?\n2. **Dorința.** Ce încearcă să obțină sau să facă din cauza asta?\n3. **Întorsătura.** Ce îl face să vadă altfel lucrurile, undeva pe la mijloc?\n4. **Un final posibil.** Unde ar putea să ducă toate astea?\n\nÎntorsătura e cea peste care se sare cel mai des și e cea mai folositoare. Fără ea ai un început și un final, iar între ele un drum lung și cenușiu. O întorsătură îți dă ceva spre care să scrii după ce s-a consumat începutul.\n\nContează și cuvântul *posibil*. Într-un plan, finalul e ca un munte spre care mergi. Îți dă o direcție. S-ar putea să găsești un lac pe drum și să rămâi acolo."
  },
  {
   "heading": "Cele patru puncte, completate",
   "body": "Asta e o poveste despre Toma, care are 13 ani și împarte ziare înainte de școală.\n\n1. **Începutul.** La numărul 40, ziarul de ieri e încă în fața ușii. La fel și cel de alaltăieri.\n2. **Dorința.** Toma vrea să afle ce a pățit femeia care locuiește acolo. N-a văzut-o niciodată, dar în fiecare decembrie îi lasă un plic cu o monedă și un banc.\n3. **Întorsătura.** Femeia e bine. A lăsat ziarele acolo fiindcă voia să sune cineva la ușă.\n4. **Un final posibil.** Toma începe să sune în fiecare dimineață. Pe ultima pagină, ziarele sunt în fața ușii lui, iar cea care sună e ea.\n\nA fost nevoie de mai puțin de o sută cincizeci de cuvinte și ai putea să începi să scrii chiar acum. Uită-te la ce nu știm: cum o cheamă, de ce n-o vizitează nimeni, dacă Toma are prieteni, cum sunt bancurile. Un plan cu goluri îți lasă ceva de așteptat cu nerăbdare.\n\nObservă întorsătura. Înainte de ea, Toma crede că o salvează. După ea, întrebarea e cine are nevoie de cine."
  },
  {
   "heading": "Ce faci când povestea iese din plan",
   "body": "Să zicem că ai scris trei capitole despre Toma. În al treilea vine cu el și sora lui mai mică, fiindcă nu poate să doarmă, și e atât de haioasă, că o vrei în fiecare scenă. În plan nu există.\n\nAi câteva variante.\n\n- **Mergi după ea.** Scrie un capitol și vezi dacă povestea devine mai bună sau doar mai lungă.\n- **Schimbă planul.** Și dacă sună ea la ușă, fiindcă Toma nu îndrăznește? Atunci întorsătura e a ei.\n- **Păstreaz-o.** Pune-o într-o notiță pentru povestea următoare.\n\nUn plan e o presupunere pe care ai făcut-o înainte să-i cunoști pe oamenii ăștia. Acum îi cunoști mai bine. Dacă un personaj refuză să facă ce spune planul, s-ar putea să aibă dreptate și merită să te întrebi de ce.\n\nTe ajută să te întorci la al doilea punct. Ce vrea Toma *acum*? Cât timp poți să răspunzi la asta, nu te-ai rătăcit. Ești doar în alt loc."
  },
  {
   "heading": "Planifică doar capitolul următor",
   "body": "Dacă patru puncte sunt prea puțin, iar o schiță întreagă e prea mult, există și o mărime de mijloc. Planifică doar capitolul care urmează.\n\nCând te oprești pe ziua de azi, lasă-ți trei rânduri scurte.\n\n> Toma sună la numărul 40.\n>\n> Nu deschide nimeni, dar aude cum se închide un radio.\n>\n> Întârzie la școală și nu poate să spună de ce.\n\nMâine n-o să începi cu o pagină goală. O să începi cu un radio.\n\nE ca atunci când conduci noaptea. Farurile îți arată doar bucata următoare de drum, iar așa poți să traversezi o țară întreagă. Mai uită-te totuși din când în când la finalul tău posibil, în caz că drumul a făcut cale întoarsă."
  },
  {
   "heading": "Planul de la coadă la cap: scrie-l la sfârșit",
   "body": "Uite un lucru care le place adesea tocmai celor care urăsc planurile. Scrie întâi și fă planul din ce ai. În engleză se numește *reverse outline*, adică o schiță făcută de la coadă la cap.\n\nDupă fiecare capitol, notează într-un rând ce s-a întâmplat în el. Doar ce s-a întâmplat, nu ce înseamnă.\n\n> 1. Toma vede două ziare la numărul 40.\n> 2. Îi întreabă pe vecini. Nimeni nu știe cum o cheamă.\n> 3. O ia cu el pe sora lui.\n> 4. Îi întreabă din nou pe vecini.\n\nSe vede imediat: capitolul 4 e capitolul 2 cu altă haină. În patruzeci de pagini de text e mult mai greu de găsit.\n\nPe {{productName}} există un loc pentru rândul acela. Când scrii un capitol, caută „Planul capitolului”. Numai tu îl vezi. Scrie-ți rândul la „Rezumat” când e gata capitolul. După zece capitole ai o schiță, deși n-a trebuit s-o faci niciodată.\n\nCel mai bun moment s-o citești e când ai ajuns cam la o treime. Atunci cunoști deja povestea și mai e timp s-o schimbi."
  },
  {
   "heading": "Planuri mai mari, dacă vrei unul",
   "body": "Pentru o poveste lungă sau pentru una cu secrete s-ar putea să vrei mai mult. Iată trei feluri în care poate să crească acel cartonaș.\n\n**O listă de scene.** Scrie câte un rând pentru fiecare scenă pe care o vezi deja, în orice ordine. Lasă rânduri goale pentru cele pe care nu le vezi. Numerele pot să aștepte.\n\n**O pagină despre fiecare om.** Ce vrea? Ce ascunde? Multe povești se nasc din două astfel de pagini puse una lângă alta.\n\n**O dată pentru orice.** Dacă cineva se naște, moare, se mută sau minte, notează când. Misterele, familiile și călătoriile în timp o să-ți mulțumească.\n\nAi puțină grijă cu plăcerea de a planifica. Poți să petreci un an minunat cu istoria unui regat și să nu întâlnești niciun om în el. Dacă ai planificat trei weekenduri la rând, în al patrulea scrie o scenă. Te poți întoarce la hărți luni."
  },
  {
   "heading": "Un răspuns posibil la exercițiu",
   "body": "Exercițiul de mai jos cere patru puncte și un rând despre ceva ce nu știi. Încearcă întâi cu al tău. Acesta e despre o profesoară de înot.\n\n**Începutul.** Mrs. Okoye îi învață pe copii să înoate de treizeci de ani. Luni, la rând cu cei de șase ani stă un bărbat de șaptezeci.\n\n**Dorința.** Ea vrea ca el să renunțe politicos, fiindcă copiii râd, iar ea răspunde de toți.\n\n**Întorsătura.** El îi spune că nepoata lui locuiește pe o barcă și că n-a vizitat-o niciodată.\n\n**Un final posibil.** Ultima lecție nu e la bazin.\n\n**Ce nu știu:** de ce e ea atât de sigură că el nu poate să învețe.\n\nUltimul rând e cel interesant. Poate că a învățat odată pe cineva care nu s-a mai întors. Poate că nici ea nu știe să înoate în larg. Nu trebuie hotărât azi, dar probabil că despre asta e povestea.\n\nDacă lucrul pe care nu-l știi îți trezește curiozitatea, lasă-l deschis și începe. O să vrei să-l afli, iar ăsta e un motiv bun să te întorci mâine."
  }
 ],
 "example": {
  "title": "Comoara din insulă",
  "author": "Robert Louis Stevenson",
  "text": "Citește primele capitole și fă pe parcurs un plan al cărții: câte un rând pentru fiecare capitol, doar ce se întâmplă. Oprește-te după capitolul 6. O să ai începutul, dorința și o hartă. Scrie apoi cum crezi că se termină și citește mai departe, ca să vezi dacă Stevenson e de acord cu tine.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Patru puncte și o întrebare",
  "text": "Ia un cartonaș sau spatele unui plic. Scrie patru puncte pentru o poveste, cu una sau două propoziții la fiecare.\n\n- Începutul\n- Dorința\n- Întorsătura\n- Un final posibil\n\nSub ele, scrie un lucru pe care încă nu-l știi.\n\nPune apoi cartonașul la vedere și scrie primele zece rânduri din poveste, până nu devine planul prea comod.\n\nDacă vrei să le ai pe amândouă la un loc, începe o poveste pe {{productName}} și pune cele patru puncte în planul primului capitol.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cum faci planul unei povești: o schiță simplă în patru puncte",
  "description": "Planul unei povești fără o schiță lungă: patru puncte gata completate, arhitecți și grădinari și ce faci când povestea se schimbă pe parcurs.",
  "hidden": false
 }
}$json$::jsonb);

-- sv: Så planerar du en berättelse, även om du inte gillar planer
select pg_temp.publish_guide_translation('planning-without-a-plan', 'sv', $json${
 "title": "Så planerar du en berättelse, även om du inte gillar planer",
 "summary": "En plan med fyra punkter, färdig ifylld, och vad du gör när berättelsen lämnar den.",
 "subtitle": "Hur mycket plan en berättelse behöver, en disposition i fyra punkter som du kan fylla i idag, och ett sätt att planera baklänges när du redan har skrivit.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "För att planera en berättelse behöver du fyra saker: var den börjar, vad huvudpersonen vill, en vändning i mitten och ett slut som kanske stämmer. Du kan skriva dem på baksidan av ett kuvert, och du kan ändra var och en av dem senare.\n\nDet räcker för att börja. En del som skriver behöver mycket mer, med ett kort för varje scen, och en del behöver mindre. Ingen kan se på en färdig bok vilken sorts människa som skrev den.\n\nSå läs det här som en uppsättning planer i olika storlekar. Prova den minsta först.",
 "steps": [
  {
   "heading": "Skattkammarön började med en karta",
   "body": "En regnig sommar satte sig Robert Louis Stevenson för att måla tillsammans med en skolpojke. Han ritade en ö, färglade den och skrev ett namn på den: Skattkammarön. Medan han tittade på den började han se människor röra sig mellan träden.\n\n> Innan jag visste ordet av hade jag några papper framför mig och höll på att skriva en lista över kapitel.\n\nHan skrev femton kapitel på femton dagar. Sedan, i det sextonde, fanns det inget kvar. ”Min mun var tom”, säger han. Han lade undan berättelsen, reste bort och läste andras romaner. En morgon satte han sig igen, och resten kom med ett kapitel om dagen.\n\nDet här berättar han själv i en essä om hur han skrev [*Skattkammarön*](/s/treasure-island-tiquoi). Där finns nästan allt som är värt att veta om planer.\n\n- Hans plan var en bild och en lista.\n- Den fick honom att börja, och den bar honom ungefär halvvägs.\n- När den tog slut var det inget fel på berättelsen. Han behövde vila och titta på den en gång till.\n\nHan säger också hur ofta han hade gjort en lista över kapitel förut, ”och det hade inte blivit mer av saken”. Så om du har några sådana i en låda är du i gott sällskap."
  },
  {
   "heading": "Arkitekt eller trädgårdsmästare: vilken är du?",
   "body": "De som skriver delar gärna in sig i två grupper. På engelska heter de *plotters* och *pantsers*. En plotter planerar handlingen först och skriver sedan, och en pantser hittar på under tiden, på känn. Romanförfattaren George R. R. Martin kallar dem arkitekter och trädgårdsmästare: den ena ritar huset först, och den andra planterar ett frö och väntar på att se vad som kommer upp.\n\nBåda sätten fungerar, och båda har en svag punkt.\n\n- **Med en stor plan** går du sällan vilse. Men berättelsen kan kännas som en läxa, för du vet redan allt.\n- **Utan plan** blir du lika överraskad som dina läsare. Men du kan skriva sextio sidor åt ett håll som slutar vid en vägg.\n\nDe flesta är någonstans mitt emellan, och de flyttar på sig. Du kanske planerar en deckare noga, för att ledtrådarna måste stämma, och skriver en kärlekshistoria med bara en första mening.\n\nOm du inte vet vilken du är, tänk på hur du reser. Bokar du hotellet, eller ser du vart kvällen tar dig? Börja där, och låna lite från den andra sidan."
  },
  {
   "heading": "Så gör du en disposition i fyra punkter",
   "body": "Här är en plan som får plats på ett litet kort.\n\n1. **Början.** Vem handlar det om, och vad förändras för den personen?\n2. **Viljan.** Vad försöker personen få eller göra på grund av det?\n3. **Vändningen.** Vad gör att personen ser det på ett annat sätt, någonstans i mitten?\n4. **Ett möjligt slut.** Vart skulle allt kunna leda?\n\nVändningen är den som folk hoppar över, och den är den mest användbara. Utan den har du en början och ett slut med en lång grå väg emellan. En vändning ger dig något att skriva mot när början har tagit slut.\n\nOrdet *möjligt* är också viktigt. Ett slut i en plan är som ett berg du går mot. Det ger dig en riktning. Kanske hittar du en sjö på vägen och stannar där."
  },
  {
   "heading": "De fyra punkterna, ifyllda",
   "body": "Det här är en berättelse om Tomas, som är 13 och delar ut tidningar före skolan.\n\n1. **Början.** På nummer 40 ligger gårdagens tidning kvar utanför dörren. Det gör den från dagen innan också.\n2. **Viljan.** Tomas vill ta reda på vad som har hänt kvinnan som bor där. Han har aldrig sett henne, men varje december lämnar hon ett kuvert till honom med ett mynt och en vits.\n3. **Vändningen.** Hon mår bra. Hon lät tidningarna ligga för att hon ville att någon skulle ringa på.\n4. **Ett möjligt slut.** Han börjar ringa på varje morgon. På sista sidan är det utanför hans egen dörr som tidningarna ligger, och det är hon som ringer på.\n\nDet tog mindre än hundrafemtio ord, och du skulle kunna börja skriva nu. Titta på det vi inte vet: vad hon heter, varför ingen hälsar på, om Tomas har vänner, hur vitsarna är. En plan med hål i ger dig något att se fram emot.\n\nLägg märke till vändningen. Före den tror han att han räddar henne. Efter den är frågan vem som behöver vem."
  },
  {
   "heading": "Vad du gör när berättelsen lämnar planen",
   "body": "Säg att du har skrivit tre kapitel om Tomas. I det tredje följer hans lillasyster med för att hon inte kan sova, och hon är så rolig att du vill ha med henne i varje scen. Hon finns inte i planen.\n\nDu har några val.\n\n- **Följ henne.** Skriv ett kapitel och se om berättelsen blir bättre eller bara längre.\n- **Ändra planen.** Tänk om det är hon som ringer på, för att Tomas inte vågar? Då är vändningen hennes.\n- **Spara henne.** Skriv upp henne till nästa berättelse.\n\nEn plan är en gissning som du gjorde innan du kände de här personerna. Nu känner du dem bättre. Om en karaktär vägrar göra som planen säger kan karaktären ha rätt, och det är värt att fråga varför.\n\nDet hjälper att gå tillbaka till den andra punkten. Vad vill Tomas *nu*? Så länge du kan svara på det har du inte gått vilse. Du är bara någon annanstans."
  },
  {
   "heading": "Planera ett kapitel framåt",
   "body": "Om fyra punkter är för lite och en hel disposition för mycket finns det en storlek däremellan. Planera bara nästa kapitel.\n\nNär du slutar för dagen, lämna tre korta rader till dig själv.\n\n> Tomas ringer på hos nummer 40.\n>\n> Ingen öppnar, men han hör en radio som stängs av.\n>\n> Han kommer för sent till skolan, och han kan inte säga varför.\n\nI morgon börjar du inte med en tom sida. Du börjar med en radio.\n\nDet är som att köra bil på natten. Ljuset visar bara nästa bit av vägen, och på det sättet kan du ta dig genom ett helt land. Titta på ditt möjliga slut då och då, ifall vägen har vänt."
  },
  {
   "heading": "Planera baklänges: skriv planen efteråt",
   "body": "Här är något som folk som avskyr planer ofta tycker om. Skriv först, och gör planen av det du har. På engelska heter det *reverse outline*, en disposition baklänges.\n\nSkriv efter varje kapitel ner en rad om vad som hände i det. Bara vad som hände, inte vad det betyder.\n\n> 1. Tomas ser två tidningar vid nummer 40.\n> 2. Han frågar grannarna. Ingen vet vad hon heter.\n> 3. Han tar med sig sin syster.\n> 4. Han frågar grannarna igen.\n\nDu ser det direkt: kapitel 4 är kapitel 2 i en annan jacka. I fyrtio sidor text är det mycket svårare att hitta.\n\nPå {{productName}} finns det en plats för den raden. När du skriver ett kapitel, leta efter ”Plan för kapitlet”. Bara du kan se den. Skriv din rad i ”Sammanfattning” när kapitlet är klart. Efter tio kapitel har du en disposition, och du behövde aldrig göra någon.\n\nBäst är att läsa den när du har kommit ungefär en tredjedel. Då känner du berättelsen, och det finns fortfarande tid att ändra den."
  },
  {
   "heading": "Större planer, om du vill ha en",
   "body": "Till en lång berättelse, eller en med hemligheter, vill du kanske ha mer. Här är tre sätt att låta kortet växa.\n\n**En lista över scener.** Skriv en rad för varje scen som du redan ser, i vilken ordning som helst. Lämna tomma rader för dem du inte ser. Numren kan vänta.\n\n**En sida om varje person.** Vad vill de? Vad döljer de? Många handlingar kommer ur två sådana sidor som ligger bredvid varandra.\n\n**Ett datum för allt.** Om någon föds, dör, flyttar eller ljuger, skriv upp när. Deckare, släkthistorier och tidsresor kommer att tacka dig.\n\nVar lite försiktig med hur skönt det är att planera. Du kan ha ett underbart år med ett kungarikes historia och aldrig träffa en människa i det. Om du har planerat i tre helger, skriv en scen den fjärde. Du kan gå tillbaka till kartorna på måndag."
  },
  {
   "heading": "Ett möjligt svar på övningen",
   "body": "Övningen här nedanför ber om fyra punkter och en rad om något du inte vet. Prova din egen först. Den här handlar om en simlärare.\n\n**Början.** Mrs. Okoye har lärt barn simma i trettio år. På måndagen står en man på sjuttio i kön med sexåringarna.\n\n**Viljan.** Hon vill att han ska ge upp på ett artigt sätt, för barnen skrattar och hon har ansvar för dem alla.\n\n**Vändningen.** Han berättar att hans barnbarn bor på en båt och att han aldrig har hälsat på henne.\n\n**Ett möjligt slut.** Den sista lektionen är inte i bassängen.\n\n**Vad jag inte vet:** varför hon är så säker på att han inte kan lära sig.\n\nDen sista raden är den intressanta. Kanske lärde hon en gång någon simma som aldrig kom tillbaka. Kanske kan hon själv inte simma i öppet vatten. Den som skriver behöver inte bestämma sig idag, men det är nog det berättelsen handlar om.\n\nOm det du inte vet gör dig nyfiken, låt det vara öppet och börja. Du kommer att vilja ta reda på det, och det är ett bra skäl att komma tillbaka i morgon."
  }
 ],
 "example": {
  "title": "Skattkammarön",
  "author": "Robert Louis Stevenson",
  "text": "Läs de första kapitlen och gör en plan över boken medan du läser: en rad för varje kapitel, bara vad som händer. Stanna efter kapitel 6. Då har du början, viljan och en karta. Skriv sedan ner hur du tror att det slutar, och läs vidare för att se om Stevenson håller med dig.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Fyra punkter och en fråga",
  "text": "Ta ett litet kort eller baksidan av ett kuvert. Skriv fyra punkter för en berättelse, med en eller två meningar till var och en.\n\n- Början\n- Viljan\n- Vändningen\n- Ett möjligt slut\n\nSkriv under dem en sak som du inte vet än.\n\nSätt sedan kortet där du kan se det och skriv de första tio raderna av berättelsen, innan planen blir för bekväm.\n\nVill du ha båda på samma ställe, börja en berättelse på {{productName}} och lägg de fyra punkterna i planen för det första kapitlet.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Så planerar du en berättelse: en enkel disposition i fyra punkter",
  "description": "Planera en berättelse utan en lång disposition: fyra ifyllda punkter, arkitekter och trädgårdsmästare, och vad du gör när berättelsen ändras.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik planlegger du en fortelling, selv om du ikke liker planer
select pg_temp.publish_guide_translation('planning-without-a-plan', 'nb', $json${
 "title": "Slik planlegger du en fortelling, selv om du ikke liker planer",
 "summary": "En plan med fire punkter, ferdig utfylt, og hva du gjør når fortellingen forlater den.",
 "subtitle": "Hvor mye plan en fortelling trenger, en disposisjon i fire punkter som du kan fylle ut i dag, og en måte å planlegge baklengs på når du allerede har skrevet.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "For å planlegge en fortelling trenger du fire ting: hvor den begynner, hva hovedpersonen vil, én vending i midten og en slutt som kanskje stemmer. Du kan skrive dem på baksiden av en konvolutt, og du kan endre hver av dem senere.\n\nDet er nok til å begynne. Noen som skriver, trenger mye mer, med et kort for hver scene, og noen trenger mindre. Ingen kan se på en ferdig bok hva slags menneske som skrev den.\n\nSå les dette som et sett med planer i ulike størrelser. Prøv den minste først.",
 "steps": [
  {
   "heading": "Skatten på sjørøverøya begynte med et kart",
   "body": "En regnfull sommer satte Robert Louis Stevenson seg ned for å male sammen med en skolegutt. Han tegnet ei øy, fargela den og skrev et navn på den: Skatteøya. Mens han så på den, begynte han å se folk bevege seg mellom trærne.\n\n> Før jeg visste ordet av det, hadde jeg noen papirer foran meg og holdt på å skrive en liste over kapitler.\n\nHan skrev femten kapitler på femten dager. Så, i det sekstende, var det ingenting igjen. «Munnen min var tom», sier han. Han la bort fortellingen, reiste av sted og leste andres romaner. En morgen satte han seg ned igjen, og resten kom med ett kapittel om dagen.\n\nDette forteller han selv i et essay om hvordan han skrev [*Skatten på sjørøverøya*](/s/treasure-island-tiquoi). Der står nesten alt som er verdt å vite om planer.\n\n- Planen hans var et bilde og en liste.\n- Den fikk ham i gang, og den bar ham omtrent halvveis.\n- Da den tok slutt, var det ingenting galt med fortellingen. Han trengte hvile og en ny titt.\n\nHan sier også hvor ofte han hadde laget en liste over kapitler før, «og det ble ikke mer av det». Så hvis du har noen slike i en skuff, er du i godt selskap."
  },
  {
   "heading": "Arkitekt eller gartner: Hvem er du?",
   "body": "De som skriver, deler seg gjerne i to grupper. På engelsk heter de *plotters* og *pantsers*. En plotter planlegger handlingen før skrivingen begynner, og en pantser finner på underveis, på gefylen. Romanforfatteren George R. R. Martin kaller dem arkitekter og gartnere: Den ene tegner huset først, og den andre planter et frø og venter på å se hva som kommer opp.\n\nBegge deler fungerer, og begge har et svakt punkt.\n\n- **Med en stor plan** går du deg sjelden bort. Men fortellingen kan kjennes som lekser, for du vet alt fra før.\n- **Uten plan** blir du like overrasket som leserne dine. Men du kan skrive seksti sider i en retning som ender ved en vegg.\n\nDe fleste er et sted midt imellom, og de flytter på seg. Kanskje planlegger du en krim nøye, fordi sporene må stemme, og skriver en kjærlighetshistorie med bare en første setning.\n\nHvis du ikke vet hvem du er, så tenk på hvordan du reiser. Bestiller du hotellet, eller ser du hvor kvelden tar deg? Begynn der, og lån litt fra den andre siden."
  },
  {
   "heading": "Slik lager du en disposisjon i fire punkter",
   "body": "Her er en plan som får plass på et lite kort.\n\n1. **Starten.** Hvem handler det om, og hva forandrer seg for dem?\n2. **Ønsket.** Hva prøver de å få eller gjøre på grunn av det?\n3. **Vendingen.** Hva får dem til å se det på en annen måte, et sted i midten?\n4. **En mulig slutt.** Hvor kan alt dette føre hen?\n\nVendingen er den folk hopper over, og den er den nyttigste. Uten den har du en begynnelse og en slutt med en lang, grå vei imellom. En vending gir deg noe å skrive mot når begynnelsen er brukt opp.\n\nOrdet *mulig* er også viktig. En slutt i en plan er som et fjell du går mot. Det gir deg en retning. Kanskje finner du en innsjø på veien og blir der."
  },
  {
   "heading": "De fire punktene, fylt ut",
   "body": "Dette er en fortelling om Tomas, som er 13 og går med aviser før skolen.\n\n1. **Starten.** I nummer 40 ligger avisa fra i går fortsatt foran døra. Det gjør den fra dagen før også.\n2. **Ønsket.** Tomas vil finne ut hva som har skjedd med kvinnen som bor der. Han har aldri sett henne, men hver desember legger hun igjen en konvolutt til ham med en mynt og en vits.\n3. **Vendingen.** Hun har det bra. Hun lot avisene ligge fordi hun ville at noen skulle ringe på.\n4. **En mulig slutt.** Han begynner å ringe på hver morgen. På siste side er det foran hans egen dør avisene ligger, og det er hun som ringer på.\n\nDet tok mindre enn hundre og femti ord, og du kunne begynt å skrive nå. Se på det vi ikke vet: hva hun heter, hvorfor ingen besøker henne, om Tomas har venner, hvordan vitsene er. En plan med hull i gir deg noe å glede deg til.\n\nLegg merke til vendingen. Før den tror han at han redder henne. Etter den er spørsmålet hvem som trenger hvem."
  },
  {
   "heading": "Hva du gjør når fortellingen forlater planen",
   "body": "La oss si at du har skrevet tre kapitler om Tomas. I det tredje blir lillesøsteren hans med fordi hun ikke får sove, og hun er så morsom at du vil ha henne med i hver scene. Hun er ikke i planen.\n\nDu har noen valg.\n\n- **Følg henne.** Skriv ett kapittel, og se om fortellingen blir bedre eller bare lengre.\n- **Endre planen.** Hva om det er hun som ringer på, fordi Tomas ikke tør? Da er vendingen hennes.\n- **Spar henne.** Skriv henne opp til den neste fortellingen.\n\nEn plan er en gjetning du gjorde før du kjente disse menneskene. Nå kjenner du dem bedre. Hvis en karakter nekter å gjøre det planen sier, kan karakteren ha rett, og det er verdt å spørre hvorfor.\n\nDet hjelper å gå tilbake til det andre punktet. Hva vil Tomas *nå*? Så lenge du kan svare på det, har du ikke gått deg bort. Du er bare et annet sted."
  },
  {
   "heading": "Planlegg ett kapittel fram",
   "body": "Hvis fire punkter er for lite og en hel disposisjon er for mye, finnes det en størrelse imellom. Planlegg bare det neste kapittelet.\n\nNår du slutter for dagen, så legg igjen tre korte linjer til deg selv.\n\n> Tomas ringer på i nummer 40.\n>\n> Ingen åpner, men han hører en radio som blir slått av.\n>\n> Han kommer for sent til skolen, og han kan ikke si hvorfor.\n\nI morgen begynner du ikke med en tom side. Du begynner med en radio.\n\nDet er som å kjøre bil om natta. Lysene viser deg bare det neste stykket av veien, og på den måten kan du krysse et helt land. Se på den mulige slutten din av og til, i tilfelle veien har snudd."
  },
  {
   "heading": "Planlegg baklengs: Skriv planen etterpå",
   "body": "Her er noe som folk som hater planer, ofte liker. Skriv først, og lag planen av det du har. På engelsk heter det *reverse outline*, en disposisjon baklengs.\n\nEtter hvert kapittel skriver du ned én linje om hva som skjedde i det. Bare hva som skjedde, ikke hva det betyr.\n\n> 1. Tomas ser to aviser ved nummer 40.\n> 2. Han spør naboene. Ingen vet hva hun heter.\n> 3. Han tar med seg søsteren sin.\n> 4. Han spør naboene igjen.\n\nDu ser det med en gang: Kapittel 4 er kapittel 2 i en annen jakke. I førti sider tekst er det mye vanskeligere å finne.\n\nPå {{productName}} er det en plass for den linja. Når du skriver et kapittel, så se etter «Plan for dette kapittelet». Bare du kan se den. Skriv linja di i «Sammendrag» når kapittelet er ferdig. Etter ti kapitler har du en disposisjon, og du trengte aldri å lage en.\n\nDet beste tidspunktet å lese den på er når du er omtrent en tredjedel inne. Da kjenner du fortellingen, og det er fortsatt tid til å endre den."
  },
  {
   "heading": "Større planer, hvis du vil ha en",
   "body": "Til en lang fortelling, eller en med hemmeligheter, vil du kanskje ha mer. Her er tre måter å la kortet vokse på.\n\n**En liste over scener.** Skriv én linje for hver scene du allerede ser for deg, i hvilken som helst rekkefølge. La det stå tomme linjer for dem du ikke ser. Numrene kan vente.\n\n**En side om hver person.** Hva vil de? Hva skjuler de? Mange handlinger kommer ut av to slike sider som ligger ved siden av hverandre.\n\n**En dato for alt.** Hvis noen blir født, dør, flytter eller lyver, så skriv ned når. Krim, slektshistorier og tidsreiser kommer til å takke deg.\n\nVær litt forsiktig med hvor godt det kjennes å planlegge. Du kan ha et herlig år med historien til et kongerike og aldri møte et menneske i det. Hvis du har planlagt i tre helger, så skriv en scene den fjerde. Du kan gå tilbake til kartene på mandag."
  },
  {
   "heading": "Et mulig svar på øvelsen",
   "body": "Øvelsen nedenfor ber om fire punkter og én linje om noe du ikke vet. Prøv din egen først. Denne handler om en svømmelærer.\n\n**Starten.** Mrs. Okoye har lært barn å svømme i tretti år. En mandag står en mann på sytti i køen sammen med seksåringene.\n\n**Ønsket.** Hun vil at han skal gi opp på en høflig måte, for barna ler, og hun har ansvaret for alle.\n\n**Vendingen.** Han forteller henne at barnebarnet hans bor på en båt, og at han aldri har besøkt henne.\n\n**En mulig slutt.** Den siste svømmetimen er ikke i bassenget.\n\n**Hva jeg ikke vet:** hvorfor hun er så sikker på at han ikke kan lære det.\n\nDen siste linja er den interessante. Kanskje lærte hun en gang opp noen som aldri kom tilbake. Kanskje kan hun ikke svømme i åpent vann selv. Den som skriver, trenger ikke å bestemme seg i dag, men det er nok det fortellingen handler om.\n\nHvis det du ikke vet, gjør deg nysgjerrig, så la det stå åpent og begynn. Du kommer til å ville finne det ut, og det er en god grunn til å komme tilbake i morgen."
  }
 ],
 "example": {
  "title": "Skatten på sjørøverøya",
  "author": "Robert Louis Stevenson",
  "text": "Les de første kapitlene, og lag en plan over boka mens du leser: én linje for hvert kapittel, bare hva som skjer. Stopp etter kapittel 6. Da har du starten, ønsket og et kart. Skriv så ned hvordan du tror det ender, og les videre for å se om Stevenson er enig med deg.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Fire punkter og et spørsmål",
  "text": "Ta et lite kort eller baksiden av en konvolutt. Skriv fire punkter for en fortelling, med én eller to setninger til hvert.\n\n- Starten\n- Ønsket\n- Vendingen\n- En mulig slutt\n\nUnder dem skriver du én ting du ikke vet ennå.\n\nSett så kortet der du kan se det, og skriv de ti første linjene av fortellingen, før planen blir for behagelig.\n\nVil du ha begge deler samme sted, så begynn på en fortelling på {{productName}} og legg de fire punktene i planen for det første kapittelet.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Slik planlegger du en fortelling: disposisjon i fire punkter",
  "description": "Planlegg en fortelling uten en lang disposisjon: fire utfylte punkter, arkitekter og gartnere, og hva du gjør når fortellingen forandrer seg.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan planlægger du en fortælling, selv om du ikke kan lide planer
select pg_temp.publish_guide_translation('planning-without-a-plan', 'da', $json${
 "title": "Sådan planlægger du en fortælling, selv om du ikke kan lide planer",
 "summary": "En plan med fire punkter, udfyldt på forhånd, og hvad du gør, når fortællingen forlader den.",
 "subtitle": "Hvor meget plan en fortælling har brug for, en disposition i fire punkter, som du kan udfylde i dag, og en måde at planlægge baglæns på, når du allerede har skrevet.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "For at planlægge en fortælling skal du bruge fire ting: hvor den begynder, hvad hovedpersonen vil, én vending i midten og en slutning, der måske er rigtig. Du kan skrive dem på bagsiden af en kuvert, og du kan ændre dem hver især senere.\n\nDet er nok til at begynde. Nogle, der skriver, har brug for meget mere, med et kort til hver scene, og nogle har brug for mindre. Ingen kan se på en færdig bog, hvilken slags menneske der skrev den.\n\nSå læs det her som et sæt planer i forskellige størrelser. Prøv den mindste først.",
 "steps": [
  {
   "heading": "Skatteøen begyndte med et landkort",
   "body": "En regnfuld sommer satte Robert Louis Stevenson sig ned for at male sammen med en skoledreng. Han tegnede en ø, farvelagde den og skrev et navn på den: Skatteøen. Mens han kiggede på den, begyndte han at se mennesker bevæge sig mellem træerne.\n\n> Før jeg vidste af det, havde jeg nogle papirer foran mig og var i gang med at skrive en liste over kapitler.\n\nHan skrev femten kapitler på femten dage. Så, i det sekstende, var der ikke mere tilbage. »Min mund var tom,« siger han. Han lagde fortællingen væk, tog ud at rejse og læste andres romaner. En morgen satte han sig ned igen, og resten kom med et kapitel om dagen.\n\nDet fortæller han selv i et essay om, hvordan han skrev [*Skatteøen*](/s/treasure-island-tiquoi). Der står næsten alt, hvad der er værd at vide om planer.\n\n- Hans plan var et billede og en liste.\n- Den fik ham i gang, og den bar ham cirka halvvejs.\n- Da den slap op, var der ikke noget galt med fortællingen. Han havde brug for et hvil og for at se på den igen.\n\nHan siger også, hvor tit han før havde lavet en liste over kapitler, »og der kom ikke mere ud af det«. Så hvis du har nogle af dem i en skuffe, er du i godt selskab."
  },
  {
   "heading": "Arkitekt eller gartner: Hvem er du?",
   "body": "Folk, der skriver, deler sig gerne i to grupper. På engelsk hedder de *plotters* og *pantsers*. En plotter planlægger handlingen, før skrivningen går i gang, og en pantser finder på undervejs, på fornemmelsen. Romanforfatteren George R. R. Martin kalder dem arkitekter og gartnere: Den ene tegner huset først, og den anden planter et frø og venter på at se, hvad der kommer op.\n\nBegge dele virker, og begge har et svagt punkt.\n\n- **Med en stor plan** farer du sjældent vild. Men fortællingen kan føles som lektier, for du ved allerede alt.\n- **Uden en plan** bliver du lige så overrasket som dine læsere. Men du kan komme til at skrive tres sider i en retning, der ender ved en mur.\n\nDe fleste er et sted midtimellem, og de flytter sig. Måske planlægger du en krimi nøje, fordi sporene skal passe, og skriver en kærlighedshistorie med kun en første sætning.\n\nHvis du ikke ved, hvem du er, så tænk på, hvordan du rejser. Bestiller du hotellet, eller ser du, hvor aftenen fører dig hen? Begynd der, og lån lidt fra den anden side."
  },
  {
   "heading": "Sådan laver du en disposition i fire punkter",
   "body": "Her er en plan, der kan være på et lille kort.\n\n1. **Begyndelsen.** Hvem handler det om, og hvad ændrer sig for dem?\n2. **Ønsket.** Hvad prøver de at få eller gøre på grund af det?\n3. **Vendingen.** Hvad får dem til at se anderledes på det, et sted omkring midten?\n4. **En mulig slutning.** Hvor kan det hele føre hen?\n\nVendingen er den, folk springer over, og den er den nyttigste. Uden den har du en begyndelse og en slutning med en lang, grå vej imellem. En vending giver dig noget at skrive hen imod, når begyndelsen er brugt op.\n\nOrdet *mulig* er også vigtigt. En slutning i en plan er som et bjerg, du går hen imod. Det giver dig en retning. Måske finder du en sø på vejen og bliver der."
  },
  {
   "heading": "De fire punkter, udfyldt",
   "body": "Det her er en fortælling om Tomas, som er 13 og går med aviser før skole.\n\n1. **Begyndelsen.** Ved nummer 40 ligger avisen fra i går stadig foran døren. Det gør den fra dagen før også.\n2. **Ønsket.** Tomas vil finde ud af, hvad der er sket med kvinden, der bor der. Han har aldrig set hende, men hver december lægger hun en kuvert til ham med en mønt og en vittighed.\n3. **Vendingen.** Hun har det godt. Hun lod aviserne ligge, fordi hun ville have nogen til at ringe på.\n4. **En mulig slutning.** Han begynder at ringe på hver morgen. På sidste side er det foran hans egen dør, at aviserne ligger, og det er hende, der ringer på.\n\nDet tog under hundrede og halvtreds ord, og du kunne begynde at skrive nu. Se på det, vi ikke ved: hvad hun hedder, hvorfor ingen besøger hende, om Tomas har venner, hvordan vittighederne er. En plan med huller i giver dig noget at glæde dig til.\n\nLæg mærke til vendingen. Før den tror han, at han redder hende. Efter den er spørgsmålet, hvem der har brug for hvem."
  },
  {
   "heading": "Hvad du gør, når fortællingen forlader planen",
   "body": "Lad os sige, at du har skrevet tre kapitler om Tomas. I det tredje kommer hans lillesøster med, fordi hun ikke kan sove, og hun er så sjov, at du vil have hende med i hver scene. Hun er ikke i planen.\n\nDu har nogle valg.\n\n- **Følg hende.** Skriv ét kapitel, og se, om fortællingen bliver bedre eller bare længere.\n- **Lav planen om.** Hvad nu, hvis det er hende, der ringer på, fordi Tomas ikke tør? Så er vendingen hendes.\n- **Gem hende.** Skriv hende op til den næste fortælling.\n\nEn plan er et gæt, som du kom med, før du kendte de her mennesker. Nu kender du dem bedre. Hvis en karakter nægter at gøre det, planen siger, kan karakteren have ret, og det er værd at spørge hvorfor.\n\nDet hjælper at gå tilbage til det andet punkt. Hvad vil Tomas *nu*? Så længe du kan svare på det, er du ikke faret vild. Du er bare et andet sted."
  },
  {
   "heading": "Planlæg ét kapitel frem",
   "body": "Hvis fire punkter er for lidt, og en hel disposition er for meget, findes der en størrelse midtimellem. Planlæg kun det næste kapitel.\n\nNår du stopper for i dag, så efterlad tre korte linjer til dig selv.\n\n> Tomas ringer på i nummer 40.\n>\n> Ingen åbner, men han hører en radio blive slukket.\n>\n> Han kommer for sent i skole, og han kan ikke sige hvorfor.\n\nI morgen begynder du ikke med en tom side. Du begynder med en radio.\n\nDet er som at køre bil om natten. Lygterne viser dig kun det næste stykke af vejen, og på den måde kan du køre gennem et helt land. Se på din mulige slutning en gang imellem, i tilfælde af at vejen har vendt."
  },
  {
   "heading": "Planlæg baglæns: Skriv planen bagefter",
   "body": "Her er noget, som folk, der hader planer, tit er glade for. Skriv først, og lav planen ud fra det, du har. På engelsk hedder det *reverse outline*, en disposition baglæns.\n\nSkriv efter hvert kapitel én linje om, hvad der skete i det. Kun hvad der skete, og ikke hvad det betyder.\n\n> 1. Tomas ser to aviser ved nummer 40.\n> 2. Han spørger naboerne. Ingen ved, hvad hun hedder.\n> 3. Han tager sin søster med.\n> 4. Han spørger naboerne igen.\n\nDu ser det med det samme: Kapitel 4 er kapitel 2 i en anden jakke. I fyrre sider tekst er det meget sværere at finde.\n\nPå {{productName}} er der en plads til den linje. Når du skriver et kapitel, så kig efter »Plan for dette kapitel«. Kun du kan se den. Skriv din linje i »Resumé«, når kapitlet er færdigt. Efter ti kapitler har du en disposition, og du behøvede aldrig at lave en.\n\nDet bedste tidspunkt at læse den på er, når du er cirka en tredjedel inde. Så kender du fortællingen, og der er stadig tid til at ændre den."
  },
  {
   "heading": "Større planer, hvis du vil have en",
   "body": "Til en lang fortælling, eller en med hemmeligheder, vil du måske have mere. Her er tre måder at lade kortet vokse på.\n\n**En liste over scener.** Skriv én linje for hver scene, du allerede ser for dig, i hvilken som helst rækkefølge. Lad der være tomme linjer til dem, du ikke ser. Numrene kan vente.\n\n**En side om hver person.** Hvad vil de? Hvad skjuler de? Mange handlinger kommer ud af to af den slags sider, der ligger ved siden af hinanden.\n\n**En dato for alt.** Hvis nogen bliver født, dør, flytter eller lyver, så skriv ned hvornår. Krimier, slægtshistorier og tidsrejser vil takke dig.\n\nPas lidt på med, hvor rart det føles at planlægge. Du kan have et dejligt år med et kongeriges historie og aldrig møde et menneske i det. Hvis du har planlagt i tre weekender, så skriv en scene i den fjerde. Du kan vende tilbage til landkortene på mandag."
  },
  {
   "heading": "Et muligt svar på øvelsen",
   "body": "Øvelsen herunder beder om fire punkter og én linje om noget, du ikke ved. Prøv din egen først. Den her handler om en svømmelærer.\n\n**Begyndelsen.** Mrs. Okoye har lært børn at svømme i tredive år. En mandag står en mand på halvfjerds i køen sammen med de seksårige.\n\n**Ønsket.** Hun vil have ham til at give op på en høflig måde, for børnene griner, og hun har ansvaret for dem alle.\n\n**Vendingen.** Han fortæller hende, at hans barnebarn bor på en båd, og at han aldrig har besøgt hende.\n\n**En mulig slutning.** Den sidste svømmetime er ikke i bassinet.\n\n**Hvad jeg ikke ved:** hvorfor hun er så sikker på, at han ikke kan lære det.\n\nDen sidste linje er den interessante. Måske lærte hun engang nogen at svømme, som aldrig kom tilbage. Måske kan hun ikke selv svømme i åbent vand. Den, der skriver, behøver ikke at beslutte sig i dag, men det er nok det, fortællingen handler om.\n\nHvis det, du ikke ved, gør dig nysgerrig, så lad det stå åbent, og begynd. Du får lyst til at finde ud af det, og det er en god grund til at komme tilbage i morgen."
  }
 ],
 "example": {
  "title": "Skatteøen",
  "author": "Robert Louis Stevenson",
  "text": "Læs de første kapitler, og lav en plan over bogen undervejs: én linje for hvert kapitel, kun hvad der sker. Stop efter kapitel 6. Så har du begyndelsen, ønsket og et landkort. Skriv derefter ned, hvordan du tror, det ender, og læs videre for at se, om Stevenson er enig med dig.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Fire punkter og et spørgsmål",
  "text": "Tag et lille kort eller bagsiden af en kuvert. Skriv fire punkter til en fortælling, med en eller to sætninger til hvert.\n\n- Begyndelsen\n- Ønsket\n- Vendingen\n- En mulig slutning\n\nSkriv under dem én ting, som du ikke ved endnu.\n\nSæt så kortet, hvor du kan se det, og skriv de første ti linjer af fortællingen, før planen bliver for behagelig.\n\nVil du have begge dele samlet, så begynd på en fortælling på {{productName}}, og læg de fire punkter i planen for det første kapitel.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Sådan planlægger du en fortælling: disposition i fire punkter",
  "description": "Planlæg en fortælling uden en lang disposition: fire udfyldte punkter, arkitekter og gartnere, og hvad du gør, når fortællingen ændrer sig.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Eine Geschichte planen, auch wenn du Pläne nicht magst
select pg_temp.publish_guide_translation('planning-without-a-plan', 'de', $json${
 "title": "Eine Geschichte planen, auch wenn du Pläne nicht magst",
 "summary": "Ein Plan mit vier Punkten, schon ausgefüllt, und was du tust, wenn deine Geschichte ihn verlässt.",
 "subtitle": "Wie viel Plan eine Geschichte braucht, eine Gliederung mit vier Punkten, die du heute ausfüllen kannst, und ein Weg, rückwärts zu planen, wenn du schon geschrieben hast.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "Um eine Geschichte zu planen, brauchst du vier Dinge: wo sie anfängt, was deine Hauptfigur will, eine Wendung in der Mitte und ein Ende, das vielleicht stimmt. Du kannst sie auf die Rückseite eines Briefumschlags schreiben und jedes später ändern.\n\nDas reicht zum Anfangen. Manche brauchen viel mehr, eine Karte für jede Szene, und manche weniger. Einem fertigen Buch sieht niemand an, welche Sorte Mensch es geschrieben hat.\n\nLies das hier also als Pläne in verschiedenen Größen. Probier zuerst die kleinste an.",
 "steps": [
  {
   "heading": "Die Schatzinsel begann mit einer Landkarte",
   "body": "In einem verregneten Sommer setzte sich Robert Louis Stevenson hin, um mit einem Schuljungen zu malen. Er zeichnete eine Insel, malte sie aus und schrieb einen Namen darauf: die Schatzinsel. Während er sie ansah, bemerkte er auf einmal Menschen, die sich zwischen den Bäumen bewegten.\n\n> Ehe ich michs versah, hatte ich Papier vor mir und schrieb eine Liste von Kapiteln.\n\nEr schrieb fünfzehn Kapitel in fünfzehn Tagen. Dann, im sechzehnten, war nichts mehr da. „Mein Mund war leer“, sagt er. Er legte die Geschichte weg, ging auf Reisen und las die Romane anderer Leute. Eines Morgens setzte er sich wieder hin, und der Rest kam, ein Kapitel am Tag.\n\nDas erzählt er selbst in einem Essay darüber, wie er [*Die Schatzinsel*](/s/treasure-island-tiquoi) schrieb. Darin steckt fast alles, was man über Pläne wissen sollte.\n\n- Sein Plan war ein Bild und eine Liste.\n- Damit kam er in Gang, und damit kam er etwa bis zur Hälfte.\n- Als der Plan zu Ende war, war die Geschichte nicht kaputt. Stevenson brauchte eine Pause und einen neuen Blick.\n\nEr erzählt auch, wie oft er schon vorher eine Liste von Kapiteln gemacht hatte, „und weiter wurde nichts daraus“. Wenn bei dir also ein paar davon in der Schublade liegen, bist du in guter Gesellschaft."
  },
  {
   "heading": "Architekt oder Gärtner: Was bist du?",
   "body": "Wer schreibt, teilt sich gern in zwei Gruppen ein. Auf Englisch heißen sie *Plotter* und *Pantser*. Plotter planen die Handlung, bevor sie schreiben. Pantser erfinden sie unterwegs, aus dem Bauch heraus. Der Romanautor George R. R. Martin nennt sie Architekten und Gärtner: Die einen zeichnen zuerst das Haus, die anderen pflanzen einen Samen und warten ab, was daraus wächst.\n\nBeides klappt, und beides hat einen schwachen Punkt.\n\n- **Mit einem großen Plan** verirrst du dich selten. Aber die Geschichte kann sich wie Hausaufgaben anfühlen, weil du alles schon weißt.\n- **Ohne Plan** bist du so überrascht wie die Leute, die dich lesen. Aber vielleicht schreibst du sechzig Seiten in eine Richtung, die an einer Wand endet.\n\nDie meisten sind irgendwo dazwischen, und das ändert sich auch. Einen Krimi planst du vielleicht genau, weil die Spuren passen müssen, und eine Liebesgeschichte schreibst du nur mit einem ersten Satz.\n\nWenn du nicht weißt, was du bist, denk daran, wie du reist. Buchst du das Hotel, oder schaust du, wohin der Abend dich bringt? Fang dort an und borg dir ein bisschen von der anderen Seite."
  },
  {
   "heading": "Eine Geschichte in vier Punkten gliedern",
   "body": "Hier ist ein Plan, der auf eine kleine Karte passt.\n\n1. **Der Anfang.** Um wen geht es, und was ändert sich für diese Person?\n2. **Der Wunsch.** Was will sie deshalb bekommen oder tun?\n3. **Die Wendung.** Was lässt sie die Sache anders sehen, irgendwo in der Mitte?\n4. **Ein mögliches Ende.** Wohin könnte das alles führen?\n\nDie Wendung lassen die meisten weg, dabei ist sie das Nützlichste. Ohne sie hast du einen Anfang und ein Ende und dazwischen eine lange graue Straße. Mit einer Wendung hast du etwas, worauf du zuschreiben kannst, wenn der Anfang aufgebraucht ist.\n\nAuch das Wort *möglich* zählt. Ein Ende in einem Plan ist wie ein Berg, auf den du zugehst. Er gibt dir eine Richtung. Vielleicht findest du unterwegs einen See und bleibst dort."
  },
  {
   "heading": "Die vier Punkte, ausgefüllt",
   "body": "Das ist eine Geschichte über Tomas. Er ist 13 und trägt vor der Schule Zeitungen aus.\n\n1. **Der Anfang.** Vor der Tür von Nummer 40 liegt noch die Zeitung von gestern. Und die von vorgestern auch.\n2. **Der Wunsch.** Tomas will herausfinden, was mit der Frau passiert ist, die dort wohnt. Er hat sie nie gesehen, aber jeden Dezember legt sie ihm einen Umschlag mit einer Münze und einem Witz hin.\n3. **Die Wendung.** Es geht ihr gut. Sie hat die Zeitungen liegen lassen, weil sie wollte, dass jemand klingelt.\n4. **Ein mögliches Ende.** Er klingelt jetzt jeden Morgen. Auf der letzten Seite liegen die Zeitungen vor seiner eigenen Tür, und sie ist es, die klingelt.\n\nDas waren weniger als hundertfünfzig Wörter, und du könntest jetzt losschreiben. Sieh dir an, was wir nicht wissen: wie sie heißt, warum niemand sie besucht, ob Tomas Freunde hat, wie die Witze sind. Ein Plan mit Löchern lässt dir etwas, worauf du dich freuen kannst.\n\nAchte auf die Wendung. Davor glaubt er, dass er sie rettet. Danach ist die Frage, wer wen braucht."
  },
  {
   "heading": "Was du tust, wenn deine Geschichte den Plan verlässt",
   "body": "Nehmen wir an, du hast drei Kapitel über Tomas geschrieben. Im dritten kommt seine kleine Schwester mit, weil sie nicht schlafen kann, und sie ist so lustig, dass du sie in jeder Szene haben willst. Im Plan steht sie nicht.\n\nDu kannst Verschiedenes tun.\n\n- **Geh ihr nach.** Schreib ein Kapitel und schau, ob die Geschichte besser wird oder nur länger.\n- **Pass den Plan an.** Was wäre, wenn sie klingelt, weil Tomas sich nicht traut? Dann gehört die Wendung ihr.\n- **Heb sie auf.** Notier sie dir für die nächste Geschichte.\n\nEin Plan ist eine Vermutung aus der Zeit, als du diese Leute noch nicht kanntest. Jetzt kennst du sie besser. Wenn eine Figur nicht tun will, was der Plan sagt, hat sie vielleicht recht, und es lohnt sich zu fragen, warum.\n\nDann hilft es, zum zweiten Punkt zurückzugehen. Was will Tomas *jetzt*? Solange du das beantworten kannst, hast du dich nicht verirrt. Du bist nur woanders."
  },
  {
   "heading": "Nur das nächste Kapitel planen",
   "body": "Wenn vier Punkte zu wenig sind und eine ganze Gliederung zu viel, gibt es eine Größe dazwischen. Plane nur das nächste Kapitel.\n\nWenn du für heute aufhörst, lass dir drei kurze Zeilen da.\n\n> Tomas klingelt bei Nummer 40.\n>\n> Niemand macht auf, aber er hört, wie ein Radio ausgeht.\n>\n> Er kommt zu spät zur Schule und kann nicht sagen, warum.\n\nMorgen fängst du nicht mit einer leeren Seite an. Du fängst mit einem Radio an.\n\nDas ist wie Autofahren bei Nacht. Die Scheinwerfer zeigen dir nur das nächste Stück Straße, und so kommst du durch ein ganzes Land. Sieh ab und zu nach deinem möglichen Ende, falls die Straße inzwischen in die andere Richtung führt."
  },
  {
   "heading": "Rückwärts planen: Schreib den Plan hinterher",
   "body": "Das hier gefällt oft gerade denen, die Pläne hassen. Schreib zuerst und mach den Plan aus dem, was du hast. Auf Englisch heißt das *Reverse Outline*, eine Gliederung im Nachhinein.\n\nNotier nach jedem Kapitel in einer Zeile, was darin passiert ist. Nur was passiert ist, nicht was es bedeutet.\n\n> 1. Tomas sieht zwei Zeitungen vor Nummer 40.\n> 2. Er fragt die Nachbarn. Niemand weiß, wie sie heißt.\n> 3. Er nimmt seine Schwester mit.\n> 4. Er fragt noch einmal die Nachbarn.\n\nDu siehst es sofort: Kapitel 4 ist Kapitel 2 in einer anderen Jacke. In vierzig Seiten Text findet man das viel schwerer.\n\nAuf {{productName}} gibt es für diese Zeile einen Platz. Wenn du ein Kapitel schreibst, such nach „Plan für dieses Kapitel“. Nur du kannst ihn sehen. Schreib deine Zeile in „Zusammenfassung“, wenn das Kapitel fertig ist. Nach zehn Kapiteln hast du eine Gliederung und musstest nie eine machen.\n\nAm besten liest du sie, wenn du ungefähr ein Drittel hinter dir hast. Dann kennst du die Geschichte, und es ist noch Zeit, sie zu ändern."
  },
  {
   "heading": "Größere Pläne, wenn du einen willst",
   "body": "Für eine lange Geschichte oder eine mit Geheimnissen willst du vielleicht mehr. Hier sind drei Wege, die Karte wachsen zu lassen.\n\n**Eine Liste der Szenen.** Schreib eine Zeile für jede Szene, die du schon vor dir siehst, egal in welcher Reihenfolge. Lass leere Zeilen für die, die du noch nicht siehst. Die Nummern haben Zeit.\n\n**Eine Seite für jede Person.** Was will sie? Was verbirgt sie? Viele Handlungen entstehen aus zwei solchen Seiten, die nebeneinanderliegen.\n\n**Ein Datum für alles.** Wenn jemand geboren wird, stirbt, umzieht oder lügt, schreib auf, wann. Krimis, Familiengeschichten und Zeitreisen werden es dir danken.\n\nSei ein bisschen vorsichtig damit, wie gut sich Planen anfühlt. Du kannst ein wunderbares Jahr mit der Geschichte eines Königreichs verbringen und darin nie einem Menschen begegnen. Wenn du drei Wochenenden geplant hast, schreib am vierten eine Szene. Am Montag darfst du zurück zu den Landkarten."
  },
  {
   "heading": "Eine mögliche Antwort auf die Übung",
   "body": "Die Übung unten verlangt vier Punkte und eine Zeile über etwas, das du nicht weißt. Probier zuerst deine eigene. In dieser hier geht es um eine Schwimmlehrerin.\n\n**Der Anfang.** Mrs. Okoye bringt seit dreißig Jahren Kindern das Schwimmen bei. Am Montag steht ein Mann von siebzig in der Reihe mit den Sechsjährigen.\n\n**Der Wunsch.** Sie will, dass er höflich aufgibt, denn die Kinder lachen, und sie ist für alle verantwortlich.\n\n**Die Wendung.** Er erzählt ihr, dass seine Enkelin auf einem Boot lebt und dass er sie noch nie besucht hat.\n\n**Ein mögliches Ende.** Die letzte Schwimmstunde findet nicht im Schwimmbad statt.\n\n**Was ich nicht weiß:** warum sie so sicher ist, dass er es nicht lernen kann.\n\nDie letzte Zeile ist die spannende. Vielleicht hat sie einmal jemandem das Schwimmen beigebracht, der nie zurückkam. Vielleicht kann sie selbst nicht im offenen Wasser schwimmen. Das muss heute noch niemand entscheiden, aber wahrscheinlich geht es in der Geschichte genau darum.\n\nWenn dich das, was du nicht weißt, neugierig macht, lass es offen und fang an. Du wirst es herausfinden wollen, und das ist ein guter Grund, morgen wiederzukommen."
  }
 ],
 "example": {
  "title": "Die Schatzinsel",
  "author": "Robert Louis Stevenson",
  "text": "Lies die ersten Kapitel und mach dabei einen Plan des Buches: eine Zeile für jedes Kapitel, nur was passiert. Hör nach Kapitel 6 auf. Dann hast du den Anfang, den Wunsch und eine Landkarte. Schreib nun auf, wie es deiner Meinung nach ausgeht, und lies weiter, um zu sehen, ob Stevenson dir zustimmt.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Vier Punkte und eine Frage",
  "text": "Nimm eine kleine Karte oder die Rückseite eines Umschlags. Schreib vier Punkte für eine Geschichte auf, mit ein oder zwei Sätzen zu jedem.\n\n- Der Anfang\n- Der Wunsch\n- Die Wendung\n- Ein mögliches Ende\n\nSchreib darunter eine Sache, die du noch nicht weißt.\n\nStell die Karte dann so hin, dass du sie siehst, und schreib die ersten zehn Zeilen der Geschichte, bevor der Plan zu gemütlich wird.\n\nWenn du beides zusammen haben willst, fang auf {{productName}} eine Geschichte an und setz die vier Punkte in den Plan für das erste Kapitel.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Eine Geschichte planen: eine einfache Gliederung in vier Punkten",
  "description": "Geschichte planen ohne lange Gliederung: vier Punkte, schon ausgefüllt, dazu Architekten und Gärtner und was du tust, wenn sich alles ändert.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Comment faire le plan d’une histoire, même sans aimer les plans
select pg_temp.publish_guide_translation('planning-without-a-plan', 'fr', $json${
 "title": "Comment faire le plan d’une histoire, même sans aimer les plans",
 "summary": "Un plan en quatre points, déjà rempli, et quoi faire quand ton histoire s’en écarte.",
 "subtitle": "De combien de plan une histoire a besoin, un plan en quatre points à remplir dès aujourd’hui, et une façon de planifier à l’envers une fois que tu as écrit.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "Pour planifier une histoire, il te faut quatre choses : où elle commence, ce que veut ton personnage principal, un tournant au milieu et une fin qui sera peut-être la bonne. Tu peux les noter au dos d’une enveloppe, et changer chacune plus tard.\n\nÇa suffit pour commencer. Certaines personnes ont besoin de beaucoup plus, avec une fiche pour chaque scène, et d’autres de moins. Devant un livre terminé, personne ne peut deviner de quelle sorte de tête il est sorti.\n\nAlors prends ce guide comme une série de plans en plusieurs tailles. Essaie d’abord la plus petite.",
 "steps": [
  {
   "heading": "L’Île au trésor a commencé par une carte",
   "body": "Un été de pluie, Robert Louis Stevenson s’assit pour peindre avec un écolier. Il dessina une île, la mit en couleurs et écrivit un nom dessus : l’Île au trésor. En la regardant, il se mit à voir des gens bouger entre les arbres.\n\n> Avant même de m’en rendre compte, j’avais du papier devant moi et j’écrivais une liste de chapitres.\n\nIl écrivit quinze chapitres en quinze jours. Puis, au seizième, il ne resta plus rien. « Ma bouche était vide », dit-il. Il rangea l’histoire, partit en voyage et lut les romans des autres. Un matin, il se rassit, et le reste vint au rythme d’un chapitre par jour.\n\nIl le raconte lui-même dans un essai sur l’écriture de [*L’Île au trésor*](/s/treasure-island-tiquoi). On y trouve presque tout ce qu’il est utile de savoir sur les plans.\n\n- Son plan, c’était un dessin et une liste.\n- Ce plan l’a lancé, et l’a porté à peu près jusqu’à la moitié.\n- Quand il n’y a plus eu de plan, l’histoire n’était pas fichue. Il fallait à Stevenson du repos et un nouveau regard.\n\nIl dit aussi combien de fois il avait déjà fait une liste de chapitres, « et la chose n’était pas allée plus loin ». Alors si tu en as quelques-unes au fond d’un tiroir, tu es en bonne compagnie."
  },
  {
   "heading": "Architecte ou jardinier : et toi ?",
   "body": "Quand on écrit, on aime bien se ranger dans l’un de deux groupes. Le romancier George R. R. Martin les appelle les architectes et les jardiniers : les uns dessinent d’abord la maison, les autres plantent une graine et attendent de voir ce qui pousse. En anglais, on dit aussi *plotters*, qui préparent l’intrigue avant d’écrire, et *pantsers*, qui l’inventent en route, au feeling.\n\nLes deux fonctionnent, et les deux ont un point faible.\n\n- **Avec un grand plan,** on se perd rarement. Mais l’histoire peut ressembler à des devoirs, parce qu’on sait déjà tout.\n- **Sans plan,** la surprise est aussi grande pour toi que pour les autres. Mais tu risques d’écrire soixante pages dans une direction qui finit contre un mur.\n\nLa plupart des gens sont quelque part entre les deux, et ils bougent. Tu peux préparer une enquête avec soin, parce que les indices doivent coller, et écrire une histoire d’amour avec une première phrase pour tout bagage.\n\nSi tu ne sais pas où te placer, pense à ta façon de voyager. Tu réserves l’hôtel, ou tu vois où la soirée te mène ? Pars de là, et emprunte un peu à l’autre côté."
  },
  {
   "heading": "Comment faire un plan d’histoire en quatre points",
   "body": "Voici un plan qui tient sur une petite fiche.\n\n1. **Le début.** De qui parle l’histoire, et qu’est-ce qui change pour cette personne ?\n2. **L’envie.** Qu’est-ce qu’elle essaie d’obtenir ou de faire à cause de ça ?\n3. **Le tournant.** Qu’est-ce qui lui fait voir les choses autrement, vers le milieu ?\n4. **Une fin possible.** Où est-ce que tout ça pourrait mener ?\n\nLe tournant, c’est ce qu’on oublie le plus souvent, et c’est le plus utile. Sans lui, tu as un début et une fin, avec une longue route grise entre les deux. Un tournant te donne une direction quand le début est épuisé.\n\nLe mot *possible* compte aussi. Dans un plan, une fin est comme une montagne vers laquelle on marche. Elle donne un cap. En route, tu trouveras peut-être un lac, et tu y resteras."
  },
  {
   "heading": "Les quatre points, remplis",
   "body": "C’est l’histoire de Tomas, qui a 13 ans et distribue des journaux avant l’école.\n\n1. **Le début.** Au numéro 40, le journal d’hier est toujours devant la porte. Celui d’avant-hier aussi.\n2. **L’envie.** Tomas veut savoir ce qui est arrivé à la femme qui habite là. Il ne l’a jamais vue, mais chaque année, en décembre, elle lui laisse une enveloppe avec une pièce et une blague.\n3. **Le tournant.** Elle va bien. Elle a laissé les journaux là parce qu’elle voulait que quelqu’un sonne.\n4. **Une fin possible.** Il se met à sonner tous les matins. À la dernière page, c’est devant sa porte à lui que les journaux s’entassent, et c’est elle qui sonne.\n\nIl a fallu moins de cent cinquante mots, et tu pourrais te mettre à écrire tout de suite. Regarde ce qu’on ne sait pas : comment elle s’appelle, pourquoi personne ne vient la voir, si Tomas a des amis, à quoi ressemblent les blagues. Un plan avec des trous te laisse quelque chose à attendre avec impatience.\n\nObserve le tournant. Avant, Tomas croit qu’il la sauve. Après, la question est de savoir qui a besoin de qui."
  },
  {
   "heading": "Que faire quand ton histoire quitte le plan",
   "body": "Imaginons que tu aies écrit trois chapitres sur Tomas. Dans le troisième, sa petite sœur l’accompagne parce qu’elle n’arrive pas à dormir, et elle est si drôle que tu la veux dans chaque scène. Elle n’est pas dans le plan.\n\nTu as plusieurs possibilités.\n\n- **La suivre.** Écris un chapitre et regarde si l’histoire devient meilleure ou seulement plus longue.\n- **Changer le plan.** Et si c’était elle qui sonnait, parce que Tomas n’ose pas ? Le tournant est alors à elle.\n- **La garder pour plus tard.** Mets-la dans une note pour la prochaine histoire.\n\nUn plan, c’est une supposition que tu as faite avant de connaître ces gens. Maintenant, tu les connais mieux. Si un personnage refuse de faire ce que dit le plan, il a peut-être raison, et ça vaut la peine de se demander pourquoi.\n\nRevenir au deuxième point peut aider. Qu’est-ce que Tomas veut *maintenant* ? Tant que tu peux répondre, tu n’as pas perdu ton chemin. Tu es juste ailleurs."
  },
  {
   "heading": "Prévoir un seul chapitre d’avance",
   "body": "Si quatre points, c’est trop peu, et un plan complet, c’est trop, il existe une taille entre les deux. Ne prévois que le prochain chapitre.\n\nQuand tu t’arrêtes pour la journée, laisse-toi trois lignes courtes.\n\n> Tomas sonne au numéro 40.\n>\n> Personne n’ouvre, mais il entend une radio qu’on éteint.\n>\n> Il arrive en retard à l’école, et il ne peut pas dire pourquoi.\n\nDemain, tu ne commenceras pas par une page vide. Tu commenceras par une radio.\n\nC’est comme conduire la nuit. Les phares ne montrent que le prochain bout de route, et on peut traverser tout un pays comme ça. Regarde quand même ta fin possible de temps en temps, au cas où la route aurait fait demi-tour."
  },
  {
   "heading": "Le plan à l’envers : écris-le après",
   "body": "Voici une chose que les gens qui détestent les plans aiment souvent. Écris d’abord, et fais le plan avec ce que tu as. En anglais, ça s’appelle un *reverse outline*, un plan à l’envers.\n\nAprès chaque chapitre, note en une ligne ce qui s’y est passé. Seulement ce qui s’est passé, pas ce que ça veut dire.\n\n> 1. Tomas voit deux journaux devant le numéro 40.\n> 2. Il interroge les voisins. Personne ne sait comment elle s’appelle.\n> 3. Il emmène sa sœur avec lui.\n> 4. Il interroge encore les voisins.\n\nÇa saute aux yeux : le chapitre 4, c’est le chapitre 2 avec un autre manteau. Dans quarante pages de texte, c’est beaucoup plus dur à repérer.\n\nSur {{productName}}, il y a une place pour cette ligne. Quand tu écris un chapitre, cherche « Plan de ce chapitre ». Il n’y a que toi qui peux le voir. Écris ta ligne dans « Résumé » quand le chapitre est fini. Au bout de dix chapitres, tu as un plan, sans jamais avoir dû en faire un.\n\nLe meilleur moment pour le relire, c’est quand tu en es à peu près au tiers. Tu connais alors l’histoire, et il est encore temps de la changer."
  },
  {
   "heading": "Des plans plus grands, si tu en as envie",
   "body": "Pour une longue histoire, ou une histoire à secrets, tu voudras peut-être plus. Voici trois façons de faire grandir la fiche.\n\n**Une liste de scènes.** Écris une ligne pour chaque scène que tu vois déjà, dans n’importe quel ordre. Laisse des lignes vides pour celles que tu ne vois pas. Les numéros peuvent attendre.\n\n**Une page sur chaque personne.** Qu’est-ce qu’elle veut ? Qu’est-ce qu’elle cache ? Beaucoup d’intrigues naissent de deux pages comme celles-là, posées côte à côte.\n\n**Une date pour tout.** Si quelqu’un naît, meurt, déménage ou ment, note quand. Les enquêtes, les familles et les voyages dans le temps te diront merci.\n\nMéfie-toi un peu du plaisir de planifier. On peut passer une année merveilleuse sur l’histoire d’un royaume sans jamais y rencontrer personne. Si tu as planifié pendant trois week-ends, écris une scène le quatrième. Tu pourras revenir aux cartes lundi."
  },
  {
   "heading": "Une réponse possible à l’exercice",
   "body": "L’exercice ci-dessous demande quatre points et une ligne sur une chose que tu ne sais pas. Essaie d’abord le tien. Celui-ci parle d’une professeure de natation.\n\n**Le début.** Mrs. Okoye apprend à nager aux enfants depuis trente ans. Un lundi, un homme de soixante-dix ans fait la queue avec les enfants de six ans.\n\n**L’envie.** Elle veut qu’il renonce poliment, parce que les enfants rient et qu’elle est responsable de tout le monde.\n\n**Le tournant.** Il lui raconte que sa petite-fille vit sur un bateau, et qu’il n’est jamais allé la voir.\n\n**Une fin possible.** La dernière leçon n’a pas lieu à la piscine.\n\n**Ce que je ne sais pas :** pourquoi elle est si sûre qu’il ne peut pas apprendre.\n\nLa dernière ligne est la plus intéressante. Peut-être qu’elle a appris à nager à quelqu’un qui n’est jamais revenu. Peut-être qu’elle-même ne sait pas nager en eau libre. Rien n’oblige à décider aujourd’hui, mais c’est sans doute de ça que parle l’histoire.\n\nSi la chose que tu ne sais pas éveille ta curiosité, laisse-la ouverte et commence. Tu auras envie de savoir, et c’est une bonne raison de revenir demain."
  }
 ],
 "example": {
  "title": "L’Île au trésor",
  "author": "Robert Louis Stevenson",
  "text": "Lis les premiers chapitres et fais le plan du livre au fur et à mesure : une ligne par chapitre, seulement ce qui se passe. Arrête-toi après le chapitre 6. Tu auras le début, l’envie et une carte. Note alors comment tu penses que ça finit, puis continue ta lecture pour voir si Stevenson pense comme toi.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Quatre points et une question",
  "text": "Prends une petite fiche ou le dos d’une enveloppe. Écris les quatre points d’une histoire, avec une ou deux phrases pour chacun.\n\n- Le début\n- L’envie\n- Le tournant\n- Une fin possible\n\nEn dessous, écris une chose que tu ne sais pas encore.\n\nPose ensuite la fiche là où tu peux la voir et écris les dix premières lignes de l’histoire, avant que le plan devienne trop confortable.\n\nPour garder les deux ensemble, commence une histoire sur {{productName}} et mets les quatre points dans le plan du premier chapitre.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Comment faire le plan d’une histoire en quatre points simples",
  "description": "Planifier une histoire sans long plan : quatre points déjà remplis, architectes et jardiniers, et quoi faire quand l’histoire change en route.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo planificar una historia, aunque no te gusten los planes
select pg_temp.publish_guide_translation('planning-without-a-plan', 'es', $json${
 "title": "Cómo planificar una historia, aunque no te gusten los planes",
 "summary": "Un plan de cuatro puntos, ya relleno, y qué hacer cuando tu historia se sale de él.",
 "subtitle": "Cuánto plan necesita una historia, un esquema de cuatro puntos que puedes rellenar hoy mismo y una manera de planificar al revés cuando ya has escrito.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "Para planificar una historia necesitas cuatro cosas: dónde empieza, qué quiere tu personaje principal, un giro hacia el medio y un final que quizá sea el bueno. Puedes escribirlas en el reverso de un sobre y cambiar cada una más adelante.\n\nCon eso basta para empezar. Hay quien necesita mucho más, con una ficha para cada escena, y hay quien necesita menos. Ante un libro terminado, nadie sabe decir qué clase de persona lo escribió.\n\nAsí que lee esto como un conjunto de planes de distintos tamaños. Pruébate primero el más pequeño.",
 "steps": [
  {
   "heading": "La isla del tesoro empezó con un mapa",
   "body": "Un verano lluvioso, Robert Louis Stevenson se sentó a pintar con un niño que iba a la escuela. Dibujó una isla, la coloreó y le puso un nombre: la isla del tesoro. Mientras la miraba, empezó a ver gente que se movía entre los árboles.\n\n> Cuando me di cuenta, tenía unos papeles delante y estaba escribiendo una lista de capítulos.\n\nEscribió quince capítulos en quince días. Luego, en el decimosexto, no quedaba nada. “Mi boca estaba vacía”, dice. Guardó la historia, se fue de viaje y leyó novelas de otras personas. Una mañana volvió a sentarse, y el resto llegó a razón de un capítulo por día.\n\nLo cuenta él mismo en un ensayo sobre cómo escribió [*La isla del tesoro*](/s/treasure-island-tiquoi). Ahí está casi todo lo que vale la pena saber sobre los planes.\n\n- Su plan era un dibujo y una lista.\n- Le sirvió para arrancar y lo llevó más o menos hasta la mitad.\n- Cuando se le acabó, la historia no estaba rota. Stevenson necesitaba un descanso y otra mirada.\n\nTambién dice cuántas veces había hecho antes una lista de capítulos “y la cosa no había ido más allá”. Así que, si tienes unas cuantas en un cajón, estás en buena compañía."
  },
  {
   "heading": "¿Escribes con mapa o con brújula?",
   "body": "A quienes escriben les gusta dividirse en dos grupos. En español se habla de escribir con mapa o con brújula: con mapa, preparas la trama antes de escribir; con brújula, la vas inventando por el camino. En inglés se llaman *plotters* y *pantsers*. El novelista George R. R. Martin habla de arquitectos y jardineros: unos dibujan primero la casa, y otros plantan una semilla y esperan a ver qué sale.\n\nLas dos cosas funcionan, y las dos tienen un punto débil.\n\n- **Con un gran plan** es raro perderse. Pero la historia puede parecer una tarea de clase, porque ya lo sabes todo.\n- **Sin plan** la sorpresa es tan grande para ti como para quien te lee. Pero puedes escribir sesenta páginas en una dirección que acaba en un muro.\n\nLa mayoría está en algún punto intermedio, y se va moviendo. Quizá planifiques con cuidado una historia de misterio, porque las pistas tienen que encajar, y escribas una historia de amor con solo una primera frase.\n\nSi no sabes cuál es tu caso, piensa en cómo viajas. ¿Reservas el hotel o vas viendo adónde te lleva la noche? Empieza por ahí y toma prestado algo del otro lado."
  },
  {
   "heading": "Cómo hacer un esquema en cuatro puntos",
   "body": "Este es un plan que cabe en una ficha pequeña.\n\n1. **El comienzo.** ¿De quién trata y qué cambia para esa persona?\n2. **El deseo.** ¿Qué intenta conseguir o hacer por eso?\n3. **El giro.** ¿Qué hace que lo vea de otra manera, más o menos hacia el medio?\n4. **Un final posible.** ¿Adónde podría llevar todo?\n\nEl giro es el que la gente se deja fuera, y es el más útil. Sin él tienes un comienzo y un final con una larga carretera gris entre los dos. Un giro te da algo hacia lo que escribir cuando el comienzo se agota.\n\nLa palabra *posible* también importa. En un plan, un final es como una montaña hacia la que caminas. Te da una dirección. Quizá encuentres un lago por el camino y decidas quedarte allí."
  },
  {
   "heading": "Los cuatro puntos, rellenos",
   "body": "Esta es una historia sobre Tomás, que tiene 13 años y reparte periódicos antes de ir a clase.\n\n1. **El comienzo.** En el número 40, el periódico de ayer sigue delante de la puerta. El de anteayer, también.\n2. **El deseo.** Tomás quiere averiguar qué le ha pasado a la mujer que vive ahí. No la ha visto nunca, pero cada diciembre le deja un sobre con una moneda y un chiste.\n3. **El giro.** Ella está bien. Dejó ahí los periódicos porque quería que alguien llamara al timbre.\n4. **Un final posible.** Él empieza a llamar todas las mañanas. En la última página, los periódicos están delante de la puerta de él, y quien llama es ella.\n\nHan hecho falta menos de ciento cincuenta palabras, y ya podrías ponerte a escribir. Mira lo que no sabemos: cómo se llama ella, por qué nadie la visita, si Tomás tiene amigos, cómo son los chistes. Un plan con huecos te deja algo que esperar con ganas.\n\nFíjate en el giro. Antes de él, Tomás cree que la está salvando. Después, la pregunta es quién necesita a quién."
  },
  {
   "heading": "Qué hacer cuando tu historia se sale del plan",
   "body": "Digamos que has escrito tres capítulos sobre Tomás. En el tercero va con él su hermana pequeña porque no puede dormir, y es tan graciosa que la quieres en todas las escenas. En el plan no está.\n\nTienes varias opciones.\n\n- **Síguela.** Escribe un capítulo y mira si la historia mejora o solo se alarga.\n- **Cambia el plan.** ¿Y si es ella quien llama al timbre, porque Tomás no se atreve? Entonces el giro es suyo.\n- **Guárdala.** Ponla en una nota para la próxima historia.\n\nUn plan es una suposición que hiciste antes de conocer a estas personas. Ahora las conoces mejor. Si un personaje se niega a hacer lo que dice el plan, puede que tenga razón, y vale la pena preguntarse por qué.\n\nAyuda volver al segundo punto. ¿Qué quiere Tomás *ahora*? Mientras puedas responder a eso, no te has perdido. Solo estás en otro sitio."
  },
  {
   "heading": "Planifica solo el capítulo siguiente",
   "body": "Si cuatro puntos son poco y un esquema completo es demasiado, hay un tamaño intermedio. Planifica solo el capítulo que viene.\n\nCuando termines por hoy, déjate tres líneas cortas.\n\n> Tomás llama al timbre del número 40.\n>\n> No abre nadie, pero oye que apagan una radio.\n>\n> Llega tarde a clase y no puede decir por qué.\n\nMañana no empezarás con una página en blanco. Empezarás con una radio.\n\nEs como conducir de noche. Los faros solo te enseñan el siguiente tramo de carretera, y así se puede cruzar un país entero. Eso sí, mira de vez en cuando tu final posible, por si la carretera ha dado la vuelta."
  },
  {
   "heading": "El esquema al revés: escribe el plan después",
   "body": "Esto suele gustarles a quienes odian los planes. Escribe primero y haz el plan con lo que tienes. En inglés se llama *reverse outline*, un esquema al revés.\n\nDespués de cada capítulo, apunta en una línea qué pasó en él. Solo lo que pasó, no lo que significa.\n\n> 1. Tomás ve dos periódicos en el número 40.\n> 2. Pregunta a los vecinos. Nadie sabe cómo se llama ella.\n> 3. Lleva a su hermana con él.\n> 4. Pregunta otra vez a los vecinos.\n\nSe ve enseguida: el capítulo 4 es el capítulo 2 con otra chaqueta. En cuarenta páginas de texto cuesta mucho más encontrarlo.\n\nEn {{productName}} hay un lugar para esa línea. Cuando escribas un capítulo, busca “Plan de este capítulo”. Solo tú puedes verlo. Escribe tu línea en “Resumen” cuando el capítulo esté listo. Después de diez capítulos tienes un esquema, y nunca has tenido que hacer uno.\n\nEl mejor momento para leerlo es cuando llevas más o menos un tercio. Ya conoces la historia y todavía hay tiempo de cambiarla."
  },
  {
   "heading": "Planes más grandes, si quieres uno",
   "body": "Para una historia larga, o para una con secretos, quizá quieras más. Aquí tienes tres maneras de hacer crecer la ficha.\n\n**Una lista de escenas.** Escribe una línea por cada escena que ya ves, en cualquier orden. Deja líneas vacías para las que no ves. Los números pueden esperar.\n\n**Una página sobre cada persona.** ¿Qué quiere? ¿Qué esconde? Muchas tramas salen de dos páginas de estas, una al lado de la otra.\n\n**Una fecha para todo.** Si alguien nace, muere, se muda o miente, apunta cuándo. Los misterios, las familias y los viajes en el tiempo te lo agradecerán.\n\nTen un poco de cuidado con lo bien que se siente planificar. Puedes pasar un año maravilloso con la historia de un reino y no llegar a conocer a nadie en él. Si llevas tres fines de semana planificando, el cuarto escribe una escena. El lunes puedes volver a los mapas."
  },
  {
   "heading": "Una posible respuesta al ejercicio",
   "body": "El ejercicio de abajo pide cuatro puntos y una línea sobre algo que no sabes. Prueba primero con el tuyo. Este trata de una profesora de natación.\n\n**El comienzo.** Mrs. Okoye lleva treinta años enseñando a nadar a niños. El lunes, un hombre de setenta años está en la fila con los de seis.\n\n**El deseo.** Ella quiere que él se rinda con educación, porque los niños se ríen y ella es responsable de todos.\n\n**El giro.** Él le cuenta que su nieta vive en un barco y que nunca ha ido a visitarla.\n\n**Un final posible.** La última clase no es en la piscina.\n\n**Lo que no sé:** por qué ella está tan segura de que él no puede aprender.\n\nLa última línea es la interesante. Quizá una vez enseñó a nadar a alguien que no volvió nunca. Quizá ella misma no sabe nadar en aguas abiertas. No hace falta decidirlo hoy, pero es probable que la historia trate justamente de eso.\n\nSi eso que no sabes te da curiosidad, déjalo abierto y empieza. Querrás averiguarlo, y esa es una buena razón para volver mañana."
  }
 ],
 "example": {
  "title": "La isla del tesoro",
  "author": "Robert Louis Stevenson",
  "text": "Lee los primeros capítulos y ve haciendo un plan del libro: una línea por capítulo, solo lo que pasa. Haz un alto después del capítulo 6. Tendrás el comienzo, el deseo y un mapa. Apunta entonces cómo crees que acaba y sigue leyendo para ver si Stevenson está de acuerdo contigo.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Cuatro puntos y una pregunta",
  "text": "Toma una ficha pequeña o el reverso de un sobre. Escribe cuatro puntos para una historia, con una o dos frases en cada uno.\n\n- El comienzo\n- El deseo\n- El giro\n- Un final posible\n\nDebajo, escribe una cosa que todavía no sepas.\n\nDespués pon la ficha donde puedas verla y escribe las diez primeras líneas de la historia, antes de que el plan se vuelva demasiado cómodo.\n\nSi quieres tener las dos cosas juntas, empieza una historia en {{productName}} y pon los cuatro puntos en el plan del primer capítulo.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Cómo planificar una historia: un esquema de cuatro puntos",
  "description": "Cómo planificar una historia sin un esquema largo: cuatro puntos ya rellenos, escribir con mapa o con brújula y qué hacer cuando la historia cambia.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come pianificare una storia, anche se i piani non ti piacciono
select pg_temp.publish_guide_translation('planning-without-a-plan', 'it', $json${
 "title": "Come pianificare una storia, anche se i piani non ti piacciono",
 "summary": "Un piano in quattro punti, già compilato, e che cosa fare quando la storia se ne va per conto suo.",
 "subtitle": "Quanto piano serve a una storia, una scaletta in quattro punti che puoi compilare oggi e un modo per pianificare al contrario quando hai già scritto.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "Per pianificare una storia ti servono quattro cose: dove comincia, che cosa vuole il protagonista, una svolta a metà e un finale che forse è quello giusto. Puoi scriverle sul retro di una busta e cambiarle tutte più avanti.\n\nPer cominciare basta questo. C’è chi ha bisogno di molto di più, con una scheda per ogni scena, e chi di meno. Davanti a un libro finito, nessuno sa dire che tipo di persona l’ha scritto.\n\nQuindi leggi questa guida come una serie di piani di misure diverse. Prova prima il più piccolo.",
 "steps": [
  {
   "heading": "L’isola del tesoro cominciò con una mappa",
   "body": "In un’estate piovosa, Robert Louis Stevenson si sedette a dipingere con uno scolaro. Disegnò un’isola, la colorò e ci scrisse sopra un nome: l’isola del tesoro. Mentre la guardava, cominciò a vedere delle persone muoversi tra gli alberi.\n\n> Prima che me ne rendessi conto, avevo davanti dei fogli e stavo scrivendo un elenco di capitoli.\n\nScrisse quindici capitoli in quindici giorni. Poi, al sedicesimo, non era rimasto più niente. “La mia bocca era vuota”, dice. Mise via la storia, partì per un viaggio e lesse i romanzi degli altri. Una mattina si rimise seduto, e il resto arrivò al ritmo di un capitolo al giorno.\n\nLo racconta lui stesso in un saggio su come scrisse [*L’isola del tesoro*](/s/treasure-island-tiquoi). Dentro c’è quasi tutto quello che vale la pena sapere sui piani.\n\n- Il suo piano era un disegno e un elenco.\n- Lo fece partire e lo portò più o meno fino a metà.\n- Quando il piano finì, la storia non era rovinata. A Stevenson servivano un po’ di riposo e un altro sguardo.\n\nDice anche quante volte aveva già fatto un elenco di capitoli, “e la cosa non era andata oltre”. Quindi, se ne hai qualcuno in un cassetto, sei in buona compagnia."
  },
  {
   "heading": "Architetti o giardinieri: tu da che parte stai?",
   "body": "A chi scrive piace dividersi in due gruppi. Il romanziere George R. R. Martin li chiama architetti e giardinieri: gli uni disegnano prima la casa, gli altri piantano un seme e aspettano di vedere che cosa spunta. In inglese si dice anche *plotter*, chi prepara la trama prima di scrivere, e *pantser*, chi la inventa strada facendo, a istinto.\n\nFunzionano tutti e due i modi, e tutti e due hanno un punto debole.\n\n- **Con un grande piano** è raro perdersi. Ma la storia può sembrare un compito per casa, perché sai già tutto.\n- **Senza un piano** la sorpresa è grande per te quanto per chi ti legge. Ma rischi di scrivere sessanta pagine in una direzione che finisce contro un muro.\n\nQuasi tutti stanno da qualche parte nel mezzo, e si spostano. Magari pianifichi con cura un giallo, perché gli indizi devono combaciare, e scrivi una storia d’amore avendo solo la prima frase.\n\nSe non sai da che parte stai, pensa a come viaggi. Prenoti l’albergo o vedi dove ti porta la serata? Parti da lì e prendi in prestito qualcosa dall’altra parte."
  },
  {
   "heading": "Come fare la scaletta di una storia in quattro punti",
   "body": "Ecco un piano che sta su una piccola scheda.\n\n1. **L’inizio.** Di chi parla la storia, e che cosa cambia per quella persona?\n2. **Il desiderio.** Che cosa cerca di ottenere o di fare per questo?\n3. **La svolta.** Che cosa le fa vedere le cose in un altro modo, più o meno a metà?\n4. **Un finale possibile.** Dove potrebbe portare tutto questo?\n\nLa svolta è quella che di solito si salta, ed è la più utile. Senza, hai un inizio e una fine con in mezzo una lunga strada grigia. Una svolta ti dà qualcosa verso cui scrivere quando l’inizio si è esaurito.\n\nConta anche la parola *possibile*. In un piano, un finale è come una montagna verso cui cammini. Ti dà una direzione. Lungo la strada potresti trovare un lago e fermarti lì."
  },
  {
   "heading": "I quattro punti, compilati",
   "body": "Questa è una storia su Tommaso, che ha 13 anni e consegna i giornali prima di andare a scuola.\n\n1. **L’inizio.** Al numero 40, il giornale di ieri è ancora davanti alla porta. Anche quello dell’altro ieri.\n2. **Il desiderio.** Tommaso vuole scoprire che cosa è successo alla donna che abita lì. Non l’ha mai vista, ma ogni dicembre lei gli lascia una busta con una moneta e una barzelletta.\n3. **La svolta.** Lei sta bene. Ha lasciato lì i giornali perché voleva che qualcuno suonasse il campanello.\n4. **Un finale possibile.** Lui comincia a suonare ogni mattina. All’ultima pagina i giornali sono davanti alla porta di lui, ed è lei che suona.\n\nCi sono volute meno di centocinquanta parole, e potresti già metterti a scrivere. Guarda che cosa non sappiamo: come si chiama lei, perché nessuno va a trovarla, se Tommaso ha degli amici, come sono le barzellette. Un piano con dei buchi ti lascia qualcosa da scoprire.\n\nNota la svolta. Prima, lui crede di salvarla. Dopo, la domanda è chi ha bisogno di chi."
  },
  {
   "heading": "Che cosa fare quando la storia esce dal piano",
   "body": "Mettiamo che tu abbia scritto tre capitoli su Tommaso. Nel terzo c’è con lui la sorellina, perché non riesce a dormire, ed è così divertente che la vuoi in ogni scena. Nel piano non c’è.\n\nHai diverse possibilità.\n\n- **Seguila.** Scrivi un capitolo e guarda se la storia migliora o si allunga soltanto.\n- **Cambia il piano.** E se fosse lei a suonare il campanello, perché Tommaso non ne ha il coraggio? Allora la svolta è sua.\n- **Tienila da parte.** Mettila in un appunto per la prossima storia.\n\nUn piano è un’ipotesi che hai fatto prima di conoscere queste persone. Adesso le conosci meglio. Se un personaggio si rifiuta di fare quello che dice il piano, forse ha ragione, e vale la pena chiedersi perché.\n\nAiuta tornare al secondo punto. Che cosa vuole Tommaso *adesso*? Finché sai rispondere, non hai perso la strada. Sei solo da un’altra parte."
  },
  {
   "heading": "Pianifica solo il prossimo capitolo",
   "body": "Se quattro punti sono pochi e una scaletta completa è troppo, c’è una misura di mezzo. Pianifica solo il capitolo che viene.\n\nQuando smetti per oggi, lasciati tre righe brevi.\n\n> Tommaso suona al numero 40.\n>\n> Non apre nessuno, ma sente una radio che viene spenta.\n>\n> Arriva tardi a scuola, e non può dire perché.\n\nDomani non comincerai con una pagina vuota. Comincerai con una radio.\n\nÈ come guidare di notte. I fari ti mostrano solo il prossimo pezzo di strada, e così si può attraversare un paese intero. Ogni tanto, però, guarda il tuo finale possibile, nel caso la strada abbia fatto un giro su sé stessa."
  },
  {
   "heading": "La scaletta al contrario: scrivi il piano dopo",
   "body": "Ecco una cosa che spesso piace proprio a chi odia i piani. Prima scrivi, poi fai il piano con quello che hai. In inglese si chiama *reverse outline*, una scaletta al contrario.\n\nDopo ogni capitolo, segna in una riga che cosa è successo. Solo che cosa è successo, non che cosa significa.\n\n> 1. Tommaso vede due giornali al numero 40.\n> 2. Chiede ai vicini. Nessuno sa come si chiama lei.\n> 3. Porta con sé la sorella.\n> 4. Chiede di nuovo ai vicini.\n\nSi vede subito: il capitolo 4 è il capitolo 2 con un’altra giacca. In quaranta pagine di testo è molto più difficile accorgersene.\n\nSu {{productName}} c’è un posto per quella riga. Quando scrivi un capitolo, cerca “Piano di questo capitolo”. Puoi vederlo solo tu. Scrivi la tua riga in “Riassunto” quando il capitolo è finito. Dopo dieci capitoli hai una scaletta, e non hai mai dovuto farne una.\n\nIl momento migliore per leggerla è quando sei a circa un terzo. A quel punto conosci la storia, e c’è ancora tempo per cambiarla."
  },
  {
   "heading": "Piani più grandi, se ne vuoi uno",
   "body": "Per una storia lunga, o per una con dei segreti, forse vuoi di più. Ecco tre modi per far crescere la scheda.\n\n**Un elenco di scene.** Scrivi una riga per ogni scena che vedi già, in qualsiasi ordine. Lascia righe vuote per quelle che non vedi. I numeri possono aspettare.\n\n**Una pagina su ogni persona.** Che cosa vuole? Che cosa nasconde? Molte trame nascono da due pagine così, messe una accanto all’altra.\n\n**Una data per tutto.** Se qualcuno nasce, muore, trasloca o mente, segna quando. I gialli, le famiglie e i viaggi nel tempo ti ringrazieranno.\n\nAttenzione, però, a quanto è bello pianificare. Puoi passare un anno meraviglioso sulla storia di un regno senza mai incontrarci una persona. Se hai pianificato per tre fine settimana, al quarto scrivi una scena. Alle mappe puoi tornare lunedì."
  },
  {
   "heading": "Una possibile risposta all’esercizio",
   "body": "L’esercizio qui sotto chiede quattro punti e una riga su qualcosa che non sai. Prova prima con il tuo. Questo parla di un’istruttrice di nuoto.\n\n**L’inizio.** Mrs. Okoye insegna a nuotare ai bambini da trent’anni. Lunedì, in fila con quelli di sei anni, c’è un uomo di settanta.\n\n**Il desiderio.** Lei vuole che lui rinunci con garbo, perché i bambini ridono e lei è responsabile di tutti.\n\n**La svolta.** Lui le racconta che sua nipote vive su una barca e che non è mai andato a trovarla.\n\n**Un finale possibile.** L’ultima lezione non è in piscina.\n\n**Che cosa non so:** perché lei è così sicura che lui non possa imparare.\n\nL’ultima riga è quella interessante. Forse una volta ha insegnato a nuotare a qualcuno che non è mai tornato. Forse lei stessa non sa nuotare in acque libere. Non serve deciderlo oggi, ma probabilmente è di questo che parla la storia.\n\nSe la cosa che non sai ti incuriosisce, lasciala aperta e comincia. Vorrai scoprirla, ed è un buon motivo per tornare domani."
  }
 ],
 "example": {
  "title": "L’isola del tesoro",
  "author": "Robert Louis Stevenson",
  "text": "Leggi i primi capitoli e intanto fai un piano del libro: una riga per ogni capitolo, solo che cosa succede. Fermati dopo il capitolo 6. Avrai l’inizio, il desiderio e una mappa. Poi scrivi come pensi che vada a finire, e continua a leggere per vedere se Stevenson è d’accordo con te.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Quattro punti e una domanda",
  "text": "Prendi una piccola scheda o il retro di una busta. Scrivi quattro punti per una storia, con una o due frasi per ognuno.\n\n- L’inizio\n- Il desiderio\n- La svolta\n- Un finale possibile\n\nSotto, scrivi una cosa che non sai ancora.\n\nPoi metti la scheda dove puoi vederla e scrivi le prime dieci righe della storia, prima che il piano diventi troppo comodo.\n\nSe vuoi tenere insieme le due cose, comincia una storia su {{productName}} e metti i quattro punti nel piano del primo capitolo.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Come pianificare una storia: una scaletta in quattro punti",
  "description": "Come pianificare una storia senza una lunga scaletta: quattro punti già compilati, architetti e giardinieri, e che cosa fare quando la storia cambia.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como planejar uma história, mesmo sem gostar de planos
select pg_temp.publish_guide_translation('planning-without-a-plan', 'pt', $json${
 "title": "Como planejar uma história, mesmo sem gostar de planos",
 "summary": "Um plano de quatro pontos, já preenchido, e o que fazer quando a sua história sai dele.",
 "subtitle": "De quanto plano uma história precisa, um esboço de quatro pontos para preencher hoje mesmo e um jeito de planejar de trás para a frente depois de escrever.",
 "area": "start",
 "level": "first_steps",
 "order": 3,
 "minutes": 13,
 "intro": "Para planejar uma história, você precisa de quatro coisas: onde ela começa, o que o personagem principal quer, uma virada no meio e um final que talvez seja o certo. Dá para escrever tudo no verso de um envelope e mudar cada uma depois.\n\nIsso basta para começar. Há quem precise de muito mais, com uma ficha para cada cena, e há quem precise de menos. Diante de um livro pronto, ninguém sabe dizer que tipo de pessoa o escreveu.\n\nEntão leia este guia como um conjunto de planos de tamanhos diferentes. Experimente primeiro o menor.",
 "steps": [
  {
   "heading": "A ilha do tesouro começou com um mapa",
   "body": "Em um verão chuvoso, Robert Louis Stevenson se sentou para pintar com um menino em idade escolar. Desenhou uma ilha, coloriu e escreveu um nome nela: a ilha do tesouro. Enquanto olhava para o desenho, começou a ver gente se mexendo entre as árvores.\n\n> Quando dei por mim, eu tinha uns papéis na minha frente e estava escrevendo uma lista de capítulos.\n\nEle escreveu quinze capítulos em quinze dias. Depois, no décimo sexto, não havia sobrado nada. “Minha boca estava vazia”, diz ele. Guardou a história, saiu em viagem e leu romances de outras pessoas. Um dia de manhã, sentou-se de novo, e o resto veio no ritmo de um capítulo por dia.\n\nÉ ele mesmo quem conta isso, em um ensaio sobre como escreveu [*A ilha do tesouro*](/s/treasure-island-tiquoi). Ali está quase tudo o que vale a pena saber sobre planos.\n\n- O plano dele era um desenho e uma lista.\n- Serviu para começar e o levou mais ou menos até a metade.\n- Quando o plano acabou, a história não estava estragada. Stevenson precisava de descanso e de um novo olhar.\n\nEle também conta quantas vezes já tinha feito uma lista de capítulos, “e a coisa não tinha ido adiante”. Então, se você tem algumas dessas em uma gaveta, está em boa companhia."
  },
  {
   "heading": "Arquiteto ou jardineiro: qual é o seu jeito?",
   "body": "Quem escreve gosta de se dividir em dois grupos. O romancista George R. R. Martin fala em arquitetos e jardineiros: uns desenham a casa primeiro, e outros plantam uma semente e esperam para ver o que nasce. Em inglês também se diz *plotter*, para quem prepara o enredo antes de escrever, e *pantser*, para quem inventa no caminho, no instinto.\n\nOs dois jeitos funcionam, e os dois têm um ponto fraco.\n\n- **Com um grande plano,** é raro se perder. Mas a história pode parecer lição de casa, porque você já sabe tudo.\n- **Sem plano,** a surpresa é tão grande para você quanto para quem lê. Mas você pode escrever sessenta páginas em uma direção que termina em um muro.\n\nA maioria das pessoas está em algum ponto entre os dois, e muda de lugar. Talvez você planeje com cuidado uma história de mistério, porque as pistas precisam se encaixar, e escreva uma história de amor só com a primeira frase.\n\nSe você não sabe qual é o seu jeito, pense em como viaja. Reserva o hotel ou vê aonde a noite leva? Comece por aí e pegue um pouco emprestado do outro lado."
  },
  {
   "heading": "Como fazer um esboço da história em quatro pontos",
   "body": "Este é um plano que cabe em uma ficha pequena.\n\n1. **O começo.** Sobre quem é a história, e o que muda para essa pessoa?\n2. **O desejo.** O que ela tenta conseguir ou fazer por causa disso?\n3. **A virada.** O que faz essa pessoa ver tudo de outro jeito, mais ou menos no meio?\n4. **Um final possível.** Aonde tudo isso pode levar?\n\nA virada é o ponto que mais gente pula, e é o mais útil. Sem ela, você tem um começo e um fim com uma longa estrada cinzenta no meio. Uma virada dá a você um rumo para a escrita quando o começo se esgota.\n\nA palavra *possível* também importa. Em um plano, um final é como uma montanha para onde você caminha. Ele dá uma direção. Talvez você encontre um lago no caminho e fique por lá."
  },
  {
   "heading": "Os quatro pontos, preenchidos",
   "body": "Esta é uma história sobre Tomás, que tem 13 anos e entrega jornais antes da escola.\n\n1. **O começo.** No número 40, o jornal de ontem ainda está na frente da porta. O de anteontem também.\n2. **O desejo.** Tomás quer descobrir o que aconteceu com a mulher que mora lá. Ele nunca a viu, mas todo mês de dezembro ela deixa para ele um envelope com uma moeda e uma piada.\n3. **A virada.** Ela está bem. Ela deixou os jornais ali porque queria que alguém tocasse a campainha.\n4. **Um final possível.** Ele passa a tocar a campainha toda manhã. Na última página, é na frente da porta dele que estão os jornais, e quem toca é ela.\n\nForam menos de cento e cinquenta palavras, e você já poderia começar a escrever. Veja o que a gente não sabe: o nome dela, por que ninguém a visita, se Tomás tem amigos, como são as piadas. Um plano com buracos deixa alguma coisa para você esperar com vontade.\n\nRepare na virada. Antes dela, ele acha que está salvando a mulher. Depois, a pergunta é quem precisa de quem."
  },
  {
   "heading": "O que fazer quando a história sai do plano",
   "body": "Digamos que você escreveu três capítulos sobre Tomás. No terceiro, a irmã mais nova vai junto porque não consegue dormir, e ela é tão engraçada que você a quer em todas as cenas. Ela não está no plano.\n\nVocê tem algumas opções.\n\n- **Vá atrás dela.** Escreva um capítulo e veja se a história fica melhor ou só mais longa.\n- **Mude o plano.** E se for ela quem toca a campainha, porque Tomás não tem coragem? Então a virada é dela.\n- **Guarde-a.** Coloque a menina em uma anotação para a próxima história.\n\nUm plano é um palpite que você deu antes de conhecer essas pessoas. Agora você as conhece melhor. Se um personagem se recusa a fazer o que o plano diz, talvez ele tenha razão, e vale a pena perguntar por quê.\n\nAjuda voltar ao segundo ponto. O que Tomás quer *agora*? Enquanto você souber responder, não se perdeu. Só está em outro lugar."
  },
  {
   "heading": "Planeje só o próximo capítulo",
   "body": "Se quatro pontos são pouco e um esboço completo é demais, existe um tamanho no meio. Planeje só o capítulo que vem.\n\nQuando parar por hoje, deixe três linhas curtas para você.\n\n> Tomás toca a campainha do número 40.\n>\n> Ninguém abre, mas ele ouve um rádio sendo desligado.\n>\n> Ele chega atrasado à escola e não pode dizer por quê.\n\nAmanhã você não vai começar com uma página vazia. Vai começar com um rádio.\n\nÉ como dirigir à noite. Os faróis só mostram o próximo pedaço da estrada, e assim dá para atravessar um país inteiro. Mas olhe de vez em quando para o seu final possível, caso a estrada tenha dado meia-volta."
  },
  {
   "heading": "O esboço ao contrário: escreva o plano depois",
   "body": "Aqui está algo de que muita gente que odeia planos costuma gostar. Escreva primeiro e faça o plano com o que você tem. Em inglês, isso se chama *reverse outline*, um esboço ao contrário.\n\nDepois de cada capítulo, anote em uma linha o que aconteceu nele. Só o que aconteceu, e não o que significa.\n\n> 1. Tomás vê dois jornais no número 40.\n> 2. Ele pergunta aos vizinhos. Ninguém sabe o nome dela.\n> 3. Ele leva a irmã junto.\n> 4. Ele pergunta aos vizinhos de novo.\n\nDá para ver na hora: o capítulo 4 é o capítulo 2 com outra jaqueta. Em quarenta páginas de texto, é muito mais difícil perceber.\n\nNo {{productName}}, há um lugar para essa linha. Quando escrever um capítulo, procure “Plano deste capítulo”. Só você pode ver. Escreva a sua linha em “Resumo” quando o capítulo estiver pronto. Depois de dez capítulos, você tem um esboço, e nunca precisou fazer um.\n\nO melhor momento para ler o esboço é quando você chegou mais ou menos a um terço. Aí você já conhece a história, e ainda dá tempo de mudar."
  },
  {
   "heading": "Planos maiores, se você quiser um",
   "body": "Para uma história longa, ou para uma com segredos, talvez você queira mais. Aqui estão três maneiras de fazer a ficha crescer.\n\n**Uma lista de cenas.** Escreva uma linha para cada cena que você já vê, em qualquer ordem. Deixe linhas vazias para as que não vê. Os números podem esperar.\n\n**Uma página sobre cada pessoa.** O que ela quer? O que esconde? Muitos enredos nascem de duas páginas dessas, lado a lado.\n\n**Uma data para tudo.** Se alguém nasce, morre, se muda ou mente, anote quando. Os mistérios, as famílias e as viagens no tempo vão agradecer.\n\nTenha um pouco de cuidado com o prazer de planejar. Dá para passar um ano maravilhoso com a história de um reino e nunca encontrar uma pessoa nele. Se você planejou por três fins de semana, escreva uma cena no quarto. Na segunda-feira você pode voltar aos mapas."
  },
  {
   "heading": "Uma resposta possível para o exercício",
   "body": "O exercício abaixo pede quatro pontos e uma linha sobre algo que você não sabe. Tente o seu primeiro. Este é sobre uma professora de natação.\n\n**O começo.** Mrs. Okoye ensina crianças a nadar há trinta anos. Na segunda-feira, um homem de setenta está na fila com as de seis anos.\n\n**O desejo.** Ela quer que ele desista com educação, porque as crianças estão rindo e ela é responsável por todas.\n\n**A virada.** Ele conta que a neta mora em um barco e que ele nunca foi visitá-la.\n\n**Um final possível.** A última aula não é na piscina.\n\n**O que eu não sei:** por que ela tem tanta certeza de que ele não consegue aprender.\n\nA última linha é a interessante. Talvez ela tenha ensinado alguém a nadar que nunca voltou. Talvez ela mesma não saiba nadar em mar aberto. Ninguém precisa decidir hoje, mas é provável que a história seja sobre isso.\n\nSe aquilo que você não sabe desperta a sua curiosidade, deixe em aberto e comece. Você vai querer descobrir, e esse é um bom motivo para voltar amanhã."
  }
 ],
 "example": {
  "title": "A ilha do tesouro",
  "author": "Robert Louis Stevenson",
  "text": "Leia os primeiros capítulos e vá fazendo um plano do livro: uma linha para cada capítulo, só o que acontece. Pare depois do capítulo 6. Você vai ter o começo, o desejo e um mapa. Então anote como acha que termina e continue lendo para ver se Stevenson concorda com você.",
  "link": "/s/treasure-island-tiquoi"
 },
 "tryIt": {
  "title": "Quatro pontos e uma pergunta",
  "text": "Pegue uma ficha pequena ou o verso de um envelope. Escreva quatro pontos para uma história, com uma ou duas frases para cada um.\n\n- O começo\n- O desejo\n- A virada\n- Um final possível\n\nEmbaixo, escreva uma coisa que você ainda não sabe.\n\nDepois coloque a ficha onde possa vê-la e escreva as dez primeiras linhas da história, antes que o plano fique confortável demais.\n\nSe quiser manter as duas coisas juntas, comece uma história no {{productName}} e coloque os quatro pontos no plano do primeiro capítulo.",
  "minutes": 15
 },
 "related": [
  "story-structure-in-three-parts",
  "goals-conflict-and-stakes",
  "your-first-chapter"
 ],
 "author": "robert",
 "picks": [],
 "reviewBy": "2027-12-22",
 "search": {
  "title": "Como planejar uma história: um esboço simples em quatro pontos",
  "description": "Como planejar uma história sem um esboço longo: quatro pontos já preenchidos, arquitetos e jardineiros, e o que fazer quando a história muda.",
  "hidden": false
 }
}$json$::jsonb);

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.publish_guide_translation(text, text, jsonb);
