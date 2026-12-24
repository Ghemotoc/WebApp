/*
 * Migration: the Norwegian words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for Norway (story S1-E18-06; Robert, 23 Dec 2026, 06:45 UTC: Norwegian is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/nb/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: Norwegian stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in Norway.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the Norwegian names.
 *   2. The emergency number, helplines and reporting page for Norway (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in Norwegian, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in Norwegian, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/669-norwegian-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('nb', given.name)
from (values
  ('literary_fiction', 'Litterær skjønnlitteratur'),
  ('contemporary_fiction', 'Samtidsromaner'),
  ('historical_fiction', 'Historiske romaner'),
  ('family_saga', 'Slektssagaer'),
  ('coming_of_age', 'Oppvekstromaner'),
  ('womens_fiction', 'Kvinneliv'),
  ('psychological_fiction', 'Psykologiske romaner'),
  ('philosophical_fiction', 'Filosofiske romaner'),
  ('political_fiction', 'Politiske romaner'),
  ('biographical_fiction', 'Biografiske romaner'),
  ('religious_fiction', 'Religiøse og åndelige romaner'),
  ('lgbtq_fiction', 'Skeive fortellinger'),
  ('war_fiction', 'Krigsromaner'),
  ('westerns', 'Western'),
  ('sea_stories', 'Fortellinger fra havet'),
  ('action_adventure', 'Action og eventyr'),
  ('humorous_fiction', 'Humor'),
  ('satire', 'Satire'),
  ('absurdist_fiction', 'Absurde fortellinger'),
  ('experimental_fiction', 'Eksperimentell prosa'),
  ('magical_realism', 'Magisk realisme'),
  ('short_stories', 'Noveller'),
  ('flash_fiction', 'Kortprosa'),
  ('novellas', 'Kortromaner'),
  ('epistolary_fiction', 'Brevromaner'),
  ('folklore', 'Folklore og sagn'),
  ('myth_retellings', 'Gjenfortalte myter'),
  ('fables', 'Fabler'),
  ('holiday_stories', 'Høytidsfortellinger'),
  ('crime', 'Krim'),
  ('mystery', 'Mysterier'),
  ('detective_fiction', 'Detektivromaner'),
  ('cosy_mystery', 'Kosekrim'),
  ('police_procedural', 'Politikrim'),
  ('historical_mystery', 'Historisk krim'),
  ('noir', 'Noir'),
  ('heist', 'Kupp og ran'),
  ('thriller', 'Thrillere'),
  ('psychological_thriller', 'Psykologiske thrillere'),
  ('domestic_thriller', 'Familiethrillere'),
  ('legal_thriller', 'Rettsthrillere'),
  ('political_thriller', 'Politiske thrillere'),
  ('medical_thriller', 'Medisinske thrillere'),
  ('techno_thriller', 'Teknothrillere'),
  ('espionage', 'Spionromaner'),
  ('suspense', 'Spenning'),
  ('horror', 'Skrekk'),
  ('psychological_horror', 'Psykologisk skrekk'),
  ('gothic', 'Gotisk'),
  ('ghost_stories', 'Spøkelseshistorier'),
  ('cosmic_horror', 'Kosmisk skrekk'),
  ('folk_horror', 'Folkeskrekk'),
  ('paranormal', 'Overnaturlig'),
  ('vampires', 'Vampyrer'),
  ('shapeshifters', 'Varulver og hamskiftere'),
  ('zombies', 'Zombier'),
  ('fantasy', 'Fantasy'),
  ('epic_fantasy', 'Episk fantasy'),
  ('high_fantasy', 'Høyfantasy'),
  ('urban_fantasy', 'Urban fantasy'),
  ('dark_fantasy', 'Mørk fantasy'),
  ('historical_fantasy', 'Historisk fantasy'),
  ('romantasy', 'Romantasy'),
  ('sword_and_sorcery', 'Sverd og trolldom'),
  ('cosy_fantasy', 'Kosefantasy'),
  ('portal_fantasy', 'Portalfantasy'),
  ('fairy_tale_retellings', 'Gjenfortalte eventyr'),
  ('superheroes', 'Superhelter'),
  ('litrpg', 'LitRPG og GameLit'),
  ('science_fiction', 'Science fiction'),
  ('space_opera', 'Romopera'),
  ('hard_science_fiction', 'Hard science fiction'),
  ('military_science_fiction', 'Militær science fiction'),
  ('cyberpunk', 'Cyberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Dystopier'),
  ('utopian', 'Utopier'),
  ('post_apocalyptic', 'Postapokalyptisk'),
  ('time_travel', 'Tidsreiser'),
  ('alien_contact', 'Møter med romvesener'),
  ('alternative_history', 'Kontrafaktisk historie'),
  ('climate_fiction', 'Klimafortellinger'),
  ('romance', 'Romantikk'),
  ('contemporary_romance', 'Moderne romantikk'),
  ('historical_romance', 'Historisk romantikk'),
  ('regency_romance', 'Regency-romantikk'),
  ('romantic_comedy', 'Romantiske komedier'),
  ('romantic_suspense', 'Romantisk spenning'),
  ('paranormal_romance', 'Paranormal romantikk'),
  ('fantasy_romance', 'Fantasyromantikk'),
  ('science_fiction_romance', 'Science fiction-romantikk'),
  ('dark_romance', 'Mørk romantikk'),
  ('lgbtq_romance', 'Skeiv romantikk'),
  ('sports_romance', 'Sportsromantikk'),
  ('erotic_romance', 'Erotisk romantikk'),
  ('erotica', 'Erotikk'),
  ('young_adult', 'Ungdom'),
  ('ya_contemporary', 'Samtid for ungdom'),
  ('ya_fantasy', 'Fantasy for ungdom'),
  ('ya_romance', 'Romantikk for ungdom'),
  ('ya_science_fiction', 'Science fiction for ungdom'),
  ('ya_dystopian', 'Dystopier for ungdom'),
  ('ya_mystery_thriller', 'Mysterier og thrillere for ungdom'),
  ('ya_horror', 'Skrekk for ungdom'),
  ('ya_paranormal', 'Overnaturlig for ungdom'),
  ('ya_historical', 'Historiske fortellinger for ungdom'),
  ('new_adult', 'New adult'),
  ('childrens_fiction', 'Barnebøker'),
  ('middle_grade', 'Barn 8–12 år'),
  ('picture_books', 'Bildebøker'),
  ('early_readers', 'Lettleste bøker for barn'),
  ('fairy_tales', 'Eventyr'),
  ('bedtime_stories', 'Godnatthistorier'),
  ('animal_stories', 'Dyrefortellinger'),
  ('childrens_adventure', 'Action og eventyr for barn'),
  ('childrens_fantasy', 'Fantasy for barn'),
  ('childrens_mystery', 'Mysterier for barn'),
  ('school_stories', 'Skolefortellinger'),
  ('funny_stories_for_children', 'Morsomme fortellinger for barn'),
  ('lyric_poetry', 'Lyrikk'),
  ('free_verse', 'Frie vers'),
  ('sonnets', 'Sonetter'),
  ('haiku', 'Haiku'),
  ('narrative_poetry', 'Fortellende dikt'),
  ('epic_poetry', 'Episke dikt'),
  ('prose_poetry', 'Prosadikt'),
  ('ballads', 'Ballader'),
  ('odes', 'Oder'),
  ('elegies', 'Elegier'),
  ('epigrams', 'Epigrammer'),
  ('spoken_word', 'Spoken word'),
  ('love_poetry', 'Kjærlighetsdikt'),
  ('nature_poetry', 'Naturdikt'),
  ('spiritual_poetry', 'Åndelige dikt'),
  ('political_poetry', 'Politiske dikt'),
  ('humorous_poetry', 'Humoristiske dikt'),
  ('experimental_poetry', 'Eksperimentelle dikt'),
  ('poetry_for_children', 'Dikt for barn'),
  ('erotic_poetry', 'Erotiske dikt'),
  ('plays', 'Skuespill'),
  ('screenplays', 'Filmmanus'),
  ('monologues', 'Monologer'),
  ('personal_essays', 'Personlige essay'),
  ('literary_essays', 'Litterære essay'),
  ('humorous_essays', 'Humoristiske essay'),
  ('memoir', 'Memoarer'),
  ('autobiography', 'Selvbiografier'),
  ('biography', 'Biografier'),
  ('letters_and_diaries', 'Brev og dagbøker'),
  ('travel_writing', 'Reiseskildringer'),
  ('nature_writing', 'Natur og miljø'),
  ('food_writing', 'Mat og drikke'),
  ('history', 'Historie'),
  ('military_history', 'Militærhistorie'),
  ('true_crime', 'True crime'),
  ('philosophy', 'Filosofi'),
  ('religion_and_spirituality', 'Religion og livssyn'),
  ('psychology', 'Psykologi'),
  ('self_help', 'Selvhjelp'),
  ('health_and_wellbeing', 'Helse og velvære'),
  ('parenting_and_family', 'Foreldre og familie'),
  ('popular_science', 'Populærvitenskap'),
  ('politics_and_society', 'Politikk og samfunn'),
  ('cultural_criticism', 'Kulturkritikk'),
  ('literary_criticism', 'Litteraturkritikk'),
  ('arts_and_music', 'Kunst og musikk'),
  ('film_and_television', 'Film og TV'),
  ('sport', 'Sport'),
  ('business_and_economics', 'Næringsliv og økonomi'),
  ('writing_and_craft', 'Skriving og skrivekunst'),
  ('cookery', 'Matlaging'),
  ('crafts_and_making', 'Håndarbeid og hobby'),
  ('home_and_garden', 'Hus og hage')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'nb';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('nb', given.name)
from (values
  ('feel_good', 'Feelgood'),
  ('sad', 'Trist'),
  ('scary', 'Skummel'),
  ('raw', 'Rå'),
  ('twisty', 'Full av vendinger'),
  ('dark', 'Mørk'),
  ('hopeful', 'Håpefull'),
  ('cosy', 'Koselig'),
  ('funny', 'Morsom'),
  ('romantic', 'Romantisk'),
  ('tense', 'Nervepirrende'),
  ('nostalgic', 'Nostalgisk')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'nb';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'nb', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Kjærlighet'),
  ('Marriage', 'Ekteskap'),
  ('Family', 'Familie'),
  ('Childhood', 'Barndom'),
  ('Youth', 'Ungdomstid'),
  ('Old age', 'Alderdom'),
  ('Friendship', 'Vennskap'),
  ('Death', 'Død'),
  ('Grief', 'Sorg'),
  ('Faith', 'Tro'),
  ('Nature', 'Natur'),
  ('The sea', 'Havet'),
  ('Animals', 'Dyr'),
  ('War', 'Krig'),
  ('Revolution', 'Revolusjon'),
  ('History', 'Historie'),
  ('Politics', 'Politikk'),
  ('Power', 'Makt'),
  ('Social class', 'Samfunnsklasser'),
  ('Poverty', 'Fattigdom'),
  ('Wealth', 'Rikdom'),
  ('Rural life', 'Livet på landet'),
  ('City life', 'Byliv'),
  ('Women''s lives', 'Kvinners liv'),
  ('Injustice', 'Urett'),
  ('Crime', 'Forbrytelser'),
  ('Justice', 'Rettferdighet'),
  ('Revenge', 'Hevn'),
  ('Honour', 'Ære'),
  ('Betrayal', 'Svik'),
  ('Jealousy', 'Sjalusi'),
  ('Ambition', 'Ambisjoner'),
  ('Morality', 'Moral'),
  ('Guilt', 'Skyldfølelse'),
  ('Madness', 'Galskap'),
  ('Dreams', 'Drømmer'),
  ('Memory', 'Minner'),
  ('Exile', 'Eksil'),
  ('Homeland', 'Hjemland'),
  ('Emigration', 'Utvandring'),
  ('National identity', 'Nasjonal identitet'),
  ('Freedom', 'Frihet'),
  ('Slavery', 'Slaveri'),
  ('Colonialism', 'Kolonialisme'),
  ('Adventure', 'Eventyrlyst'),
  ('Journey', 'Reiser'),
  ('The supernatural', 'Det overnaturlige'),
  ('Myth', 'Myter'),
  ('Legend', 'Sagn'),
  ('Magic', 'Magi'),
  ('Heroes', 'Helter'),
  ('Humour', 'Humor'),
  ('Melancholy', 'Melankoli'),
  ('Loneliness', 'Ensomhet'),
  ('Art and artists', 'Kunst og kunstnere'),
  ('Education', 'Utdanning'),
  ('Science', 'Vitenskap'),
  ('Mysticism', 'Mystikk'),
  ('Desire', 'Begjær'),
  ('Beauty', 'Skjønnhet'),
  ('Time', 'Tid'),
  ('Seasons', 'Årstider'),
  ('Mountains', 'Fjell'),
  ('Folk tradition', 'Folketradisjon'),
  ('Ancient world', 'Antikken'),
  ('Middle Ages', 'Middelalderen'),
  ('16th century', '1500-tallet'),
  ('17th century', '1600-tallet'),
  ('18th century', '1700-tallet'),
  ('19th century', '1800-tallet'),
  ('20th century', '1900-tallet'),
  ('public domain', 'falt i det fri')
) as given (english_name, name)
join public.tag_names as english
  on english.language_code = 'en' and english.normalised_name = public.normalise_tag(given.english_name)
on conflict do nothing;

/* ---------- 2. Help numbers ---------- */

-- One country at a time, and only when it has no contacts yet, so what staff entered stays.
insert into public.safety_contacts
  (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro, confidence,
   last_checked_on, checked_by)
select given.country_code, given.kind::public.safety_contact_kind, given.position, given.label,
  given.phone_number, given.link, given.opening_hours, given.opening_hours_ro, given.confidence,
  date '2026-12-24', 'SAFETY, 24 Dec 2026'
from (values
  ('NO', 'emergency', 1, 'Politi 112', '112', 'https://www.ung.no/om/4649_Young_resident_in_Norway_and_in_need_of_help.html', null, null, 'High'),
  ('NO', 'emergency', 2, 'Ambulanse 113', '113', 'https://www.ung.no/om/4649_Young_resident_in_Norway_and_in_need_of_help.html', null, null, 'High'),
  ('NO', 'child_helpline', 1, 'Alarmtelefonen for barn og unge', '116 111', 'https://www.ung.no/alarmtelefonen-er-alltid-apen', '24/7', '24/7', 'High'),
  ('NO', 'csam_hotline', 1, 'Tips politiet (Kripos)', null, 'https://www.politiet.no/tjenester/tips-politiet/seksuell-utnyttelse-av-barn-pa-internett', '24/7', '24/7', 'High'),
  ('NO', 'crisis_youth', 1, 'Mental Helse Hjelpetelefonen', '116 123', 'https://www.helsenorge.no/en/psykisk-helse/do-you-need-someone-to-talk-to/', '24/7', '24/7', 'High')
) as given (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro,
  confidence)
where not exists (
  select 1 from public.safety_contacts as present where present.country_code = given.country_code
);

/* ---------- 3. Help, questions and the home page ---------- */

/**
 * pg_temp.add_translation: publishes, from today, the translation of one entry that has none yet. A
 * temporary function.
 * Inputs: the kind ('help_page', 'question' or 'home_page'), the entry's key, the language and the
 * content in the same fields as the English entry.
 * Returns nothing. It does nothing when the entry already has a version in that language, a draft
 * included, so what staff wrote stays.
 * Errors: none of its own; the checks on cms_versions refuse a wrong kind, key or language.
 */
create function pg_temp.add_translation(kind text, page_key text, page_language text, page_content jsonb)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select kind, page_key, null, page_language, page_content, 'published', public.romania_today(),
    clock_timestamp()
  where not exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = kind and versions.entry_key = page_key
      and versions.market_code is null and versions.language_code = page_language
  );
$$;

