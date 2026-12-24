/*
 * Migration: writing guides in the site's other languages (S1-E18-17; Robert, 23 Dec 2026,
 * 06:58 UTC: "Ideally, the guides should also be translated", and 24 Dec 2026, 13:03 UTC).
 *
 * Why a migration: guides live only in the CMS (CLAUDE.md rule 4). Adding the texts here puts them
 * on every database at once, and staff can still edit, unpublish or restore them.
 * What it does: publishes each translated guide from the day of the release. A guide has one row for
 * each language, so no table changes. A language without a guide keeps showing the English one.
 * The first release also brings the guide areas in Romanian and the author's lines in every language.
 * A translation comes from the newest English text, which can start on a later day. The translated
 * page shows at once all the same (LANGUAGES and BUILD ORDER threads, 24 Dec 2026).
 * What stays: a translation that staff wrote or changed, and a guide that staff took down in English.
 * Running the file twice adds nothing the second time.
 * Who reads the result: published_guides(), website_content() and sitemap_guide_entries().
 */

/* ---------- A guide's settings are not words to translate ---------- */

/**
 * cms_is_fully_translated: true when a translation has every text its English page has
 * (LOCALISE-2). Internal. It leaves out the search fields (SEO-1b), the retired footer note, and,
 * on a home page, the parts the new landing no longer draws (NEWLOOK-3b), so text nobody sees
 * never holds a translation back. It also leaves out the settings of a guide or a guide area
 * (S1-E18-17), so picking a guide for the home page in English doesn't hide its translations.
 * Inputs: translation, the translated content; english_page, the English content.
 * Returns: true or false. Errors: none. Where it fits: website_content() and the editor.
 */
create or replace function public.cms_is_fully_translated(translation jsonb, english_page jsonb)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  -- The home page's retired parts, left out only on a page that is a home page (it has a
  -- headline), so a field of the same name on another kind of page still counts.
  retired_home_parts constant text[] := array['points', 'rightsCard', 'whyHeading', 'whyCards',
    'safetyHeading', 'safetyLines', 'writeBand', 'communityBand', 'firstStoryBand', 'appsBand',
    'underlinedWord'];
  -- A guide's settings: where it is picked to show, what to read next, its review day and, on an
  -- area, its icon. They hold addresses, dates and names in the code, never words a reader sees.
  guide_settings constant text[] := array['picks', 'related', 'reviewBy', 'icon'];
  is_home_page boolean := jsonb_typeof(english_page) = 'object' and english_page ? 'headlineFirst';
  -- Only guides and guide areas have a place in an order beside their card line.
  is_guide boolean := jsonb_typeof(english_page) = 'object' and english_page ? 'order'
    and english_page ? 'summary';
begin
  -- Step 1: nothing in English to compare with: nothing is missing.
  if english_page is null or english_page = 'null'::jsonb then return true; end if;
  -- Step 2: an English text asks for a text in the translation, unless the English one is empty.
  if jsonb_typeof(english_page) = 'string' then
    if btrim(english_page #>> '{}') = '' then return true; end if;
    return translation is not null
      and jsonb_typeof(translation) = 'string'
      and btrim(translation #>> '{}') <> '';
  end if;
  -- Step 3: an object is checked field by field. A translation of another shape has no fields.
  -- The search fields ("search", SEO-1b) are optional extras with defaults of their own, the
  -- footer note ("footerNote") is no longer shown or edited, and a home page's retired parts
  -- (NEWLOOK-3b) are not drawn; a guide's settings hold no words. None of them holds a translation back.
  if jsonb_typeof(english_page) = 'object' then
    return not exists (
      select 1
      from jsonb_each(english_page) as fields (name, english_value)
      where fields.name not in ('search', 'footerNote')
        and not (is_home_page and fields.name = any(retired_home_parts))
        and not (is_guide and fields.name = any(guide_settings))
        and not public.cms_is_fully_translated(
        case when jsonb_typeof(translation) = 'object' then translation -> fields.name end,
        fields.english_value)
    );
  end if;
  -- Step 4: a list is checked item by item, so a shorter translated list is not complete.
  if jsonb_typeof(english_page) = 'array' then
    return not exists (
      select 1
      from jsonb_array_elements(english_page) with ordinality as items (english_value, place)
      where not public.cms_is_fully_translated(
        case when jsonb_typeof(translation) = 'array' then translation -> (items.place - 1)::int end,
        items.english_value)
    );
  end if;
  -- Step 5: numbers and switches are settings, not words to translate.
  return true;
end;
$$;

comment on function public.cms_is_fully_translated(jsonb, jsonb) is
  'Internal: true when a translation has every text its English page has, leaving out the search fields, the retired footer note, a home page''s retired parts and a guide''s settings (LOCALISE-2, tidy-up, NEWLOOK-3b, S1-E18-17).';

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

/*
 * pg_temp.publish_guide_words: publishes an area's name or an author's lines in one language, once.
 * A temporary function, gone at the end of this file.
 * Inputs: the kind ('guide_area' or 'guide_author'), its address, the language and the translated
 * words. What isn't translated, such as an area's place or an author's name, comes from English.
 * Does nothing when there is a version in that language already, or none on show in English.
 * Errors: raises check_violation when the content would not pass Publish in the editor.
 */
create function pg_temp.publish_guide_words(words_kind text, words_key text, words_language text,
  translated_words jsonb)
returns void
language plpgsql
as $$
declare
  new_version public.cms_versions;
  content_problems text[];
begin
  -- Step 1: publish it from today, on top of the English content.
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select words_kind, words_key, null, words_language, english.content || translated_words,
    'published', public.romania_today(), clock_timestamp()
  from public.cms_live_versions(words_kind) as english
  where english.entry_key = words_key and english.language_code = 'en'
    and english.market_code is null
    and not exists (select 1 from public.cms_versions as versions
                    where versions.content_kind = words_kind and versions.entry_key = words_key
                      and versions.language_code = words_language)
  returning * into new_version;
  if new_version.id is null then
    return;
  end if;
  -- Step 2: the same checks as the Publish button; a problem undoes the whole migration.
  content_problems := public.cms_content_problems(new_version);
  if cardinality(content_problems) > 0 then
    raise exception 'The % % in % has problems: %', words_kind, words_key, words_language,
      content_problems using errcode = 'check_violation';
  end if;
end;
$$;

/* ---------- The translated guides ---------- */

-- sv: Så håller du en karaktär konsekvent
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'sv', $json${
 "title": "Så håller du en karaktär konsekvent",
 "summary": "Hitta detaljerna som glider, ha en sida per person och skilj ett misstag från en verklig förändring.",
 "subtitle": "Doktor Watsons sår flyttar från axeln till benet. Se hur karaktärer glider, hur du märker det och när en förändring är bokens bästa scen.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Läsaren tror på en karaktär för att hon är densamma även när skribenten tittar åt ett annat håll. Ögonen behåller sin färg. Lillasystern förblir liten. Den som hatar havet kliver inte rakt ut i det bara för att handlingen kräver att hon blir blöt.\n\nKaraktärer glider för att en berättelse tar veckor att skriva och en eftermiddag att läsa. Du glömde kapitel två för en månad sedan. Din läsare läste ut det för en timme sedan.\n\nDen här guiden visar ett berömt misstag och sedan fyra misstag i en kort scen. Ett av de fyra visar sig vara det bästa i hela berättelsen.",
 "steps": [
  {
   "heading": "Se det hända: doktor Watsons kula",
   "body": "Doktor Watson berättar historierna om Sherlock Holmes. Han är före detta militärläkare och blev skjuten i Afghanistan. Så här skriver författaren, Arthur Conan Doyle, om det, i den ordning berättelserna kom ut.\n\n- **”Där träffades jag i axeln av en jezailkula, som krossade skulderbenet och snuddade vid arteria subclavia.”** ([*En studie i rött*](/s/a-study-in-scarlet-183b4p), 1887.) En kula, ett ställe och en läkares ord för artären. Det är så exakt att vi tror på det.\n- **”... utan satt och pysslade om mitt skadade ben. En jezailkula hade gått igenom det en tid tidigare ...”** (*De fyras tecken*, 1890.) Samma sorts kula, nu i ett ben. Den som minns axeln slutar läsa berättelsen och börjar kontrollera författaren.\n- **”... det värkte tungt vid varje väderomslag.”** (Samma mening.) Det här är det fina. Såret gör något. Läsare minns en detalj som får följder, så du måste också minnas den.\n- **”Eller vill du hellre att jag skickar James i säng?”** (*Mannen med den kluvna läppen*, 1891.) Watsons fru talar om Watson. Han heter John.\n\nLäsarna förlät Doyle, för det som betyder något rubbades aldrig: hur hans människor beter sig. En karaktär består alltså av två sorters saker.\n\n- **Fakta:** ögon, ålder, namn, familj, ärr. Läsaren kontrollerar dem. De måste stämma.\n- **Beteende:** vad personen alltid gör, aldrig gör och inte kan säga. Läsaren känner det. Det får ändras bara när något ändrar det."
  },
  {
   "heading": "Hitta misstagen",
   "body": "Ines är 16. Hennes bror Teo är 13. De här två bitarna kommer ur samma berättelse, med åtta kapitel emellan. Läs båda och räkna vad som har ändrats.\n\n**Kapitel 2**\n\n> Ines satt på hamnmuren med ryggen mot vattnet. Det gjorde hon alltid.\n>\n> Hon hade mormors grå ögon och var tre år äldre än Teo, och de tre åren tog hon ofta upp.\n>\n> – Kom igen då, sa Teo. Hoppa i.\n>\n> – Håll käften.\n\n**Kapitel 10, första utkastet**\n\n> Ines dök från hamnmuren. Saltet sved i hennes bruna ögon. När hon klättrade upp stod hennes storebror Teo där med en handduk.\n>\n> – Tack, Teo, sa Ines. Jag är oerhört tacksam.\n\nDe är fyra, av fyra olika slag.\n\n- **Grå ögon har blivit bruna.** Ett faktum. Rätta det. Ingens ögon byter färg.\n- **Teo var yngre och är nu hennes storebror.** Ett familjeband. Rätta det. Det förstör dessutom varje skämt om de tre åren.\n- **”Håll käften” har blivit ”Jag är oerhört tacksam”.** En röst. Rätta det, om hon inte är ironisk. Se i så fall till att det hörs.\n- **Hon vände sig aldrig mot vattnet och nu dyker hon i.** En rädsla. Stanna här. Det här är kanske inget misstag."
  },
  {
   "heading": "Fråga dig om det är ett misstag eller en förändring",
   "body": "Läsare har inget emot att människor förändras. Det är vad de flesta berättelser handlar om. Det som stör är när det händer medan ingen ser på. Ställ därför en enda fråga: **såg läsaren vad som orsakade det?**\n\nOm inget hände mellan kapitel 2 och kapitel 10 är dyket ett misstag. Om något hände kan det vara scenen som hela berättelsen har varit på väg mot. Då slösade det första utkastet bort den, för Ines hoppar i som om det vore lätt.\n\nHär är kapitel 10 igen. Alla fakta stämmer med kapitel 2. Rädslan finns kvar, så det kostar henne något att gå i.\n\n> Ines stod på hamnmuren och vände sig mot vattnet. Hon hackade tänder.\n>\n> – Du behöver inte, sa Teo.\n>\n> – Håll käften.\n>\n> Hon hoppade i med fötterna först och höll för näsan som en liten unge. Hon kom upp rödögd och svärande. Teo stod redan där med handduken. Han var tretton och såg ut som fyrtio.\n\nDet är min version, och din kan ta en annan väg. Hon kanske stannar på kanten och klättrar ner igen. Se vad varje rad gör här.\n\n- **”Vände sig mot vattnet.”** Det svarar på ”med ryggen mot vattnet” i kapitel 2. Den som minns får en liten stöt.\n- **”Håll käften.”** Samma två ord. I kapitel 2 betydde de ”aldrig”. Här betyder de ”jag gör det”. Rösten är densamma, och därför hör vi att hon har förändrats.\n- **”Höll för näsan.”** Hon är fortfarande rädd. En rädsla som bara försvinner var aldrig någon rädsla.\n- **”Han var tretton och såg ut som fyrtio.”** Åldern stämmer, och den gör nytta. Han har varit rädd för hennes skull."
  },
  {
   "heading": "För en sida per person",
   "body": "De som granskar böcker som yrke litar inte på minnet. En manusgranskare på Random House för anteckningar hela tiden medan hon läser, med datum, åldrar och hur folk ser ut. Du kan göra likadant med sex rader. Räcker det med tre, eller med en teckning med pilar, så gör det i stället.\n\nSkriv ner varje sak **efter** att den har stått i berättelsen, med kapitlets nummer. Listan innehåller bara det läsaren redan vet, för det är bara där läsaren kan komma på dig. Här är sidan för Ines.\n\n- **Vad folk ser:** grå ögon, som mormors (kap. 2)\n- **Vilka hon hör ihop med:** Teo, bror, tre år yngre. Mormor (kap. 2)\n- **Alltid och aldrig:** sitter med ryggen mot havet (kap. 2)\n- **Hur hon pratar:** kort. ”Håll käften” kan betyda vad som helst (kap. 2, 10)\n- **Vad hon vet, och sedan när:** inget hemligt än\n- **Vad som förändrade henne:** gick i vattnet medan Teo såg på (kap. 10)\n\nDe två sista raderna är de som skribenter hoppar över. Det är också de som fångar misstagen som är svårast att se."
  },
  {
   "heading": "Lägg sidan där berättelsen finns",
   "body": "En anteckningsbok fungerar. Det viktiga är att sidan finns innan kapitel tio gör det.\n\nVarje berättelse på {{productName}} har också en privat plan som heter Story Atlas, så sidan kan ligga hos berättelsen. Öppna Skriv, tryck på berättelsens titel och sedan på **Öppna planen**. Öppna Karaktärer och tryck på **Ny karaktär**. Där har de sex raderna sin plats.\n\n- **Vad folk ser:** Utseende, Kännetecken\n- **Vilka hon hör ihop med:** Relationer. Lägg till en relation en gång så syns den på bådas sidor\n- **Alltid och aldrig:** Värderingar och principer, Rädsla eller sår\n- **Hur hon pratar:** Röst och manér\n- **Vad hon vet:** Hemligheter\n- **Vad som förändrade henne:** Utveckling\n\nNär du skriver ett kapitel trycker du på namnet på alla som är med, under Karaktärer som är med. Varje karaktärs sida listar sedan kapitlen där hon finns, så du vet vilka du ska läsa om. Ha sidan öppen i en andra flik medan du skriver. Läsarna ser inget av det om du inte slår på det."
  },
  {
   "heading": "Se upp för fyra misstag som är svåra att upptäcka",
   "body": "**Någon vet en sak som ingen har berättat.**\n\n> – Jag är ledsen för det där med din pappa, sa Priya.\n\nOm Priya inte var där och ingen ringde henne undrar läsaren vem som berättade. Låt henne få veta det inför oss.\n\n> Priya tittade på kroken vid dörren. – Var är din pappas jacka?\n\n**En skada läker över en natt.** I kapitel 5 hör han handleden knäckas. I kapitel 6 häver han sig över en mur. Behåll muren och låt handleden kosta honom något.\n\n> Han tog sig över muren med en hand. Det krävdes tre försök, och det tredje lät så att en hund hörde det.\n\n**Åldrarna går inte ihop.** En flicka är nio i kapitel 1. Två somrar senare är hon fortfarande nio. Skriv upp vilket år en person föddes i stället för åldern, och sätt en årstid på varje kapitel. Då kan du alltid räkna ut det.\n\n**Personen är alltför lik sig själv.**\n\n> Ines, som hatade havet, såg på havet med hat.\n\nHär läser skribenten högt ur anteckningarna. Säg ett drag en gång och låt det sedan få följder.\n\n> Ines tog den långa vägen till skolan. Den var tolv minuter längre och där fanns inga båtar."
  },
  {
   "heading": "Laga en berättelse du redan har börjat på",
   "body": "Läser du från första sidan till sista gömmer sig misstagen, för berättelsen bär dig framåt. Läs person för person i stället.\n\n1. Välj karaktären som är med mest.\n2. Sök på namnet och läs bara de delar där hon är med, i ordning.\n3. Fyll i de sex raderna medan du läser, med kapitelnummer.\n4. När två rader säger emot varandra märker du dem **misstag** eller **förändring**.\n5. Rätta ett misstag i det senare kapitlet, om inte den senare versionen är bättre. Ändra då den tidigare.\n6. Leta för varje förändring upp ögonblicket som orsakade den. Finns det inget har du just hittat en scen att skriva.\n\nDen sista punkten gör det här värt en kväll. Du kom för att kontrollera ögonfärger och går därifrån med ett kapitel som saknades."
  },
  {
   "heading": "Granska din egen karaktär",
   "body": "Varje ”nej” visar vad du kan arbeta med.\n\n- Stämmer ögon, hår, ärr och namn i varje kapitel?\n- Stämmer åldrarna om du räknar årstiderna?\n- Kan du peka på var personen fick veta allt hon vet?\n- Märks en skada eller en dålig dag även i nästa kapitel?\n- Hör du vem som talar om du håller för namnet?\n- Såg läsaren orsaken till varje förändring?\n\nFråga sedan en läsare. Publicera de två första kapitlen och skriv en fråga under det andra: ”Vad vet ni om henne så här långt?” Stämmer svaren med din sida så håller karaktären. Är två läsare oense har du hittat raden som ska rättas."
  },
  {
   "heading": "Jämför din färjescen med den här",
   "body": "Gör övningen nedan först och kom sedan tillbaka. Det här är ett möjligt svar.\n\n> Platserna vid fönstret var tomma. Ines satte sig vid gången.\n>\n> – Det tar fyrtio minuter, sa Teo.\n>\n> – Jag kan räkna.\n>\n> Han ställde väskan på fönsterplatsen så att ingen annan skulle sätta sig där. Utanför hamnmuren lutade golvet, och Ines tog tag i hans ärm, så som han brukade hålla i hennes på skolbussen.\n>\n> – Fyrtio minuter, sa hon.\n>\n> – Trettiosex.\n\nEtt dopp har inte botat henne, så hon sätter sig långt från vattnet. Hon är fortfarande kort i tonen mot honom. Det som har ändrats är vem som håller i vems ärm. Förut tog hon hand om honom för att hon är äldst. Sedan hamnen går det åt båda hållen. Scenen säger det aldrig rakt ut."
  }
 ],
 "example": {
  "title": "Sherlock Holmes äventyr",
  "author": "Arthur Conan Doyle",
  "text": "”Ni ser, men ni observerar inte. Skillnaden är tydlig.” Det säger Holmes till Watson i bokens första berättelse. Han är skarp, lite oförskämd och mycket säker på sig själv, och så låter han i berättelse efter berättelse. Täck över hans namn och du vet ändå vem som talar. Därför kan läsarna förlåta en kula som flyttar på sig.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "Färjan",
  "text": "Det är kapitel 11. Ines och Teo måste ta en färja. Resan tar fyrtio minuter och det finns ingen annan väg över. Använd de sex raderna om Ines från steg 4. Skriv högst tio rader. Behåll ett faktum, en vana och hennes röst. Visa att kapitel 10 förändrade något, men ingen får säga vad. När du är klar jämför du med versionen i steg 9.",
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
  "title": "Så håller du en karaktär konsekvent: hitta misstagen och rätta dem",
  "description": "Doktor Watsons sår flyttar från axeln till benet. Se hur karaktärer glider, hur du märker det och när en förändring är bokens bästa scen.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik holder du en karakter konsekvent
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'nb', $json${
 "title": "Slik holder du en karakter konsekvent",
 "summary": "Finn detaljene som sklir ut, ha én side per person og se forskjell på en feil og en ekte forandring.",
 "subtitle": "Doktor Watsons sår flytter seg fra skulderen til beinet. Se hvordan karakterer sklir ut, hvordan du oppdager det, og når en forandring er bokas beste scene.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Leseren tror på en karakter fordi hun er den samme også når skribenten ser en annen vei. Øynene beholder fargen. Lillesøsteren forblir liten. Den som hater havet, rusler ikke uti fordi handlingen trenger at hun blir våt.\n\nKarakterer sklir ut fordi en fortelling tar uker å skrive og en ettermiddag å lese. Du glemte kapittel to for en måned siden. Leseren din ble ferdig med det for en time siden.\n\nDenne guiden viser en berømt feil, og så fire feil i én kort scene. Den ene av de fire viser seg å være det beste i hele fortellingen.",
 "steps": [
  {
   "heading": "Se det skje: kula til doktor Watson",
   "body": "Doktor Watson forteller historiene om Sherlock Holmes. Han er tidligere militærlege og ble skutt i Afghanistan. Slik skriver forfatteren, Arthur Conan Doyle, om det, i den rekkefølgen fortellingene kom ut.\n\n- **«Der ble jeg truffet i skulderen av en jezailkule, som knuste knokkelen og streifet arteria subclavia.»** ([*En studie i rødt*](/s/a-study-in-scarlet-183b4p), 1887.) Én kule, ett sted og en leges ord for arterien. Det er så nøyaktig at vi tror på det.\n- **«... men satt og stelte det sårede beinet mitt. En jezailkule hadde gått gjennom det en tid før ...»** (*De fires tegn*, 1890.) Samme slags kule, nå i et bein. Den som husker skulderen, slutter å lese fortellingen og begynner å sjekke forfatteren.\n- **«... det verket tungt hver gang været slo om.»** (Den samme setningen.) Dette er det fine. Såret gjør noe. Lesere husker en detalj som får følger, så du må også huske den.\n- **«Eller vil du heller at jeg sender James til sengs?»** (*Mannen med hareskåret*, 1891.) Watsons kone snakker om Watson. Han heter John.\n\nLeserne tilga Doyle, for det som betyr noe, flyttet seg aldri: hvordan menneskene hans oppfører seg. En karakter er altså laget av to slags ting.\n\n- **Fakta:** øyne, alder, navn, familie, arr. Leseren sjekker dem. De må stemme.\n- **Oppførsel:** det personen alltid gjør, aldri gjør og ikke får sagt. Leseren føler det. Det kan endre seg bare når noe endrer det."
  },
  {
   "heading": "Finn feilene",
   "body": "Ines er 16. Broren Teo er 13. Disse to bitene er fra den samme fortellingen, med åtte kapitler imellom. Les begge og tell hva som har endret seg.\n\n**Kapittel 2**\n\n> Ines satt på havnemuren med ryggen mot vannet. Det gjorde hun alltid.\n>\n> Hun hadde de grå øynene til mormor og var tre år eldre enn Teo, og de tre årene nevnte hun ofte.\n>\n> «Kom igjen, da», sa Teo. «Hopp uti.»\n>\n> «Hold kjeft.»\n\n**Kapittel 10, første utkast**\n\n> Ines stupte fra havnemuren. Saltet sved i de brune øynene hennes. Da hun klatret opp, sto storebroren Teo klar med et håndkle.\n>\n> «Takk, Teo», sa Ines. «Jeg er overmåte takknemlig.»\n\nDet er fire, og de er av fire ulike slag.\n\n- **Grå øyne er blitt brune.** Et faktum. Rett det. Ingen skifter øyenfarge.\n- **Teo var yngre og er nå storebroren hennes.** Et familiebånd. Rett det. Det ødelegger også hver eneste spøk om de tre årene.\n- **«Hold kjeft» er blitt til «Jeg er overmåte takknemlig».** En stemme. Rett det, hvis hun ikke er ironisk. Sørg i så fall for at det høres.\n- **Hun snudde seg aldri mot vannet, og nå stuper hun uti.** En frykt. Stopp her. Dette er kanskje ikke en feil."
  },
  {
   "heading": "Spør om det er en feil eller en forandring",
   "body": "Lesere har ikke noe imot at folk forandrer seg. Det er det de fleste fortellinger handler om. Det som irriterer, er når det skjer mens ingen ser på. Still derfor ett spørsmål: **så leseren hva som forårsaket det?**\n\nHvis det ikke skjedde noe mellom kapittel 2 og kapittel 10, er stupet en feil. Hvis det skjedde noe, kan det være scenen hele fortellingen har vært på vei mot. Da kastet det første utkastet den bort, for Ines hopper uti som om det var lett.\n\nHer er kapittel 10 igjen. Fakta stemmer med kapittel 2. Frykten er der fortsatt, så det koster henne noe å gå uti.\n\n> Ines sto på havnemuren og snudde seg mot vannet. Tennene klapret.\n>\n> «Du trenger ikke», sa Teo.\n>\n> «Hold kjeft.»\n>\n> Hun hoppet uti med beina først og holdt seg for nesa som en liten unge. Hun kom opp rødøyd og bannende. Teo sto der allerede med håndkleet. Han var tretten og så ut som førti.\n\nDet er min versjon, og din kan gå en annen vei. Kanskje stopper hun på kanten og klatrer ned igjen. Se hva hver linje gjør her.\n\n- **«Snudde seg mot vannet.»** Det svarer på «med ryggen mot vannet» fra kapittel 2. Den som husker det, får et lite støt.\n- **«Hold kjeft.»** De samme to ordene. I kapittel 2 betydde de «aldri». Her betyr de «jeg gjør det». Stemmen er den samme, og derfor hører vi at hun har forandret seg.\n- **«Holdt seg for nesa.»** Hun er fortsatt redd. En frykt som bare forsvinner, var aldri noen frykt.\n- **«Han var tretten og så ut som førti.»** Alderen stemmer, og den gjør nytte for seg. Han har vært redd på hennes vegne."
  },
  {
   "heading": "Ha én side per person",
   "body": "De som sjekker bøker for å leve av det, stoler ikke på hukommelsen. En manusvasker i Random House noterer hele tiden mens hun leser: datoer, alder og hvordan folk ser ut. Du kan gjøre det samme med seks linjer. Hvis tre er nok for deg, eller en tegning med piler, så bruk det i stedet.\n\nSkriv ned hver ting **etter** at den har stått i fortellingen, med kapittelnummer. Lista inneholder bare det leseren allerede vet, for det er bare der leseren kan ta deg. Her er siden til Ines.\n\n- **Det folk ser:** grå øyne, som mormor (kap. 2)\n- **Hvem hun hører sammen med:** Teo, bror, tre år yngre. Mormor (kap. 2)\n- **Alltid og aldri:** sitter med ryggen mot sjøen (kap. 2)\n- **Hvordan hun snakker:** kort. «Hold kjeft» kan bety hva som helst (kap. 2, 10)\n- **Hva hun vet, og siden når:** ingenting hemmelig ennå\n- **Hva som forandret henne:** gikk uti vannet mens Teo så på (kap. 10)\n\nDe to siste linjene er de skribenter hopper over. De fanger også opp feilene som er vanskeligst å se."
  },
  {
   "heading": "Legg siden der fortellingen er",
   "body": "En notatbok fungerer. Det viktige er at siden finnes før kapittel ti gjør det.\n\nHver fortelling på {{productName}} har også en privat plan som heter Story Atlas, så siden kan ligge sammen med fortellingen. Åpne Skriv, trykk på tittelen på fortellingen og så på **Åpne planen**. Åpne Karakterer og trykk på **Ny karakter**. Der har de seks linjene sin plass.\n\n- **Det folk ser:** Utseende, Kjennetegn\n- **Hvem hun hører sammen med:** Relasjoner. Legg til en relasjon én gang, så vises den på begges sider\n- **Alltid og aldri:** Verdier og prinsipper, Frykt eller sår\n- **Hvordan hun snakker:** Stemme og væremåte\n- **Hva hun vet:** Hemmeligheter\n- **Hva som forandret henne:** Utvikling\n\nNår du skriver et kapittel, trykker du på navnet til alle som er med, under Karakterer som er til stede. Siden til hver karakter viser da kapitlene de er med i, så du vet hvilke du skal lese på nytt. Ha siden åpen i en egen fane mens du skriver. Leserne ser ingenting av det med mindre du slår det på."
  },
  {
   "heading": "Se opp for fire feil som er vanskelige å oppdage",
   "body": "**Noen vet en ting ingen har fortalt dem.**\n\n> «Jeg er lei for det med faren din», sa Priya.\n\nHvis Priya ikke var der og ingen ringte henne, lurer leseren på hvem som fortalte det. La henne få vite det mens vi ser på.\n\n> Priya så på knaggen ved døra. «Hvor er jakka til faren din?»\n\n**En skade gror over natta.** I kapittel 5 hører han håndleddet knekke. I kapittel 6 heiser han seg over en mur. Behold muren, og la håndleddet koste ham noe.\n\n> Han kom seg over muren med én hånd. Det tok tre forsøk, og det tredje lagde en lyd som en hund hørte.\n\n**Alderen går ikke opp.** Ei jente er ni i kapittel 1. To somre senere er hun fortsatt ni. Skriv ned hvilket år en person ble født i stedet for alderen, og sett en årstid på hvert kapittel. Da kan du alltid regne det ut.\n\n**Personen ligner for mye på seg selv.**\n\n> Ines, som hatet havet, så på havet med hat.\n\nHer leser skribenten høyt fra notatene. Si et trekk én gang, og la det så få følger.\n\n> Ines tok den lange veien til skolen. Den var tolv minutter lengre, og der var det ingen båter."
  },
  {
   "heading": "Reparer en fortelling du allerede har begynt på",
   "body": "Leser du fra første side til siste, skjuler feilene seg, for fortellingen drar deg med. Les person for person i stedet.\n\n1. Velg karakteren som er mest med.\n2. Søk på navnet og les bare de delene karakteren er med i, i rekkefølge.\n3. Fyll ut de seks linjene underveis, med kapittelnummer.\n4. Når to linjer sier hver sin ting, merker du dem **feil** eller **forandring**.\n5. Rett en feil i det senere kapittelet, med mindre den senere versjonen er bedre. Da endrer du den tidligere.\n6. Finn øyeblikket som forårsaket hver forandring. Finnes det ikke, har du nettopp funnet en scene du kan skrive.\n\nDet siste punktet gjør dette verdt en kveld. Du kom for å sjekke øyenfarger, og du går derfra med et kapittel som manglet."
  },
  {
   "heading": "Sjekk din egen karakter",
   "body": "Hvert «nei» viser deg hva du kan jobbe med.\n\n- Stemmer øyne, hår, arr og navn i hvert kapittel?\n- Går alderen opp hvis du teller årstidene?\n- Kan du peke på hvor personen fikk vite alt han eller hun vet?\n- Betyr en skade eller en dårlig dag fortsatt noe i neste kapittel?\n- Hører du hvem som snakker hvis du holder over navnet?\n- Så leseren årsaken til hver forandring?\n\nSpør så en leser. Publiser de to første kapitlene og still ett spørsmål under det andre: «Hva vet dere om henne så langt?» Stemmer svarene med siden din, holder karakteren. Er to lesere uenige, har du funnet linja du skal rette."
  },
  {
   "heading": "Sammenlign fergescenen din med denne",
   "body": "Gjør øvelsen nedenfor først, og kom så tilbake. Dette er ett mulig svar.\n\n> Setene ved vinduet var tomme. Ines satte seg ved midtgangen.\n>\n> «Det tar førti minutter», sa Teo.\n>\n> «Jeg kan telle.»\n>\n> Han la sekken på vindussetet så ingen andre skulle sette seg der. Utenfor havnemuren begynte gulvet å helle, og Ines tok tak i ermet hans, slik han pleide å holde i hennes på skolebussen.\n>\n> «Førti minutter», sa hun.\n>\n> «Trettiseks.»\n\nEtt bad har ikke kurert henne, så hun setter seg vekk fra vannet. Hun er fortsatt kort i tonen mot ham. Det som har endret seg, er hvem som holder hvem i ermet. Før passet hun på ham fordi hun er eldst. Etter havna går det begge veier. Scenen sier det aldri."
  }
 ],
 "example": {
  "title": "Sherlock Holmes' eventyr",
  "author": "Arthur Conan Doyle",
  "text": "«De ser, men De observerer ikke. Forskjellen er tydelig.» Det sier Holmes til Watson i den første fortellingen i boka. Han er skarp, litt uhøflig og svært sikker på seg selv, og slik høres han ut i fortelling etter fortelling. Hold over navnet, og du vet likevel hvem som snakker. Derfor kan leserne tilgi en kule som flytter på seg.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "Ferga",
  "text": "Det er kapittel 11. Ines og Teo må ta en ferge. Turen tar førti minutter, og det finnes ingen annen vei over. Bruk de seks linjene om Ines fra steg 4. Skriv høyst ti linjer. Behold ett faktum, én vane og stemmen hennes. Vis at kapittel 10 forandret noe, men ingen får lov til å si hva. Når du er ferdig, sammenligner du med versjonen i steg 9.",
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
  "title": "Slik holder du en karakter konsekvent: finn feilene og rett dem",
  "description": "Doktor Watsons sår flytter seg fra skulderen til beinet. Se hvordan karakterer sklir ut, hvordan du oppdager det, og når en forandring er bokas beste scene.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan holder du en karakter konsekvent
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'da', $json${
 "title": "Sådan holder du en karakter konsekvent",
 "summary": "Fang de detaljer, der ændrer sig ved en fejl, hav én side pr. person, og kend forskel på en fejl og en ægte forandring.",
 "subtitle": "Doktor Watsons sår flytter sig fra skulderen til benet. Se, hvordan karakterer kommer ud af kurs, hvordan du opdager det, og hvornår en forandring er bogens bedste scene.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Læseren tror på en karakter, fordi hun er den samme, også når skribenten kigger væk. Øjnene beholder farven. Lillesøsteren bliver ved med at være lille. En, der hader havet, slentrer ikke ud i det, fordi handlingen har brug for, at hun bliver våd.\n\nKarakterer kommer ud af kurs, fordi en fortælling tager uger at skrive og en eftermiddag at læse. Du glemte kapitel to for en måned siden. Din læser blev færdig med det for en time siden.\n\nGuiden viser en berømt fejl og derefter fire fejl i én kort scene. Den ene af de fire viser sig at være det bedste i hele fortællingen.",
 "steps": [
  {
   "heading": "Se det ske: doktor Watsons kugle",
   "body": "Doktor Watson fortæller historierne om Sherlock Holmes. Han er tidligere militærlæge og blev skudt i Afghanistan. Sådan skriver forfatteren, Arthur Conan Doyle, om det, i den rækkefølge fortællingerne udkom.\n\n- **»Der blev jeg ramt i skulderen af en jezailkugle, som splintrede knoglen og strejfede arteria subclavia.«** ([*En studie i rødt*](/s/a-study-in-scarlet-183b4p), 1887.) Én kugle, ét sted og en læges ord for arterien. Det er så præcist, at vi tror på det.\n- **»... men sad og plejede mit sårede ben. En jezailkugle var gået igennem det nogen tid før ...«** (*De fires tegn*, 1890.) Samme slags kugle, nu i et ben. Den, der husker skulderen, holder op med at læse fortællingen og begynder at tjekke forfatteren.\n- **»... det værkede tungt, hver gang vejret slog om.«** (Den samme sætning.) Det her er det gode. Såret gør noget. Læsere husker en detalje, der får følger, så du er også nødt til at huske den.\n- **»Eller vil du hellere have, at jeg sender James i seng?«** (*Manden med hareskåret*, 1891.) Watsons kone taler om Watson. Han hedder John.\n\nLæserne tilgav Doyle, for det, der betyder noget, flyttede sig aldrig: hvordan hans mennesker opfører sig. En karakter er altså lavet af to slags ting.\n\n- **Fakta:** øjne, alder, navn, familie, ar. Læseren tjekker dem. De skal passe.\n- **Opførsel:** det, personen altid gør, aldrig gør og ikke kan få sagt. Læseren mærker det. Det må kun ændre sig, når noget ændrer det."
  },
  {
   "heading": "Find fejlene",
   "body": "Ines er 16. Hendes bror Teo er 13. De her to stykker er fra den samme fortælling med otte kapitler imellem. Læs begge, og tæl, hvad der har ændret sig.\n\n**Kapitel 2**\n\n> Ines sad på havnemuren med ryggen mod vandet. Det gjorde hun altid.\n>\n> Hun havde mormors grå øjne og var tre år ældre end Teo, og de tre år nævnte hun tit.\n>\n> »Kom nu,« sagde Teo. »Hop i.«\n>\n> »Hold kæft.«\n\n**Kapitel 10, første kladde**\n\n> Ines sprang på hovedet fra havnemuren. Saltet sved i hendes brune øjne. Da hun kravlede op, stod hendes storebror Teo klar med et håndklæde.\n>\n> »Tak, Teo,« sagde Ines. »Jeg er dig overordentlig taknemmelig.«\n\nDer er fire, og de er af fire forskellige slags.\n\n- **Grå øjne er blevet brune.** Et faktum. Ret det. Ingen skifter øjenfarve.\n- **Teo var yngre og er nu hendes storebror.** Et familiebånd. Ret det. Det ødelægger også hver eneste joke om de tre år.\n- **»Hold kæft« er blevet til »Jeg er dig overordentlig taknemmelig«.** En stemme. Ret det, medmindre hun er ironisk. Sørg i så fald for, at det kan høres.\n- **Hun vendte sig aldrig mod vandet, og nu springer hun i.** En frygt. Stop her. Det er måske ikke en fejl."
  },
  {
   "heading": "Spørg, om det er en fejl eller en forandring",
   "body": "Læsere har ikke noget imod, at folk forandrer sig. Det er det, de fleste fortællinger handler om. Det, der irriterer, er, når det sker, mens ingen kigger. Stil derfor ét spørgsmål: **så læseren, hvad der forårsagede det?**\n\nHvis der ikke skete noget mellem kapitel 2 og kapitel 10, er springet en fejl. Hvis der skete noget, kan det være den scene, hele fortællingen har været på vej hen imod. Så spildte den første kladde den, for Ines hopper i, som om det var let.\n\nHer er kapitel 10 igen. Fakta passer med kapitel 2. Frygten er der stadig, så det koster hende noget at gå i.\n\n> Ines stod på havnemuren og vendte sig om mod vandet. Hendes tænder klaprede.\n>\n> »Du behøver ikke,« sagde Teo.\n>\n> »Hold kæft.«\n>\n> Hun hoppede i med fødderne først og holdt sig for næsen som en lille unge. Hun kom op, rødøjet og bandende. Teo stod der allerede med håndklædet. Han var tretten og lignede en på fyrre.\n\nDet er min version, og din kan gå en anden vej. Måske stopper hun på kanten og kravler ned igen. Se, hvad hver linje gør her.\n\n- **»Vendte sig om mod vandet.«** Det svarer på »med ryggen mod vandet« fra kapitel 2. Den, der husker det, får et lille gib.\n- **»Hold kæft.«** De samme to ord. I kapitel 2 betød de »aldrig«. Her betyder de »jeg gør det«. Stemmen er den samme, og derfor kan vi høre, at hun har forandret sig.\n- **»Holdt sig for næsen.«** Hun er stadig bange. En frygt, der bare forsvinder, var aldrig en frygt.\n- **»Han var tretten og lignede en på fyrre.«** Alderen passer, og den gør gavn. Han har været bange for hendes skyld."
  },
  {
   "heading": "Hav én side pr. person",
   "body": "Folk, der lever af at tjekke bøger, stoler ikke på hukommelsen. En manuskriptredaktør hos Random House tager hele tiden noter, mens hun læser: datoer, aldre og hvordan folk ser ud. Du kan gøre det samme med seks linjer. Hvis tre er nok til dig, eller en tegning med pile, så brug det i stedet.\n\nSkriv hver ting ned, **efter** at den har stået i fortællingen, med kapitlets nummer. Listen rummer kun det, læseren allerede ved, for det er kun der, læseren kan fange dig. Her er siden om Ines.\n\n- **Det, folk ser:** grå øjne som mormors (kap. 2)\n- **Hvem hun hører sammen med:** Teo, bror, tre år yngre. Mormor (kap. 2)\n- **Altid og aldrig:** sidder med ryggen mod havet (kap. 2)\n- **Sådan taler hun:** kort. »Hold kæft« kan betyde hvad som helst (kap. 2, 10)\n- **Hvad hun ved, og siden hvornår:** intet hemmeligt endnu\n- **Hvad der forandrede hende:** gik i vandet, mens Teo så på (kap. 10)\n\nDe to sidste linjer er dem, skribenter springer over. De fanger også de fejl, der er sværest at se."
  },
  {
   "heading": "Læg siden der, hvor fortællingen er",
   "body": "En notesbog virker. Det vigtige er, at siden findes, før kapitel ti gør.\n\nHver fortælling på {{productName}} har også en privat plan, der hedder Story Atlas, så siden kan ligge sammen med fortællingen. Åbn Skriv, tryk på fortællingens titel og derefter på **Åbn planen**. Åbn Karakterer, og tryk på **Ny karakter**. Der har de seks linjer deres plads.\n\n- **Det, folk ser:** Udseende, Særlige kendetegn\n- **Hvem hun hører sammen med:** Relationer. Tilføj en relation én gang, så vises den på begges sider\n- **Altid og aldrig:** Værdier og principper, Frygt eller sår\n- **Sådan taler hun:** Stemme og vaner\n- **Hvad hun ved:** Hemmeligheder\n- **Hvad der forandrede hende:** Udvikling\n\nNår du skriver et kapitel, trykker du på navnet på alle, der er med, under Karakterer, der er til stede. Hver karakters side viser så de kapitler, de er med i, så du ved, hvilke du skal genlæse. Hav siden åben i en fane for sig, mens du skriver. Læserne ser intet af det, medmindre du slår det til."
  },
  {
   "heading": "Hold øje med fire fejl, der er svære at se",
   "body": "**Nogen ved noget, som ingen har fortalt dem.**\n\n> »Jeg er ked af det med din far,« sagde Priya.\n\nHvis Priya ikke var der, og ingen ringede til hende, undrer læseren sig over, hvem der sagde det. Lad hende finde ud af det, mens vi ser på.\n\n> Priya så på knagen ved døren. »Hvor er din fars jakke?«\n\n**En skade heler på en nat.** I kapitel 5 hører han håndleddet knække. I kapitel 6 trækker han sig op over en mur. Behold muren, og lad håndleddet koste ham noget.\n\n> Han kom over muren med én hånd. Det tog tre forsøg, og det tredje lavede en lyd, som en hund hørte.\n\n**Aldrene går ikke op.** En pige er ni i kapitel 1. To somre senere er hun stadig ni. Skriv ned, hvilket år en person er født, i stedet for alderen, og sæt en årstid på hvert kapitel. Så kan du altid regne det ud.\n\n**Personen ligner sig selv for meget.**\n\n> Ines, som hadede havet, så på havet med had.\n\nHer læser skribenten højt af noterne. Sig et træk én gang, og lad det så få følger.\n\n> Ines tog den lange vej til skole. Den var tolv minutter længere, og der var ingen både."
  },
  {
   "heading": "Reparer en fortælling, du allerede er begyndt på",
   "body": "Når du læser fra første til sidste side, gemmer fejlene sig, for fortællingen trækker dig med. Læs person for person i stedet.\n\n1. Vælg den karakter, der er mest med.\n2. Søg på navnet, og læs kun de dele, karakteren er med i, i rækkefølge.\n3. Udfyld de seks linjer undervejs med kapitelnumre.\n4. Når to linjer siger hver sit, mærker du dem **fejl** eller **forandring**.\n5. Ret en fejl i det senere kapitel, medmindre den senere version er bedre. Så ændrer du den tidligere.\n6. Find det øjeblik, der forårsagede hver forandring. Findes det ikke, har du lige fundet en scene, du kan skrive.\n\nDet sidste punkt gør det her en aften værd. Du kom for at tjekke øjenfarver, og du går derfra med et kapitel, der manglede."
  },
  {
   "heading": "Tjek din egen karakter",
   "body": "Hvert »nej« viser dig, hvad du kan arbejde med.\n\n- Passer øjne, hår, ar og navn i hvert kapitel?\n- Går aldrene op, hvis du tæller årstiderne?\n- Kan du pege på, hvor personen har al sin viden fra?\n- Betyder en skade eller en dårlig dag stadig noget i næste kapitel?\n- Kan du høre, hvem der taler, hvis du dækker navnet til?\n- Så læseren årsagen til hver forandring?\n\nSpørg så en læser. Publicer de første to kapitler, og stil ét spørgsmål under det andet: »Hvad ved I om hende indtil nu?« Passer svarene med din side, holder karakteren. Er to læsere uenige, har du fundet den linje, du skal rette."
  },
  {
   "heading": "Sammenlign din færgescene med den her",
   "body": "Lav øvelsen nedenfor først, og kom så tilbage. Det her er ét muligt svar.\n\n> Sæderne ved vinduet var tomme. Ines satte sig ved midtergangen.\n>\n> »Det tager fyrre minutter,« sagde Teo.\n>\n> »Jeg kan godt tælle.«\n>\n> Han lagde sin taske på vinduessædet, så ingen andre satte sig der. Uden for havnemuren begyndte gulvet at hælde, og Ines greb fat i hans ærme, sådan som han plejede at holde i hendes i skolebussen.\n>\n> »Fyrre minutter,« sagde hun.\n>\n> »Seksogtredive.«\n\nÉn svømmetur har ikke kureret hende, så hun sætter sig væk fra vandet. Hun er stadig kort for hovedet over for ham. Det, der har ændret sig, er, hvem der holder i hvis ærme. Før passede hun på ham, fordi hun er ældst. Siden havnen går det begge veje. Scenen siger det aldrig."
  }
 ],
 "example": {
  "title": "Sherlock Holmes' eventyr",
  "author": "Arthur Conan Doyle",
  "text": "»De ser, men De lægger ikke mærke til det. Forskellen er tydelig.« Det siger Holmes til Watson i bogens første fortælling. Han er skarp, lidt uforskammet og meget sikker på sig selv, og sådan lyder han i fortælling efter fortælling. Dæk hans navn til, og du ved stadig, hvem der taler. Derfor kan læserne tilgive en kugle, der flytter sig.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "Færgen",
  "text": "Det er kapitel 11. Ines og Teo skal med en færge. Turen tager fyrre minutter, og der er ingen anden vej over. Brug de seks linjer om Ines fra trin 4. Skriv højst ti linjer. Behold ét faktum, én vane og hendes stemme. Vis, at kapitel 10 forandrede noget, men ingen må sige hvad. Når du er færdig, sammenligner du med versionen i trin 9.",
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
  "title": "Sådan holder du en karakter konsekvent: find fejlene, og ret dem",
  "description": "Doktor Watsons sår flytter sig fra skulderen til benet. Se, hvordan karakterer kommer ud af kurs, hvordan du opdager det, og hvornår det er godt.",
  "hidden": false
 }
}$json$::jsonb);

-- de: So bleibt sich eine Figur treu
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'de', $json${
 "title": "So bleibt sich eine Figur treu",
 "summary": "Finde Details, die sich unbemerkt ändern, führe pro Figur eine Seite und trenne Fehler von echter Veränderung.",
 "subtitle": "Doktor Watsons Wunde wandert von der Schulter ins Bein. Wie Figuren sich unbemerkt verändern, woran du es erkennst und wann eine Veränderung die beste Szene ist.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Wer liest, glaubt an eine Figur, weil sie dieselbe bleibt, auch wenn beim Schreiben gerade niemand hinsieht. Die Augen behalten ihre Farbe. Die kleine Schwester bleibt klein. Wer das Meer hasst, schlendert nicht hinein, bloß weil die Handlung jemanden mit nassen Haaren braucht.\n\nFiguren verändern sich unbemerkt, weil eine Geschichte Wochen braucht, bis sie geschrieben ist, und einen Nachmittag, bis sie gelesen ist. Kapitel zwei hast du vor einem Monat vergessen. Wer dich liest, war vor einer Stunde damit fertig.\n\nDieser Guide zeigt einen berühmten Fehler und dann vier Fehler in einer kurzen Szene. Einer der vier ist am Ende das Beste an der ganzen Geschichte.",
 "steps": [
  {
   "heading": "Sieh dir an, wie es passiert: Doktor Watsons Kugel",
   "body": "Doktor Watson erzählt die Geschichten von Sherlock Holmes. Er war Militärarzt und wurde in Afghanistan angeschossen. So schreibt sein Autor, Arthur Conan Doyle, darüber, in der Reihenfolge, in der die Geschichten erschienen.\n\n- **„Dort traf mich eine Jezail-Kugel in die Schulter, die den Knochen zerschmetterte und die Arteria subclavia streifte.“** ([*Eine Studie in Scharlachrot*](/s/a-study-in-scarlet-183b4p), 1887.) Eine Kugel, eine Stelle und ein Arztwort für die Arterie. Das ist so genau, dass wir es glauben.\n- **„... sondern saß da und pflegte mein verwundetes Bein. Einige Zeit zuvor war eine Jezail-Kugel hindurchgegangen ...“** (*Das Zeichen der Vier*, 1890.) Dieselbe Sorte Kugel, jetzt im Bein. Wer sich an die Schulter erinnert, liest nicht mehr die Geschichte, sondern kontrolliert den Autor.\n- **„... es schmerzte dumpf bei jedem Wetterwechsel.“** (Derselbe Satz.) Das ist das Gute daran. Die Wunde tut etwas. Ein Detail, das Folgen hat, bleibt im Gedächtnis, also musst auch du es dir merken.\n- **„Oder soll ich James lieber ins Bett schicken?“** (*Der Mann mit der entstellten Lippe*, 1891.) Watsons Frau spricht über Watson. Er heißt John.\n\nMan hat Doyle verziehen, denn das Wichtige hat sich nie verschoben: wie seine Menschen sich verhalten. Eine Figur besteht also aus zweierlei.\n\n- **Fakten:** Augen, Alter, Name, Familie, Narben. Die prüft man beim Lesen. Sie müssen stimmen.\n- **Verhalten:** was diese Person immer tut, nie tut und nicht sagen kann. Das spürt man beim Lesen. Es darf sich nur ändern, wenn etwas es ändert."
  },
  {
   "heading": "Finde die Fehler",
   "body": "Ines ist 16. Ihr Bruder Teo ist 13. Diese beiden Stücke stammen aus derselben Geschichte, acht Kapitel auseinander. Lies beide und zähle, was sich geändert hat.\n\n**Kapitel 2**\n\n> Ines saß auf der Hafenmauer, mit dem Rücken zum Wasser. Das tat sie immer.\n>\n> Sie hatte Omas graue Augen und war drei Jahre älter als Teo, und die drei Jahre erwähnte sie oft.\n>\n> „Na los“, sagte Teo. „Spring rein.“\n>\n> „Halt die Klappe.“\n\n**Kapitel 10, erster Entwurf**\n\n> Ines machte einen Kopfsprung von der Hafenmauer. Das Salz brannte in ihren braunen Augen. Als sie herauskletterte, hielt ihr großer Bruder Teo ihr ein Handtuch hin.\n>\n> „Danke, Teo“, sagte Ines. „Ich bin dir außerordentlich dankbar.“\n\nEs sind vier, und zwar vier verschiedene Arten.\n\n- **Graue Augen sind jetzt braun.** Ein Fakt. Korrigieren. Niemandes Augen wechseln die Farbe.\n- **Teo war jünger und ist jetzt ihr großer Bruder.** Eine Familienbeziehung. Korrigieren. Außerdem macht es jeden Witz über die drei Jahre kaputt.\n- **Aus „Halt die Klappe“ wurde „Ich bin dir außerordentlich dankbar“.** Eine Stimme. Korrigieren, außer sie meint es ironisch. Dann sorge dafür, dass man das hört.\n- **Sie sah nie zum Wasser, und jetzt springt sie hinein.** Eine Angst. Halt. Das ist vielleicht kein Fehler."
  },
  {
   "heading": "Frag dich, ob es ein Fehler oder eine Veränderung ist",
   "body": "Niemand stört sich daran, dass Menschen sich ändern. Davon handeln die meisten Geschichten. Es stört, wenn es passiert, während keiner hinsieht. Stell darum eine Frage: **War beim Lesen zu sehen, was es ausgelöst hat?**\n\nWenn zwischen Kapitel 2 und Kapitel 10 nichts passiert ist, ist der Sprung ein Fehler. Wenn etwas passiert ist, läuft vielleicht die ganze Geschichte auf diese Szene zu. Dann hat der erste Entwurf sie verschenkt, denn Ines springt, als wäre es leicht.\n\nHier ist Kapitel 10 noch einmal. Die Fakten passen zu Kapitel 2. Die Angst ist noch da, also kostet der Sprung sie etwas.\n\n> Ines stand auf der Hafenmauer und drehte sich zum Wasser um. Ihre Zähne klapperten.\n>\n> „Du musst nicht“, sagte Teo.\n>\n> „Halt die Klappe.“\n>\n> Sie sprang mit den Füßen voran und hielt sich die Nase zu wie ein kleines Kind. Mit roten Augen und fluchend kam sie hoch. Teo stand schon mit dem Handtuch da. Er war dreizehn und sah aus wie vierzig.\n\nDas ist meine Fassung, deine kann anders laufen. Vielleicht bleibt sie am Rand stehen und klettert wieder hinunter. Sieh dir an, was jede Zeile hier tut.\n\n- **„Drehte sich zum Wasser um.“** Das antwortet auf „mit dem Rücken zum Wasser“ aus Kapitel 2. Wer sich erinnert, erschrickt ein wenig.\n- **„Halt die Klappe.“** Dieselben drei Wörter. In Kapitel 2 hießen sie „niemals“. Hier heißen sie „ich mach’s“. Ihre Stimme blieb gleich, darum hören wir, dass sie sich verändert hat.\n- **„Hielt sich die Nase zu.“** Sie hat noch Angst. Eine Angst, die einfach verschwindet, war nie eine.\n- **„Er war dreizehn und sah aus wie vierzig.“** Das Alter stimmt und hat eine Aufgabe. Er hatte Angst um sie."
  },
  {
   "heading": "Führe für jede Figur eine Seite",
   "body": "Wer beruflich Bücher prüft, verlässt sich nicht auf sein Gedächtnis. Eine Lektorin bei Random House macht sich beim Lesen laufend Notizen, zu Daten, Alter und Aussehen. Das kannst du auch, mit sechs Zeilen. Wenn dir drei reichen oder eine Zeichnung mit Pfeilen, nimm das.\n\nSchreib alles erst auf, **nachdem** es in der Geschichte vorkam, mit der Kapitelnummer. Die Liste enthält nur, was beim Lesen schon bekannt ist, denn nur dabei kann man dich erwischen. Hier ist die Seite für Ines.\n\n- **Was man sieht:** graue Augen, wie Oma (Kap. 2)\n- **Zu wem sie gehört:** Teo, Bruder, drei Jahre jünger. Oma (Kap. 2)\n- **Immer und nie:** sitzt mit dem Rücken zum Meer (Kap. 2)\n- **Wie sie spricht:** knapp. „Halt die Klappe“ kann alles heißen (Kap. 2, 10)\n- **Was sie weiß und seit wann:** noch nichts Geheimes\n- **Was sie verändert hat:** ging ins Wasser, während Teo zusah (Kap. 10)\n\nDie letzten beiden Zeilen werden meistens weggelassen. Dabei finden gerade sie die Fehler, die am schwersten zu sehen sind."
  },
  {
   "heading": "Leg die Seite dorthin, wo die Geschichte ist",
   "body": "Ein Notizbuch reicht. Wichtig ist, dass es die Seite gibt, bevor es Kapitel zehn gibt.\n\nJede Geschichte auf {{productName}} hat auch einen privaten Plan, den Story Atlas. So liegt die Seite direkt bei der Geschichte. Öffne Schreiben, drücke auf den Titel der Geschichte und dann auf **Plan öffnen**. Öffne Figuren und drücke auf **Neue Figur**. Dort haben die sechs Zeilen ihren Platz.\n\n- **Was man sieht:** Aussehen, Besondere Merkmale\n- **Zu wem sie gehört:** Beziehungen. Einmal eintragen, und es steht auf den Seiten beider Figuren\n- **Immer und nie:** Werte und Grundsätze, Angst oder Wunde\n- **Wie sie spricht:** Stimme und Eigenheiten\n- **Was sie weiß:** Geheimnisse\n- **Was sie verändert hat:** Entwicklung\n\nDrücke beim Schreiben eines Kapitels unter Anwesende Figuren auf alle Namen, die darin vorkommen. Auf der Seite jeder Figur stehen dann ihre Kapitel, und du weißt, welche du noch einmal lesen solltest. Lass die Seite beim Schreiben in einem zweiten Tab offen. Lesende sehen nichts davon, solange du es nicht einschaltest."
  },
  {
   "heading": "Achte auf vier Fehler, die schwer zu sehen sind",
   "body": "**Jemand weiß etwas, das niemand erzählt hat.**\n\n> „Das mit deinem Vater tut mir leid“, sagte Priya.\n\nWenn Priya nicht dabei war und niemand sie angerufen hat, fragt man sich, von wem sie es weiß. Lass sie es vor unseren Augen erfahren.\n\n> Priya sah zum Haken neben der Tür. „Wo ist die Jacke von deinem Vater?“\n\n**Eine Verletzung heilt über Nacht.** In Kapitel 5 hört er sein Handgelenk knacken. In Kapitel 6 zieht er sich an einer Mauer hoch. Behalte die Mauer und lass das Handgelenk ihn etwas kosten.\n\n> Mit einer Hand kam er über die Mauer. Er brauchte drei Versuche, und der dritte machte ein Geräusch, das ein Hund hörte.\n\n**Das Alter geht nicht mehr auf.** Ein Mädchen ist in Kapitel 1 neun. Zwei Sommer später ist es immer noch neun. Notiere das Geburtsjahr statt des Alters und gib jedem Kapitel eine Jahreszeit. Dann kannst du es immer ausrechnen.\n\n**Die Figur ist sich zu ähnlich.**\n\n> Ines, die das Meer hasste, sah das Meer hasserfüllt an.\n\nHier werden die Notizen laut vorgelesen. Nenne eine Eigenschaft einmal und lass sie dann etwas bewirken.\n\n> Ines nahm den langen Weg zur Schule. Er dauerte zwölf Minuten länger, und es lagen keine Boote dort."
  },
  {
   "heading": "Repariere eine Geschichte, die du schon angefangen hast",
   "body": "Wer von der ersten bis zur letzten Seite liest, übersieht Fehler, weil die Geschichte einen mitzieht. Lies stattdessen Figur für Figur.\n\n1. Nimm die Figur, die am häufigsten vorkommt.\n2. Suche nach ihrem Namen und lies nur die Stellen mit ihr, der Reihe nach.\n3. Fülle dabei die sechs Zeilen aus, mit Kapitelnummern.\n4. Wenn zwei Zeilen sich widersprechen, markiere sie als **Fehler** oder **Veränderung**.\n5. Korrigiere einen Fehler im späteren Kapitel, außer die spätere Fassung ist besser. Dann ändere das frühere.\n6. Suche zu jeder Veränderung den Moment, der sie ausgelöst hat. Gibt es keinen, hast du gerade eine Szene gefunden, die noch fehlt.\n\nWegen des letzten Punkts lohnt sich der Abend. Du wolltest Augenfarben prüfen und gehst mit einem fehlenden Kapitel."
  },
  {
   "heading": "Prüfe deine eigene Figur",
   "body": "Jedes „Nein“ zeigt dir, woran du arbeiten kannst.\n\n- Stimmen Augen, Haare, Narben und Name in jedem Kapitel?\n- Geht das Alter auf, wenn du die Jahreszeiten zählst?\n- Kannst du für alles, was die Figur weiß, zeigen, woher sie es weiß?\n- Zählt eine Verletzung oder ein schlechter Tag im nächsten Kapitel noch?\n- Erkennst du, wer spricht, wenn du den Namen zuhältst?\n- War bei jeder Veränderung der Grund zu sehen?\n\nFrag danach jemanden, der liest. Veröffentliche die ersten zwei Kapitel und stell unter das zweite eine Frage: „Was wisst ihr bisher über sie?“ Passen die Antworten zu deiner Seite, hält die Figur. Sind sich zwei uneinig, hast du die Zeile gefunden, die du ändern musst."
  },
  {
   "heading": "Vergleiche deine Fährszene mit dieser",
   "body": "Mach zuerst die Übung unten und komm dann zurück. Das hier ist eine mögliche Antwort.\n\n> Die Plätze am Fenster waren leer. Ines nahm einen am Gang.\n>\n> „Es dauert vierzig Minuten“, sagte Teo.\n>\n> „Ich kann zählen.“\n>\n> Er stellte seine Tasche auf den Fensterplatz, damit sich dort niemand hinsetzte. Hinter der Hafenmauer neigte sich der Boden, und Ines griff nach seinem Ärmel, so wie er früher im Schulbus nach ihrem.\n>\n> „Vierzig Minuten“, sagte sie.\n>\n> „Sechsunddreißig.“\n\nEinmal schwimmen hat sie nicht geheilt, also setzt sie sich weg vom Wasser. Sie ist immer noch kurz angebunden. Geändert hat sich, wer wessen Ärmel hält. Früher hat sie auf ihn aufgepasst, weil sie älter ist. Seit dem Hafen gilt es in beide Richtungen. Die Szene sagt es nie."
  }
 ],
 "example": {
  "title": "Die Abenteuer des Sherlock Holmes",
  "author": "Arthur Conan Doyle",
  "text": "„Sie sehen, aber Sie beobachten nicht. Der Unterschied ist klar.“ Das sagt Holmes in der ersten Geschichte des Buchs zu Watson. Er ist scharf, etwas unhöflich und sehr von sich überzeugt, und so klingt er in einer Geschichte nach der anderen. Halte den Namen zu, und du weißt trotzdem, wer spricht. Darum lässt sich eine Kugel verzeihen, die wandert.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "Die Fähre",
  "text": "Wir sind in Kapitel 11. Ines und Teo müssen mit einer Fähre fahren. Die Fahrt dauert vierzig Minuten, und einen anderen Weg gibt es nicht. Nimm die sechs Zeilen über Ines aus Schritt 4. Schreib höchstens zehn Zeilen. Behalte einen Fakt, eine Gewohnheit und ihre Stimme. Zeig, dass Kapitel 10 etwas verändert hat, aber niemand darf sagen, was. Wenn du fertig bist, vergleiche mit der Fassung in Schritt 9.",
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
  "title": "Figuren stimmig halten: Fehler finden und beheben",
  "description": "Doktor Watsons Wunde wandert von der Schulter ins Bein. Wie Figuren sich unbemerkt verändern, woran du es erkennst und wann sie die beste Szene ergibt.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Garder un personnage cohérent
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'fr', $json${
 "title": "Garder un personnage cohérent",
 "summary": "Repère les détails qui glissent, tiens une page par personnage et distingue l’erreur du vrai changement.",
 "subtitle": "La blessure du docteur Watson passe de l’épaule à la jambe. Comment un personnage dérive, comment le voir et quand un changement fait la meilleure scène.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "On croit à un personnage parce qu’il reste le même quand l’auteur regarde ailleurs. Les yeux gardent leur couleur. La petite sœur reste petite. Quelqu’un qui déteste la mer ne va pas s’y baigner tranquillement juste parce que l’intrigue le demande.\n\nLes personnages dérivent parce qu’une histoire prend des semaines à écrire et un après-midi à lire. Tu as oublié le chapitre deux il y a un mois. La personne qui te lit l’a fini il y a une heure.\n\nCe guide montre une erreur célèbre, puis quatre erreurs dans une seule scène courte. L’une des quatre se révèle être ce que l’histoire a de meilleur.",
 "steps": [
  {
   "heading": "Regarde comment ça arrive : la balle du docteur Watson",
   "body": "Le docteur Watson raconte les histoires de Sherlock Holmes. C’est un ancien médecin militaire, blessé par balle en Afghanistan. Voici ce que son auteur, Arthur Conan Doyle, en dit, dans l’ordre de parution.\n\n- **« Là, je fus frappé à l’épaule par une balle de jezaïl, qui brisa l’os et effleura l’artère sous-clavière. »** ([*Une étude en rouge*](/s/a-study-in-scarlet-183b4p), 1887.) Une balle, un endroit et un mot de médecin pour l’artère. C’est si précis qu’on y croit.\n- **« ... mais je restai assis à soigner ma jambe blessée. Une balle de jezaïl l’avait traversée quelque temps plus tôt ... »** (*Le Signe des quatre*, 1890.) La même sorte de balle, mais dans une jambe. Qui se souvient de l’épaule arrête de lire l’histoire et se met à surveiller l’auteur.\n- **« ... elle me faisait sourdement souffrir à chaque changement de temps. »** (La même phrase.) Voilà ce qui est réussi. La blessure agit. On retient un détail qui a des effets, donc tu dois le retenir aussi.\n- **« Ou préfères-tu que j’envoie James se coucher ? »** (*L’Homme à la lèvre tordue*, 1891.) La femme de Watson parle de Watson. Il s’appelle John.\n\nOn a pardonné à Doyle, parce que l’essentiel n’a jamais bougé : la façon dont ses personnages se conduisent. Un personnage est donc fait de deux sortes de choses.\n\n- **Les faits :** yeux, âge, nom, famille, cicatrices. On les vérifie en lisant. Ils doivent concorder.\n- **Le comportement :** ce que cette personne fait toujours, ne fait jamais et n’arrive pas à dire. On le sent en lisant. Il ne change que si quelque chose le change."
  },
  {
   "heading": "Trouve les erreurs",
   "body": "Ines a 16 ans. Son frère Teo en a 13. Ces deux passages viennent de la même histoire, à huit chapitres d’écart. Lis les deux et compte ce qui a changé.\n\n**Chapitre 2**\n\n> Ines était assise sur le mur du port, dos à l’eau. Comme toujours.\n>\n> Elle avait les yeux gris de Mamie et trois ans de plus que Teo, et ces trois ans, elle en parlait souvent.\n>\n> « Allez, dit Teo. Saute. »\n>\n> « La ferme. »\n\n**Chapitre 10, premier jet**\n\n> Ines plongea du mur du port. Le sel piquait ses yeux marron. Quand elle remonta, son grand frère Teo lui tendait une serviette.\n>\n> « Merci, Teo, dit Ines. Je te suis extrêmement reconnaissante. »\n\nIl y en a quatre, de quatre sortes différentes.\n\n- **Les yeux gris sont devenus marron.** Un fait. Corrige. Personne ne change de couleur d’yeux.\n- **Teo était plus jeune et devient son grand frère.** Un lien de famille. Corrige. Cela casse aussi toutes les blagues sur les trois ans.\n- **« La ferme » est devenu « Je te suis extrêmement reconnaissante ».** Une voix. Corrige, sauf si elle se moque. Dans ce cas, fais en sorte qu’on l’entende.\n- **Elle tournait toujours le dos à l’eau et la voilà qui plonge.** Une peur. Arrête-toi. Ce n’est peut-être pas une erreur."
  },
  {
   "heading": "Demande-toi si c’est une erreur ou un changement",
   "body": "Personne ne reproche aux gens de changer. La plupart des histoires servent à ça. Ce qui gêne, c’est quand ça se passe sans témoin. Pose donc une seule question : **a-t-on vu ce qui l’a provoqué ?**\n\nS’il ne s’est rien passé entre les chapitres 2 et 10, le plongeon est une erreur. Sinon, c’est peut-être la scène vers laquelle toute l’histoire marchait. Le premier jet l’a alors gâchée, car Ines plonge comme si c’était facile.\n\nRevoici le chapitre 10. Les faits concordent avec le chapitre 2. La peur est encore là, donc sauter lui coûte.\n\n> Debout sur le mur du port, Ines se retourna face à l’eau. Elle claquait des dents.\n>\n> « Tu n’es pas obligée », dit Teo.\n>\n> « La ferme. »\n>\n> Elle sauta les pieds en avant, en se bouchant le nez comme une gamine. Elle remonta les yeux rouges, en jurant. Teo était déjà là avec la serviette. Il avait treize ans et en paraissait quarante.\n\nC’est ma version, et la tienne peut aller ailleurs. Elle pourrait s’arrêter au bord et redescendre. Regarde ce que fait chaque ligne.\n\n- **« Se retourna face à l’eau. »** Cela répond à « dos à l’eau », au chapitre 2. Qui s’en souvient reçoit un petit choc.\n- **« La ferme. »** Les deux mêmes mots. Au chapitre 2, ils voulaient dire « jamais ». Ici, « j’y vais ». Sa voix n’a pas bougé, alors on entend qu’elle, elle a changé.\n- **« En se bouchant le nez. »** Elle a encore peur. Une peur qui s’envole n’en était pas une.\n- **« Il avait treize ans et en paraissait quarante. »** L’âge est juste, et il sert. Il a eu peur pour elle."
  },
  {
   "heading": "Tiens une page par personnage",
   "body": "Les gens dont le métier est de vérifier des livres ne se fient pas à leur mémoire. Une correctrice de Random House prend des notes tout au long de sa lecture : dates, âges, apparence. Tu peux faire pareil en six lignes. Si trois te suffisent, ou un dessin avec des flèches, prends ça.\n\nNote chaque chose **après** son apparition dans l’histoire, avec le numéro du chapitre. La liste ne contient que ce qu’on sait déjà en lisant, car c’est seulement là qu’on peut te prendre en faute. Voici la page d’Ines.\n\n- **Ce qu’on voit :** yeux gris, comme Mamie (chap. 2)\n- **Ses proches :** Teo, frère, trois ans de moins. Mamie (chap. 2)\n- **Toujours et jamais :** s’assoit dos à la mer (chap. 2)\n- **Sa façon de parler :** brève. « La ferme » peut tout vouloir dire (chap. 2, 10)\n- **Ce qu’elle sait, et depuis quand :** rien de secret pour l’instant\n- **Ce qui l’a changée :** est entrée dans l’eau sous les yeux de Teo (chap. 10)\n\nLes deux dernières lignes sont celles qu’on oublie. Ce sont aussi celles qui révèlent les erreurs les plus difficiles à voir."
  },
  {
   "heading": "Mets la page là où est l’histoire",
   "body": "Un carnet convient très bien. L’important, c’est que la page existe avant le chapitre dix.\n\nChaque histoire sur {{productName}} a aussi un plan privé, le Story Atlas, et la page peut donc rester avec l’histoire. Ouvre Écrire, appuie sur le titre de l’histoire, puis sur **Ouvrir le plan**. Ouvre Personnages et appuie sur **Nouveau personnage**. Les six lignes y ont leur place.\n\n- **Ce qu’on voit :** Apparence, Signes distinctifs\n- **Ses proches :** Relations. Ajoute un lien une fois, il s’affiche sur les deux pages\n- **Toujours et jamais :** Valeurs et principes, Peur ou blessure\n- **Sa façon de parler :** Voix et manières\n- **Ce qu’elle sait :** Secrets\n- **Ce qui l’a changée :** Évolution\n\nPendant que tu écris un chapitre, appuie sur le nom de chaque personne qui s’y trouve, sous Personnages présents. La page de chaque personnage liste alors ses chapitres, et tu sais lesquels relire. Garde la page ouverte dans un deuxième onglet pendant que tu écris. Le public n’en voit rien tant que tu ne l’actives pas."
  },
  {
   "heading": "Guette quatre erreurs difficiles à voir",
   "body": "**Quelqu’un sait une chose que personne ne lui a dite.**\n\n> « Je suis désolée pour ton père », dit Priya.\n\nSi Priya n’était pas là et que personne ne l’a appelée, on se demande qui le lui a dit. Qu’elle l’apprenne devant nous.\n\n> Priya regarda le crochet près de la porte. « Où est le manteau de ton père ? »\n\n**Une blessure guérit en une nuit.** Au chapitre 5, il entend son poignet craquer. Au chapitre 6, il se hisse par-dessus un mur. Garde le mur, et que le poignet lui coûte quelque chose.\n\n> Il passa le mur d’une seule main. Il lui fallut trois essais, et le troisième fit un bruit qu’un chien entendit.\n\n**Les âges ne tombent plus juste.** Une fille a neuf ans au chapitre 1. Deux étés plus tard, elle a toujours neuf ans. Note l’année de naissance au lieu de l’âge, et donne une saison à chaque chapitre. Tu pourras toujours refaire le calcul.\n\n**Le personnage se ressemble trop.**\n\n> Ines, qui détestait la mer, regarda la mer avec haine.\n\nIci, on nous lit la fiche à voix haute. Mentionne un trait une seule fois, puis laisse-le avoir des conséquences.\n\n> Ines prit le chemin le plus long pour aller au lycée. Douze minutes de plus, et pas un bateau."
  },
  {
   "heading": "Répare une histoire déjà commencée",
   "body": "Lire de la première à la dernière page cache les erreurs, parce que l’histoire t’emporte. Lis plutôt personnage par personnage.\n\n1. Choisis le personnage le plus présent.\n2. Cherche son nom et lis seulement ses passages, dans l’ordre.\n3. Remplis les six lignes au fur et à mesure, avec les numéros de chapitre.\n4. Quand deux lignes se contredisent, note **erreur** ou **changement**.\n5. Corrige l’erreur dans le chapitre le plus tardif, sauf si cette version est meilleure. Change alors l’autre.\n6. Pour chaque changement, trouve le moment qui l’a provoqué. S’il n’y en a pas, tu viens de trouver une scène à écrire.\n\nLe dernier point mérite à lui seul une soirée. On vient vérifier la couleur des yeux et on repart avec un chapitre manquant."
  },
  {
   "heading": "Vérifie ton propre personnage",
   "body": "Chaque « non » t’indique quoi travailler.\n\n- Les yeux, les cheveux, les cicatrices et le nom concordent-ils dans chaque chapitre ?\n- Les âges tombent-ils juste si tu comptes les saisons ?\n- Pour tout ce que cette personne sait, peux-tu montrer où elle l’a appris ?\n- Une blessure ou une mauvaise journée compte-t-elle encore au chapitre suivant ?\n- En cachant le nom, sait-on qui parle ?\n- Pour chaque changement, en a-t-on vu la cause ?\n\nDemande ensuite à quelqu’un. Publie les deux premiers chapitres et pose une question sous le deuxième : « Que savez-vous d’elle pour l’instant ? » Si les réponses concordent avec ta page, le personnage tient. Si deux personnes ne sont pas d’accord, tu as trouvé la ligne à corriger."
  },
  {
   "heading": "Compare ta scène du ferry avec celle-ci",
   "body": "Fais d’abord l’exercice plus bas, puis reviens. Voici une réponse possible.\n\n> Les places près de la fenêtre étaient libres. Ines s’assit côté couloir.\n>\n> « Ça dure quarante minutes », dit Teo.\n>\n> « Je sais compter. »\n>\n> Il posa son sac sur le siège côté fenêtre pour que personne ne s’y mette. Passé le mur du port, le sol pencha, et Ines attrapa sa manche, comme il attrapait la sienne autrefois dans le bus scolaire.\n>\n> « Quarante minutes », dit-elle.\n>\n> « Trente-six. »\n\nUn seul bain ne l’a pas guérie, alors elle s’assoit loin de l’eau. Elle est toujours aussi sèche avec lui. Ce qui a changé, c’est qui tient la manche de qui. Avant, elle veillait sur lui parce qu’elle est l’aînée. Depuis le port, ça va dans les deux sens. La scène ne le dit jamais."
  }
 ],
 "example": {
  "title": "Les Aventures de Sherlock Holmes",
  "author": "Arthur Conan Doyle",
  "text": "« Vous voyez, mais vous n’observez pas. La différence est claire. » Holmes dit cela à Watson dans la première histoire du livre. Il est vif, un peu impoli et très sûr de lui, et il parle ainsi d’une histoire à l’autre. Cache son nom et tu sais encore qui parle. Voilà pourquoi on peut pardonner une balle qui se déplace.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "Le ferry",
  "text": "C’est le chapitre 11. Ines et Teo doivent prendre un ferry. La traversée dure quarante minutes et il n’y a pas d’autre chemin. Sers-toi des six lignes sur Ines de l’étape 4. Écris dix lignes au plus. Garde un fait, une habitude et sa voix. Montre que le chapitre 10 a changé quelque chose, mais personne n’a le droit de dire quoi. Quand tu as fini, compare avec la version de l’étape 9.",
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
  "title": "Garder un personnage cohérent : trouver et corriger les erreurs",
  "description": "La blessure du docteur Watson passe de l’épaule à la jambe. Comment un personnage dérive, comment le voir et quand un changement fait la meilleure scène.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo evitar que un personaje se contradiga
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'es', $json${
 "title": "Cómo evitar que un personaje se contradiga",
 "summary": "Detecta los detalles que cambian solos, ten una página por personaje y distingue un error de un cambio.",
 "subtitle": "La herida del doctor Watson pasa del hombro a la pierna. Cómo cambia un personaje sin que lo notes, cómo descubrirlo y cuándo un cambio es la mejor escena del libro.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Quien lee cree en un personaje porque sigue siendo el mismo cuando quien escribe mira hacia otro lado. Los ojos conservan su color. La hermana pequeña sigue siendo pequeña. Alguien que odia el mar no entra paseando en él solo porque la trama lo necesita mojado.\n\nLos personajes cambian sin que te des cuenta porque una historia tarda semanas en escribirse y una tarde en leerse. Tú olvidaste el capítulo dos hace un mes. Quien te lee lo terminó hace una hora.\n\nEsta guía muestra un error famoso y después cuatro errores en una escena corta. Uno de los cuatro resulta ser lo mejor de la historia.",
 "steps": [
  {
   "heading": "Mira cómo ocurre: la bala del doctor Watson",
   "body": "El doctor Watson cuenta las historias de Sherlock Holmes. Fue médico militar y le dispararon en Afganistán. Esto es lo que dice de ello su autor, Arthur Conan Doyle, en el orden en que salieron las historias.\n\n- **“Allí me hirió en el hombro una bala de jezail, que destrozó el hueso y rozó la arteria subclavia”.** ([*Estudio en escarlata*](/s/a-study-in-scarlet-183b4p), 1887). Una bala, un lugar y una palabra de médico para la arteria. Es tan exacto que lo creemos.\n- **“... pero seguí sentado, cuidando mi pierna herida. Una bala de jezail la había atravesado tiempo atrás ...”** (*El signo de los cuatro*, 1890). El mismo tipo de bala, ahora en una pierna. Quien recuerda el hombro deja de leer la historia y empieza a vigilar al autor.\n- **“... me dolía sin descanso con cada cambio de tiempo”.** (La misma frase). Esta es la parte buena. La herida hace algo. Un detalle que tiene efectos se recuerda, así que tú también tienes que recordarlo.\n- **“¿O prefieres que mande a James a la cama?”** (*El hombre del labio retorcido*, 1891). La mujer de Watson habla de Watson. Se llama John.\n\nA Doyle se lo perdonaron, porque lo importante nunca se movió: cómo se comporta su gente. Un personaje, entonces, está hecho de dos clases de cosas.\n\n- **Datos:** ojos, edad, nombre, familia, cicatrices. Al leer se comprueban. Tienen que coincidir.\n- **Conducta:** lo que esta persona hace siempre, no hace nunca y no puede decir. Al leer se siente. Solo puede cambiar cuando algo la cambia."
  },
  {
   "heading": "Encuentra los errores",
   "body": "Ines tiene 16 años. Su hermano Teo tiene 13. Estos dos fragmentos son de la misma historia, con ocho capítulos de distancia. Lee los dos y cuenta lo que ha cambiado.\n\n**Capítulo 2**\n\n> Ines estaba sentada en el muro del puerto, de espaldas al agua. Siempre se sentaba así.\n>\n> Tenía los ojos grises de la abuela y tres años más que Teo, y esos tres años los mencionaba mucho.\n>\n> —Venga —dijo Teo—. Salta.\n>\n> —Cállate.\n\n**Capítulo 10, primer borrador**\n\n> Ines se tiró de cabeza desde el muro del puerto. La sal le picaba en los ojos marrones. Cuando salió, su hermano mayor, Teo, la esperaba con una toalla.\n>\n> —Gracias, Teo —dijo Ines—. Te estoy sumamente agradecida.\n\nHay cuatro, y son de cuatro clases distintas.\n\n- **Los ojos grises ahora son marrones.** Un dato. Corrígelo. A nadie le cambian los ojos.\n- **Teo era menor y ahora es su hermano mayor.** Un lazo familiar. Corrígelo. Además, estropea todas las bromas sobre los tres años.\n- **“Cállate” ahora es “Te estoy sumamente agradecida”.** Una voz. Corrígela, a menos que lo diga con ironía. En ese caso, haz que se note.\n- **Nunca miraba al agua y ahora se tira de cabeza.** Un miedo. Alto. Puede que esto no sea un error."
  },
  {
   "heading": "Pregúntate si es un error o un cambio",
   "body": "A nadie le molesta que la gente cambie. De eso tratan casi todas las historias. Molesta que ocurra cuando nadie estaba mirando. Así que haz una sola pregunta: **¿se vio qué lo causó?**\n\nSi entre el capítulo 2 y el 10 no pasó nada, el salto es un error. Si pasó algo, quizá sea la escena hacia la que caminaba toda la historia. Entonces el primer borrador la desperdició, porque Ines se tira como si fuera fácil.\n\nAquí está otra vez el capítulo 10. Los datos coinciden con el capítulo 2. El miedo sigue ahí, así que entrar en el agua le cuesta algo.\n\n> De pie en el muro del puerto, Ines se dio la vuelta y miró al agua. Le castañeteaban los dientes.\n>\n> —No tienes que hacerlo —dijo Teo.\n>\n> —Cállate.\n>\n> Saltó con los pies por delante, tapándose la nariz como una niña pequeña. Salió con los ojos rojos y diciendo palabrotas. Teo ya estaba allí con la toalla. Tenía trece años y parecía de cuarenta.\n\nEsa es mi versión, y la tuya podría ir por otro lado. Tal vez ella se quede en el borde y vuelva a bajar. Mira lo que hace aquí cada línea.\n\n- **“Se dio la vuelta y miró al agua”.** Responde a “de espaldas al agua”, del capítulo 2. Quien lo recuerda se lleva un pequeño sobresalto.\n- **“Cállate”.** La misma palabra. En el capítulo 2 quería decir “nunca”. Aquí quiere decir “voy a hacerlo”. Su voz siguió igual, y por eso oímos que ella ha cambiado.\n- **“Tapándose la nariz”.** Todavía tiene miedo. Un miedo que desaparece sin más nunca fue miedo.\n- **“Tenía trece años y parecía de cuarenta”.** La edad es correcta y además sirve para algo. Ha pasado miedo por ella."
  },
  {
   "heading": "Ten una página para cada personaje",
   "body": "Quienes revisan libros por oficio no se fían de su memoria. Una correctora de Random House toma notas mientras lee, con fechas, edades y el aspecto de cada persona. Tú puedes hacer lo mismo con seis líneas. Si te bastan tres, o un dibujo con flechas, usa eso.\n\nApunta cada cosa **después** de que aparezca en la historia, con el número del capítulo. La lista contiene solo lo que ya se sabe al leer, porque solo en eso te pueden descubrir un error. Esta es la página de Ines.\n\n- **Lo que se ve:** ojos grises, como la abuela (cap. 2)\n- **Su gente:** Teo, hermano, tres años menor. La abuela (cap. 2)\n- **Siempre y nunca:** se sienta de espaldas al mar (cap. 2)\n- **Cómo habla:** con frases cortas. “Cállate” puede significar cualquier cosa (cap. 2, 10)\n- **Qué sabe y desde cuándo:** nada secreto todavía\n- **Qué la cambió:** entró en el agua mientras Teo miraba (cap. 10)\n\nLas dos últimas líneas son las que casi todo el mundo se salta. También son las que descubren los errores más difíciles de ver."
  },
  {
   "heading": "Pon la página donde está la historia",
   "body": "Un cuaderno sirve. Lo que importa es que la página exista antes que el capítulo diez.\n\nCada historia en {{productName}} tiene además un plan privado, el Story Atlas, así que la página puede estar junto a la historia. Abre Escribir, pulsa el título de la historia y luego **Abrir el plan**. Abre Personajes y pulsa **Personaje nuevo**. Las seis líneas tienen allí su sitio.\n\n- **Lo que se ve:** Aspecto, Señas particulares\n- **Su gente:** Relaciones. Añade una y aparece en las páginas de los dos personajes\n- **Siempre y nunca:** Valores y principios, Miedo o herida\n- **Cómo habla:** Voz y gestos\n- **Qué sabe:** Secretos\n- **Qué la cambió:** Evolución\n\nMientras escribes un capítulo, pulsa el nombre de todos los que salen en él, en Personajes presentes. La página de cada personaje muestra entonces sus capítulos, y sabes cuáles releer. Ten la página abierta en otra pestaña mientras escribes. El público no ve nada de esto a menos que lo actives."
  },
  {
   "heading": "Vigila cuatro errores difíciles de ver",
   "body": "**Alguien sabe algo que nadie le contó.**\n\n> —Siento lo de tu padre —dijo Priya.\n\nSi Priya no estaba allí y nadie la llamó, al leer nos preguntamos quién se lo dijo. Deja que se entere delante de nosotros.\n\n> Priya miró el gancho junto a la puerta y preguntó: “¿Dónde está el abrigo de tu padre?”.\n\n**Una lesión se cura de un día para otro.** En el capítulo 5 oye crujir su muñeca. En el capítulo 6 trepa por un muro. Conserva el muro y haz que la muñeca le cueste algo.\n\n> Pasó el muro con una sola mano. Necesitó tres intentos, y el tercero hizo un ruido que oyó un perro.\n\n**Las edades dejan de cuadrar.** Una niña tiene nueve años en el capítulo 1. Dos veranos después sigue teniendo nueve. Apunta el año de nacimiento en vez de la edad y ponle una estación a cada capítulo. Así siempre podrás calcularlo.\n\n**El personaje se parece demasiado a sí mismo.**\n\n> Ines, que odiaba el mar, miró el mar con odio.\n\nAquí nos están leyendo la ficha en voz alta. Di un rasgo una vez y luego deja que cause cosas.\n\n> Ines fue al instituto por el camino largo. Eran doce minutos más y no había ni un barco."
  },
  {
   "heading": "Arregla una historia que ya empezaste",
   "body": "Leer de la primera página a la última esconde los errores, porque la historia te arrastra. Lee personaje por personaje.\n\n1. Elige el personaje que más aparece.\n2. Busca su nombre y lee solo las partes en las que sale, en orden.\n3. Rellena las seis líneas sobre la marcha, con los números de capítulo.\n4. Cuando dos líneas no coincidan, márcalo como **error** o **cambio**.\n5. Corrige el error en el capítulo posterior, a menos que esa versión sea mejor. Entonces cambia la anterior.\n6. Para cada cambio, busca el momento que lo causó. Si no lo hay, acabas de encontrar una escena por escribir.\n\nEl último punto es la razón por la que vale la pena dedicarle una tarde. Viniste a revisar colores de ojos y te vas con un capítulo que faltaba."
  },
  {
   "heading": "Revisa tu propio personaje",
   "body": "Cada “no” te muestra en qué trabajar.\n\n- ¿Coinciden los ojos, el pelo, las cicatrices y el nombre en todos los capítulos?\n- ¿Cuadran las edades si cuentas las estaciones?\n- De todo lo que sabe esta persona, ¿puedes señalar dónde lo supo?\n- ¿Una lesión o un mal día siguen importando en el capítulo siguiente?\n- Si tapas el nombre, ¿se sabe quién habla?\n- En cada cambio, ¿se vio la causa?\n\nDespués pregúntale a alguien que lea. Publica los dos primeros capítulos y deja una pregunta debajo del segundo: “¿Qué saben de ella hasta ahora?”. Si las respuestas coinciden con tu página, el personaje se sostiene. Si dos personas no están de acuerdo, has encontrado la línea que hay que corregir."
  },
  {
   "heading": "Compara tu escena del ferry con esta",
   "body": "Haz primero el ejercicio de abajo y luego vuelve. Esta es una respuesta posible.\n\n> Los asientos junto a la ventana estaban libres. Ines se sentó en uno del pasillo.\n>\n> —Son cuarenta minutos —dijo Teo.\n>\n> —Sé contar.\n>\n> Él puso la mochila en el asiento de la ventana para que nadie más se sentara allí. Pasado el muro del puerto, el suelo se inclinó, e Ines lo agarró de la manga, como él la agarraba antes a ella en el autobús escolar.\n>\n> —Cuarenta minutos —dijo ella.\n>\n> —Treinta y seis.\n\nUn baño no la ha curado, así que se sienta lejos del agua. Sigue siendo seca con él. Lo que cambió es quién agarra la manga de quién. Antes ella lo cuidaba porque es la mayor. Desde el puerto, el cuidado va en las dos direcciones. La escena nunca lo dice."
  }
 ],
 "example": {
  "title": "Las aventuras de Sherlock Holmes",
  "author": "Arthur Conan Doyle",
  "text": "“Usted ve, pero no observa. La diferencia es clara”. Holmes se lo dice a Watson en la primera historia del libro. Es agudo, un poco grosero y está muy seguro de sí mismo, y habla así en una historia tras otra. Tapa su nombre y aun así sabes quién habla. Por eso se puede perdonar una bala que cambia de sitio.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "El ferry",
  "text": "Es el capítulo 11. Ines y Teo tienen que tomar un ferry. Tarda cuarenta minutos y no hay otra forma de cruzar. Usa las seis líneas sobre Ines del paso 4. Escribe diez líneas como máximo. Conserva un dato, una costumbre y su voz. Muestra que el capítulo 10 cambió algo, pero nadie puede decir qué. Cuando termines, compáralo con la versión del paso 9.",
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
  "title": "Cómo evitar que un personaje se contradiga: encuentra los fallos",
  "description": "La herida del doctor Watson pasa del hombro a la pierna. Cómo cambia un personaje sin que lo notes, cómo descubrirlo y cuándo un cambio mejora el libro.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come rendere coerente un personaggio
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'it', $json${
 "title": "Come rendere coerente un personaggio",
 "summary": "Scopri i dettagli che cambiano per sbaglio, tieni una pagina per ogni personaggio e distingui l’errore dal cambiamento.",
 "subtitle": "La ferita del dottor Watson passa dalla spalla alla gamba. Come un personaggio cambia per sbaglio, come accorgersene e quando un cambiamento è la scena migliore.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Chi legge crede a un personaggio perché resta lo stesso anche quando chi scrive guarda altrove. Gli occhi conservano il loro colore. La sorellina resta piccola. Chi odia il mare non ci entra passeggiando solo perché la trama lo vuole bagnato.\n\nI personaggi cambiano senza che tu te ne accorga, perché una storia richiede settimane per essere scritta e un pomeriggio per essere letta. Tu hai dimenticato il capitolo due un mese fa. Chi ti legge l’ha finito un’ora fa.\n\nQuesta guida mostra un errore famoso, poi quattro errori in una sola scena breve. Uno dei quattro si rivela la cosa più bella della storia.",
 "steps": [
  {
   "heading": "Guarda come succede: il proiettile del dottor Watson",
   "body": "Il dottor Watson racconta le storie di Sherlock Holmes. È un ex medico militare e in Afghanistan gli hanno sparato. Ecco che cosa ne dice il suo autore, Arthur Conan Doyle, nell’ordine in cui uscirono le storie.\n\n- **“Là fui colpito alla spalla da un proiettile di jezail, che frantumò l’osso e sfiorò l’arteria succlavia.”** ([*Uno studio in rosso*](/s/a-study-in-scarlet-183b4p), 1887.) Un proiettile, un punto e una parola da medico per l’arteria. È così preciso che ci crediamo.\n- **“... ma rimasi seduto a curarmi la gamba ferita. Un proiettile di jezail l’aveva attraversata qualche tempo prima ...”** (*Il segno dei quattro*, 1890.) Lo stesso tipo di proiettile, ora in una gamba. Chi ricorda la spalla smette di leggere la storia e comincia a controllare l’autore.\n- **“... mi doleva sorda a ogni cambio di tempo.”** (La stessa frase.) Questa è la parte riuscita. La ferita fa qualcosa. Un dettaglio che ha un effetto resta in mente, quindi devi ricordarlo anche tu.\n- **“O preferisci che mandi James a letto?”** (*L’uomo dal labbro storto*, 1891.) La moglie di Watson parla di Watson. Lui si chiama John.\n\nA Doyle l’hanno perdonato, perché la cosa che conta non è mai cambiata: come si comportano i suoi personaggi. Un personaggio quindi è fatto di due tipi di cose.\n\n- **Fatti:** occhi, età, nome, famiglia, cicatrici. Chi legge li controlla. Devono combaciare.\n- **Comportamento:** ciò che questa persona fa sempre, non fa mai e non riesce a dire. Chi legge lo sente. Può cambiare solo quando qualcosa lo cambia."
  },
  {
   "heading": "Trova gli errori",
   "body": "Ines ha 16 anni. Suo fratello Teo ne ha 13. Questi due brani vengono dalla stessa storia, a otto capitoli di distanza. Leggili entrambi e conta che cosa è cambiato.\n\n**Capitolo 2**\n\n> Ines era seduta sul muro del porto, con la schiena rivolta all’acqua. Come sempre.\n>\n> Aveva gli occhi grigi della nonna e tre anni più di Teo, e di quei tre anni parlava spesso.\n>\n> “Dai”, disse Teo. “Buttati.”\n>\n> “Stai zitto.”\n\n**Capitolo 10, prima stesura**\n\n> Ines si tuffò dal muro del porto. Il sale le bruciava negli occhi castani. Quando uscì, suo fratello maggiore Teo le porgeva un asciugamano.\n>\n> “Grazie, Teo”, disse Ines. “Ti sono estremamente grata.”\n\nSono quattro, e sono di quattro tipi diversi.\n\n- **Gli occhi grigi ora sono castani.** Un fatto. Correggi. Gli occhi non cambiano a nessuno.\n- **Teo era più piccolo e ora è il fratello maggiore.** Un legame di famiglia. Correggi. Rovina anche ogni battuta sui tre anni.\n- **“Stai zitto” è diventato “Ti sono estremamente grata”.** Una voce. Correggi, a meno che lei non sia ironica. In quel caso fai in modo che si senta.\n- **Non guardava mai l’acqua e ora si tuffa.** Una paura. Fermati. Questo forse non è un errore."
  },
  {
   "heading": "Chiediti se è un errore o un cambiamento",
   "body": "A nessuno dà fastidio che le persone cambino. Quasi tutte le storie servono a questo. Dà fastidio quando succede mentre nessuno guardava. Fatti quindi una sola domanda: **chi legge ha visto che cosa l’ha provocato?**\n\nSe tra il capitolo 2 e il capitolo 10 non è successo niente, il tuffo è un errore. Se è successo qualcosa, forse è la scena verso cui camminava tutta la storia. Allora la prima stesura l’ha sprecata, perché Ines si butta come se fosse facile.\n\nEcco di nuovo il capitolo 10. I fatti combaciano con il capitolo 2. La paura c’è ancora, quindi entrare in acqua le costa qualcosa.\n\n> In piedi sul muro del porto, Ines si girò verso l’acqua. Batteva i denti.\n>\n> “Non sei obbligata”, disse Teo.\n>\n> “Stai zitto.”\n>\n> Si buttò a piedi uniti, tappandosi il naso come una bambina piccola. Tornò su con gli occhi rossi, imprecando. Teo era già lì con l’asciugamano. Aveva tredici anni e ne dimostrava quaranta.\n\nQuesta è la mia versione, e la tua potrebbe prendere un’altra strada. Lei potrebbe fermarsi sul bordo e scendere di nuovo. Guarda che cosa fa qui ogni riga.\n\n- **“Si girò verso l’acqua.”** Risponde a “con la schiena rivolta all’acqua” del capitolo 2. Chi se ne ricorda ha un piccolo sussulto.\n- **“Stai zitto.”** Le stesse due parole. Nel capitolo 2 volevano dire “mai”. Qui vogliono dire “lo faccio”. La sua voce è rimasta uguale, e così sentiamo che lei è cambiata.\n- **“Tappandosi il naso.”** Ha ancora paura. Una paura che svanisce non è mai stata una paura.\n- **“Aveva tredici anni e ne dimostrava quaranta.”** L’età è giusta e serve a qualcosa. Ha avuto paura per lei."
  },
  {
   "heading": "Tieni una pagina per ogni personaggio",
   "body": "Chi controlla libri per mestiere non si fida della memoria. Una redattrice di Random House prende appunti mentre legge, con date, età e aspetto delle persone. Puoi fare lo stesso con sei righe. Se te ne bastano tre, o un disegno con le frecce, usa quello.\n\nScrivi ogni cosa **dopo** che è comparsa nella storia, con il numero del capitolo. L’elenco contiene solo ciò che chi legge sa già, perché solo lì può coglierti in errore. Ecco la pagina di Ines.\n\n- **Che cosa si vede:** occhi grigi, come la nonna (cap. 2)\n- **Le sue persone:** Teo, fratello, tre anni in meno. La nonna (cap. 2)\n- **Sempre e mai:** si siede con la schiena al mare (cap. 2)\n- **Come parla:** con frasi brevi. “Stai zitto” può voler dire qualsiasi cosa (cap. 2, 10)\n- **Che cosa sa, e da quando:** ancora niente di segreto\n- **Che cosa l’ha cambiata:** è entrata in acqua mentre Teo guardava (cap. 10)\n\nLe ultime due righe sono quelle che si saltano più spesso. Sono anche quelle che scoprono gli errori più difficili da vedere."
  },
  {
   "heading": "Metti la pagina dove sta la storia",
   "body": "Un quaderno va bene. Conta che la pagina esista prima del capitolo dieci.\n\nOgni storia su {{productName}} ha anche un piano privato, lo Story Atlas, così la pagina può stare accanto alla storia. Apri Scrivi, premi il titolo della storia, poi premi **Apri il piano**. Apri Personaggi e premi **Nuovo personaggio**. Le sei righe hanno un posto lì.\n\n- **Che cosa si vede:** Aspetto, Segni particolari\n- **Le sue persone:** Relazioni. Aggiungine una e compare sulle pagine di entrambi\n- **Sempre e mai:** Valori e regole, Paura o ferita\n- **Come parla:** Voce e modi di fare\n- **Che cosa sa:** Segreti\n- **Che cosa l’ha cambiata:** Evoluzione\n\nMentre scrivi un capitolo, premi il nome di chi vi compare, sotto Personaggi presenti. La pagina di ogni personaggio elenca allora i suoi capitoli, così sai quali rileggere. Tieni la pagina aperta in un’altra scheda mentre scrivi. Chi legge non vede niente di tutto questo, finché non lo attivi tu."
  },
  {
   "heading": "Attenzione a quattro errori difficili da vedere",
   "body": "**Qualcuno sa una cosa che nessuno gli ha detto.**\n\n> “Mi dispiace per tuo padre”, disse Priya.\n\nSe Priya non c’era e nessuno l’ha chiamata, chi legge si chiede chi gliel’abbia detto. Lascia che lo scopra davanti a noi.\n\n> Priya guardò il gancio accanto alla porta. “Dov’è il cappotto di tuo padre?”\n\n**Una ferita guarisce in una notte.** Nel capitolo 5 sente il polso fare crac. Nel capitolo 6 si arrampica su un muro. Tieni il muro e fai in modo che il polso gli costi qualcosa.\n\n> Scavalcò il muro con una mano sola. Gli servirono tre tentativi, e il terzo fece un rumore che un cane sentì.\n\n**Le età non tornano più.** Una bambina ha nove anni nel capitolo 1. Due estati dopo ne ha ancora nove. Scrivi l’anno di nascita al posto dell’età, e dai a ogni capitolo una stagione. Così potrai sempre fare il conto.\n\n**Il personaggio somiglia troppo a se stesso.**\n\n> Ines, che odiava il mare, guardò il mare con odio.\n\nQui qualcuno ci sta leggendo la scheda ad alta voce. Di’ un tratto una volta, poi lascia che provochi qualcosa.\n\n> Ines andò a scuola per la strada lunga. Erano dodici minuti in più e non c’era neanche una barca."
  },
  {
   "heading": "Sistema una storia già cominciata",
   "body": "Leggere dalla prima pagina all’ultima nasconde gli errori, perché la storia ti trascina. Leggi invece un personaggio alla volta.\n\n1. Scegli il personaggio che compare di più.\n2. Cerca il suo nome e leggi solo le parti in cui c’è, in ordine.\n3. Riempi le sei righe man mano, con i numeri dei capitoli.\n4. Quando due righe non vanno d’accordo, segna **errore** o **cambiamento**.\n5. Correggi l’errore nel capitolo che viene dopo, a meno che quella versione non sia migliore. Allora cambia quella prima.\n6. Per ogni cambiamento, trova il momento che l’ha provocato. Se non c’è, hai appena trovato una scena da scrivere.\n\nL’ultimo punto è il motivo per cui vale la pena dedicarci una sera. Eri lì per controllare il colore degli occhi e te ne vai con un capitolo che mancava."
  },
  {
   "heading": "Controlla il tuo personaggio",
   "body": "Ogni “no” ti mostra su che cosa lavorare.\n\n- Occhi, capelli, cicatrici e nome combaciano in ogni capitolo?\n- Le età tornano, se conti le stagioni?\n- Per tutto ciò che questa persona sa, puoi indicare dove l’ha saputo?\n- Una ferita o una brutta giornata contano ancora nel capitolo dopo?\n- Se copri il nome, si capisce chi parla?\n- Per ogni cambiamento, si è vista la causa?\n\nPoi chiedi a chi legge. Pubblica i primi due capitoli e metti una domanda sotto il secondo: “Che cosa sapete di lei finora?” Se le risposte combaciano con la tua pagina, il personaggio regge. Se due persone non sono d’accordo, hai trovato la riga da correggere."
  },
  {
   "heading": "Confronta la tua scena del traghetto con questa",
   "body": "Fai prima l’esercizio qui sotto, poi torna. Questa è una risposta possibile.\n\n> I posti vicino al finestrino erano liberi. Ines ne prese uno sul corridoio.\n>\n> “Sono quaranta minuti”, disse Teo.\n>\n> “So contare.”\n>\n> Lui mise lo zaino sul posto vicino al finestrino, così nessun altro ci si sarebbe seduto. Passato il muro del porto il pavimento si inclinò, e Ines gli afferrò la manica, come lui un tempo afferrava la sua sullo scuolabus.\n>\n> “Quaranta minuti”, disse lei.\n>\n> “Trentasei.”\n\nUna nuotata non l’ha guarita, quindi si siede lontano dall’acqua. Con lui è brusca come prima. È cambiato chi tiene la manica di chi. Un tempo era lei a badare a lui, perché è la più grande. Dopo il porto vale in entrambe le direzioni. La scena non lo dice mai."
  }
 ],
 "example": {
  "title": "Le avventure di Sherlock Holmes",
  "author": "Arthur Conan Doyle",
  "text": "“Lei vede, ma non osserva. La differenza è chiara.” Holmes lo dice a Watson nella prima storia del libro. È acuto, un po’ scortese e molto sicuro di sé, e parla così in una storia dopo l’altra. Copri il suo nome e sai comunque chi sta parlando. Per questo si può perdonare un proiettile che si sposta.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "Il traghetto",
  "text": "È il capitolo 11. Ines e Teo devono prendere un traghetto. Ci mette quaranta minuti e non c’è altro modo di attraversare. Usa le sei righe su Ines del passo 4. Scrivi al massimo dieci righe. Tieni un fatto, un’abitudine e la sua voce. Mostra che il capitolo 10 ha cambiato qualcosa, ma nessuno può dire che cosa. Quando hai finito, confronta la scena con la versione del passo 9.",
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
  "title": "Come rendere coerente un personaggio: trova e correggi gli errori",
  "description": "La ferita del dottor Watson passa dalla spalla alla gamba. Come un personaggio cambia per sbaglio, come accorgersene e quando cambiare fa bene al libro.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como manter um personagem coerente
select pg_temp.publish_guide_translation('keeping-a-character-consistent', 'pt', $json${
 "title": "Como manter um personagem coerente",
 "summary": "Perceba os detalhes que mudam sozinhos, tenha uma página por personagem e separe o erro da mudança real.",
 "subtitle": "A ferida do doutor Watson passa do ombro para a perna. Como um personagem muda sem querer, como perceber e quando uma mudança é a melhor cena do livro.",
 "area": "characters",
 "level": "going_further",
 "order": 4,
 "minutes": 9,
 "intro": "Quem lê acredita num personagem porque ele continua o mesmo quando quem escreve olha para o outro lado. Os olhos mantêm a cor. A irmã pequena continua pequena. Alguém que odeia o mar não entra nele passeando só porque a trama precisa de cabelo molhado.\n\nOs personagens mudam sem você perceber porque uma história leva semanas para ser escrita e uma tarde para ser lida. Você esqueceu o capítulo dois há um mês. Quem lê terminou esse capítulo há uma hora.\n\nEste guia mostra um erro famoso e depois quatro erros numa cena curta. Um dos quatro acaba sendo a melhor coisa da história.",
 "steps": [
  {
   "heading": "Veja como acontece: a bala do doutor Watson",
   "body": "O doutor Watson conta as histórias de Sherlock Holmes. Ele foi médico militar e levou um tiro no Afeganistão. Veja o que o autor, Arthur Conan Doyle, diz sobre isso, na ordem em que as histórias saíram.\n\n- **“Ali fui atingido no ombro por uma bala de jezail, que estilhaçou o osso e roçou a artéria subclávia.”** ([*Um Estudo em Vermelho*](/s/a-study-in-scarlet-183b4p), 1887.) Uma bala, um lugar e uma palavra de médico para a artéria. É tão exato que acreditamos.\n- **“... mas fiquei sentado, cuidando da minha perna ferida. Uma bala de jezail a tinha atravessado algum tempo antes ...”** (*O Signo dos Quatro*, 1890.) O mesmo tipo de bala, agora numa perna. Quem se lembra do ombro para de ler a história e começa a conferir o autor.\n- **“... ela doía sem descanso a cada mudança do tempo.”** (A mesma frase.) Esta é a parte boa. A ferida faz alguma coisa. Um detalhe que tem efeito fica na memória, então você também precisa se lembrar dele.\n- **“Ou prefere que eu mande o James para a cama?”** (*O Homem do Lábio Torcido*, 1891.) A esposa de Watson está falando de Watson. O nome dele é John.\n\nDoyle foi perdoado, porque o que importa nunca saiu do lugar: como os personagens dele se comportam. Um personagem, então, é feito de dois tipos de coisa.\n\n- **Fatos:** olhos, idade, nome, família, cicatrizes. Quem lê confere. Eles precisam bater.\n- **Comportamento:** o que essa pessoa sempre faz, nunca faz e não consegue dizer. Quem lê sente. Só pode mudar quando alguma coisa o muda."
  },
  {
   "heading": "Encontre os erros",
   "body": "Ines tem 16 anos. O irmão dela, Teo, tem 13. Estes dois trechos são da mesma história, com oito capítulos de distância. Leia os dois e conte o que mudou.\n\n**Capítulo 2**\n\n> Ines estava sentada no muro do porto, de costas para a água. Era sempre assim.\n>\n> Tinha os olhos cinzentos da avó e três anos a mais que Teo, e falava muito desses três anos.\n>\n> — Vai — disse Teo. — Pula.\n>\n> — Cala a boca.\n\n**Capítulo 10, primeiro rascunho**\n\n> Ines mergulhou do muro do porto. O sal ardia nos olhos castanhos. Quando ela saiu, o irmão mais velho, Teo, segurava uma toalha.\n>\n> — Obrigada, Teo — disse Ines. — Fico extremamente grata.\n\nSão quatro, e de quatro tipos diferentes.\n\n- **Os olhos cinzentos agora são castanhos.** Um fato. Corrija. Os olhos de ninguém mudam.\n- **Teo era mais novo e agora é o irmão mais velho.** Um laço de família. Corrija. Isso também estraga todas as piadas sobre os três anos.\n- **“Cala a boca” virou “Fico extremamente grata”.** Uma voz. Corrija, a não ser que seja ironia. Nesse caso, faça a ironia ser ouvida.\n- **Ela nunca olhava para a água e agora mergulha.** Um medo. Pare. Este talvez não seja um erro."
  },
  {
   "heading": "Pergunte se é um erro ou uma mudança",
   "body": "Ninguém se incomoda quando as pessoas mudam. É para isso que serve a maioria das histórias. O que incomoda é acontecer quando ninguém estava olhando. Então faça uma só pergunta: **deu para ver o que causou a mudança?**\n\nSe nada aconteceu entre o capítulo 2 e o capítulo 10, o mergulho é um erro. Se alguma coisa aconteceu, talvez seja a cena para a qual a história inteira caminhava. Nesse caso o primeiro rascunho a desperdiçou, porque Ines entra na água como se fosse fácil.\n\nAqui está o capítulo 10 de novo. Os fatos batem com o capítulo 2. O medo continua ali, então entrar na água custa alguma coisa.\n\n> De pé no muro do porto, Ines se virou de frente para a água. Batia os dentes.\n>\n> — Você não é obrigada — disse Teo.\n>\n> — Cala a boca.\n>\n> Ela pulou com os pés primeiro, tapando o nariz como uma criança pequena. Voltou à tona com os olhos vermelhos, xingando. Teo já estava ali com a toalha. Tinha treze anos e parecia ter quarenta.\n\nEsta é a minha versão, e a sua pode ir por outro caminho. Ela pode parar na beira e descer de volta. Veja o que cada linha faz aqui.\n\n- **“Se virou de frente para a água.”** Responde a “de costas para a água”, do capítulo 2. Quem se lembra leva um pequeno susto.\n- **“Cala a boca.”** As mesmas palavras. No capítulo 2 queriam dizer “nunca”. Aqui querem dizer “eu vou”. A voz dela ficou igual, e por isso ouvimos que ela mudou.\n- **“Tapando o nariz.”** Ela ainda tem medo. Um medo que some de repente nunca foi medo.\n- **“Tinha treze anos e parecia ter quarenta.”** A idade está certa e tem uma função. Ele sentiu medo por ela."
  },
  {
   "heading": "Tenha uma página para cada personagem",
   "body": "Quem confere livros por profissão não confia na memória. Uma revisora da Random House faz anotações durante toda a leitura, com datas, idades e a aparência das pessoas. Você pode fazer o mesmo com seis linhas. Se três bastarem, ou um desenho com setas, use isso.\n\nAnote cada coisa **depois** que ela aparecer na história, com o número do capítulo. A lista guarda só o que quem lê já sabe, porque só nisso podem pegar um erro seu. Esta é a página de Ines.\n\n- **O que se vê:** olhos cinzentos, como os da avó (cap. 2)\n- **As pessoas dela:** Teo, irmão, três anos mais novo. A avó (cap. 2)\n- **Sempre e nunca:** senta de costas para o mar (cap. 2)\n- **Como fala:** com frases curtas. “Cala a boca” pode querer dizer qualquer coisa (cap. 2, 10)\n- **O que sabe, e desde quando:** nada secreto ainda\n- **O que a fez mudar:** entrou na água com Teo olhando (cap. 10)\n\nAs duas últimas linhas são as que mais ficam de fora. Também são as que pegam os erros mais difíceis de ver."
  },
  {
   "heading": "Ponha a página onde a história está",
   "body": "Um caderno serve. O que importa é a página existir antes do capítulo dez.\n\nCada história no {{productName}} também tem um plano privado, o Story Atlas, e assim a página pode ficar junto da história. Abra Escrever, toque no título da história e depois em **Abrir o plano**. Abra Personagens e toque em **Novo personagem**. As seis linhas têm lugar ali.\n\n- **O que se vê:** Aparência, Marcas características\n- **As pessoas dela:** Relações. Adicione uma vez e ela aparece nas páginas dos dois\n- **Sempre e nunca:** Valores e código, Medo ou ferida\n- **Como fala:** Voz e manias\n- **O que sabe:** Segredos\n- **O que a fez mudar:** Arco\n\nEnquanto escreve um capítulo, toque no nome de todos os que estão nele, em Personagens presentes. A página de cada personagem passa a listar os capítulos em que ele aparece, e você sabe quais reler. Deixe a página aberta em outra aba enquanto escreve. Quem lê não vê nada disso, a não ser que você ative."
  },
  {
   "heading": "Fique de olho em quatro erros difíceis de ver",
   "body": "**Alguém sabe uma coisa que ninguém contou.**\n\n> — Sinto muito pelo seu pai — disse Priya.\n\nSe Priya não estava lá e ninguém ligou para ela, quem lê se pergunta quem contou. Deixe que ela descubra na nossa frente.\n\n> Priya olhou para o gancho ao lado da porta e perguntou: “Onde está o casaco do seu pai?”\n\n**Um ferimento melhora de um dia para o outro.** No capítulo 5 ele ouve o pulso estalar. No capítulo 6 ele escala um muro. Mantenha o muro e faça o pulso cobrar um preço.\n\n> Ele passou o muro com uma só mão. Precisou de três tentativas, e a terceira fez um barulho que um cachorro ouviu.\n\n**As idades param de bater.** Uma menina tem nove anos no capítulo 1. Dois verões depois, continua com nove. Anote o ano de nascimento em vez da idade e dê uma estação do ano a cada capítulo. Assim você sempre consegue fazer a conta.\n\n**A pessoa é parecida demais consigo mesma.**\n\n> Ines, que odiava o mar, olhou para o mar com ódio.\n\nAqui alguém está lendo a ficha em voz alta. Diga um traço uma vez e depois deixe que ele cause coisas.\n\n> Ines foi para a escola pelo caminho mais longo. Eram doze minutos a mais e nenhum barco."
  },
  {
   "heading": "Conserte uma história que você já começou",
   "body": "Ler da primeira página à última esconde os erros, porque a história leva você junto. Leia um personagem de cada vez.\n\n1. Escolha o personagem que mais aparece.\n2. Procure o nome dele e leia só as partes em que ele está, em ordem.\n3. Preencha as seis linhas pelo caminho, com os números dos capítulos.\n4. Quando duas linhas não combinarem, marque **erro** ou **mudança**.\n5. Corrija o erro no capítulo que vem depois, a não ser que essa versão seja melhor. Aí mude a anterior.\n6. Para cada mudança, encontre o momento que a causou. Se não houver nenhum, você acabou de achar uma cena para escrever.\n\nO último ponto é o motivo para gastar uma noite nisso. Você veio conferir a cor dos olhos e sai com um capítulo que faltava."
  },
  {
   "heading": "Confira o seu personagem",
   "body": "Cada “não” mostra no que trabalhar.\n\n- Olhos, cabelo, cicatrizes e nome batem em todos os capítulos?\n- As idades dão certo se você contar as estações?\n- Para tudo o que essa pessoa sabe, você consegue mostrar onde ela descobriu?\n- Um ferimento ou um dia ruim ainda pesa no capítulo seguinte?\n- Com o nome tapado, dá para saber quem está falando?\n- Em cada mudança, deu para ver a causa?\n\nDepois pergunte a quem lê. Publique os dois primeiros capítulos e faça uma pergunta embaixo do segundo: “O que vocês sabem sobre ela até agora?” Se as respostas baterem com a sua página, o personagem se sustenta. Se duas pessoas discordarem, você achou a linha a corrigir."
  },
  {
   "heading": "Compare a sua cena da balsa com esta",
   "body": "Faça primeiro o exercício abaixo e depois volte. Esta é uma resposta possível.\n\n> Os lugares da janela estavam vazios. Ines se sentou num do corredor.\n>\n> — São quarenta minutos — disse Teo.\n>\n> — Eu sei contar.\n>\n> Ele pôs a mochila no lugar da janela para ninguém mais se sentar ali. Depois do muro do porto o chão se inclinou, e Ines agarrou a manga dele, como ele agarrava a dela, antigamente, no ônibus da escola.\n>\n> — Quarenta minutos — disse ela.\n>\n> — Trinta e seis.\n\nUm banho de mar não a curou, então ela se senta longe da água. Continua seca com ele. O que mudou foi quem segura a manga de quem. Antes ela cuidava dele, porque é a mais velha. Desde o porto, o cuidado vai nos dois sentidos. A cena nunca diz isso."
  }
 ],
 "example": {
  "title": "As Aventuras de Sherlock Holmes",
  "author": "Arthur Conan Doyle",
  "text": "“Você vê, mas não observa. A diferença é clara.” Holmes diz isso a Watson na primeira história do livro. Ele é afiado, um pouco grosseiro e muito seguro de si, e fala assim numa história atrás da outra. Tape o nome e você ainda sabe quem está falando. É por isso que dá para perdoar uma bala que muda de lugar.",
  "link": "/s/the-adventures-of-sherlock-holmes-s5k11q"
 },
 "tryIt": {
  "title": "A balsa",
  "text": "É o capítulo 11. Ines e Teo precisam pegar uma balsa. A travessia leva quarenta minutos e não há outro caminho. Use as seis linhas sobre Ines do passo 4. Escreva no máximo dez linhas. Mantenha um fato, um hábito e a voz dela. Mostre que o capítulo 10 mudou alguma coisa, mas ninguém pode dizer o quê. Quando terminar, compare com a versão do passo 9.",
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
  "title": "Como manter um personagem coerente: ache os erros e corrija",
  "description": "A ferida do doutor Watson passa do ombro para a perna. Como um personagem muda sem querer, como perceber e quando uma mudança é a melhor cena do livro.",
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
   "body": "E bun și un caiet. Important e ca pagina să existe înainte de capitolul zece.\n\nFiecare poveste de pe {{productName}} are și un plan privat, numit Story Atlas, așa că pagina poate sta lângă poveste. Deschide Scrie, apasă titlul poveștii, apoi apasă **Deschide planul**. Deschide Personaje și apasă **Personaj nou**. Cele șase rânduri își au locul acolo.\n\n- **Ce se vede:** Înfățișare, Semne distinctive\n- **Cine îi e aproape:** Relații. O adaugi o dată și apare pe paginile amândurora\n- **Mereu și niciodată:** Valori și principii, Frică sau rană\n- **Cum vorbește:** Voce și ticuri\n- **Ce știe:** Secrete\n- **Ce a schimbat-o:** Arc\n\nCât scrii un capitol, apasă numele celor care apar în el, la Personaje prezente. Pagina fiecărui personaj îți arată apoi în ce capitole apare, ca să știi pe care să le recitești. Ține pagina deschisă în altă filă în timp ce scrii. Cititorii nu văd nimic din toate astea, decât dacă alegi tu să le arăți."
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

-- sv: Skriv dialog
select pg_temp.publish_guide_translation('writing-dialogue', 'sv', $json${
 "title": "Skriv dialog",
 "summary": "Se ett berömt samtal plockas isär replik för replik och laga sedan en platt scen i tre omgångar.",
 "subtitle": "Folk säger sällan vad de menar. Se hur Jane Austen använder det, laga en platt scen i tre omgångar och få ordning på skiljetecknen.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "Bra dialog får du om du sätter ihop två personer som vill olika saker och inte låter någon av dem säga det rakt ut. Varje replik är ett försök att få något. Den andra hjälper till, vägrar, slingrar sig eller byter ämne. Vid sista repliken har något mellan dem flyttat på sig.\n\nDärför går det inte att skriva av verkligt prat. Det är fullt av ”hej, hur är det”, eftersom ingen där behöver något ännu. I en berättelse behöver alltid någon något.\n\nDen här guiden visar hur det fungerar i en berömd scen och lagar sedan en svag scen på samma sätt. Austen hade sitt sätt. Låna det du gillar, så har du ditt eget efter några scener.",
 "steps": [
  {
   "heading": "Se hur det går till: en fru, en man och en rik granne",
   "body": "Det här är det första samtalet i [*Stolthet och fördom*](/s/pride-and-prejudice-6jefuv) av Jane Austen. En rik ung man som heter Bingley har hyrt det stora huset i närheten. Mrs Bennet har fem döttrar att gifta bort, så hon vill att hennes man ska gå dit och presentera sig. Det säger hon inte.\n\n- **”Min käre Mr Bennet”, sa hans fru till honom en dag, ”har du hört att Netherfield Park äntligen är uthyrt?”** Hon vet redan svaret. Frågan är ett bete: hon vill att han ska be om mer.\n- **Mr Bennet svarade att det hade han inte.** Han nappar inte. Austen ger honom inte ens citattecken, så svaret känns precis så platt som han vill.\n- **”Men det är det”, svarade hon, ”för Mrs Long var här nyss, och hon berättade allt om det.”** Andra försöket. ”Allt om det” är till för att han ska fråga vad ”det” är.\n- **Mr Bennet svarade inte.** Tystnad räknas som en replik. Den här är ett nej.\n- **”Vill du inte veta vem som har hyrt det?” utbrast hans fru otåligt.** Han har tvingat henne att fråga rakt ut. Hon har tappat lite mark.\n- **”*Du* vill berätta det för mig, och jag har inget emot att höra det.”** Han säger högt det hon har dolt, och han har roligt åt det. Det är skämtet, och det visar dig också äktenskapet.\n\nDet tar henne en hel sida att komma fram till det hon ville från början: ”därför måste du hälsa på honom så snart han kommer.” Han svarar: ”Det ser jag ingen anledning till.”"
  },
  {
   "heading": "Se vad scenen gjorde",
   "body": "Dialog har tre uppgifter i en berättelse, och den här scenen klarar alla på en gång.\n\n- **Den visar vad var och en vill.** Du vet det, fast ingen av dem förklarar det.\n- **Den visar vad de är för varandra.** Ingen beskriver äktenskapet. Du räknade ut det av vem som frågar, vem som slingrar sig och vem som tystnar.\n- **Den flyttar något.** I början antyder hon. På slutet har hon frågat rakt ut, och han har sagt nej.\n\nOm ett samtal i din berättelse inte gör något av de tre kan läsaren hoppa över det. Gör det en sak, leta efter en till.\n\nNu kommer det bästa. I början av nästa kapitel berättar Austen att Mr Bennet ”hela tiden hade tänkt hälsa på honom”. Han hade tänkt säga ja från början. Han höll grälet vid liv för att han hade roligt. Läs hans repliker igen, så förändras varenda en."
  },
  {
   "heading": "Svara på fyra frågor innan du skriver",
   "body": "Platt dialog blir oftast platt för att den som skrev satte i gång innan det var klart vad personerna ville. Två minuters anteckningar brukar räcka. Vill du hellre skriva först och få veta sedan, så gör det, och ta fram frågorna när scenen blir platt.\n\n1. Vad vill den första personen få av den andra?\n2. Varför säger hon det inte rakt ut?\n3. Vad vill den andra personen i stället?\n4. Vad är annorlunda vid sista repliken?\n\nFör Austens scen ser anteckningarna ut så här.\n\n1. Mrs Bennet vill att hennes man ska hälsa på Bingley.\n2. Hon vet att han kommer att retas med henne.\n3. Mr Bennet vill ha roligt.\n4. Hon har blivit tvungen att fråga rakt ut, och han har sagt nej.\n\nDen andra frågan är viktigast. Skälet till att någon inte kan säga en sak är oftast mer intressant än själva saken.\n\nTitta på den tredje också. I ett samtal svarar folk sällan på frågan de fick. De svarar på det som oroar dem.\n\nHa anteckningarna intill kapitlet. På {{productName}} får de plats under **Plan för kapitlet**, som bara du kan se."
  },
  {
   "heading": "Laga en svag scen, omgång 1: stryk det båda vet",
   "body": "Maja har fått veta att Dan har sökt till ett universitet långt bort utan att berätta det för henne. De har varit vänner sedan de var sex. Här är ett första utkast. De flesta av oss har skrivit något liknande.\n\n> – Hej, Dan, sa Maja.\n>\n> – Hej, Maja. Hur är det? frågade Dan.\n>\n> – Det är bra. Som du vet har vi varit bästa vänner sedan vi var sex, och vi har alltid sagt att vi ska plugga på samma ställe.\n>\n> – Ja, det har vi sagt, höll Dan med.\n>\n> – Men jag har fått veta att du har sökt till Luleå utan att berätta det för mig, och jag är jättesårad! utbrast Maja argt.\n>\n> – Förlåt, sa Dan skuldmedvetet. Jag var rädd att du skulle bli ledsen.\n\nAllt är tydligt, och läsaren har inget kvar att göra. Vi får bakgrunden, nyheten, båda känslorna och skälet. Sedan ber han om ursäkt och det är över.\n\nBörja med bakgrunden. Maja och Dan vet hur länge de har varit vänner. Den repliken finns där för läsarens skull, och det märks. Hälsningarna kan också gå, för där vill ingen något ännu. Börja vid den första repliken som kostar någon något.\n\n> – Du har sökt till Luleå utan att berätta det för mig. Jag är jättesårad! utbrast Maja argt.\n>\n> – Förlåt, sa Dan skuldmedvetet. Jag var rädd att du skulle bli ledsen.\n\nDet är kortare. Men varje känsla kommer fortfarande med en etikett på."
  },
  {
   "heading": "Omgång 2: göm det som gör ont",
   "body": "Gå tillbaka till de fyra frågorna. Maja vill att Dan ska erkänna. Hon tänker inte anklaga honom, för då kan han säga förlåt och då måste hon förlåta honom. Dan vill ta sig igenom eftermiddagen utan det här samtalet.\n\nSå Maja kommer från sidan, med en fråga om något litet.\n\n> – Hur många tåg måste man ta till Luleå? sa Maja.\n>\n> – Va?\n>\n> – Härifrån. Jag kollade. Det är tre.\n>\n> – Två, sa Dan. Om man tar det tidiga.\n\nDär avslöjade Dan sig. Han känner till det tidiga tåget, så han har redan planerat resan. Han erkänner ingenting. Han rättar henne, och det är erkännandet.\n\nGör så här i din egen scen: skriv ner meningen som din karaktär inte kan säga. Förbjud den sedan. Låt dem prata om närmaste lilla praktiska sak: tåget, disken, vem som har laddaren. Det verkliga ämnet kommer att lysa igenom."
  },
  {
   "heading": "Omgång 3: ge dem en plats och något att hålla i",
   "body": "Än så länge är de två röster i ett vitt rum. En plats och ett föremål ger dem något att göra medan de undviker varandra. Välj ett föremål som kan bära en del av känslan.\n\n> Dan kom tillbaka med två muggar te och ställde det ena framför henne.\n>\n> – Hur många tåg måste man ta till Luleå? sa Maja.\n>\n> – Va?\n>\n> – Härifrån. Jag kollade. Det är tre.\n>\n> – Två, sa han. Om man tar det tidiga.\n>\n> Hon tog av locket från temuggen och satte på det igen.\n>\n> – Jag tänkte berätta det.\n>\n> – När då?\n>\n> Han sköt sockret över bordet. Hon hade inte tagit socker sedan hon var tretton.\n\nIngen säger sårad, skyldig, förlåt eller vän. Du vet det ändå, alltihop. Sockret gör två saker: han försöker vara snäll, och han har inte märkt att hon också har förändrats.\n\nLocket är en paus som syns. När du vill ha tystnad, ge någons händer ett jobb i stället för att skriva ”det blev tyst länge”. En handling räcker. Om någon smuttar, suckar och tittar ut genom fönstret mellan varje replik börjar läsaren titta på händerna och slutar lyssna."
  },
  {
   "heading": "Låt var och en låta som sig själv",
   "body": "Täck över namnen i en av dina scener. Kan du inte avgöra vem som talar är rösterna för lika.\n\nDialekter och favorituttryck är den snabba lösningen, och de blir snabbt tjatiga. Fråga hur var och en beter sig när en fråga känns obekväm. Här är tre svar på ”Kommer du i kväll?”\n\n- **Någon nervös:** ”Är det många som kommer? Jag har bara en grej tidigt i morgon. Eller, inte jättetidigt.”\n- **Någon stolt:** ”Jag skulle ändå in till stan.”\n- **Någon som har bestämt sig:** ”Nej.”\n\nIngen av dem behövde ett tillägg för att du skulle förstå hur de känner.\n\nFör att testa en röst kopierar du en karaktärs alla repliker till en sida, utan någon annans. Läs dem högt uppifrån och ner. Repliken som tillhör någon annan hör du direkt, för där snubblar du.\n\nNär du hittar vad en person gör, skriv ner det så att hon gör det även i kapitel tio. I Story Atlas passar det under **Röst och manér** på karaktärens sida."
  },
  {
   "heading": "Se upp för tre misstag",
   "body": "**De berättar saker som båda redan vet.**\n\n> – Som du vet, mamma, lämnade pappa oss för två år sedan.\n\nGe faktan till någon som bråkar om den. Folk upprepar faktiskt sådant som båda vet när de grälar om det.\n\n> – Två år, mamma. Du kan ta ner hans jacka från kroken.\n\nLäsaren får samma upplysning, och dessutom en jacka som har hängt där i två år.\n\n**Orden runt repliken spelar teater.**\n\n> – Jag följer inte med, fräste hon ursinnigt.\n\nÄr repliken stark hör läsaren fräsandet. Är den inte det räddar ”ursinnigt” den inte. Skriv ”sa”, för det märker läsaren knappt, eller stryk tillägget och låt någon göra något.\n\n> – Jag följer inte med. Hon satte sig på resväskan.\n\n**Ingen säger någonsin något rakt ut.** När du har lärt dig gömma saker är det lockande att gömma allt, och då tappar läsaren tråden. En rak replik slår hårdast efter en lång tystnad. Rutan här nedanför visar en som Austen sparar till mitten av boken. Spara din till stunden då någon inte orkar hålla det inne längre."
  },
  {
   "heading": "Skiljetecken och form i dialog",
   "body": "- **Efter repliken står vem som talar.** Komma och liten bokstav: – Det är bra, sa hon.\n- **Efter repliken händer något.** Punkt, för handlingen är en ny mening: – Det är bra. Hon stängde dörren.\n- **Repliken är en fråga.** Behåll frågetecknet och skriv ändå liten bokstav: – Är det bra? sa hon.\n- **Tillägget står mitt i en mening.** Två komman: – Det är bra, sa hon, men jag kommer inte.\n- **Tillägget står mellan två meningar.** Punkt efter tillägget: – Det är bra, sa hon. Gå utan mig.\n- **Någon avbryter.** Sluta med ett streck: – Jag ville bara –\n- **Någon tystnar av sig själv.** Sluta med tre punkter: – Jag ville bara ...\n- **Någon annan talar.** Börja ett nytt stycke, även om repliken bara är ett ord.\n\nDet vanligaste misstaget är ett komma före en handling: – Det är bra, hon stängde dörren. Ingen kan tala genom att stänga en dörr. Om ordet inte går att byta mot ”sa” ska det vara punkt.\n\nSvenska romaner använder oftast talstreck, som här. Du kan också skriva med citattecken: ”Det är bra”, sa hon. Då står kommat efter det sista citattecknet. Andra språk har egna tecken. Välj ett sätt och håll dig till det i hela berättelsen."
  },
  {
   "heading": "Kontrollera din scen och jämför den med den här",
   "body": "Gör övningen här nedanför först. Läs sedan din scen högt. Varje ”nej” visar vilken replik du ska arbeta med.\n\n- Kan du säga vad var och en vill, med en kort mening?\n- Undviker minst en av dem att säga det?\n- Är varje faktum en nyhet för någon, eller något de bråkar om?\n- Kan du höra vem som talar när namnen är övertäckta?\n- Vet du var de är och vad de har i händerna?\n- Är något annorlunda vid sista repliken?\n- Har du strukit varje inledande replik som scenen klarar sig utan?\n\nHär är ett möjligt svar på övningen.\n\n> – Du kunde ha lagt den på posten.\n>\n> – Den hade kommit bort.\n>\n> – Jag har skaffat en ny ändå. Den kärvar.\n>\n> – Man måste lyfta dörren. Lyft och vrid sedan.\n>\n> – Jag vet hur min egen dörr fungerar.\n>\n> – Just det. Han höll fram nyckeln. Hon tog den inte.\n>\n> – Var det det du gjorde? Hela tiden? Lyfte den?\n>\n> – Sedan i mars ungefär.\n\nHan vill vara till nytta en sista gång. Hon vill bli av med honom snabbt. Det som förändras är att hon får veta att han i tysthet har tagit hand om något trasigt, och hon hade ingen aning. Scenen säger inte vad de var för varandra. De flesta läsare gissar det.\n\nLägg nu ut din och ställ en fråga under den: ”Vad tror ni att nyckeln gick till?” Kan läsarna svara kommer det dolda fram. Kan de inte det, ge dem en ledtråd till och fråga igen."
  }
 ],
 "example": {
  "title": "Stolthet och fördom",
  "author": "Jane Austen",
  "text": "”Förgäves har jag kämpat. Det går inte. Mina känslor låter sig inte kuvas. Ni måste tillåta mig att säga hur innerligt jag beundrar och älskar er.” Det säger Darcy till Elizabeth i kapitel 34. Fram till dess har han varit stel och ohövlig, så ingen i boken väntar sig det, och hon allra minst. Repliken är helt rak. Den fungerar för att han har hållit den inne i halva boken.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Nyckeln",
  "text": "Någon har kommit för att lämna tillbaka en nyckel. Den andra öppnar dörren. Bestäm vems nyckel det var och varför den kommer tillbaka, men skriv inte skälet i scenen. Svara på de fyra frågorna från steg 3, en rad på varje. Skriv sedan högst 12 repliker. Ingen får nämna en känsla. Sluta när något har förändrats, även om det är litet. När du är klar jämför du med versionen i steg 10.",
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
  "title": "Skriva dialog: exempel, talstreck och en övning",
  "description": "Så skriver du dialog som låter äkta: en scen av Jane Austen replik för replik, en platt scen lagad i tre omgångar, regler för talstreck och en övning.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik skriver du dialog
select pg_temp.publish_guide_translation('writing-dialogue', 'nb', $json${
 "title": "Slik skriver du dialog",
 "summary": "Se en berømt samtale plukket fra hverandre replikk for replikk, og reparer så en flat scene i tre runder.",
 "subtitle": "Folk sier sjelden det de mener. Se hvordan Jane Austen bruker det, reparer en flat scene i tre runder og få orden på tegnsettingen.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "God dialog får du når du setter sammen to personer som vil ulike ting, og ikke lar noen av dem si det rett ut. Hver replikk er et forsøk på å få noe. Den andre hjelper, nekter, vrir seg unna eller skifter tema. Når siste replikk er sagt, har noe mellom dem flyttet seg.\n\nDerfor nytter det ikke å skrive av ekte prat. Den er full av «hei, hvordan går det», fordi ingen der trenger noe ennå. I en fortelling er det alltid noen som trenger noe.\n\nDenne guiden viser hvordan det virker i en berømt scene, og bruker så den samme metoden på en svak scene. Austen hadde sin måte å gjøre det på. Lån det du liker, så har du din egen etter noen scener.",
 "steps": [
  {
   "heading": "Se hvordan det virker: en kone, en mann og en rik nabo",
   "body": "Dette er den første samtalen i [*Stolthet og fordom*](/s/pride-and-prejudice-6jefuv) av Jane Austen. En rik ung mann ved navn Bingley har leid det store huset i nærheten. Mrs. Bennet har fem døtre å gifte bort, så hun vil at mannen hennes skal dra dit og presentere seg. Det sier hun ikke.\n\n- **«Min kjære Mr. Bennet», sa hans kone til ham en dag, «har du hørt at Netherfield Park endelig er leid ut?»** Hun vet svaret allerede. Spørsmålet er agn: Hun vil at han skal be om mer.\n- **Mr. Bennet svarte at det hadde han ikke.** Han biter ikke på. Austen gir ham ikke engang anførselstegn, så svaret kjennes akkurat så flatt som han mener det.\n- **«Men det er det», svarte hun, «for Mrs. Long var her nettopp, og hun fortalte meg alt om det.»** Andre forsøk. «Alt om det» skal få ham til å spørre hva «det» er.\n- **Mr. Bennet svarte ikke.** Stillhet teller som en replikk. Denne er et nei.\n- **«Vil du ikke vite hvem som har leid det?» ropte hans kone utålmodig.** Han har presset henne til å spørre rett ut. Hun har tapt litt terreng.\n- **«*Du* vil fortelle meg det, og jeg har ikke noe imot å høre det.»** Han sier høyt det hun har skjult, og han koser seg. Det er vitsen, og den viser deg også ekteskapet.\n\nHun bruker en hel side på å komme til det hun ville fra starten: «derfor må du besøke ham så snart han kommer.» Han svarer: «Det ser jeg ingen grunn til.»"
  },
  {
   "heading": "Se hva scenen gjorde",
   "body": "Dialog har tre oppgaver i en fortelling, og denne scenen løser alle på én gang.\n\n- **Den viser hva hver av dem vil.** Du vet det, selv om ingen av dem forklarer det.\n- **Den viser hva de to er for hverandre.** Ingen beskriver ekteskapet. Du fant det ut av hvem som spør, hvem som vrir seg unna, og hvem som blir stille.\n- **Den flytter noe.** I starten hinter hun. Til slutt har hun spurt rett ut, og han har sagt nei.\n\nHvis en samtale i fortellingen din ikke gjør noen av de tre, kan leseren hoppe over den. Gjør den én, så let etter en til.\n\nNå kommer det beste. I starten av neste kapittel forteller Austen at Mr. Bennet «hele tiden hadde tenkt å besøke ham». Han hadde tenkt å si ja fra starten. Han holdt krangelen i gang fordi han moret seg. Les replikkene hans en gang til, og hver eneste en forandrer seg."
  },
  {
   "heading": "Svar på fire spørsmål før du skriver",
   "body": "Flat dialog blir som regel flat fordi den som skrev, satte i gang før det var klart hva personene ville. To minutter med notater pleier å løse det. Vil du heller skrive først og finne det ut etterpå, så gjør det, og ta fram spørsmålene når scenen blir flat.\n\n1. Hva vil den første personen ha av den andre?\n2. Hvorfor sier hun det ikke rett ut?\n3. Hva vil den andre personen i stedet?\n4. Hva er annerledes ved siste replikk?\n\nFor Austens scene ser notatene slik ut.\n\n1. Mrs. Bennet vil at mannen skal besøke Bingley.\n2. Hun vet at han kommer til å erte henne.\n3. Mr. Bennet vil more seg.\n4. Hun har måttet spørre rett ut, og han har sagt nei.\n\nDet andre spørsmålet er viktigst. Grunnen til at noen ikke kan si en ting, er som regel mer interessant enn selve tingen.\n\nSe på det tredje også. I en samtale svarer folk sjelden på spørsmålet de fikk. De svarer på det de er bekymret for.\n\nHa notatene ved siden av kapittelet. På {{productName}} får de plass under **Plan for dette kapittelet**, som bare du kan se."
  },
  {
   "heading": "Reparer en svak scene, runde 1: stryk det begge vet",
   "body": "Maja har funnet ut at Dan har søkt på et universitet langt unna uten å si det til henne. De har vært venner siden de var seks. Her er et førsteutkast. De fleste av oss har skrevet noe lignende.\n\n> «Hei, Dan», sa Maja.\n>\n> «Hei, Maja. Hvordan går det?» spurte Dan.\n>\n> «Det går bra. Som du vet, har vi vært bestevenner siden vi var seks, og vi har alltid sagt at vi skal studere samme sted.»\n>\n> «Ja, det har vi sagt», istemte Dan.\n>\n> «Men jeg har funnet ut at du har søkt i Bodø uten å si det til meg, og jeg er skikkelig såret!» utbrøt Maja sint.\n>\n> «Unnskyld», sa Dan skyldbevisst. «Jeg var redd du skulle bli lei deg.»\n\nAlt er tydelig, og leseren har ingenting igjen å gjøre. Vi får forhistorien, nyheten, begge følelsene og grunnen. Så sier han unnskyld, og det er over.\n\nBegynn med forhistorien. Maja og Dan vet hvor lenge de har vært venner. Den replikken står der for leserens skyld, og det merkes. Hilsenene kan også gå, for der vil ingen noe ennå. Begynn ved den første replikken som koster noen noe.\n\n> «Du har søkt i Bodø uten å si det til meg. Jeg er skikkelig såret!» utbrøt Maja sint.\n>\n> «Unnskyld», sa Dan skyldbevisst. «Jeg var redd du skulle bli lei deg.»\n\nDet er kortere. Men hver følelse blir fortsatt levert med merkelapp på."
  },
  {
   "heading": "Runde 2: skjul det som gjør vondt",
   "body": "Gå tilbake til de fire spørsmålene. Maja vil at Dan skal innrømme det. Hun vil ikke anklage ham, for da kan han si unnskyld, og da må hun tilgi ham. Dan vil komme seg gjennom ettermiddagen uten denne samtalen.\n\nSå Maja kommer fra siden, med et spørsmål om noe lite.\n\n> «Hvor mange tog må man ta til Bodø?» sa Maja.\n>\n> «Hæ?»\n>\n> «Herfra. Jeg sjekket. Det er tre.»\n>\n> «To», sa Dan. «Hvis du tar det tidlige.»\n\nDer avslørte Dan seg. Han vet om det tidlige toget, så han har allerede planlagt reisen. Han innrømmer ingenting. Han retter på henne, og det er innrømmelsen.\n\nSlik gjør du det i din egen scene: Skriv ned setningen karakteren din ikke kan si. Så forbyr du den. La dem snakke om den nærmeste lille, praktiske tingen: toget, oppvasken, hvem som har laderen. Det de egentlig snakker om, skinner gjennom."
  },
  {
   "heading": "Runde 3: gi dem et sted og noe å holde i",
   "body": "Så langt er de to stemmer i et hvitt rom. Et sted og en gjenstand gir dem noe å gjøre mens de unngår hverandre. Velg en gjenstand som kan bære litt av følelsen.\n\n> Dan kom tilbake med to kopper te og satte den ene foran henne.\n>\n> «Hvor mange tog må man ta til Bodø?» sa Maja.\n>\n> «Hæ?»\n>\n> «Herfra. Jeg sjekket. Det er tre.»\n>\n> «To», sa han. «Hvis du tar det tidlige.»\n>\n> Hun tok lokket av teen og satte det på igjen.\n>\n> «Jeg skulle si det til deg.»\n>\n> «Når da?»\n>\n> Han skjøv sukkeret over bordet. Hun hadde ikke brukt sukker siden hun var tretten.\n\nIngen sier såret, skyldig, unnskyld eller venn. Du skjønner alt sammen likevel. Sukkeret gjør to ting: Han prøver å være snill, og han har ikke merket at hun også har forandret seg.\n\nLokket er en pause du kan se. Når du vil ha stillhet, gi noens hender en jobb i stedet for å skrive «det ble stille lenge». Én handling er nok. Hvis noen nipper, sukker og ser ut av vinduet mellom hver replikk, begynner leseren å se på hendene og slutter å lytte."
  },
  {
   "heading": "La hver person høres ut som seg selv",
   "body": "Hold over navnene i en av scenene dine. Hvis du ikke hører hvem som snakker, er stemmene for like.\n\nDialekt og faste uttrykk er den raske løsningen, og de blir fort slitsomme. Spør hvordan hver person oppfører seg når et spørsmål er ubehagelig. Her er tre svar på «Kommer du i kveld?»\n\n- **En nervøs person:** «Er det mange som kommer? Jeg har bare en greie tidlig i morgen. Altså, ikke kjempetidlig.»\n- **En stolt person:** «Jeg skulle til byen uansett.»\n- **En som har bestemt seg:** «Nei.»\n\nIngen av dem trengte noe tillegg for at du skulle skjønne hva de føler.\n\nFor å teste en stemme kopierer du alle replikkene til én karakter over på en side, uten andres. Les dem høyt fra topp til bunn. Replikken som tilhører noen andre, hører du med en gang, for der snubler du.\n\nNår du finner ut hva en person gjør, skriver du det ned, så hun gjør det i kapittel ti også. I Story Atlas passer det under **Stemme og væremåte** på karakterens side."
  },
  {
   "heading": "Se opp for tre feil",
   "body": "**De forteller hverandre ting begge vet.**\n\n> «Som du vet, mamma, gikk pappa fra oss for to år siden.»\n\nGi opplysningen til noen som krangler om den. Folk gjentar faktisk ting begge vet, når de krangler om dem.\n\n> «To år, mamma. Du kan ta jakka hans ned fra knaggen.»\n\nLeseren får den samme opplysningen, og i tillegg ei jakke som har hengt der i to år.\n\n**Ordene rundt replikken spiller teater.**\n\n> «Jeg blir ikke med», freste hun rasende.\n\nEr replikken sterk, hører leseren fresingen. Er den ikke det, redder ikke «rasende» den. Skriv «sa», for det legger leseren knapt merke til, eller stryk tillegget og la noen gjøre noe.\n\n> «Jeg blir ikke med.» Hun satte seg på kofferten.\n\n**Ingen sier noen gang noe rett ut.** Når du har lært å skjule ting, er det fristende å skjule alt, og da mister leseren tråden. En rett fram replikk slår hardest etter en lang stillhet. Boksen nedenfor viser en som Austen sparer til midten av boka. Spar din til øyeblikket da noen ikke klarer å holde det inne lenger."
  },
  {
   "heading": "Tegnsetting og form i dialog",
   "body": "- **Etter replikken står det hvem som snakker.** Komma etter anførselstegnet, og liten bokstav: «Det går bra», sa hun.\n- **Etter replikken skjer det noe.** Punktum, for handlingen er en ny setning: «Det går bra.» Hun lukket døra.\n- **Replikken er et spørsmål.** Behold spørsmålstegnet, og bruk liten bokstav likevel: «Går det bra?» sa hun.\n- **Tillegget står midt i en setning.** To komma: «Det går bra», sa hun, «men jeg kommer ikke.»\n- **Tillegget står mellom to setninger.** Punktum etter tillegget: «Det går bra», sa hun. «Dra uten meg.»\n- **Noen avbryter.** Slutt med en strek: «Jeg ville bare –»\n- **Noen lar setningen dø ut.** Slutt med tre prikker: «Jeg ville bare ...»\n- **Noen andre snakker.** Begynn et nytt avsnitt, selv om replikken bare er på ett ord.\n\nDen vanligste feilen er komma før en handling: «Det går bra», hun lukket døra. Ingen kan snakke ved å lukke ei dør. Hvis ordet ikke kan byttes ut med «sa», skal det være punktum.\n\nMange norske romaner bruker replikkstrek i stedet: – Det går bra, sa hun. Da trenger du ingen anførselstegn. Andre språk har sine egne tegn. Velg én måte og hold på den i hele fortellingen."
  },
  {
   "heading": "Sjekk scenen din, og sammenlign den med denne",
   "body": "Gjør oppgaven nedenfor først. Les så scenen din høyt. Hvert «nei» viser hvilken replikk du skal jobbe med.\n\n- Kan du si hva hver av dem vil, i én kort setning?\n- Unngår minst én av dem å si det?\n- Er hver opplysning en nyhet for noen, eller noe de krangler om?\n- Hører du hvem som snakker når navnene er dekket til?\n- Vet du hvor de er, og hva de har i hendene?\n- Er noe annerledes ved siste replikk?\n- Har du strøket hver åpningsreplikk scenen klarer seg uten?\n\nHer er ett mulig svar på oppgaven.\n\n> «Du kunne ha sendt den i posten.»\n>\n> «Den hadde blitt borte.»\n>\n> «Jeg fikk laget en ny uansett. Den går trått.»\n>\n> «Du må løfte døra. Løft, og så vri om.»\n>\n> «Jeg vet hvordan min egen dør virker.»\n>\n> «Akkurat.» Han holdt fram nøkkelen. Hun tok den ikke.\n>\n> «Var det det du gjorde? Hele tiden? Løftet den?»\n>\n> «Siden mars, omtrent.»\n\nHan vil være til nytte en siste gang. Hun vil bli kvitt ham fort. Det som forandrer seg, er at hun får vite at han i stillhet har tatt seg av noe som var ødelagt, uten at hun visste det. Scenen sier ikke hva de var for hverandre. De fleste lesere gjetter det.\n\nLegg nå ut din, og still ett spørsmål under den: «Hva tror dere nøkkelen gikk til?» Hvis leserne kan svare, kommer det skjulte fram. Hvis ikke gir du dem ett hint til og spør igjen."
  }
 ],
 "example": {
  "title": "Stolthet og fordom",
  "author": "Jane Austen",
  "text": "«Forgjeves har jeg kjempet. Det nytter ikke. Følelsene mine lar seg ikke undertrykke. De må tillate meg å si hvor inderlig jeg beundrer og elsker Dem.» Det sier Darcy til Elizabeth i kapittel 34. Til da har han vært stiv og uhøflig, så ingen i boka venter det, og hun minst av alle. Replikken er helt rett fram. Den virker fordi han har holdt den inne i halve boka.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Nøkkelen",
  "text": "Noen har kommet for å levere tilbake en nøkkel. Den andre åpner døra. Bestem hvem nøkkelen tilhørte, og hvorfor den kommer tilbake, men ikke skriv grunnen i scenen. Svar på de fire spørsmålene fra steg 3, én linje på hvert. Skriv så høyst 12 replikker. Ingen får nevne en følelse. Stopp når noe har forandret seg, selv om det er lite. Når du er ferdig, sammenligner du med versjonen i steg 10.",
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
  "title": "Slik skriver du dialog: eksempler, tegnsetting og en oppgave",
  "description": "Skriv dialog som høres ekte ut: en scene av Jane Austen replikk for replikk, en flat scene reparert i tre runder, regler for tegnsetting og en oppgave.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan skriver du dialog
select pg_temp.publish_guide_translation('writing-dialogue', 'da', $json${
 "title": "Sådan skriver du dialog",
 "summary": "Se en berømt samtale skilt ad replik for replik, og reparer så en flad scene i tre omgange.",
 "subtitle": "Folk siger sjældent, hvad de mener. Se, hvordan Jane Austen bruger det, reparer en flad scene i tre omgange, og få styr på tegnsætningen.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "God dialog får du, når du sætter to personer sammen, som vil noget forskelligt, og ikke lader nogen af dem sige det rent ud. Hver replik er et forsøg på at få noget. Den anden hjælper, nægter, vrider sig udenom eller skifter emne. Når den sidste replik er sagt, har noget mellem dem flyttet sig.\n\nDerfor dur det ikke at skrive rigtige samtaler af. Den er fuld af »hej, hvordan går det«, fordi ingen dér har brug for noget endnu. I en fortælling er der altid nogen, der har.\n\nDenne guide viser, hvordan det virker i en berømt scene, og bruger så den samme metode på en svag scene. Austen havde sin måde at gøre det på. Lån det, du kan lide, så har du din egen efter nogle scener.",
 "steps": [
  {
   "heading": "Se, hvordan det virker: en kone, en mand og en rig nabo",
   "body": "Det her er den første samtale i [*Stolthed og fordom*](/s/pride-and-prejudice-6jefuv) af Jane Austen. En rig ung mand ved navn Bingley har lejet det store hus i nærheden. Mrs. Bennet har fem døtre at gifte bort, så hun vil have sin mand til at tage derhen og præsentere sig. Det siger hun ikke.\n\n- **»Min kære Mr. Bennet,« sagde hans kone til ham en dag, »har du hørt, at Netherfield Park endelig er lejet ud?«** Hun kender allerede svaret. Spørgsmålet er madding: Hun vil have ham til at bede om mere.\n- **Mr. Bennet svarede, at det havde han ikke.** Han bider ikke på. Austen giver ham ikke engang anførselstegn, så svaret føles præcis så fladt, som han mener det.\n- **»Men det er det,« svarede hun, »for Mrs. Long har lige været her, og hun fortalte mig alt om det.«** Andet forsøg. »Alt om det« skal få ham til at spørge, hvad »det« er.\n- **Mr. Bennet svarede ikke.** Tavshed tæller som en replik. Denne her er et nej.\n- **»Vil du ikke vide, hvem der har lejet det?« udbrød hans kone utålmodigt.** Han har presset hende til at spørge rent ud. Hun har tabt lidt terræn.\n- **»*Du* vil fortælle mig det, og jeg har ikke noget imod at høre det.«** Han siger højt, hvad hun har skjult, og han morer sig. Det er vitsen, og den viser dig også ægteskabet.\n\nHun bruger en hel side på at nå frem til det, hun ville fra starten: »derfor må du besøge ham, så snart han kommer.« Han svarer: »Det ser jeg ingen grund til.«"
  },
  {
   "heading": "Se, hvad scenen gjorde",
   "body": "Dialog har tre opgaver i en fortælling, og denne scene løser dem alle på én gang.\n\n- **Den viser, hvad hver af dem vil.** Du ved det, selv om ingen af dem forklarer det.\n- **Den viser, hvad de to er for hinanden.** Ingen beskriver ægteskabet. Du regnede det ud af, hvem der spørger, hvem der vrider sig udenom, og hvem der bliver tavs.\n- **Den flytter noget.** I starten antyder hun. Til sidst har hun spurgt rent ud, og han har sagt nej.\n\nHvis en samtale i din fortælling ikke gør nogen af de tre ting, kan læseren springe den over. Gør den én, så led efter en til.\n\nNu kommer det bedste. I starten af næste kapitel fortæller Austen, at Mr. Bennet »hele tiden havde tænkt sig at besøge ham«. Han ville sige ja fra første færd. Han holdt skænderiet i gang, fordi han morede sig. Læs hans replikker igen, og hver eneste af dem forandrer sig."
  },
  {
   "heading": "Svar på fire spørgsmål, før du skriver",
   "body": "Flad dialog bliver som regel flad, fordi den, der skrev, gik i gang, før det var klart, hvad personerne ville. To minutters noter plejer at løse det. Vil du hellere skrive først og finde ud af det bagefter, så gør det, og tag spørgsmålene frem, når scenen bliver flad.\n\n1. Hvad vil den første person have af den anden?\n2. Hvorfor siger hun det ikke rent ud?\n3. Hvad vil den anden person i stedet?\n4. Hvad er anderledes ved den sidste replik?\n\nFor Austens scene ser noterne sådan ud.\n\n1. Mrs. Bennet vil have sin mand til at besøge Bingley.\n2. Hun ved, at han vil drille hende.\n3. Mr. Bennet vil more sig.\n4. Hun har måttet spørge rent ud, og han har sagt nej.\n\nDet andet spørgsmål er vigtigst. Grunden til, at nogen ikke kan sige en ting, er som regel mere interessant end selve tingen.\n\nSe også på det tredje. I en samtale svarer folk sjældent på det spørgsmål, de fik. De svarer på det, de er bekymrede for.\n\nHav noterne ved siden af kapitlet. På {{productName}} er der plads til dem under **Plan for dette kapitel**, som kun du kan se."
  },
  {
   "heading": "Reparer en svag scene, omgang 1: stryg det, begge ved",
   "body": "Maja har fundet ud af, at Dan har søgt ind på et universitet langt væk uden at sige det til hende. De har været venner, siden de var seks. Her er et første udkast. De fleste af os har skrevet noget lignende.\n\n> »Hej, Dan,« sagde Maja.\n>\n> »Hej, Maja. Hvordan går det?« spurgte Dan.\n>\n> »Det går fint. Som du ved, har vi været bedste venner, siden vi var seks, og vi har altid sagt, at vi skal læse samme sted.«\n>\n> »Ja, det har vi sagt,« medgav Dan.\n>\n> »Men jeg har fundet ud af, at du har søgt ind i Aalborg uden at sige det til mig, og jeg er virkelig såret!« udbrød Maja vredt.\n>\n> »Undskyld,« sagde Dan skyldbetynget. »Jeg var bange for, at du ville blive ked af det.«\n\nAlt er tydeligt, og læseren har ikke noget tilbage at lave. Vi får forhistorien, nyheden, begge følelser og grunden. Så siger han undskyld, og det er slut.\n\nBegynd med forhistorien. Maja og Dan ved, hvor længe de har været venner. Den replik står der for læserens skyld, og det kan mærkes. Hilsnerne kan også ryge, for der vil ingen noget endnu. Begynd ved den første replik, der koster nogen noget.\n\n> »Du har søgt ind i Aalborg uden at sige det til mig. Jeg er virkelig såret!« udbrød Maja vredt.\n>\n> »Undskyld,« sagde Dan skyldbetynget. »Jeg var bange for, at du ville blive ked af det.«\n\nDet er kortere. Men hver følelse bliver stadig afleveret med etiket på."
  },
  {
   "heading": "Omgang 2: gem det, der gør ondt",
   "body": "Gå tilbage til de fire spørgsmål. Maja vil have Dan til at indrømme det. Hun vil ikke anklage ham, for så kan han sige undskyld, og så er hun nødt til at tilgive ham. Dan vil igennem eftermiddagen uden den her samtale.\n\nSå Maja kommer fra siden med et spørgsmål om noget småt.\n\n> »Hvor mange tog skal man med til Aalborg?« sagde Maja.\n>\n> »Hvad?«\n>\n> »Herfra. Jeg slog det op. Der er tre.«\n>\n> »To,« sagde Dan. »Hvis man tager det tidlige.«\n\nDer afslørede Dan sig selv. Han kender det tidlige tog, så han har allerede planlagt rejsen. Han indrømmer ikke noget. Han retter hende, og det er tilståelsen.\n\nSådan gør du i din egen scene: Skriv den sætning ned, som din karakter ikke kan sige. Så forbyder du den. Lad dem tale om den nærmeste lille, praktiske ting: toget, opvasken, hvem der har opladeren. Det, de i virkeligheden taler om, skinner igennem."
  },
  {
   "heading": "Omgang 3: giv dem et sted og noget at holde i",
   "body": "Indtil nu er de to stemmer i et hvidt rum. Et sted og en genstand giver dem noget at lave, mens de undgår hinanden. Vælg en genstand, der kan bære noget af følelsen.\n\n> Dan kom tilbage med to kopper te og stillede den ene foran hende.\n>\n> »Hvor mange tog skal man med til Aalborg?« sagde Maja.\n>\n> »Hvad?«\n>\n> »Herfra. Jeg slog det op. Der er tre.«\n>\n> »To,« sagde han. »Hvis man tager det tidlige.«\n>\n> Hun tog låget af sin te og satte det på igen.\n>\n> »Jeg ville have sagt det til dig.«\n>\n> »Hvornår?«\n>\n> Han skubbede sukkeret over bordet. Hun havde ikke brugt sukker, siden hun var tretten.\n\nIngen siger såret, skyldig, undskyld eller ven. Du forstår det hele alligevel. Sukkeret gør to ting: Han prøver at være sød, og han har ikke opdaget, at hun også har forandret sig.\n\nLåget er en pause, man kan se. Når du vil have stilhed, så giv nogens hænder et job i stedet for at skrive »der blev stille længe«. Én handling er nok. Hvis nogen nipper, sukker og ser ud ad vinduet mellem hver replik, begynder læseren at holde øje med hænderne og holder op med at lytte."
  },
  {
   "heading": "Lad hver person lyde som sig selv",
   "body": "Hold hånden over navnene i en af dine scener. Kan du ikke høre, hvem der taler, er stemmerne for ens.\n\nDialekt og faste vendinger er den hurtige løsning, og de bliver hurtigt trættende. Spørg, hvordan hver person opfører sig, når et spørgsmål er ubehageligt. Her er tre svar på »Kommer du i aften?«\n\n- **En, der er nervøs:** »Kommer der mange? Jeg har bare en ting tidligt i morgen. Altså, ikke vildt tidligt.«\n- **En, der er stolt:** »Jeg skulle alligevel ind til byen.«\n- **En, der har besluttet sig:** »Nej.«\n\nIngen af dem havde brug for en tilføjelse, for at du kunne mærke, hvordan de har det.\n\nFor at teste en stemme kopierer du alle én karakters replikker over på en side, uden andres. Læs dem højt fra top til bund. Den replik, der hører til en anden, hører du med det samme, for der snubler du.\n\nNår du finder ud af, hvad en person gør, så skriv det ned, så hun også gør det i kapitel ti. I Story Atlas passer det under **Stemme og vaner** på karakterens side."
  },
  {
   "heading": "Hold øje med tre fejl",
   "body": "**De fortæller hinanden ting, de begge ved.**\n\n> »Som du ved, mor, gik far fra os for to år siden.«\n\nGiv oplysningen til en, der skændes om den. Folk gentager faktisk ting, de begge ved, når de skændes om dem.\n\n> »To år, mor. Du kan godt tage hans jakke ned fra knagen.«\n\nLæseren får den samme oplysning og oven i købet en jakke, der har hængt der i to år.\n\n**Ordene omkring replikken spiller teater.**\n\n> »Jeg tager ikke med,« hvæsede hun rasende.\n\nEr replikken stærk, hører læseren hvæset. Er den ikke det, redder »rasende« den ikke. Skriv »sagde«, for det lægger læseren næsten ikke mærke til, eller stryg tilføjelsen og lad nogen gøre noget.\n\n> »Jeg tager ikke med.« Hun satte sig på kufferten.\n\n**Ingen siger nogensinde noget rent ud.** Når du har lært at skjule ting, er det fristende at skjule alt, og så taber læseren tråden. En ligefrem replik slår hårdest efter en lang tavshed. Boksen herunder viser en, som Austen gemmer til midten af bogen. Gem din til det øjeblik, hvor nogen ikke kan holde det inde længere."
  },
  {
   "heading": "Tegnsætning og form i dialog",
   "body": "- **Efter replikken står der, hvem der taler.** Komma før det sidste anførselstegn og lille bogstav efter: »Det går fint,« sagde hun.\n- **Efter replikken sker der noget.** Punktum, for handlingen er en ny sætning: »Det går fint.« Hun lukkede døren.\n- **Replikken er et spørgsmål.** Behold spørgsmålstegnet, og brug alligevel lille bogstav: »Går det fint?« sagde hun.\n- **Tilføjelsen står midt i en sætning.** To kommaer: »Det går fint,« sagde hun, »men jeg kommer ikke.«\n- **Tilføjelsen står mellem to sætninger.** Punktum efter tilføjelsen: »Det går fint,« sagde hun. »Tag af sted uden mig.«\n- **Nogen afbryder.** Slut med en streg: »Jeg ville bare –«\n- **Nogen går i stå.** Slut med tre prikker: »Jeg ville bare ...«\n- **En anden taler.** Begynd et nyt afsnit, også selv om replikken kun er på ét ord.\n\nDen mest almindelige fejl er et komma før en handling: »Det går fint,« hun lukkede døren. Ingen kan tale ved at lukke en dør. Hvis ordet ikke kan byttes ud med »sagde«, skal der være punktum.\n\nMange danske romaner gør det som her. Nogle forfattere bruger en streg i stedet: – Det går fint, sagde hun. Andre sprog har deres egne tegn. Vælg én måde, og hold fast i den i hele fortællingen."
  },
  {
   "heading": "Tjek din scene, og sammenlign den med denne",
   "body": "Lav øvelsen herunder først. Læs så din scene højt. Hvert »nej« viser dig, hvilken replik du skal arbejde med.\n\n- Kan du sige, hvad hver af dem vil, i én kort sætning?\n- Undgår mindst én af dem at sige det?\n- Er hver oplysning en nyhed for nogen eller noget, de skændes om?\n- Kan du høre, hvem der taler, når navnene er dækket til?\n- Ved du, hvor de er, og hvad de har i hænderne?\n- Er noget anderledes ved den sidste replik?\n- Har du strøget hver åbningsreplik, som scenen kan undvære?\n\nHer er ét muligt svar på øvelsen.\n\n> »Du kunne have sendt den med posten.«\n>\n> »Den var blevet væk.«\n>\n> »Jeg har alligevel fået lavet en ny. Den binder.«\n>\n> »Man skal løfte døren. Løft den, og drej så.«\n>\n> »Jeg ved godt, hvordan min egen dør virker.«\n>\n> »Nå ja.« Han rakte nøglen frem. Hun tog den ikke.\n>\n> »Var det dét, du gjorde? Hele tiden? Løftede den?«\n>\n> »Siden marts eller deromkring.«\n\nHan vil være til nytte en sidste gang. Hun vil have ham hurtigt væk. Det, der forandrer sig, er, at hun opdager, at han i stilhed har taget sig af noget, der var i stykker, uden at hun vidste det. Scenen siger ikke, hvad de var for hinanden. De fleste læsere gætter det.\n\nLæg nu din op, og stil ét spørgsmål under den: »Hvad tror I, nøglen var til?« Hvis læserne kan svare, kommer det skjulte frem. Kan de ikke, så giv dem ét spor mere, og spørg igen."
  }
 ],
 "example": {
  "title": "Stolthed og fordom",
  "author": "Jane Austen",
  "text": "»Forgæves har jeg kæmpet. Det nytter ikke. Mine følelser lader sig ikke undertrykke. De må tillade mig at sige Dem, hvor inderligt jeg beundrer og elsker Dem.« Det siger Darcy til Elizabeth i kapitel 34. Indtil da har han været stiv og uhøflig, så ingen i bogen venter det, og hun mindst af alle. Replikken er helt ligefrem. Den virker, fordi han har holdt den inde i halvdelen af bogen.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Nøglen",
  "text": "Nogen er kommet for at aflevere en nøgle. Den anden åbner døren. Bestem, hvis nøgle det var, og hvorfor den kommer tilbage, men skriv ikke grunden i scenen. Svar på de fire spørgsmål fra trin 3, én linje til hvert. Skriv så højst 12 replikker. Ingen må nævne en følelse. Stop, når noget har forandret sig, også selv om det er småt. Når du er færdig, sammenligner du med versionen i trin 10.",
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
  "title": "Sådan skriver du dialog: eksempler, tegnsætning og en øvelse",
  "description": "Skriv dialog, der lyder ægte: en scene af Jane Austen replik for replik, en flad scene repareret i tre omgange, regler for tegnsætning og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Dialoge schreiben
select pg_temp.publish_guide_translation('writing-dialogue', 'de', $json${
 "title": "Dialoge schreiben",
 "summary": "Sieh dir ein berühmtes Gespräch Zeile für Zeile an und repariere dann eine flache Szene in drei Durchgängen.",
 "subtitle": "Menschen sagen selten, was sie meinen. Wie Jane Austen das nutzt, wie du eine flache Szene in drei Durchgängen reparierst und wie die Satzzeichen stimmen.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "Für einen guten Dialog bringst du zwei Menschen zusammen, die Verschiedenes wollen, und lässt es keinen von beiden offen sagen. Jeder Satz ist ein Versuch, etwas zu bekommen. Das Gegenüber hilft, weigert sich, weicht aus oder wechselt das Thema. Beim letzten Satz hat sich zwischen den beiden etwas bewegt.\n\nDarum hilft es nicht, echte Gespräche abzuschreiben. Sie sind voll von „Hi, wie geht’s“, weil darin noch niemand etwas braucht. In einer Geschichte braucht immer jemand etwas.\n\nDieser Guide zeigt an einer berühmten Szene, wie das geht, und repariert dann eine schwache mit derselben Methode. Austen hatte ihre eigene Art. Leih dir, was dir gefällt, und nach ein paar Szenen hast du deine.",
 "steps": [
  {
   "heading": "Sieh zu, wie es geht: eine Frau, ihr Mann und ein reicher Nachbar",
   "body": "Das ist das erste Gespräch in [*Stolz und Vorurteil*](/s/pride-and-prejudice-6jefuv) von Jane Austen. Ein reicher junger Mann namens Bingley hat das große Haus in der Nähe gemietet. Mrs. Bennet hat fünf Töchter zu verheiraten, also soll ihr Mann hingehen und sich vorstellen. Das sagt sie nicht.\n\n- **„Mein lieber Mr. Bennet“, sagte seine Gattin eines Tages zu ihm, „hast du gehört, dass Netherfield Park endlich vermietet ist?“** Sie kennt die Antwort schon. Die Frage ist ein Köder: Er soll nachfragen.\n- **Mr. Bennet erwiderte, das habe er nicht.** Er beißt nicht an. Austen gibt ihm nicht einmal Anführungszeichen, und so klingt die Antwort genauso flach, wie er sie meint.\n- **„Doch, so ist es“, antwortete sie, „denn Mrs. Long war gerade hier und hat mir alles darüber erzählt.“** Zweiter Versuch. „Alles darüber“ lädt ihn ein zu fragen, worüber.\n- **Mr. Bennet gab keine Antwort.** Schweigen zählt als Satz. Dieses hier ist ein Nein.\n- **„Willst du denn nicht wissen, wer es gemietet hat?“, rief seine Frau ungeduldig.** Er hat sie dazu gebracht, direkt zu fragen. Sie hat etwas Boden verloren.\n- **„*Du* willst es mir erzählen, und ich habe nichts dagegen, es zu hören.“** Er spricht laut aus, was sie verbergen wollte, und hat Spaß daran. Das ist der Witz, und er zeigt dir auch die Ehe.\n\nSie braucht eine ganze Seite bis zu dem, was sie von Anfang an wollte: „Darum musst du ihn besuchen, sobald er kommt.“ Er antwortet: „Dazu sehe ich keinen Anlass.“"
  },
  {
   "heading": "Sieh dir an, was die Szene geleistet hat",
   "body": "Ein Dialog hat in einer Geschichte drei Aufgaben, und diese Szene erledigt sie alle gleichzeitig.\n\n- **Er zeigt, was jeder will.** Du weißt es, obwohl es keiner von beiden erklärt.\n- **Er zeigt, was die beiden füreinander sind.** Niemand beschreibt die Ehe. Du hast sie dir erschlossen: Wer fragt, wer weicht aus, wer wird still?\n- **Er bewegt etwas.** Am Anfang macht sie Andeutungen. Am Ende hat sie ihn offen gebeten, und er hat Nein gesagt.\n\nWenn ein Gespräch in deiner Geschichte nichts davon tut, kann man es beim Lesen überspringen. Tut es eins davon, such nach einem zweiten.\n\nJetzt kommt das Beste. Am Anfang des nächsten Kapitels erzählt Austen, Mr. Bennet habe „immer vorgehabt, ihn zu besuchen“. Er wollte die ganze Zeit Ja sagen. Er hielt den Streit am Laufen, weil er sich amüsierte. Lies seine Sätze noch einmal, und jeder einzelne verändert sich."
  },
  {
   "heading": "Beantworte vier Fragen, bevor du schreibst",
   "body": "Flache Dialoge sind meistens flach, weil das Tippen losging, bevor klar war, was die Figuren wollen. Zwei Minuten Notizen genügen in der Regel. Wenn du lieber erst schreibst und es danach herausfindest, mach das und hol die Fragen hervor, sobald die Szene flach wird.\n\n1. Was will die erste Person von der anderen?\n2. Warum sagt sie es nicht direkt?\n3. Was will die zweite Person stattdessen?\n4. Was ist beim letzten Satz anders?\n\nFür Austens Szene sehen die Notizen so aus.\n\n1. Mrs. Bennet will, dass ihr Mann Bingley besucht.\n2. Sie weiß, dass er sich über sie lustig machen wird.\n3. Mr. Bennet will sich amüsieren.\n4. Sie musste ihn offen bitten, und er hat Nein gesagt.\n\nDie zweite Frage ist die wichtigste. Der Grund, warum jemand etwas nicht sagen kann, ist meistens spannender als die Sache selbst.\n\nSieh dir auch die dritte an. In einem Gespräch antwortet kaum jemand auf die Frage, die gestellt wurde. Man antwortet auf das, was einem Sorgen macht.\n\nLeg die Notizen neben das Kapitel. Auf {{productName}} passen sie unter **Plan für dieses Kapitel**, den nur du sehen kannst."
  },
  {
   "heading": "Repariere eine schwache Szene, Durchgang 1: Streich, was beide wissen",
   "body": "Maja hat herausgefunden, dass Dan sich an einer Uni weit weg beworben hat, ohne es ihr zu sagen. Die beiden sind befreundet, seit sie sechs sind. Hier ist ein erster Entwurf. So etwas haben die meisten von uns schon geschrieben.\n\n> „Hallo, Dan“, sagte Maja.\n>\n> „Hallo, Maja. Wie geht’s?“, fragte Dan.\n>\n> „Gut. Wie du weißt, sind wir beste Freunde, seit wir sechs sind, und wir haben immer gesagt, dass wir zusammen studieren.“\n>\n> „Ja, das haben wir gesagt“, stimmte Dan zu.\n>\n> „Aber ich habe herausgefunden, dass du dich in Kiel beworben hast, ohne es mir zu sagen, und ich bin wirklich verletzt!“, rief Maja wütend.\n>\n> „Tut mir leid“, sagte Dan schuldbewusst. „Ich hatte Angst, dass du traurig wirst.“\n\nAlles ist klar, und beim Lesen bleibt nichts mehr zu tun. Wir bekommen die Vorgeschichte, die Neuigkeit, beide Gefühle und den Grund. Dann entschuldigt er sich, und es ist vorbei.\n\nFang mit der Vorgeschichte an. Maja und Dan wissen, wie lange sie befreundet sind. Der Satz steht nur für uns da, und das merkt man. Die Begrüßung kann auch weg, denn da will noch niemand etwas. Beginne beim ersten Satz, der jemanden etwas kostet.\n\n> „Du hast dich in Kiel beworben, ohne es mir zu sagen. Ich bin wirklich verletzt!“, rief Maja wütend.\n>\n> „Tut mir leid“, sagte Dan schuldbewusst. „Ich hatte Angst, dass du traurig wirst.“\n\nDas ist kürzer. Aber jedes Gefühl wird immer noch mit Etikett geliefert."
  },
  {
   "heading": "Durchgang 2: Versteck, was wehtut",
   "body": "Geh zurück zu den vier Fragen. Maja will, dass Dan es zugibt. Sie wirft es ihm nicht vor, denn dann könnte er sich entschuldigen, und sie müsste ihm verzeihen. Dan will den Nachmittag ohne dieses Gespräch überstehen.\n\nAlso kommt Maja von der Seite, mit einer Frage nach etwas Kleinem.\n\n> „Wie oft muss man bis Kiel umsteigen?“, sagte Maja.\n>\n> „Was?“\n>\n> „Von hier. Ich hab nachgesehen. Zweimal.“\n>\n> „Einmal“, sagte Dan. „Wenn man den frühen nimmt.“\n\nDamit hat Dan sich verraten. Er kennt den frühen Zug, also hat er die Fahrt schon geplant. Er gibt nichts zu. Er verbessert sie, und das ist das Geständnis.\n\nSo geht es in deiner eigenen Szene: Schreib den Satz auf, den deine Figur nicht sagen kann. Dann verbiete ihn. Lass die beiden über das nächstbeste kleine, praktische Ding reden: den Zug, den Abwasch, wer das Ladekabel hat. Das eigentliche Thema scheint durch."
  },
  {
   "heading": "Durchgang 3: Gib ihnen einen Ort und etwas in die Hand",
   "body": "Bis jetzt sind sie zwei Stimmen in einem weißen Raum. Ein Ort und ein Gegenstand geben ihnen etwas zu tun, während sie einander ausweichen. Nimm einen Gegenstand, der etwas von dem Gefühl tragen kann.\n\n> Dan kam mit zwei Tees zurück und stellte ihr einen hin.\n>\n> „Wie oft muss man bis Kiel umsteigen?“, sagte Maja.\n>\n> „Was?“\n>\n> „Von hier. Ich hab nachgesehen. Zweimal.“\n>\n> „Einmal“, sagte er. „Wenn man den frühen nimmt.“\n>\n> Sie nahm den Deckel von ihrem Tee und setzte ihn wieder drauf.\n>\n> „Ich wollte es dir sagen.“\n>\n> „Wann?“\n>\n> Er schob den Zucker über den Tisch. Sie nahm keinen Zucker mehr, seit sie dreizehn war.\n\nNiemand sagt verletzt, schuldig, Entschuldigung oder Freunde. Du merkst es trotzdem jedes Mal. Der Zucker tut zweierlei: Dan will nett sein, und er hat nicht bemerkt, dass auch sie sich verändert hat.\n\nDer Deckel ist eine Pause, die man sehen kann. Wenn du Stille willst, gib jemandes Händen etwas zu tun, statt „es war lange still“ zu schreiben. Eine Handlung genügt. Wenn zwischen allen Sätzen jemand nippt, seufzt und aus dem Fenster schaut, achtet man beim Lesen nur noch auf die Hände und hört nicht mehr zu."
  },
  {
   "heading": "Lass alle wie sie selbst klingen",
   "body": "Halte in einer deiner Szenen die Namen zu. Wenn du nicht erkennst, wer spricht, sind sich die Stimmen zu ähnlich.\n\nDialekt und Lieblingssprüche sind die schnelle Lösung, und sie nutzen sich schnell ab. Frag dich, wie sich jede Person verhält, wenn ihr eine Frage unangenehm ist. Hier sind drei Antworten auf „Kommst du heute Abend?“\n\n- **Jemand ist nervös:** „Sind da viele Leute? Ich hab nur morgen früh was. Also, nicht richtig früh.“\n- **Jemand ist stolz:** „Ich wollte sowieso in die Stadt.“\n- **Jemand hat sich entschieden:** „Nein.“\n\nKeine dieser Antworten brauchte einen Zusatz, damit du das Gefühl erkennst.\n\nUm eine Stimme zu testen, kopiere alle Sätze einer Figur auf eine Seite, ohne die der anderen. Lies sie laut von oben nach unten. Den Satz, der zu jemand anderem gehört, hörst du sofort, weil du darüber stolperst.\n\nWenn du gefunden hast, was eine Person tut, schreib es auf, damit sie es in Kapitel zehn immer noch tut. Im Story Atlas passt es unter **Stimme und Eigenheiten** auf der Seite der Figur."
  },
  {
   "heading": "Achte auf drei Fehler",
   "body": "**Sie erzählen einander, was beide wissen.**\n\n> „Wie du weißt, Mama, hat Papa uns vor zwei Jahren verlassen.“\n\nGib die Information jemandem, der darüber streitet. Menschen wiederholen tatsächlich Dinge, die beide wissen, wenn sie sich darüber in den Haaren liegen.\n\n> „Zwei Jahre, Mama. Du kannst seine Jacke vom Haken nehmen.“\n\nMan erfährt dasselbe und bekommt dazu eine Jacke, die seit zwei Jahren dort hängt.\n\n**Die Begleitsätze spielen Theater.**\n\n> „Ich gehe nicht mit“, fauchte sie wutentbrannt.\n\nIst der Satz stark, hört man das Fauchen. Ist er es nicht, rettet ihn auch „wutentbrannt“ nicht. Schreib „sagte“, denn das fällt beim Lesen kaum auf, oder streich den Begleitsatz und nimm eine Handlung.\n\n> „Ich gehe nicht mit.“ Sie setzte sich auf den Koffer.\n\n**Niemand sagt je etwas offen.** Wenn du gelernt hast, Dinge zu verstecken, willst du bald alles verstecken, und dann kommt keiner mehr mit. Ein offener Satz trifft am härtesten nach langem Schweigen. Der Kasten unten zeigt einen, den Austen sich für die Mitte ihres Buchs aufhebt. Heb dir deinen für den Moment auf, in dem jemand es nicht mehr zurückhalten kann."
  },
  {
   "heading": "Satzzeichen und Form im Dialog",
   "body": "- **Nach der Rede steht, wer spricht.** Kein Punkt in der Rede, Komma nach dem Anführungszeichen: „Mir geht’s gut“, sagte sie.\n- **Nach der Rede passiert etwas.** Punkt, denn die Handlung ist ein neuer Satz: „Mir geht’s gut.“ Sie schloss die Tür.\n- **Die Rede ist eine Frage.** Das Fragezeichen bleibt, und das Komma kommt trotzdem: „Geht’s dir gut?“, sagte sie.\n- **Der Begleitsatz steht mitten im Satz.** Zwei Kommas: „Mir geht’s gut“, sagte sie, „aber ich komme nicht mit.“\n- **Der Begleitsatz steht zwischen zwei Sätzen.** Punkt nach dem Begleitsatz: „Mir geht’s gut“, sagte sie. „Geh ohne mich.“\n- **Jemand wird unterbrochen.** Am Ende steht ein Strich: „Ich wollte doch nur –“\n- **Jemand spricht nicht weiter.** Am Ende stehen drei Punkte: „Ich wollte doch nur ...“\n- **Jemand anderes spricht.** Neuer Absatz, auch wenn der Satz nur ein Wort lang ist.\n\nDer häufigste Fehler ist ein Komma vor einer Handlung: „Mir geht’s gut“, sie schloss die Tür. Man kann nicht sprechen, indem man eine Tür schließt. Wenn sich das Wort nicht durch „sagte“ ersetzen lässt, gehört ein Punkt hin.\n\nViele deutsche Bücher nehmen statt „...“ die Zeichen »...«. Andere Sprachen haben ihre eigenen. Wähl eine Form und bleib in der ganzen Geschichte dabei."
  },
  {
   "heading": "Prüfe deine Szene und vergleiche sie mit dieser",
   "body": "Mach zuerst die Übung unten. Lies deine Szene dann laut. Jedes „Nein“ zeigt dir, an welchem Satz du arbeiten kannst.\n\n- Kannst du in je einem kurzen Satz sagen, was jede Person will?\n- Vermeidet es mindestens eine von ihnen, das zu sagen?\n- Ist jede Information für jemanden neu, oder wird darüber gestritten?\n- Erkennst du, wer spricht, wenn die Namen zugehalten sind?\n- Weißt du, wo sie sind und was sie in den Händen haben?\n- Ist beim letzten Satz etwas anders?\n- Hast du jeden Anfangssatz gestrichen, ohne den die Szene auskommt?\n\nHier ist eine mögliche Antwort auf die Übung.\n\n> „Du hättest ihn mit der Post schicken können.“\n>\n> „Der wäre verloren gegangen.“\n>\n> „Ich hab mir sowieso einen neuen machen lassen. Er klemmt.“\n>\n> „Du musst die Tür anheben. Anheben und dann drehen.“\n>\n> „Ich weiß, wie meine eigene Tür funktioniert.“\n>\n> „Klar.“ Er hielt ihr den Schlüssel hin. Sie nahm ihn nicht.\n>\n> „Hast du das gemacht? Die ganze Zeit? Sie angehoben?“\n>\n> „Seit März ungefähr.“\n\nEr will sich ein letztes Mal nützlich machen. Sie will, dass er schnell wieder geht. Neu ist, dass sie erfährt: Er hat sich still um etwas Kaputtes gekümmert, und sie hat nie davon gewusst. Die Szene sagt nicht, was die beiden füreinander waren. Die meisten werden es erraten.\n\nVeröffentliche jetzt deine Szene und stell eine Frage darunter: „Was glaubt ihr, wofür der Schlüssel war?“ Kommen Antworten, dann scheint das Verborgene durch. Kommen keine, gib noch einen Hinweis und frag noch einmal."
  }
 ],
 "example": {
  "title": "Stolz und Vorurteil",
  "author": "Jane Austen",
  "text": "„Vergeblich habe ich gekämpft. Es hilft nichts. Meine Gefühle lassen sich nicht unterdrücken. Sie müssen mir erlauben, Ihnen zu sagen, wie glühend ich Sie bewundere und liebe.“ Das sagt Darcy in Kapitel 34 zu Elizabeth. Bis dahin war er steif und unhöflich, also rechnet niemand im Buch damit, sie am wenigsten. Der Satz ist ganz offen. Er wirkt, weil Darcy ihn das halbe Buch lang zurückgehalten hat.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "Der Schlüssel",
  "text": "Jemand ist gekommen, um einen Schlüssel zurückzugeben. Die andere Person öffnet die Tür. Entscheide, wessen Schlüssel es war und warum er zurückkommt, aber schreib den Grund nicht in die Szene. Beantworte die vier Fragen aus Schritt 3, je eine Zeile. Schreib dann höchstens 12 Zeilen Rede. Niemand darf ein Gefühl benennen. Hör auf, sobald sich etwas verändert hat, auch wenn es klein ist. Vergleiche danach mit der Fassung in Schritt 10.",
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
  "title": "Dialoge schreiben: Beispiele, Satzzeichen und eine Übung",
  "description": "So schreibst du Dialoge, die echt klingen: eine Szene von Jane Austen Zeile für Zeile, eine flache Szene in drei Durchgängen, Satzzeichen und eine Übung.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Écrire un dialogue
select pg_temp.publish_guide_translation('writing-dialogue', 'fr', $json${
 "title": "Écrire un dialogue",
 "summary": "Une conversation célèbre démontée réplique par réplique, puis une scène plate réparée en trois passages.",
 "subtitle": "On dit rarement ce qu’on pense. Comment Jane Austen s’en sert, comment réparer une scène plate en trois passages et quelle ponctuation employer.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "Pour écrire un bon dialogue, réunis deux personnes qui veulent des choses différentes, et n’en laisse aucune le dire franchement. Chaque réplique essaie d’obtenir quelque chose. En face, on aide, on refuse, on esquive ou on change de sujet. À la dernière réplique, quelque chose a bougé entre elles.\n\nVoilà pourquoi copier de vraies conversations ne marche pas. Elles sont pleines de « salut, ça va ? », parce que personne n’y a encore besoin de rien. Dans une histoire, quelqu’un a toujours besoin de quelque chose.\n\nCe guide montre comment ça marche dans une scène célèbre, puis répare une scène faible avec la même méthode. Austen avait sa façon de faire. Emprunte ce qui te plaît, et après quelques scènes tu auras la tienne.",
 "steps": [
  {
   "heading": "Regarde comment ça marche : une femme, son mari et un riche voisin",
   "body": "Voici la première conversation d’[*Orgueil et Préjugés*](/s/pride-and-prejudice-6jefuv) de Jane Austen. Un jeune homme riche, Bingley, vient de louer la grande maison d’à côté. Mme Bennet a cinq filles à marier, elle veut donc que son mari aille se présenter. Elle ne le dit pas.\n\n- **« Mon cher monsieur Bennet, lui dit un jour sa femme, savez-vous que Netherfield Park est enfin loué ? »** Elle connaît déjà la réponse. La question est un appât : elle veut qu’il en demande plus.\n- **M. Bennet répondit que non.** Il ne mord pas. Austen ne lui donne même pas de guillemets, et la réponse paraît aussi plate qu’il le souhaite.\n- **« Eh bien, il l’est, reprit-elle, car Mme Long sort d’ici et m’a tout raconté. »** Deuxième essai. « Tout » l’invite à demander quoi.\n- **M. Bennet ne répondit rien.** Un silence compte comme une réplique. Celui-ci est un refus.\n- **« N’avez-vous pas envie de savoir qui l’a pris ? » s’écria sa femme avec impatience.** Il l’a poussée à poser la question directement. Elle a perdu un peu de terrain.\n- **« *Vous* avez envie de me le dire, et je ne vois pas d’objection à l’entendre. »** Il dit tout haut ce qu’elle cachait, et il s’amuse. C’est la plaisanterie, et elle te montre aussi le couple.\n\nIl lui faut une page entière pour arriver à ce qu’elle voulait depuis le début : « il faut donc que vous lui rendiez visite dès son arrivée. » Il répond : « Je n’en vois pas la nécessité. »"
  },
  {
   "heading": "Vois ce que la scène a fait",
   "body": "Un dialogue a trois tâches dans une histoire, et cette scène les accomplit en même temps.\n\n- **Il montre ce que chaque personne veut.** Tu le sais, alors qu’aucune des deux ne l’explique.\n- **Il montre ce que ces deux-là sont l’un pour l’autre.** Rien ne décrit le mariage. Tu l’as compris en voyant qui demande, qui esquive et qui se tait.\n- **Il fait bouger quelque chose.** Au début, elle fait des allusions. À la fin, elle a demandé clairement, et il a dit non.\n\nSi une conversation de ton histoire ne fait rien de tout ça, on peut la sauter. Si elle fait une chose, cherches-en une deuxième.\n\nVoici le meilleur. Au début du chapitre suivant, Austen nous apprend que M. Bennet « avait toujours eu l’intention d’aller le voir ». Il allait dire oui depuis le début. Il a fait durer la dispute parce qu’il s’amusait. Relis ses répliques, et chacune d’elles change."
  },
  {
   "heading": "Réponds à quatre questions avant d’écrire",
   "body": "La plupart des dialogues plats le sont parce qu’on les a commencés avant de savoir ce que les personnages voulaient. Deux minutes de notes suffisent en général. Si tu préfères écrire d’abord et comprendre après, fais-le, et ressors les questions quand la scène devient plate.\n\n1. Que veut obtenir la première personne de l’autre ?\n2. Pourquoi ne le dit-elle pas franchement ?\n3. Que veut la deuxième personne à la place ?\n4. Qu’est-ce qui est différent à la dernière réplique ?\n\nPour la scène d’Austen, les notes donnent ceci.\n\n1. Mme Bennet veut que son mari rende visite à Bingley.\n2. Elle sait qu’il va se moquer d’elle.\n3. M. Bennet veut s’amuser.\n4. Elle a dû demander clairement, et il a dit non.\n\nLa deuxième question compte le plus. La raison pour laquelle on ne peut pas dire une chose est souvent plus intéressante que la chose elle-même.\n\nRegarde aussi la troisième. Dans une conversation, on répond rarement à la question posée. On répond à ce qui nous inquiète.\n\nGarde les notes à côté du chapitre. Sur {{productName}}, elles ont leur place sous **Plan de ce chapitre**, visible par toi seulement."
  },
  {
   "heading": "Répare une scène faible, passage 1 : coupe ce que les deux savent",
   "body": "Maya a découvert que Dan a postulé dans une université très loin sans le lui dire. Ils sont amis depuis leurs six ans. Voici un premier jet. Presque tout le monde a écrit quelque chose de ce genre.\n\n> « Salut, Dan », dit Maya.\n>\n> « Salut, Maya. Comment ça va ? » demanda Dan.\n>\n> « Ça va. Comme tu le sais, on est meilleurs amis depuis nos six ans, et on a toujours dit qu’on irait à la fac ensemble. »\n>\n> « Oui, on l’a dit », reconnut Dan.\n>\n> « Mais j’ai découvert que tu avais postulé à Strasbourg sans me le dire, et je suis vraiment blessée ! » s’exclama Maya avec colère.\n>\n> « Je suis désolé, dit Dan d’un air coupable. J’avais peur de te faire de la peine. »\n\nTout est clair, et il ne reste rien à faire en lisant. On nous donne le passé, la nouvelle, les deux émotions et la raison. Puis il s’excuse et c’est fini.\n\nCommence par le passé. Maya et Dan savent depuis quand ils sont amis. Cette réplique est là pour nous, et ça se voit. Les bonjours peuvent partir aussi, car personne n’y veut encore rien. Commence à la première réplique qui coûte quelque chose à quelqu’un.\n\n> « Tu as postulé à Strasbourg sans me le dire. Je suis vraiment blessée ! » s’exclama Maya avec colère.\n>\n> « Je suis désolé, dit Dan d’un air coupable. J’avais peur de te faire de la peine. »\n\nC’est plus court. Mais chaque émotion arrive encore avec son étiquette."
  },
  {
   "heading": "Passage 2 : cache ce qui fait mal",
   "body": "Reviens aux quatre questions. Maya veut que Dan avoue. Elle ne va pas l’accuser, parce qu’il pourrait s’excuser et qu’elle devrait lui pardonner. Dan veut traverser l’après-midi sans cette conversation.\n\nMaya arrive donc de côté, avec une question sur une petite chose.\n\n> « Il faut combien de trains pour aller à Strasbourg ? » dit Maya.\n>\n> « Quoi ? »\n>\n> « D’ici. J’ai regardé. Trois. »\n>\n> « Deux, dit Dan. Si on prend le premier du matin. »\n\nDan vient de se trahir. Il connaît le train du matin, donc il a déjà préparé le voyage. Il n’avoue rien. Il la corrige, et c’est ça, l’aveu.\n\nPour le faire dans ta scène, note la phrase que ton personnage ne peut pas dire. Puis interdis-la. Fais-les parler de la petite chose pratique la plus proche : le train, la vaisselle, qui a le chargeur. Le vrai sujet se verra au travers."
  },
  {
   "heading": "Passage 3 : donne-leur un lieu et quelque chose à tenir",
   "body": "Pour l’instant, ce sont deux voix dans une pièce blanche. Un lieu et un objet leur donnent de quoi s’occuper pendant qu’ils s’évitent. Choisis un objet capable de porter une part de l’émotion.\n\n> Dan revint avec deux thés et en posa un devant elle.\n>\n> « Il faut combien de trains pour aller à Strasbourg ? » dit Maya.\n>\n> « Quoi ? »\n>\n> « D’ici. J’ai regardé. Trois. »\n>\n> « Deux, dit-il. Si on prend le premier du matin. »\n>\n> Elle ôta le couvercle de son thé et le remit.\n>\n> « J’allais te le dire. »\n>\n> « Quand ? »\n>\n> Il poussa le sucre vers elle. Elle n’en prenait plus depuis ses treize ans.\n\nPersonne ne dit blessée, coupable, désolé ou ami. Tu comprends tout quand même. Le sucre fait deux choses : Dan essaie d’être gentil, et il n’a pas remarqué qu’elle aussi avait changé.\n\nLe couvercle est une pause qu’on peut voir. Quand tu veux un silence, donne du travail aux mains de quelqu’un au lieu d’écrire « il y eut un long silence ». Un geste suffit. Si l’on sirote, soupire et regarde par la fenêtre entre toutes les répliques, on se met à regarder les mains et on n’écoute plus."
  },
  {
   "heading": "Donne à chaque personne sa propre voix",
   "body": "Cache les noms dans une de tes scènes. Si tu ne sais plus qui parle, les voix se ressemblent trop.\n\nLes accents et les tics de langage sont la solution rapide, et ils lassent vite. Demande-toi comment chaque personne se conduit quand une question la gêne. Voici trois réponses à « Tu viens ce soir ? »\n\n- **Quelqu’un d’anxieux :** « Il y aura du monde ? C’est juste que j’ai un truc tôt demain. Enfin, pas hyper tôt. »\n- **Quelqu’un de fier :** « De toute façon, je devais aller en ville. »\n- **Quelqu’un de décidé :** « Non. »\n\nAucune de ces réponses n’avait besoin d’un commentaire pour qu’on sente l’émotion.\n\nPour tester une voix, copie sur une page toutes les répliques d’un personnage, sans celles des autres. Lis-les à voix haute, de haut en bas. Tu entendras celle qui appartient à quelqu’un d’autre, parce que tu buteras dessus.\n\nQuand tu as trouvé ce que fait une personne, note-le pour qu’elle le fasse encore au chapitre dix. Dans le Story Atlas, ça va sous **Voix et manières**, sur la page du personnage."
  },
  {
   "heading": "Évite trois erreurs",
   "body": "**Ils se racontent ce qu’ils savent déjà.**\n\n> « Comme tu le sais, maman, papa nous a quittées il y a deux ans. »\n\nDonne l’information à quelqu’un qui se dispute à ce sujet. On répète vraiment des choses connues des deux quand on se bat à cause d’elles.\n\n> « Deux ans, maman. Tu peux décrocher son manteau. »\n\nOn apprend la même chose, avec en plus un manteau suspendu là depuis deux ans.\n\n**Les verbes jouent la comédie.**\n\n> « Je n’irai pas », cracha-t-elle furieusement.\n\nSi la réplique est forte, on entend la colère. Sinon, « furieusement » ne la sauvera pas. Écris « dit », car on le remarque à peine, ou supprime l’incise et mets un geste.\n\n> « Je n’irai pas. » Elle s’assit sur la valise.\n\n**Personne ne dit jamais rien franchement.** Quand on a appris à cacher, on a envie de tout cacher, et on perd son public. Une réplique franche frappe plus fort après un long silence. L’encadré ci-dessous en montre une qu’Austen garde pour le milieu de son livre. Garde la tienne pour le moment où quelqu’un n’arrive plus à se retenir."
  },
  {
   "heading": "Présenter et ponctuer un dialogue",
   "body": "- **Après la réplique, on dit qui parle.** Virgule après le guillemet et minuscule : « Ça va », dit-elle.\n- **Après la réplique, il se passe quelque chose.** Point, car le geste est une nouvelle phrase : « Ça va. » Elle ferma la porte.\n- **La réplique est une question.** Garde le point d’interrogation, et la minuscule aussi : « Ça va ? » dit-elle.\n- **L’incise coupe une phrase.** Deux virgules, sans fermer les guillemets : « Ça va, dit-elle, mais je ne viens pas. »\n- **L’incise sépare deux phrases.** Un point après l’incise : « Ça va, dit-elle. Pars sans moi. »\n- **Quelqu’un se fait couper la parole.** Termine par un tiret : « Je voulais juste — »\n- **Quelqu’un ne finit pas sa phrase.** Termine par trois points : « Je voulais juste... »\n- **Quelqu’un d’autre parle.** Va à la ligne, même pour un seul mot.\n\nL’erreur la plus fréquente est une virgule avant un geste : « Ça va », elle ferma la porte. On ne parle pas en fermant une porte. Si tu ne peux pas remplacer le verbe par « dit », mets un point.\n\nBeaucoup de romans français commencent chaque réplique par un tiret, sans guillemets : — Ça va, dit-elle. D’autres langues ont leurs propres signes. Choisis une façon de faire et garde-la dans toute l’histoire."
  },
  {
   "heading": "Vérifie ta scène, puis compare-la avec celle-ci",
   "body": "Fais d’abord l’exercice plus bas. Puis lis ta scène à voix haute. Chaque « non » t’indique quelle réplique travailler.\n\n- Peux-tu dire ce que veut chaque personne, en une phrase courte ?\n- L’une des deux au moins évite-t-elle de le dire ?\n- Chaque information est-elle nouvelle pour quelqu’un, ou un sujet de dispute ?\n- En cachant les noms, sait-on qui parle ?\n- Sais-tu où elles sont et ce qu’elles ont dans les mains ?\n- Quelque chose est-il différent à la dernière réplique ?\n- As-tu coupé toutes les premières répliques dont la scène peut se passer ?\n\nVoici une réponse possible à l’exercice.\n\n> « Tu aurais pu l’envoyer par la poste. »\n>\n> « Elle se serait perdue. »\n>\n> « J’en ai fait refaire une, de toute façon. Elle coince. »\n>\n> « Il faut soulever la porte. Tu soulèves, puis tu tournes. »\n>\n> « Je sais comment marche ma propre porte. »\n>\n> « D’accord. » Il tendit la clé. Elle ne la prit pas.\n>\n> « C’est ça que tu faisais ? Tout ce temps ? Tu la soulevais ? »\n>\n> « Depuis mars, à peu près. »\n\nIl veut être utile une dernière fois. Elle veut qu’il parte vite. Ce qui change, c’est qu’elle apprend qu’il s’occupait sans rien dire d’une chose cassée, et qu’elle ne l’avait jamais su. La scène ne dit pas ce qu’ils étaient l’un pour l’autre. Presque tout le monde le devinera.\n\nPublie maintenant la tienne et pose une question dessous : « À votre avis, cette clé ouvrait quoi ? » Si l’on sait répondre, la partie cachée se voit. Sinon, donne un indice de plus et repose la question."
  }
 ],
 "example": {
  "title": "Orgueil et Préjugés",
  "author": "Jane Austen",
  "text": "« En vain ai-je lutté. Rien n’y fait. Mes sentiments ne se laissent pas étouffer. Permettez-moi de vous dire avec quelle ardeur je vous admire et je vous aime. » Darcy dit cela à Elizabeth au chapitre 34. Jusque-là, il a été raide et impoli, si bien que personne dans le livre ne s’y attend, elle encore moins. La réplique est toute franche. Elle marche parce qu’il l’a retenue pendant la moitié du livre.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "La clé",
  "text": "Quelqu’un vient rendre une clé. L’autre personne ouvre la porte. Décide à qui était la clé et pourquoi elle revient, mais ne mets pas la raison dans la scène. Réponds aux quatre questions de l’étape 3, une ligne chacune. Puis écris 12 répliques au plus. Personne n’a le droit de nommer une émotion. Arrête-toi quand quelque chose a changé, même une petite chose. Quand tu as fini, compare avec la version de l’étape 10.",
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
  "title": "Écrire un dialogue : exemples, ponctuation, exercice",
  "description": "Écrire un dialogue qui sonne vrai : une scène de Jane Austen expliquée réplique par réplique, une scène plate réparée, la ponctuation et un exercice.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo escribir diálogos
select pg_temp.publish_guide_translation('writing-dialogue', 'es', $json${
 "title": "Cómo escribir diálogos",
 "summary": "Mira una conversación famosa desmontada línea por línea y arregla después una escena plana en tres pasadas.",
 "subtitle": "La gente rara vez dice lo que piensa. Mira cómo lo aprovecha Jane Austen, arregla una escena plana en tres pasadas y puntúa bien los diálogos.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "Para escribir un buen diálogo, junta a dos personas que quieren cosas distintas y no dejes que ninguna lo diga con claridad. Cada línea es un intento de conseguir algo. La otra persona ayuda, se niega, esquiva o cambia de tema. En la última línea, algo entre las dos se ha movido.\n\nPor eso no funciona copiar conversaciones reales. Están llenas de “hola, ¿qué tal?”, porque ahí nadie necesita nada todavía. En una historia siempre hay alguien que necesita algo.\n\nEsta guía muestra cómo funciona en una escena famosa y luego usa el mismo método para arreglar una floja. Austen tenía su manera. Toma prestado lo que te guste y, después de unas cuantas escenas, tendrás la tuya.",
 "steps": [
  {
   "heading": "Mira cómo funciona: una esposa, un marido y un vecino rico",
   "body": "Esta es la primera conversación de [*Orgullo y prejuicio*](/s/pride-and-prejudice-6jefuv), de Jane Austen. Un joven rico llamado Bingley ha alquilado la casa grande de al lado. La señora Bennet tiene cinco hijas por casar, así que quiere que su marido vaya a presentarse. No lo dice.\n\n- **“Mi querido señor Bennet”, le dijo un día su esposa, “¿has oído que por fin han alquilado Netherfield Park?”.** Ella ya sabe la respuesta. La pregunta es un anzuelo: quiere que él pida más.\n- **El señor Bennet respondió que no.** No pica. Austen ni siquiera le da comillas, y la respuesta suena tan seca como él pretende.\n- **“Pues sí”, replicó ella, “porque la señora Long acaba de estar aquí y me lo ha contado todo”.** Segundo intento. “Todo” lo invita a preguntar qué es ese todo.\n- **El señor Bennet no contestó.** El silencio cuenta como una línea. Este es una negativa.\n- **“¿No quieres saber quién la ha alquilado?”, exclamó su mujer, impaciente.** Él la ha empujado a preguntar directamente. Ella ha perdido un poco de terreno.\n- **“*Tú* quieres contármelo, y yo no tengo inconveniente en oírlo”.** Dice en voz alta lo que ella escondía, y lo disfruta. Ese es el chiste, y además te muestra el matrimonio.\n\nElla tarda una página entera en llegar a lo que quería desde el principio: “por eso tienes que visitarlo en cuanto llegue”. Él responde: “No veo motivo para ello”."
  },
  {
   "heading": "Fíjate en lo que hizo la escena",
   "body": "El diálogo tiene tres tareas en una historia, y esta escena las cumple todas a la vez.\n\n- **Muestra lo que quiere cada uno.** Lo sabes, aunque ninguno de los dos lo explique.\n- **Muestra qué son el uno para el otro.** Nadie describe el matrimonio. Lo dedujiste viendo quién pregunta, quién esquiva y quién se calla.\n- **Mueve algo.** Al principio ella insinúa. Al final se lo ha pedido sin rodeos y él ha dicho que no.\n\nSi una conversación de tu historia no hace ninguna de las tres cosas, se puede saltar. Si hace una, busca una segunda.\n\nAhora viene lo mejor. Al principio del capítulo siguiente, Austen nos cuenta que el señor Bennet “siempre había tenido intención de visitarlo”. Iba a decir que sí desde el principio. Alargó la discusión porque se estaba divirtiendo. Vuelve a leer sus líneas y todas cambian."
  },
  {
   "heading": "Responde a cuatro preguntas antes de escribir",
   "body": "Casi todos los diálogos planos lo son porque alguien empezó a teclear antes de saber qué querían los personajes. Dos minutos de notas suelen arreglarlo. Si prefieres escribir primero y descubrirlo después, hazlo así, y saca las preguntas cuando la escena se quede plana.\n\n1. ¿Qué quiere la primera persona de la otra?\n2. ¿Por qué no lo dice directamente?\n3. ¿Qué quiere, en cambio, la segunda persona?\n4. ¿Qué es distinto en la última línea?\n\nPara la escena de Austen, las notas quedan así.\n\n1. La señora Bennet quiere que su marido visite a Bingley.\n2. Sabe que él se va a burlar de ella.\n3. El señor Bennet quiere divertirse.\n4. Ella ha tenido que pedírselo sin rodeos y él ha dicho que no.\n\nLa segunda pregunta es la que más importa. La razón por la que alguien no puede decir algo suele ser más interesante que ese algo.\n\nMira también la tercera. En una conversación, casi nadie responde a la pregunta que le hicieron. Responde a lo que le preocupa.\n\nTen las notas junto al capítulo. En {{productName}} caben en **Plan de este capítulo**, que solo puedes ver tú."
  },
  {
   "heading": "Arregla una escena floja, pasada 1: quita lo que los dos saben",
   "body": "Maya ha descubierto que Dan ha solicitado plaza en una universidad muy lejana y no se lo ha dicho. Son amigos desde los seis años. Este es un primer borrador. Casi todo el mundo ha escrito algo parecido.\n\n> —Hola, Dan —dijo Maya.\n>\n> —Hola, Maya. ¿Cómo estás? —preguntó Dan.\n>\n> —Bien. Como sabes, somos muy amigos desde los seis años, y siempre dijimos que iríamos juntos a la universidad.\n>\n> —Sí, eso dijimos —asintió Dan.\n>\n> —¡Pero he descubierto que has pedido plaza en Salamanca sin decírmelo, y estoy muy dolida! —exclamó Maya con enfado.\n>\n> —Lo siento —dijo Dan con aire culpable—. Tenía miedo de que te pusieras triste.\n\nTodo está claro, y a quien lee no le queda nada por hacer. Nos cuentan el pasado, la noticia, los dos sentimientos y la razón. Luego él pide perdón y se acabó.\n\nEmpieza por el pasado. Maya y Dan saben cuánto tiempo hace que son amigos. Esa línea está ahí para nosotros, y se nota. Los saludos también sobran, porque ahí nadie quiere nada todavía. Empieza en la primera línea que le cuesta algo a alguien.\n\n> —Has pedido plaza en Salamanca sin decírmelo. ¡Estoy muy dolida! —exclamó Maya con enfado.\n>\n> —Lo siento —dijo Dan con aire culpable—. Tenía miedo de que te pusieras triste.\n\nEs más corto. Aun así, cada sentimiento sigue llegando con su etiqueta."
  },
  {
   "heading": "Pasada 2: esconde lo que duele",
   "body": "Vuelve a las cuatro preguntas. Maya quiere que Dan lo admita. No piensa acusarlo, porque entonces él podría pedir perdón y ella tendría que perdonarlo. Dan quiere pasar la tarde sin tener esta conversación.\n\nAsí que Maya llega de lado, con una pregunta sobre algo pequeño.\n\n> —¿Cuántos trenes hay que tomar para ir a Salamanca? —dijo Maya.\n>\n> —¿Qué?\n>\n> —Desde aquí. Lo miré. Son tres.\n>\n> —Dos —dijo Dan—. Si tomas el primero de la mañana.\n\nDan acaba de delatarse. Conoce el tren de la mañana, así que ya ha planeado el viaje. No admite nada. La corrige, y esa es la confesión.\n\nPara hacerlo en tu propia escena, escribe la frase que tu personaje no puede decir. Luego prohíbela. Deja que hablen de la cosa pequeña y práctica que tengan más cerca: el tren, los platos, quién tiene el cargador. El tema de verdad se verá debajo."
  },
  {
   "heading": "Pasada 3: ponlos en un lugar y dales algo que tocar",
   "body": "Por ahora son dos voces en una habitación blanca. Un lugar y un objeto les dan algo que hacer mientras se evitan. Elige un objeto que pueda cargar con parte del sentimiento.\n\n> Dan volvió con dos tés y le puso uno delante.\n>\n> —¿Cuántos trenes hay que tomar para ir a Salamanca? —dijo Maya.\n>\n> —¿Qué?\n>\n> —Desde aquí. Lo miré. Son tres.\n>\n> —Dos —dijo él—. Si tomas el primero de la mañana.\n>\n> Ella le quitó la tapa al té y se la volvió a poner.\n>\n> —Te lo iba a decir.\n>\n> —¿Cuándo?\n>\n> Él empujó el azúcar por la mesa. Ella no tomaba azúcar desde los trece años.\n\nNadie dice dolida, culpable, perdón ni amigos. Tú lo sabes todo de todas formas. El azúcar hace dos cosas: él intenta ser amable y no se ha dado cuenta de que ella también ha cambiado.\n\nLa tapa es una pausa que se ve. Cuando quieras un silencio, dales un trabajo a las manos de alguien en vez de escribir “hubo un largo silencio”. Con una acción basta. Si alguien bebe, suspira y mira por la ventana entre todas las líneas, acabamos mirando las manos y dejamos de escuchar."
  },
  {
   "heading": "Haz que cada persona suene a sí misma",
   "body": "Tapa los nombres en una de tus escenas. Si no sabes quién habla, las voces se parecen demasiado.\n\nLos acentos y las muletillas son el arreglo rápido, y cansan pronto. Pregúntate cómo se comporta cada persona cuando una pregunta la incomoda. Aquí hay tres respuestas a “¿Vienes esta noche?”.\n\n- **Alguien con nervios:** “¿Va mucha gente? Es que mañana tengo una cosa temprano. Bueno, tampoco tan temprano”.\n- **Alguien con orgullo:** “De todas formas iba a pasar por el centro”.\n- **Alguien que ya ha decidido:** “No”.\n\nA ninguna le hizo falta una acotación para que supieras cómo se siente.\n\nPara probar una voz, copia en una página todas las líneas de un personaje, sin las de nadie más. Léelas en voz alta de arriba abajo. Oirás la línea que pertenece a otra persona, porque tropezarás con ella.\n\nCuando encuentres lo que hace una persona, apúntalo para que lo siga haciendo en el capítulo diez. En el Story Atlas cabe en **Voz y gestos**, en la página del personaje."
  },
  {
   "heading": "Cuidado con tres errores",
   "body": "**Se cuentan cosas que los dos ya saben.**\n\n> —Como sabes, mamá, papá nos dejó hace dos años.\n\nDale el dato a alguien que vaya a discutir por él. La gente sí repite cosas que ambos saben cuando se está peleando por ellas.\n\n> —Dos años, mamá. Ya puedes quitar su abrigo del gancho.\n\nRecibimos la misma información y, además, un abrigo que lleva dos años ahí colgado.\n\n**Las acotaciones hacen teatro.**\n\n> —No voy —espetó ella, furiosa.\n\nSi la línea es fuerte, el enfado se oye. Si no lo es, “furiosa” no la va a salvar. Usa “dijo”, porque casi no se nota, o quita la acotación y pon una acción.\n\n> —No voy. —Se sentó encima de la maleta.\n\n**Nadie dice nunca nada claro.** Cuando aprendes a esconder cosas, dan ganas de esconderlo todo, y entonces quien lee se pierde. Una línea clara golpea más después de un largo silencio. El recuadro de abajo muestra una que Austen guarda para la mitad de su libro. Guarda la tuya para el momento en que alguien ya no pueda callarse."
  },
  {
   "heading": "Cómo presentar y puntuar los diálogos",
   "body": "- **Después de hablar se dice quién habla.** Raya pegada al verbo, minúscula y sin punto antes: —Estoy bien —dijo ella.\n- **Después de hablar ocurre algo.** Punto, raya y mayúscula, porque la acción es otra frase: —Estoy bien. —Cerró la puerta.\n- **Lo que se dice es una pregunta.** Se mantiene el signo y sigue la minúscula: —¿Estás bien? —dijo ella.\n- **El inciso parte una frase.** La coma va después de la segunda raya: —Estoy bien —dijo ella—, pero no voy.\n- **El inciso separa dos frases.** El punto va después de la segunda raya: —Estoy bien —dijo ella—. Vete sin mí.\n- **Alguien interrumpe.** Puntos suspensivos, y la otra persona corta en la línea siguiente: —Yo solo quería...\n- **Alguien se queda sin palabras.** Puntos suspensivos y una acción: —Yo solo quería... —Miró al suelo.\n- **Habla otra persona.** Empieza un párrafo nuevo, aunque la línea tenga una sola palabra.\n\nEl error más frecuente es tratar una acción como si fuera “dijo”: —Estoy bien —cerró la puerta. Nadie puede hablar cerrando una puerta. Si no puedes cambiar el verbo por “dijo”, pon un punto y una mayúscula.\n\nLa raya (—) es más larga que el guion (-). En español casi todas las novelas usan la raya, y otras lenguas tienen sus propios signos. Elige un estilo y mantenlo en toda la historia."
  },
  {
   "heading": "Revisa tu escena y compárala con esta",
   "body": "Haz primero el ejercicio de abajo. Después lee tu escena en voz alta. Cada “no” te muestra qué línea trabajar.\n\n- ¿Puedes decir qué quiere cada persona, con una frase corta?\n- ¿Al menos una de las dos evita decirlo?\n- ¿Cada dato es nuevo para alguien, o es motivo de pelea?\n- Con los nombres tapados, ¿se sabe quién habla?\n- ¿Sabes dónde están y qué tienen en las manos?\n- ¿Hay algo distinto en la última línea?\n- ¿Has quitado todas las primeras líneas de las que la escena puede prescindir?\n\nEsta es una respuesta posible al ejercicio.\n\n> —Podrías haberla enviado por correo.\n>\n> —Se habría perdido.\n>\n> —De todos modos mandé hacer otra. Se atasca.\n>\n> —Hay que levantar la puerta. La levantas y luego giras.\n>\n> —Sé cómo funciona mi propia puerta.\n>\n> —Claro. —Él le tendió la llave. Ella no la tomó.\n>\n> —¿Eso es lo que hacías? ¿Todo este tiempo? ¿Levantarla?\n>\n> —Desde marzo, más o menos.\n\nÉl quiere ser útil una última vez. Ella quiere que se vaya pronto. Lo que cambia es que ella descubre que él llevaba meses ocupándose en silencio de algo roto, y que nunca lo supo. La escena no dice qué eran el uno para el otro. Casi todo el mundo lo adivinará.\n\nAhora publica la tuya y haz una pregunta debajo: “¿Para qué creen que era la llave?”. Si saben responder, la parte escondida se ve. Si no, da una pista más y vuelve a preguntar."
  }
 ],
 "example": {
  "title": "Orgullo y prejuicio",
  "author": "Jane Austen",
  "text": "“En vano he luchado. No sirve de nada. Mis sentimientos no se dejan reprimir. Permítame decirle con qué ardor la admiro y la amo”. Darcy se lo dice a Elizabeth en el capítulo 34. Hasta entonces ha sido estirado y grosero, así que nadie en el libro se lo espera, y ella menos que nadie. La línea es del todo clara. Funciona porque él se la ha callado durante medio libro.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "La llave",
  "text": "Alguien ha venido a devolver una llave. La otra persona abre la puerta. Decide de quién era la llave y por qué vuelve, pero no pongas la razón en la escena. Responde a las cuatro preguntas del paso 3, una línea para cada una. Luego escribe 12 líneas de diálogo como máximo. Nadie puede nombrar un sentimiento. Para cuando algo haya cambiado, aunque sea pequeño. Al terminar, compárala con la versión del paso 10.",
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
  "title": "Cómo escribir diálogos: ejemplos, puntuación y ejercicio",
  "description": "Cómo escribir diálogos que suenen reales: una escena de Jane Austen línea por línea, una escena plana arreglada, el uso de la raya y un ejercicio.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come scrivere un dialogo
select pg_temp.publish_guide_translation('writing-dialogue', 'it', $json${
 "title": "Come scrivere un dialogo",
 "summary": "Guarda una conversazione famosa smontata battuta per battuta, poi sistema una scena piatta in tre passaggi.",
 "subtitle": "Raramente si dice quello che si pensa. Come lo sfrutta Jane Austen, come sistemare una scena piatta in tre passaggi e come usare la punteggiatura.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "Per scrivere un buon dialogo metti insieme due persone che vogliono cose diverse, e non lasciare che nessuna delle due lo dica chiaramente. Ogni battuta è un tentativo di ottenere qualcosa. L’altra persona aiuta, rifiuta, schiva o cambia argomento. All’ultima battuta, tra loro qualcosa si è mosso.\n\nEcco perché copiare le conversazioni vere non funziona. Sono piene di “ciao, come va”, perché lì nessuno ha ancora bisogno di niente. In una storia qualcuno ne ha sempre bisogno.\n\nQuesta guida mostra come funziona in una scena famosa, poi usa lo stesso metodo per sistemarne una debole. Austen aveva il suo modo. Prendi in prestito quello che ti piace, e dopo qualche scena avrai il tuo.",
 "steps": [
  {
   "heading": "Guarda come funziona: una moglie, un marito e un vicino ricco",
   "body": "Questa è la prima conversazione di [*Orgoglio e pregiudizio*](/s/pride-and-prejudice-6jefuv) di Jane Austen. Un giovane ricco di nome Bingley ha preso in affitto la grande casa vicina. La signora Bennet ha cinque figlie da sposare, quindi vuole che il marito vada a presentarsi. Non lo dice.\n\n- **“Mio caro signor Bennet”, gli disse un giorno la moglie, “hai sentito che Netherfield Park è stato finalmente affittato?”** Lei sa già la risposta. La domanda è un’esca: vuole che lui chieda di più.\n- **Il signor Bennet rispose di no.** Non abbocca. Austen non gli concede neanche le virgolette, così la risposta suona piatta proprio come vuole lui.\n- **“Eppure è così”, replicò lei, “perché la signora Long è appena stata qui e mi ha raccontato tutto.”** Secondo tentativo. “Tutto” lo invita a chiedere che cosa.\n- **Il signor Bennet non rispose.** Il silenzio vale come una battuta. Questo è un rifiuto.\n- **“Non vuoi sapere chi l’ha preso?” esclamò la moglie, impaziente.** Lui l’ha spinta a chiedere direttamente. Lei ha perso un po’ di terreno.\n- **“*Tu* vuoi dirmelo, e io non ho niente in contrario ad ascoltare.”** Dice ad alta voce ciò che lei nascondeva, e si diverte. La battuta comica è questa, e ti mostra anche il matrimonio.\n\nA lei serve una pagina intera per arrivare a ciò che voleva dall’inizio: “perciò devi andare a trovarlo appena arriva.” Lui risponde: “Non ne vedo il motivo.”"
  },
  {
   "heading": "Osserva che cosa ha fatto la scena",
   "body": "In una storia il dialogo ha tre compiti, e questa scena li svolge tutti insieme.\n\n- **Mostra che cosa vuole ognuno.** Lo sai, anche se nessuno dei due lo spiega.\n- **Mostra che cosa sono l’uno per l’altra.** Nessuno descrive il matrimonio. L’hai capito da chi chiede, chi schiva e chi tace.\n- **Muove qualcosa.** All’inizio lei allude. Alla fine gliel’ha chiesto apertamente, e lui ha detto no.\n\nSe una conversazione nella tua storia non fa nessuna delle tre cose, chi legge può saltarla. Se ne fa una, cercane una seconda.\n\nOra viene il bello. All’inizio del capitolo seguente, Austen ci dice che il signor Bennet “aveva sempre avuto intenzione di andarlo a trovare”. Avrebbe detto sì fin dal principio. Ha tirato avanti la discussione perché si divertiva. Rileggi le sue battute, e cambiano tutte."
  },
  {
   "heading": "Rispondi a quattro domande prima di scrivere",
   "body": "Quasi tutti i dialoghi piatti lo sono perché si è cominciato a scrivere prima di sapere che cosa volevano i personaggi. Di solito bastano due minuti di appunti. Se preferisci scrivere prima e scoprirlo dopo, fai così, e tira fuori le domande quando la scena si appiattisce.\n\n1. Che cosa vuole la prima persona dall’altra?\n2. Perché non lo dice chiaramente?\n3. Che cosa vuole invece la seconda persona?\n4. Che cosa è diverso all’ultima battuta?\n\nPer la scena di Austen, gli appunti sono questi.\n\n1. La signora Bennet vuole che il marito vada a trovare Bingley.\n2. Sa che lui la prenderà in giro.\n3. Il signor Bennet vuole divertirsi.\n4. Lei ha dovuto chiederglielo apertamente, e lui ha detto no.\n\nLa seconda domanda conta più di tutte. Il motivo per cui qualcuno non può dire una cosa è di solito più interessante della cosa stessa.\n\nGuarda anche la terza. In una conversazione raramente si risponde alla domanda ricevuta. Si risponde a ciò che preoccupa.\n\nTieni gli appunti accanto al capitolo. Su {{productName}} trovano posto sotto **Piano di questo capitolo**, che puoi vedere solo tu."
  },
  {
   "heading": "Sistema una scena debole, passaggio 1: taglia ciò che entrambi sanno",
   "body": "Maya ha scoperto che Dan ha fatto domanda in un’università lontana senza dirglielo. Sono amici da quando avevano sei anni. Ecco una prima stesura. Quasi tutti ne abbiamo scritta una simile.\n\n> “Ciao, Dan”, disse Maya.\n>\n> “Ciao, Maya. Come stai?” chiese Dan.\n>\n> “Bene. Come sai, siamo migliori amici da quando avevamo sei anni, e abbiamo sempre detto che saremmo andati insieme all’università.”\n>\n> “Sì, l’abbiamo detto”, ammise Dan.\n>\n> “Ma ho scoperto che hai fatto domanda a Trieste senza dirmelo, e sono davvero ferita!” esclamò Maya con rabbia.\n>\n> “Mi dispiace”, disse Dan con aria colpevole. “Avevo paura che ci restassi male.”\n\nÈ tutto chiaro, e a chi legge non resta niente da fare. Ci vengono dati il passato, la notizia, le due emozioni e il motivo. Poi lui chiede scusa ed è finita.\n\nComincia dal passato. Maya e Dan sanno da quanto sono amici. Quella battuta è lì per noi, e si nota. Anche i saluti possono sparire, perché lì nessuno vuole ancora niente. Comincia dalla prima battuta che costa qualcosa a qualcuno.\n\n> “Hai fatto domanda a Trieste senza dirmelo. Sono davvero ferita!” esclamò Maya con rabbia.\n>\n> “Mi dispiace”, disse Dan con aria colpevole. “Avevo paura che ci restassi male.”\n\nÈ più breve. Ma ogni emozione arriva ancora con la sua etichetta."
  },
  {
   "heading": "Passaggio 2: nascondi quello che fa male",
   "body": "Torna alle quattro domande. Maya vuole che Dan lo ammetta. Non lo accuserà, perché allora lui potrebbe chiedere scusa e lei dovrebbe perdonarlo. Dan vuole arrivare a sera senza questa conversazione.\n\nCosì Maya ci arriva di lato, con una domanda su una cosa piccola.\n\n> “Quanti treni ci vogliono per Trieste?” disse Maya.\n>\n> “Cosa?”\n>\n> “Da qui. Ho guardato. Tre.”\n>\n> “Due”, disse Dan. “Se prendi il primo del mattino.”\n\nDan si è appena tradito. Sa del primo treno, quindi ha già organizzato il viaggio. Non ammette niente. La corregge, e la confessione è quella.\n\nPer farlo nella tua scena, scrivi la frase che il tuo personaggio non può dire. Poi vietala. Lasciali parlare della cosa piccola e pratica più vicina: il treno, i piatti, chi ha il caricatore. Il vero argomento si vedrà in trasparenza."
  },
  {
   "heading": "Passaggio 3: mettili in un posto e dagli qualcosa da tenere in mano",
   "body": "Per ora sono due voci in una stanza bianca. Un luogo e un oggetto danno loro qualcosa da fare mentre si evitano. Scegli un oggetto che possa portare una parte dell’emozione.\n\n> Dan tornò con due tè e gliene mise uno davanti.\n>\n> “Quanti treni ci vogliono per Trieste?” disse Maya.\n>\n> “Cosa?”\n>\n> “Da qui. Ho guardato. Tre.”\n>\n> “Due”, disse lui. “Se prendi il primo del mattino.”\n>\n> Lei tolse il coperchio al tè e lo rimise.\n>\n> “Te lo stavo per dire.”\n>\n> “Quando?”\n>\n> Lui spinse lo zucchero attraverso il tavolo. Lei non lo prendeva più da quando aveva tredici anni.\n\nNessuno dice ferita, colpevole, scusa o amici. Tu lo capisci lo stesso. Lo zucchero fa due cose: lui cerca di essere gentile, e non si è accorto che anche lei è cambiata.\n\nIl coperchio è una pausa che si vede. Quando vuoi un silenzio, dai un lavoro alle mani di qualcuno invece di scrivere “ci fu un lungo silenzio”. Basta un gesto. Se tra una battuta e l’altra qualcuno sorseggia, sospira e guarda dalla finestra, chi legge si mette a guardare le mani e smette di ascoltare."
  },
  {
   "heading": "Fai in modo che ognuno suoni come se stesso",
   "body": "Copri i nomi in una delle tue scene. Se non capisci chi parla, le voci si somigliano troppo.\n\nAccenti e modi di dire fissi sono la soluzione veloce, e stancano presto. Chiediti come si comporta ogni persona quando una domanda la mette a disagio. Ecco tre risposte a “Vieni stasera?”\n\n- **Qualcuno in ansia:** “C’è tanta gente? È che domattina ho una cosa presto. Cioè, non prestissimo.”\n- **Qualcuno di orgoglioso:** “Tanto dovevo passare in centro.”\n- **Qualcuno che ha deciso:** “No.”\n\nNessuna aveva bisogno di altre parole per farti capire l’emozione.\n\nPer provare una voce, copia su una pagina tutte le battute di un personaggio, senza quelle degli altri. Leggile ad alta voce dall’inizio alla fine. Sentirai la battuta che appartiene a qualcun altro, perché ci inciamperai.\n\nQuando trovi che cosa fa una persona, scrivilo, così lo farà ancora nel capitolo dieci. Nello Story Atlas sta sotto **Voce e modi di fare**, sulla pagina del personaggio."
  },
  {
   "heading": "Attenzione a tre errori",
   "body": "**Si raccontano cose che sanno tutti e due.**\n\n> “Come sai, mamma, papà ci ha lasciate due anni fa.”\n\nDai l’informazione a qualcuno che ci litiga sopra. Le persone ripetono davvero cose che sanno entrambe, quando se le rinfacciano.\n\n> “Due anni, mamma. Puoi togliere il suo cappotto dal gancio.”\n\nRiceviamo la stessa informazione, e in più un cappotto appeso lì da due anni.\n\n**I verbi fanno teatro.**\n\n> “Io non vengo”, sibilò lei furiosamente.\n\nSe la battuta è forte, la rabbia si sente. Se non lo è, “furiosamente” non la salva. Usa “disse”, perché quasi non si nota, oppure togli il verbo e metti un gesto.\n\n> “Io non vengo.” Si sedette sulla valigia.\n\n**Nessuno dice mai niente di chiaro.** Quando impari a nascondere le cose, viene voglia di nasconderle tutte, e allora chi legge si perde. Una battuta chiara colpisce di più dopo un lungo silenzio. Il riquadro qui sotto ne mostra una che Austen tiene per la metà del libro. Tieni la tua per il momento in cui qualcuno non riesce più a trattenersi."
  },
  {
   "heading": "Forma e punteggiatura del dialogo",
   "body": "- **Dopo la battuta si dice chi parla.** Virgola dopo le virgolette e lettera minuscola: “Sto bene”, disse lei.\n- **Dopo la battuta succede qualcosa.** Punto, perché il gesto è una frase nuova: “Sto bene.” Chiuse la porta.\n- **La battuta è una domanda.** Resta il punto interrogativo, e la minuscola anche: “Stai bene?” disse lei.\n- **L’inciso sta in mezzo a una frase.** Due virgole: “Sto bene”, disse lei, “ma non vengo.”\n- **L’inciso sta tra due frasi.** Punto dopo l’inciso: “Sto bene”, disse lei. “Vai senza di me.”\n- **Qualcuno interrompe.** Chiudi con una lineetta: “Volevo solo—”\n- **Qualcuno lascia la frase a metà.** Chiudi con tre puntini: “Volevo solo...”\n- **Parla qualcun altro.** Vai a capo, anche se la battuta è di una parola sola.\n\nL’errore più comune è una virgola prima di un gesto: “Sto bene”, chiuse la porta. Nessuno può parlare chiudendo una porta. Se non puoi sostituire il verbo con “disse”, metti un punto.\n\nMolti libri italiani usano le virgolette basse, «così», e altri una lineetta all’inizio della battuta. Le altre lingue hanno segni propri. Scegli uno stile e tienilo per tutta la storia."
  },
  {
   "heading": "Controlla la tua scena, poi confrontala con questa",
   "body": "Fai prima l’esercizio qui sotto. Poi leggi la tua scena ad alta voce. Ogni “no” ti mostra su quale battuta lavorare.\n\n- Sai dire che cosa vuole ogni persona, con una frase breve?\n- Almeno una delle due evita di dirlo?\n- Ogni informazione è nuova per qualcuno, oppure è motivo di lite?\n- Con i nomi coperti, si capisce chi parla?\n- Sai dove sono e che cosa hanno in mano?\n- C’è qualcosa di diverso all’ultima battuta?\n- Hai tagliato tutte le battute iniziali di cui la scena può fare a meno?\n\nEcco una risposta possibile all’esercizio.\n\n> “Potevi spedirla.”\n>\n> “Si sarebbe persa.”\n>\n> “Tanto ne ho fatta fare una nuova. Si inceppa.”\n>\n> “Devi sollevare la porta. La sollevi e poi giri.”\n>\n> “So come funziona la mia porta.”\n>\n> “Giusto.” Lui le tese la chiave. Lei non la prese.\n>\n> “Era questo che facevi? Per tutto il tempo? La sollevavi?”\n>\n> “Da marzo, più o meno.”\n\nLui vuole essere utile un’ultima volta. Lei vuole che se ne vada in fretta. Ciò che cambia è che lei scopre che lui si occupava in silenzio di una cosa rotta, e lei non l’aveva mai saputo. La scena non dice che cosa erano l’uno per l’altra. Quasi tutti lo indovineranno.\n\nOra pubblica la tua e metti sotto una domanda: “Secondo voi, a che cosa serviva la chiave?” Se chi legge sa rispondere, la parte nascosta arriva. Se non sa, dai un indizio in più e chiedi di nuovo."
  }
 ],
 "example": {
  "title": "Orgoglio e pregiudizio",
  "author": "Jane Austen",
  "text": "“Invano ho lottato. Non serve. I miei sentimenti non si lasciano reprimere. Mi permetta di dirle con quanto ardore la ammiro e la amo.” Darcy lo dice a Elizabeth nel capitolo 34. Fino a quel momento è stato rigido e scortese, quindi nessuno nel libro se lo aspetta, e lei meno di tutti. La battuta è del tutto chiara. Funziona perché lui l’ha trattenuta per metà del libro.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "La chiave",
  "text": "Qualcuno è venuto a restituire una chiave. L’altra persona apre la porta. Decidi di chi era la chiave e perché torna indietro, ma non mettere il motivo nella scena. Rispondi alle quattro domande del passo 3, una riga ciascuna. Poi scrivi al massimo 12 battute. Nessuno può nominare un’emozione. Fermati quando qualcosa è cambiato, anche se è piccolo. Quando hai finito, confronta la scena con la versione del passo 10.",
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
  "title": "Come scrivere un dialogo: esempi, punteggiatura, esercizio",
  "description": "Come scrivere dialoghi che suonano veri: una scena di Jane Austen battuta per battuta, una scena piatta sistemata, la punteggiatura e un esercizio.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como escrever diálogos
select pg_temp.publish_guide_translation('writing-dialogue', 'pt', $json${
 "title": "Como escrever diálogos",
 "summary": "Veja uma conversa famosa desmontada fala por fala e depois conserte uma cena sem graça em três etapas.",
 "subtitle": "As pessoas raramente dizem o que querem dizer. Veja como Jane Austen usa isso, conserte uma cena sem graça em três etapas e acerte a pontuação.",
 "area": "scenes-and-structure",
 "level": "first_steps",
 "order": 1,
 "minutes": 11,
 "intro": "Para escrever um bom diálogo, junte duas pessoas que querem coisas diferentes e não deixe nenhuma delas dizer isso às claras. Cada fala é uma tentativa de conseguir alguma coisa. A outra pessoa ajuda, recusa, desvia ou muda de assunto. Na última fala, algo entre as duas saiu do lugar.\n\nÉ por isso que copiar conversas reais não funciona. Elas são cheias de “oi, tudo bem?”, porque ali ninguém precisa de nada ainda. Numa história, sempre há alguém que precisa.\n\nEste guia mostra como isso funciona numa cena famosa e depois usa o mesmo método para consertar uma cena fraca. Austen tinha o jeito dela. Pegue emprestado o que gostar e, depois de algumas cenas, você terá o seu.",
 "steps": [
  {
   "heading": "Veja como funciona: uma esposa, um marido e um vizinho rico",
   "body": "Esta é a primeira conversa de [*Orgulho e Preconceito*](/s/pride-and-prejudice-6jefuv), de Jane Austen. Um jovem rico chamado Bingley alugou a casa grande ali perto. A senhora Bennet tem cinco filhas para casar, então quer que o marido vá se apresentar. Ela não diz isso.\n\n- **“Meu caro senhor Bennet”, disse-lhe a esposa um dia, “já soube que Netherfield Park foi finalmente alugada?”** Ela já sabe a resposta. A pergunta é uma isca: ela quer que ele peça mais.\n- **O senhor Bennet respondeu que não.** Ele não morde a isca. Austen nem lhe dá aspas, e a resposta soa tão seca quanto ele deseja.\n- **“Pois foi”, retrucou ela, “porque a senhora Long acabou de sair daqui e me contou tudo.”** Segunda tentativa. “Tudo” é um convite para ele perguntar o quê.\n- **O senhor Bennet não respondeu.** Silêncio conta como fala. Este é uma recusa.\n- **“Não quer saber quem a alugou?”, exclamou a esposa, impaciente.** Ele a empurrou até a pergunta direta. Ela perdeu um pouco de terreno.\n- **“*Você* quer me contar, e eu não tenho nada contra ouvir.”** Ele diz em voz alta o que ela estava escondendo, e se diverte. Essa é a piada, e ela também mostra o casamento.\n\nEla leva uma página inteira para chegar ao que queria desde o começo: “por isso você precisa visitá-lo assim que ele chegar.” Ele responde: “Não vejo motivo para isso.”"
  },
  {
   "heading": "Veja o que a cena fez",
   "body": "O diálogo tem três tarefas numa história, e esta cena cumpre todas ao mesmo tempo.\n\n- **Mostra o que cada pessoa quer.** Você sabe, embora nenhuma das duas explique.\n- **Mostra o que os dois são um para o outro.** Ninguém descreve o casamento. Você entendeu por quem pergunta, quem desvia e quem se cala.\n- **Tira algo do lugar.** No começo ela insinua. No fim ela pediu às claras, e ele disse não.\n\nSe uma conversa da sua história não faz nenhuma das três coisas, quem lê pode pular. Se faz uma, procure uma segunda.\n\nAgora vem a melhor parte. No começo do capítulo seguinte, Austen conta que o senhor Bennet “sempre tivera a intenção de visitá-lo”. Ele ia dizer sim desde o começo. Esticou a discussão porque estava se divertindo. Leia as falas dele de novo, e cada uma delas muda."
  },
  {
   "heading": "Responda a quatro perguntas antes de escrever",
   "body": "Quase todo diálogo sem graça ficou assim porque alguém começou a digitar antes de saber o que os personagens queriam. Dois minutos de anotações costumam resolver. Se você prefere escrever primeiro e descobrir depois, faça isso e use as perguntas quando a cena perder a graça.\n\n1. O que a primeira pessoa quer da outra?\n2. Por que ela não diz isso diretamente?\n3. O que a segunda pessoa quer em vez disso?\n4. O que está diferente na última fala?\n\nPara a cena de Austen, as anotações ficam assim.\n\n1. A senhora Bennet quer que o marido visite Bingley.\n2. Ela sabe que ele vai rir dela.\n3. O senhor Bennet quer se divertir.\n4. Ela teve de pedir às claras, e ele disse não.\n\nA segunda pergunta é a mais importante. O motivo de alguém não conseguir dizer uma coisa costuma ser mais interessante que a própria coisa.\n\nOlhe também para a terceira. Numa conversa, raramente se responde à pergunta que foi feita. Responde-se àquilo que preocupa.\n\nDeixe as anotações ao lado do capítulo. No {{productName}}, elas cabem em **Plano deste capítulo**, que só você pode ver."
  },
  {
   "heading": "Conserte uma cena fraca, etapa 1: corte o que os dois já sabem",
   "body": "Maya descobriu que Dan se inscreveu numa universidade muito longe e não contou para ela. Os dois são amigos desde os seis anos. Este é um primeiro rascunho. Quase todo mundo já escreveu algo parecido.\n\n> — Oi, Dan — disse Maya.\n>\n> — Oi, Maya. Como você está? — perguntou Dan.\n>\n> — Estou bem. Como você sabe, somos melhores amigos desde os seis anos, e sempre dissemos que iríamos juntos para a universidade.\n>\n> — Sim, nós dissemos — concordou Dan.\n>\n> — Mas eu descobri que você se inscreveu em Porto Alegre sem me contar, e estou muito magoada! — exclamou Maya com raiva.\n>\n> — Desculpa — disse Dan, culpado. — Fiquei com medo de você ficar triste.\n\nTudo está claro, e não sobra nada para quem lê fazer. Recebemos o passado, a notícia, os dois sentimentos e o motivo. Depois ele pede desculpa e acabou.\n\nComece pelo passado. Maya e Dan sabem há quanto tempo são amigos. Essa fala está ali para nós, e dá para notar. Os cumprimentos também podem sair, porque ali ninguém quer nada ainda. Comece na primeira fala que custa alguma coisa a alguém.\n\n> — Você se inscreveu em Porto Alegre sem me contar. Estou muito magoada! — exclamou Maya com raiva.\n>\n> — Desculpa — disse Dan, culpado. — Fiquei com medo de você ficar triste.\n\nEstá mais curto. Mas cada sentimento ainda vem com etiqueta."
  },
  {
   "heading": "Passada 2: esconda o que dói",
   "body": "Volte às quatro perguntas. Maya quer que Dan admita. Ela não vai acusá-lo, porque aí ele poderia pedir desculpa e ela teria de perdoar. Dan quer atravessar a tarde sem essa conversa.\n\nEntão Maya chega de lado, com uma pergunta sobre uma coisa pequena.\n\n> — São quantos ônibus até Porto Alegre? — disse Maya.\n>\n> — O quê?\n>\n> — Saindo daqui. Eu olhei. São três.\n>\n> — Dois — disse Dan. — Se você pegar o primeiro da manhã.\n\nDan acabou de se entregar. Ele conhece o primeiro ônibus, então já planejou a viagem. Ele não admite nada. Ele a corrige, e essa é a confissão.\n\nPara fazer isso na sua cena, escreva a frase que o seu personagem não consegue dizer. Depois proíba essa frase. Deixe os dois falarem da coisa pequena e prática mais próxima: o ônibus, a louça, quem está com o carregador. O assunto de verdade vai aparecer por baixo."
  },
  {
   "heading": "Passada 3: ponha os dois num lugar e dê algo para segurarem",
   "body": "Até agora são duas vozes numa sala branca. Um lugar e um objeto dão a eles o que fazer enquanto se evitam. Escolha um objeto que possa carregar uma parte do sentimento.\n\n> Dan voltou com dois chás e pôs um na frente dela.\n>\n> — São quantos ônibus até Porto Alegre? — disse Maya.\n>\n> — O quê?\n>\n> — Saindo daqui. Eu olhei. São três.\n>\n> — Dois — disse ele. — Se você pegar o primeiro da manhã.\n>\n> Ela tirou a tampa do chá e pôs de volta.\n>\n> — Eu ia te contar.\n>\n> — Quando?\n>\n> Ele empurrou o açúcar pela mesa. Ela não usava açúcar desde os treze anos.\n\nNinguém diz magoada, culpado, desculpa nem amigo. Você entende tudo mesmo assim. O açúcar faz duas coisas: ele está tentando ser gentil e não percebeu que ela também mudou.\n\nA tampa é uma pausa que se vê. Quando quiser um silêncio, dê um trabalho às mãos de alguém em vez de escrever “houve um longo silêncio”. Uma ação basta. Se alguém bebe, suspira e olha pela janela entre todas as falas, quem lê passa a olhar as mãos e deixa de escutar."
  },
  {
   "heading": "Faça cada pessoa soar como ela mesma",
   "body": "Tape os nomes numa das suas cenas. Se não der para saber quem está falando, as vozes são parecidas demais.\n\nSotaques e bordões são o conserto rápido e cansam logo. Pergunte como cada pessoa se comporta quando uma pergunta incomoda. Aqui estão três respostas para “Você vem hoje à noite?”\n\n- **Alguém ansioso:** “Vai muita gente? É que eu tenho uma coisa cedo amanhã. Quer dizer, nem tão cedo.”\n- **Alguém orgulhoso:** “Eu ia passar pelo centro de qualquer jeito.”\n- **Alguém decidido:** “Não.”\n\nNenhuma delas precisou de explicação para mostrar o sentimento.\n\nPara testar uma voz, copie numa página todas as falas de um personagem, sem as de mais ninguém. Leia em voz alta, de cima a baixo. Você vai ouvir a fala que pertence a outra pessoa, porque vai tropeçar nela.\n\nQuando descobrir o que uma pessoa faz, anote, para que ela continue fazendo isso no capítulo dez. No Story Atlas, isso cabe em **Voz e manias**, na página do personagem."
  },
  {
   "heading": "Cuidado com três erros",
   "body": "**Eles contam um ao outro o que os dois já sabem.**\n\n> — Como você sabe, mãe, o pai nos deixou há dois anos.\n\nDê a informação a alguém que vá discutir por causa dela. As pessoas repetem, sim, coisas que as duas sabem quando estão brigando por elas.\n\n> — Dois anos, mãe. Você já pode tirar o casaco dele do gancho.\n\nRecebemos a mesma informação e, além disso, um casaco pendurado ali há dois anos.\n\n**Os verbos fazem teatro.**\n\n> — Eu não vou — rosnou ela, furiosamente.\n\nSe a fala é forte, dá para ouvir a raiva. Se não é, “furiosamente” não salva. Use “disse”, porque quase ninguém repara nele, ou tire o verbo e ponha uma ação.\n\n> — Eu não vou. — Ela se sentou em cima da mala.\n\n**Ninguém nunca diz nada às claras.** Quando se aprende a esconder as coisas, dá vontade de esconder tudo, e aí quem lê se perde. Uma fala clara bate mais forte depois de um longo silêncio. O quadro abaixo mostra uma que Austen guarda para o meio do livro. Guarde a sua para o momento em que alguém não consegue mais segurar."
  },
  {
   "heading": "Como apresentar e pontuar o diálogo",
   "body": "- **Depois da fala vem quem falou.** Travessão, letra minúscula e nenhum ponto antes: — Estou bem — disse ela.\n- **Depois da fala acontece alguma coisa.** Ponto e letra maiúscula, porque a ação é outra frase: — Estou bem. — Ela fechou a porta.\n- **A fala é uma pergunta.** O ponto de interrogação fica, e a minúscula também: — Você está bem? — disse ela.\n- **A interrupção parte uma frase.** A vírgula vem depois do segundo travessão: — Estou bem — disse ela —, mas não vou.\n- **A interrupção separa duas frases.** O ponto vem antes do segundo travessão: — Estou bem — disse ela. — Vá sem mim.\n- **Alguém corta a fala.** Reticências, e a outra pessoa entra na linha seguinte: — Eu só queria...\n- **Alguém deixa a frase morrer.** Reticências e uma ação: — Eu só queria... — Ela olhou para o chão.\n- **Outra pessoa fala.** Comece um novo parágrafo, mesmo que a fala tenha uma só palavra.\n\nO erro mais comum é tratar uma ação como se fosse “disse”: — Estou bem — fechou a porta. Ninguém consegue falar fechando uma porta. Se não der para trocar o verbo por “disse”, use ponto e letra maiúscula.\n\nO travessão (—) é mais comprido que o hífen (-). Alguns livros usam aspas no lugar dele, e outras línguas têm sinais próprios. Escolha um estilo e mantenha na história inteira."
  },
  {
   "heading": "Confira a sua cena e depois compare com esta",
   "body": "Faça primeiro o exercício abaixo. Depois leia a sua cena em voz alta. Cada “não” mostra em qual fala trabalhar.\n\n- Você consegue dizer o que cada pessoa quer, numa frase curta?\n- Pelo menos uma delas evita dizer isso?\n- Cada informação é novidade para alguém, ou motivo de briga?\n- Com os nomes tapados, dá para saber quem está falando?\n- Você sabe onde elas estão e o que têm nas mãos?\n- Alguma coisa está diferente na última fala?\n- Você cortou todas as falas iniciais que a cena pode dispensar?\n\nEsta é uma resposta possível para o exercício.\n\n> — Você podia ter mandado pelo correio.\n>\n> — Ia se perder.\n>\n> — Mandei fazer outra, de qualquer jeito. Ela emperra.\n>\n> — Tem que levantar a porta. Levanta e depois gira.\n>\n> — Eu sei como a minha própria porta funciona.\n>\n> — Certo. — Ele estendeu a chave. Ela não pegou.\n>\n> — Era isso que você fazia? O tempo todo? Levantava a porta?\n>\n> — Desde março, mais ou menos.\n\nEle quer ser útil uma última vez. Ela quer que ele vá embora logo. O que muda é que ela descobre que ele vinha cuidando, em silêncio, de uma coisa quebrada, e ela nunca soube. A cena não diz o que os dois eram um para o outro. Quase todo mundo vai adivinhar.\n\nAgora publique a sua e faça uma pergunta embaixo: “Para que vocês acham que era a chave?” Se souberem responder, a parte escondida está aparecendo. Se não souberem, dê mais uma pista e pergunte de novo."
  }
 ],
 "example": {
  "title": "Orgulho e Preconceito",
  "author": "Jane Austen",
  "text": "“Em vão tenho lutado. Não adianta. Meus sentimentos não se deixam reprimir. Permita-me dizer com que ardor eu a admiro e amo.” Darcy diz isso a Elizabeth no capítulo 34. Até ali ele foi frio e grosseiro, então ninguém no livro espera por isso, e ela menos ainda. A fala é totalmente clara. Funciona porque ele a segurou durante metade do livro.",
  "link": "/s/pride-and-prejudice-6jefuv"
 },
 "tryIt": {
  "title": "A chave",
  "text": "Alguém veio devolver uma chave. A outra pessoa abre a porta. Decida de quem era a chave e por que ela está voltando, mas não ponha o motivo na cena. Responda às quatro perguntas do passo 3, uma linha para cada. Depois escreva no máximo 12 falas. Ninguém pode dizer o nome de um sentimento. Pare quando alguma coisa tiver mudado, mesmo que seja pequena. Quando terminar, compare com a versão do passo 10.",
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
  "title": "Como escrever diálogos: exemplos, pontuação e exercício",
  "description": "Como escrever diálogos que soam reais: uma cena de Jane Austen fala por fala, uma cena sem graça consertada, o uso do travessão e um exercício.",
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
   "body": "Acoperă numele într-una dintre scenele tale. Dacă nu-ți dai seama cine vorbește, vocile seamănă prea mult.\n\nAccentele și expresiile fetiș sunt soluția rapidă și se tocesc repede. Întreabă-te cum se poartă fiecare când o întrebare îl pune în încurcătură. Iată trei răspunsuri la „Vii diseară?”\n\n- **Cineva emoționat:** „E lume multă? Că am ceva de dimineață. Nu chiar de dimineață-dimineață.”\n- **Cineva mândru:** „Oricum aveam drum prin oraș.”\n- **Cineva hotărât:** „Nu.”\n\nNiciunul n-a avut nevoie de explicații ca să-ți spună ce simte.\n\nCa să încerci o voce, copiază pe o pagină replicile unui personaj din toată povestea, fără ale celorlalți. Citește-le cu voce tare, de sus până jos. O să auzi replica ce aparține altcuiva, pentru că o să te împiedici de ea.\n\nCând afli ce face un om, notează, ca să facă la fel și în capitolul zece. În Story Atlas are loc la **Voce și ticuri**, pe pagina personajului."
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

-- sv: Så börjar du en berättelse
select pg_temp.publish_guide_translation('how-to-start-a-story', 'sv', $json${
 "title": "Så börjar du en berättelse",
 "summary": "Plocka isär en berömd inledning och se sedan en svag bli bättre steg för steg.",
 "subtitle": "Hitta rätt ögonblick att börja i, plocka isär inledningen till Jane Eyre och laga en svag förstasida steg för steg.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Börja berättelsen strax innan någon måste göra ett val. Något är annorlunda i dag, en person vill något, och om en minut måste hen göra något åt det. Allt som hände tidigare kan vänta tills läsaren är nyfiken nog att fråga.\n\nDet känns svårt att börja eftersom de flesta av oss försöker förklara hela världen innan något får hända i den. Det behövs inte. Läsare har inget emot att vara lite vilse, så länge de har sällskap.\n\nDet finns lika många sätt att börja som det finns berättelser, och du får se några som säger emot varandra. Prova dem på en sida av din egen text och behåll det som får dig att vilja skriva nästa sida.",
 "steps": [
  {
   "heading": "Plocka isär en berömd inledning: Jane Eyre",
   "body": "Man brukar få höra att man aldrig ska börja med vädret. Charlotte Brontë börjar [*Jane Eyre*](/s/jane-eyre-dyogyg) med regn. Jane är tio år och bor hos en moster som inte vill ha henne. Se vad regnet är till för.\n\n- **”Den dagen gick det inte att ta någon promenad.”** Vädret stänger en dörr. Ingen kan gå ut, så alla sitter fast i samma hus.\n- **”Det var jag glad för: jag har aldrig tyckt om långa promenader, allra minst kyliga eftermiddagar.”** Nu finns det en människa i regnet, och hon tycker något. Du lyssnar på någon.\n- **”Mig hade hon befriat från att vara med i gruppen.”** Mostern sitter vid brasan med sina egna tre barn. Jane får order om att hålla sig undan. Första ordet i meningen är ”mig”, och hon står utanför den.\n- **”Vad säger Bessie att jag har gjort?”** Hennes första replik. Hon frågar efter skälet, och det är precis vad ett barn i det här huset inte får göra.\n- **”Jag var inte rädd för något annat än att bli störd, och det blev jag alltför snart. Dörren till frukostrummet öppnades.”** Jane har gömt sig bakom en gardin med en bok. Hon har det enda hon ville ha, i ungefär en sida.\n\nHennes kusin kommer in, han slår henne, och för första gången slår hon tillbaka. För det blir hon bortskickad, och resten av boken följer av det.\n\nBerättelsen börjar alltså en vanlig blöt eftermiddag, några minuter innan dagen slutar vara vanlig. Regnet är ingen dekoration. Det låser rummet."
  },
  {
   "heading": "Hitta ögonblicket strax före ett val",
   "body": "Innan du letar efter en bra första mening, leta efter rätt minut. Börja med att säga vem berättelsen handlar om och vad som händer, i en eller två meningar. När du börjar en ny berättelse på {{productName}} frågar rutan för baksidestexten samma sak: vem handlar den om, och vad händer? Svara gärna på det före kapitel ett, för då märker du snabbt om du har en berättelse än eller bara en plats och en stämning.\n\n> Ada, 15 år, lagar klockor i sin mammas verkstad. En lördag kommer en kille in med klockan som hennes morfar begravdes med.\n\nSkriv sedan ner det som händer som en enkel lista, i ordning, och ta med det som hände före sida ett.\n\n1. Morfar lär henne att laga klockor.\n2. Han dör i mars och begravs med sin egen klocka på armen.\n3. Ada börjar jobba på lördagar i mammas verkstad.\n4. En kille lämnar in en klocka för lagning. Det är morfars.\n5. Hon måste bestämma vad hon ska säga till honom.\n6. Hon får veta hur han fick tag i den.\n\nStäll nu tre frågor om varje rad.\n\n- Är något annorlunda än i går?\n- Måste någon göra något åt det?\n- Skulle berättelsen gå att förstå om den började här?\n\nRad 2 är sorglig och viktig, och inget i den kräver något av Ada. Rad 6 är för sent, för då missar vi chocken. Rad 4 svarar ja tre gånger, och rad 5 väntar precis bakom.\n\nListan kan ligga på papper eller som händelser på tidslinjen i Story Atlas, den privata planen som följer med varje berättelse på {{productName}}. Öppna Handling, sedan Tidslinje, och ge varje händelse ett nummer, till exempel 1 till 6. Numren håller ordningen, så du kan börja boken på rad 4 och ändå se rad 1 till 3 före den.\n\nOm två rader fungerar, skriv några meningar av båda. Du märker vilken som vill fortsätta."
  },
  {
   "heading": "Rita vem som hör ihop med vem",
   "body": "En inledning får sin spänning från människor, så titta på dem innan du skriver den. Ta ett papper, skriv namnen och dra ett streck mellan dem som betyder något för varandra. Skriv på strecket vad det är.\n\n- Morfar **lärde upp** Ada.\n- Adas mamma **är dotter till** morfar.\n- Ada **döljer klockan för** sin mamma (snart).\n- Killen och morfar: **inget streck**.\n\nTitta på den sista raden. Killen har klockan, så det måste finnas ett streck, och ingen i verkstaden vet vad det är. Den luckan är berättelsen. Har din egen karta en sådan lucka, försök börja så nära den du kan.\n\nI Story Atlas heter den här teckningen relationskartan. Lägg till dina karaktärer, börja med Ada och morfar, välj sedan ”Lägg till en relation” och en sort, till exempel förälder, vän eller fiende. Passar ingen, välj ”Egen” och skriv med egna ord, till exempel ”står i skuld till”. Den som saknar streck står under kartan, under ”Inte på kartan än”, och där skulle killen med klockan hamna. Familj, kärlek och konflikt har olika streck, så du ser också om alla i din berättelse kommer lite för bra överens.\n\nÖppna sedan varje persons sida och fyll i två rutor under ”Det inre”: ”Vad karaktären vill ha” och ”Hemligheter”. Ada vill gå hem. Killen vill ha klockan lagad i dag, och han vägrar säga varför just i dag. Nu har du två personer som inte båda kan få som de vill, och du har inte skrivit en enda mening än.\n\nVissa planerar aldrig sådant här. De skriver scenen först och lär känna personerna i den. Är du sådan, rita kartan efteråt och se vad du har gjort."
  },
  {
   "heading": "Inledningar att undvika, och varför",
   "body": "Den första inledning du kommer på är ofta den som alla kommer på. Skriv flera i snabb takt, två rader var, och stryk dem som inte förtjänar sin plats. Här är sju för Ada, med skälet till att sex av dem fick gå.\n\n- **Hon vaknar och klär på sig.** Inget har hänt än, och det kunde vara vilken tjej som helst i vilken berättelse som helst.\n- **En beskrivning av gatan och verkstaden.** Där finns ingen som bryr sig om dem.\n- **En dröm om morfar.** Läsaren hinner bli orolig, får veta att det inte var på riktigt och litar lite mindre på dig.\n- **Hur familjen kom att äga verkstaden.** Intressant senare, när vi vill veta. Vi känner inte de här människorna än.\n- **”Ge tillbaka den!” utan namn.** Högljutt, men vi vet inte vem som skriker eller vems sida vi ska ta.\n- **Begravningen.** En stark scen. Den hör hemma längre in, när vi vet vad klockan betyder.\n- **Killen lägger klockan på disken.** Får stanna. Hon måste göra något inom tio sekunder.\n\nVar och en av de sex första kan fungera i rätt händer. *Jane Eyre* visade dig nyss en som börjar med regn. Det som avgör är om något i inledningen trycker på någon.\n\nSläng inte de andra. Begravningen och familjens historia kommer till nytta redan i kapitel tre. Skriv en rad om var och en under Idéer i din plan, så finns de där när du behöver dem."
  },
  {
   "heading": "Laga en svag inledning: stryk uppvärmningen, lägg till en vilja",
   "body": "Här är ett första utkast. Det är inte dåligt. Det är en skribent som gör sig redo att skriva.\n\n> Ada vaknade klockan sju. Det var en kall och grå lördag. Hon såg sitt långa bruna hår i spegeln. Hon var femton år och bodde ovanpå en verkstad med sin mamma. Hennes morfar, som hade lärt henne allt om klockor, hade dött i mars och begravts med sin älsklingsklocka, och hon saknade honom väldigt mycket.\n>\n> Hon åt frukost och gick ner till verkstaden. Det var en vanlig dag tills en kille kom in.\n\nSista meningen avslöjar det. När det står ”det var en vanlig dag tills” börjar berättelsen efter ”tills”. Klipp alltså fram till killen.\n\n> En kille kom in och lade en klocka på disken. Det var hennes morfars klocka. Ada blev chockad, för han hade begravts med den i mars.\n\nNu händer något redan i andra meningen. Raderna du strök var inte bortkastade, för du behövde skriva dem för att lära känna henne.\n\nEn sak saknas. Läsare följer gärna en person som vill något, redan innan de vet vem det är. Det kan vara något litet. På sin sida i planen vill Ada gå hem. Så ta med det.\n\n> Klockan var fyra minuter i ett, och Ada hade redan vänt på skylten när killen lade en klocka på disken.\n>\n> ”Den har stannat”, sa han.\n>\n> ”Vi har stängt.”\n>\n> ”Det står ett på dörren.”\n\nVi får inte veta hennes ålder, hennes hår eller något om morfar. Vi vet däremot att hon tänjer lite på reglerna och att killen är envis. Här gillras också en fälla: hon försöker bli av med den enda person som hon snart inte vill släppa i väg."
  },
  {
   "heading": "Laga den en gång till: släpp in det konstiga långsamt",
   "body": "Första utkastet hade en enda överraskning och gav bort den med etikett på: ”chockad”. Säger du allt på en gång är det också över på en gång. Låt din karaktär ta sig dit ett steg i taget, och låt läsaren komma fram samtidigt.\n\n> Hon tog upp den så att han skulle gå. Den var tung, och någon hade skött om den. Det fanns en repa bredvid sexan.\n>\n> Ada kände igen den repan. Hon hade gjort den när hon var nio, med en skruvmejsel som hon inte fick röra.\n>\n> ”Var har du fått tag i den här?”\n>\n> ”Kan du laga den eller inte?”\n>\n> Senast hon såg klockan satt den på morfars handled, och mannen från begravningsbyrån frågade hennes mamma om han fick stänga locket.\n\nSe på ordningen: tung, omskött, en repa, *hennes* repa, handleden, locket. Varje steg gör nästa värre. Ordet ”chockad” är borta, och ingen kommer att sakna det.\n\nAllt som är viktigt från första utkastet finns med. Vi vet att det fanns en morfar, att hon fick vara nära hans verktyg och att han är död. Vi fick veta det medan något hände, så det kändes aldrig som information.\n\nEn annan skribent hade börjat med locket och arbetat sig bakåt. Det är en annan berättelse, och den kan bli bra."
  },
  {
   "heading": "Skriv första meningen sist",
   "body": "Första meningen känns svår eftersom du ber den presentera en berättelse som du inte har träffat än. Skriv vad som helst där och gå vidare. När utkastet är klart vet du vad berättelsen handlar om, och då kan du gå tillbaka och välja.\n\nSkriv då fem stycken och lyssna på dem. Här är tre för Ada.\n\n- **”Klockan var fyra minuter i ett, och Ada hade redan vänt på skylten.”** Lågmäld. Den lovar en berättelse om människor.\n- **”Klockan hade stannat på tio över två, vilket var konstigt, eftersom den hade legat under jorden sedan i mars.”** Den lovar ett mysterium, kanske ett spöke.\n- **”Min morfar begravdes med tre saker, och en av dem ligger på min disk.”** Nu berättar Ada själv, och hon låter arg.\n\nIngen av dem är den rätta. Var och en öppnar en egen bok, så välj den du vill skriva. En första mening är ett löfte, och den enda dåliga är ett löfte som berättelsen inte håller. Är första sidan en spökhistoria och resten handlar om läxor känner sig läsaren lurad, hur bra läxorna än är."
  },
  {
   "heading": "Tre andra sätt att börja en berättelse",
   "body": "Bra inledningar liknar inte varandra. Här är tre från böcker som fortfarande läses.\n\n- **Ett faktum som inte kan stämma.** ”Marley var död, till att börja med.” Det är [*En julsaga*](/s/a-christmas-carol-classic) av Charles Dickens. ”Till att börja med” är det smarta. Vad kan komma efter död?\n- **En person som ingen tycker om.** ”När Mary Lennox skickades till Misselthwaite Manor för att bo hos sin farbror sa alla att hon var det otrevligaste barn man någonsin hade sett. Det var sant också.” Det är [*Den hemliga trädgården*](/s/the-secret-garden-ajflvk) av Frances Hodgson Burnett. Ett barn skickas i väg, och författaren vägrar vara artig om henne.\n- **En dörr som stängs.** ”Den dagen gick det inte att ta någon promenad.” Den känner du igen nu.\n\nEn är ett skämt om döden, en är skvaller och en är en blöt eftermiddag. Gemensamt är att alla tre lämnar dig med något du vill veta.\n\nTa en bok du älskar, skriv av första stycket för hand och skriv bredvid varje mening vad den får dig att undra. Tio minuter av det lär dig mer än en lista med regler, och du väljer din lärare själv."
  },
  {
   "heading": "Kontrollera din inledning",
   "body": "Gör övningen här nedanför först. Läs sedan din sida högt och se vilka av de här frågorna du kan svara på.\n\n- Vad är annorlunda i dag?\n- Vad vill någon på de första raderna, även om det är något litet?\n- Vad står i vägen?\n- Vilken mening skulle få en främling att läsa nästa? Markera den. Är det den fjärde, prova att börja där.\n- Finns det något som läsaren kunde få veta senare?\n- Håller resten av berättelsen det som första sidan lovar?\n\nEtt ”nej” är inget fel. Vet du varför du gjorde så, låt det stå.\n\nPå {{productName}} ser ingen din berättelse förrän du publicerar ett kapitel, så en dålig inledning får stå kvar så länge du behöver den. Stryker du något och vill ha tillbaka det sparar Historik i redigeraren tidigare versioner i 90 dagar. En mening som du redan älskar ligger säkrare under Idéer. När du är redo att släppa in någon, lägg ut första sidan i [forumet Första kapitlen](/forums) och ställ en fråga under den: ”Vad tror ni händer sedan?” Gissar folk så är de nyfikna. Har ingen en gissning börjar berättelsen kanske lite längre ner."
  },
  {
   "heading": "Jämför din jacka med den här",
   "body": "Det här är ett möjligt svar på övningen. Ditt blir annorlunda, och det är hela poängen.\n\nDe inledningar som fick gå var Sam på festen (inget har gått fel än) och Sam hemma med fickorna tömda (tryggt, och han har hela natten på sig). Den här fick stanna, för här har han ungefär två minuter.\n\n> Jackan hade rätt färg och fel vikt.\n>\n> Sam märkte det på bussen när han stack händerna i fickorna för att värma dem. I den vänstra låg nycklar, och de var inte hans. I den högra låg ett foto, vikt två gånger.\n>\n> Han vek upp det under lampan vid dörren.\n>\n> Det var en bild på hans hus. Någon hade tagit den från andra sidan gatan, på sommaren, och ritat en liten ring runt hans sovrumsfönster.\n>\n> ”Nästa hållplats?” sa chauffören.\n>\n> Sam såg på stoppknappen. Han såg på de fyra andra på bussen.\n>\n> ”Nej”, sa han. ”Kör vidare.”\n\nFörsta meningen är nästan ingenting, en jacka som känns fel. Sedan en sak i taget: nycklar, ett foto, hans hus, ringen. Det slutar med ett val. Vi vet inte vems jackan är. På kartan har Sam och den personen inget streck mellan sig än."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "”Det var jag glad för: jag har aldrig tyckt om långa promenader, allra minst kyliga eftermiddagar.” Så börjar andra stycket. Det första handlade bara om vädret. Med ”jag glad” kliver en människa in i det, och hon känner inte det du väntade dig. Har din egen inledning en utsikt eller en storm, lägg till en rad om vad någon känner inför den, och låt det bli en överraskning.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "Fel jacka",
  "text": "Någon kommer hem från en fest i en jacka som tillhör någon annan. Det ligger något i fickan. Skriv tre inledningar på två eller tre rader var, och börja varje vid en ny tidpunkt på kvällen. Rita kartan innan du väljer: vem äger jackan, och vad är den personen för den som har den på sig? Stryk två av dem och skriv ner varför. Fortsätt sedan med den som är kvar, upp till ungefär 150 ord, och sluta när personen måste bestämma något. När du är klar jämför du med versionen i steg 10.",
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
  "title": "Börja en berättelse: exempel och en svag inledning lagad",
  "description": "Hur börjar man en berättelse? Var du ska börja, inledningen till Jane Eyre rad för rad, en svag förstasida lagad steg för steg och en övning.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik begynner du en fortelling
select pg_temp.publish_guide_translation('how-to-start-a-story', 'nb', $json${
 "title": "Slik begynner du en fortelling",
 "summary": "Ta en berømt åpning fra hverandre, og se så en svak åpning bli reparert steg for steg.",
 "subtitle": "Finn det rette øyeblikket å begynne i, ta åpningen av Jane Eyre fra hverandre og reparer en svak førsteside steg for steg.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Begynn fortellingen rett før noen må ta et valg. Noe er annerledes i dag, en person vil noe, og om et minutt må de gjøre noe med det. Alt som skjedde tidligere, kan vente til leseren er nysgjerrig nok til å spørre.\n\nDet føles vanskelig å begynne fordi de fleste av oss prøver å forklare hele verden før noe får lov til å skje i den. Det trenger du ikke. Lesere tåler godt å være litt på villspor, så lenge de har selskap.\n\nDet finnes like mange måter å begynne på som det finnes fortellinger, og du får se noen som sier hverandre imot. Prøv dem på én side av din egen tekst, og behold den som gir deg lyst til å skrive neste side.",
 "steps": [
  {
   "heading": "Ta en berømt åpning fra hverandre: Jane Eyre",
   "body": "De fleste råd sier at du aldri skal begynne med været. Charlotte Brontë begynner [*Jane Eyre*](/s/jane-eyre-dyogyg) med regn. Jane er ti år og bor hos en tante som ikke vil ha henne. Se hva regnet er til for.\n\n- **«Det var umulig å gå noen tur den dagen.»** Været lukker en dør. Ingen kan gå ut, så alle sitter fast i samme hus.\n- **«Det var jeg glad for: Jeg har aldri likt lange turer, minst av alt på kjølige ettermiddager.»** Nå er det et menneske i regnet, og hun mener noe. Du hører på noen.\n- **«Meg hadde hun fritatt fra å være med i flokken.»** Tanten sitter ved peisen med sine egne tre barn. Jane får beskjed om å holde seg unna. Det første ordet i setningen er «meg», og hun står utenfor.\n- **«Hva sier Bessie at jeg har gjort?»** Den første replikken hennes. Hun spør om grunnen, og det er akkurat det et barn i dette huset ikke får gjøre.\n- **«Jeg fryktet ikke annet enn å bli avbrutt, og det ble jeg altfor snart. Døra til frokostrommet gikk opp.»** Jane har gjemt seg bak et forheng med ei bok. Hun har det eneste hun ønsket seg, i omtrent én side.\n\nFetteren kommer inn, han slår henne, og for første gang slår hun tilbake. For det blir hun sendt bort, og resten av boka følger av det.\n\nFortellingen begynner altså en helt vanlig våt ettermiddag, noen minutter før dagen slutter å være vanlig. Regnet er ikke pynt. Det låser rommet."
  },
  {
   "heading": "Finn øyeblikket rett før et valg",
   "body": "Før du leter etter en god første setning, må du lete etter det rette minuttet. Begynn med å si hvem fortellingen handler om, og hva som skjer, i én eller to setninger. Når du begynner på en ny fortelling på {{productName}}, spør feltet for baksideteksten om det samme: Hvem handler den om, og hva skjer? Svar gjerne før kapittel én, for da ser du fort om du har en fortelling ennå, eller bare et sted og en stemning.\n\n> Ada (15) reparerer klokker i butikken til moren. En lørdag kommer en gutt inn med klokka bestefaren hennes ble begravet med.\n\nSkriv så ned det som skjer, som en enkel liste i rekkefølge, og ta med det som skjedde før side én.\n\n1. Bestefaren lærer henne å reparere klokker.\n2. Han dør i mars og blir begravet med sin egen klokke på.\n3. Ada begynner å jobbe på lørdager i butikken til moren.\n4. En gutt leverer inn ei klokke. Det er bestefarens.\n5. Hun må bestemme hva hun skal si til ham.\n6. Hun finner ut hvordan han fikk tak i den.\n\nStill nå tre spørsmål om hver linje.\n\n- Er noe annerledes enn i går?\n- Må noen gjøre noe med det?\n- Ville fortellingen gi mening hvis den begynte her?\n\nLinje 2 er trist og viktig, men den krever ingenting av Ada. Linje 6 er for sent, for da går vi glipp av sjokket. Linje 4 svarer ja tre ganger, og linje 5 venter rett bak.\n\nDu kan ha lista på papir eller som hendelser på tidslinja i Story Atlas, den private planen som følger med hver fortelling på {{productName}}. Åpne Handling, så Tidslinje, og gi hver hendelse et nummer, for eksempel 1 til 6. Numrene holder rekkefølgen, så du kan begynne boka på linje 4 og fortsatt se linje 1 til 3 foran.\n\nHvis to linjer fungerer, skriv noen setninger av begge. Du merker hvilken som vil videre."
  },
  {
   "heading": "Tegn hvem som hører sammen med hvem",
   "body": "En åpning får spenningen sin fra mennesker, så se på dem før du skriver den. Ta et ark, skriv navnene og trekk en strek mellom dem som betyr noe for hverandre. Skriv på streken hva det er.\n\n- Bestefaren **lærte opp** Ada.\n- Moren til Ada **er datter av** bestefaren.\n- Ada **skjuler klokka for** moren (snart).\n- Gutten og bestefaren: **ingen strek**.\n\nSe på den siste. Gutten har klokka, så det må finnes en strek, og ingen i butikken vet hva den er. Det hullet er fortellingen. Har ditt eget kart et slikt hull, så prøv å begynne så nær det du kan.\n\nI Story Atlas heter denne tegningen relasjonskartet. Legg til karakterene dine, begynn med Ada og bestefaren, velg så «Legg til en relasjon» og en type, for eksempel forelder, venn eller fiende. Passer ingen av dem, velger du «Egne ord» og skriver selv, for eksempel «står i gjeld til». De som ikke har noen strek, står under kartet, ved «Ikke på kartet ennå», og der ville gutten med klokka stått. Familie, kjærlighet og konflikt har ulike streker, så du ser også om alle i fortellingen din kommer litt for godt overens.\n\nÅpne så siden til hver person og fyll ut to felt under «Det indre»: «Hva karakteren vil» og «Hemmeligheter». Ada vil hjem. Gutten vil ha klokka reparert i dag, og han vil ikke si hvorfor akkurat i dag. Nå har du to personer som ikke begge kan få viljen sin, og du har ikke skrevet en setning ennå.\n\nNoen planlegger aldri slikt. De skriver scenen først og blir kjent med menneskene i den. Er du sånn, kan du tegne kartet etterpå og se hva du har laget."
  },
  {
   "heading": "Åpninger du bør unngå, og hvorfor",
   "body": "Den første åpningen du kommer på, er ofte den alle kommer på. Skriv flere i en fei, to linjer hver, og stryk dem som ikke fortjener plassen. Her er sju for Ada, med grunnen til at seks av dem måtte ut.\n\n- **Hun våkner og kler på seg.** Ingenting har skjedd ennå, og det kunne vært hvem som helst i hvilken som helst fortelling.\n- **En beskrivelse av gata og butikken.** Det er ingen der som bryr seg om dem.\n- **En drøm om bestefaren.** Leseren begynner å bekymre seg, får vite at det ikke var ekte, og stoler litt mindre på deg.\n- **Hvordan familien fikk butikken.** Interessant senere, når vi lurer på det. Vi kjenner ikke disse menneskene ennå.\n- **«Gi den tilbake!» uten navn.** Høylytt, men vi vet ikke hvem som roper, eller hvem vi skal holde med.\n- **Begravelsen.** En sterk scene. Den hører hjemme lenger inn, når vi vet hva klokka betyr.\n- **Gutten legger klokka på disken.** Den beholder vi. Hun må gjøre noe i løpet av de neste ti sekundene.\n\nHver av de seks første kan fungere i de rette hendene. *Jane Eyre* viste deg nettopp en som begynner med regn. Det avgjørende er om noe i åpningen presser på noen.\n\nIkke kast de andre. Begravelsen og familiehistorien får du bruk for allerede i kapittel tre. Skriv en linje om hver av dem under Ideer i planen, så er de der når du trenger dem."
  },
  {
   "heading": "Reparer en svak åpning: stryk oppvarmingen, og legg til et ønske",
   "body": "Her er et førsteutkast. Det er ikke dårlig. Det er en skribent som gjør seg klar til å skrive.\n\n> Ada våknet klokka sju. Det var en kald, grå lørdag. Hun så på det lange, brune håret sitt i speilet. Hun var femten og bodde over en reparasjonsbutikk med moren sin. Bestefaren, som hadde lært henne alt om klokker, hadde dødd i mars og blitt begravet med yndlingsklokka si, og hun savnet ham veldig.\n>\n> Hun spiste frokost og gikk ned i butikken. Det var en vanlig dag helt til en gutt kom inn.\n\nDen siste setningen avslører det. Når det står «det var en vanlig dag helt til», begynner fortellingen etter «til». Så klipp rett til gutten.\n\n> En gutt kom inn og la ei klokke på disken. Det var klokka til bestefaren. Ada ble sjokkert, for han var blitt begravet med den i mars.\n\nNå skjer det noe allerede i andre setning. Linjene du strøk, var ikke bortkastet, for du måtte skrive dem for å bli kjent med henne.\n\nÉn ting mangler. Lesere følger gjerne en person som vil noe, også før de vet hvem det er. Det kan være noe lite. På siden sin i planen vil Ada hjem. Så ta det med.\n\n> Klokka var fire minutter på ett, og Ada hadde allerede snudd skiltet da gutten la ei klokke på disken.\n>\n> «Den har stoppet», sa han.\n>\n> «Vi har stengt.»\n>\n> «Det står klokka ett på døra.»\n\nVi får ikke vite alderen, håret eller noe om bestefaren. Men vi vet at hun tøyer reglene litt, og at gutten er sta. Åpningen legger også ut ei felle: Hun prøver å bli kvitt den ene personen hun snart ikke vil la gå."
  },
  {
   "heading": "Reparer den en gang til: slipp det merkelige inn sakte",
   "body": "Førsteutkastet hadde én overraskelse og ga den bort med merkelapp på: «sjokkert». Sier du alt med en gang, er det også over med en gang. La karakteren komme dit ett steg om gangen, og la leseren komme fram sammen med henne.\n\n> Hun tok den opp så han skulle gå. Den var tung, og noen hadde stelt godt med den. Det var ei ripe ved siden av sekstallet.\n>\n> Ada kjente den ripa. Hun hadde lagd den da hun var ni, med en skrutrekker hun ikke hadde lov til å røre.\n>\n> «Hvor har du fått tak i denne?»\n>\n> «Kan du reparere den eller ikke?»\n>\n> Sist hun så den klokka, satt den på håndleddet til bestefaren, og mannen fra begravelsesbyrået spurte moren hennes om han kunne lukke lokket.\n\nSe på rekkefølgen: tung, godt stelt, ei ripe, *hennes* ripe, håndleddet, lokket. Hvert steg gjør det neste verre. Ordet «sjokkert» er borte, og ingen kommer til å savne det.\n\nAlt som er viktig fra førsteutkastet, er med. Vi vet at det fantes en bestefar, at hun fikk være i nærheten av verktøyet hans, og at han er død. Det fikk vi vite mens noe skjedde, så det føltes aldri som informasjon.\n\nEn annen skribent ville begynt med lokket og jobbet seg bakover. Det er en annen fortelling, og den kan bli god."
  },
  {
   "heading": "Skriv den første setningen til slutt",
   "body": "Den første setningen føles vanskelig fordi du ber den presentere en fortelling du ikke har møtt ennå. Så skriv hva som helst der, og gå videre. Når utkastet er ferdig, vet du hva fortellingen handler om, og da kan du gå tilbake og velge.\n\nSkriv så fem og lytt til dem. Her er tre for Ada.\n\n- **«Klokka var fire minutter på ett, og Ada hadde allerede snudd skiltet.»** Stillferdig. Den lover en fortelling om mennesker.\n- **«Klokka hadde stoppet på ti over to, og det var merkelig, for den hadde ligget under jorda siden mars.»** Den lover et mysterium, kanskje et spøkelse.\n- **«Bestefaren min ble begravet med tre ting, og en av dem ligger på disken min.»** Nå forteller Ada selv, og hun høres sint ut.\n\nIngen av dem er den riktige. Hver av dem åpner sin egen bok, så velg den du har lyst til å skrive. En første setning er et løfte, og den eneste dårlige er et løfte fortellingen ikke holder. Hvis første side er en spøkelseshistorie og resten handler om lekser, føler leseren seg lurt, uansett hvor gode leksene er."
  },
  {
   "heading": "Tre andre måter å begynne på",
   "body": "Gode åpninger ligner ikke på hverandre. Her er tre fra bøker som fortsatt blir lest.\n\n- **Et faktum som ikke kan stemme.** «Marley var død, for å begynne med det.» Det er [*Et juleeventyr*](/s/a-christmas-carol-classic) av Charles Dickens. «For å begynne med det» er det smarte. Hva kan komme etter død?\n- **En person ingen liker.** «Da Mary Lennox ble sendt til Misselthwaite Manor for å bo hos onkelen sin, sa alle at hun var det mest ubehagelige barnet noen hadde sett. Det var sant også.» Det er [*Den hemmelige hagen*](/s/the-secret-garden-ajflvk) av Frances Hodgson Burnett. Et barn blir sendt bort, og forfatteren nekter å være høflig om henne.\n- **En dør som lukkes.** «Det var umulig å gå noen tur den dagen.» Den kjenner du nå.\n\nÉn er en vits om døden, én er sladder, og én er en våt ettermiddag. Felles for dem er at alle lar deg sitte igjen med noe du vil vite.\n\nTa ei bok du er glad i, skriv av det første avsnittet for hånd, og skriv ved siden av hver setning hva den får deg til å lure på. Ti minutter med det lærer deg mer enn ei liste med regler, og du velger læreren selv."
  },
  {
   "heading": "Sjekk åpningen din",
   "body": "Gjør oppgaven nedenfor først. Les så siden din høyt, og se hvilke av disse du kan svare på.\n\n- Hva er annerledes i dag?\n- Hva vil noen i de første linjene, også om det er noe lite?\n- Hva står i veien?\n- Hvilken setning ville fått en fremmed til å lese den neste? Marker den. Er det den fjerde, prøv å begynne der.\n- Er det noe leseren kunne fått vite senere?\n- Holder resten av fortellingen det første side lover?\n\nEt «nei» er ingen feil. Vet du hvorfor du gjorde det, så la det stå.\n\nPå {{productName}} ser ingen fortellingen din før du publiserer et kapittel, så en dårlig åpning kan bli stående så lenge du trenger den. Stryker du noe og vil ha det tilbake, tar Historikk i redigeringen vare på tidligere versjoner i 90 dager. En setning du allerede er glad i, ligger tryggere under Ideer. Når du er klar til å slippe noen inn, legg ut første side i [forumet Første kapitler](/forums), og still ett spørsmål under: «Hva tror dere skjer videre?» Hvis folk gjetter, er de nysgjerrige. Hvis ingen har noe forslag, begynner kanskje fortellingen litt lenger ned."
  },
  {
   "heading": "Sammenlign jakka di med denne",
   "body": "Dette er ett mulig svar på oppgaven. Ditt blir annerledes, og det er hele poenget.\n\nÅpningene som måtte ut, var Sam på festen (ingenting har gått galt ennå) og Sam hjemme med tømte lommer (trygt, og han har hele natta). Denne ble igjen, for her har han omtrent to minutter.\n\n> Jakka hadde riktig farge og feil vekt.\n>\n> Sam merket det på bussen da han stakk hendene i lommene for å varme dem. I den venstre lå det nøkler, og de var ikke hans. I den høyre lå det et bilde, brettet to ganger.\n>\n> Han brettet det ut under lampa ved døra.\n>\n> Det var et bilde av huset hans. Noen hadde tatt det fra den andre siden av gata, om sommeren, og tegnet en liten ring rundt soveromsvinduet hans.\n>\n> «Neste holdeplass?» sa sjåføren.\n>\n> Sam så på stoppknappen. Han så på de fire andre på bussen.\n>\n> «Nei», sa han. «Bare kjør videre.»\n\nDen første setningen er nesten ingenting, ei jakke som kjennes feil. Så én ting om gangen: nøkler, et bilde, huset hans, ringen. Den slutter med et valg. Vi vet ikke hvem som eier jakka. På kartet har Sam og den personen ingen strek mellom seg ennå."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "«Det var jeg glad for: Jeg har aldri likt lange turer, minst av alt på kjølige ettermiddager.» Slik begynner andre avsnitt. Det første handlet bare om været. Med «jeg glad» trer et menneske inn i det, og hun føler ikke det du ventet. Har din egen åpning en utsikt eller en storm, så legg til én linje om hva noen føler om den, og la det bli en overraskelse.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "Feil jakke",
  "text": "Noen kommer hjem fra en fest i ei jakke som ikke er deres. Det ligger noe i lomma. Skriv tre åpninger på to eller tre linjer hver, og begynn hver av dem på et nytt tidspunkt av kvelden. Tegn kartet før du velger: Hvem eier jakka, og hva er den personen for den som har den på seg? Stryk to av åpningene, og skriv ned hvorfor. Fortsett så med den som er igjen, opptil omtrent 150 ord, og stopp når personen må bestemme noe. Når du er ferdig, sammenligner du med versjonen i steg 10.",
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
  "title": "Slik begynner du en fortelling: eksempler og en øvelse",
  "description": "Slik begynner du en fortelling: hvor du starter, åpningen av Jane Eyre linje for linje, en svak førsteside reparert steg for steg og en oppgave.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan begynder du en fortælling
select pg_temp.publish_guide_translation('how-to-start-a-story', 'da', $json${
 "title": "Sådan begynder du en fortælling",
 "summary": "Skil en berømt åbning ad, og se så en svag blive repareret trin for trin.",
 "subtitle": "Find det rigtige øjeblik at begynde i, skil åbningen af Jane Eyre ad, og reparér en svag førsteside trin for trin.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Begynd fortællingen lige før nogen skal træffe et valg. Noget er anderledes i dag, et menneske vil noget, og om et minut er de nødt til at gøre noget ved det. Alt det, der skete før, kan vente, til læseren er nysgerrig nok til at spørge.\n\nDet føles svært at begynde, fordi de fleste af os prøver at forklare hele verden, før noget får lov at ske i den. Det behøver du ikke. Læsere har det fint med at være lidt på vildspor, så længe de har selskab.\n\nDer er lige så mange måder at begynde på, som der er fortællinger, og du får nogle at se, der siger hinanden imod. Prøv dem på én side af din egen tekst, og behold den, der giver dig lyst til at skrive den næste side.",
 "steps": [
  {
   "heading": "Skil en berømt åbning ad: Jane Eyre",
   "body": "De fleste råd siger, at man aldrig skal begynde med vejret. Charlotte Brontë begynder [*Jane Eyre*](/s/jane-eyre-dyogyg) med regn. Jane er ti år og bor hos en tante, der ikke vil have hende. Se, hvad regnen skal bruges til.\n\n- **»Det var umuligt at gå en tur den dag.«** Vejret lukker en dør. Ingen kan gå ud, så alle er spærret inde i det samme hus.\n- **»Det var jeg glad for: Jeg har aldrig holdt af lange ture, slet ikke på kølige eftermiddage.«** Nu er der et menneske i regnen, og hun mener noget. Du lytter til nogen.\n- **»Mig havde hun fritaget for at være med i flokken.«** Tanten sidder ved kaminen med sine egne tre børn. Jane får besked på at holde sig væk. Det første ord i sætningen er »mig«, og hun står udenfor.\n- **»Hvad siger Bessie, jeg har gjort?«** Hendes første replik. Hun spørger om grunden, og det er præcis, hvad et barn i det hus ikke må.\n- **»Jeg frygtede ikke andet end at blive afbrudt, og det blev jeg alt for hurtigt. Døren til morgenstuen gik op.«** Jane har gemt sig bag et gardin med en bog. Hun har det eneste, hun ønskede sig, i cirka én side.\n\nHendes fætter kommer ind, han slår hende, og for første gang slår hun igen. Det bliver hun sendt væk for, og resten af bogen følger af det.\n\nFortællingen begynder altså en helt almindelig våd eftermiddag, få minutter før dagen holder op med at være almindelig. Regnen er ikke pynt. Den låser rummet."
  },
  {
   "heading": "Find øjeblikket lige før et valg",
   "body": "Før du leder efter en god første sætning, så led efter det rigtige minut. Begynd med at sige, hvem fortællingen handler om, og hvad der sker, i en eller to sætninger. Når du begynder på en ny fortælling på {{productName}}, spørger feltet til bagsideteksten om det samme: Hvem handler den om, og hvad sker der? Svar gerne før kapitel et, for så ser du hurtigt, om du har en fortælling endnu eller kun et sted og en stemning.\n\n> Ada på 15 reparerer ure i sin mors butik. En lørdag kommer en dreng ind med det ur, hendes morfar blev begravet med.\n\nSkriv så ned, hvad der sker, som en enkel liste i rækkefølge, og tag det med, der skete før side et.\n\n1. Morfar lærer hende at reparere ure.\n2. Han dør i marts og bliver begravet med sit eget ur på.\n3. Ada begynder at arbejde om lørdagen i sin mors butik.\n4. En dreng indleverer et ur. Det er morfars.\n5. Hun skal beslutte, hvad hun vil sige til ham.\n6. Hun finder ud af, hvordan han fik fat i det.\n\nStil nu tre spørgsmål til hver linje.\n\n- Er noget anderledes end i går?\n- Er nogen nødt til at gøre noget ved det?\n- Ville fortællingen give mening, hvis den begyndte her?\n\nLinje 2 er trist og vigtig, men den kræver ikke noget af Ada. Linje 6 er for sent, for så går vi glip af chokket. Linje 4 svarer ja tre gange, og linje 5 venter lige bagved.\n\nListen kan ligge på papir eller som begivenheder på tidslinjen i Story Atlas, den private plan, der følger med hver fortælling på {{productName}}. Åbn Handling, så Tidslinje, og giv hver begivenhed et nummer, for eksempel 1 til 6. Numrene holder rækkefølgen, så du kan begynde bogen ved linje 4 og stadig se linje 1 til 3 foran.\n\nHvis to linjer virker, så skriv et par sætninger af dem begge. Du kan mærke, hvilken der vil videre."
  },
  {
   "heading": "Tegn, hvem der hører sammen med hvem",
   "body": "En åbning får sin spænding fra mennesker, så se på dem, før du skriver den. Tag et stykke papir, skriv navnene, og sæt en streg mellem dem, der betyder noget for hinanden. Skriv på stregen, hvad det er.\n\n- Morfar **oplærte** Ada.\n- Adas mor **er datter af** morfar.\n- Ada **skjuler uret for** sin mor (snart).\n- Drengen og morfar: **ingen streg**.\n\nSe på den sidste. Drengen har uret, så der må være en streg, og ingen i butikken ved, hvad den er. Det hul er fortællingen. Har dit eget kort sådan et hul, så prøv at begynde så tæt på det, du kan.\n\nI Story Atlas er den tegning kortet over relationer. Tilføj dine karakterer, begynd med Ada og morfar, vælg så »Tilføj en relation« og en slags, for eksempel forælder, ven eller fjende. Passer ingen af dem, så vælg »Egen« og skriv med dine egne ord, for eksempel »står i gæld til«. De, der ikke har nogen streg, står under kortet ved »Ikke på kortet endnu«, og der ville drengen med uret stå. Familie, kærlighed og konflikt har hver sin streg, så du ser også, om alle i din fortælling kommer lidt for godt ud af det.\n\nÅbn så hver persons side, og udfyld to felter under »Indeni«: »Det, karakteren vil have« og »Hemmeligheder«. Ada vil hjem. Drengen vil have uret lavet i dag, og han vil ikke sige, hvorfor det skal være i dag. Nu har du to mennesker, der ikke begge kan få deres vilje, og du har ikke skrevet en sætning endnu.\n\nNogle planlægger aldrig den slags. De skriver scenen først og lærer menneskene i den at kende. Er du sådan, så tegn kortet bagefter, og se, hvad du har lavet."
  },
  {
   "heading": "Åbninger, du bør undgå, og hvorfor",
   "body": "Den første åbning, du finder på, er tit den, alle finder på. Skriv flere i en fart, to linjer hver, og streg dem ud, der ikke fortjener pladsen. Her er syv til Ada, med grunden til, at seks af dem røg.\n\n- **Hun vågner og tager tøj på.** Der er ikke sket noget endnu, og det kunne være hvem som helst i en hvilken som helst fortælling.\n- **En beskrivelse af gaden og butikken.** Der er ingen til stede, som går op i dem.\n- **En drøm om morfar.** Læseren når at blive bekymret, får at vide, at det ikke var rigtigt, og stoler lidt mindre på dig.\n- **Hvordan familien fik butikken.** Spændende senere, når vi gerne vil vide det. Vi kender ikke de mennesker endnu.\n- **»Giv mig den tilbage!« uden navne.** Højlydt, men vi ved ikke, hvem der råber, eller hvem vi skal holde med.\n- **Begravelsen.** En stærk scene. Den hører til længere inde, når vi ved, hvad uret betyder.\n- **Drengen lægger uret på disken.** Den beholder vi. Hun skal gøre noget inden for de næste ti sekunder.\n\nHver af de seks første kan virke i de rette hænder. *Jane Eyre* har lige vist dig en, der begynder med regn. Det afgørende er, om noget i åbningen presser nogen.\n\nSmid ikke de andre væk. Begravelsen og familiens historie får du brug for allerede i kapitel tre. Skriv en linje om hver af dem under Idéer i din plan, så er de der, når du skal bruge dem."
  },
  {
   "heading": "Reparér en svag åbning: streg opvarmningen, og tilføj et ønske",
   "body": "Her er et første udkast. Det er ikke dårligt. Det er en skribent, der gør sig klar til at skrive.\n\n> Ada vågnede klokken syv. Det var en kold, grå lørdag. Hun så på sit lange, brune hår i spejlet. Hun var femten og boede over et værksted med sin mor. Hendes morfar, som havde lært hende alt om ure, var død i marts og blevet begravet med sit yndlingsur, og hun savnede ham meget.\n>\n> Hun spiste morgenmad og gik ned i butikken. Det var en almindelig dag, indtil en dreng kom ind.\n\nDen sidste sætning afslører det. Når der står »det var en almindelig dag, indtil«, begynder fortællingen efter »indtil«. Så klip hen til drengen.\n\n> En dreng kom ind og lagde et ur på disken. Det var hendes morfars ur. Ada var chokeret, for han var blevet begravet med det i marts.\n\nNu sker der noget allerede i anden sætning. De linjer, du stregede, var ikke spildt, for du var nødt til at skrive dem for at lære hende at kende.\n\nÉn ting mangler. Læsere følger gerne et menneske, der vil noget, også før de ved, hvem det er. Det kan være noget småt. På sin side i planen vil Ada hjem. Så tag det med.\n\n> Klokken var fire minutter i et, og Ada havde allerede vendt skiltet, da drengen lagde et ur på disken.\n>\n> »Det er gået i stå,« sagde han.\n>\n> »Vi har lukket.«\n>\n> »Der står klokken et på døren.«\n\nVi får ikke hendes alder, hendes hår eller noget om morfar. Men vi ved, at hun bøjer reglerne en smule, og at drengen er stædig. Åbningen sætter også en fælde: Hun prøver at komme af med det ene menneske, som hun snart ikke vil lade gå."
  },
  {
   "heading": "Reparér den igen: luk det mærkelige langsomt ind",
   "body": "Det første udkast havde én overraskelse og gav den væk med mærkat på: »chokeret«. Siger du det på én gang, er det også ovre på én gang. Lad din karakter nå frem et skridt ad gangen, og lad læseren nå frem sammen med hende.\n\n> Hun tog det op, så han ville gå. Det var tungt, og nogen havde passet godt på det. Der var en ridse ved siden af sekstallet.\n>\n> Ada kendte den ridse. Hun havde lavet den, da hun var ni, med en skruetrækker, hun ikke måtte røre.\n>\n> »Hvor har du det her fra?«\n>\n> »Kan du lave det eller ej?«\n>\n> Sidst hun så det ur, sad det på morfars håndled, og manden fra bedemandsforretningen spurgte hendes mor, om han måtte lukke låget.\n\nSe på rækkefølgen: tungt, passet godt på, en ridse, *hendes* ridse, håndleddet, låget. Hvert skridt gør det næste værre. Ordet »chokeret« er væk, og ingen kommer til at savne det.\n\nAlt det vigtige fra det første udkast er med. Vi ved, at der var en morfar, at hun måtte være i nærheden af hans værktøj, og at han er død. Vi fik det at vide, mens der skete noget, så det føltes aldrig som information.\n\nEn anden skribent ville begynde med låget og arbejde sig baglæns. Det er en anden fortælling, og den kan blive god."
  },
  {
   "heading": "Skriv den første sætning til sidst",
   "body": "Den første sætning føles svær, fordi du beder den præsentere en fortælling, du ikke har mødt endnu. Så skriv hvad som helst dér, og kom videre. Når udkastet er færdigt, ved du, hvad fortællingen handler om, og så kan du gå tilbage og vælge.\n\nSkriv så fem, og lyt til dem. Her er tre til Ada.\n\n- **»Klokken var fire minutter i et, og Ada havde allerede vendt skiltet.«** Stille. Den lover en fortælling om mennesker.\n- **»Uret var gået i stå ti minutter over to, hvilket var mærkeligt, for det havde ligget under jorden siden marts.«** Den lover et mysterium, måske et spøgelse.\n- **»Min morfar blev begravet med tre ting, og en af dem ligger på min disk.«** Nu fortæller Ada selv, og hun lyder vred.\n\nIngen af dem er den rigtige. Hver af dem åbner sin egen bog, så vælg den, du har lyst til at skrive. En første sætning er et løfte, og den eneste dårlige er et løfte, som fortællingen ikke holder. Hvis første side er en spøgelseshistorie, og resten handler om lektier, føler læseren sig snydt, uanset hvor gode lektierne er."
  },
  {
   "heading": "Tre andre måder at begynde en fortælling på",
   "body": "Gode åbninger ligner ikke hinanden. Her er tre fra bøger, som stadig bliver læst.\n\n- **En kendsgerning, der ikke kan passe.** »Marley var død, til at begynde med.« Det er [*Et juleeventyr*](/s/a-christmas-carol-classic) af Charles Dickens. »Til at begynde med« er det kloge. Hvad kan der komme efter død?\n- **Et menneske, ingen kan lide.** »Da Mary Lennox blev sendt til Misselthwaite Manor for at bo hos sin onkel, sagde alle, at hun var det mest ubehagelige barn, man nogensinde havde set. Det passede også.« Det er [*Den hemmelige have*](/s/the-secret-garden-ajflvk) af Frances Hodgson Burnett. Et barn bliver sendt væk, og forfatteren nægter at være høflig om hende.\n- **En dør, der lukkes.** »Det var umuligt at gå en tur den dag.« Den kender du nu.\n\nDen ene er en vittighed om døden, den anden er sladder, og den tredje er en våd eftermiddag. Fælles for dem er, at de alle efterlader dig med noget, du gerne vil vide.\n\nTag en bog, du elsker, skriv det første afsnit af i hånden, og skriv ud for hver sætning, hvad den får dig til at undre dig over. Ti minutter med det lærer dig mere end en liste med regler, og du vælger selv din lærer."
  },
  {
   "heading": "Tjek din åbning",
   "body": "Lav øvelsen nedenfor først. Læs så din side højt, og se, hvilke af de her du kan svare på.\n\n- Hvad er anderledes i dag?\n- Hvad vil nogen i de første linjer, også selv om det er noget småt?\n- Hvad står i vejen?\n- Hvilken sætning ville få en fremmed til at læse den næste? Markér den. Er det den fjerde, så prøv at begynde dér.\n- Er der noget, læseren kunne få at vide senere?\n- Holder resten af fortællingen det, første side lover?\n\nEt »nej« er ikke en fejl. Ved du, hvorfor du gjorde det, så lad det stå.\n\nPå {{productName}} ser ingen din fortælling, før du publicerer et kapitel, så en dårlig åbning kan blive stående, så længe du har brug for den. Streger du noget og vil have det igen, gemmer Historik i editoren tidligere versioner i 90 dage. En sætning, du allerede elsker, ligger mere sikkert under Idéer. Når du er klar til at lukke nogen ind, så læg første side op i [forummet Første kapitler](/forums), og stil ét spørgsmål under den: »Hvad tror I, der sker nu?« Hvis folk gætter, er de nysgerrige. Har ingen et bud, begynder fortællingen måske lidt længere nede."
  },
  {
   "heading": "Sammenlign din jakke med den her",
   "body": "Det her er ét muligt svar på øvelsen. Dit bliver anderledes, og det er hele meningen.\n\nDe åbninger, der røg, var Sam til festen (intet er gået galt endnu) og Sam derhjemme med tømte lommer (trygt, og han har hele natten). Den her blev, for her har han cirka to minutter.\n\n> Jakken havde den rigtige farve og den forkerte vægt.\n>\n> Sam mærkede det i bussen, da han stak hænderne i lommerne for at varme dem. I den venstre lå der nøgler, og de var ikke hans. I den højre lå der et foto, foldet to gange.\n>\n> Han foldede det ud under lampen ved døren.\n>\n> Det var et billede af hans hus. Nogen havde taget det fra den anden side af gaden, om sommeren, og tegnet en lille cirkel om vinduet til hans værelse.\n>\n> »Næste stop?« sagde chaufføren.\n>\n> Sam så på stopknappen. Han så på de fire andre i bussen.\n>\n> »Nej,« sagde han. »Bare kør videre.«\n\nDen første sætning er næsten ingenting, en jakke, der føles forkert. Så én ting ad gangen: nøgler, et foto, hans hus, cirklen. Den slutter med et valg. Vi ved ikke, hvis jakken er. På kortet har Sam og den person ingen streg mellem sig endnu."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "»Det var jeg glad for: Jeg har aldrig holdt af lange ture, slet ikke på kølige eftermiddage.« Sådan begynder andet afsnit. Det første handlede kun om vejret. Med »jeg glad« træder et menneske ind i det, og hun føler ikke det, du ventede. Har din egen åbning en udsigt eller en storm, så tilføj én linje om, hvad nogen føler ved den, og lad det være en overraskelse.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "Den forkerte jakke",
  "text": "Nogen kommer hjem fra en fest i en jakke, der ikke er deres. Der ligger noget i lommen. Skriv tre åbninger på to eller tre linjer hver, og begynd hver af dem på et nyt tidspunkt af aftenen. Tegn kortet, før du vælger: Hvem ejer jakken, og hvad er de for den, der har den på? Streg to af åbningerne, og skriv ned hvorfor. Fortsæt så med den, der er tilbage, op til cirka 150 ord, og stop, når personen skal beslutte noget. Når du er færdig, sammenligner du med versionen i trin 10.",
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
  "title": "Sådan begynder du en fortælling: eksempler og en øvelse",
  "description": "Sådan begynder du en fortælling: hvor du starter, åbningen af Jane Eyre linje for linje, en svag førsteside repareret trin for trin og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- de: Eine Geschichte anfangen
select pg_temp.publish_guide_translation('how-to-start-a-story', 'de', $json${
 "title": "Eine Geschichte anfangen",
 "summary": "Nimm einen berühmten Anfang auseinander und sieh dann zu, wie ein schwacher Schritt für Schritt besser wird.",
 "subtitle": "Finde den richtigen Moment für den Einstieg, nimm den Anfang von Jane Eyre auseinander und repariere eine schwache erste Seite Schritt für Schritt.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Fang eine Geschichte kurz vor einer Entscheidung an. Heute ist etwas anders, ein Mensch will etwas, und in einer Minute muss er handeln. Alles, was vorher war, kann warten, bis man beim Lesen neugierig genug ist, danach zu fragen.\n\nAnfangen fühlt sich schwer an, weil die meisten von uns erst die ganze Welt erklären wollen, bevor darin etwas passieren darf. Das musst du nicht. Wer liest, ist gern ein bisschen verloren, solange jemand dabei ist.\n\nEs gibt so viele Anfänge wie Geschichten, und einige, die du gleich siehst, widersprechen einander. Probier sie auf einer eigenen Seite aus und behalte den, nach dem du die nächste Seite schreiben willst.",
 "steps": [
  {
   "heading": "Einen berühmten Anfang auseinandernehmen: Jane Eyre",
   "body": "Fast überall heißt es: Fang nie mit dem Wetter an. Charlotte Brontë beginnt [*Jane Eyre*](/s/jane-eyre-dyogyg) mit Regen. Jane ist zehn und lebt bei einer Tante, die sie nicht haben will. Achte darauf, wozu der Regen da ist.\n\n- **„An einen Spaziergang war an diesem Tag nicht zu denken.“** Das Wetter macht eine Tür zu. Niemand kann hinaus, also sitzen alle in einem Haus fest.\n- **„Ich war froh darüber: Lange Spaziergänge mochte ich nie, schon gar nicht an kühlen Nachmittagen.“** Jetzt steht ein Mensch im Regen, und er hat eine Meinung. Du hörst jemandem zu.\n- **„Mich hatte sie davon befreit, mich zu der Gruppe zu setzen.“** Die Tante sitzt mit ihren eigenen drei Kindern am Kamin. Jane soll wegbleiben. Das erste Wort im Satz ist „mich“, und sie steht draußen.\n- **„Was soll ich denn getan haben, sagt Bessie?“** Ihr erster Satz in wörtlicher Rede. Sie fragt nach dem Grund, und genau das darf ein Kind in diesem Haus nicht.\n- **„Ich fürchtete nichts als eine Störung, und die kam zu früh. Die Tür zum Frühstückszimmer ging auf.“** Jane hat sich mit einem Buch hinter einem Vorhang versteckt. Sie hat das Einzige, was sie wollte, ungefähr eine Seite lang.\n\nIhr Cousin kommt herein, er schlägt sie, und zum ersten Mal schlägt sie zurück. Dafür wird sie weggeschickt, und daraus folgt der Rest des Buches.\n\nDie Geschichte beginnt also an einem ganz normalen nassen Nachmittag, ein paar Minuten bevor der Tag aufhört, normal zu sein. Der Regen ist keine Verzierung. Er schließt das Zimmer ab."
  },
  {
   "heading": "Den Moment kurz vor einer Entscheidung finden",
   "body": "Bevor du einen guten ersten Satz suchst, such die richtige Minute. Sag zuerst in ein oder zwei Sätzen, um wen es geht und was passiert. Dasselbe fragt das Feld für den Klappentext, wenn du auf {{productName}} eine neue Geschichte anlegst. Die Antwort lohnt sich vor Kapitel eins. Du merkst schnell, ob du schon eine Geschichte hast oder nur einen Ort und eine Stimmung.\n\n> Ada, 15, repariert Uhren im Laden ihrer Mutter. An einem Samstag bringt ein Junge die Uhr, mit der ihr Großvater begraben wurde.\n\nSchreib dann der Reihe nach auf, was passiert, auch das vor Seite eins.\n\n1. Ihr Großvater bringt ihr bei, Uhren zu reparieren.\n2. Er stirbt im März und wird mit seiner Uhr begraben.\n3. Ada arbeitet jetzt samstags im Laden ihrer Mutter.\n4. Ein Junge bringt eine Uhr zur Reparatur. Es ist die ihres Großvaters.\n5. Sie muss entscheiden, was sie ihm sagt.\n6. Sie erfährt, wie er an die Uhr gekommen ist.\n\nStell jetzt zu jeder Zeile drei Fragen.\n\n- Ist etwas anders als gestern?\n- Muss jemand etwas tun?\n- Könnte man der Geschichte folgen, wenn sie hier anfinge?\n\nZeile 2 ist traurig und wichtig, verlangt aber nichts von Ada. Zeile 6 ist zu spät, der Schock wäre vorbei. Zeile 4 sagt dreimal Ja, und Zeile 5 wartet gleich dahinter.\n\nDie Liste passt auf Papier oder in den Story Atlas, den privaten Plan zu jeder Geschichte auf {{productName}}. Öffne „Handlungsstrang“, dann „Zeitachse“, und gib jedem Ereignis eine Nummer, hier 1 bis 6. So bleibt die Reihenfolge erhalten: Das Buch kann bei Zeile 4 anfangen, und du siehst trotzdem die Zeilen 1 bis 3 davor.\n\nWenn zwei Zeilen funktionieren, schreib von beiden ein paar Sätze. Du spürst, welche weiterwill."
  },
  {
   "heading": "Aufzeichnen, wer mit wem verbunden ist",
   "body": "Der Druck in einem Anfang kommt von den Menschen, also schau sie dir vorher an. Schreib die Namen auf ein Blatt und zieh eine Linie zwischen allen, die einander etwas bedeuten. Schreib auf die Linie, was es ist.\n\n- Der Großvater **war der Lehrer von** Ada.\n- Adas Mutter **ist die Tochter von** ihm.\n- Ada **versteckt die Uhr vor** ihrer Mutter (bald).\n- Der Junge und der Großvater: **keine Linie**.\n\nSchau auf die letzte Zeile. Der Junge hat die Uhr, also muss es eine Linie geben, und niemand im Laden kennt sie. Diese Lücke ist die Geschichte. Hat deine Karte so eine Lücke, dann fang so nah daran an, wie du kannst.\n\nIm Story Atlas heißt die Zeichnung Beziehungskarte. Leg deine Figuren an, zuerst Ada und ihren Großvater, wähle „Beziehung hinzufügen“ und eine Art, etwa Elternteil, Freundschaft oder Feindschaft. Passt nichts, nimm „Eigene“ und schreib es selbst, zum Beispiel „steht in der Schuld von“. Wer keine Linie hat, steht unter der Karte bei „Noch nicht auf der Karte“, so wie der Junge mit der Uhr. Familie, Liebe und Konflikt haben verschiedene Linien. So fällt dir auch auf, wenn sich alle ein bisschen zu gut verstehen.\n\nÖffne dann die Seite jeder Figur und füll unter „Innenleben“ zwei Felder aus: „Was die Figur will“ und „Geheimnisse“. Ada will nach Hause. Der Junge will die Uhr heute repariert haben und sagt nicht, warum heute. Beide können nicht ihren Willen bekommen, und du hast noch keinen Satz geschrieben.\n\nManche planen so etwas nie. Sie schreiben zuerst die Szene und lernen darin die Menschen kennen. Wenn das zu dir passt, zeichne die Karte danach und schau, was du gemacht hast."
  },
  {
   "heading": "Anfänge, die du besser lässt, und warum",
   "body": "Die erste Idee für einen Anfang ist oft die, die alle haben. Schreib schnell mehrere, je zwei Zeilen, und streich, was seinen Platz nicht verdient. Hier sind sieben für Ada, mit dem Grund, warum sechs davon rausflogen.\n\n- **Sie wacht auf und zieht sich an.** Noch ist nichts passiert, und es könnte jedes Mädchen in jeder Geschichte sein.\n- **Eine Beschreibung der Straße und des Ladens.** Es ist niemand da, dem daran etwas liegt.\n- **Ein Traum vom Großvater.** Man macht sich Sorgen, erfährt, dass es nicht echt war, und vertraut dir ein bisschen weniger.\n- **Wie die Familie zu dem Laden kam.** Später interessant, wenn wir es wissen wollen. Noch kennen wir diese Leute nicht.\n- **„Gib sie zurück!“ ohne Namen.** Laut, aber wir wissen nicht, wer da schreit und zu wem wir halten sollen.\n- **Die Beerdigung.** Eine starke Szene. Sie gehört weiter nach hinten, wenn wir wissen, was die Uhr bedeutet.\n- **Der Junge legt die Uhr auf den Ladentisch.** Bleibt. Ada muss in den nächsten zehn Sekunden etwas tun.\n\nJeder der ersten sechs kann in den richtigen Händen funktionieren. *Jane Eyre* hat dir gerade einen mit Regen gezeigt. Entscheidend ist, ob im Anfang etwas auf jemanden drückt.\n\nWirf die anderen nicht weg. Die Beerdigung und die Familiengeschichte kannst du schon in Kapitel drei brauchen. Schreib zu jedem eine Zeile unter „Ideen“ in deinen Plan, dann sind sie da, wenn du sie brauchst."
  },
  {
   "heading": "Einen schwachen Anfang reparieren: Aufwärmen streichen, Wunsch dazu",
   "body": "Hier ist ein erster Entwurf. Er ist nicht schlecht. Da macht sich jemand bereit zum Schreiben.\n\n> Ada wachte um sieben auf. Es war ein kalter, grauer Samstag. Im Spiegel betrachtete sie ihr langes braunes Haar. Sie war fünfzehn und wohnte mit ihrer Mutter über einer Werkstatt. Ihr Großvater, der ihr alles über Uhren beigebracht hatte, war im März gestorben und mit seiner Lieblingsuhr begraben worden, und sie vermisste ihn sehr.\n>\n> Sie frühstückte und ging in den Laden hinunter. Es war ein ganz normaler Tag, bis ein Junge hereinkam.\n\nDer letzte Satz verrät es. Wo „Es war ein ganz normaler Tag, bis“ steht, fängt die Geschichte nach dem „bis“ an. Also spring gleich zu dem Jungen.\n\n> Ein Junge kam herein und legte eine Uhr auf den Ladentisch. Es war die Uhr ihres Großvaters. Ada war schockiert, denn er war im März mit ihr begraben worden.\n\nSchon im zweiten Satz ist etwas los. Die gestrichenen Zeilen waren nicht umsonst, denn du musstest sie schreiben, um Ada kennenzulernen.\n\nEins fehlt noch. Beim Lesen folgt man gern einem Menschen, der etwas will, auch wenn man ihn noch nicht kennt. Es darf etwas Kleines sein. Auf ihrer Seite im Plan will Ada nach Hause. Also nimm das hinein.\n\n> Es war vier Minuten vor eins, und Ada hatte das Schild schon umgedreht, als der Junge eine Uhr auf den Ladentisch legte.\n>\n> „Sie ist stehen geblieben“, sagte er.\n>\n> „Wir haben zu.“\n>\n> „An der Tür steht ein Uhr.“\n\nAlter, Haare und Großvater kommen nicht vor. Dafür wissen wir, dass sie die Regeln ein bisschen biegt und dass der Junge stur ist. Außerdem steht da eine Falle: Sie will ausgerechnet den Menschen loswerden, den sie gleich nicht mehr gehen lassen will."
  },
  {
   "heading": "Noch einmal reparieren: Das Seltsame langsam hereinlassen",
   "body": "Der erste Entwurf hatte eine Überraschung und verriet sie mit Etikett: „schockiert“. Wer alles auf einmal sagt, hat es auch auf einmal hinter sich. Lass deine Figur Schritt für Schritt darauf kommen, und lass uns mit ihr ankommen.\n\n> Sie nahm die Uhr in die Hand, damit er endlich ging. Sie war schwer, und jemand hatte sie gut gepflegt. Neben der Sechs war ein Kratzer.\n>\n> Ada kannte diesen Kratzer. Sie hatte ihn selbst gemacht, mit neun, mit einem Schraubenzieher, den sie nicht anfassen durfte.\n>\n> „Wo hast du die her?“\n>\n> „Kannst du sie reparieren oder nicht?“\n>\n> Als sie die Uhr das letzte Mal gesehen hatte, war sie am Handgelenk ihres Großvaters gewesen, und der Mann vom Bestattungsinstitut hatte ihre Mutter gefragt, ob er den Deckel schließen dürfe.\n\nSchau dir die Reihenfolge an: schwer, gepflegt, ein Kratzer, *ihr* Kratzer, das Handgelenk, der Deckel. Jeder Schritt macht den nächsten schlimmer. Das Wort „schockiert“ ist weg, und niemand wird es vermissen.\n\nAlles Wichtige aus dem ersten Entwurf ist da. Wir wissen, dass es einen Großvater gab, dass sie an sein Werkzeug durfte und dass er tot ist. Wir haben es erfahren, während etwas passierte, darum klang es nie nach Information.\n\nJemand anders würde mit dem Deckel anfangen und rückwärts erzählen. Das ist eine andere Geschichte, und sie kann gut werden."
  },
  {
   "heading": "Den ersten Satz zuletzt schreiben",
   "body": "Der erste Satz fühlt sich schwer an, weil er eine Geschichte vorstellen soll, die du noch gar nicht kennst. Schreib also irgendeinen hin und mach weiter. Wenn der Entwurf fertig ist, weißt du, worum es geht, und kannst zurückkommen und wählen.\n\nSchreib dann fünf und hör sie dir an. Hier sind drei für Ada.\n\n- **„Es war vier Minuten vor eins, und Ada hatte das Schild schon umgedreht.“** Leise. Er verspricht eine Geschichte über Menschen.\n- **„Die Uhr war um zehn nach zwei stehen geblieben, was seltsam war, denn sie lag seit März unter der Erde.“** Er verspricht ein Rätsel, vielleicht einen Geist.\n- **„Mein Großvater wurde mit drei Dingen begraben, und eins davon liegt auf meinem Ladentisch.“** Jetzt erzählt Ada selbst, und sie klingt wütend.\n\nKeiner davon ist der richtige. Jeder schlägt ein anderes Buch auf, also nimm den, dessen Buch du schreiben willst. Ein erster Satz ist ein Versprechen, und schlecht ist nur eins, das die Geschichte nicht hält. Wenn die erste Seite eine Geistergeschichte ist und der Rest von Hausaufgaben handelt, fühlt man sich betrogen, egal wie gut die Hausaufgaben sind."
  },
  {
   "heading": "Drei weitere Arten, eine Geschichte anzufangen",
   "body": "Gute Anfänge sehen sich nicht ähnlich. Hier sind drei aus Büchern, die bis heute gelesen werden.\n\n- **Eine Tatsache, die nicht stimmen kann.** „Marley war tot, damit wollen wir anfangen.“ Das ist [*Eine Weihnachtsgeschichte*](/s/a-christmas-carol-classic) von Charles Dickens. „Damit wollen wir anfangen“ ist das Schlaue daran. Was soll nach tot noch kommen?\n- **Ein Mensch, den niemand mag.** „Als Mary Lennox nach Misselthwaite Manor geschickt wurde, um bei ihrem Onkel zu leben, sagten alle, ein so unangenehmes Kind habe man noch nie gesehen. Es stimmte auch.“ Das ist [*Der geheime Garten*](/s/the-secret-garden-ajflvk) von Frances Hodgson Burnett. Ein Kind wird weggeschickt, und die Autorin weigert sich, höflich über sie zu reden.\n- **Eine Tür, die zugeht.** „An einen Spaziergang war an diesem Tag nicht zu denken.“ Den kennst du schon.\n\nEiner ist ein Witz über den Tod, einer ist Klatsch und einer ist ein nasser Nachmittag. Gemeinsam ist ihnen, dass du danach etwas wissen willst.\n\nNimm ein Buch, das du liebst, schreib den ersten Absatz mit der Hand ab und notiere neben jedem Satz, welche Frage er dir in den Kopf setzt. Zehn Minuten davon bringen dir mehr bei als eine Liste mit Regeln, und du suchst dir aus, von wem du lernst."
  },
  {
   "heading": "Deinen Anfang prüfen",
   "body": "Mach zuerst die Übung unten. Lies deine Seite dann laut vor und schau, welche Fragen du beantworten kannst.\n\n- Was ist heute anders?\n- Was will jemand in den ersten Zeilen, auch wenn es etwas Kleines ist?\n- Was steht im Weg?\n- Bei welchem Satz würden Fremde weiterlesen? Markiere ihn. Ist es der vierte, dann fang probeweise dort an.\n- Gibt es etwas, das man auch später erfahren könnte?\n- Hält der Rest der Geschichte, was die erste Seite verspricht?\n\nEin „Nein“ ist kein Fehler. Wenn du weißt, warum du es so gemacht hast, lass es stehen.\n\nAuf {{productName}} sieht niemand deine Geschichte, bevor du ein Kapitel veröffentlichst. Ein schlechter Anfang darf also bleiben, solange du ihn brauchst. Wenn du etwas streichst und zurückhaben willst: „Verlauf“ im Editor hebt frühere Versionen 90 Tage auf. Ein Satz, den du schon liebst, ist unter „Ideen“ besser aufgehoben. Wenn du jemanden hereinlassen willst, stell die erste Seite ins [Forum Erste Kapitel](/forums) und stell eine Frage darunter: „Was glaubt ihr, wie es weitergeht?“ Wer rät, ist neugierig. Rät niemand, dann beginnt die Geschichte vielleicht ein Stück weiter unten."
  },
  {
   "heading": "Deine Jacke mit dieser vergleichen",
   "body": "Das ist eine mögliche Lösung der Übung. Deine sieht anders aus, und genau darum geht es.\n\nGestrichen wurden Sam auf der Party (noch ist nichts schiefgegangen) und Sam zu Hause mit leeren Taschen (sicher, und er hat die ganze Nacht Zeit). Dieser Anfang blieb, denn hier hat er ungefähr zwei Minuten.\n\n> Die Jacke hatte die richtige Farbe und das falsche Gewicht.\n>\n> Sam merkte es im Bus, als er die Hände in die Taschen steckte, um sie zu wärmen. In der linken waren Schlüssel, und es waren nicht seine. In der rechten war ein Foto, zweimal gefaltet.\n>\n> Er faltete es unter der Lampe an der Tür auseinander.\n>\n> Es war ein Bild von seinem Haus. Jemand hatte es von der anderen Straßenseite aus aufgenommen, im Sommer, und einen kleinen Kreis um sein Zimmerfenster gemalt.\n>\n> „Nächste Haltestelle?“, fragte der Fahrer.\n>\n> Sam sah auf den Halteknopf. Er sah die vier anderen Leute im Bus an.\n>\n> „Nein“, sagte er. „Fahren Sie weiter.“\n\nDer erste Satz ist fast nichts, eine Jacke, die sich falsch anfühlt. Dann kommt eins nach dem anderen: Schlüssel, ein Foto, sein Haus, der Kreis. Am Ende steht eine Entscheidung. Wir wissen nicht, wem die Jacke gehört. Auf der Karte gibt es zwischen Sam und diesem Menschen noch keine Linie."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "„Ich war froh darüber: Lange Spaziergänge mochte ich nie, schon gar nicht an kühlen Nachmittagen.“ So beginnt der zweite Absatz. Im ersten ging es nur ums Wetter. Mit „Ich war froh“ tritt ein Mensch hinein und fühlt nicht das, was du erwartet hast. Hat dein eigener Anfang eine Aussicht oder einen Sturm, dann füg eine Zeile hinzu, was jemand dabei fühlt, und mach eine Überraschung daraus.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "Die falsche Jacke",
  "text": "Jemand kommt in einer fremden Jacke von einer Party nach Hause. In der Tasche steckt etwas. Schreib drei Anfänge, je zwei oder drei Zeilen, und lass jeden zu einer anderen Zeit des Abends beginnen. Zeichne die Karte, bevor du wählst: Wem gehört die Jacke, und was verbindet diesen Menschen mit dem, der sie trägt? Streich zwei Anfänge und schreib auf, warum. Mach dann mit dem dritten weiter, bis ungefähr 150 Wörter, und hör auf, wenn eine Entscheidung ansteht. Vergleiche danach mit der Fassung in Schritt 10.",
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
  "title": "Eine Geschichte anfangen: Beispiele und eine Übung",
  "description": "Wie fängt man eine Geschichte an? Der richtige Moment, der Anfang von Jane Eyre Zeile für Zeile, eine schwache erste Seite repariert und eine Übung.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Commencer une histoire
select pg_temp.publish_guide_translation('how-to-start-a-story', 'fr', $json${
 "title": "Commencer une histoire",
 "summary": "Démonte un début célèbre, puis regarde un début faible s’améliorer étape par étape.",
 "subtitle": "Trouve le bon moment pour commencer, démonte le début de Jane Eyre et répare une première page faible, étape par étape.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Commence une histoire juste avant que quelqu’un doive faire un choix. Quelque chose est différent aujourd’hui, une personne veut quelque chose, et dans une minute il va falloir agir. Tout ce qui s’est passé avant peut attendre que l’on ait assez envie de le savoir.\n\nCommencer semble difficile parce qu’on essaie presque tous d’expliquer le monde entier avant de laisser quoi que ce soit y arriver. Ce n’est pas nécessaire. On accepte très bien d’être un peu perdu en lisant, du moment qu’on est avec quelqu’un.\n\nIl y a autant de débuts que d’histoires, et tu vas en voir quelques-uns qui se contredisent. Essaie-les sur une page à toi et garde celui qui te donne envie d’écrire la page suivante.",
 "steps": [
  {
   "heading": "Démonter un début célèbre : Jane Eyre",
   "body": "On conseille presque toujours de ne pas commencer par la météo. Charlotte Brontë commence [*Jane Eyre*](/s/jane-eyre-dyogyg) par la pluie. Jane a dix ans et vit chez une tante qui ne veut pas d’elle. Regarde à quoi sert la pluie.\n\n- **« Impossible d’aller se promener ce jour-là. »** Le temps ferme une porte. Personne ne peut sortir, tout le monde est coincé dans la même maison.\n- **« J’en étais contente : je n’ai jamais aimé les longues promenades, surtout par les après-midi froids. »** Il y a maintenant quelqu’un sous cette pluie, avec un avis. Tu écoutes une personne.\n- **« Moi, elle m’avait dispensée de me joindre au groupe. »** La tante est près du feu avec ses trois enfants à elle. Jane a l’ordre de rester à l’écart. Le premier mot de la phrase est « moi », et elle est dehors.\n- **« Qu’est-ce que Bessie dit que j’ai fait ? »** Sa première réplique. Elle demande la raison, et c’est exactement ce qu’une enfant n’a pas le droit de faire dans cette maison.\n- **« Je ne craignais que d’être interrompue, et cela vint trop tôt. La porte de la petite salle à manger s’ouvrit. »** Jane s’est cachée derrière un rideau avec un livre. Elle a la seule chose qu’elle voulait, pendant une page environ.\n\nSon cousin entre, il la frappe, et pour la première fois elle rend le coup. On la renvoie pour ça, et tout le reste du livre en découle.\n\nL’histoire commence donc un après-midi mouillé comme les autres, quelques minutes avant que la journée cesse d’être comme les autres. La pluie n’est pas un décor. Elle ferme la pièce à clé."
  },
  {
   "heading": "Trouver le moment juste avant un choix",
   "body": "Avant de chercher une belle première phrase, cherche la bonne minute. Dis d’abord de qui parle l’histoire et ce qui se passe, en une ou deux phrases. Quand tu crées une histoire sur {{productName}}, la case du résumé te pose la même question. Réponds-y avant le chapitre un : tu verras vite si tu as déjà une histoire, ou seulement un lieu et une ambiance.\n\n> Ada, 15 ans, répare des montres dans la boutique de sa mère. Un samedi, un garçon apporte la montre avec laquelle son grand-père a été enterré.\n\nPuis note ce qui se passe, dans l’ordre, y compris avant la page un.\n\n1. Son grand-père lui apprend à réparer les montres.\n2. Il meurt en mars et on l’enterre avec sa montre.\n3. Ada commence à travailler le samedi dans la boutique de sa mère.\n4. Un garçon apporte une montre à réparer. C’est celle de son grand-père.\n5. Elle doit décider quoi lui dire.\n6. Elle découvre comment il l’a eue.\n\nPose maintenant trois questions à chaque ligne.\n\n- Est-ce que quelque chose a changé depuis hier ?\n- Est-ce que quelqu’un doit agir ?\n- Est-ce qu’on comprendrait l’histoire si elle commençait ici ?\n\nLa ligne 2 est triste et importante, mais elle ne demande rien à Ada. La ligne 6 arrive trop tard, on raterait le choc. La ligne 4 répond oui trois fois, et la ligne 5 attend juste derrière.\n\nGarde la liste sur papier, ou dans le Story Atlas, le plan privé de chaque histoire sur {{productName}}. Ouvre « Intrigue », puis « Chronologie », et donne un numéro à chaque événement, ici de 1 à 6. Les numéros gardent l’ordre : tu peux commencer le livre à la ligne 4 et voir encore les lignes 1 à 3 avant elle.\n\nSi deux lignes marchent, écris quelques phrases de chacune. Tu sentiras laquelle a envie de continuer."
  },
  {
   "heading": "Dessiner qui est lié à qui",
   "body": "La tension d’un début vient des gens, alors regarde-les avant de l’écrire. Prends une feuille, écris les noms et tire un trait entre ceux qui comptent l’un pour l’autre. Écris sur le trait ce qui les lie.\n\n- Son grand-père **a formé** Ada.\n- La mère d’Ada **est la fille du** grand-père.\n- Ada **cache la montre à** sa mère (bientôt).\n- Le garçon et le grand-père : **aucun trait**.\n\nRegarde le dernier. Le garçon a la montre, donc il y a forcément un trait, et personne dans la boutique ne sait lequel. Ce trou, c’est l’histoire. Si ta carte en a un, essaie de commencer aussi près que possible.\n\nDans le Story Atlas, ce dessin s’appelle la carte des relations. Ajoute tes personnages, d’abord Ada et son grand-père, puis choisis « Ajouter une relation » et un type : parent, ami, ennemi. Si rien ne convient, prends « Personnalisée » et écris tes mots, comme « a une dette envers ». Les personnages sans trait sont listés sous la carte, à « Pas encore sur la carte », et le garçon à la montre y serait. La famille, l’amour et le conflit ont des traits différents : tu vois aussi si tout le monde s’entend un peu trop bien.\n\nOuvre ensuite la page de chacun et remplis deux cases sous « À l’intérieur » : « Ce que veut le personnage » et « Secrets ». Ada veut rentrer chez elle. Le garçon veut sa montre aujourd’hui et refuse de dire pourquoi aujourd’hui. Ils ne peuvent pas gagner tous les deux, et tu n’as pas encore écrit une phrase.\n\nCertains ne préparent jamais rien de tout ça. Ils écrivent la scène et y rencontrent les gens. Si c’est ton cas, dessine la carte après et regarde ce que tu as fait."
  },
  {
   "heading": "Les débuts à éviter, et pourquoi",
   "body": "La première idée de début est souvent celle de tout le monde. Écris-en plusieurs très vite, deux lignes chacune, et barre celles qui ne méritent pas leur place. En voici sept pour Ada, avec la raison qui en a fait tomber six.\n\n- **Elle se réveille et s’habille.** Rien ne s’est encore passé, et ce pourrait être n’importe quelle fille dans n’importe quelle histoire.\n- **Une description de la rue et de la boutique.** Il n’y a personne pour s’y intéresser.\n- **Un rêve sur son grand-père.** On s’inquiète, on apprend que ce n’était pas vrai, et on te fait un peu moins confiance.\n- **Comment la famille a eu la boutique.** Intéressant plus tard, quand on voudra le savoir. On ne connaît pas encore ces gens.\n- **« Rends-la-moi ! » sans aucun nom.** Ça crie, mais on ne sait pas qui, ni de quel côté se mettre.\n- **L’enterrement.** Une scène forte. Sa place est plus loin, quand on saura ce que la montre représente.\n- **Le garçon pose la montre sur le comptoir.** On garde. Ada doit faire quelque chose dans les dix secondes.\n\nChacun des six premiers peut marcher entre de bonnes mains. *Jane Eyre* vient de t’en montrer un qui commence par la pluie. Ce qui compte, c’est que quelque chose, dans ce début, pèse sur quelqu’un.\n\nNe jette pas les autres. L’enterrement et l’histoire de la famille te serviront dès le chapitre trois. Écris une ligne sur chacun dans « Idées », dans ton plan, et tu les retrouveras au bon moment."
  },
  {
   "heading": "Réparer un début faible : couper l’échauffement, ajouter une envie",
   "body": "Voici un premier jet. Il n’est pas mauvais. C’est quelqu’un qui se prépare à écrire.\n\n> Ada se réveilla à sept heures. C’était un samedi froid et gris. Dans le miroir, elle regarda ses longs cheveux bruns. Elle avait quinze ans et habitait avec sa mère au-dessus d’un atelier de réparation. Son grand-père, qui lui avait tout appris sur les montres, était mort en mars, on l’avait enterré avec sa montre préférée, et il lui manquait beaucoup.\n>\n> Elle prit son petit-déjeuner et descendit à la boutique. C’était une journée normale, jusqu’à ce qu’un garçon entre.\n\nLa dernière phrase vend la mèche. Quand tu lis « c’était une journée normale, jusqu’à ce que », l’histoire commence après. Coupe donc jusqu’au garçon.\n\n> Un garçon entra et posa une montre sur le comptoir. C’était la montre de son grand-père. Ada fut choquée, car on l’avait enterré avec en mars.\n\nIl se passe quelque chose dès la deuxième phrase. Les lignes coupées n’étaient pas perdues : il fallait les écrire pour connaître Ada.\n\nIl manque une chose. On suit volontiers une personne qui veut quelque chose, avant même de savoir qui c’est. Ça peut être tout petit. Sur sa page du plan, Ada veut rentrer chez elle. Mets-le.\n\n> Il était une heure moins quatre, et Ada avait déjà retourné la pancarte quand le garçon posa une montre sur le comptoir.\n>\n> — Elle s’est arrêtée, dit-il.\n>\n> — On est fermés.\n>\n> — Sur la porte, c’est marqué une heure.\n\nOn n’a ni son âge, ni ses cheveux, ni son grand-père. On sait qu’elle s’arrange un peu avec les règles et que ce garçon est têtu. Un piège est posé aussi : elle essaie de se débarrasser de la seule personne qu’elle voudra bientôt retenir."
  },
  {
   "heading": "Le réparer encore : laisser entrer l’étrange doucement",
   "body": "Le premier jet avait une surprise et la donnait avec son étiquette : « choquée ». Dite d’un coup, elle est finie d’un coup. Laisse ton personnage y arriver pas à pas, et nous avec elle.\n\n> Elle la prit, pour qu’il s’en aille. La montre était lourde, et quelqu’un en avait pris soin. Il y avait une rayure à côté du six.\n>\n> Ada connaissait cette rayure. Elle l’avait faite à neuf ans, avec un tournevis qu’elle n’avait pas le droit de toucher.\n>\n> — Tu as trouvé ça où ?\n>\n> — Tu peux la réparer, oui ou non ?\n>\n> La dernière fois qu’elle avait vu cette montre, elle était au poignet de son grand-père, et l’homme des pompes funèbres demandait à sa mère s’il pouvait fermer le couvercle.\n\nRegarde l’ordre : lourde, bien soignée, une rayure, *sa* rayure, le poignet, le couvercle. Chaque pas rend le suivant pire. Le mot « choquée » a disparu, et il ne manquera à personne.\n\nTout ce qui comptait dans le premier jet est là. On sait qu’il y avait un grand-père, qu’il la laissait approcher de ses outils et qu’il est mort. On l’a appris pendant qu’il se passait quelque chose, alors ça n’a jamais ressemblé à des renseignements.\n\nQuelqu’un d’autre commencerait par le couvercle et remonterait le temps. C’est une autre histoire, et elle peut être bonne."
  },
  {
   "heading": "Écrire la première phrase en dernier",
   "body": "La première phrase semble difficile parce que tu lui demandes de présenter une histoire que tu n’as pas encore rencontrée. Mets donc n’importe laquelle et avance. Une fois le premier jet fini, tu sauras de quoi parle l’histoire, et tu pourras revenir choisir.\n\nÉcris-en alors cinq et écoute-les. En voici trois pour Ada.\n\n- **« Il était une heure moins quatre, et Ada avait déjà retourné la pancarte. »** Discrète. Elle promet une histoire sur des gens.\n- **« La montre s’était arrêtée à deux heures dix, ce qui était étrange, car elle était sous terre depuis le mois de mars. »** Elle promet un mystère, peut-être un fantôme.\n- **« Mon grand-père a été enterré avec trois objets, et l’un d’eux est sur mon comptoir. »** Là, c’est Ada qui raconte, et elle a l’air en colère.\n\nAucune n’est la bonne réponse. Chacune ouvre un autre livre, alors prends celui que tu as envie d’écrire. Une première phrase est une promesse, et la seule mauvaise est celle que l’histoire ne tient pas. Si la première page est une histoire de fantômes et que le reste parle de devoirs, on se sent trompé, même si les devoirs sont très réussis."
  },
  {
   "heading": "Trois autres façons de commencer une histoire",
   "body": "Les bons débuts ne se ressemblent pas. En voici trois, tirés de livres qu’on lit encore.\n\n- **Un fait impossible.** « Marley était mort, pour commencer. » C’est [*Un chant de Noël*](/s/a-christmas-carol-classic) de Charles Dickens. Toute la ruse est dans « pour commencer ». Qu’est-ce qui peut bien venir après mort ?\n- **Quelqu’un que personne n’aime.** « Quand on envoya Mary Lennox vivre chez son oncle à Misselthwaite Manor, tout le monde dit qu’on n’avait jamais vu une enfant aussi désagréable. C’était vrai, d’ailleurs. » C’est [*Le Jardin secret*](/s/the-secret-garden-ajflvk) de Frances Hodgson Burnett. Une enfant est envoyée au loin, et l’autrice refuse d’être polie à son sujet.\n- **Une porte qui se ferme.** « Impossible d’aller se promener ce jour-là. » Celle-là, tu la connais.\n\nL’une est une blague sur la mort, l’autre un ragot, la dernière un après-midi mouillé. Leur point commun : chacune te laisse avec quelque chose que tu veux savoir.\n\nPrends un livre que tu adores, recopie son premier paragraphe à la main et écris à côté de chaque phrase la question qu’elle te met en tête. Dix minutes de cet exercice t’apprennent plus qu’une liste de règles, et c’est toi qui choisis ton prof."
  },
  {
   "heading": "Vérifier ton début",
   "body": "Fais d’abord l’exercice ci-dessous. Lis ensuite ta page à voix haute et vois à quelles questions tu sais répondre.\n\n- Qu’est-ce qui est différent aujourd’hui ?\n- Que veut quelqu’un dans les premières lignes, même si c’est tout petit ?\n- Qu’est-ce qui bloque ?\n- Quelle phrase ferait lire la suivante à quelqu’un qui ne te connaît pas ? Marque-la. Si c’est la quatrième, essaie de commencer là.\n- Y a-t-il un fait qu’on pourrait apprendre plus tard ?\n- Le reste de l’histoire tient-il la promesse de la première page ?\n\nUn « non » n’est pas une faute. Si tu sais pourquoi tu l’as fait, laisse-le.\n\nSur {{productName}}, personne ne voit ton histoire avant que tu publies un chapitre. Un mauvais début peut donc rester aussi longtemps qu’il t’est utile. Si tu coupes un passage et que tu veux le retrouver, « Historique », dans l’éditeur, garde les versions précédentes pendant 90 jours. Une phrase que tu aimes déjà est plus à l’abri dans « Idées ». Quand tu veux bien laisser entrer quelqu’un, publie ta première page dans le [forum Premiers chapitres](/forums) et pose une question dessous : « À votre avis, qu’est-ce qui se passe après ? » Si on essaie de deviner, on est curieux. Si personne n’a d’idée, l’histoire commence peut-être un peu plus bas."
  },
  {
   "heading": "Comparer ta veste avec celle-ci",
   "body": "C’est une réponse possible à l’exercice. La tienne sera différente, et c’est tout l’intérêt.\n\nLes débuts barrés étaient Sam à la fête (rien n’a encore mal tourné) et Sam chez lui, les poches vidées (à l’abri, avec toute la nuit devant lui). Celui-ci est resté parce que Sam a deux minutes environ.\n\n> La veste avait la bonne couleur et le mauvais poids.\n>\n> Sam s’en aperçut dans le bus, en mettant les mains dans les poches pour les réchauffer. Dans la gauche, il y avait des clés, et ce n’étaient pas les siennes. Dans la droite, une photo pliée en quatre.\n>\n> Il la déplia sous la lampe, près de la porte.\n>\n> C’était une photo de sa maison. On l’avait prise du trottoir d’en face, en été, et on avait dessiné un petit cercle autour de la fenêtre de sa chambre.\n>\n> — Prochain arrêt ? dit le chauffeur.\n>\n> Sam regarda le bouton. Il regarda les quatre autres personnes dans le bus.\n>\n> — Non, dit-il. Continuez.\n\nLa première phrase n’est presque rien, une veste qui tombe bizarrement. Puis une chose à la fois : des clés, une photo, sa maison, le cercle. On finit sur un choix. On ne sait pas à qui est la veste. Sur la carte, il n’y a pas encore de trait entre Sam et cette personne."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "« J’en étais contente : je n’ai jamais aimé les longues promenades, surtout par les après-midi froids. » C’est le début du deuxième paragraphe. Le premier ne parlait que du temps. Avec « j’en étais contente », quelqu’un y entre, et ne ressent pas ce que tu attendais. Si ton début contient un paysage ou une tempête, ajoute une ligne sur ce que quelqu’un en pense, et fais-en une surprise.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "La mauvaise veste",
  "text": "Quelqu’un rentre d’une fête avec une veste qui n’est pas la sienne. Il y a quelque chose dans la poche. Écris trois débuts de deux ou trois lignes, chacun à un autre moment de la soirée. Avant de choisir, dessine la carte : à qui est la veste, et quel lien y a-t-il avec la personne qui la porte ? Barre deux débuts et note pourquoi. Continue celui qui reste, jusqu’à 150 mots environ, et arrête-toi quand la personne doit décider quelque chose. Quand tu as fini, compare avec la version de l’étape 10.",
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
  "title": "Commencer une histoire : exemples et exercice",
  "description": "Comment commencer une histoire : trouver le bon moment, le début de Jane Eyre ligne par ligne, une première page faible réparée et un exercice.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo empezar una historia
select pg_temp.publish_guide_translation('how-to-start-a-story', 'es', $json${
 "title": "Cómo empezar una historia",
 "summary": "Desmonta un comienzo famoso y mira después cómo mejora paso a paso uno flojo.",
 "subtitle": "Encuentra el momento justo para empezar, desmonta el comienzo de Jane Eyre y arregla paso a paso una primera página floja.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Empieza la historia justo antes de que alguien tenga que elegir. Hoy algo es distinto, una persona quiere algo y dentro de un minuto tendrá que hacer algo. Todo lo que pasó antes puede esperar hasta que quien lee tenga la curiosidad de preguntarlo.\n\nEmpezar parece difícil porque casi todos intentamos explicar el mundo entero antes de dejar que pase algo en él. No hace falta. A la gente no le molesta andar un poco perdida al leer, siempre que esté con alguien.\n\nHay tantas maneras de empezar como historias, y vas a ver algunas que se contradicen. Pruébalas en una página tuya y quédate con la que te dé ganas de escribir la siguiente.",
 "steps": [
  {
   "heading": "Desmonta un comienzo famoso: Jane Eyre",
   "body": "Casi todos los consejos dicen que nunca hay que empezar con el tiempo que hace. Charlotte Brontë empieza [*Jane Eyre*](/s/jane-eyre-dyogyg) con lluvia. Jane tiene diez años y vive con una tía que no la quiere allí. Fíjate en para qué sirve la lluvia.\n\n- **“Aquel día no hubo manera de salir a pasear”.** El tiempo cierra una puerta. Nadie puede salir, así que todos están encerrados en la misma casa.\n- **“Me alegré: nunca me gustaron los paseos largos, y menos en tardes frías”.** Ahora hay una persona en la lluvia, y tiene una opinión. Estás escuchando a alguien.\n- **“A mí me había dispensado de unirme al grupo”.** La tía está junto al fuego con sus tres hijos. A Jane le mandan quedarse aparte. La frase empieza por “a mí”, y ella está fuera.\n- **“¿Qué dice Bessie que he hecho?”** Es lo primero que dice en voz alta. Pregunta la razón, y eso es justo lo que una niña no debe hacer en esta casa.\n- **“Solo temía que me interrumpieran, y eso llegó demasiado pronto. Se abrió la puerta del comedor pequeño”.** Jane se ha escondido con un libro detrás de una cortina. Tiene lo único que quería, durante una página más o menos.\n\nEntra su primo, le pega, y por primera vez ella le devuelve el golpe. Por eso la mandan lejos, y de ahí sale el resto del libro.\n\nLa historia empieza, entonces, una tarde cualquiera de lluvia, unos minutos antes de que deje de ser una tarde cualquiera. La lluvia no es un adorno. Cierra la habitación con llave."
  },
  {
   "heading": "Encuentra el momento justo antes de una elección",
   "body": "Antes de buscar una buena primera frase, busca el minuto correcto. Di primero de quién trata la historia y qué pasa, en una o dos frases. Cuando empiezas una historia nueva en {{productName}}, el campo de la sinopsis pregunta lo mismo: ¿de quién trata y qué pasa? Contesta antes del capítulo uno y verás pronto si ya tienes una historia o solo un lugar y un ambiente.\n\n> Ada, de 15 años, repara relojes en la tienda de su madre. Un sábado, un chico trae el reloj con el que enterraron a su abuelo.\n\nDespués apunta lo que pasa en una lista sencilla, en orden, y mete también lo que pasó antes de la página uno.\n\n1. Su abuelo le enseña a reparar relojes.\n2. Él muere en marzo y lo entierran con su reloj puesto.\n3. Ada empieza a trabajar los sábados en la tienda de su madre.\n4. Un chico trae un reloj para arreglar. Es el de su abuelo.\n5. Ella tiene que decidir qué le dice.\n6. Descubre cómo lo consiguió.\n\nAhora hazle tres preguntas a cada línea.\n\n- ¿Hay algo distinto de ayer?\n- ¿Alguien tiene que hacer algo al respecto?\n- ¿Se entendería la historia si empezara aquí?\n\nLa línea 2 es triste e importante, pero no le pide nada a Ada. La línea 6 llega tarde, porque nos perderíamos el golpe. La línea 4 responde que sí tres veces, y la línea 5 espera justo detrás.\n\nPuedes tener la lista en papel o como sucesos en el Story Atlas, el plan privado que acompaña a cada historia en {{productName}}. Abre “Trama”, luego “Cronología”, y dale un número a cada suceso, aquí del 1 al 6. Los números guardan el orden: puedes empezar el libro en la línea 4 y seguir viendo antes las líneas 1 a 3.\n\nSi dos líneas funcionan, escribe unas frases de cada una. Notarás cuál quiere seguir."
  },
  {
   "heading": "Dibuja quién está unido a quién",
   "body": "La tensión de un comienzo viene de las personas, así que míralas antes de escribirlo. Toma una hoja, escribe los nombres y traza una línea entre quienes significan algo el uno para el otro. Escribe en la línea qué es.\n\n- El abuelo **le enseñó el oficio a** Ada.\n- La madre de Ada **es hija del** abuelo.\n- Ada **le esconde el reloj a** su madre (pronto).\n- El chico y el abuelo: **ninguna línea**.\n\nMira la última. El chico tiene el reloj, así que tiene que haber una línea, y en la tienda nadie sabe cuál es. Ese hueco es la historia. Si en tu mapa hay un hueco así, intenta empezar lo más cerca posible de él.\n\nEn el Story Atlas, este dibujo es el mapa de relaciones. Agrega tus personajes, primero Ada y su abuelo, elige “Agregar una relación” y luego un tipo, como madre o padre, amistad o enemistad. Si ninguno encaja, elige “Propia” y escríbelo tú, por ejemplo “tiene una deuda con”. Quien no tiene línea aparece debajo del mapa, en “Todavía fuera del mapa”, y ahí estaría el chico del reloj. La familia, el amor y el conflicto tienen líneas distintas, así que también verás si todos se llevan demasiado bien.\n\nAbre después la página de cada persona y, en “Por dentro”, rellena dos campos: “Qué quiere” y “Secretos”. Ada quiere irse a casa. El chico quiere el reloj arreglado hoy y no dice por qué hoy. Ya tienes a dos personas que no pueden salirse las dos con la suya, y todavía no has escrito ni una frase.\n\nHay quien nunca planea nada de esto. Escribe primero la escena y ahí conoce a la gente. Si es tu caso, dibuja el mapa después y mira qué has hecho."
  },
  {
   "heading": "Comienzos que conviene evitar, y por qué",
   "body": "La primera idea que se te ocurre para empezar suele ser la que se le ocurre a todo el mundo. Escribe varias deprisa, de dos líneas cada una, y tacha las que no se ganen el sitio. Aquí van siete para Ada, con la razón por la que cayeron seis.\n\n- **Se despierta y se viste.** Todavía no ha pasado nada, y podría ser cualquier chica de cualquier historia.\n- **Una descripción de la calle y la tienda.** No hay nadie a quien le importen.\n- **Un sueño con su abuelo.** Quien lee empieza a preocuparse, descubre que no era real y confía un poco menos en ti.\n- **Cómo llegó la tienda a la familia.** Interesante más adelante, cuando queramos saberlo. Todavía no conocemos a esta gente.\n- **“¡Devuélvemelo!”, sin nombres.** Hace ruido, pero no sabemos quién grita ni de parte de quién ponernos.\n- **El entierro.** Una escena fuerte. Su sitio está más adentro, cuando sepamos qué significa el reloj.\n- **El chico deja el reloj en el mostrador.** Se queda. Ada tiene que hacer algo en los próximos diez segundos.\n\nCualquiera de los seis primeros puede funcionar en buenas manos. *Jane Eyre* te acaba de enseñar uno que empieza con lluvia. Lo que cambia las cosas es que algo, en ese comienzo, apriete a alguien.\n\nNo tires los demás. El entierro y la historia de la familia te servirán ya en el capítulo tres. Escribe una línea sobre cada uno en “Ideas”, en tu plan, y ahí estarán cuando los necesites."
  },
  {
   "heading": "Arregla un comienzo flojo: quita el calentamiento y añade un deseo",
   "body": "Este es un primer borrador. No está mal. Es alguien preparándose para escribir.\n\n> Ada se despertó a las siete. Era un sábado frío y gris. Se miró en el espejo el pelo largo y castaño. Tenía quince años y vivía con su madre encima de un taller de reparaciones. Su abuelo, que le había enseñado todo sobre los relojes, había muerto en marzo y lo habían enterrado con su reloj favorito, y ella lo extrañaba mucho.\n>\n> Desayunó y bajó a la tienda. Era un día normal hasta que entró un chico.\n\nLa última frase lo delata. Cuando lees “era un día normal hasta que”, la historia empieza después del “hasta que”. Así que corta hasta el chico.\n\n> Un chico entró y dejó un reloj en el mostrador. Era el reloj de su abuelo. Ada se quedó impactada, porque lo habían enterrado con él en marzo.\n\nYa en la segunda frase está pasando algo. Las líneas que quitaste no fueron tiempo perdido: tenías que escribirlas para conocer a Ada.\n\nFalta una cosa. Seguimos con gusto a una persona que quiere algo, incluso antes de saber quién es. Puede ser algo pequeño. En su página del plan, Ada quiere irse a casa. Pues ponlo.\n\n> Faltaban cuatro minutos para la una, y Ada ya le había dado la vuelta al cartel cuando el chico dejó un reloj en el mostrador.\n>\n> —Se paró —dijo él.\n>\n> —Está cerrado.\n>\n> —En la puerta dice que a la una.\n\nNo tenemos su edad, ni su pelo, ni a su abuelo. Sí sabemos que ella estira un poco las reglas y que el chico es terco. Además hay una trampa puesta: intenta quitarse de encima a la única persona a la que pronto no querrá dejar marchar."
  },
  {
   "heading": "Arréglalo otra vez: deja entrar lo extraño poco a poco",
   "body": "El primer borrador tenía una sorpresa y la regaló con la etiqueta puesta: “impactada”. Si lo dices de golpe, se acaba de golpe. Deja que tu personaje llegue paso a paso, y que quien lee llegue con ella.\n\n> Lo tomó para que se fuera. Pesaba, y alguien lo había cuidado bien. Tenía un rayón al lado del seis.\n>\n> Ada conocía ese rayón. Lo había hecho ella a los nueve años, con un destornillador que no debía tocar.\n>\n> —¿De dónde has sacado esto?\n>\n> —¿Puedes arreglarlo o no?\n>\n> La última vez que vio ese reloj, estaba en la muñeca de su abuelo, y el hombre de la funeraria le preguntaba a su madre si podía cerrar la tapa.\n\nMira el orden: pesado, bien cuidado, un rayón, *su* rayón, la muñeca, la tapa. Cada paso empeora el siguiente. La palabra “impactada” ha desaparecido y nadie la va a echar de menos.\n\nEstá todo lo que importaba del primer borrador. Sabemos que había un abuelo, que la dejaba andar cerca de sus herramientas y que ha muerto. Nos enteramos mientras pasaba algo, así que nunca sonó a información.\n\nOtra persona empezaría por la tapa e iría hacia atrás. Es una historia distinta, y podría ser buena."
  },
  {
   "heading": "Escribe la primera frase al final",
   "body": "La primera frase parece difícil porque le pides que presente una historia que todavía no conoces. Pon cualquiera y sigue. Cuando termines el borrador sabrás de qué trata la historia y podrás volver a elegir.\n\nEntonces escribe cinco y escúchalas. Aquí tienes tres para Ada.\n\n- **“Faltaban cuatro minutos para la una, y Ada ya le había dado la vuelta al cartel”.** Tranquila. Promete una historia sobre personas.\n- **“El reloj se había parado a las dos y diez, cosa rara, porque llevaba bajo tierra desde marzo”.** Promete un misterio, y quizá un fantasma.\n- **“A mi abuelo lo enterraron con tres cosas, y una de ellas está en mi mostrador”.** Ahora lo cuenta la propia Ada, y suena molesta.\n\nNinguna es la correcta. Cada una abre un libro distinto, así que elige el que quieras escribir. Una primera frase es una promesa, y la única mala es la que la historia no cumple. Si la primera página es de fantasmas y el resto trata de los tareas de clase, quien lee se siente engañado, por muy buenos que sean los tareas."
  },
  {
   "heading": "Otras tres maneras de empezar una historia",
   "body": "Los buenos comienzos no se parecen entre sí. Aquí van tres de libros que se siguen leyendo.\n\n- **Un dato que no puede ser.** “Marley estaba muerto, para empezar”. Es [*Cuento de Navidad*](/s/a-christmas-carol-classic), de Charles Dickens. Lo listo es ese “para empezar”. ¿Qué puede venir después de muerto?\n- **Una persona que no le cae bien a nadie.** “Cuando mandaron a Mary Lennox a vivir con su tío a Misselthwaite Manor, todo el mundo dijo que nunca se había visto una niña tan desagradable. Y era verdad”. Es [*El jardín secreto*](/s/the-secret-garden-ajflvk), de Frances Hodgson Burnett. Mandan lejos a una niña, y la autora se niega a ser amable con ella.\n- **Una puerta que se cierra.** “Aquel día no hubo manera de salir a pasear”. Esta ya la conoces.\n\nUna es un chiste sobre la muerte, otra es un chisme y otra es una tarde de lluvia. Lo que comparten es que cada una te deja con algo que quieres saber.\n\nToma un libro que adores, copia a mano el primer párrafo y escribe al lado de cada frase qué pregunta te despierta. Diez minutos así enseñan más que una lista de reglas, y además eliges tú de quién aprendes."
  },
  {
   "heading": "Revisa tu comienzo",
   "body": "Haz primero el ejercicio de abajo. Después lee tu página en voz alta y mira cuáles de estas preguntas sabes contestar.\n\n- ¿Qué es distinto hoy?\n- ¿Qué quiere alguien en las primeras líneas, aunque sea algo pequeño?\n- ¿Qué se interpone?\n- ¿Qué frase haría que alguien que no te conoce leyera la siguiente? Márcala. Si es la cuarta, prueba a empezar ahí.\n- ¿Hay algún dato que podría saberse más tarde?\n- ¿El resto de la historia cumple la promesa de la primera página?\n\nUn “no” no es un error. Si sabes por qué lo hiciste, déjalo.\n\nEn {{productName}} nadie ve tu historia hasta que publicas un capítulo, así que un mal comienzo puede quedarse todo el tiempo que te haga falta. Si quitas algo y quieres recuperarlo, “Historial”, en el editor, guarda las versiones anteriores durante 90 días. Una frase que ya adoras está más segura en “Ideas”. Cuando quieras dejar entrar a alguien, publica la primera página en el [foro Primeros capítulos](/forums) y haz una pregunta debajo: “¿Qué creen que pasa después?”. Si la gente aventura algo, tiene curiosidad. Si a nadie se le ocurre nada, quizá la historia empiece un poco más abajo."
  },
  {
   "heading": "Compara tu abrigo con este",
   "body": "Esta es una respuesta posible al ejercicio. La tuya será distinta, y de eso se trata.\n\nLos comienzos tachados fueron Sam en la fiesta (todavía no ha salido nada mal) y Sam en casa vaciando los bolsillos (a salvo y con toda la noche por delante). Este se quedó porque aquí tiene unos dos minutos.\n\n> El abrigo tenía el color correcto y el peso equivocado.\n>\n> Sam se dio cuenta en el autobús, al meter las manos en los bolsillos para calentárselas. En el izquierdo había unas llaves, y no eran las suyas. En el derecho había una foto doblada dos veces.\n>\n> La desdobló bajo la luz de la puerta.\n>\n> Era una foto de su casa. Alguien la había tomado desde la acera de enfrente, en verano, y había dibujado un circulito alrededor de la ventana de su cuarto.\n>\n> —¿Próxima parada? —dijo el conductor.\n>\n> Sam miró el botón. Miró a las otras cuatro personas del autobús.\n>\n> —No —dijo—. Siga.\n\nLa primera frase no es casi nada, un abrigo que se siente raro. Luego llega una cosa cada vez: llaves, una foto, su casa, el círculo. Termina en una elección. No sabemos de quién es el abrigo. En el mapa, Sam y esa persona todavía no tienen ninguna línea entre ellos."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "“Me alegré: nunca me gustaron los paseos largos, y menos en tardes frías”. Así empieza el segundo párrafo. El primero solo hablaba del tiempo. Con “me alegré” entra una persona en él, y no siente lo que esperabas. Si en tu comienzo hay un paisaje o una tormenta, añade una línea que diga qué siente alguien ante eso, y que sea una sorpresa.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "El abrigo equivocado",
  "text": "Alguien vuelve de una fiesta con un abrigo que no es suyo. Hay algo en el bolsillo. Escribe tres comienzos de dos o tres líneas, cada uno en un momento distinto de la noche. Antes de elegir, dibuja el mapa: ¿de quién es el abrigo y qué relación tiene con quien lo lleva puesto? Tacha dos comienzos y apunta por qué. Luego sigue con el que queda, hasta unas 150 palabras, y para cuando esa persona tenga que decidir algo. Al terminar, compáralo con la versión del paso 10.",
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
  "title": "Cómo empezar una historia: ejemplos y un ejercicio",
  "description": "Cómo empezar una historia: dónde comenzar, el inicio de Jane Eyre línea por línea, una primera página floja arreglada paso a paso y un ejercicio.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come iniziare una storia
select pg_temp.publish_guide_translation('how-to-start-a-story', 'it', $json${
 "title": "Come iniziare una storia",
 "summary": "Smonta un inizio famoso, poi guarda un inizio debole migliorare passo dopo passo.",
 "subtitle": "Trova il momento giusto per cominciare, smonta l’inizio di Jane Eyre e sistema passo dopo passo una prima pagina debole.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Comincia una storia appena prima che qualcuno debba fare una scelta. Oggi c’è qualcosa di diverso, una persona vuole qualcosa e tra un minuto dovrà agire. Tutto quello che è successo prima può aspettare che chi legge sia abbastanza curioso da chiederlo.\n\nCominciare sembra difficile perché quasi tutti cerchiamo di spiegare il mondo intero prima di lasciarci succedere qualcosa. Non serve. Chi legge si perde volentieri un po’, basta che sia in compagnia di qualcuno.\n\nCi sono tanti modi di cominciare quante sono le storie, e ne vedrai alcuni che si contraddicono. Provali su una pagina tua e tieni quello che ti fa venire voglia di scrivere la pagina dopo.",
 "steps": [
  {
   "heading": "Smontare un inizio famoso: Jane Eyre",
   "body": "Quasi tutti consigliano di non cominciare mai dal tempo che fa. Charlotte Brontë comincia [*Jane Eyre*](/s/jane-eyre-dyogyg) con la pioggia. Jane ha dieci anni e vive da una zia che non la vuole. Guarda a che cosa serve la pioggia.\n\n- **“Quel giorno non c’era modo di fare una passeggiata.”** Il tempo chiude una porta. Nessuno può uscire, quindi sono tutti bloccati nella stessa casa.\n- **“Ne fui contenta: non mi sono mai piaciute le lunghe passeggiate, soprattutto nei pomeriggi freddi.”** Ora sotto la pioggia c’è una persona, e ha un’opinione. Stai ascoltando qualcuno.\n- **“Me, mi aveva dispensata dall’unirmi al gruppo.”** La zia sta accanto al fuoco con i suoi tre figli. A Jane dicono di stare lontana. La prima parola della frase è “me”, e lei ne è fuori.\n- **“Che cosa dice Bessie che ho fatto?”** La sua prima battuta. Chiede il motivo, ed è proprio quello che una bambina in questa casa non deve fare.\n- **“Temevo solo di essere interrotta, e successe troppo presto. La porta della saletta si aprì.”** Jane si è nascosta con un libro dietro una tenda. Ha l’unica cosa che voleva, per una pagina circa.\n\nEntra il cugino, la picchia, e per la prima volta lei restituisce il colpo. Per questo la mandano via, e da lì viene tutto il resto del libro.\n\nLa storia comincia quindi in un pomeriggio bagnato come tanti, pochi minuti prima che smetta di essere come tanti. La pioggia non è una decorazione. Chiude a chiave la stanza."
  },
  {
   "heading": "Trovare il momento appena prima di una scelta",
   "body": "Prima di cercare una bella prima frase, cerca il minuto giusto. Comincia col dire di chi parla la storia e che cosa succede, in una o due frasi. Quando crei una storia nuova su {{productName}}, il campo della trama chiede la stessa cosa: di chi parla, e che cosa succede? Conviene rispondere prima del capitolo uno, perché capisci in fretta se hai già una storia o solo un luogo e un’atmosfera.\n\n> Ada, 15 anni, ripara orologi nel negozio di sua madre. Un sabato un ragazzo porta l’orologio con cui era stato sepolto suo nonno.\n\nPoi scrivi che cosa succede in un elenco semplice, in ordine, compreso quello che è successo prima di pagina uno.\n\n1. Il nonno le insegna a riparare gli orologi.\n2. Muore a marzo e viene sepolto con il suo orologio al polso.\n3. Ada comincia a lavorare il sabato nel negozio di sua madre.\n4. Un ragazzo porta un orologio da riparare. È quello del nonno.\n5. Lei deve decidere che cosa dirgli.\n6. Scopre come l’ha avuto.\n\nOra fai tre domande a ogni riga.\n\n- C’è qualcosa di diverso da ieri?\n- Qualcuno deve fare qualcosa?\n- La storia si capirebbe se cominciasse qui?\n\nLa riga 2 è triste e importante, ma non chiede niente ad Ada. La riga 6 è troppo tardi, perché ci perderemmo il colpo. La riga 4 risponde sì tre volte, e la riga 5 aspetta subito dietro.\n\nPuoi tenere l’elenco su carta, o come eventi nello Story Atlas, il piano privato di ogni storia su {{productName}}. Apri “Filo narrativo”, poi “Cronologia”, e dai a ogni evento un numero, qui da 1 a 6. I numeri tengono l’ordine: puoi cominciare il libro dalla riga 4 e vedere comunque prima le righe da 1 a 3.\n\nSe funzionano due righe, scrivi qualche frase di tutte e due. Sentirai quale vuole andare avanti."
  },
  {
   "heading": "Disegnare chi è legato a chi",
   "body": "La tensione di un inizio viene dalle persone, quindi guardale prima di scriverlo. Prendi un foglio, scrivi i nomi e traccia una linea tra chi conta qualcosa per l’altro. Sulla linea scrivi che cos’è.\n\n- Il nonno **ha insegnato il mestiere a** Ada.\n- La madre di Ada **è figlia del** nonno.\n- Ada **nasconde l’orologio a** sua madre (tra poco).\n- Il ragazzo e il nonno: **nessuna linea**.\n\nGuarda l’ultima. Il ragazzo ha l’orologio, quindi una linea ci deve essere, e in negozio nessuno sa quale. Quel vuoto è la storia. Se nella tua mappa c’è un vuoto così, prova a cominciare il più vicino possibile.\n\nNello Story Atlas questo disegno è la mappa delle relazioni. Aggiungi i personaggi, prima Ada e il nonno, poi scegli “Aggiungi una relazione” e un tipo, come genitore, amicizia o inimicizia. Se nessuno va bene, prendi “Personalizzata” e scrivi con parole tue, per esempio “in debito con”. Chi non ha linee è elencato sotto la mappa, in “Non ancora sulla mappa”, e lì ci sarebbe il ragazzo dell’orologio. Famiglia, amore e conflitto hanno linee diverse, così ti accorgi anche se nella tua storia vanno tutti un po’ troppo d’accordo.\n\nPoi apri la pagina di ogni persona e, sotto “Dentro”, riempi due campi: “Che cosa vuole” e “Segreti”. Ada vuole andare a casa. Il ragazzo vuole l’orologio riparato oggi, e non dice perché proprio oggi. Ora hai due persone che non possono averla vinta tutte e due, e non hai ancora scritto una frase.\n\nC’è chi non prepara mai niente di tutto questo. Scrive prima la scena e lì incontra le persone. Se fai così anche tu, disegna la mappa dopo e guarda che cosa hai fatto."
  },
  {
   "heading": "Gli inizi da evitare, e perché",
   "body": "La prima idea per un inizio è spesso quella che viene a tutti. Scrivine diverse in fretta, due righe ciascuna, e cancella quelle che non si meritano il posto. Eccone sette per Ada, con il motivo per cui sei sono saltate.\n\n- **Si sveglia e si veste.** Non è ancora successo niente, e potrebbe essere una ragazza qualunque in una storia qualunque.\n- **Una descrizione della strada e del negozio.** Non c’è nessuno a cui importi.\n- **Un sogno sul nonno.** Chi legge comincia a preoccuparsi, scopre che non era vero e si fida un po’ meno di te.\n- **Come la famiglia ha avuto il negozio.** Interessante più avanti, quando lo vorremo sapere. Queste persone non le conosciamo ancora.\n- **“Ridammelo!” senza nomi.** Fa rumore, ma non sappiamo chi urla né da che parte stare.\n- **Il funerale.** Una scena forte. Il suo posto è più avanti, quando sappiamo che cosa significa l’orologio.\n- **Il ragazzo appoggia l’orologio sul banco.** Questo resta. Ada deve fare qualcosa nei prossimi dieci secondi.\n\nOgnuno dei primi sei può funzionare nelle mani giuste. *Jane Eyre* te ne ha appena mostrato uno che comincia con la pioggia. La differenza la fa qualcosa che, in quell’inizio, preme su qualcuno.\n\nNon buttare via gli altri. Il funerale e la storia della famiglia ti serviranno già al capitolo tre. Scrivi una riga su ognuno sotto “Idee”, nel tuo piano, e li troverai lì quando ti servono."
  },
  {
   "heading": "Sistemare un inizio debole: via il riscaldamento, dentro un desiderio",
   "body": "Ecco una prima stesura. Non è brutta. È qualcuno che si prepara a scrivere.\n\n> Ada si svegliò alle sette. Era un sabato freddo e grigio. Si guardò allo specchio i lunghi capelli castani. Aveva quindici anni e viveva con la madre sopra un negozio di riparazioni. Suo nonno, che le aveva insegnato tutto sugli orologi, era morto a marzo ed era stato sepolto con il suo orologio preferito, e a lei mancava moltissimo.\n>\n> Fece colazione e scese in negozio. Era una giornata normale, finché non entrò un ragazzo.\n\nL’ultima frase la tradisce. Quando leggi “era una giornata normale, finché”, la storia comincia dopo il “finché”. Quindi taglia fino al ragazzo.\n\n> Entrò un ragazzo e appoggiò un orologio sul banco. Era l’orologio di suo nonno. Ada rimase scioccata, perché a marzo lo avevano sepolto con quello.\n\nAlla seconda frase succede già qualcosa. Le righe tagliate non erano sprecate, perché dovevi scriverle per conoscere Ada.\n\nManca una cosa. Seguiamo volentieri una persona che vuole qualcosa, anche prima di sapere chi è. Può essere una cosa piccola. Nella sua pagina del piano, Ada vuole andare a casa. Allora mettilo.\n\n> Era l’una meno quattro, e Ada aveva già girato il cartello quando il ragazzo appoggiò un orologio sul banco.\n>\n> “Si è fermato”, disse.\n>\n> “Siamo chiusi.”\n>\n> “Sulla porta c’è scritto l’una.”\n\nNon abbiamo la sua età, i capelli o il nonno. Sappiamo però che lei piega un po’ le regole e che il ragazzo è testardo. C’è anche una trappola pronta: sta cercando di liberarsi dell’unica persona che tra poco non vorrà più lasciare andare."
  },
  {
   "heading": "Sistemarlo ancora: far entrare piano la cosa strana",
   "body": "La prima stesura aveva una sorpresa e l’ha regalata con l’etichetta attaccata: “scioccata”. Se la dici tutta in una volta, in una volta è finita. Lascia che il personaggio ci arrivi un passo alla volta, e che chi legge ci arrivi con lei.\n\n> Lo prese in mano perché lui se ne andasse. Era pesante, e qualcuno l’aveva tenuto bene. C’era un graffio accanto al sei.\n>\n> Ada conosceva quel graffio. L’aveva fatto lei a nove anni, con un cacciavite che non doveva toccare.\n>\n> “Dove l’hai preso?”\n>\n> “Lo sai riparare o no?”\n>\n> L’ultima volta che aveva visto quell’orologio era al polso di suo nonno, e l’uomo delle pompe funebri chiedeva a sua madre se poteva chiudere il coperchio.\n\nGuarda l’ordine: pesante, tenuto bene, un graffio, il *suo* graffio, il polso, il coperchio. Ogni passo rende peggiore il successivo. La parola “scioccata” è sparita, e non mancherà a nessuno.\n\nDalla prima stesura c’è tutto quello che conta. Sappiamo che c’era un nonno, che la lasciava stare vicino ai suoi attrezzi e che è morto. L’abbiamo saputo mentre succedeva qualcosa, quindi non è mai sembrata un’informazione.\n\nUn’altra persona comincerebbe dal coperchio e andrebbe all’indietro. È una storia diversa, e può essere bella."
  },
  {
   "heading": "Scrivere la prima frase per ultima",
   "body": "La prima frase sembra difficile perché le chiedi di presentare una storia che non hai ancora incontrato. Quindi mettine una qualunque e vai avanti. A stesura finita saprai di che cosa parla la storia, e potrai tornare a scegliere.\n\nAllora scrivine cinque e ascoltale. Eccone tre per Ada.\n\n- **“Era l’una meno quattro, e Ada aveva già girato il cartello.”** Tranquilla. Promette una storia di persone.\n- **“L’orologio si era fermato alle due e dieci, cosa strana, perché era sottoterra da marzo.”** Promette un mistero, e forse un fantasma.\n- **“Mio nonno è stato sepolto con tre cose, e una è sul mio banco.”** Ora racconta Ada in persona, e sembra arrabbiata.\n\nNessuna è quella corretta. Ognuna apre un libro diverso, quindi scegli quello che vuoi scrivere. Una prima frase è una promessa, e l’unica brutta è quella che la storia non mantiene. Se la prima pagina è una storia di fantasmi e il resto parla di compiti, chi legge si sente imbrogliato, per quanto belli siano i compiti."
  },
  {
   "heading": "Altri tre modi di iniziare una storia",
   "body": "I buoni inizi non si somigliano. Eccone tre da libri che si leggono ancora.\n\n- **Un fatto impossibile.** “Marley era morto, tanto per cominciare.” È [*Canto di Natale*](/s/a-christmas-carol-classic) di Charles Dickens. La trovata è “tanto per cominciare”. Che cosa può venire dopo morto?\n- **Una persona che non piace a nessuno.** “Quando Mary Lennox fu mandata a Misselthwaite Manor a vivere con lo zio, tutti dissero che una bambina così antipatica non si era mai vista. Ed era vero.” È [*Il giardino segreto*](/s/the-secret-garden-ajflvk) di Frances Hodgson Burnett. Una bambina viene mandata via, e l’autrice si rifiuta di essere gentile con lei.\n- **Una porta che si chiude.** “Quel giorno non c’era modo di fare una passeggiata.” Questa ormai la conosci.\n\nUna è una battuta sulla morte, una è un pettegolezzo e una è un pomeriggio bagnato. Hanno in comune che ognuna ti lascia con qualcosa che vuoi sapere.\n\nPrendi un libro che ami, copia a mano il primo paragrafo e scrivi accanto a ogni frase quale domanda ti fa venire. Dieci minuti così insegnano più di un elenco di regole, e scegli tu da chi imparare."
  },
  {
   "heading": "Controllare il tuo inizio",
   "body": "Fai prima l’esercizio qui sotto. Poi leggi la pagina ad alta voce e guarda a quali di queste domande sai rispondere.\n\n- Che cosa c’è di diverso oggi?\n- Che cosa vuole qualcuno nelle prime righe, anche se è una cosa piccola?\n- Che cosa si mette in mezzo?\n- Quale frase farebbe leggere la successiva a chi non ti conosce? Sottolineala. Se è la quarta, prova a cominciare da lì.\n- C’è un fatto che si potrebbe scoprire più tardi?\n- Il resto della storia mantiene la promessa della prima pagina?\n\nUn “no” non è un errore. Se sai perché l’hai fatto, lascialo.\n\nSu {{productName}} nessuno vede la tua storia finché non pubblichi un capitolo, quindi un brutto inizio può restare per tutto il tempo che ti serve. Se tagli qualcosa e lo rivuoi, “Cronologia” nell’editor conserva le versioni precedenti per 90 giorni. Una frase che ami già sta più al sicuro sotto “Idee”. Quando vuoi far entrare qualcuno, pubblica la prima pagina nel [forum Primi capitoli](/forums) e metti sotto una domanda: “Secondo voi, che cosa succede dopo?” Chi prova a indovinare è curioso. Se nessuno ha un’idea, forse la storia comincia un po’ più in giù."
  },
  {
   "heading": "Confrontare la tua giacca con questa",
   "body": "Questa è una risposta possibile all’esercizio. La tua sarà diversa, ed è proprio questo il bello.\n\nGli inizi scartati erano Sam alla festa (non è ancora andato storto niente) e Sam a casa che si svuota le tasche (al sicuro, con tutta la notte davanti). Questo è rimasto perché qui ha circa due minuti.\n\n> La giacca aveva il colore giusto e il peso sbagliato.\n>\n> Sam se ne accorse sull’autobus, quando mise le mani in tasca per scaldarle. Nella sinistra c’erano delle chiavi, e non erano le sue. Nella destra c’era una foto piegata due volte.\n>\n> La aprì sotto la luce vicino alla porta.\n>\n> Era una foto di casa sua. Qualcuno l’aveva scattata dall’altro lato della strada, d’estate, e aveva disegnato un piccolo cerchio intorno alla finestra della sua camera.\n>\n> “Prossima fermata?” disse l’autista.\n>\n> Sam guardò il pulsante. Guardò le altre quattro persone sull’autobus.\n>\n> “No”, disse. “Vada avanti.”\n\nLa prima frase è quasi niente, una giacca che dà una sensazione strana. Poi una cosa alla volta: chiavi, una foto, casa sua, il cerchio. Finisce con una scelta. Non sappiamo di chi è la giacca. Sulla mappa, tra Sam e quella persona non c’è ancora nessuna linea."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "“Ne fui contenta: non mi sono mai piaciute le lunghe passeggiate, soprattutto nei pomeriggi freddi.” È l’inizio del secondo paragrafo. Il primo parlava solo del tempo. Con “ne fui contenta” ci entra una persona, e non prova quello che ti aspettavi. Se nel tuo inizio c’è un panorama o un temporale, aggiungi una riga che dica che cosa prova qualcuno, e fanne una sorpresa.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "La giacca sbagliata",
  "text": "Qualcuno torna da una festa con una giacca che non è la sua. In tasca c’è qualcosa. Scrivi tre inizi di due o tre righe, ognuno in un momento diverso della serata. Prima di scegliere, disegna la mappa: di chi è la giacca, e che rapporto ha con la persona che la porta? Cancella due inizi e scrivi perché. Poi vai avanti con quello che resta, fino a 150 parole circa, e fermati quando quella persona deve decidere qualcosa. Quando hai finito, confrontalo con la versione del passo 10.",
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
  "title": "Come iniziare una storia: esempi e un esercizio",
  "description": "Come iniziare una storia: da dove partire, l’inizio di Jane Eyre riga per riga, una prima pagina debole sistemata passo dopo passo e un esercizio.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como começar uma história
select pg_temp.publish_guide_translation('how-to-start-a-story', 'pt', $json${
 "title": "Como começar uma história",
 "summary": "Desmonte um começo famoso e depois veja um começo fraco melhorar passo a passo.",
 "subtitle": "Encontre o momento certo para começar, desmonte o início de Jane Eyre e conserte passo a passo uma primeira página fraca.",
 "area": "start",
 "level": "first_steps",
 "order": 1,
 "minutes": 13,
 "intro": "Comece a história logo antes de alguém ter que fazer uma escolha. Hoje alguma coisa está diferente, uma pessoa quer algo e daqui a um minuto vai ter que agir. Tudo o que aconteceu antes pode esperar até quem lê ficar com curiosidade de perguntar.\n\nComeçar parece difícil porque quase todos nós tentamos explicar o mundo inteiro antes de deixar qualquer coisa acontecer nele. Não precisa. Quem lê aceita bem ficar um pouco perdido, desde que esteja com alguém.\n\nHá tantos jeitos de começar quanto histórias, e você vai ver alguns que se contradizem. Experimente numa página sua e fique com o que der vontade de escrever a página seguinte.",
 "steps": [
  {
   "heading": "Desmonte um começo famoso: Jane Eyre",
   "body": "Quase todo conselho diz para nunca começar pelo tempo que faz lá fora. Charlotte Brontë começa [*Jane Eyre*](/s/jane-eyre-dyogyg) com chuva. Jane tem dez anos e mora com uma tia que não a quer ali. Repare para que serve a chuva.\n\n- **“Não havia como sair para passear naquele dia.”** O tempo fecha uma porta. Ninguém pode sair, então todos ficam presos na mesma casa.\n- **“Fiquei contente: nunca gostei de passeios longos, ainda mais em tardes frias.”** Agora há uma pessoa na chuva, e ela tem uma opinião. Você está ouvindo alguém.\n- **“A mim, ela tinha dispensado de me juntar ao grupo.”** A tia está perto do fogo com os três filhos dela. Mandam Jane ficar longe. A frase começa com “a mim”, e ela está do lado de fora.\n- **“O que a Bessie diz que eu fiz?”** A primeira fala dela. Ela pergunta o motivo, e é exatamente isso que uma criança não pode fazer nesta casa.\n- **“Eu só temia ser interrompida, e isso veio cedo demais. A porta da saleta se abriu.”** Jane se escondeu com um livro atrás de uma cortina. Ela tem a única coisa que queria, por mais ou menos uma página.\n\nO primo entra, bate nela, e pela primeira vez ela revida. Por isso a mandam embora, e daí vem o resto do livro.\n\nEntão a história começa numa tarde comum de chuva, minutos antes de o dia deixar de ser comum. A chuva não é enfeite. Ela tranca a sala."
  },
  {
   "heading": "Encontre o momento logo antes de uma escolha",
   "body": "Antes de procurar uma boa primeira frase, procure o minuto certo. Comece dizendo de quem a história trata e o que acontece, numa ou duas frases. Quando você cria uma história no {{productName}}, o campo da sinopse pergunta a mesma coisa: de quem se trata, e o que acontece? Vale responder antes do capítulo um, porque logo dá para ver se já existe uma história ou só um lugar e um clima.\n\n> Ada, de 15 anos, conserta relógios na loja da mãe. Num sábado, um garoto traz o relógio com que o avô dela foi enterrado.\n\nDepois anote o que acontece numa lista simples, em ordem, e inclua o que houve antes da página um.\n\n1. O avô ensina Ada a consertar relógios.\n2. Ele morre em março e é enterrado com o relógio no pulso.\n3. Ada começa a trabalhar aos sábados na loja da mãe.\n4. Um garoto traz um relógio para consertar. É o do avô.\n5. Ela tem que decidir o que dizer a ele.\n6. Ela descobre como ele conseguiu o relógio.\n\nAgora faça três perguntas a cada linha.\n\n- Alguma coisa está diferente de ontem?\n- Alguém tem que fazer algo a respeito?\n- Daria para entender a história se ela começasse aqui?\n\nA linha 2 é triste e importante, mas não pede nada a Ada. A linha 6 vem tarde demais, porque perderíamos o susto. A linha 4 responde sim três vezes, e a linha 5 espera logo atrás.\n\nA lista pode ficar no papel ou virar eventos no Story Atlas, o plano privado que acompanha cada história no {{productName}}. Abra “Enredo”, depois “Linha do tempo”, e dê um número a cada evento, aqui de 1 a 6. Os números guardam a ordem: o livro pode começar na linha 4, e você continua vendo as linhas 1 a 3 antes dela.\n\nSe duas linhas funcionarem, escreva algumas frases de cada uma. Você vai sentir qual quer continuar."
  },
  {
   "heading": "Desenhe quem está ligado a quem",
   "body": "A tensão de um começo vem das pessoas, então olhe para elas antes de escrever. Pegue uma folha, escreva os nomes e trace uma linha entre quem significa algo para o outro. Em cima da linha, escreva o que é.\n\n- O avô **ensinou o ofício a** Ada.\n- A mãe de Ada **é filha do** avô.\n- Ada **esconde o relógio da** mãe (daqui a pouco).\n- O garoto e o avô: **nenhuma linha**.\n\nOlhe para a última. O garoto está com o relógio, então tem que existir uma linha, e ninguém na loja sabe qual é. Esse buraco é a história. Se o seu mapa tiver um buraco assim, tente começar o mais perto dele que puder.\n\nNo Story Atlas, esse desenho é o mapa de relações. Adicione os personagens, primeiro Ada e o avô, depois escolha “Adicionar uma relação” e um tipo, como mãe ou pai, amizade ou inimizade. Se nenhum servir, escolha “Personalizada” e escreva com as suas palavras, por exemplo “em dívida com”. Quem não tem linha aparece embaixo do mapa, em “Ainda fora do mapa”, e é ali que estaria o garoto do relógio. Família, amor e conflito têm linhas diferentes, então você também percebe se todos se dão bem demais.\n\nDepois abra a página de cada pessoa e, em “Por dentro”, preencha dois campos: “O que quer” e “Segredos”. Ada quer ir para casa. O garoto quer o relógio pronto hoje e não diz por que hoje. Agora você tem duas pessoas que não podem conseguir o que querem ao mesmo tempo, e ainda não escreveu nenhuma frase.\n\nTem gente que nunca planeja nada disso. Escreve primeiro a cena e conhece as pessoas ali. Se for o seu caso, desenhe o mapa depois e veja o que você fez."
  },
  {
   "heading": "Começos para evitar, e por quê",
   "body": "A primeira ideia de começo costuma ser a que todo mundo tem. Escreva várias bem rápido, duas linhas cada, e risque as que não merecem o lugar. Aqui vão sete para Ada, com o motivo pelo qual seis caíram.\n\n- **Ela acorda e se veste.** Ainda não aconteceu nada, e poderia ser qualquer garota em qualquer história.\n- **Uma descrição da rua e da loja.** Não há ninguém ali que se importe com elas.\n- **Um sonho com o avô.** Quem lê começa a se preocupar, descobre que não era real e confia um pouco menos em você.\n- **Como a loja chegou à família.** Interessante mais tarde, quando a gente quiser saber. Ainda não conhecemos essas pessoas.\n- **“Me devolve!”, sem nenhum nome.** Faz barulho, mas não dá para saber quem grita nem de que lado ficar.\n- **O enterro.** Uma cena forte. O lugar dela é mais adiante, quando soubermos o que o relógio significa.\n- **O garoto põe o relógio no balcão.** Fica. Ada tem que fazer alguma coisa nos próximos dez segundos.\n\nQualquer um dos seis primeiros pode funcionar em boas mãos. *Jane Eyre* acabou de mostrar um que começa com chuva. O que faz diferença é haver, no começo, algo que aperte alguém.\n\nNão jogue os outros fora. O enterro e a história da família já vão ser úteis no capítulo três. Escreva uma linha sobre cada um em “Ideias”, no seu plano, e eles estarão lá quando você precisar."
  },
  {
   "heading": "Conserte um começo fraco: corte o aquecimento e ponha um desejo",
   "body": "Este é um primeiro rascunho. Não é ruim. É alguém se preparando para escrever.\n\n> Ada acordou às sete. Era um sábado frio e cinzento. Ela olhou no espelho os longos cabelos castanhos. Tinha quinze anos e morava com a mãe em cima de uma oficina de consertos. O avô, que tinha ensinado a ela tudo sobre relógios, morrera em março e fora enterrado com o relógio favorito, e ela sentia muita falta dele.\n>\n> Tomou café da manhã e desceu para a loja. Era um dia normal, até que um garoto entrou.\n\nA última frase entrega tudo. Quando você lê “era um dia normal, até que”, a história começa depois do “até que”. Então corte direto para o garoto.\n\n> Um garoto entrou e pôs um relógio no balcão. Era o relógio do avô dela. Ada ficou chocada, porque ele tinha sido enterrado com aquele relógio em março.\n\nNa segunda frase já está acontecendo alguma coisa. As linhas cortadas não foram desperdício, porque você precisava escrevê-las para conhecer Ada.\n\nFalta uma coisa. A gente acompanha com prazer uma pessoa que quer algo, mesmo antes de saber quem ela é. Pode ser algo pequeno. Na página dela no plano, Ada quer ir para casa. Então ponha isso.\n\n> Faltavam quatro minutos para uma hora, e Ada já tinha virado a placa quando o garoto pôs um relógio no balcão.\n>\n> — Ele parou — disse o garoto.\n>\n> — Estamos fechados.\n>\n> — Na porta está escrito uma hora.\n\nNão temos a idade dela, nem o cabelo, nem o avô. Sabemos que ela dobra um pouco as regras e que o garoto é teimoso. Há também uma armadilha pronta: ela tenta se livrar da única pessoa que daqui a pouco não vai querer deixar ir embora."
  },
  {
   "heading": "Conserte de novo: deixe o estranho entrar devagar",
   "body": "O primeiro rascunho tinha uma surpresa e a entregou com etiqueta e tudo: “chocada”. Se você conta de uma vez, acaba de uma vez. Deixe a personagem chegar lá um passo por vez, e quem lê chega junto com ela.\n\n> Ela pegou o relógio para que ele fosse embora. Era pesado, e alguém tinha cuidado bem dele. Havia um arranhão ao lado do seis.\n>\n> Ada conhecia aquele arranhão. Ela mesma o fizera aos nove anos, com uma chave de fenda em que não podia mexer.\n>\n> — Onde você arrumou isto?\n>\n> — Você conserta ou não?\n>\n> Na última vez em que viu aquele relógio, ele estava no pulso do avô, e o homem da funerária perguntava à mãe dela se podia fechar a tampa.\n\nVeja a ordem: pesado, bem cuidado, um arranhão, o arranhão *dela*, o pulso, a tampa. Cada passo piora o seguinte. A palavra “chocada” sumiu, e ninguém vai sentir falta.\n\nTudo o que importava no primeiro rascunho está aqui. Sabemos que havia um avô, que ele a deixava ficar perto das ferramentas e que ele morreu. Soubemos disso enquanto algo acontecia, por isso nunca pareceu informação.\n\nOutra pessoa começaria pela tampa e iria voltando no tempo. É outra história, e pode ser boa."
  },
  {
   "heading": "Escreva a primeira frase por último",
   "body": "A primeira frase parece difícil porque você pede a ela que apresente uma história que ainda não conheceu. Então ponha qualquer uma e siga em frente. Com o rascunho pronto, você vai saber do que a história trata e pode voltar para escolher.\n\nAí escreva cinco e escute cada uma. Aqui vão três para Ada.\n\n- **“Faltavam quatro minutos para uma hora, e Ada já tinha virado a placa.”** Discreta. Promete uma história sobre pessoas.\n- **“O relógio tinha parado às duas e dez, o que era estranho, porque estava debaixo da terra desde março.”** Promete um mistério, e talvez um fantasma.\n- **“Meu avô foi enterrado com três coisas, e uma delas está no meu balcão.”** Agora é a própria Ada que conta, e ela parece brava.\n\nNenhuma é a correta. Cada uma abre um livro diferente, então escolha aquele que você quer escrever. Uma primeira frase é uma promessa, e a única ruim é a que a história não cumpre. Se a primeira página é de fantasma e o resto fala de lição de casa, quem lê se sente enganado, por melhor que seja a lição."
  },
  {
   "heading": "Mais três jeitos de começar uma história",
   "body": "Bons começos não se parecem. Aqui vão três, de livros que se leem até hoje.\n\n- **Um fato que não pode ser.** “Marley estava morto, para começar.” É [*Um conto de Natal*](/s/a-christmas-carol-classic), de Charles Dickens. O esperto ali é o “para começar”. O que pode vir depois de morto?\n- **Uma pessoa de quem ninguém gosta.** “Quando mandaram Mary Lennox morar com o tio em Misselthwaite Manor, todos disseram que nunca se tinha visto uma criança tão desagradável. E era verdade.” É [*O jardim secreto*](/s/the-secret-garden-ajflvk), de Frances Hodgson Burnett. Uma menina é mandada para longe, e a autora se recusa a ser gentil com ela.\n- **Uma porta que se fecha.** “Não havia como sair para passear naquele dia.” Esta você já conhece.\n\nUm é uma piada sobre a morte, outro é uma fofoca e outro é uma tarde de chuva. O que eles têm em comum é que cada um deixa você querendo saber alguma coisa.\n\nPegue um livro que você ama, copie à mão o primeiro parágrafo e escreva ao lado de cada frase que pergunta ela desperta. Dez minutos disso ensinam mais do que uma lista de regras, e é você quem escolhe com quem aprender."
  },
  {
   "heading": "Confira o seu começo",
   "body": "Faça primeiro o exercício abaixo. Depois leia a sua página em voz alta e veja a quais destas perguntas você sabe responder.\n\n- O que está diferente hoje?\n- O que alguém quer nas primeiras linhas, mesmo que seja pequeno?\n- O que atrapalha?\n- Que frase faria um desconhecido ler a seguinte? Marque. Se for a quarta, tente começar por ela.\n- Há algum fato que poderia aparecer mais tarde?\n- O resto da história cumpre a promessa da primeira página?\n\nUm “não” não é um erro. Se você sabe por que fez assim, deixe.\n\nNo {{productName}}, ninguém vê a sua história até você publicar um capítulo, então um começo ruim pode ficar lá pelo tempo que for preciso. Se você cortar algo e quiser de volta, “Histórico”, no editor, guarda as versões anteriores por 90 dias. Uma frase que você já ama fica mais segura em “Ideias”. Quando quiser deixar alguém entrar, publique a primeira página no [fórum Primeiros capítulos](/forums) e faça uma pergunta embaixo: “O que vocês acham que acontece depois?” Se arriscarem um palpite, é porque há curiosidade. Se ninguém tiver palpite, talvez a história comece um pouco mais para baixo."
  },
  {
   "heading": "Compare o seu casaco com este",
   "body": "Esta é uma resposta possível para o exercício. A sua vai ser diferente, e a graça é essa.\n\nOs começos riscados foram Sam na festa (nada deu errado ainda) e Sam em casa esvaziando os bolsos (em segurança e com a noite toda pela frente). Este ficou porque aqui ele tem uns dois minutos.\n\n> O casaco tinha a cor certa e o peso errado.\n>\n> Sam percebeu no ônibus, quando pôs as mãos nos bolsos para esquentá-las. No esquerdo havia chaves, e não eram as dele. No direito havia uma foto dobrada duas vezes.\n>\n> Ele a desdobrou embaixo da luz da porta.\n>\n> Era uma foto da casa dele. Alguém a tinha tirado do outro lado da rua, no verão, e desenhado um pequeno círculo em volta da janela do quarto dele.\n>\n> — Próximo ponto? — disse o motorista.\n>\n> Sam olhou para o botão. Olhou para as outras quatro pessoas no ônibus.\n>\n> — Não — disse ele. — Pode seguir.\n\nA primeira frase é quase nada, um casaco que parece estranho no corpo. Depois vem uma coisa por vez: chaves, uma foto, a casa dele, o círculo. Termina numa escolha. Não sabemos de quem é o casaco. No mapa, Sam e essa pessoa ainda não têm nenhuma linha entre eles."
  }
 ],
 "example": {
  "title": "Jane Eyre",
  "author": "Charlotte Brontë",
  "text": "“Fiquei contente: nunca gostei de passeios longos, ainda mais em tardes frias.” Este é o começo do segundo parágrafo. O primeiro só falava do tempo. Com “fiquei contente”, uma pessoa entra nele e não sente o que você esperava. Se o seu começo tiver uma paisagem ou uma tempestade, acrescente uma linha dizendo o que alguém sente diante dela, e faça disso uma surpresa.",
  "link": "/s/jane-eyre-dyogyg"
 },
 "tryIt": {
  "title": "O casaco errado",
  "text": "Alguém volta de uma festa com um casaco que não é seu. Há alguma coisa no bolso. Escreva três começos de duas ou três linhas, cada um num momento diferente da noite. Antes de escolher, desenhe o mapa: de quem é o casaco, e o que essa pessoa é de quem está com ele? Risque dois começos e anote por quê. Depois continue com o que sobrou, até umas 150 palavras, e pare quando a pessoa tiver que decidir alguma coisa. Quando terminar, compare com a versão do passo 10.",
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
  "title": "Como começar uma história: exemplos e um exercício",
  "description": "Como começar uma história: por onde começar, o início de Jane Eyre linha por linha, uma primeira página fraca consertada passo a passo e um exercício.",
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
   "body": "Înainte să cauți o primă propoziție bună, caută minutul potrivit. Spune întâi despre cine e povestea și ce se întâmplă, în una sau două propoziții. Când începi o poveste nouă pe {{productName}}, câmpul pentru descrierea scurtă te întreabă același lucru: despre cine este și ce se întâmplă? Merită să răspunzi înainte de capitolul unu, pentru că vezi repede dacă ai deja o poveste sau doar un loc și o atmosferă.\n\n> Ada, 15 ani, repară ceasuri în atelierul mamei ei. Într-o sâmbătă, un băiat aduce ceasul cu care a fost îngropat bunicul ei.\n\nApoi scrie ce se întâmplă, ca o listă simplă, în ordine, și pune și ce a fost înainte de pagina unu.\n\n1. Bunicul o învață să repare ceasuri.\n2. El moare în martie și e îngropat cu ceasul la mână.\n3. Ada începe să lucreze sâmbăta în atelierul mamei.\n4. Un băiat aduce un ceas la reparat. E al bunicului.\n5. Ea trebuie să hotărască ce îi spune.\n6. Află de unde îl are.\n\nPune acum trei întrebări la fiecare rând.\n\n- E ceva altfel decât ieri?\n- Trebuie cineva să facă ceva în privința asta?\n- S-ar înțelege povestea dacă ar începe aici?\n\nRândul 2 e trist și important, dar nu-i cere nimic Adei. Rândul 6 vine prea târziu, pentru că am pierde șocul. Rândul 4 răspunde da de trei ori, iar rândul 5 așteaptă chiar în spatele lui.\n\nPoți ține lista pe hârtie sau ca evenimente în Story Atlas, planul privat care vine cu fiecare poveste de pe {{productName}}. Deschide Firul poveștii, apoi Cronologie, și dă fiecărui eveniment un număr, aici de la 1 la 6. Numerele păstrează ordinea, așa că poți începe cartea cu rândul 4 și vezi în continuare rândurile 1, 2 și 3 înaintea lui.\n\nDacă merg două rânduri, scrie câteva propoziții din fiecare. O să simți care vrea să continue."
  },
  {
   "heading": "Desenează cine de cine e legat",
   "body": "Tensiunea unui început vine de la oameni, așa că uită-te la ei înainte să-l scrii. Ia o foaie, scrie numele și trage o linie între cei care înseamnă ceva unul pentru altul. Pe linie scrie ce e între ei.\n\n- Bunicul **a învățat-o meserie pe** Ada.\n- Mama Adei **e fiica** bunicului.\n- Ada **ascunde ceasul de** mama ei (în curând).\n- Băiatul și bunicul: **nicio linie**.\n\nUită-te la ultimul rând. Băiatul are ceasul, deci trebuie să existe o linie, iar în atelier nimeni nu știe care. Golul acela e povestea. Dacă harta ta are un gol ca ăsta, încearcă să începi cât mai aproape de el.\n\nÎn Story Atlas, desenul ăsta se numește harta relațiilor. Adaugă personajele, întâi pe Ada și pe bunicul, apoi alege „Adaugă o relație” și un fel, de exemplu părinte, prieten sau dușman. Dacă nu se potrivește niciunul, alege „Personalizată” și scrie cu cuvintele tale, cum ar fi „îi datorează lui”. Cine n-are nicio linie apare sub hartă, la „Încă nu sunt pe hartă”, și acolo ar fi băiatul cu ceasul. Familia, dragostea și conflictul au linii diferite, așa că observi și dacă toți din povestea ta se înțeleg puțin prea bine.\n\nDeschide apoi pagina fiecăruia și completează două câmpuri la „Pe dinăuntru”: „Ce își dorește” și „Secrete”. Ada vrea acasă. Băiatul vrea ceasul reparat azi și nu spune de ce tocmai azi. Ai doi oameni care nu pot reuși amândoi și n-ai scris încă nicio propoziție.\n\nUnii scriitori nu plănuiesc niciodată așa ceva. Scriu întâi scena și îi cunosc pe oameni acolo. Dacă și tu faci la fel, desenează harta după aceea și vezi ce ți-a ieșit."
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

-- sv: Så skriver du din första dikt
select pg_temp.publish_guide_translation('writing-your-first-poem', 'sv', $json${
 "title": "Så skriver du din första dikt",
 "summary": "Följ en kort dikt från de första anteckningarna till den sista strykningen och skriv sedan en egen.",
 "subtitle": "Följ en kort dikt från de första anteckningarna till den sista strykningen. Med radbrytningar, rim, enkla former och en övning.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "När du ska skriva en dikt tittar du noga på en enda liten sak, skriver ner vad du ser och stryker orden som förklarar. Det som blir kvar ska få någon att se eller känna något. Dikten behöver inte rimma, och den behöver varken vara lång eller låta gammal.\n\nDet som gör den till en dikt är att du bestämmer var varje rad slutar. I en berättelse är det sidans kant som bestämmer. I en dikt är det du, och det lilla valet ändrar hur orden låter.\n\nDet finns inget officiellt sätt att göra en dikt. I den här guiden ser du en bli till, med de dåliga raderna kvar, så att du kan ta det som hjälper och göra resten på ditt sätt.",
 "steps": [
  {
   "heading": "Se en dikt arbeta: en spindel och en stor fråga",
   "body": "Walt Whitman skrev en gång en dikt om en spindel. Den är tio rader lång, och så här börjar de två halvorna i svensk översättning.\n\n> En tyst och tålmodig spindel,  \n> jag såg den stå på en liten udde, alldeles ensam,\n\nEn udde sticker ut i havet, så den här måste vara pytteliten. Spindeln står längst ut och kastar tråd, gång på gång, rakt ut i tomma luften. Sedan vänder dikten.\n\n> Och du, min själ, där du står,  \n> omgiven, avskild, i rymdens måttlösa hav,\n\nTitta på vad han gjorde.\n\n- **Han tittade först.** Halva dikten är bara en spindel. Han säger inte att den betyder något förrän du kan se den.\n- **Han valde en liten sak.** En människa som känner sig ensam i universum är svår att se framför sig. En spindel på en kant är lätt.\n- **Han upprepade ett ord.** Spindeln skickar ut ”tråd, tråd, tråd”. Man hör den försöka tre gånger.\n- **Han rimmade aldrig.** Det låter ändå som en dikt, för raderna stiger och faller som när någon tänker högt.\n\nTill slut förklarar han faktiskt liknelsen. Många poeter hade stannat vid spindeln och litat på att du klarar resten. Här får du se båda sätten, så att du kan välja."
  },
  {
   "heading": "Vad du kan skriva om: något litet",
   "body": "”Kärlek” och ”ensamhet” är för stora för att titta på. Ta ett föremål, och ta ett som någon har använt. Då följer känslan med.\n\nDikten vi ska göra här handlar om en mugg. Den tillhör en syster som har flyttat. Innan det blir någon poesi kommer anteckningarna.\n\n- blå, med ett hack i kanten\n- en brun rand inuti, där teet brukade sluta\n- örat pekar åt vänster, för hon är vänsterhänt\n- öronen på de andra muggarna pekar åt höger\n- mamma diskar den med de andra, och ingen har använt den sedan i september\n- jag vände den åt höger i morse, och sedan vände jag tillbaka den\n\nDe två första hade vem som helst sett. Resten är sådant som bara någon i det köket kan veta, och det är de som är värda att spara. Systern är förresten påhittad, och det är ”jag” som vänder muggen också. Den som talar i en dikt behöver inte vara du.\n\nNär du gör din egen lista ska du inte sluta vid fem. De bra anteckningarna brukar komma när man tror att man är klar."
  },
  {
   "heading": "Bryt en vanlig mening på tre sätt",
   "body": "Ta den bästa anteckningen och skriv den som en vanlig mening. ”Min systers mugg står kvar på hyllan med örat åt vänster.” Prova sedan att dela upp den i rader.\n\n> Min systers mugg står kvar på hyllan  \n> med örat åt vänster.\n\nDet här är lugnt. Varje rad är en färdig bit, så man vilar i slutet av den.\n\n> Min systers mugg  \n> står kvar  \n> på hyllan\n\nNu står ”står kvar” för sig självt och säger två saker. Muggen är kvar, och någon annan är det inte.\n\n> med örat åt  \n> vänster.\n\nHär får man vänta på sista ordet, och när det kommer gör det också två saker. Det är bara ett håll, men ensamt på sin rad pekar det mot någon som inte är där.\n\nInte ett ord ändrades. Det är vad en radbrytning kan göra: ögat stannar ett ögonblick i slutet av raden, så ordet där hörs. Korta rader gör läsaren långsammare och kan kännas spända. Långa rader, som Whitmans, har plats att rulla.\n\nDu kanske tycker bäst om den första. Säg alla tre högt innan du bestämmer dig."
  },
  {
   "heading": "Skriv ett första utkast som säger för mycket",
   "body": "Skriv nu alltihop snabbt, och låt det bli dåligt. Så här.\n\n> Min syster flyttade i september  \n> och jag saknar henne så det gör ont.  \n> Hennes blå mugg står på hyllan  \n> som en ensam båt på ett tyst hav.  \n> Örat pekar åt vänster  \n> för hon är vänsterhänt.  \n> Mamma diskar den med de andra.  \n> Ingen använder den och huset är sorgset.  \n> I morse vände jag den åt höger  \n> och sedan vände jag tillbaka den  \n> för jag vill att hon ska komma hem.\n\nAllt är med, och det är det ett första utkast är till för. Man kan inte stryka i en dikt som inte är skriven.\n\nVill du skriva den på {{productName}} startar du en ny berättelse, väljer Poesi och sedan ”Skapa och skriv dikt ett”. Enter ger en ny rad, och Enter två gånger ger en ny strof, alltså en grupp rader med luft omkring. Raderna stannar precis där du bryter dem, även i mobilen."
  },
  {
   "heading": "Stryk raderna som förklarar",
   "body": "Läs utkastet igen och fråga om varje rad: visar den mig något, eller talar den om vad jag ska känna?\n\n- **”jag saknar henne så det gör ont”** och **”huset är sorgset”.** Stryk. Muggen säger det redan, och den säger det bättre.\n- **”som en ensam båt på ett tyst hav.”** Stryk. Det låter som en dikt, och det är just felet. Ingen i det köket tänkte på båtar.\n- **”för hon är vänsterhänt.”** Det behöver läsaren veta, men raden är trög. Det kan stå i titeln.\n- **”för jag vill att hon ska komma hem.”** Stryk. Den är svårast att släppa, för den är sann. Men titta på raden före. Någon vänder en mugg åt höger och vänder sedan tillbaka den. Du vet varför.\n- **”blå.”** Fint, men ordet gör ingen nytta här. Bort.\n\nEn dikt får säga sin känsla rakt ut, och det finns stora dikter som gör det. Behåller du en sådan rad, låt det bli en enda, och välj den du skulle kunna säga högt till någon."
  },
  {
   "heading": "Läs högt och laga ljudet",
   "body": "Det här blev kvar, med de bästa radbrytningarna från steg 3.\n\n> **Vänsterhänt**\n>\n> Min systers mugg  \n> står kvar på hyllan  \n> med örat åt  \n> vänster.\n>\n> Mamma diskar den  \n> med de andra.  \n> Ingen har använt den  \n> sedan i september.\n>\n> I morse  \n> vände jag den åt höger.\n>\n> Sedan vände jag tillbaka den.\n\nLäs den högt och lyssna efter tre saker.\n\n- **Var du snubblar.** I en tidigare version stod det ”Den har inte blivit använd av någon sedan i september”, och munnen fastnade. Det kortare var lättare att säga.\n- **Ljud som svarar varandra.** ”Vänster” och ”vände” börjar likadant, och ”vände jag” kommer tillbaka en gång till på slutet. Det behöver man inte planera. När du hör det, behåll det.\n- **Var tystnaden är.** Mellanrummet före sista raden är diktens längsta väntan. Något händer där, och dikten säger inte vad.\n\nUtkastet hade 69 ord och det här har 36. Blir din dikt längre när du arbetar om den går det också bra. Whitman fyllde på sin bok under större delen av livet."
  },
  {
   "heading": "Måste en dikt rimma?",
   "body": "Nej. Whitmans spindel gör det inte, och inte muggen heller. Rim är ett av verktygen som får ord att låta som om de hör ihop, och det är ett starkt verktyg. William Blake använde det som en trumma. Så här kan det låta på svenska.\n\n> Tiger, tiger, klar din brand  \n> brinner djupt i nattens land,\n\nProblemen börjar när rimmet bestämmer vad du säger. Se vad som händer med muggen.\n\n> Min systers mugg är blå och fin,  \n> jag lånar den som vore den min.\n\nDet är prydligt, och det är inte sant. Ingen dricker ur den muggen, och det var ju hela dikten. ”Fin” ville ha ”min”, och fick som det ville.\n\nÄlskar du rim ska du rimma, men ge dig själv fler ord att välja på. Sluta raden på ett ord som mycket rimmar på, som ”natt”, i stället för ett som nästan inget rimmar på. Prova ett halvrim, som ”fin” och ”vind”. Och om rimmet får dig att säga något du inte menar, ändra raden före."
  },
  {
   "heading": "Prova en form, eller hitta på en egen",
   "body": "En del blir helt stela när allt är tillåtet. En form ger dig en liten låda att spjärna emot. Här är fyra som passar en första dikt.\n\n- **Fri vers:** inget bestämt rim och ingen bestämd längd. Du väljer var raderna slutar. Muggen är fri vers.\n- **Rimmade par:** två rader i taget, ofta med rim. Bra för ett skämt eller en berättelse.\n- **Haiku:** tre korta rader om ett ögonblick. Många räknar 5, 7 och 5 stavelser, och många poeter räknar inte alls.\n- **En listdikt:** varje rad börjar likadant. ”Saker som pappa har i bilen.” Den skriver nästan sig själv, fram till sista raden, som ska överraska dig.\n\nDu kan börja i en av formerna och bryta mot reglerna halvvägs. Läsaren märker när ett mönster tar slut, så låt det ta slut där det betyder mest."
  },
  {
   "heading": "Hitta första raden, sista raden och titeln",
   "body": "**Första raden** får vara enkel. ”Min systers mugg” är inte fyndigt, men du får något i handen direkt. Behöver dikten tre rader för att värma upp, prova att börja på den fjärde.\n\n**Sista raden** är där de flesta första dikter går fel, för man vill vara säker på att läsaren har förstått. Håll ett finger över din sista rad. Blir dikten bättre utan? Utkastet om muggen fortsatte en rad för länge, och det gör många första utkast. Ett slut som är en handling eller en bild brukar stanna kvar längre än ett som är en lärdom.\n\n**Titeln** är en extra rad på köpet. Den kan bära en uppgift så att dikten slipper. ”Vänsterhänt” förklarar örat innan du ens har sett muggen. ”Sorg” hade gett dig svaret.\n\nLåt dikten ligga en dag och läs den en gång till. När kapitlet har formen Dikt visar panelen ”Den här dikten” hur många rader, strofer och ord du har. Då ser du snabbt vad en strykning gjorde."
  },
  {
   "heading": "Kontrollera din dikt och jämför med den här",
   "body": "Gör övningen först. Fråga sedan:\n\n- Ser jag föremålet utan att någon säger vad jag ska känna?\n- Finns det en detalj som bara den som var där kan veta?\n- Slutar varje rad på ett ord som förtjänar det?\n- Vilken rad är med bara för att den låter som poesi?\n- Slutar dikten i tid?\n\nOch en till, som är viktigast: låter det som jag?\n\nHär är ett svar på övningen, om en nyckel.\n\n> **Reservnyckeln**\n>\n> Den ligger under tredje krukan.  \n> Mamma vet. Grannen vet.  \n> Katten har sett oss lyfta på krukan.\n>\n> När pappa har glömt sin  \n> ringer han på  \n> och väntar\n>\n> på att någon av oss ska komma.\n\nKänslan nämns ingenstans. Han vet var nyckeln ligger, och han ringer på. Log du lite åt honom har dikten gjort sitt.\n\nDin kan vara högljuddare, längre eller roligare än så här. Den kan rimma från början till slut. Spara den, skriv datum på den och skriv en ny i morgon om något annat i samma rum."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "”Tills den skira tråd du kastar fäster någonstans, o min själ.” Det är sista raden i dikten om spindeln, i svensk översättning. Whitman säger inte om tråden någonsin fäster. Läs raden högt och lägg märke till vart rösten tar vägen på slutet. Prova sedan att lämna din egen dikt mitt i något.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Ett föremål, inga känslor vid namn",
  "text": "Välj ett föremål i närheten som någon har använt. Skriv tio anteckningar om det, och låt de tre sista vara saker som bara du vet. Gör den bästa anteckningen till en vanlig mening och bryt den i rader på tre olika sätt. Skriv sedan en dikt på 6 till 12 rader. Säg inte vad känslan heter. När du är klar håller du för sista raden och ser om dikten blir bättre utan. Jämför sedan med dikten i steg 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Skriva dikt för nybörjare: en dikt, steg för steg",
  "description": "Så skriver du en dikt steg för steg: välj ett föremål, bryt raderna, stryk det som förklarar. Med rim, enkla former, en färdig dikt och en övning.",
  "hidden": false
 }
}$json$::jsonb);

-- nb: Slik skriver du ditt første dikt
select pg_temp.publish_guide_translation('writing-your-first-poem', 'nb', $json${
 "title": "Slik skriver du ditt første dikt",
 "summary": "Følg et kort dikt fra de første notatene til det siste kuttet, og skriv så ditt eget.",
 "subtitle": "Følg et kort dikt fra de første notatene til det siste kuttet. Med linjeskift, rim, enkle former og en øvelse.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Når du skal skrive et dikt, ser du nøye på én liten ting, noterer det du legger merke til, og stryker ordene som forklarer. Det som er igjen, skal få noen til å se eller føle noe. Diktet må ikke rime, og det trenger verken å være langt eller høres gammelt ut.\n\nDet som gjør det til et dikt, er at du bestemmer hvor hver linje slutter. I en fortelling er det kanten av siden som bestemmer. I et dikt er det deg, og det lille valget endrer hvordan ordene høres ut.\n\nDet finnes ingen offisiell måte å lage et dikt på. I denne guiden ser du et dikt bli til, med de dårlige linjene i behold, så du kan ta det som hjelper, og gjøre resten på din måte.",
 "steps": [
  {
   "heading": "Se et dikt i arbeid: en edderkopp og et stort spørsmål",
   "body": "Walt Whitman skrev en gang et dikt om en edderkopp. Det er ti linjer langt, og slik begynner de to halvdelene på norsk.\n\n> En stille, tålmodig edderkopp,  \n> jeg så den stå på et lite nes, helt alene,\n\nEt nes stikker ut i havet, så dette må være bitte lite. Edderkoppen står ytterst og kaster ut tråd, igjen og igjen, rett ut i løse lufta. Så snur diktet.\n\n> Og du, min sjel, der du står,  \n> omgitt, avsondret, i rommets umålelige hav,\n\nSe på hva han gjorde.\n\n- **Han så først.** Halve diktet er bare en edderkopp. Han sier ikke at den betyr noe før du kan se den.\n- **Han valgte en liten ting.** Et menneske som føler seg alene i universet, er vanskelig å se for seg. En edderkopp på en kant er lett.\n- **Han gjentok et ord.** Edderkoppen sender ut «tråd, tråd, tråd». Du hører den prøve tre ganger.\n- **Han rimte aldri.** Det høres likevel ut som et dikt, for linjene stiger og faller som når noen tenker høyt.\n\nTil slutt forklarer han faktisk sammenligningen. Mange poeter ville ha stoppet ved edderkoppen og stolt på at du klarer resten. Her får du se begge måtene, så du kan velge."
  },
  {
   "heading": "Hva du kan skrive om: noe lite",
   "body": "«Kjærlighet» og «ensomhet» er for store til å se på. Ta en ting, og ta en som noen har brukt. Da følger følelsen med.\n\nDiktet vi skal lage her, handler om en kopp. Den tilhører en søster som har flyttet. Før det blir noe poesi, kommer notatene.\n\n- blå, med et hakk i kanten\n- en brun strek inni, der teen pleide å slutte\n- hanken peker mot venstre, for hun er venstrehendt\n- alle andres hanker peker mot høyre\n- mamma vasker den sammen med de andre, og ingen har brukt den siden september\n- jeg snudde den mot høyre i dag tidlig, og så snudde jeg den tilbake\n\nDe to første ville hvem som helst ha sett. Resten er slikt som bare noen på det kjøkkenet kan vite, og det er dem det er verdt å ta vare på. Søsteren er forresten oppdiktet, og det er «jeg» som snur koppen også. Den som snakker i et dikt, trenger ikke å være deg.\n\nNår du lager din egen liste, skal du ikke stoppe på fem. De gode notatene kommer gjerne når du tror du er ferdig."
  },
  {
   "heading": "Del en vanlig setning på tre måter",
   "body": "Ta det beste notatet og skriv det som en vanlig setning. «Koppen til søsteren min står igjen på hylla med hanken mot venstre.» Prøv så å dele den i linjer.\n\n> Koppen til søsteren min står igjen på hylla  \n> med hanken mot venstre.\n\nDette er rolig. Hver linje er en ferdig bit, så du hviler på slutten av den.\n\n> Koppen til søsteren min  \n> står igjen  \n> på hylla\n\nNå står «står igjen» alene, og det betyr to ting. Koppen er der fortsatt, og noen har reist fra den.\n\n> med hanken mot  \n> venstre.\n\nHer må du vente på det siste ordet, og når det kommer, gjør det også to ting. Det er bare en retning, men alene på linja peker det mot en som ikke er der.\n\nIkke ett ord ble endret. Det er det et linjeskift kan gjøre: Øyet stopper et øyeblikk på slutten av linja, så ordet der blir hørt. Korte linjer gjør leseren langsommere og kan kjennes anspent. Lange linjer, som Whitmans, har plass til å rulle.\n\nKanskje liker du den første best. Si alle tre høyt før du bestemmer deg."
  },
  {
   "heading": "Skriv et førsteutkast som sier for mye",
   "body": "Skriv nå alt sammen fort, og la det bli dårlig. Slik.\n\n> Søsteren min flyttet i september  \n> og jeg savner henne så det gjør vondt.  \n> Den blå koppen hennes står på hylla  \n> som en ensom båt på et stille hav.  \n> Hanken peker mot venstre  \n> for hun er venstrehendt.  \n> Mamma vasker den sammen med de andre.  \n> Ingen bruker den, og huset er trist.  \n> I dag tidlig snudde jeg den mot høyre  \n> og så snudde jeg den tilbake  \n> for jeg vil at hun skal komme hjem.\n\nAlt er med, og det er det et førsteutkast er til for. Du kan ikke kutte i et dikt du ikke har skrevet.\n\nVil du skrive det på {{productName}}, begynner du en ny fortelling, velger Poesi og så «Opprett og skriv dikt nummer én». Enter gir en ny linje, og Enter to ganger gir en ny strofe, altså en gruppe linjer med luft rundt. Linjene blir stående akkurat der du deler dem, også på mobilen."
  },
  {
   "heading": "Stryk linjene som forklarer",
   "body": "Les utkastet på nytt og spør om hver linje: Viser den meg noe, eller forteller den meg hva jeg skal føle?\n\n- **«jeg savner henne så det gjør vondt»** og **«huset er trist».** Stryk. Koppen sier det allerede, og den sier det bedre.\n- **«som en ensom båt på et stille hav.»** Stryk. Det høres ut som et dikt, og det er nettopp feilen. Ingen på det kjøkkenet tenkte på båter.\n- **«for hun er venstrehendt.»** Dette trenger leseren å vite, men linja er treg. Det kan stå i tittelen.\n- **«for jeg vil at hun skal komme hjem.»** Stryk. Den er vanskeligst å gi slipp på, for den er sann. Men se på linja foran. Noen snur en kopp og snur den så tilbake. Du vet hvorfor.\n- **«blå.»** Fint, men ordet gjør ingen nytte her. Ut.\n\nEt dikt kan si følelsen sin rett ut, og noen av de store gjør det. Beholder du en slik linje, la det bli med én, og velg den du kunne ha sagt høyt til noen."
  },
  {
   "heading": "Les høyt og rett på lyden",
   "body": "Dette ble igjen, med de beste linjeskiftene fra steg 3.\n\n> **Venstrehendt**\n>\n> Koppen til søsteren min  \n> står igjen på hylla  \n> med hanken mot  \n> venstre.\n>\n> Mamma vasker den  \n> sammen med de andre.  \n> Ingen har brukt den  \n> siden september.\n>\n> I dag tidlig  \n> snudde jeg den mot høyre.\n>\n> Så snudde jeg den tilbake.\n\nLes det høyt og lytt etter tre ting.\n\n- **Hvor du snubler.** I en tidligere versjon sto det «Den har ikke blitt brukt av noen siden september», og munnen satte seg fast. Det korteste var lettest å si.\n- **Lyder som svarer hverandre.** «Søsteren», «står» og «snudde» begynner alle på s, og «snudde jeg den» kommer tilbake en gang til på slutten. Dette trenger du ikke å planlegge. Når du hører det, behold det.\n- **Hvor stillheten er.** Mellomrommet før siste linje er den lengste pausen i diktet. Noe skjer der, og diktet sier ikke hva.\n\nUtkastet hadde 72 ord, og dette har 38. Blir ditt lengre når du arbeider med det, er det også greit. Whitman bygde ut boka si gjennom det meste av livet."
  },
  {
   "heading": "Må et dikt rime?",
   "body": "Nei. Whitmans edderkopp gjør det ikke, og det gjør ikke koppen heller. Rim er ett av verktøyene som får ord til å høres ut som om de hører sammen, og det er et sterkt verktøy. William Blake brukte det som en tromme. Slik kan det høres ut på norsk.\n\n> Tiger, tiger, flammeprakt  \n> dypt i skogen, nattens vakt,\n\nProblemene begynner når rimet bestemmer hva du sier. Se hva som skjer med koppen.\n\n> Min søsters kopp er blå og fin,  \n> jeg låner den som var den min.\n\nDet er pent, og det er ikke sant. Ingen drikker av den koppen, og det var jo hele diktet. «Fin» ville ha «min», og fikk det som det ville.\n\nElsker du rim, så rim, men gi deg selv flere ord å velge mellom. La linja slutte på et ord mye rimer på, som «natt», i stedet for et nesten ingenting rimer på. Prøv et halvrim, som «fin» og «vind». Og hvis rimet får deg til å si noe du ikke mener, endrer du linja foran."
  },
  {
   "heading": "Prøv en form, eller finn på din egen",
   "body": "Noen fryser helt til når alt er lov. En form gir deg en liten boks å presse mot. Her er fire som passer til et første dikt.\n\n- **Frie vers:** ingen faste rim og ingen fast lengde. Du bestemmer hvor linjene slutter. Koppen er skrevet i frie vers.\n- **Rimpar:** to linjer om gangen, ofte med rim. Fint til en vits eller en fortelling.\n- **Haiku:** tre korte linjer om ett øyeblikk. Mange teller 5, 7 og 5 stavelser, og mange poeter teller ikke i det hele tatt.\n- **Et listedikt:** hver linje begynner likt. «Ting pappa har i bilen.» Det skriver nesten seg selv, helt til siste linje, som bør overraske deg.\n\nDu kan begynne i en av formene og bryte reglene halvveis. Leseren merker når et mønster stopper, så la det stoppe der det betyr mest."
  },
  {
   "heading": "Finn første linje, siste linje og tittelen",
   "body": "**Første linje** kan være enkel. «Koppen til søsteren min» er ikke noe lurt, men du får noe i hånda med en gang. Trenger diktet tre linjer på å varme opp, prøv å begynne på den fjerde.\n\n**Siste linje** er der de fleste første dikt går galt, for vi vil være sikre på at leseren har forstått. Hold en finger over din siste linje. Blir diktet bedre uten? Utkastet om koppen holdt på en linje for lenge, og det gjør mange førsteutkast. En slutt som er en handling eller et bilde, blir gjerne sittende lenger enn en som er en lærdom.\n\n**Tittelen** er en gratis ekstralinje. Den kan bære en opplysning, så diktet slipper. «Venstrehendt» forklarer hanken før du har møtt koppen. «Sorg» ville ha gitt deg svaret.\n\nLa diktet ligge en dag, og les det så en gang til. Når kapitlet har formen Dikt, viser panelet «Dette diktet» hvor mange linjer, strofer og ord du har. Da ser du fort hva et kutt gjorde."
  },
  {
   "heading": "Sjekk diktet ditt, og sammenlign med dette",
   "body": "Gjør øvelsen først. Spør så:\n\n- Kan jeg se tingen uten å få vite hva jeg skal føle?\n- Er det en detalj som bare en som var der, kan vite?\n- Slutter hver linje på et ord som fortjener det?\n- Hvilken linje er med bare fordi den høres ut som poesi?\n- Stopper det i tide?\n\nOg en til, som er viktigst: Høres det ut som meg?\n\nHer er ett svar på øvelsen, om en nøkkel.\n\n> **Reservenøkkelen**\n>\n> Den ligger under den tredje blomsterpotta.  \n> Mamma vet det. Naboen vet det.  \n> Katten har sett oss løfte på blomsterpotta.\n>\n> Når pappa har glemt sin  \n> ringer han på  \n> og venter\n>\n> på at en av oss skal komme.\n\nFølelsen blir ikke nevnt noe sted. Han vet hvor nøkkelen er, og han ringer på. Smilte du litt av ham, har diktet gjort jobben sin.\n\nDitt kan være mer høylytt, lengre eller morsommere enn dette. Det kan rime fra først til sist. Ta vare på det, skriv dato på det, og skriv et nytt i morgen om noe annet i samme rom."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "«Til den tynne tråden du kaster, fester seg et sted, o min sjel.» Dette er siste linje i diktet om edderkoppen, på norsk. Whitman sier ikke om tråden noen gang fester seg. Les linja høyt og legg merke til hvor stemmen går på slutten. Prøv så å forlate ditt eget dikt midt i noe.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Én ting, ingen følelser ved navn",
  "text": "Velg en ting i nærheten som noen har brukt. Skriv ti notater om den, og la de tre siste være ting bare du vet. Gjør det beste notatet til en vanlig setning, og del den i linjer på tre ulike måter. Skriv så et dikt på 6 til 12 linjer. Ikke si hva følelsen heter. Når du er ferdig, holder du over siste linje og ser om diktet er bedre uten. Sammenlign så med diktet i steg 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Skrive dikt for nybegynnere: ett dikt, steg for steg",
  "description": "Slik skriver du et dikt steg for steg: velg en ting, del linjene, stryk det som forklarer. Med rim, enkle former, et ferdig dikt og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- da: Sådan skriver du dit første digt
select pg_temp.publish_guide_translation('writing-your-first-poem', 'da', $json${
 "title": "Sådan skriver du dit første digt",
 "summary": "Følg et kort digt fra de første noter til den sidste linje, der ryger ud, og skriv så dit eget.",
 "subtitle": "Følg et kort digt fra de første noter til den sidste linje, der ryger ud. Med linjeskift, rim, enkle former og en øvelse.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Når du vil skrive et digt, ser du grundigt på én lille ting, skriver ned, hvad du lægger mærke til, og streger de ord ud, der forklarer. Det, der er tilbage, skal få nogen til at se eller føle noget. Digtet behøver ikke at rime, og det behøver hverken at være langt eller lyde gammelt.\n\nDet, der gør det til et digt, er, at du bestemmer, hvor hver linje slutter. I en fortælling er det sidens kant, der bestemmer. I et digt er det dig, og det lille valg ændrer, hvordan ordene lyder.\n\nDer findes ingen officiel måde at lave et digt på. I denne guide ser du et blive til, med de dårlige linjer i behold, så du kan tage det, der hjælper, og gøre resten på din egen måde.",
 "steps": [
  {
   "heading": "Se et digt arbejde: en edderkop og et stort spørgsmål",
   "body": "Walt Whitman skrev engang et digt om en edderkop. Det er ti linjer langt, og sådan begynder de to halvdele på dansk.\n\n> En stille, tålmodig edderkop,  \n> jeg så den stå på et lille næs, helt alene,\n\nEt næs stikker ud i havet, så det her må være bittelille. Edderkoppen står yderst og kaster tråd, igen og igen, lige ud i den tomme luft. Så vender digtet.\n\n> Og du, min sjæl, hvor du står,  \n> omgivet, afsondret, i rummets umålelige hav,\n\nSe på, hvad han gjorde.\n\n- **Han kiggede først.** Halvdelen af digtet er bare en edderkop. Han siger ikke, at den betyder noget, før du kan se den.\n- **Han valgte en lille ting.** Et menneske, der føler sig alene i universet, er svært at se for sig. En edderkop på en kant er let.\n- **Han gentog et ord.** Edderkoppen sender »tråd, tråd, tråd« ud. Man kan høre den prøve tre gange.\n- **Han rimede aldrig.** Det lyder alligevel som et digt, for linjerne stiger og falder, som når nogen tænker højt.\n\nTil sidst forklarer han faktisk sammenligningen. Mange digtere ville være stoppet ved edderkoppen og have stolet på, at du klarer resten. Her får du begge måder at se, så du kan vælge."
  },
  {
   "heading": "Hvad du kan skrive om: noget lille",
   "body": "»Kærlighed« og »ensomhed« er for store at kigge på. Tag en ting, og tag en, som nogen har brugt. Så følger følelsen med.\n\nDigtet, vi skal lave her, handler om en kop. Den tilhører en søster, der er flyttet. Før det bliver til poesi, kommer noterne.\n\n- blå, med et hak i kanten\n- en brun streg indeni, hvor teen plejede at slutte\n- hanken vender mod venstre, for hun er venstrehåndet\n- alle andres hanke vender mod højre\n- min mor vasker den op sammen med de andre, og ingen har brugt den siden september\n- jeg vendte den mod højre i morges, og så vendte jeg den tilbage\n\nDe to første ville hvem som helst have set. Resten er noget, som kun en i det køkken kan vide, og det er dem, der er værd at gemme. Søsteren er i øvrigt opdigtet, og det er det »jeg«, der vender koppen, også. Den, der taler i et digt, behøver ikke at være dig.\n\nNår du laver din egen liste, så stop ikke ved fem. De gode noter kommer gerne, når man tror, man er færdig."
  },
  {
   "heading": "Del en almindelig sætning på tre måder",
   "body": "Tag den bedste note, og skriv den som en almindelig sætning. »Min søsters kop står tilbage på hylden med hanken mod venstre.« Prøv så at dele den op i linjer.\n\n> Min søsters kop står tilbage på hylden  \n> med hanken mod venstre.\n\nDet her er roligt. Hver linje er et færdigt stykke, så man hviler, når den slutter.\n\n> Min søsters kop  \n> står tilbage  \n> på hylden\n\nNu står »står tilbage« alene, og det betyder to ting. Koppen er der endnu, og nogen er gået fra den.\n\n> med hanken mod  \n> venstre.\n\nHer må man vente på det sidste ord, og når det kommer, gør det også to ting. Det er bare en retning, men alene på sin linje peger det mod en, der ikke er der.\n\nIkke et ord blev ændret. Det er det, et linjeskift kan: Øjet standser et øjeblik, når linjen slutter, så ordet dér bliver hørt. Korte linjer gør læseren langsommere og kan føles anspændte. Lange linjer, som Whitmans, har plads til at rulle.\n\nMåske kan du bedst lide den første. Sig alle tre højt, før du bestemmer dig."
  },
  {
   "heading": "Skriv et første udkast, der siger for meget",
   "body": "Skriv nu det hele hurtigt, og lad det bare blive dårligt. Sådan her.\n\n> Min søster flyttede i september  \n> og jeg savner hende, så det gør ondt.  \n> Hendes blå kop står på hylden  \n> som en ensom båd på et stille hav.  \n> Hanken vender mod venstre  \n> for hun er venstrehåndet.  \n> Min mor vasker den op med de andre.  \n> Ingen bruger den, og huset er trist.  \n> I morges vendte jeg den mod højre  \n> og så vendte jeg den tilbage  \n> for jeg vil have, at hun kommer hjem.\n\nDet hele er med, og det er det, et første udkast er til. Man kan ikke skære i et digt, man ikke har skrevet.\n\nVil du skrive det på {{productName}}, begynder du en ny fortælling, vælger Poesi og så »Opret, og skriv det første digt«. Enter giver en ny linje, og Enter to gange giver en ny strofe, altså en gruppe linjer med luft omkring. Linjerne bliver præcis der, hvor du deler dem, også på mobilen."
  },
  {
   "heading": "Streg de linjer ud, der forklarer",
   "body": "Læs udkastet igen, og spørg ved hver linje: Viser den mig noget, eller fortæller den mig, hvad jeg skal føle?\n\n- **»jeg savner hende, så det gør ondt«** og **»huset er trist«.** Ud. Det siger koppen allerede, og den siger det bedre.\n- **»som en ensom båd på et stille hav.«** Ud. Det lyder som et digt, og det er netop fejlen. Ingen i det køkken tænkte på både.\n- **»for hun er venstrehåndet.«** Det har læseren brug for at vide, men linjen er tung. Det kan stå i titlen.\n- **»for jeg vil have, at hun kommer hjem.«** Ud. Den er sværest at give slip på, for den er sand. Men se på linjen før. Nogen vender en kop og vender den så tilbage. Du ved hvorfor.\n- **»blå.«** Fint, men ordet gør ingen gavn her. Væk.\n\nEt digt må gerne sige sin følelse lige ud, og nogle af de store gør det. Beholder du sådan en linje, så lad det blive ved én, og vælg den, du kunne sige højt til nogen."
  },
  {
   "heading": "Læs det højt, og ret på lyden",
   "body": "Det her blev tilbage, med de bedste linjeskift fra trin 3.\n\n> **Venstrehåndet**\n>\n> Min søsters kop  \n> står tilbage på hylden  \n> med hanken mod  \n> venstre.\n>\n> Min mor vasker den op  \n> med de andre.  \n> Ingen har brugt den  \n> siden september.\n>\n> I morges  \n> vendte jeg den mod højre.\n>\n> Så vendte jeg den tilbage.\n\nLæs det højt, og lyt efter tre ting.\n\n- **Hvor du snubler.** I en tidligere version stod der »Den er ikke blevet brugt af nogen siden september«, og munden gik i stå. Det korte var lettere at sige.\n- **Lyde, der svarer hinanden.** »Venstre« og »vendte« begynder ens, og »tilbage« kommer igen til allersidst. Det behøver du ikke at planlægge. Når du hører det, så behold det.\n- **Hvor stilheden er.** Mellemrummet før sidste linje er digtets længste ventetid. Der sker noget i det, og digtet siger ikke hvad.\n\nUdkastet havde 71 ord, og det her har 37. Bliver dit længere, når du arbejder med det, er det også fint. Whitman blev ved med at føje til sin bog det meste af livet."
  },
  {
   "heading": "Skal et digt rime?",
   "body": "Nej. Whitmans edderkop gør det ikke, og det gør koppen heller ikke. Rim er et af de redskaber, der får ord til at lyde, som om de hører sammen, og det er et stærkt redskab. William Blake brugte det som en tromme. Sådan kan det lyde på dansk.\n\n> Tiger, tiger, flammepragt  \n> dybt i skoven, nattens vagt,\n\nProblemerne begynder, når rimet bestemmer, hvad du siger. Se, hvad der sker med koppen.\n\n> Min søsters kop er blå og fin,  \n> jeg låner den, som var den min.\n\nDet er nydeligt, og det er ikke sandt. Ingen drikker af den kop, og det var jo hele digtet. »Fin« ville have »min« og fik sin vilje.\n\nElsker du rim, så rim, men giv dig selv flere ord at vælge imellem. Slut linjen med et ord, som meget rimer på, for eksempel »nat«, i stedet for et, som næsten intet rimer på. Prøv et halvrim, som »fin« og »vind«. Og får rimet dig til at sige noget, du ikke mener, så lav linjen før om."
  },
  {
   "heading": "Prøv en form, eller find på din egen",
   "body": "Nogle går helt i stå, når alt er tilladt. En form giver dig en lille kasse at skubbe imod. Her er fire, der passer til et første digt.\n\n- **Frie vers:** ingen faste rim og ingen fast længde. Du bestemmer, hvor linjerne slutter. Koppen er skrevet i frie vers.\n- **Rimpar:** to linjer ad gangen, ofte med rim. Godt til en vittighed eller en fortælling.\n- **Haiku:** tre korte linjer om ét øjeblik. Mange tæller 5, 7 og 5 stavelser, og mange digtere tæller slet ikke.\n- **Et listedigt:** hver linje begynder ens. »Ting, min far har i bilen.« Det skriver næsten sig selv, indtil den sidste linje, som skal overraske dig.\n\nDu kan begynde i en af formerne og bryde reglerne halvvejs. Læseren lægger mærke til, når et mønster holder op, så lad det holde op dér, hvor det betyder mest."
  },
  {
   "heading": "Find første linje, sidste linje og titlen",
   "body": "**Første linje** må gerne være enkel. »Min søsters kop« er ikke smart, men du får noget i hånden med det samme. Skal digtet bruge tre linjer på at varme op, så prøv at begynde ved den fjerde.\n\n**Sidste linje** er dér, de fleste første digte går galt, for vi vil være sikre på, at læseren har forstået det. Hold en finger over din sidste linje. Er digtet bedre uden? Udkastet om koppen blev ved en linje for længe, og det gør mange første udkast. En slutning, der er en handling eller et billede, bliver som regel hængende længere end en, der er en lære.\n\n**Titlen** er en gratis ekstra linje. Den kan bære en oplysning, så digtet slipper. »Venstrehåndet« forklarer hanken, før du har mødt koppen. »Sorg« ville have givet dig svaret.\n\nLad digtet ligge en dag, og læs det så en gang til. Når kapitlet har formen Digt, viser panelet »Dette digt«, hvor mange linjer, strofer og ord du har. Så ser du hurtigt, hvad det gjorde at stryge noget."
  },
  {
   "heading": "Tjek dit digt, og sammenlign med det her",
   "body": "Lav øvelsen først. Spørg så:\n\n- Kan jeg se tingen, uden at nogen siger, hvad jeg skal føle?\n- Er der en detalje, som kun en, der var der, kan kende?\n- Slutter hver linje med et ord, der fortjener det?\n- Hvilken linje er kun med, fordi den lyder som poesi?\n- Stopper det i tide?\n\nOg en til, som er vigtigst: Lyder det som mig?\n\nHer er et svar på øvelsen, om en nøgle.\n\n> **Ekstranøglen**\n>\n> Den ligger under den tredje urtepotte.  \n> Min mor ved det. Naboen ved det.  \n> Katten har set os løfte urtepotten.\n>\n> Når min far har glemt sin  \n> ringer han på  \n> og venter\n>\n> på, at en af os kommer.\n\nFølelsen bliver ikke nævnt noget sted. Han ved, hvor nøglen er, og han ringer på. Smilede du lidt ad ham, har digtet gjort sit.\n\nDit må gerne være mere højlydt, længere eller sjovere end det her. Det må rime fra ende til anden. Gem det, skriv dato på, og skriv et nyt i morgen om noget andet i samme rum."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "»Til den fine tråd, du kaster, hæfter sig et sted, o min sjæl.« Det er sidste linje i digtet om edderkoppen, på dansk. Whitman siger ikke, om tråden nogensinde får fat. Læs linjen højt, og læg mærke til, hvor stemmen går hen til sidst. Prøv så at forlade dit eget digt midt i noget.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Én ting, ingen følelser ved navn",
  "text": "Vælg en ting i nærheden, som nogen har brugt. Skriv ti noter om den, og lad de tre sidste være noget, som kun du ved. Lav den bedste note om til en almindelig sætning, og del den op i linjer på tre forskellige måder. Skriv så et digt på 6 til 12 linjer. Sig ikke, hvad følelsen hedder. Når du er færdig, holder du for den sidste linje og ser, om digtet er bedre uden. Sammenlign så med digtet i trin 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Sådan skriver du et digt, trin for trin, for begyndere",
  "description": "Sådan skriver du et digt trin for trin: vælg en ting, del linjerne, streg det ud, der forklarer. Med rim, enkle former, et færdigt digt og en øvelse.",
  "hidden": false
 }
}$json$::jsonb);

-- de: So schreibst du dein erstes Gedicht
select pg_temp.publish_guide_translation('writing-your-first-poem', 'de', $json${
 "title": "So schreibst du dein erstes Gedicht",
 "summary": "Begleite ein kurzes Gedicht von den ersten Notizen bis zum letzten Strich und schreib dann dein eigenes.",
 "subtitle": "Begleite ein kurzes Gedicht von den ersten Notizen bis zum letzten Strich. Mit Zeilenumbrüchen, Reim, einfachen Formen und einer Übung.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Für ein Gedicht schaust du dir eine kleine Sache genau an, schreibst auf, was dir auffällt, und streichst die Wörter, die erklären. Was übrig bleibt, soll jemanden etwas sehen oder fühlen lassen. Es muss sich nicht reimen, und es muss weder lang sein noch alt klingen.\n\nZum Gedicht wird es, weil du entscheidest, wo jede Zeile endet. In einer Geschichte entscheidet das der Rand der Seite. In einem Gedicht entscheidest du, und diese kleine Wahl ändert, wie man die Wörter hört.\n\nEine amtliche Art, Gedichte zu schreiben, gibt es nicht. In diesem Ratgeber siehst du einem beim Entstehen zu, mit allen schlechten Zeilen, damit du dir nimmst, was hilft, und den Rest auf deine Art machst.",
 "steps": [
  {
   "heading": "Sieh einem Gedicht zu: eine Spinne und eine große Frage",
   "body": "Walt Whitman hat einmal ein Gedicht über eine Spinne geschrieben. Es ist zehn Zeilen lang, und so beginnen die beiden Hälften auf Deutsch.\n\n> Eine stille, geduldige Spinne,  \n> ich sah sie auf einem kleinen Vorsprung stehen, ganz allein,\n\nIm Original steht das Wort für eine Landspitze im Meer. Diese hier ist also winzig. Die Spinne steht am äußersten Rand und wirft Faden aus, wieder und wieder, in die leere Luft. Dann dreht sich das Gedicht.\n\n> Und du, meine Seele, wo du stehst,  \n> umgeben, losgelöst, in maßlosen Meeren aus Raum,\n\nSchau dir an, was er gemacht hat.\n\n- **Er hat zuerst hingesehen.** Das halbe Gedicht ist nur eine Spinne. Dass sie etwas bedeutet, sagt er erst, wenn du sie sehen kannst.\n- **Er hat etwas Kleines gewählt.** Ein Mensch, der sich im Universum allein fühlt, ist schwer vorstellbar. Eine Spinne am Rand ist leicht.\n- **Er hat ein Wort wiederholt.** Die Spinne schickt „Faden, Faden, Faden“ hinaus. Man hört, wie sie es dreimal versucht.\n- **Er hat nie gereimt.** Es klingt trotzdem wie ein Gedicht, denn die Zeilen heben und senken sich, als würde jemand laut denken.\n\nAm Ende erklärt er den Vergleich doch. Viele würden bei der Spinne aufhören und dir den Rest zutrauen. Hier siehst du beides und kannst wählen."
  },
  {
   "heading": "Worüber du schreiben kannst: etwas Kleines",
   "body": "„Liebe“ und „Einsamkeit“ sind zu groß, um sie anzuschauen. Nimm einen Gegenstand, und zwar einen, den jemand benutzt hat. Der bringt das Gefühl mit.\n\nIn dem Gedicht, das hier entsteht, geht es um eine Tasse. Sie gehört einer Schwester, die weggezogen ist. Bevor es Poesie wird, kommen die Notizen.\n\n- blau, mit einer Macke am Rand\n- innen ein brauner Strich, bis dahin ging immer der Tee\n- der Henkel zeigt nach links, weil sie Linkshänderin ist\n- alle anderen Henkel zeigen nach rechts\n- meine Mutter spült sie mit den anderen, und seit September hat sie niemand benutzt\n- heute Morgen habe ich sie nach rechts gedreht, und dann habe ich sie zurückgedreht\n\nDie ersten beiden würde jeder sehen. Den Rest kann nur jemand aus dieser Küche wissen, und genau das lohnt sich aufzuheben. Die Schwester ist übrigens erfunden und das „Ich“, das die Tasse dreht, auch. Wer in einem Gedicht spricht, das musst nicht du sein.\n\nHör bei deiner eigenen Liste nicht nach fünf auf. Die guten Notizen kommen gern dann, wenn man denkt, man sei fertig."
  },
  {
   "heading": "Brich einen normalen Satz auf drei Arten",
   "body": "Nimm die beste Notiz und schreib sie als normalen Satz. „Die Tasse meiner Schwester steht noch im Regal, der Henkel zeigt nach links.“ Dann probier, ihn in Zeilen zu zerlegen.\n\n> Die Tasse meiner Schwester steht noch im Regal,  \n> der Henkel zeigt nach links.\n\nDas ist ruhig. Jede Zeile ist ein fertiges Stück, also ruht man sich an ihrem Ende aus.\n\n> Die Tasse meiner Schwester  \n> steht noch  \n> im Regal\n\nJetzt steht „steht noch“ allein, und es heißt zweierlei. Die Tasse ist noch da, und man fragt sich, wie lange.\n\n> der Henkel zeigt nach  \n> links.\n\nHier wartet man auf das letzte Wort, und wenn es kommt, tut es auch zweierlei. Es ist nur eine Richtung, aber allein in seiner Zeile zeigt es auf jemanden, der nicht da ist.\n\nKein einziges Wort hat sich geändert. Das kann ein Zeilenumbruch: Das Auge hält am Ende der Zeile kurz an, und das Wort dort wird gehört. Kurze Zeilen bremsen beim Lesen und können angespannt wirken. Lange wie die von Whitman haben Platz zum Rollen.\n\nVielleicht gefällt dir die erste Fassung am besten. Sprich alle drei laut, bevor du dich entscheidest."
  },
  {
   "heading": "Schreib einen ersten Entwurf, der zu viel sagt",
   "body": "Schreib jetzt schnell das Ganze, und lass es schlecht sein. Zum Beispiel so.\n\n> Meine Schwester ist im September weggezogen  \n> und ich vermisse sie so sehr, dass es wehtut.  \n> Ihre blaue Tasse steht im Regal  \n> wie ein einsames Boot auf stiller See.  \n> Der Henkel zeigt nach links,  \n> weil sie Linkshänderin ist.  \n> Meine Mutter spült sie mit den anderen.  \n> Niemand benutzt sie und das Haus ist traurig.  \n> Heute Morgen habe ich sie nach rechts gedreht  \n> und dann habe ich sie zurückgedreht,  \n> weil ich will, dass sie nach Hause kommt.\n\nEs ist alles drin, und dafür ist ein erster Entwurf da. Ein Gedicht, das nicht geschrieben ist, kann man nicht kürzen.\n\nWillst du es auf {{productName}} schreiben, beginn eine neue Geschichte, wähle Lyrik und dann „Erstellen und das erste Gedicht schreiben“. Enter macht eine neue Zeile, zweimal Enter eine neue Strophe, also eine Gruppe von Zeilen mit Luft drum herum. Die Zeilen bleiben genau da, wo du sie brichst, auch auf dem Handy."
  },
  {
   "heading": "Streich die Zeilen, die erklären",
   "body": "Lies den Entwurf noch einmal und frag bei jeder Zeile: Zeigt sie mir etwas, oder sagt sie mir, was ich fühlen soll?\n\n- **„ich vermisse sie so sehr, dass es wehtut“** und **„das Haus ist traurig“.** Streichen. Das sagt schon die Tasse, und sie sagt es besser.\n- **„wie ein einsames Boot auf stiller See.“** Streichen. Es klingt nach Gedicht, und genau das ist das Problem. In dieser Küche hat niemand an Boote gedacht.\n- **„weil sie Linkshänderin ist.“** Das muss man wissen, aber die Zeile ist zäh. Es passt in den Titel.\n- **„weil ich will, dass sie nach Hause kommt.“** Streichen. Von dieser Zeile trennt man sich am schwersten, denn sie ist wahr. Aber schau auf die Zeile davor. Jemand dreht eine Tasse nach rechts und dann wieder zurück. Du weißt, warum.\n- **„blaue.“** Schön, aber hier tut das Wort nichts. Raus.\n\nEin Gedicht darf sein Gefühl offen sagen, und einige große tun es. Wenn du so eine Zeile behältst, dann nur eine, und zwar die, die du jemandem laut sagen würdest."
  },
  {
   "heading": "Lies es laut und bring den Klang in Ordnung",
   "body": "Das ist übrig geblieben, mit den besten Umbrüchen aus Schritt 3.\n\n> **Linkshänderin**\n>\n> Die Tasse meiner Schwester  \n> steht noch im Regal,  \n> der Henkel zeigt nach  \n> links.\n>\n> Meine Mutter spült sie  \n> mit den anderen.  \n> Niemand hat sie benutzt  \n> seit September.\n>\n> Heute Morgen  \n> habe ich sie nach rechts gedreht.\n>\n> Dann habe ich sie zurückgedreht.\n\nLies es laut und achte auf drei Dinge.\n\n- **Wo du stolperst.** In einer früheren Fassung stand „Sie ist seit September von niemandem mehr benutzt worden“, und die Zunge blieb hängen. Kürzer sprach es sich leichter.\n- **Klänge, die einander antworten.** „Schwester“ und „steht“ zischen beide, und „gedreht“ kommt am Ende in „zurückgedreht“ wieder. Planen musst du das nicht. Wenn du es hörst, behalt es.\n- **Wo die Stille ist.** Die Lücke vor der letzten Zeile ist die längste Pause im Gedicht. Darin passiert etwas, und das Gedicht sagt nicht, was.\n\nDer Entwurf hatte 74 Wörter, das hier hat 39. Wird deins beim Überarbeiten länger, ist das auch in Ordnung. Whitman hat an seinem Buch fast sein ganzes Leben weitergeschrieben."
  },
  {
   "heading": "Muss sich ein Gedicht reimen?",
   "body": "Nein. Whitmans Spinne tut es nicht und die Tasse auch nicht. Der Reim ist eins der Werkzeuge, mit denen Wörter klingen, als gehörten sie zusammen, und er ist ein starkes. William Blake hat ihn wie eine Trommel benutzt. Auf Deutsch kann das so klingen.\n\n> Tiger, Tiger, Flammenpracht  \n> in den Wäldern tief der Nacht,\n\nSchwierig wird es, wenn der Reim bestimmt, was du sagst. Schau, was er mit der Tasse macht.\n\n> Die Tasse steht noch im Regal,  \n> ich trinke draus so manches Mal.\n\nDas ist hübsch, und es stimmt nicht. Aus dieser Tasse trinkt niemand, und genau das war das ganze Gedicht. „Regal“ wollte „Mal“ und hat seinen Willen bekommen.\n\nWenn du Reime liebst, dann reim, aber gib dir mehr Wörter zur Auswahl. Lass eine Zeile auf ein Wort enden, auf das sich viel reimt, etwa „Nacht“, statt auf eins, auf das sich fast nichts reimt. Probier einen unreinen Reim wie „links“ und „Ding“. Und wenn dich der Reim etwas sagen lässt, was du nicht meinst, ändere die Zeile davor."
  },
  {
   "heading": "Probier eine Form oder erfinde eine",
   "body": "Manche erstarren, wenn alles erlaubt ist. Eine Form gibt dir eine kleine Kiste, gegen die du drücken kannst. Diese vier passen zu einem ersten Gedicht.\n\n- **Freie Verse:** kein fester Reim, keine feste Länge. Du entscheidest, wo die Zeilen enden. Die Tasse steht in freien Versen.\n- **Paarreim:** immer zwei Zeilen zusammen, die sich reimen. Gut für einen Witz oder eine Geschichte.\n- **Haiku:** drei kurze Zeilen über einen Augenblick. Oft zählt man 5, 7 und 5 Silben, und viele zählen überhaupt nicht.\n- **Ein Listengedicht:** Jede Zeile beginnt gleich. „Was mein Vater im Auto hat.“ Es schreibt sich fast von selbst, bis zur letzten Zeile, die dich überraschen sollte.\n\nDu kannst in einer dieser Formen anfangen und auf halbem Weg ihre Regeln brechen. Man merkt, wenn ein Muster aufhört, also lass es da aufhören, wo es am meisten zählt."
  },
  {
   "heading": "Finde die erste Zeile, die letzte Zeile und den Titel",
   "body": "**Die erste Zeile** darf schlicht sein. „Die Tasse meiner Schwester“ ist nicht geistreich, aber man hat sofort etwas in der Hand. Braucht dein Gedicht drei Zeilen zum Aufwärmen, dann fang probeweise mit der vierten an.\n\n**Die letzte Zeile** ist die Stelle, an der die meisten ersten Gedichte danebengehen, denn wir wollen sicher sein, dass es alle verstanden haben. Halt einen Finger über deine letzte Zeile. Ist das Gedicht ohne sie besser? Der Entwurf über die Tasse ging eine Zeile zu weit, und das tun viele erste Entwürfe. Ein Schluss, der eine Handlung oder ein Bild ist, bleibt meist länger hängen als eine Lehre.\n\n**Der Titel** ist eine Zeile, die du geschenkt bekommst. Er kann eine Tatsache tragen, damit das Gedicht es nicht muss. „Linkshänderin“ erklärt den Henkel, bevor man die Tasse kennt. „Trauer“ hätte die Lösung verraten.\n\nLass das Gedicht einen Tag liegen und lies es dann noch einmal. Im Layout Gedicht zeigt dir das Feld „Dieses Gedicht“, wie viele Zeilen, Strophen und Wörter du hast. So siehst du schnell, was eine Kürzung bewirkt hat."
  },
  {
   "heading": "Prüf dein Gedicht und vergleich es mit diesem",
   "body": "Mach zuerst die Übung. Dann frag dich:\n\n- Sehe ich den Gegenstand, ohne dass mir jemand sagt, was ich fühlen soll?\n- Gibt es ein Detail, das nur kennt, wer dabei war?\n- Endet jede Zeile auf einem Wort, das es verdient hat?\n- Welche Zeile steht nur da, weil sie nach Poesie klingt?\n- Hört es rechtzeitig auf?\n\nUnd noch eine, die wichtigste: Klingt es nach mir?\n\nDas hier ist eine mögliche Antwort auf die Übung, über einen Schlüssel.\n\n> **Ersatzschlüssel**\n>\n> Er liegt unter dem dritten Blumentopf.  \n> Meine Mutter weiß es. Die Nachbarn wissen es.  \n> Die Katze hat gesehen, wie wir den Topf anheben.\n>\n> Wenn mein Vater seinen vergessen hat,  \n> klingelt er  \n> und wartet,\n>\n> bis jemand von uns kommt.\n\nDas Gefühl wird nirgends genannt. Er weiß, wo der Schlüssel liegt, und er klingelt. Wenn du ein bisschen über ihn gelächelt hast, hat das Gedicht seine Arbeit getan.\n\nDeins darf lauter, länger oder lustiger sein. Es darf sich von oben bis unten reimen. Heb es auf, schreib das Datum dazu, und schreib morgen ein neues über etwas anderes im selben Zimmer."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "„Bis der zarte Faden, den du wirfst, irgendwo hängen bleibt, o meine Seele.“ Das ist die letzte Zeile des Spinnengedichts auf Deutsch. Ob der Faden je hängen bleibt, sagt Whitman nicht. Lies die Zeile laut und achte darauf, wohin deine Stimme am Ende geht. Dann versuch, dein eigenes Gedicht mitten in etwas zu verlassen.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Ein Gegenstand, kein Gefühl beim Namen",
  "text": "Such dir einen Gegenstand in deiner Nähe, den jemand benutzt hat. Schreib zehn Notizen dazu, und die letzten drei sollen Dinge sein, die nur du weißt. Mach aus der besten Notiz einen normalen Satz und brich ihn auf drei verschiedene Arten in Zeilen. Schreib dann ein Gedicht mit 6 bis 12 Zeilen. Nenn das Gefühl nicht. Wenn du fertig bist, deck die letzte Zeile ab und schau, ob das Gedicht ohne sie besser ist. Dann vergleich es mit dem aus Schritt 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Gedicht schreiben für Anfänger: ein Gedicht, Schritt für Schritt",
  "description": "Ein Gedicht schreiben, Schritt für Schritt: Gegenstand wählen, Zeilen brechen, Erklärungen streichen. Mit Reim, einfachen Formen, Beispiel und Übung.",
  "hidden": false
 }
}$json$::jsonb);

-- fr: Comment écrire ton premier poème
select pg_temp.publish_guide_translation('writing-your-first-poem', 'fr', $json${
 "title": "Comment écrire ton premier poème",
 "summary": "Suis un court poème des premières notes à la dernière coupe, puis écris le tien.",
 "subtitle": "Suis un court poème des premières notes à la dernière coupe. Avec les fins de vers, la rime, des formes simples et un exercice.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Pour écrire un poème, regarde de près une seule petite chose, note ce que tu remarques et enlève les mots qui expliquent. Ce qui reste doit faire voir ou sentir quelque chose. Un poème n’a pas besoin de rimer, ni d’être long, ni d’avoir l’air ancien.\n\nCe qui en fait un poème, c’est que tu choisis où s’arrête chaque vers. Dans une histoire, c’est le bord de la page qui décide. Dans un poème, c’est toi, et ce petit choix change la façon dont on entend les mots.\n\nIl n’y a pas de méthode officielle. Dans ce guide, tu vas en voir un se faire, mauvais vers compris, pour prendre ce qui t’aide et faire le reste à ta manière.",
 "steps": [
  {
   "heading": "Regarde un poème au travail : une araignée et une grande question",
   "body": "Walt Whitman a écrit un jour un poème sur une araignée. Il fait dix vers, et voici, en français, le début de chaque moitié.\n\n> Une araignée patiente et silencieuse,  \n> je l’ai vue, sur un petit promontoire, se tenir seule,\n\nUn promontoire est une pointe de terre qui avance dans la mer. Celui-ci est donc minuscule. L’araignée se tient au bord et lance du fil, encore et encore, dans le vide. Puis le poème tourne.\n\n> Et toi, ô mon âme, là où tu te tiens,  \n> entourée, détachée, dans des océans d’espace sans mesure,\n\nRegarde ce qu’il a fait.\n\n- **Il a d’abord regardé.** La moitié du poème n’est qu’une araignée. Il ne te dit pas qu’elle veut dire quelque chose avant que tu la voies.\n- **Il a choisi une petite chose.** Quelqu’un qui se sent seul dans l’univers, c’est difficile à imaginer. Une araignée au bord du vide, c’est facile.\n- **Il a répété un mot.** L’araignée lance « du fil, du fil, du fil ». On l’entend essayer trois fois.\n- **Il n’a jamais rimé.** Ça sonne quand même comme un poème, parce que les vers montent et descendent comme quelqu’un qui pense à voix haute.\n\nIl finit par expliquer la comparaison. Beaucoup de poètes s’arrêteraient à l’araignée et te laisseraient le reste. Tu verras ici les deux façons, pour pouvoir choisir."
  },
  {
   "heading": "Sur quoi écrire un poème : quelque chose de petit",
   "body": "« L’amour » et « la solitude » sont trop grands pour qu’on les regarde. Prends un objet, et prends-en un dont quelqu’un s’est servi. Il apportera l’émotion avec lui.\n\nLe poème qu’on va faire ici parle d’une tasse. Elle appartient à une sœur partie vivre ailleurs. Avant toute poésie, voici les notes.\n\n- bleue, avec un éclat au bord\n- un trait brun à l’intérieur, là où s’arrêtait le thé\n- l’anse est tournée à gauche, parce qu’elle est gauchère\n- les autres anses sont toutes tournées à droite\n- ma mère la lave avec les autres, et personne ne s’en est servi depuis septembre\n- je l’ai tournée ce matin, et puis je l’ai remise comme avant\n\nLes deux premières, n’importe qui les verrait. Les autres, seul quelqu’un de cette cuisine peut les connaître, et ce sont celles-là qu’il faut garder. La sœur est inventée, d’ailleurs, et le « je » qui tourne la tasse aussi. Dans un poème, celui ou celle qui parle n’est pas forcément toi.\n\nQuand tu feras ta liste, ne t’arrête pas à cinq. Les bonnes notes arrivent souvent quand on croit avoir fini."
  },
  {
   "heading": "Coupe une phrase simple de trois façons",
   "body": "Prends la meilleure note et écris-la comme une phrase ordinaire. « La tasse de ma sœur est restée sur l’étagère, l’anse tournée à gauche. » Essaie ensuite de la couper en vers.\n\n> La tasse de ma sœur est restée sur l’étagère,  \n> l’anse tournée à gauche.\n\nC’est calme. Chaque vers est un morceau fini, et on se repose au bout.\n\n> La tasse de ma sœur  \n> est restée  \n> sur l’étagère\n\nMaintenant, « est restée » est seul, et il dit deux choses. La tasse est toujours là, et quelqu’un d’autre n’y est plus.\n\n> l’anse tournée  \n> à gauche.\n\nIci, on attend les derniers mots, et quand ils arrivent, ils font deux choses eux aussi. C’est une simple direction, mais seule sur son vers, elle montre quelqu’un qui n’est pas là.\n\nPas un mot n’a changé. Voilà ce que peut faire une fin de vers : l’œil s’arrête un instant, et le mot placé là se fait entendre. Les vers courts ralentissent la lecture et peuvent paraître tendus. Les longs, comme ceux de Whitman, ont la place de rouler.\n\nTu préfères peut-être la première version. Dis les trois à voix haute avant de décider."
  },
  {
   "heading": "Écris un premier jet qui en dit trop",
   "body": "Maintenant, écris tout, vite, et tant pis si c’est mauvais. Comme ça.\n\n> Ma sœur est partie en septembre  \n> et elle me manque tellement que ça fait mal.  \n> Sa tasse bleue est sur l’étagère  \n> comme un bateau seul sur une mer silencieuse.  \n> L’anse est tournée à gauche  \n> parce qu’elle est gauchère.  \n> Ma mère la lave avec les autres.  \n> Personne ne s’en sert et la maison est triste.  \n> Ce matin je l’ai tournée à droite  \n> et puis je l’ai remise comme avant  \n> parce que je veux qu’elle revienne.\n\nTout y est, et c’est à ça que sert un premier jet. On ne peut pas couper dans un poème qui n’est pas écrit.\n\nSi tu veux l’écrire sur {{productName}}, commence une nouvelle histoire, choisis Poésie, puis « Créer et écrire le premier poème ». Entrée fait un nouveau vers, et Entrée deux fois une nouvelle strophe, c’est-à-dire un groupe de vers avec de l’espace autour. Les vers restent coupés exactement où tu veux, sur un téléphone aussi."
  },
  {
   "heading": "Enlève les vers qui expliquent",
   "body": "Relis le premier jet et demande à chaque vers : est-ce que tu me montres quelque chose, ou est-ce que tu me dis quoi ressentir ?\n\n- **« elle me manque tellement que ça fait mal »** et **« la maison est triste ».** On coupe. La tasse le dit déjà, et elle le dit mieux.\n- **« comme un bateau seul sur une mer silencieuse. »** On coupe. Ça sonne comme un poème, et c’est bien le problème. Dans cette cuisine, personne ne pensait à des bateaux.\n- **« parce qu’elle est gauchère. »** Il faut qu’on le sache, mais le vers est lourd. Ça peut aller dans le titre.\n- **« parce que je veux qu’elle revienne. »** On coupe. C’est le plus dur à perdre, parce que c’est vrai. Mais regarde le vers d’avant. Quelqu’un tourne une tasse, puis la remet comme avant. Tu sais pourquoi.\n- **« bleue. »** C’est joli, mais le mot ne sert à rien ici. Dehors.\n\nUn poème peut dire son émotion tout droit, et de très grands le font. Si tu gardes un vers comme ça, gardes-en un seul, celui que tu pourrais dire à quelqu’un à voix haute."
  },
  {
   "heading": "Lis à voix haute et règle le son",
   "body": "Voici ce qui est resté, avec les meilleures coupes de l’étape 3.\n\n> **Gauchère**\n>\n> La tasse de ma sœur  \n> est restée sur l’étagère,  \n> l’anse tournée  \n> à gauche.\n>\n> Ma mère la lave  \n> avec les autres.  \n> Personne ne s’en est servi  \n> depuis septembre.\n>\n> Ce matin  \n> je l’ai tournée à droite.\n>\n> Puis je l’ai remise comme avant.\n\nLis-le à voix haute et écoute trois choses.\n\n- **Où tu trébuches.** Une version d’avant disait « Elle n’a plus été utilisée par personne depuis septembre », et la langue s’emmêlait. Plus court, c’était plus facile à dire.\n- **Les sons qui se répondent.** « Tasse », « sœur » et « restée » font siffler le même s, et « tournée » revient une seconde fois vers la fin. Ça ne se prévoit pas. Quand tu l’entends, garde-le.\n- **Où est le silence.** L’espace avant le dernier vers est la plus longue attente du poème. Il s’y passe quelque chose, et le poème ne dit pas quoi.\n\nLe premier jet avait 81 mots, celui-ci en a 45. Si le tien s’allonge quand tu le retravailles, c’est très bien aussi. Whitman a agrandi son livre presque toute sa vie."
  },
  {
   "heading": "Un poème doit-il rimer ?",
   "body": "Non. L’araignée de Whitman ne rime pas, la tasse non plus. La rime est un des outils qui donnent l’impression que des mots vont ensemble, et c’est un outil puissant. William Blake s’en servait comme d’un tambour. En français, ça peut donner ceci.\n\n> Tigre, tigre, feu qui luit  \n> dans les forêts de la nuit,\n\nLes ennuis commencent quand la rime décide de ce que tu dis. Regarde ce qu’elle fait à la tasse.\n\n> La tasse est là, sur l’étagère,  \n> j’y bois du thé l’année entière.\n\nC’est bien tourné, et c’est faux. Personne ne boit dans cette tasse, et c’était tout le poème. « Étagère » voulait « entière », et elle l’a eue.\n\nSi tu aimes la rime, rime, mais donne-toi plus de mots au choix. Finis un vers sur un mot qui rime avec beaucoup d’autres, comme « nuit », plutôt que sur un mot qui ne rime avec presque rien. Essaie une rime approchée, comme « sœur » et « seul ». Et si la rime te fait dire une chose que tu ne penses pas, change le vers d’avant."
  },
  {
   "heading": "Essaie une forme, ou invente la tienne",
   "body": "Quand tout est permis, certains se figent. Une forme te donne une petite boîte contre laquelle pousser. En voici quatre qui vont bien à un premier poème.\n\n- **Les vers libres :** ni rime ni longueur imposées. Tu décides où finit chaque vers. La tasse est en vers libres.\n- **Les distiques :** deux vers à la fois, souvent rimés. Parfait pour une blague ou une histoire.\n- **Le haïku :** trois vers courts sur un seul instant. On compte souvent 5, 7 et 5 syllabes, et beaucoup de poètes ne comptent pas du tout.\n- **Le poème en liste :** chaque vers commence pareil. « Ce que mon père garde dans la voiture. » Il s’écrit presque tout seul, jusqu’au dernier vers, qui devrait te surprendre.\n\nTu peux commencer dans une de ces formes et casser ses règles à mi-chemin. On remarque quand un motif s’arrête, alors arrête-le à l’endroit qui compte le plus."
  },
  {
   "heading": "Trouve le premier vers, le dernier et le titre",
   "body": "**Le premier vers** peut être tout simple. « La tasse de ma sœur » n’a rien de brillant, mais on a tout de suite quelque chose dans la main. Si ton poème met trois vers à s’échauffer, essaie de commencer au quatrième.\n\n**Le dernier vers** est l’endroit où la plupart des premiers poèmes se perdent, parce qu’on veut être sûr d’être compris. Cache ton dernier vers avec un doigt. Le poème est-il meilleur sans lui ? Le premier jet de la tasse durait un vers de trop, et c’est très courant. Une fin qui est un geste ou une image reste souvent plus longtemps qu’une leçon.\n\n**Le titre** est un vers offert. Il peut porter une information pour que le poème n’ait pas à le faire. « Gauchère » explique l’anse avant même qu’on voie la tasse. « Tristesse » aurait donné la réponse.\n\nLaisse passer une journée, puis relis. Dans la mise en page Poème, le panneau « Ce poème » indique le nombre de vers, de strophes et de mots, et tu vois vite ce qu’une coupe a changé."
  },
  {
   "heading": "Vérifie ton poème, puis compare-le avec celui-ci",
   "body": "Fais d’abord l’exercice. Demande-toi ensuite :\n\n- Est-ce que je vois l’objet sans qu’on me dise quoi ressentir ?\n- Y a-t-il un détail que seul quelqu’un qui était là peut connaître ?\n- Chaque vers finit-il sur un mot qui le mérite ?\n- Quel vers est là seulement parce qu’il fait poétique ?\n- Est-ce que ça s’arrête à temps ?\n\nEt une dernière, la plus importante : est-ce que ça me ressemble ?\n\nVoici une réponse possible à l’exercice, à propos d’une clé.\n\n> **Le double**\n>\n> Il est sous le troisième pot.  \n> Ma mère le sait. La voisine le sait.  \n> Le chat nous a vus soulever le pot.\n>\n> Quand mon père oublie sa clé,  \n> il sonne  \n> et il attend\n>\n> que l’un de nous arrive.\n\nL’émotion n’est nommée nulle part. Il sait où est la clé, et il sonne. Si tu as un peu souri, le poème a fait son travail.\n\nLe tien peut être plus bruyant, plus long ou plus drôle. Il peut rimer du début à la fin. Garde-le, mets la date et écris-en un autre demain, sur autre chose dans la même pièce."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "« Jusqu’à ce que le fil léger que tu lances s’accroche quelque part, ô mon âme. » C’est, en français, le dernier vers du poème de l’araignée. Whitman ne dit pas si le fil finit par s’accrocher. Lis le vers à voix haute et remarque où va ta voix à la fin. Essaie ensuite de quitter ton poème au milieu de quelque chose.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Un objet, aucune émotion nommée",
  "text": "Choisis près de toi un objet dont quelqu’un s’est servi. Écris dix notes, et garde les trois dernières pour des choses que tu es seul ou seule à savoir. Fais de la meilleure note une phrase simple et coupe-la en vers de trois façons. Écris ensuite un poème de 6 à 12 vers. Ne nomme pas l’émotion. À la fin, cache le dernier vers et regarde si le poème est meilleur sans lui. Puis compare avec celui de l’étape 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Écrire un poème quand on débute : un poème, étape par étape",
  "description": "Écrire un poème étape par étape : choisir un objet, couper les vers, enlever ce qui explique. Avec la rime, des formes simples, un exemple et un exercice.",
  "hidden": false
 }
}$json$::jsonb);

-- es: Cómo escribir tu primer poema
select pg_temp.publish_guide_translation('writing-your-first-poem', 'es', $json${
 "title": "Cómo escribir tu primer poema",
 "summary": "Sigue un poema corto desde las primeras notas hasta el último recorte y luego escribe el tuyo.",
 "subtitle": "Sigue un poema corto desde las primeras notas hasta el último recorte. Con cortes de verso, rima, formas sencillas y un ejercicio.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Para escribir un poema, mira de cerca una sola cosa pequeña, apunta lo que notas y quita las palabras que explican. Lo que queda tiene que hacer que alguien vea o sienta algo. No hace falta que rime, ni que sea largo, ni que suene antiguo.\n\nLo que lo convierte en poema es que tú eliges dónde termina cada verso. En un cuento lo decide el borde de la página. En un poema lo decides tú, y esa pequeña elección cambia cómo se oyen las palabras.\n\nNo existe una manera oficial de hacer un poema. En esta guía verás cómo se escribe uno, con los versos malos incluidos, para que te quedes con lo que te sirva y hagas el resto a tu manera.",
 "steps": [
  {
   "heading": "Mira cómo funciona un poema: una araña y una gran pregunta",
   "body": "Walt Whitman escribió una vez un poema sobre una araña. Tiene diez versos, y así empieza cada mitad en español.\n\n> Una araña paciente y silenciosa,  \n> la vi en un pequeño promontorio, sola,\n\nUn promontorio es una punta de tierra que entra en el mar, así que este es diminuto. La araña está en el borde y lanza hilo, una y otra vez, al aire vacío. Entonces el poema gira.\n\n> Y tú, alma mía, ahí donde estás,  \n> rodeada, suelta, en océanos de espacio sin medida,\n\nFíjate en lo que hizo.\n\n- **Primero miró.** Medio poema es solo una araña. No te dice que significa algo hasta que puedes verla.\n- **Eligió algo pequeño.** Es difícil imaginar a alguien que se siente solo en el universo. Una araña en un borde es fácil.\n- **Repitió una palabra.** La araña lanza “hilo, hilo, hilo”. Se la oye intentarlo tres veces.\n- **No rimó nunca.** Aun así suena a poema, porque los versos suben y bajan como cuando alguien piensa en voz alta.\n\nAl final sí explica la comparación. Muchos poetas se quedarían en la araña y te confiarían el resto. Aquí verás las dos formas, para que puedas elegir."
  },
  {
   "heading": "Sobre qué escribir un poema: algo pequeño",
   "body": "“El amor” y “la soledad” son demasiado grandes para mirarlos. Toma un objeto, y que sea uno que alguien haya usado. Traerá consigo el sentimiento.\n\nEl poema que haremos en esta guía habla de una taza. Es de una hermana que se fue a vivir a otro lugar. Antes de la poesía, van las notas.\n\n- azul, con el borde desportillado\n- una línea marrón por dentro, hasta donde llegaba el té\n- el asa mira a la izquierda, porque ella es zurda\n- las demás asas miran a la derecha\n- mi madre la lava con las otras, y nadie la ha usado desde septiembre\n- esta mañana la giré, y luego la dejé como estaba\n\nLas dos primeras las vería cualquiera. Las demás solo las sabe alguien de esa cocina, y son las que vale la pena guardar. La hermana es inventada, por cierto, igual que el “yo” que gira la taza. Quien habla en un poema no tiene por qué ser tú.\n\nCuando hagas tu lista, no pares en cinco. Las buenas notas suelen llegar cuando crees que ya terminaste."
  },
  {
   "heading": "Corta una frase normal de tres maneras",
   "body": "Toma la mejor nota y escríbela como una frase cualquiera. “La taza de mi hermana sigue en la repisa con el asa hacia la izquierda.” Ahora prueba a cortarla en versos.\n\n> La taza de mi hermana sigue en la repisa  \n> con el asa hacia la izquierda.\n\nEs tranquilo. Cada verso es una pieza completa, y al final se descansa.\n\n> La taza de mi hermana  \n> sigue  \n> en la repisa\n\nAhora “sigue” está solo y dice dos cosas. La taza no se ha ido, y alguien sí.\n\n> con el asa hacia  \n> la izquierda.\n\nAquí hay que esperar las últimas palabras, y cuando llegan también hacen dos cosas. Es solo una dirección, pero sola en su verso señala a alguien que no está.\n\nNo cambió ni una palabra. Eso es lo que puede hacer un corte de verso: el ojo se detiene un instante al final, y la palabra que está ahí se oye. Los versos cortos frenan la lectura y pueden sonar tensos. Los largos, como los de Whitman, tienen sitio para rodar.\n\nQuizá te guste más la primera versión. Di las tres en voz alta antes de decidir."
  },
  {
   "heading": "Escribe un borrador que diga demasiado",
   "body": "Ahora escríbelo todo deprisa y deja que salga mal. Así.\n\n> Mi hermana se fue en septiembre  \n> y la echo tanto de menos que me duele.  \n> Su taza azul está en la repisa  \n> como un barco solo en un mar callado.  \n> El asa mira a la izquierda  \n> porque ella es zurda.  \n> Mi madre la lava con las otras.  \n> Nadie la usa y la casa está triste.  \n> Esta mañana la giré  \n> y luego la dejé como estaba  \n> porque quiero que vuelva a casa.\n\nEstá todo, y para eso sirve un primer borrador. No se puede recortar un poema que no se ha escrito.\n\nSi quieres escribirlo en {{productName}}, empieza una historia nueva, elige Poesía y después “Crear y escribir el poema uno”. Con Enter empiezas un verso nuevo, y con Enter dos veces una estrofa nueva, que es un grupo de versos con espacio alrededor. Los versos se quedan justo donde los cortas, también en el celular o el móvil."
  },
  {
   "heading": "Quita los versos que explican",
   "body": "Vuelve a leer el borrador y pregúntale a cada verso: ¿me enseña algo o me dice qué tengo que sentir?\n\n- **“la echo tanto de menos que me duele”** y **“la casa está triste”.** Fuera. La taza ya lo dice, y lo dice mejor.\n- **“como un barco solo en un mar callado.”** Fuera. Suena a poema, y ese es el problema. En esa cocina nadie pensaba en barcos.\n- **“porque ella es zurda.”** Hace falta saberlo, pero el verso es lento. Puede ir en el título.\n- **“porque quiero que vuelva a casa.”** Fuera. Es el que más cuesta perder, porque es verdad. Pero mira el verso anterior. Alguien gira una taza y luego la deja como estaba. Ya sabes por qué.\n- **“azul.”** Bonito, pero aquí no hace nada. Fuera.\n\nUn poema puede decir lo que siente sin rodeos, y algunos muy grandes lo hacen. Si guardas un verso así, que sea uno solo, el que le dirías a alguien en voz alta."
  },
  {
   "heading": "Léelo en voz alta y arregla el sonido",
   "body": "Esto es lo que quedó, con los mejores cortes del paso 3.\n\n> **Zurda**\n>\n> La taza de mi hermana  \n> sigue en la repisa,  \n> con el asa hacia  \n> la izquierda.\n>\n> Mi madre la lava  \n> con las otras.  \n> Nadie la ha usado  \n> desde septiembre.\n>\n> Esta mañana  \n> la giré.\n>\n> Luego la dejé como estaba.\n\nLéelo en voz alta y escucha tres cosas.\n\n- **Dónde tropiezas.** Una versión anterior decía “No ha sido utilizada por nadie desde septiembre”, y la lengua se trababa. Más corto era más fácil de decir.\n- **Sonidos que se contestan.** “Taza” y “asa” se parecen, y “mañana”, casi al final, contesta a “hermana”, del primer verso. No hace falta planearlo. Cuando lo oigas, guárdalo.\n- **Dónde está el silencio.** El espacio antes del último verso es la espera más larga del poema. Ahí pasa algo, y el poema no dice qué.\n\nEl borrador tenía 71 palabras y este tiene 37. Si el tuyo crece al corregirlo, también está bien. Whitman siguió añadiendo poemas a su libro casi toda la vida."
  },
  {
   "heading": "¿Un poema tiene que rimar?",
   "body": "No. La araña de Whitman no rima, y la taza tampoco. La rima es una de las herramientas que hacen que las palabras suenen como si fueran juntas, y es muy potente. William Blake la usaba como un tambor. En español puede sonar así.\n\n> Tigre, tigre, llama oscura  \n> de la noche en la espesura,\n\nEl problema empieza cuando la rima decide lo que dices. Mira lo que le hace a la taza.\n\n> La taza sigue en la repisa  \n> y bebo de ella a toda prisa.\n\nQueda redondo, y no es verdad. Nadie bebe de esa taza, y ese era todo el poema. “Repisa” quería “prisa”, y se salió con la suya.\n\nSi te encanta la rima, úsala, pero date más palabras para elegir. Termina el verso en una palabra que rime con muchas, como “día”, y no en una que no rime con casi nada. Prueba la rima asonante, donde solo coinciden las vocales, como “taza” y “cama”. Y si la rima te hace decir algo que no quieres decir, cambia el verso anterior."
  },
  {
   "heading": "Prueba una forma o inventa la tuya",
   "body": "Hay quien se queda en blanco cuando puede hacer cualquier cosa. Una forma te da una caja pequeña contra la que empujar. Estas cuatro van bien para un primer poema.\n\n- **Verso libre:** sin rima ni medida fijas. Tú decides dónde termina cada verso. La taza está en verso libre.\n- **Pareados:** versos de dos en dos, con rima. Buenos para un chiste o una historia.\n- **Haiku:** tres versos cortos sobre un solo momento. Suelen contarse 5, 7 y 5 sílabas, y muchos poetas no las cuentan.\n- **Un poema lista:** todos los versos empiezan igual. “Las cosas que mi padre lleva en el coche.” Casi se escribe solo, hasta el último verso, que debería sorprenderte.\n\nPuedes empezar con una de estas formas y romper sus reglas a mitad de camino. Se nota cuando un patrón se detiene, así que haz que se detenga donde más importa."
  },
  {
   "heading": "Encuentra el primer verso, el último y el título",
   "body": "**El primer verso** puede ser sencillo. “La taza de mi hermana” no es ingenioso, pero te pone algo en la mano enseguida. Si tu poema necesita tres versos para calentar, prueba a empezar por el cuarto.\n\n**El último verso** es donde se tuercen casi todos los primeros poemas, porque queremos estar seguros de que se ha entendido. Tapa tu último verso con un dedo. ¿Es mejor el poema sin él? El borrador de la taza duraba un verso de más, y les pasa a muchos. Un final que es un gesto o una imagen suele quedarse más tiempo que uno que es una lección.\n\n**El título** es un verso de regalo. Puede llevar un dato para que el poema no tenga que hacerlo. “Zurda” explica el asa antes de que conozcas la taza. “Tristeza” te habría dado la respuesta.\n\nDeja descansar el poema un día y léelo otra vez. Con el formato Poema, el panel “Este poema” muestra cuántos versos, estrofas y palabras tienes, y así ves enseguida qué cambió al recortar."
  },
  {
   "heading": "Revisa tu poema y luego compáralo con este",
   "body": "Haz primero el ejercicio. Después pregúntate:\n\n- ¿Veo el objeto sin que me digan qué sentir?\n- ¿Hay un detalle que solo conoce quien estuvo ahí?\n- ¿Termina cada verso en una palabra que se lo merece?\n- ¿Qué verso está ahí solo porque suena a poesía?\n- ¿Para a tiempo?\n\nY una más, la que más importa: ¿suena a mí?\n\nEsta es una respuesta posible al ejercicio, sobre una llave.\n\n> **Llave de repuesto**\n>\n> Vive debajo de la tercera maceta.  \n> Mi madre lo sabe. La vecina lo sabe.  \n> El gato nos ha visto levantar la maceta.\n>\n> Cuando mi padre olvida la suya  \n> toca el timbre  \n> y espera\n>\n> a que vaya alguno de nosotros.\n\nEl sentimiento no se nombra en ninguna parte. Sabe dónde está la llave, y toca el timbre. Si te sacó una pequeña sonrisa, el poema hizo su trabajo.\n\nEl tuyo puede ser más ruidoso, más largo o más divertido. Puede rimar de principio a fin. Guárdalo, ponle la fecha y mañana escribe otro sobre otra cosa de la misma habitación."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "“Hasta que el hilo leve que lanzas se prenda en algún sitio, alma mía.” Es el último verso del poema de la araña, en español. Whitman no dice si el hilo llega a prenderse. Lee el verso en voz alta y fíjate en adónde va tu voz al final. Luego prueba a dejar tu propio poema en mitad de algo.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Un objeto, ningún sentimiento con nombre",
  "text": "Elige un objeto que tengas cerca y que alguien haya usado. Escribe diez notas sobre él, y que las tres últimas sean cosas que solo sabes tú. Convierte la mejor nota en una frase normal y córtala en versos de tres maneras distintas. Después escribe un poema de 6 a 12 versos. No nombres el sentimiento. Al terminar, tapa el último verso y mira si el poema mejora sin él. Luego compáralo con el del paso 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Cómo escribir un poema paso a paso para principiantes",
  "description": "Cómo escribir un poema paso a paso: elige un objeto, corta los versos y quita lo que explica. Con rima, formas sencillas, un poema acabado y un ejercicio.",
  "hidden": false
 }
}$json$::jsonb);

-- it: Come scrivere la tua prima poesia
select pg_temp.publish_guide_translation('writing-your-first-poem', 'it', $json${
 "title": "Come scrivere la tua prima poesia",
 "summary": "Segui una breve poesia dai primi appunti all’ultimo taglio, poi scrivi la tua.",
 "subtitle": "Segui una breve poesia dai primi appunti all’ultimo taglio. Con gli a capo, la rima, forme semplici e un esercizio.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Per scrivere una poesia guarda da vicino una sola cosa piccola, annota quello che noti e togli le parole che spiegano. Quello che resta deve far vedere o sentire qualcosa a chi legge. Non serve che sia in rima, né che sia lunga, né che suoni antica.\n\nA farne una poesia è che decidi tu dove finisce ogni verso. In un racconto decide il bordo della pagina. In una poesia decidi tu, e quella piccola scelta cambia il modo in cui si sentono le parole.\n\nUn modo ufficiale di fare poesia non esiste. In questa guida ne vedi nascere una, versi brutti compresi, così prendi quello che ti serve e fai il resto a modo tuo.",
 "steps": [
  {
   "heading": "Guarda una poesia al lavoro: un ragno e una grande domanda",
   "body": "Walt Whitman scrisse una volta una poesia su un ragno. Ha dieci versi, e in italiano le due metà cominciano così.\n\n> Un ragno silenzioso e paziente,  \n> lo vidi su un piccolo promontorio, da solo,\n\nUn promontorio è una punta di terra che sporge sul mare, quindi questo è minuscolo. Il ragno sta sul bordo e lancia filo, ancora e ancora, nell’aria vuota. Poi la poesia svolta.\n\n> E tu, anima mia, là dove stai,  \n> circondata, staccata, in oceani di spazio senza misura,\n\nGuarda che cosa ha fatto.\n\n- **Prima ha guardato.** Metà della poesia è solo un ragno. Non ti dice che significa qualcosa finché non riesci a vederlo.\n- **Ha scelto una cosa piccola.** Una persona che si sente sola nell’universo è difficile da immaginare. Un ragno su un bordo è facile.\n- **Ha ripetuto una parola.** Il ragno lancia “filo, filo, filo”. Lo si sente provare tre volte.\n- **Non ha mai usato la rima.** Suona comunque come una poesia, perché i versi salgono e scendono come quando qualcuno pensa ad alta voce.\n\nAlla fine il paragone lo spiega. Molti poeti si fermerebbero al ragno e ti affiderebbero il resto. Qui vedrai tutti e due i modi, così puoi scegliere."
  },
  {
   "heading": "Su che cosa scrivere una poesia: qualcosa di piccolo",
   "body": "“Amore” e “solitudine” sono troppo grandi da guardare. Prendi un oggetto, e prendine uno che qualcuno ha usato. Il sentimento arriverà insieme a lui.\n\nLa poesia che faremo in questa guida parla di una tazza. È di una sorella che è andata a vivere altrove. Prima della poesia, ecco gli appunti.\n\n- blu, con il bordo scheggiato\n- una riga marrone all’interno, dove arrivava il tè\n- il manico è girato a sinistra, perché lei è mancina\n- tutti gli altri manici sono girati a destra\n- mia madre la lava con le altre, e da settembre non l’ha usata nessuno\n- stamattina l’ho girata, e poi l’ho rimessa com’era\n\nI primi due li vedrebbe chiunque. Gli altri li sa solo chi vive in quella cucina, e sono quelli da tenere. La sorella è inventata, tra l’altro, e lo è anche l’“io” che gira la tazza. Chi parla in una poesia non devi essere per forza tu.\n\nQuando fai la tua lista, non fermarti a cinque. Gli appunti buoni arrivano spesso quando credi di aver finito."
  },
  {
   "heading": "Spezza una frase normale in tre modi",
   "body": "Prendi l’appunto migliore e scrivilo come una frase qualunque. “La tazza di mia sorella è rimasta sulla mensola, il manico girato a sinistra.” Poi prova a dividerla in versi.\n\n> La tazza di mia sorella è rimasta sulla mensola,  \n> il manico girato a sinistra.\n\nÈ tranquillo. Ogni verso è un pezzo finito, e alla fine ci si riposa.\n\n> La tazza di mia sorella  \n> è rimasta  \n> sulla mensola\n\nAdesso “è rimasta” sta da solo e dice due cose. La tazza c’è ancora, e qualcun altro no.\n\n> il manico girato  \n> a sinistra.\n\nQui si aspettano le ultime parole, e quando arrivano fanno due cose anche loro. È solo una direzione, ma da sola nel suo verso indica qualcuno che non c’è.\n\nNon è cambiata nemmeno una parola. Ecco che cosa può fare un a capo: l’occhio si ferma un attimo alla fine del verso, e la parola che sta lì si sente. I versi corti rallentano la lettura e possono sembrare tesi. Quelli lunghi, come quelli di Whitman, hanno spazio per scorrere.\n\nMagari preferisci la prima versione. Dille tutte e tre ad alta voce prima di decidere."
  },
  {
   "heading": "Scrivi una prima stesura che dice troppo",
   "body": "Adesso scrivi tutto in fretta, e lascia che venga male. Così.\n\n> Mia sorella è andata via a settembre  \n> e mi manca così tanto che fa male.  \n> La sua tazza blu è sulla mensola  \n> come una barca sola su un mare muto.  \n> Il manico è girato a sinistra  \n> perché lei è mancina.  \n> Mia madre la lava con le altre.  \n> Nessuno la usa e la casa è triste.  \n> Stamattina l’ho girata  \n> e poi l’ho rimessa com’era  \n> perché voglio che torni a casa.\n\nC’è tutto, e la prima stesura serve a questo. Non puoi tagliare una poesia che non hai scritto.\n\nSe vuoi scriverla su {{productName}}, comincia una nuova storia, scegli Poesia e poi “Crea e scrivi la prima poesia”. Con Invio vai a un nuovo verso, e con Invio due volte a una nuova strofa, cioè un gruppo di versi con dello spazio intorno. I versi restano esattamente dove li spezzi, anche sul telefono."
  },
  {
   "heading": "Taglia i versi che spiegano",
   "body": "Rileggi la prima stesura e chiedi a ogni verso: mi fai vedere qualcosa o mi dici che cosa devo provare?\n\n- **“mi manca così tanto che fa male”** e **“la casa è triste”.** Via. Lo dice già la tazza, e lo dice meglio.\n- **“come una barca sola su un mare muto”.** Via. Suona come una poesia, ed è proprio questo il guaio. In quella cucina nessuno pensava alle barche.\n- **“perché lei è mancina”.** Questo bisogna saperlo, ma il verso è lento. Può andare nel titolo.\n- **“perché voglio che torni a casa”.** Via. È il più difficile da lasciare, perché è vero. Ma guarda il verso prima. Qualcuno gira una tazza e poi la rimette com’era. Sai perché.\n- **“blu”.** Bello, ma qui non fa niente. Fuori.\n\nUna poesia può dire apertamente quello che sente, e alcune grandissime lo fanno. Se tieni un verso così, tienine uno solo, quello che diresti a qualcuno ad alta voce."
  },
  {
   "heading": "Leggila ad alta voce e sistema il suono",
   "body": "Ecco che cosa è rimasto, con gli a capo migliori del passo 3.\n\n> **Mancina**\n>\n> La tazza di mia sorella  \n> è rimasta sulla mensola,  \n> il manico girato  \n> a sinistra.\n>\n> Mia madre la lava  \n> con le altre.  \n> Non l’ha usata nessuno  \n> da settembre.\n>\n> Stamattina  \n> l’ho girata.\n>\n> Poi l’ho rimessa com’era.\n\nLeggila ad alta voce e ascolta tre cose.\n\n- **Dove inciampi.** Una versione precedente diceva “Non è più stata utilizzata da nessuno da settembre”, e la lingua si inceppava. Più corto era più facile da dire.\n- **Suoni che si rispondono.** “Sorella”, “sulla” e “mensola” si passano le stesse s e le stesse l, e “girato” torna verso la fine come “girata”. Non serve progettarlo. Quando lo senti, tienilo.\n- **Dov’è il silenzio.** Lo spazio prima dell’ultimo verso è l’attesa più lunga della poesia. Lì succede qualcosa, e la poesia non dice che cosa.\n\nLa prima stesura aveva 72 parole, questa ne ha 38. Se la tua si allunga mentre la rivedi, va bene lo stesso. Whitman continuò ad ampliare il suo libro per quasi tutta la vita."
  },
  {
   "heading": "Una poesia deve per forza essere in rima?",
   "body": "No. Il ragno di Whitman non è in rima, e la tazza nemmeno. La rima è uno degli attrezzi che fanno sembrare che le parole stiano bene insieme, ed è un attrezzo potente. William Blake la usava come un tamburo. In italiano può suonare così.\n\n> Tigre, tigre, fiamma ardente  \n> nella selva nera e silente,\n\nI guai cominciano quando è la rima a decidere che cosa dici. Guarda che cosa fa alla tazza.\n\n> La tazza ha il manico girato,  \n> ci bevo il tè ben zuccherato.\n\nÈ carino, e non è vero. Da quella tazza non beve nessuno, e la poesia era tutta lì. “Girato” voleva “zuccherato”, e l’ha avuta vinta.\n\nSe ami la rima, usala, ma datti più parole tra cui scegliere. Chiudi il verso con una parola che fa rima con tante altre, come “cuore”, e non con una che non fa rima quasi con niente. Prova un’assonanza, dove coincidono solo le vocali, come “tazza” e “calda”. E se la rima ti fa dire una cosa che non pensi, cambia il verso prima."
  },
  {
   "heading": "Prova una forma, o inventane una",
   "body": "C’è chi si blocca quando può fare qualunque cosa. Una forma ti dà una scatolina contro cui spingere. Eccone quattro adatte a una prima poesia.\n\n- **Verso libero:** nessuna rima e nessuna lunghezza fissa. Decidi tu dove finisce ogni verso. La tazza è in verso libero.\n- **Distici:** due versi alla volta, spesso in rima. Vanno bene per una battuta o per una storia.\n- **Haiku:** tre versi brevi su un solo momento. Di solito si contano 5, 7 e 5 sillabe, e molti poeti non contano affatto.\n- **Una poesia elenco:** ogni verso comincia allo stesso modo. “Le cose che mio padre tiene in macchina.” Si scrive quasi da sola, fino all’ultimo verso, che dovrebbe sorprenderti.\n\nPuoi cominciare con una di queste forme e romperne le regole a metà strada. Chi legge si accorge quando uno schema si interrompe, quindi interrompilo nel punto che conta di più."
  },
  {
   "heading": "Trova il primo verso, l’ultimo e il titolo",
   "body": "**Il primo verso** può essere semplice. “La tazza di mia sorella” non è geniale, ma ti mette subito qualcosa in mano. Se la tua poesia impiega tre versi a scaldarsi, prova a cominciare dal quarto.\n\n**L’ultimo verso** è dove si perdono quasi tutte le prime poesie, perché vogliamo essere sicuri che si sia capito. Copri l’ultimo verso con un dito. La poesia è meglio senza? La prima stesura sulla tazza andava avanti un verso di troppo, e succede spesso. Un finale che è un gesto o un’immagine di solito resta più a lungo di uno che è una lezione.\n\n**Il titolo** è un verso in regalo. Può portare un’informazione, così la poesia non deve farlo. “Mancina” spiega il manico prima ancora che tu veda la tazza. “Tristezza” ti avrebbe dato la risposta.\n\nLascia riposare la poesia un giorno, poi rileggila. Con l’impaginazione Poesia, il pannello “Questa poesia” mostra quanti versi, strofe e parole hai, e vedi subito che cosa ha cambiato un taglio."
  },
  {
   "heading": "Controlla la tua poesia, poi confrontala con questa",
   "body": "Fai prima l’esercizio. Poi chiediti:\n\n- Vedo l’oggetto senza che qualcuno mi dica che cosa provare?\n- C’è un dettaglio che può sapere solo chi era lì?\n- Ogni verso finisce con una parola che se lo merita?\n- Quale verso c’è solo perché suona poetico?\n- Si ferma in tempo?\n\nE un’altra, la più importante: suona come me?\n\nQuesta è una risposta possibile all’esercizio, su una chiave.\n\n> **Chiave di riserva**\n>\n> Sta sotto il terzo vaso.  \n> Mia madre lo sa. La vicina lo sa.  \n> Il gatto ci ha visti alzare il vaso.\n>\n> Quando mio padre dimentica la sua  \n> suona il campanello  \n> e aspetta\n>\n> che arrivi uno di noi.\n\nIl sentimento non è nominato da nessuna parte. Lui sa dov’è la chiave, e suona. Se ti ha fatto sorridere un po’, la poesia ha fatto il suo lavoro.\n\nLa tua può essere più rumorosa, più lunga o più buffa. Può essere in rima dall’inizio alla fine. Conservala, scrivici la data e domani scrivine un’altra su qualcos’altro nella stessa stanza."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "“Finché il filo sottile che lanci si impigli da qualche parte, o anima mia.” È l’ultimo verso della poesia del ragno, in italiano. Whitman non dice se il filo si impiglia mai. Leggi il verso ad alta voce e nota dove va la tua voce alla fine. Poi prova a lasciare la tua poesia nel mezzo di qualcosa.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Un oggetto, nessun sentimento nominato",
  "text": "Scegli un oggetto vicino a te che qualcuno ha usato. Scrivi dieci appunti, e fai in modo che gli ultimi tre siano cose che sai solo tu. Trasforma l’appunto migliore in una frase normale e dividila in versi in tre modi diversi. Poi scrivi una poesia di 6-12 versi. Non nominare il sentimento. Quando hai finito, copri l’ultimo verso e guarda se la poesia è meglio senza. Poi confrontala con quella del passo 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Come scrivere una poesia passo dopo passo, per chi inizia",
  "description": "Come scrivere una poesia passo dopo passo: scegli un oggetto, spezza i versi, togli ciò che spiega. Con rima, forme semplici, un esempio e un esercizio.",
  "hidden": false
 }
}$json$::jsonb);

-- pt: Como escrever seu primeiro poema
select pg_temp.publish_guide_translation('writing-your-first-poem', 'pt', $json${
 "title": "Como escrever seu primeiro poema",
 "summary": "Acompanhe um poema curto das primeiras anotações ao último corte e depois escreva o seu.",
 "subtitle": "Acompanhe um poema curto das primeiras anotações ao último corte. Com quebras de verso, rima, formas simples e um exercício.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Para escrever um poema, olhe de perto uma única coisa pequena, anote o que percebe e corte as palavras que explicam. O que sobra deve fazer alguém ver ou sentir alguma coisa. Não precisa rimar, nem ser longo, nem soar antigo.\n\nO que faz dele um poema é que você escolhe onde cada verso termina. Numa história, quem decide é a margem da página. Num poema é você, e essa pequena escolha muda o jeito de ouvir as palavras.\n\nNão existe um jeito oficial de fazer poemas. Neste guia você vai ver um nascer, com os versos ruins à mostra, para ficar com o que ajuda e fazer o resto do seu jeito.",
 "steps": [
  {
   "heading": "Veja um poema funcionar: uma aranha e uma grande pergunta",
   "body": "Walt Whitman escreveu certa vez um poema sobre uma aranha. Ele tem dez versos, e em português as duas metades começam assim.\n\n> Uma aranha paciente e silenciosa,  \n> eu a vi num pequeno promontório, sozinha,\n\nUm promontório é uma ponta de terra que avança sobre o mar, então este é minúsculo. A aranha fica na beira e lança fio, uma vez e outra, no ar vazio. Aí o poema vira.\n\n> E você, minha alma, aí onde está,  \n> cercada, solta, em oceanos de espaço sem medida,\n\nRepare no que ele fez.\n\n- **Primeiro ele olhou.** Metade do poema é só uma aranha. Ele não diz que ela significa alguma coisa antes que você consiga vê-la.\n- **Ele escolheu uma coisa pequena.** É difícil imaginar alguém que se sente só no universo. Uma aranha numa beirada é fácil.\n- **Ele repetiu uma palavra.** A aranha lança “fio, fio, fio”. Dá para ouvi-la tentar três vezes.\n- **Ele não rimou nunca.** Soa como poema mesmo assim, porque os versos sobem e descem como alguém pensando em voz alta.\n\nNo fim, ele explica a comparação. Muitos poetas parariam na aranha e confiariam o resto a você. Aqui você vai ver os dois jeitos, para poder escolher."
  },
  {
   "heading": "Sobre o que escrever um poema: algo pequeno",
   "body": "“Amor” e “solidão” são grandes demais para olhar. Pegue um objeto, e que seja um que alguém usou. O sentimento vem junto.\n\nO poema que vamos fazer neste guia é sobre uma caneca. Ela é de uma irmã que foi morar longe. Antes de qualquer poesia, aqui estão as anotações.\n\n- azul, com uma lasca na borda\n- uma linha marrom por dentro, onde o chá costumava parar\n- a asa fica virada para a esquerda, porque ela é canhota\n- as asas das outras ficam viradas para a direita\n- minha mãe lava com as outras, e ninguém usa desde setembro\n- hoje de manhã eu girei a caneca, e depois girei de volta\n\nAs duas primeiras qualquer pessoa veria. As outras só quem é daquela cozinha sabe, e são essas que vale a pena guardar. A irmã é inventada, aliás, e o “eu” que gira a caneca também. Quem fala num poema não precisa ser você.\n\nQuando fizer a sua lista, não pare no cinco. As boas anotações costumam chegar quando você acha que já acabou."
  },
  {
   "heading": "Quebre uma frase simples de três jeitos",
   "body": "Pegue a melhor anotação e escreva como uma frase comum. “A caneca da minha irmã ficou na prateleira com a asa virada para a esquerda.” Depois tente cortá-la em versos.\n\n> A caneca da minha irmã ficou na prateleira  \n> com a asa virada para a esquerda.\n\nÉ calmo. Cada verso é um pedaço completo, e no fim dele a gente descansa.\n\n> A caneca da minha irmã  \n> ficou  \n> na prateleira\n\nAgora “ficou” está sozinho e diz duas coisas. A caneca continua ali, e outra pessoa não.\n\n> com a asa virada para  \n> a esquerda.\n\nAqui é preciso esperar as últimas palavras, e quando elas chegam também fazem duas coisas. É só uma direção, mas, sozinha no verso, aponta para alguém que não está.\n\nNenhuma palavra mudou. É isso que uma quebra de verso faz: o olho para um instante no fim, e a palavra que está ali é ouvida. Versos curtos deixam a leitura mais lenta e podem parecer tensos. Os longos, como os de Whitman, têm espaço para rolar.\n\nTalvez você goste mais da primeira versão. Diga as três em voz alta antes de decidir."
  },
  {
   "heading": "Escreva um primeiro rascunho que diz demais",
   "body": "Agora escreva tudo depressa, e deixe sair ruim. Assim.\n\n> Minha irmã foi embora em setembro  \n> e a falta dela é tanta que dói.  \n> A caneca azul dela está na prateleira  \n> como um barco sozinho num mar calado.  \n> A asa está virada para a esquerda  \n> porque ela é canhota.  \n> Minha mãe lava com as outras.  \n> Ninguém usa a caneca e a casa está triste.  \n> Hoje de manhã eu girei a caneca  \n> e depois girei de volta  \n> porque eu quero que ela volte para casa.\n\nEstá tudo ali, e é para isso que serve um primeiro rascunho. Não dá para cortar um poema que ainda não foi escrito.\n\nSe quiser escrever no {{productName}}, comece uma história nova, escolha Poesia e depois “Criar e escrever o poema um”. Enter faz um verso novo, e Enter duas vezes faz uma estrofe nova, que é um grupo de versos com espaço em volta. Os versos ficam exatamente onde você quebrou, no celular também."
  },
  {
   "heading": "Corte os versos que explicam",
   "body": "Leia o rascunho de novo e pergunte a cada verso: você me mostra alguma coisa ou me diz o que sentir?\n\n- **“a falta dela é tanta que dói”** e **“a casa está triste”.** Corte. A caneca já diz isso, e diz melhor.\n- **“como um barco sozinho num mar calado”.** Corte. Soa como poema, e o problema é esse. Naquela cozinha ninguém estava pensando em barcos.\n- **“porque ela é canhota”.** Isso é preciso saber, mas o verso é lento. Pode ir para o título.\n- **“porque eu quero que ela volte para casa”.** Corte. É o mais difícil de perder, porque é verdade. Mas olhe o verso anterior. Alguém gira uma caneca e depois gira de volta. Você sabe por quê.\n- **“azul”.** Bonito, mas aqui não faz nada. Fora.\n\nUm poema pode dizer o que sente com todas as letras, e alguns dos grandes dizem. Se guardar um verso assim, que seja um só, aquele que você diria a alguém em voz alta."
  },
  {
   "heading": "Leia em voz alta e acerte o som",
   "body": "Isto foi o que sobrou, com as melhores quebras do passo 3.\n\n> **Canhota**\n>\n> A caneca da minha irmã  \n> ficou na prateleira,  \n> com a asa virada para  \n> a esquerda.\n>\n> Minha mãe lava  \n> com as outras.  \n> Ninguém usou mais  \n> desde setembro.\n>\n> Hoje de manhã  \n> girei a caneca.\n>\n> Depois girei de volta.\n\nLeia em voz alta e preste atenção em três coisas.\n\n- **Onde você tropeça.** Uma versão anterior dizia “Não foi mais utilizada por ninguém desde setembro”, e a língua enrolava. Mais curto ficou mais fácil de dizer.\n- **Sons que se respondem.** “Manhã”, perto do fim, rima com “irmã”, do primeiro verso, e “girei” volta no último verso. Não precisa planejar. Quando ouvir, guarde.\n- **Onde está o silêncio.** O espaço antes do último verso é a espera mais longa do poema. Alguma coisa acontece ali, e o poema não diz o quê.\n\nO rascunho tinha 74 palavras e este tem 36. Se o seu crescer na revisão, tudo bem também. Whitman continuou aumentando o livro dele por quase toda a vida."
  },
  {
   "heading": "Um poema precisa rimar?",
   "body": "Não. A aranha de Whitman não rima, e a caneca também não. A rima é uma das ferramentas que fazem as palavras soarem como se fossem feitas uma para a outra, e é uma ferramenta forte. William Blake a usava como um tambor. Em português pode soar assim.\n\n> Tigre, tigre, chama pura  \n> pela noite, em mata escura,\n\nO problema começa quando a rima decide o que você diz. Veja o que ela faz com a caneca.\n\n> A caneca está na prateleira,  \n> bebo nela a semana inteira.\n\nÉ redondinho, e não é verdade. Ninguém bebe naquela caneca, e o poema era só isso. “Prateleira” queria “inteira” e conseguiu.\n\nSe você ama rima, use, mas se dê mais palavras para escolher. Termine o verso numa palavra que rime com muitas, como “dia”, e não numa que não rime com quase nada. Experimente a rima toante, em que só as vogais combinam, como “caneca” e “conversa”. E, se a rima fizer você dizer algo que não pensa, mude o verso anterior."
  },
  {
   "heading": "Experimente uma forma ou invente a sua",
   "body": "Tem gente que trava quando pode fazer qualquer coisa. Uma forma dá uma caixinha para você empurrar. Estas quatro combinam com um primeiro poema.\n\n- **Verso livre:** sem rima nem tamanho fixos. Você decide onde cada verso termina. A caneca está em verso livre.\n- **Dísticos:** dois versos de cada vez, muitas vezes rimados. Bons para uma piada ou uma história.\n- **Haicai:** três versos curtos sobre um só momento. É comum contar 5, 7 e 5 sílabas, e muitos poetas nem contam.\n- **Um poema em lista:** todos os versos começam do mesmo jeito. “As coisas que meu pai guarda no carro.” Ele quase se escreve sozinho, até o último verso, que deveria surpreender você.\n\nVocê pode começar numa dessas formas e quebrar as regras no meio do caminho. Quem lê percebe quando um padrão para, então faça parar onde mais importa."
  },
  {
   "heading": "Encontre o primeiro verso, o último e o título",
   "body": "**O primeiro verso** pode ser simples. “A caneca da minha irmã” não é genial, mas já põe alguma coisa na sua mão. Se o poema leva três versos para esquentar, tente começar pelo quarto.\n\n**O último verso** é onde a maioria dos primeiros poemas se perde, porque a gente quer ter certeza de que entenderam. Cubra o último verso com o dedo. O poema fica melhor sem ele? O rascunho da caneca durou um verso a mais, e isso acontece muito. Um final que é um gesto ou uma imagem costuma ficar mais tempo com a gente do que uma lição.\n\n**O título** é um verso de brinde. Ele pode carregar uma informação para que o poema não precise. “Canhota” explica a asa antes de você conhecer a caneca. “Tristeza” teria entregado a resposta.\n\nDê um dia ao poema e leia de novo. No formato Poema, o painel “Este poema” mostra quantos versos, estrofes e palavras você tem, e assim dá para ver logo o que um corte mudou."
  },
  {
   "heading": "Confira seu poema e depois compare com este",
   "body": "Faça primeiro o exercício. Depois pergunte:\n\n- Consigo ver o objeto sem que me digam o que sentir?\n- Há um detalhe que só quem estava lá saberia?\n- Cada verso termina numa palavra que merece?\n- Que verso está ali só porque soa poético?\n- Ele para na hora certa?\n\nE mais uma, a mais importante: parece comigo?\n\nEsta é uma resposta possível ao exercício, sobre uma chave.\n\n> **Chave reserva**\n>\n> Ela mora debaixo do terceiro vaso.  \n> Minha mãe sabe. A vizinha sabe.  \n> O gato já nos viu levantar o vaso.\n>\n> Quando meu pai esquece a dele,  \n> toca a campainha  \n> e espera\n>\n> que um de nós venha.\n\nO sentimento não é dito em lugar nenhum. Ele sabe onde está a chave, e toca a campainha. Se você sorriu um pouco, o poema fez o trabalho dele.\n\nO seu pode ser mais barulhento, mais longo ou mais engraçado. Pode rimar do começo ao fim. Guarde, ponha a data e amanhã escreva outro sobre outra coisa do mesmo cômodo."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "“Até que o fio leve que você lança se prenda em algum lugar, ó minha alma.” É o último verso do poema da aranha, em português. Whitman não diz se o fio chega a se prender. Leia o verso em voz alta e repare para onde vai a sua voz no fim. Depois tente deixar o seu poema no meio de alguma coisa.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Um objeto, nenhum sentimento com nome",
  "text": "Escolha um objeto perto de você que alguém tenha usado. Escreva dez anotações sobre ele, e que as três últimas sejam coisas que só você sabe. Transforme a melhor numa frase comum e corte essa frase em versos de três jeitos diferentes. Depois escreva um poema de 6 a 12 versos. Não diga o nome do sentimento. Ao terminar, cubra o último verso e veja se o poema fica melhor sem ele. Depois compare com o do passo 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Como escrever um poema: passo a passo para iniciantes",
  "description": "Como escrever um poema passo a passo: escolha um objeto, quebre os versos, corte o que explica. Com rima, formas simples, um poema pronto e um exercício.",
  "hidden": false
 }
}$json$::jsonb);

-- ro: Cum scrii prima ta poezie
select pg_temp.publish_guide_translation('writing-your-first-poem', 'ro', $json${
 "title": "Cum scrii prima ta poezie",
 "summary": "Urmărește o poezie scurtă de la primele notițe la ultima tăietură, apoi scrie-o pe a ta.",
 "subtitle": "Urmărește o poezie scurtă de la primele notițe la ultima tăietură. Cu ruperea versurilor, rimă, forme simple și un exercițiu.",
 "area": "poems-plays-non-fiction",
 "level": "first_steps",
 "order": 1,
 "minutes": 12,
 "intro": "Ca să scrii o poezie, uită-te de aproape la un singur lucru mic, notează ce observi și taie cuvintele care explică. Ce rămâne ar trebui să-l facă pe cititor să vadă sau să simtă ceva. Nu trebuie să rimeze, nu trebuie să fie lungă și nici să sune vechi.\n\nPoezie o face faptul că tu alegi unde se termină fiecare vers. Într-o poveste hotărăște marginea paginii. Într-o poezie hotărăști tu, iar alegerea asta mică schimbă felul în care se aud cuvintele.\n\nNu există un fel oficial de a face poezie. În ghidul ăsta vezi cum se scrie una, cu versurile proaste lăsate la vedere, ca să iei ce te ajută și să faci restul în felul tău.",
 "steps": [
  {
   "heading": "Uite cum merge o poezie: un păianjen și o întrebare mare",
   "body": "Walt Whitman a scris cândva o poezie despre un păianjen. Are zece versuri și așa încep cele două jumătăți, în românește.\n\n> Un păianjen tăcut și răbdător,  \n> l-am văzut pe un mic promontoriu, singur,\n\nUn promontoriu e o bucată de uscat care iese în mare, deci ăsta e minuscul. Păianjenul stă pe margine și aruncă fir, iar și iar, în aerul gol. Apoi poezia se întoarce.\n\n> Și tu, suflete al meu, acolo unde stai,  \n> înconjurat, desprins, în oceane de spațiu fără măsură,\n\nUite ce a făcut.\n\n- **Întâi s-a uitat.** Jumătate din poezie e doar un păianjen. Nu-ți spune că înseamnă ceva până nu-l vezi.\n- **A ales un lucru mic.** Un om care se simte singur în univers e greu de închipuit. Un păianjen pe o margine e ușor.\n- **A repetat un cuvânt.** Păianjenul aruncă „fir, fir, fir”. Îl auzi cum încearcă de trei ori.\n- **N-a rimat niciodată.** Tot sună a poezie, pentru că versurile urcă și coboară ca atunci când cineva gândește cu voce tare.\n\nLa sfârșit chiar explică comparația. Mulți poeți s-ar opri la păianjen și ți-ar lăsa ție restul. Aici o să vezi ambele variante, ca să poți alege."
  },
  {
   "heading": "Despre ce scrii o poezie: ceva mic",
   "body": "„Iubirea” și „singurătatea” sunt prea mari ca să te uiți la ele. Ia un obiect și ia unul pe care l-a folosit cineva. Sentimentul vine odată cu el.\n\nPoezia pe care o facem aici e despre o cană. E a unei surori care s-a mutat departe. Înainte de poezie, iată notițele.\n\n- albastră, ciobită la margine\n- o dungă maro înăuntru, până unde ajungea ceaiul\n- toarta e spre stânga, pentru că ea e stângace\n- toate celelalte au toarta spre dreapta\n- mama o spală cu celelalte și n-a mai folosit-o nimeni din septembrie\n- azi-dimineață am întors-o spre dreapta, apoi am întors-o la loc\n\nPrimele două le-ar vedea oricine. Pe celelalte le știe doar cineva din bucătăria aceea și tocmai ele merită păstrate. Sora e inventată, apropo, și la fel e și „eu”, cel care întoarce cana. Cine vorbește într-o poezie nu trebuie să fii tu.\n\nCând îți faci lista, nu te opri la cinci. Notițele bune vin de obicei după ce crezi că ai terminat."
  },
  {
   "heading": "Rupe o propoziție simplă în trei feluri",
   "body": "Ia cea mai bună notiță și scrie-o ca pe o propoziție obișnuită. „Cana surorii mele a rămas pe raft, cu toarta spre stânga.” Apoi încearcă s-o rupi în versuri.\n\n> Cana surorii mele a rămas pe raft,  \n> cu toarta spre stânga.\n\nE liniștit. Fiecare vers e o bucată întreagă, așa că la capătul lui te odihnești.\n\n> Cana surorii mele  \n> a rămas  \n> pe raft\n\nAcum „a rămas” stă singur și spune două lucruri. Cana e tot acolo, iar altcineva nu mai e.\n\n> cu toarta spre  \n> stânga.\n\nAici aștepți ultimul cuvânt, iar când vine, face și el două lucruri. E doar o direcție, dar, singur în versul lui, arată spre cineva care lipsește.\n\nNu s-a schimbat niciun cuvânt. Asta poate face locul unde rupi versul: ochiul se oprește o clipă la capăt, iar cuvântul de acolo se aude. Versurile scurte îl încetinesc pe cititor și pot părea încordate. Cele lungi, ca ale lui Whitman, au loc să se rostogolească.\n\nPoate îți place mai mult prima variantă. Spune-le pe toate trei cu voce tare înainte să hotărăști."
  },
  {
   "heading": "Scrie o primă ciornă care spune prea mult",
   "body": "Acum scrie totul repede și lasă totul să iasă prost. Așa.\n\n> Sora mea a plecat în septembrie  \n> și mi-e atât de dor de ea că mă doare.  \n> Cana ei albastră stă pe raft  \n> ca o barcă singură pe o mare mută.  \n> Toarta e spre stânga  \n> pentru că ea e stângace.  \n> Mama o spală cu celelalte.  \n> N-o folosește nimeni și casa e tristă.  \n> Azi-dimineață am întors-o spre dreapta  \n> și apoi am întors-o la loc  \n> pentru că vreau să vină acasă.\n\nE totul acolo și pentru asta e făcută prima ciornă. Nu poți tăia dintr-o poezie pe care n-ai scris-o.\n\nDacă vrei s-o scrii pe {{productName}}, începe o poveste nouă, alege Poezie și apoi „Creează și scrie prima poezie”. Enter îți dă un vers nou, iar Enter de două ori o strofă nouă, adică un grup de versuri cu spațiu în jur. Versurile rămân exact unde le rupi, și pe telefon."
  },
  {
   "heading": "Taie versurile care explică",
   "body": "Recitește ciorna și întreabă fiecare vers: îmi arăți ceva sau îmi spui ce să simt?\n\n- **„mi-e atât de dor de ea că mă doare”** și **„casa e tristă”.** Taie. Cana o spune deja și o spune mai bine.\n- **„ca o barcă singură pe o mare mută”.** Taie. Sună a poezie și tocmai asta e problema. În bucătăria aceea nu se gândea nimeni la bărci.\n- **„pentru că ea e stângace”.** Cititorul trebuie să știe asta, dar versul e greoi. Poate sta în titlu.\n- **„pentru că vreau să vină acasă”.** Taie. De ăsta te desparți cel mai greu, fiindcă e adevărat. Dar uită-te la versul dinainte. Cineva întoarce o cană, apoi o întoarce la loc. Știi de ce.\n- **„albastră”.** Frumos, dar aici nu face nimic. Afară.\n\nO poezie poate să-și spună sentimentul pe față și unele foarte mari chiar o fac. Dacă păstrezi un vers ca ăsta, să fie unul singur, cel pe care i l-ai spune cuiva cu voce tare."
  },
  {
   "heading": "Citește-o cu voce tare și repară sunetul",
   "body": "Iată ce a rămas, cu cele mai bune ruperi de la pasul 3.\n\n> **Stângace**\n>\n> Cana surorii mele  \n> a rămas pe raft,  \n> cu toarta spre  \n> stânga.\n>\n> Mama o spală  \n> cu celelalte.  \n> N-a mai folosit-o nimeni  \n> din septembrie.\n>\n> Azi-dimineață  \n> am întors-o spre dreapta.\n>\n> Apoi am întors-o la loc.\n\nCitește-o cu voce tare și ascultă trei lucruri.\n\n- **Unde te împiedici.** O variantă mai veche spunea „Nu a mai fost folosită de nimeni din luna septembrie” și limba se încurca. Mai scurt a fost mai ușor de spus.\n- **Sunete care își răspund.** „Rămas” și „raft” încep la fel, „toarta” se aude din nou în „întors-o”, iar „am întors-o” revine la sfârșit. Nu trebuie să plănuiești asta. Când o auzi, păstreaz-o.\n- **Unde e tăcerea.** Spațiul dinaintea ultimului vers e cea mai lungă așteptare din poezie. Acolo se întâmplă ceva, iar poezia nu spune ce.\n\nCiorna avea 68 de cuvinte, asta are 32. Dacă a ta se lungește când o lucrezi, e bine și așa. Whitman a tot adăugat la cartea lui aproape toată viața."
  },
  {
   "heading": "Trebuie să rimeze o poezie?",
   "body": "Nu. Păianjenul lui Whitman nu rimează și nici cana. Rima e una dintre uneltele care fac cuvintele să sune de parcă ar fi făcute unul pentru altul, și e una puternică. William Blake o folosea ca pe o tobă. În românește poate suna așa.\n\n> Tigru, tigru, jar aprins  \n> în păduri de nopți cuprins,\n\nNecazul începe când rima hotărăște ce spui. Uite ce-i face cănii.\n\n> Cana stă pe raft cuminte,  \n> beau din ea ca înainte.\n\nE drăguț și nu e adevărat. Din cana aceea nu bea nimeni și asta era toată poezia. „Cuminte” voia „înainte” și l-a obținut.\n\nDacă îți place rima, folosește-o, dar lasă-ți mai multe cuvinte din care să alegi. Încheie versul cu un cuvânt care rimează cu multe, cum e „dor”, nu cu unul care nu rimează cu aproape nimic. Încearcă o asonanță, unde se potrivesc doar vocalele, ca „raft” și „pat”. Iar dacă rima te face să spui ceva ce nu crezi, schimbă versul dinainte."
  },
  {
   "heading": "Încearcă o formă sau inventează una",
   "body": "Unii îngheață când au voie să facă orice. O formă îți dă o cutie mică în care să împingi. Iată patru care se potrivesc cu o primă poezie.\n\n- **Vers liber:** fără rimă și fără lungime fixă. Tu hotărăști unde se termină fiecare vers. Cana e în vers liber.\n- **Distihuri:** câte două versuri, de multe ori cu rimă. Bune pentru o glumă sau o poveste.\n- **Haiku:** trei versuri scurte despre o singură clipă. De obicei se numără 5, 7 și 5 silabe, iar mulți poeți nu numără deloc.\n- **Poezia listă:** fiecare vers începe la fel. „Lucrurile pe care le ține tata în mașină.” Aproape că se scrie singură, până la ultimul vers, care ar trebui să te surprindă.\n\nPoți începe într-una dintre formele astea și să-i încalci regulile la jumătatea drumului. Cititorii observă când un model se oprește, așa că oprește-l unde contează cel mai mult."
  },
  {
   "heading": "Găsește primul vers, ultimul vers și titlul",
   "body": "**Primul vers** poate fi simplu. „Cana surorii mele” nu e ceva isteț, dar îți pune imediat un lucru în mână. Dacă poeziei tale îi trebuie trei versuri ca să se încălzească, încearcă să începi cu al patrulea.\n\n**Ultimul vers** e locul unde se strică cele mai multe prime poezii, pentru că vrem să fim siguri că s-a înțeles. Acoperă-ți ultimul vers cu un deget. E mai bună poezia fără el? Ciorna despre cană a mers cu un vers prea departe și așa pățesc multe ciorne. Un final care e un gest sau o imagine rămâne de obicei mai mult decât unul care e o lecție.\n\n**Titlul** e un vers primit în dar. Poate duce o informație, ca să n-o ducă poezia. „Stângace” explică toarta înainte să vezi cana. „Tristețe” ți-ar fi dat răspunsul.\n\nLas-o o zi, apoi mai citește-o o dată. În formatul Poezie, panoul „Această poezie” îți arată câte versuri, strofe și cuvinte ai, așa că vezi repede ce a schimbat o tăietură."
  },
  {
   "heading": "Verifică-ți poezia, apoi compar-o cu asta",
   "body": "Fă întâi exercițiul. Apoi întreabă-te:\n\n- Văd obiectul fără să-mi spună cineva ce să simt?\n- E vreun detaliu pe care îl știe doar cine a fost acolo?\n- Se termină fiecare vers cu un cuvânt care merită locul?\n- Care vers e acolo doar pentru că sună poetic?\n- Se oprește la timp?\n\nȘi încă una, cea mai importantă: sună a mine?\n\nIată un răspuns posibil la exercițiu, despre o cheie.\n\n> **Cheia de rezervă**\n>\n> Stă sub al treilea ghiveci.  \n> Mama știe. Vecina știe.  \n> Pisica ne-a văzut ridicând ghiveciul.\n>\n> Când tata și-o uită pe a lui,  \n> sună la ușă  \n> și așteaptă\n>\n> să vină unul dintre noi.\n\nSentimentul nu e numit nicăieri. Știe unde e cheia și totuși sună. Dacă ai zâmbit puțin, poezia și-a făcut treaba.\n\nA ta poate fi mai zgomotoasă, mai lungă sau mai amuzantă. Poate rima de sus până jos. Păstreaz-o, pune-i data și mâine scrie alta, despre altceva din aceeași cameră."
  }
 ],
 "example": {
  "title": "Leaves of Grass",
  "author": "Walt Whitman",
  "text": "„Până când firul subțire pe care îl arunci se prinde undeva, o, suflete al meu.” Ăsta e ultimul vers din poezia cu păianjenul, în românește. Whitman nu spune dacă firul se prinde vreodată. Citește versul cu voce tare și observă unde ți se duce vocea la sfârșit. Apoi încearcă să-ți lași și tu poezia în mijlocul a ceva.",
  "link": "/s/leaves-of-grass-0hyos9"
 },
 "tryIt": {
  "title": "Un obiect, niciun sentiment numit",
  "text": "Alege un obiect din apropiere pe care l-a folosit cineva. Scrie zece notițe despre el, iar ultimele trei să fie lucruri pe care le știi doar tu. Fă din cea mai bună notiță o propoziție simplă și rupe-o în versuri în trei feluri. Apoi scrie o poezie de 6 până la 12 versuri. Nu numi sentimentul. Când termini, acoperă ultimul vers și vezi dacă poezia e mai bună fără el. Apoi compar-o cu cea de la pasul 10.",
  "minutes": 20
 },
 "related": [
  "show-and-tell",
  "editing-your-own-draft",
  "finding-a-story-idea"
 ],
 "author": "robert",
 "picks": [
  "hub"
 ],
 "reviewBy": "2028-01-15",
 "search": {
  "title": "Cum scrii o poezie, pas cu pas, pentru începători",
  "description": "Cum scrii o poezie pas cu pas: alegi un obiect, rupi versurile, tai ce explică. Cu rimă, forme simple, o poezie terminată și un exercițiu.",
  "hidden": false
 }
}$json$::jsonb);

/* ---------- The guide areas in Romanian ---------- */

select pg_temp.publish_guide_words('guide_area', 'home', 'ro',
  $json${"title": "Ghiduri de scriere", "summary": "Ghiduri scurte și practice pentru povești, poezii și piese de teatru, fiecare cu un exercițiu de încercat."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_area', 'start', 'ro',
  $json${"title": "Cum începi", "summary": "Pornește o poveste, găsește o idee și nu te opri din scris."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_area', 'characters', 'ro',
  $json${"title": "Personaje", "summary": "Oameni de care cititorilor le pasă: ce vor, ce le stă în cale și ce pot pierde."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_area', 'scenes-and-structure', 'ro',
  $json${"title": "Scene și structură", "summary": "Dialog, ce arăți și ce povestești, și scene care duc povestea mai departe."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_area', 'serial-writing', 'ro',
  $json${"title": "Povești în episoade", "summary": "Capitole pe care cititorii le duc până la capăt și finaluri care îi aduc înapoi la următorul."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_area', 'poems-plays-non-fiction', 'ro',
  $json${"title": "Poezii, teatru și nonficțiune", "summary": "Primele poezii, piese de teatru și povești adevărate, fiecare cu forma ei."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_area', 'edit-and-share', 'ro',
  $json${"title": "Editează și arată altora", "summary": "Cum îți editezi ciorna și cum dai și primești păreri care ajută."}$json$::jsonb);

/* ---------- The author's lines ---------- */

select pg_temp.publish_guide_words('guide_author', 'robert', 'ro',
  $json${"role": "Fondator", "bio": "A pornit {{productName}} ca scriitorii să poată publica un capitol pe rând și să afle pe parcurs ce cred cititorii. Scrie și editează primele ghiduri."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'sv',
  $json${"role": "Grundare", "bio": "Startade {{productName}} för att skribenter skulle kunna publicera ett kapitel i taget och höra av läsarna längs vägen. Skriver och redigerar de första guiderna."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'nb',
  $json${"role": "Grunnlegger", "bio": "Startet {{productName}} så skribenter kunne publisere ett kapittel om gangen og høre fra leserne underveis. Skriver og redigerer de første guidene."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'da',
  $json${"role": "Stifter", "bio": "Startede {{productName}}, så skribenter kunne publicere ét kapitel ad gangen og høre fra læserne undervejs. Skriver og redigerer de første guider."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'de',
  $json${"role": "Gründer", "bio": "Hat {{productName}} gestartet, damit alle, die schreiben, ein Kapitel nach dem anderen veröffentlichen können und unterwegs von ihren Lesern hören. Schreibt und bearbeitet die ersten Ratgeber."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'fr',
  $json${"role": "Fondateur", "bio": "A lancé {{productName}} pour qu’on puisse publier un chapitre à la fois et avoir l’avis des lecteurs en chemin. Écrit et corrige les premiers guides."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'es',
  $json${"role": "Fundador", "bio": "Creó {{productName}} para que quien escribe pudiera publicar un capítulo cada vez y saber por el camino qué piensan los lectores. Escribe y edita las primeras guías."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'it',
  $json${"role": "Fondatore", "bio": "Ha creato {{productName}} perché chi scrive potesse pubblicare un capitolo alla volta e sapere strada facendo che cosa ne pensa chi legge. Scrive e cura le prime guide."}$json$::jsonb);
select pg_temp.publish_guide_words('guide_author', 'robert', 'pt',
  $json${"role": "Fundador", "bio": "Criou o {{productName}} para que quem escreve pudesse publicar um capítulo por vez e saber, no caminho, o que os leitores acham. Escreve e edita os primeiros guias."}$json$::jsonb);

-- Tidy up, so a later migration in the same session starts clean.
drop function pg_temp.publish_guide_translation(text, text, jsonb);
drop function pg_temp.publish_guide_words(text, text, text, jsonb);