-- Help pages: key, title, section, whether it is legal wording, and the text in Markdown.
select pg_temp.add_translation('help_page', given.page_key, 'nb',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Kom i gang$w$, 'Begynn her', false,
   $w$## Kontoen

Bli med via e-post, Google, Microsoft eller Discord. Oppgi hele fødselsdatoen og velg et brukernavn. Et pseudonym kan du legge til senere.

## Skriv den første fortellingen

1. Åpne **Skriv** og velg **Ny fortelling**.
2. Fyll inn tittel, baksidetekst, kategori, språk og aldersgrense.
3. Skriv kapittel én. Utkastet lagres mens du skriver, og er privat til du publiserer.

## Les

Finn fortellinger etter kategori, popularitet eller dato i [Les](/discover). Følg en skribent for å få vite om nye kapitler.

## Trenger du noe annet?

Les [hvordan rapportering fungerer](/help/reporting-and-safety), eller [skriv til oss](/contact).$w$),
  ('how-to-block-someone', $w$Blokker noen$w$, 'Slik gjør du', false,
   $w$En blokkering gjelder med en gang, og den andre personen får ikke vite det.

## Blokker fra en profil

1. Åpne profilen til personen.
2. Under **Er noe galt her?** trykker du på **Blokker** med navnet til personen.
3. Trykk på **Blokker** igjen for å bekrefte.

## Blokker fra en samtale

Åpne samtalen i **Innboks**, åpne **Mer** og trykk på **Blokker**.

## Dette gjør en blokkering

- Dere ser ikke hverandres profiler, fortellinger eller kapitler.
- Ingen av dere kan følge den andre. Hvis dere følger hverandre, tar det slutt.
- Personen kan ikke sende deg meldinger.

## Opphev en blokkering

Trykk på **Opphev blokkeringen** på profilen til personen, eller åpne **Blokkerte kontoer** i [Innstillinger](/settings#privacy).

Bryter noen reglene? [Rapporter personen](/help/how-to-report-something) også, så en moderator kan gjøre noe med det.$w$),
  ('how-to-change-username-and-avatar', $w$Bytt brukernavn, pseudonym eller avatar$w$, 'Slik gjør du', false,
   $w$Dette finner du i [Innstillinger](/settings#profile), under **Profil**. Andre ser det, så du trenger aldri å bruke det virkelige navnet ditt.

## Brukernavn

Folk finner og nevner deg ved hjelp av brukernavnet. Det har 3 til 30 tegn og ingen mellomrom. Skriv et nytt og trykk på **Lagre**. Det kan byttes én gang hver 30. dag, og siden viser neste dato.

## Pseudonym

Et pseudonym er valgfritt. Det vises på fortellingene i stedet for brukernavnet. Hvis feltet er tomt, vises brukernavnet. Også pseudonymet kan byttes én gang hver 30. dag.

## Hvis et navn blir avvist

Navn med banneord og navn som ligner på navnet til teamet vårt, er sperret. Hvis vi tok feil, trykker du på **Be en moderator om å se på det**.

## Avatar

1. Finn **Avatar** og velg ansikt, hår, briller og farger, eller trykk på **Overrask meg**.
2. Trykk på **Lagre avataren**.

Avatarer er tegnet, så du trenger ikke å laste opp noe bilde. Vil du tilbake til initialene, trykker du på **Bruk initialer i stedet**. Velg sirkelen bak dem under **Farge på initialene**.

## Overskrift og biografi

Overskriften er én linje under navnet, på opptil 80 tegn. Biografien har plass til 300. Begge er offentlige, så la være å skrive adresse, skole og telefonnummer.$w$),
  ('how-to-choose-who-reads', $w$Velg hvem som leser en fortelling, fullfør den eller ta den ned$w$, 'Slik gjør du', false,
   $w$Skribenten bestemmer hvem som leser en fortelling, og kan ombestemme seg når som helst.

## Velg hvem som kan lese den

Åpne **Innstillinger for fortellingen** og finn **Hvem som kan lese den**.

- **Offentlig**: vises i Les, i søket, under emneord og på profilen.
- **Ikke listet**: bare de som har lenken, kan lese den.
- **Privat**: bare skribenten kan lese den, også når kapitler er publisert.

## Merk en fortelling som fullført

Når du publiserer det siste kapittelet, slår du på **Dette er det siste kapittelet**. Da vises fortellingen som **Fullført**. Vil du skrive mer, setter du **Status** tilbake til **Pågår** i **Innstillinger for fortellingen**.

## Ta ned et kapittel

Åpne menyen til kapittelet i **Administrer kapitler** og trykk på **Avpubliser**. Leserne kan ikke åpne det lenger. Kommentarene blir skjult, ikke slettet.

## Slett et kapittel

Trykk på **Slett** i den samme menyen. Kapittelet forsvinner for leserne med en gang. Det ligger under **Nylig slettet** i 30 dager, og **Gjenopprett** henter det tilbake. Etter det er det borte for godt.

## Slett en fortelling

1. Finn **Slett denne fortellingen** i **Innstillinger for fortellingen** og trykk på **Slett fortellingen**.
2. Skriv tittelen for å bekrefte.

Kapitlene, kommentarene og notatene forsvinner også. **Angre** virker i 30 dager. Vil du beholde en kopi, [laster du ned fortellingen](/help/how-to-download-data) først.$w$),
  ('how-to-class-space', $w$Bli med i eller led et klasserom$w$, 'Slik gjør du', false,
   $w$Et privat rom for én skoleklasse. Ingenting i det er offentlig, og det har verken annonser eller sponsorer.

## Bli med som elev

1. Åpne lenken fra læreren, eller åpne **Sammen** i toppmenyen og velg **Bli med i en klasse**.
2. Skriv **Klassekode**, koden du har fått av læreren. Du trenger ikke å skrive bindestrekene.
3. Trykk på **Finn klassen** og deretter på **Bli med i klassen**.

Er du ny her? Klassekoden er også en invitasjon. Bli med ved hjelp av den, så åpnes klassen så snart kontoen finnes.

## Led et klasserom som lærer

1. Åpne [Innstillinger](/settings) og finn **Lærermerke**. Bekreft en e-postadresse fra skolen, eller last opp et bevis på at du underviser. Vi kontrollerer beviset i løpet av omtrent to virkedager.
2. Lag klasserommet og en klassekode.
3. Del koden, eller skriv ut invitasjonsarket til klassen.

Læreren er moderator. Klassen deler fortellinger, har skrivekonkurranser og får diplomer.$w$),
  ('how-to-comments-and-reactions', $w$Kommentarer, likerklikk og reaksjoner$w$, 'Slik gjør du', false,
   $w$Fortell skribentene hva du syntes. Vær vennlig. Et menneske leser hver rapport.

## Lik et kapittel

Trykk på **Lik dette kapittelet** på slutten av kapittelet.

## Kommenter

1. Skriv i **Skriv en kommentar** under kapittelet.
2. Hvis du røper noe, krysser du av for **Skjul som spoiler**.
3. Trykk på **Publiser kommentaren**.

Vil du kommentere ett enkelt avsnitt, bruker du **Kommenter dette avsnittet** ved siden av det. Vil du svare noen, trykker du på **Svar** under kommentaren.

## Reager

Trykk på **Legg til en reaksjon** på en kommentar og velg en: Hjerte, Ild, Latter, Wow, Trist eller Stjerne. Trykk på den igjen for å ta den bort.

## For skribenter

I **Innstillinger for fortellingen** har **Hvem som kan kommentere** tre valg: **Alle**, **Bare følgere** eller **Ingen**. **Sett nye kommentarer på pause** stopper nye kommentarer en stund. Kommentarer som bryter reglene, kan [rapporteres](/help/how-to-report-something).$w$),
  ('how-to-covers-and-pictures', $w$Omslag og bilder$w$, 'Slik gjør du', false,
   $w$Hver fortelling har et omslag, og kapitler kan ha bilder. Et bilde vises så snart det er lastet opp.

## Velg et omslag

- **Automatisk omslag**: lages av tittelen. Du trenger ikke å gjøre noe.
- **Tegn et omslag**: velg en av bakgrunnene og deretter **Endre fargene** hvis du vil. Du trenger ingen rettigheter til bilder, og omslaget vises med en gang.
- **Last opp et bilde**: lagre fortellingen først, og last deretter opp bildet i **Innstillinger for fortellingen**.
- **Canva**: koble til en Canva-konto i **Innstillinger for fortellingen** og lag omslaget der. Trykk på Return i Canva for å hente omslaget tilbake.

Du kan bytte omslag når som helst i **Innstillinger for fortellingen**.

## Endre hvordan tittelen ser ut

Under **Utseende** velger du **Etikett**, **Stor tittel**, **Forbokstav**, **Bilde** eller **Eget**. **Eget** viser bildet du har lastet opp, uten tittel på. Trykk på **Bruk det automatiske omslaget** for å gå tilbake.

## Legg til et bilde i et kapittel

1. Sett markøren der bildet skal stå i kapittelet.
2. Trykk på **Sett inn**, velg **Bilde** og velg filen.
3. Skriv alt-teksten (må fylles ut): en kort beskrivelse for lesere som ikke kan se bildet.

## Dette er tillatt

- Steder, ting, tegninger og design.
- Aldri et bilde av en virkelig person.
- Bare bilder du har laget selv eller har rett til å bruke.

## Når et bilde bryter reglene

Trykk på **Rapporter**, så ser en moderator på bildet samme dag. Et bilde som bryter reglene, blir skjult eller fjernet, og den som lastet det opp, får vite hvorfor.$w$),
  ('how-to-delete-account', $w$Slett kontoen$w$, 'Slik gjør du', false,
   $w$Du kan slette kontoen når som helst, på nettstedet.

## Før du begynner

Fortellinger, kapitler, utkast, kommentarer og meldinger blir slettet sammen med kontoen. Vil du beholde dem, [laster du ned data og fortellinger](/help/how-to-download-data) først.

## Slett den

1. Åpne [Innstillinger](/settings#delete-account) og finn **Slett kontoen**.
2. Trykk på **Slett kontoen**.
3. **Logg inn på nytt for å bekrefte**, så ingen andre kan gjøre det på en enhet der du fortsatt er logget inn.
4. Skriv brukernavnet for å bekrefte.
5. Trykk på **Slett om 14 dager**.

Kontoen stenges med en gang, og ingen kan se profilen. Vi sletter den for godt 14 dager senere.

## Har du ombestemt deg?

Logg inn i løpet av de 14 dagene og velg **Behold kontoen**. Etter det kan ikke kontoen hentes tilbake.

Innlegg i forumene blir liggende under «Slettet konto», så samtalene fortsatt gir mening. Slett et innlegg først hvis det også skal bort.$w$),
  ('how-to-download-data', $w$Last ned data og fortellinger$w$, 'Slik gjør du', false,
   $w$Ta med deg alt, når som helst.

## Last ned alt

1. Åpne [Innstillinger](/settings#download-my-data) og finn **Last ned dataene**.
2. Trykk på **Be om dataene** og la fanen være åpen. Et varsel sier fra når filen er klar.
3. Trykk på **Last ned ZIP** mens du er logget inn.

ZIP-filen har hver fortelling som Word-fil og PDF, og en datafil (JSON) som andre apper kan lese. I den ligger kapitler og utkast, kommentarer, meldingene du har sendt, hyllene i biblioteket, kontoen og innstillingene.

## Last ned én fortelling

Under **Last ned fortellingene** i [Innstillinger](/settings#download-my-stories) velger du en fortelling, deretter **Word**, **PDF** eller **Begge**, og trykker på **Hent filene**. Fullførte fortellinger kan også bli en EPUB for lesebrett.

Lenken til nedlastingen virker i sju dager, og bare når du er logget inn. Du kan lage en ny kopi når som helst.$w$),
  ('how-to-follow-writers', $w$Følg skribenter og fortellinger$w$, 'Slik gjør du', false,
   $w$Følg en skribent eller en fortelling for å få vite om nye kapitler.

## Følg en skribent

1. Åpne profilen ved å trykke på navnet til skribenten på en fortelling eller en kommentar.
2. Trykk på **Følg**. Nå står det **Følger** på knappen.
3. Nye kapitler gir deg et varsel. Trykk på **Følger** igjen for å slutte å følge.

## Følg en fortelling

1. Åpne siden til fortellingen.
2. Trykk på **Følg fortellingen** for å få vite om nye kapitler i bare den.

## Varsler

Nye kapitler vises i **Innboks**. Velg hvilke som også skal komme på e-post, under **Varsler** i [Innstillinger](/settings#notifications).$w$),
  ('how-to-forums-and-spaces', $w$Forum og rom$w$, 'Slik gjør du', false,
   $w$I forumene snakker vi om å skrive og lese. Rom er mindre grupper som medlemmer starter.

## Start en tråd

1. Åpne **Sammen** i toppmenyen, deretter **Forum**, og velg et forum.
2. Velg **Ny tråd**, gi den en tittel og skriv det første innlegget.
3. Trykk på **Publiser tråden**.

Svar i en tråd med **Svar** nederst.

## Bli med i et rom

Åpne et rom og trykk på **Bli med i rommet**. Noen rom slipper deg inn med en gang. I andre må eieren godkjenne deg.

## Lag et rom

1. Åpne **Sammen**, deretter **Rom**, og velg **Lag et rom**.
2. Gi det et navn, en beskrivelse og regler hvis du vil. Velg hvem som kan lese, hvem som kan skrive innlegg, og hvordan folk blir med.
3. Trykk på **Lag rommet**. Som eier kan du velge moderatorer som hjelper til.

Rom holder aldersgruppene fra hverandre. Et rom som er startet av noen under 16 år, tar bare inn folk under 16. Et rom som er startet av noen som er 16 eller eldre, tar bare inn folk som er 16 eller eldre.$w$),
  ('how-to-log-in', $w$Logg inn og få tilgang til kontoen igjen$w$, 'Slik gjør du', false,
   $w$Du kan logge inn på flere måter, så du mister aldri kontoen selv om du mister passordet.

## Logg inn uten passord

1. Åpne [Logg inn](/sign-in) og skriv e-postadressen som hører til kontoen.
2. Trykk på **Send meg en lenke** eller **Send meg en kode**.
3. Åpne lenken, eller skriv koden på 6 sifre. Begge virker i en time.

Har det ikke kommet noe? Se i søppelposten eller under reklame, og send den på nytt.

## Lag et nytt passord

1. Trykk på **Har du glemt passordet?** på innloggingssiden.
2. Skriv e-postadressen og trykk på **Send lenken**.
3. Åpne lenken og velg et nytt passord. Lenken virker én gang, i en time.

Et nytt passord logger ut alle andre enheter.

## Logg inn med Google, Microsoft eller Discord

Trykk på knappen med det navnet på innloggingssiden. Vil du koble en av dem til en konto, åpner du [Innstillinger](/settings#ways-to-log-in) og finner **Måter å logge inn på**.

## Bruk en passnøkkel

Med en passnøkkel åpner du kontoen med fingeravtrykket, ansiktet eller PIN-koden til enheten. Legg til en under **Måter å logge inn på** med **Legg til en passnøkkel**. Neste gang trykker du på **Bruk en passnøkkel**.

## For mange feil forsøk

Innloggingen settes på pause i noen minutter. Siden sier når du kan prøve igjen. Du kan lage et nytt passord med en gang.

## Noen andre er logget inn

Åpne **Enheter som er logget inn** i [Innstillinger](/settings#account), logg ut enheten du ikke kjenner igjen, og bytt passord.

Kommer du fortsatt ikke inn? [Skriv til oss](/contact).$w$),
  ('how-to-messages', $w$Meldinger$w$, 'Slik gjør du', false,
   $w$Private meldinger er mellom to personer. Moderatorene leser dem bare når en av de to rapporterer en melding.

## Start en samtale

1. Åpne **Innboks** og trykk på **Ny samtale**.
2. Velg en person fra listen. Den viser dem du følger, og som kan få meldinger.
3. Vil du skrive til noen andre, åpner du profilen deres og trykker på **Melding**.

## Meldingsforespørsler

Den første meldingen fra noen du ikke følger, havner under **Forespørsler**. Personen kan ikke sende mer før du trykker på **Godta forespørselen**. **Slett forespørselen** fjerner den uten at personen får vite det. **Nei takk** sender et kort, vennlig svar, og personen kan ikke spørre igjen på 30 dager.

## Hvem som kan sende deg meldinger

Velg det under **Hvem kan sende deg meldinger** i [Innstillinger](/settings#messages). Voksne begynner med **Alle**, og medlemmer under 18 begynner med **Folk du følger**.

- Voksne kan aldri sende meldinger til noen under 16 år.
- Hvis du er 16 eller 17, er meldinger fra voksne av til du selv slår dem på.

## Er noe galt?

Åpne **Mer** i samtalen for å blokkere eller rapportere. Les mer i [Blokker noen](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Aldersgrenser og merking$w$, 'Slik gjør du', false,
   $w$Aldersgrensen sier hvem en fortelling er for. Ingen ser en fortelling med høyere aldersgrense enn sin egen alder.

## De tre aldersgrensene

- **For alle**: for alle som er gamle nok til å bli med, og fin å bruke i klassen. Kan inneholde mild vold og fare, noe banning, romantikk uten seksuelle detaljer, triste eller skumle temaer.
- **Unge voksne**: for lesere som er 16 år eller eldre. Kan inneholde grov banning, mer intens vold, sex som nevnes, men ikke skildres, narkotika og alkohol. Kan også inneholde selvskading som er behandlet med omtanke, med en innholdsmerknad der det trengs.
- **Voksne**: for lesere som er 18 år eller eldre. Kan inneholde detaljert sex mellom voksne, grafisk vold og sjangeren Erotikk, som alltid gir aldersgrensen Voksne.

Skribenter under 16 år kan bare velge For alle. Skribenter under 18 år kan velge For alle eller Unge voksne.

## Velg aldersgrense

1. Finn **Merking** når du starter en fortelling, eller senere i **Innstillinger for fortellingen**.
2. Velg **Aldersgrense**.
3. For Unge voksne og Voksne krysser du av for alle grunnene som passer, for eksempel grovt språk eller mørke temaer. Leserne ser grunnene før de begynner å lese.

## Annen merking

- **Fanfiksjon** og **Parodi**, når fortellingen bygger på noe andre har laget.
- **Handler om overgrep, mishandling eller tvang**: krever aldersgrensen Unge voksne eller Voksne og en innholdsmerknad.
- **Innholdsmerknad**: noen få ord fra deg om hva fortellingen inneholder.
- **Har du brukt KI?**: si om KI har hjulpet til, og hvordan.

Hvis en moderator mener at en aldersgrense er feil, kan de endre den og fortelle deg hvorfor. De endrer aldri ordene i fortellingen.$w$),
  ('how-to-reading-settings', $w$Leseinnstillinger$w$, 'Slik gjør du', false,
   $w$Gjør kapitlene lettere å lese. Valgene gjelder i alle kapitler og på alle enheter.

## Endre dem

1. Åpne et kapittel.
2. Trykk på **Leseinnstillinger** (knappen **Aa**).
3. Endre det du vil. Kapittelet forandrer seg med en gang, og valgene lagres av seg selv.

## Dette kan du endre

- **Skrift**: Literata, Inter, OpenDyslexic eller Atkinson.
- **Tekststørrelse**: større eller mindre, eller **Bruk størrelsen fra enheten**.
- **Linjeavstand**: Tett, Normal eller Luftig.
- **Linjebredde**: Smal, Middels eller Bred.
- **Papir**: Hvitt, Sepia, Grått eller Svart. **Natt etter klokka** bytter til natt mellom to klokkeslett du velger.
- **Tid igjen**: vis hvor mange minutter som er igjen av kapittelet, på linjen øverst eller på siden.
- **Leselinjal**: et felt som følger linjen du leser.

Knappen for dag og natt nederst på siden endrer resten av nettstedet.$w$),
  ('how-to-report-something', $w$Rapporter noe$w$, 'Slik gjør du', false,
   $w$Rapporter alt som bryter reglene eller loven. En moderator leser hver rapport.

## Rapporter i appen

1. Finn knappen **Rapporter** ved siden av fortellingen, kapittelet, kommentaren, profilen, bildet, meldingen, tråden, innlegget eller rommet.
2. Under **Hvorfor?** velger du den grunnen som passer best.
3. Skriv noen ord under **Er det noe mer? (valgfritt)** hvis det hjelper.
4. Trykk på **Send rapporten**.

Personen du rapporterer, får ikke vite hvem som rapporterte.

## Uten konto

Alle kan bruke det [åpne rapportskjemaet](/report). Myndigheter sender pålegg om fjerning med det samme skjemaet.

## Hva som skjer videre

En moderator tar en avgjørelse og sier fra til deg. Følg alle rapportene i [Rapporter og avgjørelser](/my-reports). [Rapportering og trygghet](/help/reporting-and-safety) forklarer avgjørelser og klager.

Er noen i fare akkurat nå? Ring nødnummeret der du er. I Norge er det 113 for ambulanse, 112 for politi og 110 for brann.$w$),
  ('how-to-run-class-competitions', $w$Klassekonkurranser, poeng og diplomer$w$, 'Slik gjør du', false,
   $w$Disse verktøyene fungerer i et [klasserom](/help/how-to-class-space). Bare læreren i klassen kan starte og lede dem.

## Hold en konkurranse

1. Velg **Trinn** i klasseinnstillingene. Vg1 til Vg3 er trinn 11 til 13.
2. Trykk på **Start en klassekonkurranse** på siden til klassen.
3. Gi den et navn, datoer og 1 til 6 kriterier, og trykk på **Åpne konkurransen**.
4. Når den er slutt, trykker du på **Vurder bidragene** og gir poeng til hvert av dem.
5. Velg én Vinner og eventuelle Finalister, og trykk på **Publiser resultatene**. Etter det kan ikke resultatene endres.

Læreren velger alltid vinneren. Appen gjør det aldri. Under 8. trinn er det ingen Vinner eller Finalist, og alle elever som er med, er Deltakere.

## Bli med i en konkurranse som elev

Åpne siden til klassen og trykk på **Bli med i konkurransen**. Det er frivillig å være med, og du kan trekke deg til den stenger. Kriteriene står på det samme kortet fra starten av.

## Gi klassepoeng

Klassepoeng er av til læreren slår dem på. Da får hver elev poeng hver uke som de kan gi til kapitler av klassekamerater.

1. Les kapittelet til en klassekamerat helt til slutten.
2. Velg poeng, skriv en kort beskjed hvis du vil, og trykk på **Gi poeng**.

Skribenten ser poengene og beskjeden, men aldri hvem de kom fra. Bare læreren ser summene, og det er ingen rangering. Poeng som ikke er gitt innen søndag kl. 23.59, rumensk tid, går tapt.

## Signer diplomer

Når resultatene er publisert, trykker du på **Utsted diplomer**, sjekker listen og trykker på **Godkjenn og signer**. Navnet til læreren skrives på hvert diplom.

Diplomene viser pseudonymet, eller brukernavnet hvis eleven ikke har noe pseudonym. Vil du ha papirkopier med virkelige navn, bruker du **Eksporter med virkelige navn**. Navnene havner bare i PDF-ene, og vi lagrer dem aldri.

## Finn eller kontroller et diplom

Elevene finner sine i [Innstillinger](/settings), under **Diplomer**. Hvert diplom viser en nettadresse og en kode. Alle kan åpne adressen og skrive koden for å se om diplomet er ekte.$w$),
  ('how-to-schedule-chapters', $w$Planlegg kapitler$w$, 'Slik gjør du', false,
   $w$Skriv på forhånd og la kapitlene publiseres av seg selv, på dagen og klokkeslettet du velger.

## Planlegg et kapittel

1. Åpne kapittelet i redigeringen.
2. Trykk på **Publiser kapittelet**. Under **Når det skal publiseres** velger du **Senere**.
3. Velg dato og klokkeslett. Klokkeslettet følger tiden på denne enheten, og kapittelet publiseres innen 5 minutter etter det.
4. Trykk på **Planlegg kapittelet**.

**Administrer kapitler** viser det som **Planlagt**, med tidspunktet det publiseres. Du kan planlegge opptil et år fram i tid.

## Endre eller avbryt

Åpne kapittelet, velg et nytt tidspunkt og planlegg på nytt, eller trykk på **Avbryt planlagt publisering** for å beholde det som utkast.

## Endre rekkefølgen

I **Administrer kapitler** drar du et kapittel i håndtaket eller trykker på **Tidligere** eller **Senere**. Kapittelnumrene følger rekkefølgen. Når du flytter et publisert kapittel, blir du spurt først, for leserne ser de nye numrene med en gang.$w$),
  ('how-to-start-a-story', $w$Start en fortelling og publiser et kapittel$w$, 'Slik gjør du', false,
   $w$En fortelling begynner som et privat utkast. Den er skjult til et kapittel er publisert.

## Start fortellingen

1. Åpne [Skriv](/write) og velg **Ny fortelling**. Skjemaet har korte steg, og **Neste** åpner det neste.
2. Gi den en tittel og en baksidetekst: noen få linjer som leserne ser før de åpner den.
3. Velg språket i fortellingen, en kategori og eventuelt noen emneord.
4. Velg en aldersgrense. [Aldersgrenser og merking](/help/how-to-ratings-and-labels) forklarer hver av dem.
5. Velg et omslag, eller behold det automatiske. [Omslag og bilder](/help/how-to-covers-and-pictures) viser valgene.
6. Velg hvem som kan lese den: **Offentlig**, **Ikke listet** (bare de som har lenken) eller **Privat**.
7. Trykk på **Opprett og skriv kapittel én**.

## Skriv og publiser kapittel én

1. Skriv kapittelet. Utkastet lagres mens du skriver. Vent til det står «Lagret» før du går.
2. Trykk på **Publiser kapittelet**, behold **Nå** og bekreft.
3. Nå kan leserne se en offentlig fortelling. Følgerne får et varsel når **Si fra til følgerne** er på.

## Legg til flere kapitler

Åpne **Administrer kapitler** for fortellingen fra [Skriv](/write) og velg **Nytt kapittel**. Vil du publisere senere, kan du lese [Planlegg kapitler](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Planlegg en fortelling med Story Atlas$w$, 'Slik gjør du', false,
   $w$Story Atlas holder planen for hver fortelling ved siden av kapitlene. Bare du ser den.

## Åpne det

1. Åpne [Skriv](/write).
2. Trykk på **Story Atlas** øverst og velg fortellingen.
3. Velg en del fra listen og begynn å fylle ut. Det lagres mens du skriver.

## Delene

- **Kort oversikt**: hva fortellingen handler om, hvor lang den skal bli, og hvor langt du har kommet.
- **Karakterer**: alle i fortellingen, med notater og bilder.
- **Relasjoner**: hvordan karakterene hører sammen, som liste, kart eller slektstre. Legg til en relasjon på én karakter, så vises den på begge.
- **Fortellingens verden**: steder, gjenstander, grupper og regler.
- **Handling**: planen for kapitlene, i rekkefølge.
- **Ideer**: notater du kan komme tilbake til.
- **Markedsføring**: presentasjonen, en baksidetekst og notater om lanseringen.
- **Lesere**: hva leserne kan se.

Planen er privat til du slår på en del under **Lesere**. Da vises den delen sammen med den publiserte fortellingen. Planen for en fortelling følger med når du [laster ned dataene dine](/help/how-to-download-data).$w$),
  ('how-to-use-the-library', $w$Samle fortellinger i biblioteket$w$, 'Slik gjør du', false,
   $w$Biblioteket tar vare på fortellingene du leser, og stedet der du stoppet.

## Lagre en fortelling

1. Åpne siden til fortellingen og trykk på **Legg i biblioteket**.
2. Under **Bibliotek** velger du **Lagret til senere**.

Nå står det **I biblioteket** på knappen.

## Finn den igjen

Åpne **Bibliotek** i toppmenyen. Der er det fire faner:

- **Hyller**: bokhyllene du lager.
- **Leselister**: fortellinger sortert i **Leser nå**, **Lagret** og **Lest ferdig**.
- **Følger**: skribentene, fortellingene, sjangrene og emneordene du følger.
- **Historikk**: fortellingene du har begynt på. Trykk på **Fortsett** for å lese videre fra det samme stedet.

En fortelling du åpner, legges av seg selv under **Leser nå**. En du leser til slutten, legges under **Lest ferdig**.

## Lag en bokhylle

En bokhylle samler fortellinger som hører sammen.

1. Trykk på **Legg i biblioteket** på siden til en fortelling og deretter på **Ny bokhylle**.
2. Skriv et navn og trykk på **Lag bokhylle**. Fortellingen havner på hylla.

Vil du legge til en fortelling til, åpner du siden til den, trykker på den samme knappen og velger bokhylla.

## Velg hvem som ser en bokhylle

En ny bokhylle er privat. Åpne den og finn **Hvem ser den**. **Bare du** holder den privat. **Alle som har lenken** viser navnet på hylla, fortellingene og brukernavnet ditt, og hylla vises på profilen din.

Bokhyller er private til du fyller 18. Fra 18 år velger du hvilke andre kan se.

## Gi en bokhylle nytt navn eller slett den

Åpne bokhylla og trykk på **Endre navn** eller **Slett bokhylla**. Fortellingene blir ikke slettet når du sletter hylla.

## Sett et lesemål

Trykk på **Sett et mål** i **Hyller** og velg hvor mange fortellinger du vil lese hver måned. En fortelling teller når den havner under **Lest ferdig**. Bare du ser målet.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Skriv dikt, skuespill og oversettelser$w$, 'Slik gjør du', false,
   $w$Hvert kapittel har et oppsett. Det bestemmer hvordan teksten ser ut for leserne.

## Velg oppsett

Åpne et kapittel i redigeringen. Under **Oppsett** velger du **Prosa**, **Skuespill** eller **Dikt**.

## Skriv et dikt

- Trykk på Enter for en ny linje og to ganger på Enter for en ny strofe.
- Trykk på Tab for å rykke inn en linje.
- Under **Dette diktet** velger du venstrestilt eller midtstilt og slår på **Linjenumre** hvis leserne trenger dem.

Velg kategorien **Poesi** når du starter en fortelling, så blir den en diktsamling. Et dikt kan ha en høyere aldersgrense enn samlingen, men aldri en lavere.

## Skriv et skuespill

1. Skriv navnet på en rollefigur og trykk på Enter. Den neste linjen er det personen sier.
2. Trykk på Enter igjen for det neste navnet.
3. Begynn en linje med ( for en sceneanvisning.

Under **Personer** trykker du på **Legg til en person** for å føre opp rollefigurene. Leserne ser personlisten på siden til fortellingen.

## Oversett en fortelling

Bare skribenten kan legge til en oversettelse. For å oversette trenger du et nettbrett eller en datamaskin, for originalen står ved siden av oversettelsen.

1. Åpne innstillingene for fortellingen og finn **Språk og klasse**. Trykk på **Administrer språk**.
2. Under **Legg til et språk** velger du språket, skriver tittelen og trykker på **Legg til språket**.
3. Trykk på **Oversett** ved siden av et kapittel og skriv.
4. Trykk på **Publiser på** og språket. Originalkapittelet må være publisert først.

Leserne kan bytte språk fra alle kapitler. Likerklikk og lesninger fra alle språk legges sammen på én fortelling. Et kapittel uten oversettelse har en lenke til originalen.$w$),
  ('inbox-and-notifications', $w$Bruk innboksen og velg varsler$w$, 'Slik gjør du', false,
   $w$Innboksen samler samtaler og notater på ett sted. Et tall ved siden av **Innboks** i toppmenyen viser hvor mange som er nye.

## Finn det du trenger

- **Alt**: samtaler og notater sammen.
- **Meldinger**: private samtaler.
- **Notater**: svar, kommentarer, nye kapitler, nye følgere og avgjørelser fra moderatorene.
- **Forespørsler**: første melding fra folk du ikke følger.

Trykk på **Merk alt som lest** i **Notater** når du har sett dem.

## Svar på en kommentar

Åpne notatet, skriv under det og trykk på **Svar**. Svaret havner ved kapittelet, der andre lesere ser det. Det er ikke en privat melding.

## Svar på en forespørsel

Trykk på **Godta**, **Avslå** eller **Blokker**. Personen får ikke vite at du har avslått.

## Velg hvilke e-poster du vil ha

Åpne [Innstillinger](/settings#notifications) og finn **Varsler**. For hver type velger du **Med en gang**, **Samlet én gang om dagen** eller **Av**. Den daglige e-posten kommer om morgenen, og bare når noe har skjedd. Selv om du slår av en e-post, kommer notatet fortsatt i innboksen.

E-poster om kontoen, sikkerhet og endringer i vilkårene blir alltid sendt.

## E-poster om meldinger

Åpne **Personvern og sikkerhet** i [Innstillinger](/settings#messages) og finn **E-poster om meldinger**. E-postene sier hvem som har skrevet, aldri hva de har skrevet.

I stille timer venter de til morgenen. For deg under 18 er stille timer alltid på, fra kl. 22.00 til 07.00, rumensk tid.$w$),
  ('join-as-a-teenager', $w$Bli med som tenåring$w$, 'Begynn her', true,
   $w$Hvert land har en alder der man selv kan samtykke til hvordan opplysningene blir brukt. Medlemmer som er yngre enn det, trenger et ja fra en forelder eller foresatt før de kan publisere noe. I Romania er alderen 16 år. «Aldersgrenser i hvert land», under [Vilkår](/legal/terms), viser de andre landene.

## Hvorfor vi spør om fødselsdatoen

Den bestemmer hvilke fortellinger du ser, og hvilke beskyttelser som er på. Ingen andre medlemmer ser den. Datoen må være sann. Hvis vi er i tvil, ber vi først om bevis. Hvis datoen er falsk, stenger vi kontoen.

## Spør en forelder eller foresatt

1. Skriv e-postadressen deres og trykk på **Send e-posten**.
2. De åpner lenken og svarer.
3. Når de har sagt ja, kan du publisere, kommentere, skrive innlegg og sende meldinger.

Du kan lese mens du venter. Hvis de sier nei eller ikke svarer innen 14 dager, blir kontoen og dataene i den slettet. En forelder eller foresatt kan trekke tilbake samtykket når som helst, og da kan kontoen bare brukes til å lese.

## Alderskontrollen i Storbritannia, Australia og Brasil

Loven der krever en alderskontroll. Didit anslår alderen ut fra en selfie, og vi får aldri bildet. Til kontrollen er godkjent, kan du bare lese. Uten godkjent kontroll eller aldersbevis blir kontoen slettet etter 14 dager.

## Når kontrollen ikke stemmer

Vi stenger aldri en konto bare på grunn av anslaget fra en selfie. Trykk på **Send bevis** og send ett dokument som viser fødselsdatoen. Vis hele dokumentet, uten å dekke til noe. Har du ikke legitimasjon? En forelder eller foresatt kan sende sin egen sammen med fødselsattesten. Et menneske kontrollerer det, vanligvis innen 2 virkedager. Filen blir slettet etter avgjørelsen, senest innen 30 dager.

## Fødselsdatoen er feil

[Skriv til oss](/contact). Medlemmer kan ikke endre den selv. Vi retter den når vi er sikre på at den nye datoen stemmer.

## Beskyttelse for deg under 18

- Voksne kan aldri sende meldinger til noen under 16 år.
- Hvis du er 16 eller 17, er meldinger fra voksne av til du selv slår dem på.
- Fortellinger med høyere aldersgrense enn alderen din er skjult.
- Bare medlemmer som har fylt 18, kan publisere fortellinger for voksne.$w$),
  ('night-mode-and-contrast', $w$Nattmodus, høy kontrast og mindre bevegelse$w$, 'Slik gjør du', false,
   $w$Disse valgene endrer hvordan hele nettstedet ser ut. De lagres på kontoen, så de følger med til alle enhetene dine.

## Slå på nattmodus

Trykk på **Natt** nederst på siden. På den samme knappen står det **Dag** når du vil tilbake.

Vil du ha flere valg, åpner du [Innstillinger](/settings#reading) og deretter **Lesing og utseende**. Under **Modus** velger du **Lys**, **Natt** eller **Følg enheten**.

## Gjør teksten lettere å se

Slå på **Høy kontrast** på det samme stedet. Sidene blir helt hvite, eller svarte om natten, med mørkere tekst og kanter om dagen.

## Stopp animasjoner

Slå på **Mindre bevegelse**. Animasjonene stopper, og sidene skifter med en gang.

## Hvis en bryter ikke går av

Telefonen eller datamaskinen ber allerede om mer kontrast eller mindre bevegelse, og nettstedet følger den. Du endrer det i innstillingene på enheten.

Vil du endre skrift og tekststørrelse i kapitlene, kan du lese [Leseinnstillinger](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Abonnementer og gratis Pro$w$, 'Slik gjør du', false,
   $w$Det finnes tre abonnementer: Gratis, Pro og Premium. Betalingen har ikke startet, så alle medlemmer bruker funksjonene i Premium gratis.

## Se abonnementet på kontoen

Åpne [Innstillinger](/settings#plan) og finn **Abonnement**. Der står det hvilket abonnement kontoen har, hvorfor, og hvilken dato det tar slutt.

## Hvem som får Pro gratis

- De som blir med via en invitasjon, får Pro gratis i 24 måneder.
- Alle som blir med senest 31. januar 2027, får det gratis i 12 måneder.

Pro legges til når kontoen lages, så det er ingen kode å skrive.

## Sammenlign abonnementene

[Siden om abonnementer](/c/plans) viser hva hvert abonnement har.

## Hva som skjer med det du allerede har laget

Fortellinger og planer du har skrevet, blir værende og kan fortsatt redigeres, også når de går over en grense i abonnementet Gratis.$w$),
  ('reporting-and-safety', $w$Rapportering og trygghet$w$, 'Trygghet', true,
   $w$## Rapporter noe

Alle fortellinger, kapitler, kommentarer og profiler har knappen **Rapporter**. Velg hva som er galt, skriv noen ord hvis du vil, og send. En moderator leser hver rapport.

Du kan også [rapportere noe uten konto](/report). Myndigheter sender pålegg om fjerning med det samme skjemaet.

## Hva som skjer videre

En moderator bestemmer hva som skjer, og forteller deg hvorfor. Hvis vi skjuler eller fjerner noe, får den som la det ut, en begrunnelse og kan klage. Du kan følge rapportene dine i [Rapporter og avgjørelser](/my-reports).

## Hvis du er i fare

Hvis du eller noen andre er i fare akkurat nå, ring nødnummeret der du er. I Norge er det 113 for ambulanse, 112 for politi og 110 for brann.$w$),
  ('rules-walkthrough-1-kindness', $w$Vær vennlig$w$, 'Regler', true,
   $w$Hver fortelling her er skrevet av et virkelig menneske. Si hva som fungerte for deg, og hva som ikke gjorde det. Snakk om teksten, aldri om skribenten.

Ingen fornærmelser, trusler eller gruppeangrep på én person. Ville du ikke sagt det ansikt til ansikt, så la være å publisere det.$w$),
  ('rules-walkthrough-2-privacy', $w$Hold personlige opplysninger private$w$, 'Regler', true,
   $w$Ikke del telefonnummeret ditt, e-postadressen, hjemmeadressen eller skolen din, og ikke be andre om deres.

Hvis noen vil flytte samtalen et annet sted eller møtes, si det til en voksen du stoler på, og rapporter det.$w$),
  ('rules-walkthrough-3-ratings', $w$Aldersgrenser holder fortellingene på rett plass$w$, 'Regler', true,
   $w$Hver fortelling har en aldersgrense: For alle, Unge voksne eller Voksne. Du ser bare fortellinger som passer for din alder.

Velg den aldersgrensen som stemmer, når du skriver. Hvis en fortelling ser ut til å ha feil aldersgrense, rapporter den.$w$),
  ('rules-walkthrough-4-report', $w$Rapporter eller blokker når noe føles galt$w$, 'Regler', true,
   $w$Alle fortellinger, kommentarer, innlegg, meldinger og profiler har **Rapporter**. Moderatorene leser hver rapport, og personen du rapporterer, får ikke vite hvem som sendte den.

**Blokker** betyr at dere ikke ser hverandres fortellinger, og at personen ikke kan finne profilen din, følge deg eller sende deg meldinger. Personen får ikke vite det.$w$),
  ('warnings-limits-and-appeals', $w$Advarsler, begrensninger og klager$w$, 'Trygghet', true,
   $w$Når noe bryter reglene, bestemmer et menneske i teamet vårt hva som skjer. Vi forteller deg hvorfor, og du kan klage. Vi venter med å fortelle det bare når loven krever det, for eksempel under en politietterforskning.

## Se en avgjørelse

Åpne [Rapporter og avgjørelser](/my-reports). Hver avgjørelse sier hva vi har gjort, hvorfor, hvilken regel det gjelder, og hvordan vi oppdaget det.

## Hva en anmerkning gjør

For de fleste regler gir vi vanligvis en advarsel først. Hvert regelbrudd gir en anmerkning, og den blir stående på kontoen i 12 måneder.

1. **Første anmerkning**: en advarsel, og vi forklarer hva du må endre.
2. **Andre anmerkning**: en advarsel og en begrensning i 7 dager, for eksempel ingen kommentarer eller meldinger.
3. **Tredje anmerkning**: en advarsel, og kontoen er midlertidig stengt i 30 dager. Du kan fortsatt logge inn, lese, klage og laste ned dataene dine. Du kan ikke skrive innlegg, kommentarer eller meldinger.
4. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd. Du har ikke lov til å åpne en ny så lenge utestengelsen varer.

Ved et alvorlig regelbrudd kan vi hoppe over steg.

## Når en konto stenges med en gang

Ethvert regelbrudd kan føre til at en konto blir stengt uten advarsel. Brudd på loven eller sikkerhetsreglene gjør det alltid. Eksempler er å skade et barn, reelle trusler, en falsk fødselsdato og å omgå en alderskontroll. Hele listen står i [Retningslinjer for fellesskapet](/legal/guidelines).

## Klag på en avgjørelse

Det er gratis å klage. Du har seks måneder på deg fra avgjørelsen.

1. Åpne [Rapporter og avgjørelser](/my-reports) og finn avgjørelsen.
2. Trykk på **Klag på denne avgjørelsen**.
3. Skriv hvorfor avgjørelsen er feil, og trykk på **Send klagen**.

Når det er mulig, ser en annen moderator på den. Vi skriver til deg med resultatet og begrunnelsen. Hvis vi tok feil, omgjør vi avgjørelsen med en gang.

Hvis du ikke kan logge inn, [skriv til oss](/contact).

Hvis du har rapportert noe og er uenig i svaret vårt, kan du også klage. [Skriv til oss](/contact) innen seks måneder.

## Dette gjør vi aldri

Teamet vårt endrer aldri ordene dine og skriver aldri en ny tittel for deg.$w$),
  ('writers-rights', $w$Rettighetene til skribentene$w$, 'Rettigheter', false,
   $w$Fortellingene tilhører dem som skriver dem. Hele teksten står i [vilkårene](/legal/terms). Her er de korte svarene.

## Hvem eier det jeg skriver?

Det gjør du. Du beholder opphavsretten til fortellingene, diktene, essayene, kommentarene, innleggene og bildene dine. Du beholder også rettighetene dine som opphaver: å bli navngitt på den måten du velger, og at ingen endrer verket ditt på en måte som krenker det eller deg som skribent.

## Hva får dere lov til når jeg publiserer her?

Bare å vise verket til lesere, der du velger. Vi har ikke lov til å selge det, trykke det, oversette det, bruke det i reklamen vår utenfor appen eller gi det til noen andre. Hvis vi noen gang ønsker det, spør vi deg først, separat og skriftlig. Det finnes ett unntak: Hvis en fortelling blir rapportert og moderatorene våre ikke kan lese språket, kan vi la en maskin oversette den for dem, bare for at de skal kunne avgjøre rapporten. Vi bruker det ikke til å trene KI, og vi lar ingen andre gjøre det.

## Kan teamet endre ordene mine?

Nei, ikke engang hvis du ber om det. Hvis en del av en fortelling bryter loven eller reglene, kan en moderator skjule fortellingen eller klippe bort akkurat det avsnittet. Da står det «[Fjernet av moderatorene]» der, og moderatoren forteller deg hvorfor. Du kan [klage på avgjørelsen](/help/reporting-and-safety).

## Hvem bestemmer hvem som kan lese en fortelling?

Det gjør du. I **Innstillinger for fortellingen** velger du **Offentlig**, **Ikke listet** (bare de som har lenken) eller **Privat**.

## Kan jeg ta med meg fortellingene mine?

Ja, når som helst. [Last ned data og fortellinger](/help/how-to-download-data) gir deg hver fortelling som Word-fil og PDF.

## Kan jeg slette alt?

Ja. [Slett kontoen](/help/how-to-delete-account), så forsvinner fortellingene også. Innlegg i forumene blir liggende under «Slettet konto», så slett dem først hvis de også skal bort.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'nb',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$Hva er {{productName}}?$w$, 'home', false, 0,
   $w${{productName}} er et gratis nettsted der du kan lese og skrive fortellinger, dikt, skuespill og essay. Skribentene publiserer ett kapittel om gangen og beholder rettighetene til det de skriver. Leserne kommenterer enkeltlinjer, snakker i forumene og leser {{classicsCount}} klassikere i sin helhet uten konto. Lærere kan åpne et privat rom for en klasse.$w$),
  ('is-it-free', $w$Er {{productName}} gratis?$w$, 'both', false, 1,
   $w$Ja. Å lese, skrive og kommentere er gratis og fortsetter å være det. Bli med senest 31. januar 2027, så er Pro gratis i 12 måneder, eller i 24 med en invitasjonslenke.$w$),
  ('who-owns-my-story', $w$Hvem eier en fortelling?$w$, 'both', false, 2,
   $w$Skribenten eier fortellingen. Å publisere på {{productName}} gir bare {{productName}} tillatelse til å vise den, og tillatelsen opphører når skribenten sletter den. Skribenten kan publisere den samme fortellingen andre steder også. [Vilkår](/legal/terms)$w$),
  ('ai-training', $w$Blir fortellinger brukt til å trene KI?$w$, 'both', true, 3,
   $w$Nei. {{productName}} bruker aldri fortellinger til å trene KI og selger dem aldri. Nettstedet ber også KI-roboter om ikke å samle inn kapitler fra fortellingene, slik det står i vilkårene. [Vilkår](/legal/terms)$w$),
  ('who-can-join', $w$Hvem kan bli med?$w$, 'both', true, 4,
   $w$Alle som er gamle nok i landet sitt, kan bli med, og alderen varierer fra land til land. Noen yngre medlemmer trenger også et ja fra en forelder eller foresatt. I Storbritannia, Australia og Brasil kommer en alderskontroll i tillegg.$w$),
  ('age-check', $w$Hvordan kontrollerer dere alderen?$w$, 'both', true, 5,
   $w$Du oppgir hele fødselsdatoen når du blir med. Hvis datoen er falsk, stenger vi kontoen. I Storbritannia, Australia og Brasil kommer en alderskontroll i tillegg.$w$),
  ('keeping-safe', $w$Hvordan holder dere folk trygge?$w$, 'both', true, 6,
   $w$Et menneske leser hver rapport og forklarer avgjørelsen. Aldersgrenser skjuler fortellinger som leseren er for ung for. Voksne kan aldri sende meldinger til noen under 16 år.$w$),
  ('how-do-ads-work', $w$Er det annonser her?$w$, 'both', false, 7,
   $w$Akkurat nå er det ingen annonser. Hvis de kommer tilbake, blir de aldri tilpasset deg personlig og vises aldri i en fortelling eller en klasse.$w$),
  ('class-space', $w$Hva er et klasserom?$w$, 'both', false, 8,
   $w$Et klasserom er et privat rom for én skoleklasse. Elevene blir med ved hjelp av en kode fra læreren, og ingen utenfor klassen kan se det. Klasserom viser aldri annonser.$w$),
  ('read-without-account', $w$Kan jeg lese uten konto?$w$, 'both', false, 9,
   $w$Ja, delvis. Klassikerne kan leses i sin helhet. Andre fortellinger viser begynnelsen av hvert kapittel, og en gratis konto åpner resten. Da kan du også kommentere, følge og ha et bibliotek.$w$),
  ('pro-and-premium', $w$Hva gir Pro og Premium?$w$, 'both', false, 10,
   $w$Pro gir flere leselister, en lengre versjonshistorikk og fyldigere statistikk om fortellingene. Premium har ingen annonser og ingen grenser. Lesing uten nett kommer med appene. Til abonnementene starter, får alle medlemmer alle funksjonene i Premium gratis.

[Se abonnementene](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'nb', $w${
  "lede": "Skriv og publiser fortellinger, dikt og essay på nett, ett kapittel om gangen. Les andre skribenter og tusenvis av klassikere gratis.",
  "stay": {
    "note": "Denne linjen fikk meg til å stoppe opp.",
    "cards": [
      {
        "body": "{{classicsCount}} klassikere, fra Henrik Ibsen til Charles Dickens. Les dem uten konto.",
        "link": "Utforsk klassikerne",
        "title": "Les klassikere gratis"
      },
      {
        "body": "Regn med det uventede. Kommentarene fra leserne gjør den oppdiktede verdenen din litt bedre.",
        "link": "Slik fungerer kommentarene",
        "title": "Respons på én enkelt linje"
      },
      {
        "body": "Elevene får prøve seg på skrivehåndverket.",
        "link": "For lærere",
        "title": "Laget for klasser"
      }
    ],
    "answer": "Takk! Den var vanskeligst av alle å skrive.",
    "heading": "Dette får du, gratis"
  },
  "steps": {
    "items": [
      {
        "body": "Med Google, Microsoft, Discord eller en e-postadresse. Aldersgrensen varierer fra land til land.",
        "title": "Bli med gratis"
      },
      {
        "body": "Få fortellinger som passer.",
        "title": "Velg sjangre"
      },
      {
        "body": "Les ett, eller begynn på ditt eget. Publiser når du er klar.",
        "title": "Les eller skriv kapittel én"
      }
    ],
    "button": "Bli med gratis",
    "heading": "Kom i gang i 3 steg"
  },
  "search": {
    "title": "Les og skriv fortellinger og dikt på nett, gratis",
    "hidden": false,
    "description": "Les gratis fortellinger, dikt og klassikere på nett. Skriv en fortelling, publiser den kapittel for kapittel og snakk om den med leserne."
  },
  "closing": {
    "body": "Det gjør ikke noe om du ikke vet hvor du skal begynne. I skriveguidene, som er gratis, lærer du å begynne en fortelling, skrive dialog, avslutte et kapittel og gjøre teksten klar til publisering.",
    "heading": "Alle fortellinger er litt flokete i starten.",
    "primaryButton": "Begynn å skrive",
    "secondaryButton": "Les skriveguidene"
  },
  "eyebrow": "",
  "heroNote": "Gratis å lese og skrive.",
  "factsLine": "Kommentarer på hver linje · Ingen KI-trening på fortellinger · Gratis å bli med",
  "storyParts": {
    "lede": "Se hva {{productName}} kan gjøre.",
    "read": {
      "tab": "Les",
      "body": "Les hvor du enn er. Lag en konto i dag, så venter bokmerket på riktig side.",
      "link": "Begynn å lese",
      "heading": "Les gratis fortellinger på nett, kapittel for kapittel"
    },
    "write": {
      "tab": "Skriv",
      "body": "Ligger det en fortelling i notatappen? Gi den et omslag og publiser kapittel én. Eller del bestemors hemmelige oppskrift.",
      "link": "Mer om å skrive",
      "button": "Ta vare på den: bli med gratis",
      "heading": "Skriv og del fortellingene dine på nett"
    },
    "classes": {
      "tab": "Klasser",
      "body": "La elevene veksle mellom å lese og skrive, så vokser både fantasien og ordforrådet. Et rom for språklærere, skrivekurs og skoler.",
      "link": "For lærere",
      "figure": "10",
      "points": [
        "Oppgaver",
        "Konkurranser",
        "Diplomer"
      ],
      "heading": "Et privat skriverom for hver klasse",
      "figureLabel": "klassepoeng i uken til tekster som skiller seg ut"
    },
    "heading": "Alt en fortelling trenger",
    "together": {
      "tab": "Sammen",
      "body": "Gjør dagen bedre for en som skriver. Si hva du likte, og hva som kan bli bedre. I forumene kan de som skriver, gi hverandre respons og snakke om tekster de holder på med.",
      "line": "Det siste brevet var til henne.",
      "link": "Se Sammen",
      "note": "Den så jeg ikke komme.",
      "answer": "Takk! Jeg skrev den om fire ganger.",
      "heading": "Fortell favorittskribentene hva du synes",
      "lineRest": "De andre hadde hun lest i rekkefølge, ett hver kveld, i et år."
    }
  },
  "headlineFirst": "Les mer. Skriv mer.",
  "primaryButton": "Begynn å skrive",
  "headlineSecond": "Prat om det.",
  "secondaryButton": "Begynn å lese",
  "questionsHeading": "Før du blir med"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'nb',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Skriveguider',
   'Korte, praktiske guider til å skrive fortellinger, dikt og skuespill, hver med en øvelse du kan prøve.'),
  ('start', 1, 'Kom i gang',
   'Begynn på en fortelling, finn en idé og hold det gående.'),
  ('characters', 2, 'Karakterer',
   'Mennesker leserne bryr seg om: hva de vil, hva som hindrer dem, og hva de kan miste.'),
  ('scenes-and-structure', 3, 'Scener og struktur',
   'Dialog, å vise og fortelle, og scener som driver fortellingen videre.'),
  ('serial-writing', 4, 'Skrive føljetong',
   'Kapitler leserne leser ferdig, og slutter som får dem tilbake til det neste.'),
  ('poems-plays-non-fiction', 5, 'Dikt, skuespill og sakprosa',
   'De første diktene, skuespillene og sanne historiene, hver med sin egen form.'),
  ('edit-and-share', 6, 'Rediger og del',
   'Rediger ditt eget utkast, og gi og få tilbakemeldinger som hjelper.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'nb', given.name, given.description, given.posting_hint
from (values
  ('community', 'Fellesskap', '',
   ''),
  ('writing-craft', 'Skriving', '',
   ''),
  ('reading', 'Lesing', '',
   ''),
  ('introductions', 'Presentasjoner', 'Si hei og fortell hva du skriver',
   ''),
  ('first-chapters', 'Første kapitler', 'Åpninger og de første 1000 ordene i en historie',
   'I Første kapitler legger du ut høyst 2000 ord om gangen. Skriv også hva slags tilbakemelding du vil ha.'),
  ('fantasy-and-sci-fi-openings', 'Åpninger i fantasy og science fiction', '',
   ''),
  ('school-and-everyday-life', 'Skole og hverdag', '',
   ''),
  ('long-reads', 'Lengre tekster (over 3000 ord)', '',
   ''),
  ('poetry-swaps', 'Bytt dikt med hverandre', '',
   ''),
  ('feedback-swap', 'Bytt tilbakemeldinger', 'Bytt kapitler og gi hverandre ærlige tilbakemeldinger',
   ''),
  ('worldbuilding', 'Verdensbygging', 'Kart, magisystemer og oppdiktede steder',
   ''),
  ('language-help', 'Språkhjelp', 'Grammatikk, diakritiske tegn og skriving på rumensk eller engelsk',
   ''),
  ('book-talk', 'Bokprat', 'Hva du leser, og hva du synes om det',
   ''),
  ('school-reading-list', 'Leselista på skolen', 'Snakk om bøkene dere leser på skolen',
   ''),
  ('contests', 'Konkurranser', 'Skrivekonkurranser, skriveideer og utfordringer',
   ''),
  ('essays-and-true-stories', 'Essay og sanne historier', '',
   ''),
  ('essays-and-opinion', 'Essay og meninger', 'Personlige essay, meningstekster og hvordan man bygger opp et argument',
   ''),
  ('true-stories-and-memoir', 'Sanne historier og memoarer', 'Å skrive om sitt eget liv, familien sin og stedene man kjenner',
   ''),
  ('help-and-ideas', 'Hjelp og ideer', 'Spørsmål om appen, feilmeldinger og ideer til nye funksjoner',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'nb'
);

/* ---------- 5. The offer banner ---------- */

-- The Norwegian line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'nb', $w$Bli med senest 31. januar 2027: Pro gratis i 12 måneder.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'nb'
  );

/* ---------- The words of the pages at /c/ ---------- */

-- Plans, About us and the other landing pages keep each language's words beside the English ones, in
-- every block and in the search fields (S1-E18-21). Each row names the page, the fingerprint (md5) of
-- the English words a block holds, and the Norwegian words for it. A block whose English a member of
-- staff changed in the meantime has another fingerprint: it stays as it is, readers get the whole
-- English page, and the page builder shows staff which texts are missing.
create temporary table landing_words (page_slug text, english_md5 text, words jsonb) on commit drop;
insert into landing_words (page_slug, english_md5, words) values
  ('about', '7a463916a928b9b7dd350b36ce35a0c6', '{"intro": "{{productName}} er et gratis sted for fortellinger, dikt, skuespill og sakprosa. Skribenter publiserer kapittel for kapittel, leserne følger med og snakker om det de leser, og lærere åpner et privat rom for klassen. Her får du vite hvem som lager det, hvorfor det finnes, og hvor det er på vei.", "title": "Alle fortellinger begynner", "button_label": "Følg tråden", "showcase_alt": "Fortellinger på {{productName}}, i ny rekkefølge ved hvert besøk", "title_accent": "som en floke."}'),
  ('about', '54a790c2b12719ea81119e7bfa80a7d9', '{"values": "Skap fritt | Fortellinger, dikt, skuespill og essays, i hvilken sjanger og på hvilket språk du vil. Skriv det bare du ville ha skrevet, og behold alle rettighetene til det. | notebook | Foto: Nasim Keshmiri på Unsplash\nPersonvernet først | Laget i Europa, med europeisk personvern. Ingen annonser som sporer deg, ingen data som selges, og medlemmenes fortellinger trener aldri KI. | journal | Foto: Tamika Rybinski på Unsplash\nBlikket mot framtiden | I dag er vi på etappe én av sju. Vi bygger for skribenten du er om ti år, og for leserne som ikke har funnet deg ennå. | road | Foto: Rafael Peier på Unsplash", "vision": "En verden der alle kan skrive, alle kan lese, og skribentene beholder det de lager.", "heading": "Oppdrag, visjon og verdier", "mission": "Å føre skribenter og lesere sammen på et sted der skrivingen får vokse.", "vision_label": "Visjonen vår", "mission_label": "Oppdraget vårt"}'),
  ('about', '7161f78589e1fa128e6b8b5a0fee19be', '{"body": "Et menneske leser hver melding og svarer på e-post.", "heading": "Spørsmål eller ideer?", "button_label": "Kontakt oss"}'),
  ('about', 'c4becf7a05dbce24b6aeb073276b5d06', '{"intro": "Hvis vi kan uttale Häagen-Dazs, kan vi uttale {{productName}}. Se hva det betyr. Ordet er rumensk.", "quote": "Alle fortellinger begynner som et nøste av ideer. Her blir de til en tråd noen kan følge.", "heading": "Hva betyr navnet?", "meanings": "Garnnøste | Et ghem er et lite garnnøste. Legg til -otoc, så blir det enda mindre og mykere. | yarn\nLodott | En {{productName}} er en liten lodott, en sånn du finner i lomma. | fluff\nSammenkrøllet katt | En katt som sover, krøllet sammen til en {{productName}}. | cat\nKrøllet ark | Arket du river ut av en skriveblokk, krøller sammen og kaster. Mye skriving begynner med det arket. | paper"}'),
  ('about', 'aa041ebe7d6bb335f3463e4d1a6e7f63', '{"body": "Jeg ville bli forfatter eller journalist. På forumene leste fremmede kapitlene mine, kranglet om karakterene mine og ventet på det neste. For en tenåring i Romania var det en helt ny verden.\nMange år senere satte jeg meg ned for å skrive min egen bok, og fant ikke ett eneste sted der jeg kunne gjøre alt: skrive, planlegge, finne lesere og snakke om kapitlene. Og beholde rettighetene mine, uten å være redd for at noen skulle kopiere det jeg skrev. Derfor begynte jeg å bygge et.\nJeg bygger {{productName}} for den 14-åringen, og for alle som har en fortelling gjemt bort et sted. Jeg vil at folk skal åpne {{productName}} på vei til jobb, i pausen eller mens de venter på en date, i stedet for å doomscrolle. Og at de en dag sier: Det var her jeg fant stemmen min.", "name": "Robert", "role": "Grunnlegger", "quote": "Jeg begynte å skrive da jeg var 14. Stedet som fikk det til å føles mulig, var et forum for fan fiction om Harry Potter.", "photo_alt": "Robert, som grunnla {{productName}}, smiler i briller og rosa genser foran en grønn bakgrunn."}'),
  ('about', '476e55a23613dad3aa655374708bb9de', '{"body": "Uansett hvor vi kommer fra og hva vi tror på, vil vi alle at noen skal lytte. Kom hit og del tankene dine med folk som gjerne lytter.", "heading": "Møt Robert", "statement": "{{productName}} bygges, ledes og eies av en **migrant** og **lhbtqia+-person**.", "fact_lines": "globe | Rumener som har bodd i Sverige i seks år.\nheart | Åpent skeiv. Har vært frivillig på Cinema Queer, den skeive filmfestivalen i Stockholm.\ncap | Har studert sosiologi (Coventry), sosialantropologi (Stockholm, med en oppgave om rumenske kvinner som har flyttet utenlands) og medier, demokrati og menneskerettigheter (Linnéuniversitetet). Studerer nå ledelse i Stockholm.\nchat | Har jobbet med HR, bedriftskultur og internkommunikasjon i globale selskaper og skrevet for kolleger i over 30 land.\nlanguages | Snakker rumensk, engelsk, fransk og spansk. Lærer svensk.", "link_label": "Robert på LinkedIn"}'),
  ('about', '716b105495a6a16be85a3be08dd65ed1', '{"body": "Færre unge leser for gledens skyld for hvert år, og millioner av mennesker har aldri lært å lese. Forskningen viser en vei tilbake: Lesing og skriving styrker hverandre. Derfor samler {{productName}} begge deler på ett sted. Skriv et kapittel, finn lesere, og les så det noen andre har skrevet.", "heading": "Hvorfor det er viktig", "numbers": "28 | poeng lavere leseferdighet i OECD-landene enn i 2015, det laveste nivået PISA har målt (OECD, 2026).\n754 mill. | voksne i verden kan ikke lese. Nesten to av tre er kvinner (FN, 2025).\n1 av 3 | barn og unge fra 8 til 18 år i Storbritannia liker å lese, den laveste andelen på 20 år (National Literacy Trust, 2025).\n2 → 1 | Undervisning som kombinerer lesing og skriving, gjør elevene bedre i begge deler (Graham mfl., 2018).", "sources": "OECD, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nFN, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham mfl., 2018 | https://doi.org/10.1002/rrq.194"}'),
  ('about', '303780b18e13a7e63cbcd5149e94ac6d', '{"note": "{{productName}} støtter FNs bærekraftsmål.", "goals": "4 | God utdanning | Gratis fortellinger, guider og private klasserom hjelper unge med å lese mer og skrive bedre. **Delmål 4.6 og 4.7:** leseferdighet og læring for alle.\n5 | Likestilling mellom kjønnene | Nesten to av tre voksne som ikke kan lese, er kvinner. Et gratis sted for lesing og skriving, moderert av mennesker, bidrar til å minske det gapet. **Delmål 5.b:** teknologi som styrker kvinner.\n8 | Anstendig arbeid og økonomisk vekst | Skribenter beholder alle rettigheter til det de skriver, og de neste etappene gir betalt arbeid til skribenter, redaktører og frilansere. **Delmål 8.3:** kreativitet og små kreative bedrifter.\n10 | Mindre ulikhet | Gratis å lese og skrive, på alle språk, fra alle land. Bygd av en migrant og skeiv grunnlegger, for folk som ofte faller utenfor. **Delmål 10.2:** inkludering av alle.\n16 | Fred, rettferdighet og velfungerende institusjoner | Ytringsfrihet med mennesker som modererer, en nyhetsredaksjon på vei og et gratis offentlig bibliotek i enden av veien. **Delmål 16.10:** allmenn tilgang til informasjon.", "intro": "Fem av FNs bærekraftsmål passer med det {{productName}} gjør hver dag. Slik:", "heading": "FN-målene vi jobber for", "link_label": "Om målene"}'),
  ('about', '64f3dc066e75262c35abdea4d3628f03', '{"intro": "Se hvor vi er nå, følg reisen hit, og se hvor vi er på vei.", "stops": "pen | 14 år | Et forum for fan fiction | Robert legger ut kapitler, og fremmede leser dem. Å skrive sammen med lesere blir ideen.\nbook | Mange år senere | En bok, og ikke noe sted for den | Skriving, planlegging, lesere og rettigheter var spredt på altfor mange verktøy. Så han begynner å bygge ett.\npin | Etappe 1 · Nå | Plattformen | Skriving, lesing, kommentarer, forum, private meldinger og klasserom, og {{classicsCount}} gratis klassikere ved siden av det nyskrevne. Åpent for skribenter overalt, laget i Europa med europeisk personvern. | now\nnews | Etappe 2 | Nyhetsredaksjon | Essays, meninger og journalistikk får sin egen avdeling, og skribenter sender nyhetsbrev uten å gi fra seg sin private e-postadresse.\nhands | Etappe 3 | Frilansere | Redaktører, oversettere og skyggeforfattere finner betalte oppdrag hos skribenter, og kunder kan bestille manus og skuespill. En betalingstjeneste med konsesjon tar seg av pengene.\nbuilding | Etappe 4 | Forlag | Forlag leter etter nye skribenter og sender tilbud. Skribentene velger selv og kan alltid publisere andre steder.\nbookmark | Etappe 5 | Vårt eget forlag | Et forlag som skribenter kan sende manus til. Det betaler for redaktør, formgiver og markedsføring av hver bok det tar inn, og starter senere aviser land for land.\ncap | Etappe 6 | Akademia | Åpne preprints, en oppslagstavle for doktorgradsstillinger og tidsskrifter med egen fagfellevurdering.\nlibrary | Etappe 7 | Et gratis bibliotek | En egen ideell organisasjon for et gratis digitalt bibliotek som er åpent for alle skolebarn, en leseskole og, en dag, et gratis universitet.", "heading": "Reisen hit, og hva som kommer nå", "end_when": "Og så", "end_title": "Ikke skrevet ennå", "end_words": "Vi vet ikke hva som kommer etter biblioteket. Men noe blir det, og du kan være med på å gjøre det mulig.", "here_label": "Her er vi"}'),
  ('about', '8e8cad7ee5e1a53c18bfae628358597f', '{"tiles": "key | Skribentene beholder rettighetene | Hver fortelling tilhører den som skrev den. Publiser den andre steder, last den ned eller slett den når du vil.\nno_ai | Fortellinger trener aldri KI | Medlemmenes fortellinger brukes aldri til å trene KI, og de selges eller overlates aldri til noen for det.\neye_off | Annonser følger aldri etter noen | Annonser er aldri personlig tilpasset, og de vises aldri i en fortelling eller i et klasserom.\nperson_check | Mennesker modererer, ikke roboter | Et menneske leser hver rapport, bestemmer hva som skjer, og forteller hvorfor.", "heading": "Det vi lover"}'),
  ('about', '9f8723eb25b183815e366dd4d643e8d3', '{"body": "{{productName}} ble grunnlagt av Robert og lages av et lite, uavhengig team. Ideene og tilbakemeldingene fra medlemmene styrer hva vi bygger videre.\n{{productName}} tjener ikke penger ennå, så all hjelp teller. Her er fire måter å bidra på.", "ways": "pen | Skriv, les og del | Publiser et kapittel, kommenter en linje du elsket, og send en fortelling til en venn. Hver leser som blir, gjør neste etappe mulig.\ncode | Bidra med det du kan | Design, programmering, oversettelse, illustrasjon, markedsføring, moderering eller jus. Fortell hva du gjør og hvor mange timer du har, så finner vi noe som passer.\nhands | Bli partner | Skoler, biblioteker, forlag, skrivegrupper og organisasjoner for leseglede: Lag et klasserom, en konkurranse eller et leseopplegg sammen med oss.\ncoins | Finansier neste etappe | Stiftelser, engleinvestorer og impactfond som bryr seg om lesing: Vi viser gjerne fram planen for de sju etappene.", "heading": "Laget av et lite team, formet av medlemmene", "button_label": "Skriv til {{contactEmail}}"}'),
  ('about', '5cd9a88f9523374408244ae3cd38aeeb', '{"title": "Om oss: et sted for deg som skriver og leser", "description": "Et gratis nettsted for fortellinger, dikt, skuespill og sakprosa, der skribentene beholder rettighetene og mennesker modererer."}'),
  ('apps', 'd8f9abb7d22a29d730ea2ade5983df18', '{"intro": "{{productName}} er et nettsted i dag. Neste steg er apper for mobil, nettbrett og datamaskin.", "title": "Appene"}'),
  ('apps', '7b9ec399af30f4f40893fef84ca8a51b', '{"entries": [{"body": "Kontoen du lager på nettstedet, virker i appene også.", "title": "Én konto"}, {"body": "Alt du skriver eller lagrer på nettstedet, finner du i appene.", "title": "De samme fortellingene"}], "heading": "Dette kan du vente deg"}'),
  ('apps', '14ab227f87ed3e5209fa81daedb58ecf', '{"body": "Les og skriv i nettleseren, allerede i dag.", "heading": "Start på nettstedet", "button_label": "Begynn å lese"}'),
  ('book-clubs', '3281c77487d1b09a25763f03bffa54cd', '{"intro": "Gi den et navn, velg en farge og skriv reglene. Rommet åpner med en gang.", "title": "Start en bokklubb eller skrivegruppe på nett", "button_label": "Lag et rom"}'),
  ('book-clubs', 'bdc62d8eb5269e6a21fce03fd65130b1', '{"body": "Én bok i måneden, i tempoet til den som leser saktest.", "heading": "Klubben for langsomme lesere", "owner_name": "inkwolf", "space_rules": "Skriv hvilket kapittel du er på.\nIkke røp slutten i tittelen.\nIkke ferdig med boken? Kom likevel.", "thread_lines": "Les først: slik fungerer klubben | inkwolf | pinned\nKapittel 1 til 5: hvem stoler vi på? | bookfox | siste svar i går\nJeg er fortsatt på kapittel 2 | teo_ink | siste svar i dag"}'),
  ('book-clubs', '754ed2df9987509b5c14d913b362eb67', '{"cards": "En bokklubb | Én bok, én tråd per kapittel og en regel om spoilere. | list | Kapittel 1 til 5 ; Kapittel 6 til 10 | yellow\nEn skrivegruppe | Publiser et kapittel, les et kapittel, si én ting som hjelper. | message | Hvem leser mitt denne uken? ; Jeg leste ditt på søndag. | pink\nLeserne av én fortelling | Skribenten åpner et rom for dem som følger fortellingen. | cover | Koret i saltgruva | green\nHjelp til å moderere | Velg moderatorer, og velg hva hver av dem kan gjøre. | checks | Svare på forespørsler ; Fjerne et innlegg | sky", "heading": "Bokklubber og skrivegrupper som passer i et rom"}'),
  ('book-clubs', '7510f6a7cd6a941734223cd5bc455df0', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-postadresse. Aldersgrensen varierer fra land til land.", "title": "Bli med gratis"}, {"body": "Et navn, en farge og tre regler er nok.", "title": "Lag et rom"}, {"body": "Til de to som alltid sier ja.", "title": "Send lenken"}], "heading": "Kom i gang i 3 steg"}'),
  ('book-clubs', '350e6d2d59203e05e7a595ff85c49283', '{"items": [{"answer": "Alle kan lese et rom for medlemmer som er 16 år eller eldre. Medlemmer under 16 år har egne rom, og eieren velger hvem som kan lese dem.", "question": "Hvem kan lese et rom?"}, {"answer": "Eieren bestemmer: Folk blir med direkte eller etter en forespørsel, og eieren velger hvem som kan skrive innlegg.", "question": "Hvem kan bli med og skrive?"}, {"answer": "Ja. Alle medlemmer kan lage et rom.", "question": "Er det gratis?"}, {"answer": "Ja, til en av moderatorene i rommet.", "question": "Kan jeg overlate rommet til noen andre?"}], "heading": "Før du åpner døren"}'),
  ('book-clubs', '4adb3f3f80ac683316084258b6c9fa4d', '{"links": "Les | Finn den neste boken | /c/read\nSammen | Se hvordan kommentarene fungerer | /c/together", "heading": "Mer å prøve"}'),
  ('book-clubs', '5eaaf0627345c9f94272f98bdc45edc4', '{"body": "Lag et rom og send én lenke.", "heading": "To personer er en gruppe", "second_label": "Se forumene"}'),
  ('book-clubs', '84d0905cf499f387c0257d2a0755dd06', '{"title": "Start en bokklubb eller skrivegruppe på nett", "description": "Åpne et rom for en bok, en serie eller en skrivegruppe. Velg hvem som får bli med og skrive, lag regler og snakk ved siden av fortellingene. Gratis."}'),
  ('cookbooks', '40ba001148cbf8f6199ff2bab8d43c69', '{"intro": "Endre antall porsjoner nedenfor. Mengdene følger med.", "title": "Skriv en kokebok på nett, én oppskrift om gangen", "button_label": "Bli med gratis", "member_button_label": "Begynn på en kokebok"}'),
  ('cookbooks', 'e4fff643d62c5bf07a4fc2d07088c32e', '{"serves": "4", "heading": "Mormors bønnesuppe", "ingredients": "300 | g | tørkede hvite bønner\n2 |  | løk\n2 |  | gulrøtter\n2 | tbsp | tomatpuré\n2 | l | vann", "recipe_steps": "La bønnene ligge i kaldt vann over natten. Hell av vannet.\nDekk med nytt vann og kok kraftig i 10 minutter. Hell av vannet igjen. | 10\nHa i grønnsakene og det oppmålte vannet. La det småkoke til bønnene er møre. | 60\nRør inn tomatpureen og smak til med salt på slutten."}'),
  ('cookbooks', '7810787cceeb4d374d0f2b346364e9bc', '{"body": "Stor skrift og tidtakere som skribenten har stilt inn, så du kan lese fra den andre siden av kjøkkenbenken.", "heading": "Følg oppskriften, ett steg om gangen", "recipe_steps": "La bønnene ligge i kaldt vann over natten. Hell av vannet.\nDekk med nytt vann og kok kraftig i 10 minutter. Hell av vannet igjen. | 10\nHa i grønnsakene og det oppmålte vannet. La det småkoke til bønnene er møre. | 60 | start\nRør inn tomatpureen og smak til med salt på slutten."}'),
  ('cookbooks', 'c959c861687d5fcb91184bd549357043', '{"body": "Materialer, verktøy og sikkerhetsråd kommer først. Skarpe verktøy, varme og kjemikalier krever alltid et sikkerhetsråd.", "parts": "Materialer | Trelim, en klut\nVerktøy | Skrutrekker, to tvinger\nSikkerhet | Ha et vindu åpent mens limet tørker.", "title": "Reparer en vaklende stol", "heading": "Veiledninger, med sikkerheten før steg én"}'),
  ('cookbooks', 'a747310cb69b596ce2f42227bc40f3cd', '{"cards": "Felt å fylle ut | Porsjoner, tider, ingredienser, steg og tips. Du slipper å tenke på oppsettet. | checks | Porsjoner ; Ingredienser ; Steg | sky\nÉn side på papir | En oppskrift skrives ut på én side. Medlemmer kan skrive ut hele boken, med innholdsfortegnelse. | list | Supper ; Søndagsmiddag ; Alt med epler | pink", "heading": "En familiekokebok som faktisk blir brukt"}'),
  ('cookbooks', '10594e01de2329d4eb55c12e6b490be1', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-postadresse. Aldersgrensen varierer fra land til land.", "title": "Bli med gratis"}, {"body": "Feltene er klare.", "title": "Velg Kokebøker eller Slik gjør du"}, {"body": "Begynn med den folk spør etter.", "title": "Skriv ned én oppskrift"}], "heading": "Kom i gang i 3 steg"}'),
  ('cookbooks', '6db39093e98699b4e9c55b33a768bceb', '{"items": [{"answer": "Lag en kokebok, legg til en oppskrift som et kapittel og publiser den når den er klar. Til da er den privat.", "question": "Hvordan lager jeg en familiekokebok?"}, {"answer": "Ja. Skriv ut én oppskrift, eller hele boken med innholdsfortegnelse.", "question": "Kan jeg skrive den ut?"}, {"answer": "Ja, fra 1 til 99, og mengdene endres samtidig.", "question": "Kan leserne endre antall porsjoner?"}, {"answer": "Nei. Skribenten er ansvarlig for oppskriften sin, og alle lesere kan rapportere en feil.", "question": "Tester dere oppskriftene?"}], "heading": "Før du setter i gang"}'),
  ('cookbooks', 'd9360fa89040458fce82bc3875c4c9f8', '{"links": "Skriv | Alle oppsettene i samme skrivevisning | /c/write\nFor lærere | En veiledning som oppgave | /c/teachers", "heading": "Mer å prøve"}'),
  ('cookbooks', 'ce5001c3294eddc746637249a5906de2', '{"body": "", "heading": "Skriv ned den alle spør etter", "second_label": "Se hvordan det er å skrive her"}'),
  ('cookbooks', '45e474ffbde1b1aa4a1fe6387a1b2c32', '{"title": "Skriv en kokebok eller en veiledning på nett", "description": "Skriv oppskrifter og veiledninger på nett, steg for steg. Leserne endrer antall porsjoner og følger ett steg om gangen. Gratis."}'),
  ('partners', 'f779f7545eb8e7c69f58d9b586aeb744', '{"intro": "Skoler, biblioteker, forlag og sponsorer: Fortell oss hva dere tenker på.", "title": "Samarbeid med oss"}'),
  ('partners', '2e66d23e5efad9f43db018816911f389', '{"entries": [{"body": "Private klasserom der elevene skriver og leser hverandres tekster, med en lærer som har ansvaret.", "title": "Skoler"}, {"body": "Skrivemåneder, skriveøvelser og konkurranser for lesere.", "title": "Biblioteker og festivaler"}, {"body": "Annonser som passer til siden, de samme for alle, aldri inne i en fortelling.", "title": "Sponsorer"}], "heading": "Hvem vi samarbeider med"}'),
  ('partners', 'a7c7593f116d3605999a93c12f28e158', '{"body": "Et menneske leser hver melding.", "heading": "Ta kontakt", "button_label": "Kontakt oss"}'),
  ('plans', '23e822a590afdd68bdbfd6c1d791972f', '{"intro": "Gratis forblir gratis. Premium er åpent for alle foreløpig. Bli med senest 31. januar 2027 og få Pro gratis i 12 måneder.", "title": "Gratis, Pro og Premium.", "button_label": "Bli med gratis", "title_accent": "Pro og Premium kommer snart.", "member_button_label": "Tilbake til lesingen"}'),
  ('plans', 'c2038fe3ec88e3f4491f3fac634e38b1', '{"plans": "## Gratis | Åpent nå\nLes, skriv og kommenter\nBli med i forum og rom\n3 bokhyller med 10 fortellinger i hver\nStatistikk for 30 dager\nVersjonshistorikk for 14 dager\n## Pro | Kommer snart | Alt i Gratis, og i tillegg:\n10 bokhyller, uten grense for antall fortellinger\n30 kapitler uten nett, når appene er klare\nStatistikk for 12 måneder, med hvilke land leserne er i, og hvor langt de kom\nVersjonshistorikk for 30 dager\nStory Atlas for 2 serier\n## Premium | Åpent for alle medlemmer i prøveperioden | Alt i Pro, og i tillegg:\nIngen annonser\nBokhyller uten grense\nKapitler uten nett, uten grense\nStory Atlas for alle serier\nFull versjonshistorikk\nAll statistikk, med nedlasting som CSV", "heading": "Dette får du i hvert abonnement"}'),
  ('plans', '36576572d31baac19f5a421451327ff7', '{"note": "Annonsene er satt på pause foreløpig. Når de kommer tilbake, er de aldri personlig tilpasset.", "rows": "# Lesing\nFortellinger og klassikere | Nye fortellinger og {{classicsCount}} klassikere | ✓ | ✓ | ✓\nBokhyller | Private til du deler dem | 3 hyller med 10 fortellinger i hver | 10 hyller, uten grense for antall fortellinger | Ingen grense\nKapitler uten nett | I appene, når de er klare | ✗ | 30 kapitler | Ingen grense\nIngen annonser | Ingenting mellom deg og neste side | ✗ | ✗ | ✓\n# Skriving\nSkriv, publiser og snakk | Kapitler, kommentarer på linjer, forum og rom | ✓ | ✓ | ✓\nVersjonshistorikk | Hent tilbake et hvilket som helst utkast | 14 dager | 30 dager | Alle versjoner\nStory Atlas | Karakterer, steder, ideer og akter ved siden av utkastet | Alle deler, med grenser | Mer plass enn Gratis | Ingen grenser | Deler: Rolleliste, Fortellingens verden, Ideer, Handling, Kapittelplaner og Markedsføring, i alle abonnementer og på alle enheter. Gratis: opptil 5 karakterer per fortelling, 3 grupper med detaljer per karakter, 30 oppslag i Fortellingens verden, 10 ideer og 3 akter. Pro: mer av alt enn Gratis, og et felles atlas for en serie, for opptil 2 serier. Premium: ingen grense for noen del, og et felles atlas for hver serie. Ingenting du har laget før, blir slettet når en grense gjelder.\nAtlas for serier | Én felles verden for alle bøkene i en serie | ✗ | 2 serier | Alle serier\nSkjul en fortelling for søkemotorer | Lesere på {{productName}} finner den likevel | ✗ | ✗ | ✓\n# Lesere og statistikk\nTotalt siden kapittel 1 | Lesninger, likerklikk og kommentarer på hver fortelling | ✓ | ✓ | ✓\nStatistikk for fortellingen | Hvilke kapitler som holder på leserne | 30 dager | 12 måneder | All statistikk, fra starten\nHvor langt leserne kom, og land | Hvor leserne stopper, og hvor de er | ✗ | ✓ | ✓\nLikerklikk og kommentarer per 100 lesninger | Rettferdig uansett hvor lange kapitlene er | ✗ | ✓ | ✓\nLast ned statistikken som CSV | Alle tall i et regneark | ✗ | ✗ | ✓", "columns": "Gratis | Åpent nå\nPro | Kommer snart\nPremium | Åpent for alle medlemmer i prøveperioden", "heading": "Abonnementene side om side"}'),
  ('plans', 'af4db99b804c244ae70cf285cd59211f', '{"body": "Premium er gratis til abonnementene åpner. Ingen betaler uten å ha valgt det selv.", "heading": "Alle funksjoner er åpne i prøveperioden"}'),
  ('plans', '8d10e17c630ae11f56739d6b03d9f8c3', '{"items": [{"answer": "Prisene er ikke bestemt, og ingen betaler nå. {{productName}} viser prisene før noe abonnement starter.", "question": "Hva kommer Pro og Premium til å koste?"}, {"answer": "Hvert medlem blir på Gratis eller velger et abonnement. Den som blir med senest 31. januar 2027, får Pro gratis i 12 måneder. Med en invitasjonslenke blir det 24 måneder.", "question": "Hva skjer når prøveperioden er over?"}, {"answer": "Nei. Elever på en skole som har et klasserom, får Premium gratis.", "question": "Betaler elevene?"}], "heading": "Før du velger"}'),
  ('plans', '00ef36d70c168eaad3b230d0d9853b2e', '{"heading": "Prøv alle funksjonene nå", "button_label": "Bli med gratis"}'),
  ('plans', '1cea01b29edfcfa155ffddeebb23f267', '{"title": "Abonnementene Gratis, Pro og Premium", "description": "Sammenlign Gratis, Pro og Premium. Lesing og skriving forblir gratis. Pro og Premium kommer snart, og alle medlemmer får Premium i prøveperioden."}'),
  ('plays', '76c0ce1603e143d16fb729000efb3251', '{"intro": "Skriv et navn, trykk på Enter og skriv replikken.", "title": "Skriv et skuespill på nett. Oppsettet ordner seg selv.", "button_label": "Bli med gratis", "member_button_label": "Begynn på en fortelling"}'),
  ('plays', 'c9cd444b9efba1cb63928d5c2ad95569', '{"scene": "(En heissjakt. To lommelykter.)\nMARA: Var det deg?\nTEO: Jeg skulle akkurat spørre deg.\n(Heisen stopper halvveis.)\nMARA: Hvem er det som synger, da?", "heading": "Prøv oppsettet for skuespill", "typed_label": "Skrevet eller limt inn", "readers_label": "Slik ser leserne det"}'),
  ('plays', '9498158446b6fc6da75837d9dc014c67', '{"body": "Endre navnet i rollelisten, så endres replikkene i den åpne scenen også.", "name": "Mara", "scene": "Mara: Var det deg?\nTeo: Jeg skulle akkurat spørre deg.\n(Heisen stopper halvveis.)\nMara: Hvem er det som synger, da?", "heading": "Bytt navnet på en rolle bare én gang", "field_label": "Navn i rollelisten"}'),
  ('plays', '381f0ef44ce88b17e94bde8c74787059', '{"cards": "En rolleliste | Opptil 60 roller, hver med en kort linje om seg. | list | Mara, teller alt ; Teo, hvisker aldri\nNavnene fullfører seg selv | Skriv én bokstav og velg fra rollelisten. | pick | M ; Mara ; Fru Dobre\nSceneanvisninger | Begynn med en parentes. Ordene kommer i kursiv. | direction | (Lyset slukkes.)\nEn plan i akter | Story Atlas holder orden på aktene og på hvem som er med i hver scene. | list | Akt 1, tre scener ; Akt 2, to scener", "heading": "Et manusoppsett laget for scenen"}'),
  ('plays', 'e68ea4cb46a4c9500d65778159ab6881', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-postadresse. Aldersgrensen varierer fra land til land.", "title": "Bli med gratis"}, {"body": "Skrivevisningen åpnes med oppsettet for skuespill.", "title": "Velg Skuespill"}, {"body": "To personer og et problem er nok.", "title": "Skriv scene én"}], "heading": "Kom i gang i 3 steg"}'),
  ('plays', '34eecf270e0d12ec8dff17af210357de', '{"items": [{"answer": "Ja. Når hver linje begynner med et navn og et kolon, havner navn og replikker på rett plass.", "question": "Kan jeg lime inn et ferdig manus?"}, {"answer": "Ja. I biblioteket finnes klassiske skuespill som kan åpnes uten konto.", "question": "Kan jeg lese skuespill her også?"}, {"answer": "Ikke ennå. Et skuespill har én skribent.", "question": "Kan to personer skrive sammen?"}, {"answer": "Nei. Oppsettet er laget for scenen.", "question": "Passer det for filmmanus?"}], "heading": "Før teppet går opp"}'),
  ('plays', '1a45bbe7e35f461591d311818626ee83', '{"links": "Skriv | Alle oppsettene i samme skrivevisning | /c/write\nStory Atlas | Planlegg rollene og handlingen | /c/story-atlas", "heading": "Mer å prøve"}'),
  ('plays', 'abd758202d65bc7f6aa7ab27af563aaf', '{"body": "", "heading": "Skriv scene én", "second_label": "Les et klassisk skuespill"}'),
  ('plays', '053a1af07d24fa659c8c216c5395235a', '{"title": "Skriv et skuespill på nett, med ferdig manusoppsett", "description": "Skriv et skuespill på nett. Skriv et navn, trykk på Enter og skriv replikken. Rolleliste og manusoppsett følger med, gratis."}'),
  ('read', 'b6094e094dfe4d9f666a2684681deef4', '{"intro": "Stopp på hvilken som helst linje. Fortsett der i morgen.", "title": "Les fortellinger på nett, gratis. På vei til jobb og på vei hjem.", "button_label": "Begynn å lese"}'),
  ('read', '8dc145528c5ff9fdafd107f9e1a0eb14', '{"note": "Trykk på en linje for å flytte bokmerket.", "heading": "Synnøve Solbakken", "link_label": "Les kapittel 1", "chapter_path": "/s/synnove-solbakken-pxewb2/muud4gsi", "passage_lines": "I en stor dal kan der være et til alle sider fritliggende højt sted,\nsom solen bærer stråler på, fra det den går op til den faller.\nOg de som bor tættere under fjællene og sjældnere får sol, kaller da hint sted en solbakke.\nDen hvorom her skal fortælles, bodde på en sådan, hvorav gården hadde sit navn.\nDer la sneen sig sist om høsten, der brånet det også først om våren."}'),
  ('read', 'bc38d9427f31deeb94940aa31698632f', '{"heading": "Populære fortellinger denne uken"}'),
  ('read', 'fcf86d1ed0cf04e234e96567fee1a867', '{"body": "{{classicsCount}} klassikere, alle med kilden oppgitt. Du trenger ingen konto.", "heading": "Gratis klassikere, på språket de ble skrevet på", "link_label": "Utforsk klassikerne", "classic_lines": "no | Norsk | I en stor dal kan der være et til alle sider fritliggende højt sted, som solen bærer stråler på, fra det den går op til den faller. | Synnøve Solbakken, Bjørnstjerne Bjørnson\nen | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nit | Italiano | C’era una volta…. — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"}'),
  ('read', 'd5d4ba445f379a9316437d3e6de66440', '{"cards": "Neste kapittel finner deg | Følg en fortelling og få et varsel om hvert nye kapittel. | message | Kapittel 2 er ute ; Koret i saltgruva | pink\nVelg en stemning | Søk etter stemning, sjanger, språk eller lengde. | tags | Feelgood ; Trist ; Skummel ; Mørk ; Håpefull ; Koselig ; Morsom ; Romantisk ; Nervepirrende | green\nSamle bøker i en hylle | Gi den et navn, fyll den og del den eller hold den privat. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nNattmodus til faste tider | Kapitlene får svart bakgrunn mellom to klokkeslett du velger. | clock | 22.00 ; til 07.00 | sky", "heading": "Laget for en kort tur"}'),
  ('read', '9c2a87245cac140e2a0429ee4cb6400d', '{"heading": "Fullførte fortellinger"}'),
  ('read', '6261b94147199c22a73a42778b054877', '{"items": [{"answer": "Ja. Klassikerne kan du lese i sin helhet uten konto. Av andre fortellinger ser du starten på hvert kapittel, og med en gratis konto får du lese resten.", "question": "Kan jeg lese uten konto?"}, {"answer": "Ja. Alle klassikere og alle fortellinger på {{productName}} er gratis å lese.", "question": "Er klassikerne gratis?"}, {"answer": "Ja, i nettleseren på mobilen. Kontoen husker linjen på alle enheter.", "question": "Kan jeg lese på mobilen?"}, {"answer": "Nei, {{productName}} viser ingen annonser nå. Hvis annonsene kommer tilbake, blir de aldri tilpasset den enkelte og aldri vist i en fortelling.", "question": "Er det annonser?"}, {"answer": "En fortelling med høyere aldersgrense enn medlemmets alder er skjult for den kontoen. Alle lesere kan rapportere et kapittel, og et menneske leser hver rapport.", "question": "Hvordan beskytter {{productName}} yngre lesere?"}], "heading": "Før du begynner"}'),
  ('read', '35277dbca207bbddad59a84cdcc9a971', '{"links": "Sammen | Se hva leserne sier om en linje | /c/together\nBokklubber | Les en bok sammen med andre | /c/book-clubs", "heading": "Mer å prøve"}'),
  ('read', '6fd3017ca2e2f0de0060a797f4888d44', '{"body": "Klassikerne krever ingen konto. Bli med for å følge fortellinger.", "heading": "Finn noe til turen i morgen", "second_label": "Bli med gratis"}'),
  ('read', '6e35a630f934b65d54dbfefcd566b29e', '{"title": "Les fortellinger og gratis klassikere på nett", "description": "Les fortellinger og gratis klassikere på nett, ett kapittel om gangen. Med en gratis konto fortsetter du der du slapp. Klassikerne krever ingen konto."}'),
  ('story-atlas', '01d289aa31bd35e9ca414f18738a1e57', '{"intro": "I Story Atlas ligger planen ved siden av kapitlene: hvem alle er, hvordan de henger sammen og hva som skjer når.", "title": "Planlegg karakterer, steder og handling", "button_label": "Bli med gratis", "member_button_label": "Åpne Story Atlas"}'),
  ('story-atlas', 'ff353104f80b99b83a260b570792d74c', '{"ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Fru Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Fru Dobre\nFru Dobre | custom | Ilie Pavel | vet om", "areas": "Karakterer | 10\nRelasjoner | 11\nFortellingens verden | 11\nHandling | 16\nIdeer | 6", "people": "Ana Pavel | mormor\nIon Pavel | tidligere gruvearbeider\nIlie Pavel | den femtende stemmen\nMihai Rus | bussjåfør\nElena Rus | sykepleier\nMara Rus | hovedperson | protagonist\nTeo Stan | bestevenn\nBianca Ene | halspastiller\nFru Dobre | korleder\nCorina Lup | førstesopran", "heading": "Story Atlas: Koret i saltgruva", "cast_lines": "Mara Rus | Teller alt, synger alt\nTeo Stan | Bestevennen, hvisker aldri\nFru Dobre | Leder koret og fører protokollen\nIlie Pavel | Den femtende stemmen\nElena Rus | Moren til Mara, sykepleier", "entry_text": "Luften holder tolv grader hele året. Lyden bærer langt: En tone som synges ved den fjerneste veggen, kommer tilbake nesten tre sekunder senere. Slik hører Mara den femtende stemmen for første gang.", "idea_lines": "question | Mara Rus | Teller Mara noen gang feil?\nidea | saltgruva | Ekkoet er kortere når Ilie er i salen.\ntodo | heisen | Sjekk rutetabellen for heisen fra 1974.\ndecision | Fru Dobre | Fru Dobre visste det. Avslør det i kapittel 15. | done", "sheet_role": "Hovedperson · forteller 10 kapitler", "rules_label": "Regler å holde seg til", "sheet_lines": "appearance | Lav, med et grønt skjerf hun aldri tar av seg under jorden.\nvoice | Teller lavt for seg selv. Banker to ganger på rekkverket i heisen.\nwants | Bevise at det femtende barnet er virkelig.\nsecrets | Hun tok en side fra protokollen i kapittel 9.", "world_names": "Saltgruva\nKorsalen\nHeisen\nTorsdagskoret\nOversvømmelsen i 1974\nDen femtende stemmen: regler", "world_rules": "Heisen tar åtte barn, så den går to turer.\nMobilene har ikke dekning nedenfor billettkontoret.", "act_chapters": "Akt 1 · Femten | 1 | Femten | Mara Rus | 2400 | published\nAkt 1 · Femten | 2 | Gutten i den grå genseren | Mara Rus | 1980 | published\nAkt 1 · Femten | 3 | Mara spør seg fram | Mara Rus | 2500 | published\nAkt 2 · Letingen | 6 | Turistbildene | Mara Rus | 2200 | published\nAkt 2 · Letingen | 8 | Heisen stopper halvveis | Fru Dobre | 2520 | published\nAkt 3 · Det femtende navnet | 14 | Protokollen | Mara Rus | 1840 | published\nAkt 3 · Det femtende navnet | 16 | Vår | Mara Rus | 240 | draft"}'),
  ('story-atlas', 'db6ce08d42ca7cdbacaa30fbbf97886e', '{"body": "Planen er privat til du viser en del for leserne. Da vises hver karakter fra det kapittelet du velger.", "title": "Skribenten viser", "heading": "Vis planen uten å røpe for mye", "story_name": "Koret i saltgruva", "shared_cast": "Mara Rus | Teller alt, synger alt | 1\nTeo Stan | Bestevennen, hvisker aldri | 1\nElena Rus | Moren til Mara, sykepleier | 3\nFru Dobre | Leder koret og fører protokollen | 9", "reached_label": "En leser som har kommet til:"}'),
  ('story-atlas', '1e8a6a61e396b952d9d211ecbfa9d9e3', '{"cards": "Koble et navn til siden sin | Skriv et navn i doble hakeparenteser, så blir det en lenke. | link | Tar [[Mara Rus]] noen gang feil? ; Skrevet som [[Mara Rus]] | pink\nSøk i hele planen | Karakterer, steder, kapitler, scener og notater. | search | heisen ; Heisen ; Fortellingens verden ; Heisen stopper halvveis ; Kapittel 8 | green\nEtt Atlas for en hel serie | Bøkene deler karakterer og steder. | series | Bok 1 ; Bok 2 ; Bok 3 | yellow\nTa det med som PDF | Velg hvilke deler du vil laste ned. | checks | Karakterer ; Fortellingens verden ; Handling ; Ideer | sky", "heading": "Karakterer, steder og handling henger sammen"}'),
  ('story-atlas', 'eb3e3035c620a3918f3f65bf9051b570', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-postadresse. Aldersgrensen varierer fra land til land.", "title": "Bli med gratis"}, {"body": "Atlaset åpnes samtidig.", "title": "Gi fortellingen et navn"}, {"body": "Et navn er nok. Resten kan vente.", "title": "Legg til den første karakteren"}], "heading": "Kom i gang i 3 steg"}'),
  ('story-atlas', 'b4e7138165c2b745017aca19e0d98c08', '{"note": "[Slik fungerer Story Atlas](/help/how-to-story-atlas)", "items": [{"answer": "Gi hver av dem en side i Story Atlas med utseende, stemme, ønsker og hemmeligheter. Relasjonskartet og slektstreet viser hvordan de henger sammen.", "question": "Hvordan holder jeg styr på karakterene mine?"}, {"answer": "Bare de delene du viser for leserne, og bare fram til kapittelet de har kommet til. En enkelt karakter eller et enkelt sted kan forbli privat.", "question": "Kan leserne se planen?"}, {"answer": "Ja. Alle medlemmer bruker hele Atlaset gratis fram til abonnementene starter.", "question": "Er Story Atlas gratis?"}], "heading": "Før du begynner å planlegge"}'),
  ('story-atlas', '8149c90cbddc9333360f31c097bf8ec0', '{"links": "Skriv | Prøv skrivevisningen | /c/write\nSkriveguider | Slik bygger du en karakter | /guides", "heading": "Mer å prøve"}'),
  ('story-atlas', '23748e63da1cb1c2d2fdb7c56ce6c6bc', '{"body": "", "heading": "Begynn med ett navn", "second_label": "Se et ferdig Atlas"}'),
  ('story-atlas', '4c437d2c02fd6afe4f941a5f5bbe212e', '{"title": "Planlegg fortellingen i Story Atlas", "description": "Planlegg fortellingen på ett sted: karakterer, relasjoner, steder, handling og ideer. Planen er privat til du viser en del for leserne."}'),
  ('teachers', '448573fe4a17642e82ac55cf8555a07e', '{"intro": "Elevene skriver, leser og kommenterer hverandres linjer. Bare klassen slipper inn.", "title": "Kreativ skriving i skolen, i et privat rom", "button_label": "Åpne et klasserom"}'),
  ('teachers', 'a7b23cd4ef24e6a8cb1ded0d93c0a6c1', '{"heading": "Kreativ skriving", "task_due": "Frist fredag kl. 23.59", "room_meta": "Privat · 24 elever", "task_title": "En spøkelseshistorie på 500 ord", "student_lines": "Vilde Moss | Leverte på tirsdag\nBlekk & Eføy | Utkast, 640 ord\nTeo Vale | Leverte på mandag", "task_reminder": "Påminnelse på torsdag"}'),
  ('teachers', '996ab10fab16736daba731ed91e39f28', '{"entries": [{"body": "Åpne et klasserom og del ut koden. Elevene blir med ved hjelp av den.", "title": "Gjør rommet klart"}, {"body": "En oppgave, en frist og en påminnelse dagen før.", "title": "Gi den første oppgaven"}, {"body": "Elevene kommenterer en linje av en klassekamerat og gir klassepoeng. Ingen rangering.", "title": "Gi hverandre respons"}, {"body": "Til alle som ble ferdige, eller etter en klassekonkurranse.", "title": "Skriv ut diplomer"}], "heading": "Skriveoppgaver for de fire første ukene"}'),
  ('teachers', '777258fc8e04052c341ead978ef62caa', '{"body": "Hver elev har 10 poeng i uken og gir 1 til 3 av dem til en klassekamerats kapittel. Den som skrev det, ser poengene og kommentaren, men aldri hvem de kommer fra. Læreren slår på poengene.", "heading": "Klassepoeng til tekster som skiller seg ut", "point_lines": "Huset i nummer 0 | Vilde Moss | 2\nEt høflig spøkelse | Teo Vale | 1\nLekser ved midnatt | Blekk & Eføy | 0"}'),
  ('teachers', '18e07a03303082afcf03349e19bd5e81', '{"body": "Velg farge, mønster og segl: katten vår eller skolelogoen. Diplomet viser pseudonymet. En lærer kan skrive inn ekte navn på de utskrevne eksemplarene, og {{productName}} lagrer dem aldri.", "heading": "Diplomer til elevene, i skolens egen stil", "class_name": "Kreativ skriving", "person_name": "Vilde Moss", "teacher_name": "Kari Lund", "programme_name": "spøkelseskonkurransen"}'),
  ('teachers', 'ac2d2481e7d95ada318aafd5ea93a2b4', '{"entries": [{"body": "Per skole. Skriv til oss og be om et tilbud.", "title": "Pris"}, {"body": "Ingen ekte navn. Vi lagrer et brukernavn, en e-postadresse og en fødselsdato. De lagres i EU, i Irland.", "title": "Elevenes personopplysninger"}, {"body": "Ingen i klasserommene.", "title": "Annonser"}, {"body": "Alle elever oppgir fødselsdato. En forelder eller foresatt samtykker der loven krever det.", "title": "Alder og samtykke"}, {"body": "Åpent for skoler i hele verden.", "title": "Land"}], "heading": "Dette spør rektor om først"}'),
  ('teachers', '2b684333fbf6f26ad83cd623a3f88b8a', '{"items": [{"answer": "Læreren og elevene i den klassen. Moderatorteamet vårt kan åpne det for å behandle en rapport. Søkemotorer kan ikke se det.", "question": "Hvem kan se det elevene skriver?"}, {"answer": "Med klassekoden eller lenken fra læreren. Læreren kan lage en ny kode når som helst, og da slutter den gamle å virke.", "question": "Hvordan blir elevene med i en klasse?"}, {"answer": "Nei. Alle skoler, offentlige og private, betaler for en lisens for klasserom. Lisensen holder annonser ute av klassen. Elevenes personopplysninger blir aldri solgt.", "question": "Er det gratis for skoler?"}], "heading": "Før den første timen"}'),
  ('teachers', '936264540ba9835e2e31264b502a4658', '{"links": "Skriv | Skrivevisningen elevene bruker | /c/write\nSkuespill | Et stykke for teatergruppen | /c/plays", "heading": "Mer å prøve"}'),
  ('teachers', '440b00a382347de47cf0dd2434c23525', '{"body": "Fortell oss hvilken skole det gjelder, og hvor mange klasser.", "heading": "Åpne et klasserom", "button_label": "Skriv til oss"}'),
  ('teachers', 'db6ce06d1f00bc84a23e833aec09977c', '{"title": "Kreativ skriving for klasser, i et privat rom", "description": "Et privat skriverom for hver klasse. Gi oppgaver med frist, hold konkurranser uten rangering og del ut diplomer. Ingen annonser i klasserommene."}'),
  ('together', 'fdcc4ec694a35f8e34bd548ddb7e2f7c', '{"intro": "Trykk på en linje og se hva leserne sa om den.", "title": "Et skrivefellesskap på nett, der vi snakker om fortellinger linje for linje", "button_label": "Bli med gratis", "member_button_label": "Se forumene"}'),
  ('together', '86d34f7211775db117804c712415bbc3', '{"note": "Ingen kommentar her ennå.", "heading": "Koret i saltgruva, kapittel 1", "talk_lines": "# Mara talte stemmene igjen.\n@bookfox | Hun teller når hun er redd. Fin detalj.\n> @inkwolf · Skribent | Det har hun lært av mormoren sin.\n# Fjorten.\n# Og så, helt nederst i gruva, én til. | open\n@teo_ink | Denne leste jeg to ganger.\n@bookfox | Er det Ilie? Si at det er Ilie.\n> @inkwolf · Skribent | Kapittel 3 vet svaret.\n# Ingen snudde seg.\n@teo_ink | Tre ord, og jeg satte fra meg tekannen."}'),
  ('together', 'a07bff484dc9d4c704a1bb5a2d0395aa', '{"body": "Forumene er åpne for alle. Et rom er en gruppes eget sted, med egne regler.", "heading": "Skriveforum og rom", "left_link": "Se forumene | /forums", "left_intro": "Ta for eksempel med:", "left_lines": "Bytte: to kapitler mot to kapitler | Respons\nEn skurk som tror han har rett | Skrivetips\nHva leser du på vei til jobben? | Lesing", "left_title": "Snakk i forumene", "right_link": "Se hvordan rom fungerer | /spaces", "right_intro": "Et rom kan handle om:", "right_lines": "Én fortelling | Leserne, ett kapittel om gangen\nÉn sjanger | Fantasy, krim, kjærlighetsbrev\nÉn vane | Et dikt hver tirsdag", "right_title": "Åpne et rom"}'),
  ('together', '2f2fc85d88988dfcb520423fa5b6bbb4', '{"cards": "På én enkelt linje | Leserne kommenterer akkurat de ordene de tenker på, ikke bare på slutten. | message | «… én til.» ; 3 kommentarer | yellow\nMeldinger på dine vilkår | Alle, folk du følger eller ingen kan skrive til deg. | tags | Alle ; Folk jeg følger ; Ingen | sky\nBlokker en person | Den som er blokkert, kan ikke kommentere eller skrive til deg. | lock | Blokkert | green\nEt menneske leser hver rapport | Du trenger ingen konto for å sende en. | flag | Rapporter | pink", "heading": "Respons som gjør neste kapittel bedre"}'),
  ('together', '3288801fd5fb52eabe434202f1146dec', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-postadresse. Aldersgrensen varierer fra land til land.", "title": "Bli med gratis"}, {"body": "En fortelling, et forum eller et rom.", "title": "Velg et sted"}, {"body": "Én linje om én linje er nok.", "title": "Skriv den første kommentaren"}], "heading": "Kom i gang i 3 steg"}'),
  ('together', 'be350e58a63bcb9d14ced090743d3340', '{"items": [{"answer": "På linjene i et publisert kapittel, og i forumene, der skribenter kan bytte kapitler med hverandre.", "question": "Hvor kan jeg få respons på det jeg skriver?"}, {"answer": "Alle som har en konto og kan åpne fortellingen. Skribenten kan slå av kommentarene.", "question": "Hvem kan kommentere en fortelling?"}, {"answer": "Du bestemmer hvem som kan sende deg meldinger: alle, folk du følger eller ingen. Voksne kan aldri sende meldinger til noen under 16 år. Når du er 16 eller 17 år, er meldinger fra voksne slått av til du selv slår dem på.", "question": "Hvem kan sende meg meldinger?"}, {"answer": "Teamet vårt og moderatorene i hvert rom. Et menneske leser hver rapport. Ingen maskin filtrerer det folk skriver.", "question": "Hvem modererer?"}], "heading": "Før du kaster deg inn i samtalen"}'),
  ('together', 'a49854b9dcaf1262df079067be809542', '{"links": "Bokklubber | Start en gruppe | /c/book-clubs\nSkriv | Publiser et første kapittel | /c/write", "heading": "Mer å prøve"}'),
  ('together', '78f59bded7ade4a8a94ec586f4f1ef48', '{"body": "Begynn med linjen du ikke klarer å slutte å tenke på.", "heading": "Bli med i samtalen", "second_label": "Se forumene"}'),
  ('together', '016993b376d3d3340b6ecc448c560b5c', '{"title": "Skrivefellesskap på nett, med respons på teksten", "description": "Bli med i et skrivefellesskap på nett. Kommenter én linje, gi og få respons i forumene og åpne et rom for en sjanger. Et menneske leser hver rapport."}'),
  ('write', '7b63487bb9538c0911e90ee4a7feedfa', '{"note": "Skriv noe, hva som helst. Ingenting lagres før du blir med.", "intro": "Finn dem som vil lese. Leserne følger fortellingen og kommenterer linjene som treffer.", "title": "Skriv fortellinger på nett, ett kapittel om gangen", "button_label": "Bli med gratis", "member_button_label": "Begynn på en fortelling"}'),
  ('write', '414cbbb134c649081e64c97c6f193ab3', '{"body": "", "heading": "Prøv skrivevisningen", "button_label": "Ta vare på teksten: bli med gratis"}'),
  ('write', '27cd1cf7cb2e4f9c02c0c5efbbabd8c0', '{"body": "Ett avsnitt, tre steg.", "note": "Leste det to ganger på bussen.", "heading": "Fra notatappen til kapittel én", "note_by": "@bookfox", "passage": "Mara talte stemmene igjen. Fjorten. Og så, helt nederst i gruva, én til.", "highlight": "Og så, helt nederst i gruva, én til.", "notes_meta": "Notater · 23.14", "notes_label": "I notatappen", "editor_label": "I skrivevisningen", "editor_title": "Femten", "published_label": "Publisert, med en kommentar", "published_title": "Koret i saltgruva · Kapittel 1"}'),
  ('write', '06c2fea64a21e875aed232697a09422d', '{"body": "I Story Atlas ligger karakterer, steder, handling og ideer ved siden av kapitlene. Alt er privat til du viser en del for leserne.", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Fru Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Fru Dobre\nFru Dobre | custom | Ilie Pavel | vet om", "areas": "Karakterer | 10\nRelasjoner | 11\nFortellingens verden | 11\nHandling | 16\nIdeer | 6", "people": "Ana Pavel | mormor\nIon Pavel | tidligere gruvearbeider\nIlie Pavel | den femtende stemmen\nMihai Rus | bussjåfør\nElena Rus | sykepleier\nMara Rus | hovedperson | protagonist\nTeo Stan | bestevenn\nBianca Ene | halspastiller\nFru Dobre | korleder\nCorina Lup | førstesopran", "heading": "Hold styr på alle karakterene", "link_label": "Se Story Atlas"}'),
  ('write', 'd8fa00db9f9d2cea301092a3aa8fd452', '{"cards": "Alle fortellingene på én profil | Under ett pseudonym. Utkastene er private. | cover | Koret i saltgruva | sky\nLesere som kommer tilbake | Følgere får hvert nye kapittel. | message | Kapittel 2 er ute ; Koret i saltgruva | pink\nIngenting blir borte | Alt lagres mens du skriver, på alle enheter. | devices | Lagret ; Lagret ; Lagret | green\nSkribenten beholder alle rettighetene | Ikke noe salg. Ingen KI-trening. | byline | Skrevet av ; deg | yellow", "heading": "Dette får du fra kapittel én"}'),
  ('write', '6a111fcba22b84bc34da5b720155a821', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-postadresse. Aldersgrensen varierer fra land til land.", "title": "Bli med gratis"}, {"body": "Omslaget lages av seg selv.", "title": "Gi fortellingen et navn"}, {"body": "Publiser i dag, eller hold det privat.", "title": "Skriv kapittel én"}], "heading": "Kom i gang i 3 steg"}'),
  ('write', 'b9d268e2bcc5e79b38a38adc80d96528', '{"items": [{"answer": "Ja, det er gratis å skrive på {{productName}}. Fram til abonnementene starter, får alle medlemmer også Premium gratis. [Se abonnementene](/c/plans)", "question": "Er det gratis å skrive?"}, {"answer": "Skribenten eier fortellingen. {{productName}} får bare vise den, og bare til skribenten sletter den. [Vilkår for bruk](/legal/terms)", "question": "Hvem eier fortellingen?"}, {"answer": "Alle som er gamle nok for aldersgrensen til fortellingen. Uten konto ser man starten på hvert kapittel. Fortellinger for voksne er stengt for medlemmer under 18 år.", "question": "Hvem kan lese den?"}], "heading": "Før du begynner"}'),
  ('write', '91ea9119062446186e4e991d5111caa3', '{"links": "Story Atlas | Hold orden på karakterer og steder | /c/story-atlas\nSkuespill | Skriv en scene, så følger oppsettet med | /c/plays\nKokebøker | Oppskrifter og veiledninger, steg for steg | /c/cookbooks", "heading": "Mer å prøve"}'),
  ('write', 'dd9967688a30200231a7fcd1a262559d', '{"body": "", "heading": "Publiser kapittel én", "second_label": "Les skriveguidene"}'),
  ('write', 'fe0b73c58f20dabac81ad0248a3b414d', '{"title": "Skriv og publiser fortellinger på nett, gratis", "description": "Skriv fortellinger, dikt og essay på nett, gratis, ett kapittel om gangen. Alt lagres mens du skriver. Story Atlas holder styr på karakterer og steder."}'),
  ('plans', 'ac36421a8a201dd3ad4ff3d9dfc559bd', '{"intro": "Gratis forblir gratis. Premium er åpent for alle foreløpig. Bli med senest 31. januar 2027 og få Pro gratis i 12 måneder.", "title": "Gratis, Pro og Premium.", "button_label": "Bli med gratis", "title_accent": "Pro og Premium kommer snart.", "member_button_label": "Tilbake til lesingen"}'),
  ('plans', '724edb495ea8e451ea521041f69477f6', '{"items": [{"answer": "Prisene er ikke bestemt, og ingen betaler nå. {{productName}} viser prisene før noe abonnement starter.", "question": "Hva kommer Pro og Premium til å koste?"}, {"answer": "Hvert medlem blir på Gratis eller velger et abonnement. Den som blir med senest 31. januar 2027, får Pro gratis i 12 måneder. Med en invitasjonslenke blir det 24 måneder.", "question": "Hva skjer når prøveperioden er over?"}, {"answer": "Nei. Elever på en skole som har et klasserom, får Premium gratis.", "question": "Betaler elevene?"}], "heading": "Før du velger"}');

-- The version readers see now, and the newest one of each later date (Plans from 1 February 2027).
-- Older versions stay as they were. Blocks and search fields go in one update, because each update of
-- a version checks every language of it again.
with shown_versions as (
  select live.id from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where live.id is not null
  union
  (select distinct on (planned.page_id, planned.show_from) planned.id
   from public.landing_page_versions as planned
   where planned.status = 'published' and planned.show_from > public.romania_today()
   order by planned.page_id, planned.show_from, planned.published_at desc, planned.created_at desc)
),
new_content as (
  select versions.id,
    versions.content || jsonb_build_object('blocks', (
      select jsonb_agg(
        case when translated.words is null then blocks.block
             else blocks.block || jsonb_build_object('nb', translated.words) end
        order by blocks.place)
      from jsonb_array_elements(versions.content -> 'blocks') with ordinality as blocks (block, place)
      left join landing_words as translated on translated.page_slug = pages.slug
        and translated.english_md5 = md5((blocks.block -> 'en')::text)))
    || case when search_words.words is null then '{}'::jsonb
            else jsonb_build_object('search',
              versions.content -> 'search' || jsonb_build_object('nb', search_words.words)) end
      as content
  from public.landing_page_versions as versions
  join shown_versions on shown_versions.id = versions.id
  join public.landing_pages as pages on pages.id = versions.page_id
  left join landing_words as search_words on search_words.page_slug = pages.slug
    and search_words.english_md5 = md5((versions.content -> 'search' -> 'en')::text)
)
update public.landing_page_versions as versions
set content = new_content.content
from new_content
where new_content.id = versions.id and new_content.content is distinct from versions.content;
