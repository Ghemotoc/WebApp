/*
 * Migration: the Danish words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for Denmark (story S1-E18-07; Robert, 23 Dec 2026, 06:45 UTC: Danish is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/da/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: Danish stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in Denmark.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the Danish names.
 *   2. The emergency number, helplines and reporting page for Denmark (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in Danish, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in Danish, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/670-danish-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('da', given.name)
from (values
  ('literary_fiction', 'Litterær fiktion'),
  ('contemporary_fiction', 'Samtidsromaner'),
  ('historical_fiction', 'Historiske romaner'),
  ('family_saga', 'Slægtsromaner'),
  ('coming_of_age', 'Dannelsesromaner'),
  ('womens_fiction', 'Kvindelitteratur'),
  ('psychological_fiction', 'Psykologiske romaner'),
  ('philosophical_fiction', 'Filosofiske romaner'),
  ('political_fiction', 'Politiske romaner'),
  ('biographical_fiction', 'Biografiske romaner'),
  ('religious_fiction', 'Religiøs og spirituel fiktion'),
  ('lgbtq_fiction', 'LGBTQ+-fiktion'),
  ('war_fiction', 'Krigsromaner'),
  ('westerns', 'Westerns'),
  ('sea_stories', 'Fortællinger fra havet'),
  ('action_adventure', 'Action og eventyr'),
  ('humorous_fiction', 'Humoristisk fiktion'),
  ('satire', 'Satire'),
  ('absurdist_fiction', 'Absurd fiktion'),
  ('experimental_fiction', 'Eksperimenterende fiktion'),
  ('magical_realism', 'Magisk realisme'),
  ('short_stories', 'Noveller'),
  ('flash_fiction', 'Kortprosa'),
  ('novellas', 'Kortromaner'),
  ('epistolary_fiction', 'Brevromaner'),
  ('folklore', 'Folkesagn og legender'),
  ('myth_retellings', 'Genfortalte myter'),
  ('fables', 'Fabler'),
  ('holiday_stories', 'Fortællinger til højtiderne'),
  ('crime', 'Krimi'),
  ('mystery', 'Mysterier'),
  ('detective_fiction', 'Detektivromaner'),
  ('cosy_mystery', 'Hyggekrimi'),
  ('police_procedural', 'Politikrimi'),
  ('historical_mystery', 'Historisk krimi'),
  ('noir', 'Noir'),
  ('heist', 'Kupfortællinger'),
  ('thriller', 'Thriller'),
  ('psychological_thriller', 'Psykologisk thriller'),
  ('domestic_thriller', 'Domestic noir'),
  ('legal_thriller', 'Retssalsthriller'),
  ('political_thriller', 'Politisk thriller'),
  ('medical_thriller', 'Medicinsk thriller'),
  ('techno_thriller', 'Teknothriller'),
  ('espionage', 'Spionromaner'),
  ('suspense', 'Spænding'),
  ('horror', 'Gys'),
  ('psychological_horror', 'Psykologisk gys'),
  ('gothic', 'Gotisk'),
  ('ghost_stories', 'Spøgelseshistorier'),
  ('cosmic_horror', 'Kosmisk gys'),
  ('folk_horror', 'Folkegys'),
  ('paranormal', 'Paranormalt'),
  ('vampires', 'Vampyrer'),
  ('shapeshifters', 'Varulve og hamskiftere'),
  ('zombies', 'Zombier'),
  ('fantasy', 'Fantasy'),
  ('epic_fantasy', 'Episk fantasy'),
  ('high_fantasy', 'High fantasy'),
  ('urban_fantasy', 'Urban fantasy'),
  ('dark_fantasy', 'Mørk fantasy'),
  ('historical_fantasy', 'Historisk fantasy'),
  ('romantasy', 'Romantasy'),
  ('sword_and_sorcery', 'Sværd og trolddom'),
  ('cosy_fantasy', 'Hyggelig fantasy'),
  ('portal_fantasy', 'Portalfantasy'),
  ('fairy_tale_retellings', 'Genfortalte eventyr'),
  ('superheroes', 'Superhelte'),
  ('litrpg', 'LitRPG og GameLit'),
  ('science_fiction', 'Science fiction'),
  ('space_opera', 'Rumopera'),
  ('hard_science_fiction', 'Hård science fiction'),
  ('military_science_fiction', 'Militær science fiction'),
  ('cyberpunk', 'Cyberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Dystopi'),
  ('utopian', 'Utopi'),
  ('post_apocalyptic', 'Postapokalyptisk'),
  ('time_travel', 'Tidsrejser'),
  ('alien_contact', 'Møder med rumvæsner'),
  ('alternative_history', 'Kontrafaktisk historie'),
  ('climate_fiction', 'Klimafiktion'),
  ('romance', 'Romantik'),
  ('contemporary_romance', 'Nutidsromantik'),
  ('historical_romance', 'Historisk romantik'),
  ('regency_romance', 'Regency-romantik'),
  ('romantic_comedy', 'Romantisk komedie'),
  ('romantic_suspense', 'Romantisk spænding'),
  ('paranormal_romance', 'Paranormal romantik'),
  ('fantasy_romance', 'Romantisk fantasy'),
  ('science_fiction_romance', 'Romantisk science fiction'),
  ('dark_romance', 'Mørk romantik'),
  ('lgbtq_romance', 'LGBTQ+-romantik'),
  ('sports_romance', 'Sportsromantik'),
  ('erotic_romance', 'Erotisk romantik'),
  ('erotica', 'Erotik'),
  ('young_adult', 'Young adult'),
  ('ya_contemporary', 'Nutidsfortællinger for unge'),
  ('ya_fantasy', 'Fantasy for unge'),
  ('ya_romance', 'Romantik for unge'),
  ('ya_science_fiction', 'Science fiction for unge'),
  ('ya_dystopian', 'Dystopi for unge'),
  ('ya_mystery_thriller', 'Mysterier og thrillere for unge'),
  ('ya_horror', 'Gys for unge'),
  ('ya_paranormal', 'Paranormalt for unge'),
  ('ya_historical', 'Historiske fortællinger for unge'),
  ('new_adult', 'New adult'),
  ('childrens_fiction', 'Skønlitteratur for børn'),
  ('middle_grade', 'For børn på 8 til 12 år'),
  ('picture_books', 'Billedbøger'),
  ('early_readers', 'Letlæsning'),
  ('fairy_tales', 'Eventyr'),
  ('bedtime_stories', 'Godnathistorier'),
  ('animal_stories', 'Fortællinger om dyr'),
  ('childrens_adventure', 'Action og eventyr for børn'),
  ('childrens_fantasy', 'Fantasy for børn'),
  ('childrens_mystery', 'Mysterier for børn'),
  ('school_stories', 'Fortællinger fra skolen'),
  ('funny_stories_for_children', 'Sjove fortællinger for børn'),
  ('lyric_poetry', 'Lyrik'),
  ('free_verse', 'Frie vers'),
  ('sonnets', 'Sonetter'),
  ('haiku', 'Haiku'),
  ('narrative_poetry', 'Fortællende digte'),
  ('epic_poetry', 'Episk poesi'),
  ('prose_poetry', 'Prosadigte'),
  ('ballads', 'Ballader'),
  ('odes', 'Oder'),
  ('elegies', 'Elegier'),
  ('epigrams', 'Epigrammer'),
  ('spoken_word', 'Spoken word'),
  ('love_poetry', 'Kærlighedsdigte'),
  ('nature_poetry', 'Naturdigte'),
  ('spiritual_poetry', 'Spirituelle digte'),
  ('political_poetry', 'Politiske digte'),
  ('humorous_poetry', 'Humoristiske digte'),
  ('experimental_poetry', 'Eksperimenterende poesi'),
  ('poetry_for_children', 'Digte for børn'),
  ('erotic_poetry', 'Erotiske digte'),
  ('plays', 'Skuespil'),
  ('screenplays', 'Filmmanuskripter'),
  ('monologues', 'Monologer'),
  ('personal_essays', 'Personlige essays'),
  ('literary_essays', 'Litterære essays'),
  ('humorous_essays', 'Humoristiske essays'),
  ('memoir', 'Erindringer'),
  ('autobiography', 'Selvbiografi'),
  ('biography', 'Biografi'),
  ('letters_and_diaries', 'Breve og dagbøger'),
  ('travel_writing', 'Rejselitteratur'),
  ('nature_writing', 'Natur og miljø'),
  ('food_writing', 'Mad og drikke'),
  ('history', 'Historie'),
  ('military_history', 'Militærhistorie'),
  ('true_crime', 'Virkelige forbrydelser'),
  ('philosophy', 'Filosofi'),
  ('religion_and_spirituality', 'Religion og spiritualitet'),
  ('psychology', 'Psykologi'),
  ('self_help', 'Selvhjælp'),
  ('health_and_wellbeing', 'Sundhed og trivsel'),
  ('parenting_and_family', 'Forældre og familie'),
  ('popular_science', 'Populærvidenskab'),
  ('politics_and_society', 'Politik og samfund'),
  ('cultural_criticism', 'Kulturkritik'),
  ('literary_criticism', 'Litteraturkritik'),
  ('arts_and_music', 'Kunst og musik'),
  ('film_and_television', 'Film og tv'),
  ('sport', 'Sport'),
  ('business_and_economics', 'Erhverv og økonomi'),
  ('writing_and_craft', 'Skrivning og skrivekunst'),
  ('cookery', 'Madlavning'),
  ('crafts_and_making', 'Håndarbejde og håndværk'),
  ('home_and_garden', 'Hus og have')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'da';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('da', given.name)
from (values
  ('feel_good', 'Livsbekræftende'),
  ('sad', 'Trist'),
  ('scary', 'Uhyggelig'),
  ('raw', 'Rå'),
  ('twisty', 'Fuld af overraskelser'),
  ('dark', 'Mørk'),
  ('hopeful', 'Håbefuld'),
  ('cosy', 'Hyggelig'),
  ('funny', 'Sjov'),
  ('romantic', 'Romantisk'),
  ('tense', 'Anspændt'),
  ('nostalgic', 'Nostalgisk')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'da';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'da', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Kærlighed'),
  ('Marriage', 'Ægteskab'),
  ('Family', 'Familie'),
  ('Childhood', 'Barndom'),
  ('Youth', 'Ungdom'),
  ('Old age', 'Alderdom'),
  ('Friendship', 'Venskab'),
  ('Death', 'Død'),
  ('Grief', 'Sorg'),
  ('Faith', 'Tro'),
  ('Nature', 'Natur'),
  ('The sea', 'Havet'),
  ('Animals', 'Dyr'),
  ('War', 'Krig'),
  ('Revolution', 'Revolution'),
  ('History', 'Historie'),
  ('Politics', 'Politik'),
  ('Power', 'Magt'),
  ('Social class', 'Social klasse'),
  ('Poverty', 'Fattigdom'),
  ('Wealth', 'Rigdom'),
  ('Rural life', 'Livet på landet'),
  ('City life', 'Livet i byen'),
  ('Women''s lives', 'Kvinders liv'),
  ('Injustice', 'Uretfærdighed'),
  ('Crime', 'Forbrydelse'),
  ('Justice', 'Retfærdighed'),
  ('Revenge', 'Hævn'),
  ('Honour', 'Ære'),
  ('Betrayal', 'Forræderi'),
  ('Jealousy', 'Jalousi'),
  ('Ambition', 'Ambition'),
  ('Morality', 'Moral'),
  ('Guilt', 'Skyldfølelse'),
  ('Madness', 'Vanvid'),
  ('Dreams', 'Drømme'),
  ('Memory', 'Minder'),
  ('Exile', 'Eksil'),
  ('Homeland', 'Hjemland'),
  ('Emigration', 'Udvandring'),
  ('National identity', 'National identitet'),
  ('Freedom', 'Frihed'),
  ('Slavery', 'Slaveri'),
  ('Colonialism', 'Kolonialisme'),
  ('Adventure', 'Eventyr og oplevelser'),
  ('Journey', 'Rejse'),
  ('The supernatural', 'Det overnaturlige'),
  ('Myth', 'Myte'),
  ('Legend', 'Legende'),
  ('Magic', 'Magi'),
  ('Heroes', 'Helte'),
  ('Humour', 'Humor'),
  ('Melancholy', 'Melankoli'),
  ('Loneliness', 'Ensomhed'),
  ('Art and artists', 'Kunst og kunstnere'),
  ('Education', 'Uddannelse'),
  ('Science', 'Videnskab'),
  ('Mysticism', 'Mystik'),
  ('Desire', 'Begær'),
  ('Beauty', 'Skønhed'),
  ('Time', 'Tid'),
  ('Seasons', 'Årstider'),
  ('Mountains', 'Bjerge'),
  ('Folk tradition', 'Folketradition'),
  ('Ancient world', 'Oldtiden'),
  ('Middle Ages', 'Middelalderen'),
  ('16th century', '1500-tallet'),
  ('17th century', '1600-tallet'),
  ('18th century', '1700-tallet'),
  ('19th century', '1800-tallet'),
  ('20th century', '1900-tallet'),
  ('public domain', 'fri af ophavsret')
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
  ('DK', 'emergency', 1, 'Alarm 112', '112', 'https://politi.dk/en/contact-the-police/emergency-112', null, null, 'High'),
  ('DK', 'child_helpline', 1, 'BørneTelefonen (under 18)', '116 111', 'https://bornetelefonen.dk/', '24/7', '24/7', 'High'),
  ('DK', 'csam_hotline', 1, 'AnmeldDet (Red Barnet)', null, 'https://redbarnet.dk/anmelddet/', 'Online', 'Online', 'High'),
  ('DK', 'crisis_youth', 1, 'Livslinien', '70 201 201', 'https://www.livslinien.dk/', '09:00–05:00', 'Zilnic, 09:00 până la 05:00', 'High')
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
select pg_temp.add_translation('help_page', given.page_key, 'da',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Kom godt i gang$w$, 'Begynd her', false,
   $w$## Din konto

Bliv medlem med en e-mailadresse, Google, Microsoft eller Discord. Oplys hele fødselsdatoen, og vælg et brugernavn. Et pseudonym kan du tilføje senere.

## Skriv den første fortælling

1. Åbn **Skriv**, og vælg **Ny fortælling**.
2. Giv den en titel, en bagsidetekst, en kategori, et sprog og en aldersgrænse.
3. Skriv kapitel et. Kladden bliver gemt, mens du skriver, og er privat, indtil du publicerer.

## Læs

Find fortællinger efter kategori, popularitet eller dato i [Læs](/discover). Følg en skribent for at få besked om nye kapitler.

## Mangler du noget andet?

Læs, [hvordan rapportering fungerer](/help/reporting-and-safety), eller [skriv til os](/contact).$w$),
  ('how-to-block-someone', $w$Bloker nogen$w$, 'Sådan gør du', false,
   $w$En blokering virker med det samme, og den anden får det ikke at vide.

## Bloker fra en profil

1. Åbn personens profil.
2. Under **Er der noget galt her?** trykker du på **Bloker** med personens navn.
3. Tryk på **Bloker** igen for at bekræfte.

## Bloker fra en chat

Åbn chatten i **Indbakke**, åbn **Mere**, og tryk på **Bloker**.

## Det gør en blokering

- I kan ikke se hinandens profiler, fortællinger eller kapitler.
- Ingen af jer kan følge den anden. Hvis I følger hinanden, holder det op.
- Personen kan ikke sende dig beskeder.

## Ophæv en blokering

Tryk på **Ophæv blokeringen** på personens profil, eller åbn **Blokerede konti** i [Indstillinger](/settings#privacy).

Er der nogen, der bryder reglerne? [Rapportér personen](/help/how-to-report-something) også, så en moderator kan gribe ind.$w$),
  ('how-to-change-username-and-avatar', $w$Skift brugernavn, pseudonym eller avatar$w$, 'Sådan gør du', false,
   $w$De ligger i [Indstillinger](/settings#profile) under **Profil**. Andre kan se dem, så du behøver aldrig at bruge dit rigtige navn.

## Brugernavn

Andre finder og nævner dig ved dit brugernavn. Det har 3 til 30 tegn og ingen mellemrum. Skriv et nyt, og tryk på **Gem**. Du kan skifte det én gang hver 30. dag, og siden viser den næste dato.

## Pseudonym

Et pseudonym er valgfrit. Det vises på fortællingerne i stedet for brugernavnet. Hvis feltet er tomt, vises brugernavnet. Det kan også skiftes én gang hver 30. dag.

## Hvis et navn bliver afvist

Navne med bandeord og navne, der ligner vores team, er spærret. Hvis vi tager fejl, så tryk på **Bed en moderator om at se på det**.

## Avatar

1. Find **Avatar**, og vælg ansigt, hår, briller og farver, eller tryk på **Overrask mig**.
2. Tryk på **Gem avataren**.

Avatarer er tegnede, så du skal ikke uploade et foto. Vil du tilbage til initialer, så tryk på **Brug initialer i stedet**. Vælg cirklen bag dem under **Initialernes farve**.

## Overskrift og bio

Overskriften er én linje under navnet på højst 80 tegn. Bioen kan have op til 300. Begge er offentlige, så skriv ikke adresse, skole eller telefonnummer.$w$),
  ('how-to-choose-who-reads', $w$Vælg, hvem der læser en fortælling, gør den færdig, eller tag den ned$w$, 'Sådan gør du', false,
   $w$Skribenten bestemmer, hvem der læser en fortælling, og kan altid ændre det.

## Vælg, hvem der kan læse den

Åbn **Indstillinger for fortællingen**, og find **Hvem kan læse den**.

- **Offentlig**: findes i Læs, søgningen, emneord og på profilen.
- **Ikke listet**: kun dem med linket kan læse den.
- **Privat**: kun skribenten kan læse den, også selv om der er kapitler ude.

## Markér en fortælling som afsluttet

Når du publicerer det sidste kapitel, slår du **Dette er det sidste kapitel** til. Så vises fortællingen som **Afsluttet**. Vil du skrive mere, sætter du **Status** tilbage til **I gang** i **Indstillinger for fortællingen**.

## Tag et kapitel ned

Åbn kapitlets menu i **Administrer kapitler**, og tryk på **Afpublicer**. Læserne kan ikke åbne det længere. Kommentarerne bliver skjult, ikke slettet.

## Slet et kapitel

Tryk på **Slet** i den samme menu. Kapitlet forsvinder for læserne med det samme. Det ligger under **Slettet for nylig** i 30 dage, og **Gendan** henter det tilbage. Derefter er det væk for altid.

## Slet en fortælling

1. Find **Slet denne fortælling** i **Indstillinger for fortællingen**, og tryk på **Slet fortællingen**.
2. Skriv titlen for at bekræfte.

Kapitler, kommentarer og noter forsvinder også. **Fortryd** virker i 30 dage. Vil du beholde en kopi, så [download fortællingen](/help/how-to-download-data) først.$w$),
  ('how-to-class-space', $w$Kom med i et klasserum, eller styr et$w$, 'Sådan gør du', false,
   $w$Et privat rum for én skoleklasse. Intet i det er offentligt, og der er ingen annoncer eller sponsorer.

## Kom med som elev

1. Åbn det link, læreren har delt, eller åbn **Sammen** i topmenuen, og vælg **Kom med i en klasse**.
2. Skriv den **Klassekode**, du har fået af læreren. Du behøver ikke at skrive bindestregerne.
3. Tryk på **Find klassen** og så på **Kom med i klassen**.

Er du ny her? Klassekoden er også en invitation: Bliv medlem med den, så åbner klassen, så snart kontoen er oprettet.

## Styr et som lærer

1. Åbn [Indstillinger](/settings), og find **Lærermærke**. Bekræft en e-mailadresse fra skolen, eller upload et bevis på, at du underviser. Vi kontrollerer beviset på cirka to arbejdsdage.
2. Opret klasserummet, og lav en klassekode.
3. Del koden, eller udskriv arket med invitationen til klassen.

Læreren modererer. Klassen deler fortællinger, holder skrivekonkurrencer og får diplomer.$w$),
  ('how-to-comments-and-reactions', $w$Kommentarer, likes og reaktioner$w$, 'Sådan gør du', false,
   $w$Fortæl skribenterne, hvad du synes. Vær venlig: Et menneske læser hver rapport.

## Synes godt om et kapitel

Sidst i et kapitel trykker du på **Synes godt om kapitlet**.

## Kommentér

1. Under kapitlet skriver du i **Skriv en kommentar**.
2. Hvis den afslører noget, sætter du kryds ved **Skjul som spoiler**.
3. Tryk på **Send kommentaren**.

Vil du kommentere et enkelt afsnit, så brug **Kommenter dette afsnit** ved siden af det. Vil du svare nogen, så tryk på **Svar** under kommentaren.

## Reagér

Tryk på **Tilføj en reaktion** på en kommentar, og vælg en: Hjerte, Ild, Latter, Wow, Trist eller Stjerne. Tryk på den igen for at fjerne den.

## Skribenter

I **Indstillinger for fortællingen** har **Hvem kan kommentere** tre valg: **Alle**, **Kun følgere** eller **Ingen**. **Sæt nye kommentarer på pause** stopper nye i en periode. Kommentarer, der bryder reglerne, kan [rapporteres](/help/how-to-report-something).$w$),
  ('how-to-covers-and-pictures', $w$Omslag og billeder$w$, 'Sådan gør du', false,
   $w$Alle fortællinger har et omslag, og der kan være billeder i kapitlerne. Et billede vises, så snart det er uploadet.

## Vælg et omslag

- **Automatisk omslag**: laves ud fra titlen. Du skal ikke gøre noget.
- **Tegn et omslag**: Vælg en af baggrundene og så **Skift farverne**, hvis du vil. Det kræver ingen rettigheder til billeder og vises med det samme.
- **Upload et billede**: Gem fortællingen først, og upload så billedet i **Indstillinger for fortællingen**.
- **Canva**: Forbind en Canva-konto i **Indstillinger for fortællingen**, og design omslaget der. Tryk på Return i Canva for at hente det tilbage.

Du kan altid skifte omslaget i **Indstillinger for fortællingen**.

## Skift, hvordan titlen ser ud

Under **Udseende** vælger du **Etiket**, **Stor titel**, **Forbogstav**, **Billede** eller **Eget**. **Eget** viser det uploadede billede uden titel. Tryk på **Brug det automatiske omslag** for at gå tilbage.

## Tilføj et billede i et kapitel

1. Sæt markøren der, hvor billedet skal være, i kapiteleditoren.
2. Tryk på **Indsæt**, vælg **Billede**, og vælg filen.
3. Skriv alt-teksten (skal udfyldes): en kort beskrivelse til læsere, der ikke kan se billedet.

## Det er tilladt

- Steder, ting, tegninger og design.
- Aldrig et billede af et virkeligt menneske.
- Kun billeder, du selv har lavet eller har ret til at bruge.

## Når et billede bryder reglerne

Tryk på **Rapportér**, så ser en moderator på billedet samme dag. Et billede, der bryder reglerne, bliver skjult eller fjernet, og den, der har uploadet det, får at vide hvorfor.$w$),
  ('how-to-delete-account', $w$Slet kontoen$w$, 'Sådan gør du', false,
   $w$Du kan altid slette kontoen på webstedet.

## Før du begynder

Vil du beholde det, du har her, så [download data og fortællinger](/help/how-to-download-data) først. Fortællinger, kapitler, kladder, kommentarer og beskeder bliver slettet sammen med kontoen.

## Slet den

1. Åbn [Indstillinger](/settings#delete-account), og find **Slet kontoen**.
2. Tryk på **Slet kontoen**.
3. **Log ind igen for at bekræfte**, så ingen andre kan gøre det på en enhed, hvor du stadig er logget ind.
4. Skriv brugernavnet for at bekræfte.
5. Tryk på **Slet om 14 dage**.

Kontoen lukker med det samme, og ingen kan se profilen. Vi sletter den for altid 14 dage senere.

## Har du ombestemt dig?

Log ind inden for de 14 dage, og vælg **Behold kontoen**. Derefter kan kontoen ikke komme tilbage.

Indlæg i forummerne bliver stående under »Slettet konto«, så samtalerne stadig giver mening. Slet selv et indlæg først, hvis det også skal væk.$w$),
  ('how-to-download-data', $w$Download data og fortællinger$w$, 'Sådan gør du', false,
   $w$Tag alt med dig, når du vil.

## Download alt

1. Åbn [Indstillinger](/settings#download-my-data), og find **Download data**.
2. Tryk på **Bed om dataene**, og hold fanen åben. En notifikation siger til, når filen er klar.
3. Tryk på **Download ZIP**, mens du er logget ind.

ZIP-filen indeholder hver fortælling som Word-fil og PDF og en datafil (JSON), som andre apps kan læse: kapitler og kladder, kommentarer, de beskeder, du har sendt, hylderne i biblioteket, kontoen og indstillingerne.

## Download én fortælling

Under **Download fortællinger** i [Indstillinger](/settings#download-my-stories) vælger du en fortælling og så **Word**, **PDF** eller **Begge dele** og trykker på **Hent filerne**. Afsluttede fortællinger kan også blive til en EPUB til e-bogslæsere.

Linket til download virker i syv dage, kun mens du er logget ind. Du kan altid lave en ny kopi.$w$),
  ('how-to-follow-writers', $w$Følg skribenter og fortællinger$w$, 'Sådan gør du', false,
   $w$Følg en skribent eller en fortælling for at få besked om nye kapitler.

## Følg en skribent

1. Åbn skribentens profil fra navnet på en fortælling eller en kommentar.
2. Tryk på **Følg**. Nu står der **Følger** på knappen.
3. Nye kapitler giver nu en notifikation. Tryk på **Følger** igen for at stoppe.

## Følg en fortælling

1. Åbn fortællingens side.
2. Tryk på **Følg fortællingen** for kun at få besked om nye kapitler i den.

## Notifikationer

Nye kapitler vises i **Indbakke**. Under **Notifikationer** i [Indstillinger](/settings#notifications) vælger du, hvilke der også kommer på e-mail.$w$),
  ('how-to-forums-and-spaces', $w$Forummer og rum$w$, 'Sådan gør du', false,
   $w$Forummer er til at tale om at skrive og læse. Rum er mindre grupper, som medlemmer opretter.

## Begynd en tråd

1. Åbn **Sammen** i topmenuen, så **Forummer**, og vælg et forum.
2. Vælg **Ny tråd**, giv den en titel, og skriv det første indlæg.
3. Tryk på **Læg tråden op**.

Svar på en tråd med **Svar** nederst.

## Kom med i et rum

Åbn et rum, og tryk på **Kom med i rummet**. Nogle lukker folk ind med det samme, og i andre skal ejeren godkende.

## Opret et rum

1. Åbn **Sammen**, så **Rum**, og vælg **Opret et rum**.
2. Giv det et navn, en beskrivelse og regler, hvis du vil. Vælg, hvem der kan læse, hvem der kan skrive, og hvordan man kommer med.
3. Tryk på **Opret rummet**. Som ejer kan du vælge moderatorer, der hjælper.

Rum holder aldersgrupper adskilt: Et rum, som en person under 16 har oprettet, tager kun medlemmer under 16, og et rum, som en person på 16 eller derover har oprettet, tager kun medlemmer på 16 og derover.$w$),
  ('how-to-log-in', $w$Log ind, og kom tilbage til en konto$w$, 'Sådan gør du', false,
   $w$Der er flere veje ind, så en glemt adgangskode betyder aldrig en tabt konto.

## Log ind uden adgangskode

1. Åbn [Log ind](/sign-in), og skriv den e-mailadresse, kontoen bruger.
2. Tryk på **Send mig et link** eller **Send mig en kode**.
3. Åbn linket, eller skriv koden på 6 cifre. Begge virker i en time.

Kommer der ikke noget? Se i spam eller reklamer, og send det så igen.

## Nulstil adgangskoden

1. Tryk på **Har du glemt adgangskoden?** på siden, hvor du logger ind.
2. Skriv e-mailadressen, og tryk på **Send linket**.
3. Åbn linket, og vælg en ny adgangskode. Linket virker én gang, i en time.

En ny adgangskode logger alle andre enheder ud.

## Log ind med Google, Microsoft eller Discord

Tryk på knappen med det navn på siden, hvor du logger ind. Vil du knytte en af dem til en konto, så åbn [Indstillinger](/settings#ways-to-log-in), og find **Måder at logge ind på**.

## Brug en adgangsnøgle

En adgangsnøgle åbner kontoen med et fingeraftryk, et ansigt eller enhedens pinkode. Tilføj en under **Måder at logge ind på** med **Tilføj en adgangsnøgle**. Næste gang trykker du på **Brug en adgangsnøgle**.

## For mange forkerte forsøg

Login holder pause i nogle minutter. Siden siger, hvornår du kan prøve igen. Du kan nulstille adgangskoden med det samme.

## En anden er logget ind

Åbn **Enheder, der er logget ind** i [Indstillinger](/settings#account), log den enhed ud, du ikke kender, og skift adgangskoden.

Kan du stadig ikke komme ind? [Skriv til os](/contact).$w$),
  ('how-to-messages', $w$Beskeder$w$, 'Sådan gør du', false,
   $w$Private beskeder er mellem to personer. Moderatorerne læser dem kun, når en af de to rapporterer en besked.

## Begynd en chat

1. Åbn **Indbakke**, og tryk på **Ny chat**.
2. Vælg en person på listen. Den viser dem, du følger, og som kan få beskeder.
3. For alle andre åbner du profilen og trykker på **Besked**.

## Beskedanmodninger

Den første besked fra en, du ikke følger, lander under **Anmodninger**. Personen kan ikke sende mere, før du trykker på **Godkend anmodningen**. **Slet anmodningen** fjerner den i stilhed. **Nej tak** sender et kort, venligt svar, og personen kan ikke spørge igen i 30 dage.

## Hvem der kan skrive til dig

Vælg det under **Hvem kan skrive til dig** i [Indstillinger](/settings#messages). Voksne begynder med **Alle**, og medlemmer under 18 begynder med **Dem, du følger**.

- Voksne kan aldrig sende beskeder til nogen under 16.
- Når du er 16 eller 17, er beskeder fra voksne slået fra, medmindre du slår dem til.

## Er der noget galt?

Åbn **Mere** i chatten for at blokere eller rapportere. Se [Bloker nogen](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Aldersgrænser og mærkning$w$, 'Sådan gør du', false,
   $w$Aldersgrænsen siger, hvem en fortælling er for. Ingen ser en fortælling med en aldersgrænse over deres egen alder.

## De tre aldersgrænser

- **For alle**: for alle, der er gamle nok til at blive medlem, og kan bruges i en klasse. Kan indeholde mild vold og fare, nogle bandeord, romantik uden seksuelle detaljer, triste eller uhyggelige temaer.
- **Unge voksne**: for læsere, der er fyldt 16. Kan indeholde grove bandeord, mere intens vold, sex, der bliver nævnt, men ikke beskrevet, stoffer og alkohol. Kan også indeholde selvskade, der er behandlet med omtanke, med en indholdsnote, hvor der er brug for det.
- **Voksne**: for læsere, der er fyldt 18. Kan indeholde udførligt beskrevet sex mellem voksne, grafisk vold og genren Erotik, som altid giver aldersgrænsen Voksne.

Skribenter under 16 kan kun vælge For alle. Skribenter under 18 kan vælge For alle eller Unge voksne.

## Vælg aldersgrænsen

1. Når du begynder på en fortælling, eller senere i **Indstillinger for fortællingen**, finder du **Mærkning**.
2. Vælg **Aldersgrænse**.
3. Ved Unge voksne og Voksne sætter du kryds ved alle de grunde, der passer, for eksempel groft sprog eller mørke temaer. Læserne ser grundene, før de begynder.

## Den øvrige mærkning

- **Fanfiktion** og **Parodi**, når fortællingen bygger på en andens værk.
- **Handler om overgreb eller tvang**: kræver aldersgrænsen Unge voksne eller Voksne og en indholdsnote.
- **Indholdsnote**: nogle få af dine egne ord om, hvad der er i fortællingen.
- **Har du brugt AI?**: Fortæl, om og hvordan AI har hjulpet.

Hvis en moderator mener, at en aldersgrænse er forkert, kan moderatoren ændre den og fortælle dig hvorfor. Moderatorerne ændrer aldrig ordene i fortællingen.$w$),
  ('how-to-reading-settings', $w$Læseindstillinger$w$, 'Sådan gør du', false,
   $w$Gør kapitlerne lettere at læse. Valgene gælder for alle kapitler på alle enheder.

## Skift dem

1. Åbn et kapitel.
2. Tryk på **Læseindstillinger** (knappen **Aa**).
3. Skift det, du vil. Kapitlet ændrer sig med det samme, og valgene bliver gemt af sig selv.

## Det kan du ændre

- **Skrifttype**: Literata, Inter, OpenDyslexic eller Atkinson.
- **Tekststørrelse**: større eller mindre, eller **Brug enhedens størrelse**.
- **Linjeafstand**: Tæt, Normal eller Luftig.
- **Linjebredde**: Smal, Mellem eller Bred.
- **Papir**: Hvidt, Sepia, Gråt eller Sort. **Nat efter klokken** skifter til nat mellem to klokkeslæt, du vælger.
- **Tid tilbage**: Vis, hvor mange minutter der er tilbage af kapitlet, i bjælken eller på siden.
- **Læselineal**: et felt, der følger den linje, du læser.

Knappen til dag og nat i sidefoden ændrer resten af webstedet.$w$),
  ('how-to-report-something', $w$Rapportér noget$w$, 'Sådan gør du', false,
   $w$Rapportér alt, der bryder reglerne eller loven. Et menneske blandt moderatorerne læser hver rapport.

## Rapportér fra appen

1. Find knappen **Rapportér** ved siden af fortællingen, kapitlet, kommentaren, profilen, billedet, beskeden, tråden, indlægget eller rummet.
2. Under **Hvorfor?** vælger du den grund, der passer bedst.
3. Skriv nogle få ord under **Er der andet? (valgfrit)**, hvis det hjælper.
4. Tryk på **Send rapporten**.

Den, du rapporterer, får ikke at vide, hvem der har rapporteret.

## Uden en konto

Alle kan bruge den [offentlige formular til rapporter](/report). Myndigheder sender påbud om fjernelse gennem den samme formular.

## Det sker der bagefter

En moderator træffer en afgørelse og giver dig besked. Følg hver rapport i [Rapporter og afgørelser](/my-reports). [Rapportering og sikkerhed](/help/reporting-and-safety) forklarer afgørelser og klager.

Er du i fare lige nu? Ring til det lokale alarmnummer. I EU er det 112.$w$),
  ('how-to-run-class-competitions', $w$Klassekonkurrencer, point og diplomer$w$, 'Sådan gør du', false,
   $w$Disse værktøjer virker i et [klasserum](/help/how-to-class-space). Kun klassens lærer starter og styrer dem.

## Hold en konkurrence

1. Vælg **Klassetrin** i klassens indstillinger.
2. Tryk på **Begynd en klassekonkurrence** på klassens side.
3. Giv den et navn, datoer og 1 til 6 kriterier, og tryk så på **Åbn konkurrencen**.
4. Når den slutter, trykker du på **Bedøm bidragene** og giver hvert bidrag point.
5. Vælg én Vinder og eventuelle Finalister, og tryk så på **Publicer resultaterne**. Derefter kan resultaterne ikke ændres.

Læreren vælger altid vinderen. Det gør appen aldrig. Under 8. klassetrin er der ingen Vinder eller Finalist, og alle elever, der er med, er Deltager.

## Deltag i en konkurrence som elev

Åbn klassens side, og tryk på **Deltag i konkurrencen**. Det er frivilligt at deltage, og du kan trække dig, indtil den lukker. Kriterierne står på det samme kort fra begyndelsen.

## Giv klassepoint

Klassepoint er slået fra, indtil læreren slår dem til. Så får hver elev point hver uge til at give til klassekammeraternes kapitler.

1. Læs en klassekammerats kapitel til ende.
2. Vælg pointene, skriv en kort hilsen, hvis du vil, og tryk på **Giv point**.

Skribenten ser pointene og hilsenen, men aldrig, hvem der har givet dem. Kun læreren ser det samlede antal, og der er ingen rangliste. Point, der ikke er givet søndag kl. 23.59 rumænsk tid, går tabt.

## Underskriv diplomer

Når resultaterne er publiceret, trykker du på **Udsted diplomer**, tjekker listen og trykker på **Godkend og underskriv**. Lærerens navn står på hvert diplom.

På diplomet står pseudonymet, eller brugernavnet, hvis der ikke er noget pseudonym. Vil du have diplomer på papir med rigtige navne, så brug **Eksportér med rigtige navne**. Navnene kommer kun i PDF-filerne, og vi gemmer dem aldrig.

## Find eller kontrollér et diplom

Eleverne finder deres i [Indstillinger](/settings) under **Diplomer**. Hvert diplom viser en webadresse og en kode. Alle kan åbne adressen og skrive koden for at se, om diplomet er ægte.$w$),
  ('how-to-schedule-chapters', $w$Planlæg kapitler$w$, 'Sådan gør du', false,
   $w$Skriv på forhånd, og lad kapitlerne udkomme af sig selv på en dag og et klokkeslæt, du vælger.

## Planlæg et kapitel

1. Åbn kapitlet i editoren.
2. Tryk på **Publicer kapitlet**. Under **Hvornår skal det publiceres?** vælger du **Senere**.
3. Vælg dato og klokkeslæt. Tiden er den, der gælder på denne enhed, og kapitlet udkommer inden for 5 minutter fra tidspunktet.
4. Tryk på **Planlæg kapitlet**.

**Administrer kapitler** viser det som **Planlagt** med det tidspunkt, det udkommer. Du kan planlægge op til et år frem.

## Skift tidspunkt, eller annuller

Åbn kapitlet, vælg et nyt tidspunkt, og planlæg det igen, eller tryk på **Annuller planlægningen** for at beholde det som kladde.

## Skift rækkefølgen

Træk et kapitel i håndtaget i **Administrer kapitler**, eller tryk på **Tidligere** eller **Senere**. Kapitlernes numre følger rækkefølgen. Vi spørger, før et publiceret kapitel bliver flyttet, for læserne ser de nye numre med det samme.$w$),
  ('how-to-start-a-story', $w$Begynd på en fortælling, og publicer et kapitel$w$, 'Sådan gør du', false,
   $w$En fortælling begynder som en privat kladde, der er skjult, indtil et kapitel er publiceret.

## Begynd på fortællingen

1. Åbn [Skriv](/write), og vælg **Ny fortælling**. Formularen har korte trin, og **Næste** åbner det næste.
2. Giv den en titel og en bagsidetekst: nogle få linjer, som læserne ser, før de åbner den.
3. Vælg fortællingens sprog, en kategori og nogle få emneord.
4. Vælg en aldersgrænse. [Aldersgrænser og mærkning](/help/how-to-ratings-and-labels) forklarer dem hver især.
5. Vælg et omslag, eller behold det automatiske. [Omslag og billeder](/help/how-to-covers-and-pictures) viser mulighederne.
6. Vælg, hvem der kan læse den: **Offentlig**, **Ikke listet** (kun dem med linket) eller **Privat**.
7. Tryk på **Opret, og skriv kapitel et**.

## Skriv og publicer kapitel et

1. Skriv kapitlet. Kladden bliver gemt, mens du skriver. Vent på »Gemt«, før du går.
2. Tryk på **Publicer kapitlet**, behold **Nu**, og bekræft.
3. En offentlig fortælling kan nu ses af læserne. Følgerne får en notifikation, når **Sig det til følgerne** er slået til.

## Tilføj flere kapitler

Fra [Skriv](/write) åbner du fortællingens **Administrer kapitler** og vælger **Nyt kapitel**. Vil du publicere senere, så se [Planlæg kapitler](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Planlæg en fortælling med Story Atlas$w$, 'Sådan gør du', false,
   $w$Story Atlas samler planen for hver fortælling ved siden af kapitlerne. Kun du ser den.

## Åbn det

1. Åbn [Skriv](/write).
2. Tryk på **Story Atlas** øverst, og vælg så fortællingen.
3. Vælg et afsnit på listen, og begynd at udfylde det. Det bliver gemt, mens du skriver.

## Afsnittene

- **Kort overblik**: hvad fortællingen handler om, hvor lang den skal være, og hvor langt du er.
- **Karakterer**: alle i fortællingen, med noter og billeder.
- **Relationer**: hvordan karaktererne hænger sammen, som liste, kort eller stamtræ. Tilføj en relation på en karakter, så vises den hos begge.
- **Fortællingens verden**: steder, ting, grupper og regler.
- **Handling**: planen for kapitlerne, i rækkefølge.
- **Idéer**: noter, du kan vende tilbage til.
- **Markedsføring**: salgstalen, en bagsidetekst og noter om udgivelsen.
- **Læsere**: hvad læserne kan se.

Planen er privat, indtil et område er slået til under **Læsere**. Så vises det område sammen med den publicerede fortælling. Planen følger med fortællingen, når du [downloader dine data](/help/how-to-download-data).$w$),
  ('how-to-use-the-library', $w$Saml fortællinger i biblioteket$w$, 'Sådan gør du', false,
   $w$Biblioteket gemmer de fortællinger, du læser, og det sted, hvor du stoppede.

## Gem en fortælling

1. Åbn fortællingens side, og tryk på **Læg i biblioteket**.
2. Under **Bibliotek** vælger du **Gemt til senere**.

Nu står der **I biblioteket** på knappen.

## Find den igen

Åbn **Bibliotek** i topmenuen. Der er fire faner:

- **Hylder**: de boghylder, du laver.
- **Læselister**: fortællinger sorteret i **Læser nu**, **Gemt** og **Læst færdig**.
- **Følger**: de skribenter, fortællinger, genrer og emneord, du følger.
- **Historik**: de fortællinger, du er begyndt på. Tryk på **Fortsæt** for at læse videre fra det samme sted.

En fortælling, du åbner, lander af sig selv under **Læser nu**. En, du læser til ende, lander under **Læst færdig**.

## Lav en boghylde

En boghylde samler fortællinger, der hører sammen.

1. Tryk på **Læg i biblioteket** på en fortællings side og så på **Ny boghylde**.
2. Skriv et navn, og tryk på **Lav boghylden**. Fortællingen kommer på hylden.

Vil du tilføje en fortælling mere, åbner du dens side, trykker på den samme knap og vælger boghylden.

## Vælg, hvem der ser en boghylde

En ny boghylde er privat. Åbn den, og find **Hvem ser den**. **Kun du** holder den privat. **Alle, der har linket** viser hyldens navn, dens fortællinger og dit brugernavn, og hylden vises på din profil.

Boghylder er private, til du er fyldt 18. Fra 18 år vælger du, hvilke andre kan se.

## Omdøb eller slet en boghylde

Åbn boghylden, og tryk på **Omdøb** eller **Slet boghylden**. Fortællingerne bliver ikke slettet, når du sletter hylden.

## Sæt et læsemål

Tryk på **Sæt et mål** i **Hylder**, og vælg, hvor mange fortællinger du vil læse hver måned. En fortælling tæller, når den lander under **Læst færdig**. Kun du ser målet.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Skriv digte, skuespil og oversættelser$w$, 'Sådan gør du', false,
   $w$Hvert kapitel har en opsætning. Den bestemmer, hvordan teksten ser ud for læserne.

## Vælg opsætningen

Åbn et kapitel i editoren. Under **Opsætning** vælger du **Prosa**, **Skuespil** eller **Digt**.

## Skriv et digt

- Tryk på Enter for en ny linje og på Enter to gange for en ny strofe.
- Tryk på Tab for at rykke en linje ind.
- Under **Dette digt** vælger du venstre eller midten og slår **Linjenumre** til, hvis læserne har brug for dem.

Vælg kategorien **Poesi**, når du begynder på en fortælling, så bliver den til en digtsamling. Et digt kan have en højere aldersgrænse end bogen, aldrig en lavere.

## Skriv et skuespil

1. Skriv en karakters navn, og tryk på Enter. Den næste linje er det, karakteren siger.
2. Tryk på Enter igen for det næste navn.
3. Begynd en linje med ( for en regibemærkning.

Under **Rolleliste** trykker du på **Føj til rollelisten** for at skrive karaktererne op. Læserne ser rollelisten på fortællingens side.

## Oversæt en fortælling

Kun skribenten kan tilføje en oversættelse. Du skal bruge en tablet eller en computer, fordi originalen står ved siden af oversættelsen.

1. Åbn fortællingens indstillinger, og find **Sprog og klasse**. Tryk på **Administrer sprog**.
2. Under **Tilføj et sprog** vælger du sproget, skriver titlen og trykker på **Tilføj sproget**.
3. Tryk på **Oversæt** ved siden af et kapitel, og skriv.
4. Tryk på **Publicer på** og sproget. Det originale kapitel skal være ude først.

Læserne kan skifte sprog fra ethvert kapitel. Likes og læsninger fra alle sprog lægges sammen på én fortælling. Et kapitel uden oversættelse linker til originalen.$w$),
  ('inbox-and-notifications', $w$Brug indbakken, og vælg notifikationer$w$, 'Sådan gør du', false,
   $w$Indbakken samler chats og noter ét sted. Et tal ved siden af **Indbakke** i topmenuen viser, hvor mange der er nye.

## Find det, du skal bruge

- **Alt**: chats og noter sammen.
- **Beskeder**: private chats.
- **Noter**: svar, kommentarer, nye kapitler, nye følgere og moderatorernes afgørelser.
- **Anmodninger**: første beskeder fra folk, du ikke følger.

I **Noter** trykker du på **Marker alt som læst**, når du har set dem.

## Svar på en kommentar

Åbn noten, skriv under den, og tryk på **Svar**. Svaret kommer i kapitlet, hvor andre læsere ser det. Det er ikke en privat besked.

## Svar på en anmodning

Tryk på **Godkend**, **Afvis** eller **Bloker**. En person, du afviser, får det ikke at vide.

## Vælg, hvilke e-mails du får

Åbn [Indstillinger](/settings#notifications), og find **Notifikationer**. For hver slags vælger du **Med det samme**, **Samlet en gang om dagen** eller **Fra**. Den samlede e-mail kommer én gang hver morgen, kun når der er sket noget. Noten i indbakken kommer stadig, selv om du slår en e-mail fra.

E-mails om kontoen, sikkerhed og juridiske ændringer bliver altid sendt.

## E-mails om beskeder

Åbn **Privatliv og sikkerhed** i [Indstillinger](/settings#messages), og find **E-mails om beskeder**. De e-mails siger, hvem der har skrevet, aldrig hvad der står.

I de stille timer venter de til om morgenen. Når du er under 18, er de stille timer altid slået til og gælder fra kl. 22.00 til 07.00 rumænsk tid.$w$),
  ('join-as-a-teenager', $w$Bliv medlem som teenager$w$, 'Begynd her', true,
   $w$Medlemmer, der efter loven i deres land er for unge til selv at give samtykke til brug af deres data, skal have en forælder eller værge til at sige ja, før de kan skrive noget her. Alderen er 16 i Rumænien. »Aldersgrænser i hvert land« under [Vilkår](/legal/terms) viser de andre lande.

## Hvorfor vi spørger om fødselsdatoen

Den bestemmer, hvilke fortællinger du ser, og hvilken beskyttelse der er slået til. Ingen andre medlemmer ser den. Den skal være rigtig. Hvis vi er i tvivl, beder vi først om et bevis. En falsk dato lukker kontoen.

## Spørg en forælder eller værge

1. Skriv deres e-mailadresse, og tryk på **Send e-mailen**.
2. De åbner linket og svarer.
3. Når de har sagt ja, kan du publicere, kommentere, skrive indlæg og sende beskeder.

Du kan læse, mens du venter. Kontoen og dens data bliver slettet, hvis de siger nej eller ikke svarer inden for 14 dage. En forælder eller værge kan altid trække sit ja tilbage, og så kan kontoen kun bruges til at læse.

## Alderskontrollen i Storbritannien, Australien og Brasilien

Loven dér kræver en alderskontrol. Didit vurderer alderen ud fra en selfie, og vi får aldrig billedet. Indtil kontrollen er bestået, kan du kun læse. Uden en bestået kontrol eller et aldersbevis bliver kontoen slettet efter 14 dage.

## Når alder og fødselsdato ikke passer sammen

Vi lukker aldrig en konto alene på grund af vurderingen ud fra en selfie. Tryk på **Send bevis**, og send ét dokument, der viser fødselsdatoen. Vis hele dokumentet, uden at noget er dækket til. Har du ingen legitimation? Så kan en forælder eller værge sende sin egen sammen med fødselsattesten. Et menneske kontrollerer det, normalt inden for 2 arbejdsdage. Filen bliver slettet efter afgørelsen, senest inden for 30 dage.

## Fødselsdatoen er forkert

[Skriv til os](/contact). Medlemmer kan ikke selv ændre den. Vi retter den, når vi er sikre på, at den nye dato er rigtig.

## Beskyttelse af medlemmer under 18

- Voksne kan aldrig sende beskeder til nogen under 16.
- Når du er 16 eller 17, er beskeder fra voksne slået fra, medmindre du slår dem til.
- Fortællinger med en aldersgrænse over din alder er skjult.
- Kun medlemmer, der er fyldt 18, kan publicere fortællinger med aldersgrænsen Voksne.$w$),
  ('night-mode-and-contrast', $w$Nattilstand, høj kontrast og mindre bevægelse$w$, 'Sådan gør du', false,
   $w$Disse valg ændrer, hvordan hele webstedet ser ud. De bliver gemt på kontoen, så de følger dig til alle enheder.

## Slå nattilstand til

Tryk på **Nat** i sidefoden. På den samme knap står der **Dag**, når du vil tilbage.

Der er flere valg i [Indstillinger](/settings#reading) under **Læsning og udseende**. Under **Tilstand** vælger du **Lys**, **Nat** eller **Følg enheden**.

## Gør teksten lettere at se

Slå **Høj kontrast** til samme sted. Siderne bliver helt hvide, eller sorte om natten, med mørkere tekst og kanter om dagen.

## Stop animationer

Slå **Mindre bevægelse** til. Animationer stopper, og siderne skifter med det samme.

## Hvis en knap bliver ved med at være slået til

Telefonen eller computeren beder allerede om mere kontrast eller mindre bevægelse, og webstedet følger den. Du kan ændre det i enhedens egne indstillinger.

Vil du ændre skrifttype og tekststørrelse i kapitlerne, så se [Læseindstillinger](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Abonnementer og gratis Pro$w$, 'Sådan gør du', false,
   $w$Der er tre abonnementer: Gratis, Pro og Premium. Betalingen er ikke begyndt, så alle medlemmer bruger funktionerne i Premium gratis.

## Se kontoens abonnement

Åbn [Indstillinger](/settings#plan), og find **Abonnement**. Der står, hvilket abonnement det er, hvorfor kontoen har det, og hvilken dato det slutter.

## Hvem får Pro gratis

- De, der bliver medlem gennem en invitation, får Pro gratis i 24 måneder.
- Alle, der bliver medlem senest 31. januar 2027, får det gratis i 12 måneder.

Pro bliver tilføjet, når kontoen bliver oprettet, så der er ingen kode at skrive.

## Sammenlign abonnementerne

[Siden om abonnementer](/c/plans) viser, hvad hvert abonnement indeholder.

## Det sker der med det, du har lavet

Fortællinger og planer, du allerede har skrevet, bliver her og kan stadig redigeres, også selv om de går over en grænse i Gratis.$w$),
  ('reporting-and-safety', $w$Rapportering og sikkerhed$w$, 'Sikkerhed', true,
   $w$## Rapportér noget

Alle fortællinger, kapitler, kommentarer og profiler har en knap med **Rapportér**. Vælg, hvad der er galt, skriv nogle få ord, hvis du vil, og send den. Et menneske blandt vores moderatorer læser hver rapport.

Du kan også [rapportere noget uden en konto](/report). Myndigheder sender påbud om fjernelse gennem den samme formular.

## Det sker der bagefter

En moderator afgør, hvad der skal ske, og fortæller dig hvorfor. Hvis vi skjuler eller fjerner noget, får den, der har lagt det op, en begrundelse og kan klage. Du kan følge dine rapporter i [Rapporter og afgørelser](/my-reports).

## Hvis du er i fare

Hvis du eller en anden er i fare lige nu, så ring til det lokale alarmnummer. I EU er det 112.$w$),
  ('rules-walkthrough-1-kindness', $w$Vær venlig$w$, 'Regler for fællesskabet', true,
   $w$Alle fortællinger her er skrevet af rigtige mennesker. Fortæl, hvad der virkede for dig, og hvad der ikke gjorde, om teksten, aldrig om skribenten.

Ingen fornærmelser, trusler eller hetz i flok. Hvis du ikke ville sige det til nogen ansigt til ansigt, så skriv det ikke.$w$),
  ('rules-walkthrough-2-privacy', $w$Hold personlige oplysninger private$w$, 'Regler for fællesskabet', true,
   $w$Del ikke dit telefonnummer, din e-mailadresse, din hjemmeadresse eller din skole, og bed ikke andre om deres.

Hvis nogen vil flytte chatten et andet sted hen eller vil mødes, så fortæl det til en voksen, du stoler på, og rapportér det.$w$),
  ('rules-walkthrough-3-ratings', $w$Aldersgrænser holder fortællinger på rette plads$w$, 'Regler for fællesskabet', true,
   $w$Alle fortællinger har en aldersgrænse: For alle, Unge voksne eller Voksne. Du ser kun fortællinger, der passer til din alder.

Når du skriver, vælger du den aldersgrænse, der passer. Hvis en fortælling ser ud til at have en forkert aldersgrænse, så rapportér den.$w$),
  ('rules-walkthrough-4-report', $w$Rapportér eller bloker, når noget føles forkert$w$, 'Regler for fællesskabet', true,
   $w$Alle fortællinger, kommentarer, indlæg, beskeder og profiler har **Rapportér**. Moderatorerne læser hver rapport, og den, du rapporterer, får ikke at vide, hvem der har sendt den.

**Bloker** betyder, at I ikke ser hinandens fortællinger, og at personen ikke kan finde din profil, følge dig eller sende dig beskeder. Personen får det ikke at vide.$w$),
  ('warnings-limits-and-appeals', $w$Advarsler, begrænsninger og klager$w$, 'Sikkerhed', true,
   $w$Når noget bryder reglerne, afgør et menneske i vores team, hvad der skal ske. Vi fortæller dig hvorfor, og du kan klage. Vi venter kun med at fortælle det, når loven kræver det, for eksempel under en politiefterforskning.

## Se en afgørelse

Åbn [Rapporter og afgørelser](/my-reports). Hver afgørelse siger, hvad vi har gjort, hvorfor, hvilken regel det handler om, og hvordan vi opdagede det.

## Hvad en anmærkning gør

Ved de fleste regler giver vi som regel en advarsel først. Hvert brud på reglerne giver en anmærkning, og den bliver stående på kontoen i 12 måneder.

1. **Første anmærkning**: en advarsel, og vi forklarer, hvad du skal ændre.
2. **Anden anmærkning**: en advarsel og en begrænsning i 7 dage, for eksempel ingen kommentarer eller beskeder.
3. **Tredje anmærkning**: en advarsel, og kontoen er midlertidigt lukket i 30 dage. Du kan stadig logge ind, læse, klage og downloade dine data. Du kan ikke skrive indlæg, kommentarer eller beskeder.
4. Efter tre anmærkninger bliver kontoen lukket ved det næste brud. Du må ikke åbne en ny, så længe udelukkelsen varer.

Ved et alvorligt brud kan vi springe trin over.

## Når en konto bliver lukket med det samme

Ethvert brud kan lukke en konto uden advarsel. Brud på loven eller sikkerhedsreglerne gør det altid. Eksempler er at skade et barn, reelle trusler, en falsk fødselsdato og at omgå en alderskontrol. Hele listen står i [Retningslinjer for fællesskabet](/legal/guidelines).

## Klag over en afgørelse

Det er gratis at klage. Du har seks måneder fra afgørelsen.

1. Åbn [Rapporter og afgørelser](/my-reports), og find afgørelsen.
2. Tryk på **Klag over denne afgørelse**.
3. Skriv, hvorfor afgørelsen er forkert, og tryk på **Send klagen**.

Når det er muligt, ser en anden moderator på den. Vi skriver til dig med resultatet og begrundelsen. Hvis vi tog fejl, omgør vi afgørelsen med det samme.

Hvis du ikke kan logge ind, så [skriv til os](/contact).

Hvis du har rapporteret noget og er uenig i vores svar, kan du også klage. [Skriv til os](/contact) inden for seks måneder.

## Det gør vi aldrig

Vores team redigerer aldrig dine ord og skriver aldrig en ny titel for dig.$w$),
  ('writers-rights', $w$Skribenters rettigheder$w$, 'Rettigheder', false,
   $w$Fortællinger bliver hos dem, der skriver dem. [Vilkårene](/legal/terms) siger det hele, og her er de korte svar.

## Hvem ejer det, jeg skriver?

Det gør du. Du beholder ophavsretten til dine fortællinger, digte, essays, kommentarer, indlæg og billeder og dine rettigheder som ophavsperson: at blive nævnt på den måde, du vælger, og at få dit værk bevaret helt.

## Hvad må I gøre, når jeg publicerer her?

Kun vise værket for læserne, der hvor du vælger. Vi må ikke sælge det, trykke det, oversætte det, bruge det i vores reklamer uden for appen eller give det til andre. Hvis vi nogensinde ønsker noget af dette, spørger vi dig først, særskilt og skriftligt. Der er én undtagelse: Hvis en fortælling bliver rapporteret, og vores moderatorer ikke kan læse sproget, må vi lade en maskine oversætte den for dem, kun så de kan afgøre rapporten. Vi bruger det ikke til at træne AI, og vi lader ingen andre gøre det.

## Kan teamet ændre mine ord?

Nej, heller ikke hvis du beder om det. Hvis en del af en fortælling bryder loven eller reglerne, kan en moderator skjule fortællingen eller klippe netop det stykke ud, så der står »[Fjernet af moderatorerne]«, og moderatoren fortæller dig hvorfor. Du kan [klage over afgørelsen](/help/reporting-and-safety).

## Hvem bestemmer, hvem der kan læse en fortælling?

Det gør du. I **Indstillinger for fortællingen** vælger du **Offentlig**, **Ikke listet** (kun dem med linket) eller **Privat**.

## Kan jeg tage mine fortællinger med mig?

Ja, når som helst: [Download data og fortællinger](/help/how-to-download-data) giver hver fortælling som Word-fil og PDF.

## Kan jeg slette alt?

Ja. [Slet kontoen](/help/how-to-delete-account), så forsvinder fortællingerne også.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'da',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$Hvad er {{productName}}?$w$, 'home', false, 0,
   $w${{productName}} er et gratis websted, hvor du kan læse og skrive fortællinger, digte, skuespil og essays. Skribenter publicerer ét kapitel ad gangen og beholder rettighederne til det, de skriver. Læsere kommenterer enkelte linjer, taler sammen i forummerne og læser {{classicsCount}} klassikere i deres helhed uden en konto. Lærere kan åbne et privat rum til en klasse.$w$),
  ('is-it-free', $w$Er {{productName}} gratis?$w$, 'both', false, 1,
   $w$Ja. Det er og bliver gratis at læse, skrive og kommentere. Bliv medlem senest 31. januar 2027, så er Pro gratis i 12 måneder, eller i 24 med et invitationslink.$w$),
  ('who-owns-my-story', $w$Hvem ejer en fortælling?$w$, 'both', false, 2,
   $w$Skribenten ejer fortællingen. At publicere på {{productName}} giver kun {{productName}} lov til at vise den, og den tilladelse ophører, når skribenten sletter den. Skribenten kan også publicere den samme fortælling andre steder. [Vilkår](/legal/terms)$w$),
  ('ai-training', $w$Bliver fortællinger brugt til at træne AI?$w$, 'both', true, 3,
   $w$Nej. {{productName}} bruger aldrig fortællinger til at træne AI og sælger dem aldrig. Webstedet beder også AI-robotter om ikke at indsamle kapitler fra fortællingerne, som der står i vilkårene. [Vilkår](/legal/terms)$w$),
  ('who-can-join', $w$Hvem kan blive medlem?$w$, 'both', true, 4,
   $w$Alle, der er gamle nok i deres land, kan blive medlem, og alderen er forskellig fra land til land. Nogle yngre medlemmer skal også have et ja fra en forælder eller værge. I Storbritannien, Australien og Brasilien kommer der en alderskontrol oveni.$w$),
  ('age-check', $w$Hvordan kontrollerer I alderen?$w$, 'both', true, 5,
   $w$Du oplyser hele din fødselsdato, når du bliver medlem. En falsk dato lukker kontoen. I Storbritannien, Australien og Brasilien kommer der en alderskontrol oveni.$w$),
  ('keeping-safe', $w$Hvordan passer I på folk?$w$, 'both', true, 6,
   $w$Et menneske læser hver rapport og forklarer afgørelsen. Aldersgrænser skjuler fortællinger, som læseren er for ung til. Voksne kan aldrig sende beskeder til nogen under 16 år.$w$),
  ('how-do-ads-work', $w$Er der annoncer?$w$, 'both', false, 7,
   $w$Der er ingen annoncer nu. Hvis de kommer tilbage, bliver de aldrig tilpasset den enkelte og vises aldrig i en fortælling eller en klasse.$w$),
  ('class-space', $w$Hvad er et klasserum?$w$, 'both', false, 8,
   $w$Et klasserum er et privat rum for én skoleklasse. Eleverne kommer med ved hjælp af en kode fra læreren, og ingen uden for klassen kan se det. Klasserum viser aldrig annoncer.$w$),
  ('read-without-account', $w$Kan jeg læse uden en konto?$w$, 'both', false, 9,
   $w$Ja, til dels. Klassikerne kan læses helt til ende. Andre fortællinger viser begyndelsen af hvert kapitel, og en gratis konto åbner resten. Så kan du også kommentere, følge andre og have et bibliotek.$w$),
  ('pro-and-premium', $w$Hvad giver Pro og Premium?$w$, 'both', false, 10,
   $w$Pro giver flere læselister, en længere versionshistorik og flere tal om fortællingerne. Premium har ingen annoncer og ingen grænser. Læsning uden net kommer med appene. Indtil abonnementerne begynder, får alle medlemmer alle funktioner i Premium gratis.

[Se abonnementer](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'da', $w${
  "lede": "Skriv og publicer fortællinger, digte og essays på nettet, ét kapitel ad gangen. Læs andre skribenter og tusindvis af klassikere gratis.",
  "stay": {
    "note": "Den her linje fik mig til at stoppe op.",
    "cards": [
      {
        "body": "{{classicsCount}} klassikere, fra H.C. Andersen til Charles Dickens. Læs dem uden konto.",
        "link": "Udforsk klassikerne",
        "title": "Læs klassikere gratis"
      },
      {
        "body": "Regn med det uventede. Læsernes kommentarer gør din opdigtede verden lidt bedre.",
        "link": "Sådan fungerer kommentarer",
        "title": "Respons på en enkelt linje"
      },
      {
        "body": "Eleverne får lov at prøve kræfter med at skrive.",
        "link": "For lærere",
        "title": "Lavet til klasser"
      }
    ],
    "answer": "Tak! Den var den sværeste af dem alle at skrive.",
    "heading": "Det får du, gratis"
  },
  "steps": {
    "items": [
      {
        "body": "Med Google, Microsoft, Discord eller en e-mailadresse. Aldersgrænsen varierer fra land til land.",
        "title": "Bliv medlem gratis"
      },
      {
        "body": "Få fortællinger, der passer til dig.",
        "title": "Vælg genrer"
      },
      {
        "body": "Læs et, eller begynd på dit eget. Publicer det, når du er klar.",
        "title": "Læs eller skriv kapitel ét"
      }
    ],
    "button": "Bliv medlem gratis",
    "heading": "Kom i gang i 3 trin"
  },
  "search": {
    "title": "Læs og skriv fortællinger og digte på nettet, gratis",
    "hidden": false,
    "description": "Læs gratis fortællinger, digte og klassikere på nettet. Skriv en fortælling, publicer den kapitel for kapitel, og tal om den med læserne."
  },
  "closing": {
    "body": "Det gør ikke noget, hvis du ikke ved, hvor du skal begynde. I skriveguiderne, som er gratis, lærer du at begynde en fortælling, skrive dialog, afslutte et kapitel og gøre teksten klar til publicering.",
    "heading": "Alle fortællinger er lidt af et rod i starten.",
    "primaryButton": "Begynd at skrive",
    "secondaryButton": "Læs skriveguiderne"
  },
  "eyebrow": "",
  "heroNote": "Gratis at læse og skrive.",
  "factsLine": "Kommentarer til hver linje · Ingen AI-træning på fortællinger · Gratis at være med",
  "storyParts": {
    "lede": "Se, hvad {{productName}} kan.",
    "read": {
      "tab": "Læs",
      "body": "Læs, hvor du vil. Opret en konto i dag, så venter bogmærket på den rigtige side.",
      "link": "Begynd at læse",
      "heading": "Læs gratis fortællinger på nettet, kapitel for kapitel"
    },
    "write": {
      "tab": "Skriv",
      "body": "Ligger der en fortælling i noterne på din telefon? Giv den et omslag, og publicer kapitel ét. Eller del mormors hemmelige opskrift.",
      "link": "Mere om at skrive",
      "button": "Behold den: bliv medlem gratis",
      "heading": "Skriv og del dine fortællinger på nettet"
    },
    "classes": {
      "tab": "Klasser",
      "body": "Lad eleverne skiftes til at læse og skrive, så vokser både fantasien og ordforrådet. Et rum til sproglærere, skrivekurser og skoler.",
      "link": "For lærere",
      "figure": "10",
      "points": [
        "Opgaver",
        "Konkurrencer",
        "Diplomer"
      ],
      "heading": "Et privat skriverum til hver klasse",
      "figureLabel": "klassepoint om ugen til tekster, der skiller sig ud"
    },
    "heading": "Alt, hvad en fortælling har brug for",
    "together": {
      "tab": "Sammen",
      "body": "Gør dagen bedre for en, der skriver. Sig, hvad du kunne lide, og hvad der kan blive bedre. I forummerne kan skribenter give hinanden respons og tale om tekster, de er i gang med.",
      "line": "Det sidste brev var til hende.",
      "link": "Se Sammen",
      "note": "Den så jeg ikke komme.",
      "answer": "Tak! Jeg skrev den om fire gange.",
      "heading": "Fortæl dine yndlingsskribenter, hvad du synes",
      "lineRest": "De andre havde hun læst i rækkefølge, ét hver aften, i et år."
    }
  },
  "headlineFirst": "Læs mere. Skriv mere.",
  "primaryButton": "Begynd at skrive",
  "headlineSecond": "Tal om det.",
  "secondaryButton": "Begynd at læse",
  "questionsHeading": "Før du bliver medlem"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'da',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Skriveguider',
   'Korte, praktiske guider til at skrive fortællinger, digte og skuespil, hver med en øvelse, du kan prøve.'),
  ('start', 1, 'Kom i gang',
   'Begynd på en fortælling, find en idé, og bliv ved.'),
  ('characters', 2, 'Karakterer',
   'Mennesker, læserne holder af: hvad de vil, hvad der står i vejen, og hvad de kan miste.'),
  ('scenes-and-structure', 3, 'Scener og struktur',
   'Dialog, at vise og fortælle, og scener, der driver fortællingen videre.'),
  ('serial-writing', 4, 'Skriv føljeton',
   'Kapitler, læserne læser færdig, og slutninger, der får dem tilbage til det næste.'),
  ('poems-plays-non-fiction', 5, 'Digte, skuespil og faglitteratur',
   'De første digte, skuespil og sande historier, hver med sin egen form.'),
  ('edit-and-share', 6, 'Rediger og del',
   'Rediger din egen kladde, og giv og få feedback, der hjælper.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'da', given.name, given.description, given.posting_hint
from (values
  ('community', 'Fællesskab', '',
   ''),
  ('writing-craft', 'Skrivning', '',
   ''),
  ('reading', 'Læsning', '',
   ''),
  ('introductions', 'Præsentationer', 'Sig hej, og fortæl, hvad du skriver',
   ''),
  ('first-chapters', 'Første kapitler', 'Åbninger og de første 1.000 ord af en historie',
   'I Første kapitler lægger du højst 2.000 ord op ad gangen. Skriv også, hvilken slags feedback du gerne vil have.'),
  ('fantasy-and-sci-fi-openings', 'Åbninger i fantasy og science fiction', '',
   ''),
  ('school-and-everyday-life', 'Skole og hverdag', '',
   ''),
  ('long-reads', 'Længere tekster (over 3.000 ord)', '',
   ''),
  ('poetry-swaps', 'Byt digte med hinanden', '',
   ''),
  ('feedback-swap', 'Byt feedback', 'Byt kapitler, og giv hinanden ærlig feedback',
   ''),
  ('worldbuilding', 'Verdensbygning', 'Kort, magisystemer og opdigtede steder',
   ''),
  ('language-help', 'Sproghjælp', 'Grammatik, diakritiske tegn og at skrive på rumænsk eller engelsk',
   ''),
  ('book-talk', 'Bogsnak', 'Hvad du læser, og hvad du synes om det',
   ''),
  ('school-reading-list', 'Skolens læseliste', 'Snak om de bøger, I læser i skolen',
   ''),
  ('contests', 'Konkurrencer', 'Skrivekonkurrencer, skriveidéer og udfordringer',
   ''),
  ('essays-and-true-stories', 'Essays og sande historier', '',
   ''),
  ('essays-and-opinion', 'Essays og holdninger', 'Personlige essays, debattekster og hvordan man bygger et argument op',
   ''),
  ('true-stories-and-memoir', 'Sande historier og erindringer', 'At skrive om sit eget liv, sin familie og de steder, man kender',
   ''),
  ('help-and-ideas', 'Hjælp og idéer', 'Spørgsmål om appen, fejlmeldinger og idéer til nye funktioner',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'da'
);

/* ---------- 5. The offer banner ---------- */

-- The Danish line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'da', $w$Bliv medlem senest den 31. januar 2027: Pro gratis i 12 måneder.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'da'
  );

/* ---------- The words of the pages at /c/ ---------- */

-- Plans, About us and the other landing pages keep each language's words beside the English ones, in
-- every block and in the search fields (S1-E18-21). Each row names the page, the fingerprint (md5) of
-- the English words a block holds, and the Danish words for it. A block whose English a member of
-- staff changed in the meantime has another fingerprint: it stays as it is, readers get the whole
-- English page, and the page builder shows staff which texts are missing.
create temporary table landing_words (page_slug text, english_md5 text, words jsonb) on commit drop;
insert into landing_words (page_slug, english_md5, words) values
  ('about', '7a463916a928b9b7dd350b36ce35a0c6', '{"intro": "{{productName}} er et gratis sted til fortællinger, digte, skuespil og faglitteratur. Skribenter publicerer kapitel for kapitel, læserne følger med og snakker om det, de læser, og lærere åbner et privat rum til klassen. Her ser du, hvem der laver det, hvorfor det findes, og hvor det er på vej hen.", "title": "Alle fortællinger begynder", "button_label": "Følg tråden", "showcase_alt": "Fortællinger på {{productName}}, i ny rækkefølge ved hvert besøg", "title_accent": "som et garnnøgle."}'),
  ('about', '54a790c2b12719ea81119e7bfa80a7d9', '{"values": "Skab frit | Fortællinger, digte, skuespil og essays, i alle genrer og på alle sprog. Skriv det, kun du ville have skrevet, og behold alle rettighederne til det. | notebook | Foto: Nasim Keshmiri på Unsplash\nPrivatlivet først | Lavet i Europa med europæisk databeskyttelse. Ingen annoncer, der sporer dig, ingen data, der sælges, og medlemmernes fortællinger træner aldrig AI. | journal | Foto: Tamika Rybinski på Unsplash\nBlikket mod fremtiden | I dag er vi på etape et af syv. Vi bygger til den skribent, du er om ti år, og til de læsere, der ikke har fundet dig endnu. | road | Foto: Rafael Peier på Unsplash", "vision": "En verden, hvor alle kan skrive, alle kan læse, og skribenterne beholder det, de laver.", "heading": "Mission, vision og værdier", "mission": "At bringe skribenter og læsere sammen et sted, hvor de kan dyrke skrivekunsten.", "vision_label": "Vores vision", "mission_label": "Vores mission"}'),
  ('about', '7161f78589e1fa128e6b8b5a0fee19be', '{"body": "Et menneske læser hver besked og svarer på e-mail.", "heading": "Spørgsmål eller idéer?", "button_label": "Kontakt os"}'),
  ('about', 'c4becf7a05dbce24b6aeb073276b5d06', '{"intro": "Hvis vi kan udtale Häagen-Dazs, kan vi også udtale {{productName}}. Se, hvad det betyder. Ordet er rumænsk.", "quote": "Alle fortællinger begynder som et filtret garnnøgle af idéer. Her bliver de til en tråd, som nogen kan følge.", "heading": "Hvad betyder navnet?", "meanings": "Garnnøgle | Et ghem er et lille garnnøgle. Sæt -otoc på, og det bliver endnu mindre og blødere. | yarn\nFnugkugle | En {{productName}} er en lille kugle af fnug, sådan en du finder i lommen. | fluff\nSammenrullet kat | En kat, der sover, rullet sammen til en {{productName}}. | cat\nKrøllet papir | Siden, du river ud af en notesbog, krøller sammen og smider væk. Meget skrivning begynder med den side. | paper"}'),
  ('about', 'aa041ebe7d6bb335f3463e4d1a6e7f63', '{"body": "Jeg ville være forfatter eller journalist. På forummerne læste fremmede mine kapitler, skændtes om mine karakterer og ventede på det næste. For en teenager i Rumænien var det en helt ny verden.\nFlere år senere satte jeg mig ned for at skrive min egen bog og kunne ikke finde ét sted, hvor jeg kunne det hele: skrive, planlægge, finde læsere og snakke om kapitlerne. Og beholde mine rettigheder uden at være bange for, at nogen ville kopiere det, jeg skrev. Derfor begyndte jeg at bygge et.\nJeg bygger {{productName}} til den 14-årige og til alle, der har en fortælling gemt væk et sted. Jeg vil gerne have, at folk åbner {{productName}} på vej til arbejde, i pausen eller mens de venter på en date, i stedet for at doomscrolle. Og at de en dag siger: Det var her, jeg fandt min stemme.", "name": "Robert", "role": "Grundlægger", "quote": "Jeg begyndte at skrive, da jeg var 14. Stedet, der fik det til at føles muligt, var et forum for fanfiktion om Harry Potter.", "photo_alt": "Robert, der har grundlagt {{productName}}, smiler i briller og lyserød trøje foran en grøn baggrund."}'),
  ('about', '476e55a23613dad3aa655374708bb9de', '{"body": "Uanset hvor vi kommer fra, og hvad vi tror på, vil vi alle gerne have, at nogen lytter. Kom og del dine tanker med folk, der tænker som dig.", "heading": "Mød Robert", "statement": "{{productName}} er bygget, ledet og ejet af en **migrant** og **LGBTQIA+-person**.", "fact_lines": "globe | Rumæner, der har boet i Sverige i seks år.\nheart | Åbent queer. Har været frivillig på Cinema Queer, Stockholms queer filmfestival.\ncap | Har studeret sociologi (Coventry), socialantropologi (Stockholm, med et speciale om rumænske kvinder, der er flyttet til udlandet) og medier, demokrati og menneskerettigheder (Linnéuniversitetet). Studerer nu ledelse i Stockholm.\nchat | Har arbejdet med HR, virksomhedskultur og intern kommunikation i globale virksomheder og skrevet til kolleger i mere end 30 lande.\nlanguages | Taler rumænsk, engelsk, fransk og spansk. Er ved at lære svensk.", "link_label": "Robert på LinkedIn"}'),
  ('about', '716b105495a6a16be85a3be08dd65ed1', '{"body": "Færre unge læser for fornøjelsens skyld for hvert år, og millioner af mennesker har aldrig lært at læse. Forskningen peger på en vej tilbage: Læsning og skrivning styrker hinanden. Derfor samler {{productName}} begge dele ét sted. Skriv et kapitel, find læsere, og læs så skribenten ved siden af dig.", "heading": "Derfor er det vigtigt", "numbers": "28 | point er læsefærdigheden faldet i OECD-landene siden 2015, det laveste niveau, PISA har målt (OECD, 2026).\n754 mio. | voksne i verden kan ikke læse. Næsten to ud af tre er kvinder (FN, 2025).\n1 ud af 3 | børn og unge mellem 8 og 18 år i Storbritannien kan lide at læse, det laveste i 20 år (National Literacy Trust, 2025).\n2 → 1 | Undervisning, der kombinerer læsning og skrivning, gør eleverne bedre til begge dele (Graham m.fl., 2018).", "sources": "OECD, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nFN, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham m.fl., 2018 | https://doi.org/10.1002/rrq.194"}'),
  ('about', '303780b18e13a7e63cbcd5149e94ac6d', '{"note": "{{productName}} støtter FN''s verdensmål for bæredygtig udvikling.", "goals": "4 | Kvalitetsuddannelse | Gratis fortællinger, guider og private klasserum hjælper unge med at læse mere og skrive bedre. **Delmål 4.6 og 4.7:** læsefærdighed og læring for alle.\n5 | Ligestilling mellem kønnene | Næsten to ud af tre voksne, der ikke kan læse, er kvinder. Et gratis sted at læse og skrive, modereret af mennesker, hjælper med at mindske den forskel. **Delmål 5.b:** teknologi, der styrker kvinder.\n8 | Anstændige jobs og økonomisk vækst | Skribenterne beholder alle rettigheder til deres værker, og de næste etaper giver betalt arbejde til skribenter, redaktører og freelancere. **Delmål 8.3:** kreativitet og små kreative virksomheder.\n10 | Mindre ulighed | Gratis at læse og skrive på, på alle sprog og fra alle lande. Bygget af en grundlægger, der er migrant og queer, til mennesker, der ofte bliver holdt udenfor. **Delmål 10.2:** inklusion for alle.\n16 | Fred, retfærdighed og stærke institutioner | Ytringsfrihed, hvor mennesker modererer, en kommende nyhedsredaktion og et gratis folkebibliotek for enden af vejen. **Delmål 16.10:** offentlig adgang til information.", "intro": "Fem af FN''s verdensmål passer til det, {{productName}} laver hver dag. Sådan her.", "heading": "De verdensmål, vi arbejder for", "link_label": "Om verdensmålene"}'),
  ('about', '64f3dc066e75262c35abdea4d3628f03', '{"intro": "Se, hvor vi er nu, hvordan vi kom hertil, og hvor vi er på vej hen.", "stops": "pen | 14 år | Et forum for fanfiktion | Robert lægger kapitler op, og fremmede læser dem. Idéen er født: at skrive sammen med læsere.\nbook | Flere år senere | En bog, og intet samlet sted til den | Skrivning, planlægning, læsere og rettigheder lå spredt over for mange værktøjer. Så han begynder at bygge ét.\npin | Etape 1 · Nu | Platformen | Skrivning, læsning, kommentarer, forummer, private beskeder og klasserum, plus {{classicsCount}} klassikere gratis ved siden af de nye tekster. Åben for skribenter overalt, lavet i Europa med europæisk databeskyttelse. | now\nnews | Etape 2 | Nyhedsredaktion | Essays, debat og journalistik får deres egen afdeling, og skribenter sender nyhedsbreve uden at give deres private e-mail ud.\nhands | Etape 3 | Freelancere | Redaktører, oversættere og ghostwritere finder betalt arbejde hos skribenter, og kunder kan bestille manuskripter og skuespil. En udbyder med licens håndterer pengene.\nbuilding | Etape 4 | Forlag | Forlag finder nye skribenter og sender tilbud. Skribenterne vælger selv og kan altid udgive andre steder.\nbookmark | Etape 5 | Vores eget forlag | Et forlag, som skribenter søger ind hos. Det betaler for redaktør, grafiker og markedsføring af hver bog, det tager ind, og åbner senere aviser i ét land ad gangen.\ncap | Etape 6 | Forskning | Åbne preprints, en opslagstavle med ph.d.-stillinger og tidsskrifter med deres egen fagfællebedømmelse.\nlibrary | Etape 7 | Et gratis bibliotek | En selvstændig nonprofitorganisation til et gratis digitalt bibliotek, der er åbent for alle skolebørn, en læseskole og en dag et gratis universitet.", "heading": "Rejsen indtil nu, og hvad der kommer", "end_when": "Og så", "end_title": "Ikke skrevet endnu", "end_words": "Vi ved ikke endnu, hvad der kommer efter biblioteket. Men der kommer noget, og du kan være med til at få det til at ske.", "here_label": "Vi er her"}'),
  ('about', '8e8cad7ee5e1a53c18bfae628358597f', '{"tiles": "key | Skribenterne beholder rettighederne | Hver fortælling tilhører den, der har skrevet den. Udgiv den andre steder, download den eller slet den, når du vil.\nno_ai | Fortællinger træner aldrig AI | Medlemmernes fortællinger bliver aldrig brugt til at træne AI og aldrig solgt eller givet videre til det.\neye_off | Annoncer følger aldrig nogen | Annoncer er aldrig tilpasset den enkelte, aldrig inde i en fortælling og aldrig i klasserum.\nperson_check | Mennesker modererer, ikke robotter | Et menneske læser hver rapport, afgør, hvad der skal ske, og siger hvorfor.", "heading": "Vores løfter"}'),
  ('about', '9f8723eb25b183815e366dd4d643e8d3', '{"body": "{{productName}} er grundlagt af Robert og laves af et lille, uafhængigt team. Medlemmernes idéer og feedback går direkte ind i det, vi bygger som det næste.\n{{productName}} tjener ikke penge endnu, så al hjælp tæller. Her er fire måder at være med på.", "ways": "pen | Skriv, læs og del | Publicer et kapitel, skriv en kommentar til en linje, du elskede, og send en fortælling til en ven. Hver læser, der bliver, gør den næste etape mulig.\ncode | Bidrag med det, du kan | Design, kode, oversættelse, illustration, markedsføring, moderering eller jura. Fortæl os, hvad du laver, og hvor mange timer du har, så finder vi noget, der passer.\nhands | Bliv partner | Skoler, biblioteker, forlag, skrivegrupper og organisationer, der arbejder for læsning: Lav et klasserum, en konkurrence eller et læseprojekt sammen med os.\ncoins | Støt den næste etape | Fonde, business angels og impactfonde, der brænder for læsning: Vi vil gerne vise jer planen for de syv etaper.", "heading": "Lavet af et lille team, formet af medlemmerne", "button_label": "Skriv til {{contactEmail}}"}'),
  ('about', '5cd9a88f9523374408244ae3cd38aeeb', '{"title": "Om os: et hjem til at skrive og læse", "description": "Et gratis websted med fortællinger, digte, skuespil og faglitteratur, hvor skribenterne beholder rettighederne, og mennesker modererer."}'),
  ('apps', 'd8f9abb7d22a29d730ea2ade5983df18', '{"intro": "{{productName}} er et websted i dag. Næste skridt er apps til telefon, tablet og computer.", "title": "Apps"}'),
  ('apps', '7b9ec399af30f4f40893fef84ca8a51b', '{"entries": [{"body": "Kontoen, du laver på webstedet, virker også i appsene.", "title": "Én konto"}, {"body": "Alt, du skriver eller gemmer på webstedet, ligger klar i appsene.", "title": "De samme fortællinger"}], "heading": "Det kan du forvente"}'),
  ('apps', '14ab227f87ed3e5209fa81daedb58ecf', '{"body": "Læs og skriv i en browser allerede i dag.", "heading": "Begynd på webstedet", "button_label": "Begynd at læse"}'),
  ('book-clubs', '3281c77487d1b09a25763f03bffa54cd', '{"intro": "Giv den et navn, vælg en farve, og skriv reglerne. Rummet åbner med det samme.", "title": "Start en bogklub eller skrivegruppe på nettet", "button_label": "Opret et rum"}'),
  ('book-clubs', 'bdc62d8eb5269e6a21fce03fd65130b1', '{"body": "Én bog om måneden i den langsomste læsers tempo.", "heading": "Klubben for langsomme læsere", "owner_name": "inkwolf", "space_rules": "Skriv, hvilket kapitel du er nået til.\nAfslør ikke slutningen i titlen.\nIkke færdig med bogen? Kom alligevel.", "thread_lines": "Læs først: sådan fungerer klubben | inkwolf | pinned\nKapitel 1 til 5: hvem stoler vi på? | bookfox | seneste svar i går\nJeg er stadig ved kapitel 2 | teo_ink | seneste svar i dag"}'),
  ('book-clubs', '754ed2df9987509b5c14d913b362eb67', '{"cards": "En bogklub | Én bog, én tråd pr. kapitel og en regel om spoilere. | list | Kapitel 1 til 5 ; Kapitel 6 til 10 | yellow\nEn skrivegruppe | Publicer et kapitel, læs et kapitel, sig én ting, der hjælper. | message | Hvem læser mit i denne uge? ; Jeg læste dit i søndags. | pink\nLæserne af én fortælling | Skribenten åbner et rum for dem, der følger fortællingen. | cover | Koret i saltminen | green\nHjælp til at moderere | Vælg moderatorer, og vælg, hvad hver af dem må. | checks | Svare på anmodninger ; Fjerne et indlæg | sky", "heading": "Bogklubber og skrivegrupper, der passer i et rum"}'),
  ('book-clubs', '7510f6a7cd6a941734223cd5bc455df0', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-mailadresse. Aldersgrænsen varierer fra land til land.", "title": "Bliv medlem gratis"}, {"body": "Et navn, en farve og tre regler er nok.", "title": "Opret et rum"}, {"body": "Til de to, der altid siger ja.", "title": "Send linket"}], "heading": "Kom i gang i 3 trin"}'),
  ('book-clubs', '350e6d2d59203e05e7a595ff85c49283', '{"items": [{"answer": "Alle kan læse et rum for medlemmer på 16 år eller derover. Medlemmer under 16 år har deres egne rum, og ejeren vælger, hvem der kan læse dem.", "question": "Hvem kan læse et rum?"}, {"answer": "Ejeren bestemmer: Man bliver medlem med det samme eller efter en anmodning, og ejeren vælger, hvem der kan skrive indlæg.", "question": "Hvem kan være med og skrive?"}, {"answer": "Ja. Alle medlemmer kan oprette et rum.", "question": "Er det gratis?"}, {"answer": "Ja, til en af rummets moderatorer.", "question": "Kan jeg overdrage rummet til en anden?"}], "heading": "Før du åbner døren"}'),
  ('book-clubs', '4adb3f3f80ac683316084258b6c9fa4d', '{"links": "Læs | Find den næste bog | /c/read\nSammen | Se, hvordan kommentarer fungerer | /c/together", "heading": "Mere at prøve"}'),
  ('book-clubs', '5eaaf0627345c9f94272f98bdc45edc4', '{"body": "Opret et rum, og send ét link.", "heading": "To personer er en gruppe", "second_label": "Se forummerne"}'),
  ('book-clubs', '84d0905cf499f387c0257d2a0755dd06', '{"title": "Start en bogklub eller skrivegruppe på nettet", "description": "Åbn et rum for en bog, en serie eller en skrivegruppe. Vælg, hvem der må være med og skrive, lav regler, og tal ved siden af fortællingerne. Gratis."}'),
  ('cookbooks', '40ba001148cbf8f6199ff2bab8d43c69', '{"intro": "Ret antallet af portioner herunder. Mængderne følger med.", "title": "Skriv en kogebog på nettet, én opskrift ad gangen", "button_label": "Bliv medlem gratis", "member_button_label": "Begynd på en kogebog"}'),
  ('cookbooks', 'e4fff643d62c5bf07a4fc2d07088c32e', '{"serves": "4", "heading": "Mormors bønnesuppe", "ingredients": "300 | g | tørrede hvide bønner\n2 |  | løg\n2 |  | gulerødder\n2 | tbsp | tomatpuré\n2 | l | vand", "recipe_steps": "Læg bønnerne i koldt vand natten over. Hæld vandet fra.\nDæk med frisk vand, og kog kraftigt i 10 minutter. Hæld vandet fra igen. | 10\nKom grøntsagerne og det afmålte vand i. Lad det simre, til bønnerne er møre. | 60\nRør tomatpuréen i, og smag til med salt til sidst."}'),
  ('cookbooks', '7810787cceeb4d374d0f2b346364e9bc', '{"body": "Stor skrift og nedtællinger, som skribenten har sat, så du kan læse med fra den anden side af køkkenbordet.", "heading": "Følg opskriften, ét trin ad gangen", "recipe_steps": "Læg bønnerne i koldt vand natten over. Hæld vandet fra.\nDæk med frisk vand, og kog kraftigt i 10 minutter. Hæld vandet fra igen. | 10\nKom grøntsagerne og det afmålte vand i. Lad det simre, til bønnerne er møre. | 60 | start\nRør tomatpuréen i, og smag til med salt til sidst."}'),
  ('cookbooks', 'c959c861687d5fcb91184bd549357043', '{"body": "Materialer, værktøj og sikkerhed kommer først. Skarpt værktøj, varme og kemikalier kræver altid et råd om sikkerhed.", "parts": "Materialer | Trælim, en klud\nVærktøj | Skruetrækker, to skruetvinger\nSikkerhed | Hav et vindue åbent, mens limen tørrer.", "title": "Reparer en vakkelvorn stol", "heading": "Vejledninger, med sikkerheden før trin ét"}'),
  ('cookbooks', 'a747310cb69b596ce2f42227bc40f3cd', '{"cards": "Felter at udfylde | Portioner, tider, ingredienser, trin og tips. Du skal ikke tænke på opsætningen. | checks | Portioner ; Ingredienser ; Trin | sky\nÉn side på papir | En opskrift printes på én side. Medlemmer kan printe hele bogen med indholdsfortegnelse. | list | Supper ; Søndagsmiddag ; Alt med æbler | pink", "heading": "En familiekogebog, der faktisk bliver brugt"}'),
  ('cookbooks', '10594e01de2329d4eb55c12e6b490be1', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-mailadresse. Aldersgrænsen varierer fra land til land.", "title": "Bliv medlem gratis"}, {"body": "Felterne er klar.", "title": "Vælg Kogebøger eller Sådan gør du"}, {"body": "Begynd med den, folk spørger efter.", "title": "Skriv én opskrift ned"}], "heading": "Kom i gang i 3 trin"}'),
  ('cookbooks', '6db39093e98699b4e9c55b33a768bceb', '{"items": [{"answer": "Opret en kogebog, tilføj en opskrift som et kapitel, og publicer den, når den er klar. Indtil da er den privat.", "question": "Hvordan laver jeg en familiekogebog?"}, {"answer": "Ja. Print én opskrift eller hele bogen med indholdsfortegnelse.", "question": "Kan jeg printe den?"}, {"answer": "Ja, fra 1 til 99, og mængderne ændrer sig samtidig.", "question": "Kan læserne ændre antallet af portioner?"}, {"answer": "Nej. Skribenten har ansvaret for sin opskrift, og alle læsere kan rapportere en fejl.", "question": "Prøver I opskrifterne af?"}], "heading": "Før du går i gang i køkkenet"}'),
  ('cookbooks', 'd9360fa89040458fce82bc3875c4c9f8', '{"links": "Skriv | Alle opsætninger i samme skrivevisning | /c/write\nFor lærere | En vejledning som opgave | /c/teachers", "heading": "Mere at prøve"}'),
  ('cookbooks', 'ce5001c3294eddc746637249a5906de2', '{"body": "", "heading": "Skriv den opskrift ned, som alle spørger efter", "second_label": "Se, hvordan man skriver her"}'),
  ('cookbooks', '45e474ffbde1b1aa4a1fe6387a1b2c32', '{"title": "Skriv en kogebog eller en vejledning på nettet", "description": "Skriv opskrifter og vejledninger på nettet, trin for trin. Læserne ændrer antallet af portioner og følger ét trin ad gangen. Gratis."}'),
  ('partners', 'f779f7545eb8e7c69f58d9b586aeb744', '{"intro": "Skoler, biblioteker, forlag og sponsorer: Fortæl os, hvad I har i tankerne.", "title": "Samarbejd med os"}'),
  ('partners', '2e66d23e5efad9f43db018816911f389', '{"entries": [{"body": "Private klasserum, hvor eleverne skriver og læser hinandens tekster med en lærer som ansvarlig.", "title": "Skoler"}, {"body": "Skrivemåneder, skriveøvelser og konkurrencer for læsere.", "title": "Biblioteker og festivaler"}, {"body": "Annoncer, der passer til siden, ens for alle og aldrig inde i en fortælling.", "title": "Sponsorer"}], "heading": "Hvem vi samarbejder med"}'),
  ('partners', 'a7c7593f116d3605999a93c12f28e158', '{"body": "Et menneske læser hver besked.", "heading": "Skriv til os", "button_label": "Kontakt os"}'),
  ('plans', '23e822a590afdd68bdbfd6c1d791972f', '{"intro": "Gratis bliver ved med at være gratis. Premium er åbent for alle lige nu. Bliv medlem senest 31. januar 2027: Pro gratis i 12 måneder.", "title": "Gratis, Pro og Premium.", "button_label": "Bliv medlem gratis", "title_accent": "Pro og Premium kommer snart.", "member_button_label": "Tilbage til læsningen"}'),
  ('plans', 'c2038fe3ec88e3f4491f3fac634e38b1', '{"plans": "## Gratis | Åbent nu\nLæs, skriv og kommentér\nVær med i forummer og rum\n3 boghylder med 10 fortællinger på hver\nStatistik for 30 dage\nVersionshistorik for 14 dage\n## Pro | Kommer snart | Alt i Gratis, plus:\n10 boghylder uden grænse for antal fortællinger\n30 kapitler offline, når appsene er klar\nStatistik for 12 måneder, med hvor langt læserne kommer, og lande\nVersionshistorik for 30 dage\nStory Atlas til 2 serier\n## Premium | Åbent for alle medlemmer i prøveperioden | Alt i Pro, plus:\nIngen annoncer\nBoghylder uden grænse\nOfflinekapitler uden grænse\nStory Atlas til alle serier\nFuld versionshistorik\nAl statistik, med download som CSV", "heading": "Det får du i hvert abonnement"}'),
  ('plans', '36576572d31baac19f5a421451327ff7', '{"note": "Annoncerne er sat på pause lige nu. Når de kommer tilbage, er de aldrig tilpasset den enkelte.", "rows": "# Læsning\nFortællinger og klassikere | Nye fortællinger og {{classicsCount}} klassikere | ✓ | ✓ | ✓\nBoghylder | Private, til du deler dem | 3 hylder med 10 fortællinger på hver | 10 hylder, ingen grænse for fortællinger | Ingen grænse\nOfflinekapitler | I appsene, når de er klar | ✗ | 30 kapitler | Ingen grænse\nIngen annoncer | Intet mellem dig og næste side | ✗ | ✗ | ✓\n# Skrivning\nSkriv, publicer og snak | Kapitler, kommentarer til linjer, forummer og rum | ✓ | ✓ | ✓\nVersionshistorik | Hent en tidligere kladde frem igen | 14 dage | 30 dage | Alle versioner\nStory Atlas | Karakterer, steder, idéer og akter ved siden af kladden | Alle dele, med grænser | Mere plads end i Gratis | Ingen grænser | Dele: Karakterer, Fortællingens verden, Idéer, Handling, Kapitelplaner og Markedsføring, i alle abonnementer og på alle enheder. Gratis: op til 5 karakterer pr. fortælling, 3 grupper af detaljer pr. karakter, 30 opslag i fortællingens verden, 10 idéer og 3 akter. Pro: mere af det hele end i Gratis og ét fælles Atlas for en serie, for op til 2 serier. Premium: ingen grænse for nogen del og et fælles Atlas for hver serie. Intet, du har lavet tidligere, bliver slettet, når en grænse gælder.\nAtlas for serier | Én fælles verden for alle bøger i en serie | ✗ | 2 serier | Alle serier\nSkjul en fortælling for søgemaskiner | Læsere på {{productName}} kan stadig finde den | ✗ | ✗ | ✓\n# Læsere og statistik\nSamlede tal siden kapitel 1 | Læsninger, likes og kommentarer for hver fortælling | ✓ | ✓ | ✓\nStatistik for fortællingen | Hvilke kapitler der holder på læserne | 30 dage | 12 måneder | Al statistik, fra begyndelsen\nHvor langt læserne kommer, og lande | Hvor læserne stopper, og hvor de er | ✗ | ✓ | ✓\nLikes og kommentarer pr. 100 læsninger | Retfærdigt, uanset hvor langt kapitlet er | ✗ | ✓ | ✓\nDownload statistik som CSV | Alle tal i et regneark | ✗ | ✗ | ✓", "columns": "Gratis | Åbent nu\nPro | Kommer snart\nPremium | Åbent for alle medlemmer i prøveperioden", "heading": "Abonnementerne side om side"}'),
  ('plans', 'af4db99b804c244ae70cf285cd59211f', '{"body": "Premium er gratis, indtil abonnementerne åbner. Ingen betaler uden selv at vælge det.", "heading": "Alle funktioner er åbne i prøveperioden"}'),
  ('plans', '8d10e17c630ae11f56739d6b03d9f8c3', '{"items": [{"answer": "Priserne er ikke fastsat endnu, og ingen betaler nu. {{productName}} offentliggør priserne, før noget abonnement begynder.", "question": "Hvad kommer Pro og Premium til at koste?"}, {"answer": "Hvert medlem bliver på Gratis eller vælger et abonnement. Medlemmer, der er kommet til senest 31. januar 2027, får Pro gratis i 12 måneder, eller i 24 med et invitationslink.", "question": "Hvad sker der, når prøveperioden slutter?"}, {"answer": "Nej. Elever på en skole med et klasserum får Premium gratis.", "question": "Skal elever betale?"}], "heading": "Før du vælger"}'),
  ('plans', '00ef36d70c168eaad3b230d0d9853b2e', '{"heading": "Prøv alle funktioner nu", "button_label": "Bliv medlem gratis"}'),
  ('plans', '1cea01b29edfcfa155ffddeebb23f267', '{"title": "Gratis, Pro og Premium", "description": "Sammenlign Gratis, Pro og Premium. Det bliver ved med at være gratis at læse og skrive. Pro og Premium kommer snart, og alle får Premium i prøveperioden."}'),
  ('plays', '76c0ce1603e143d16fb729000efb3251', '{"intro": "Skriv et navn, tryk på Enter, og skriv replikken.", "title": "Skriv et skuespil på nettet. Opsætningen klarer sig selv.", "button_label": "Bliv medlem gratis", "member_button_label": "Begynd på en fortælling"}'),
  ('plays', 'c9cd444b9efba1cb63928d5c2ad95569', '{"scene": "(En elevatorskakt. To lommelygter.)\nMARA: Var det dig?\nTEO: Jeg skulle lige til at spørge dig.\n(Elevatoren stopper halvvejs.)\nMARA: Hvem er det så, der synger?", "heading": "Prøv opsætningen til skuespil", "typed_label": "Skrevet eller sat ind", "readers_label": "Sådan ser læserne det"}'),
  ('plays', '9498158446b6fc6da75837d9dc014c67', '{"body": "Ret navnet i rollelisten, så ændres replikkerne i den åbne scene også.", "name": "Mara", "scene": "Mara: Var det dig?\nTeo: Jeg skulle lige til at spørge dig.\n(Elevatoren stopper halvvejs.)\nMara: Hvem er det så, der synger?", "heading": "Skift rollens navn én eneste gang", "field_label": "Navn i rollelisten"}'),
  ('plays', '381f0ef44ce88b17e94bde8c74787059', '{"cards": "En rolleliste | Op til 60 roller, hver med en kort linje om sig. | list | Mara, tæller alting ; Teo, hvisker aldrig\nNavnene skriver sig selv færdige | Skriv ét bogstav, og vælg fra rollelisten. | pick | M ; Mara ; Fru Dobre\nRegibemærkninger | Begynd med en parentes. Ordene bliver kursiveret. | direction | (Lyset går ud.)\nEn plan i akter | Story Atlas holder styr på akterne og på, hvem der er med i hver scene. | list | Akt 1, tre scener ; Akt 2, to scener", "heading": "En manusopsætning lavet til scenen"}'),
  ('plays', 'e68ea4cb46a4c9500d65778159ab6881', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-mailadresse. Aldersgrænsen varierer fra land til land.", "title": "Bliv medlem gratis"}, {"body": "Skrivevisningen åbner med opsætningen til skuespil.", "title": "Vælg Skuespil"}, {"body": "To personer og et problem er nok.", "title": "Skriv scene ét"}], "heading": "Kom i gang i 3 trin"}'),
  ('plays', '34eecf270e0d12ec8dff17af210357de', '{"items": [{"answer": "Ja. Når hver linje begynder med et navn og et kolon, kommer navne og replikker på plads.", "question": "Kan jeg sætte et færdigt manuskript ind?"}, {"answer": "Ja. Biblioteket har klassiske skuespil, der åbner uden konto.", "question": "Kan jeg også læse skuespil her?"}, {"answer": "Ikke endnu. Et skuespil har én skribent.", "question": "Kan to personer skrive sammen?"}, {"answer": "Nej. Opsætningen er lavet til scenen.", "question": "Kan man skrive filmmanuskripter?"}], "heading": "Før tæppet går op"}'),
  ('plays', '1a45bbe7e35f461591d311818626ee83', '{"links": "Skriv | Alle opsætninger i samme skrivevisning | /c/write\nStory Atlas | Planlæg rollerne og handlingen | /c/story-atlas", "heading": "Mere at prøve"}'),
  ('plays', 'abd758202d65bc7f6aa7ab27af563aaf', '{"body": "", "heading": "Skriv scene ét", "second_label": "Læs et klassisk skuespil"}'),
  ('plays', '053a1af07d24fa659c8c216c5395235a', '{"title": "Skriv et skuespil på nettet, med færdig manusopsætning", "description": "Skriv et skuespil på nettet. Skriv et navn, tryk på Enter, og skriv replikken. Rolleliste og manusopsætning følger med, gratis."}'),
  ('read', 'b6094e094dfe4d9f666a2684681deef4', '{"intro": "Stop ved en hvilken som helst linje. Læs videre derfra i morgen.", "title": "Læs fortællinger på nettet, gratis. Til turen ud og turen hjem.", "button_label": "Begynd at læse"}'),
  ('read', '8dc145528c5ff9fdafd107f9e1a0eb14', '{"note": "Tryk på en linje for at flytte bogmærket.", "heading": "Brudstykker af en Landsbydegns Dagbog", "link_label": "Læs kapitel 1", "chapter_path": "/s/brudstykker-af-en-landsbydegns-dagbog-4oriav/cc1244v0", "passage_lines": "Det var ellers en fornøielig Aften:\nda Hr. Søren tog sin Hue af efter Maaltidet\nog sagde, som han pleier:\n„agamus gratias!\"\npegte han paa mig istedet for Jens."}'),
  ('read', 'bc38d9427f31deeb94940aa31698632f', '{"heading": "Populære fortællinger i denne uge"}'),
  ('read', 'fcf86d1ed0cf04e234e96567fee1a867', '{"body": "{{classicsCount}} klassikere, og kilden står ved hver af dem. Du behøver ingen konto.", "heading": "Gratis klassikere på det sprog, de blev skrevet på", "link_label": "Udforsk klassikerne", "classic_lines": "da | Dansk | Det var ellers en fornøielig Aften: da Hr. Søren tog sin Hue af efter Maaltidet og sagde, som han pleier: „agamus gratias!\" pegte han paa mig istedet for Jens. | Brudstykker af en Landsbydegns Dagbog, Steen Steensen Blicher\nen | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nit | Italiano | C’era una volta…. — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"}'),
  ('read', 'd5d4ba445f379a9316437d3e6de66440', '{"cards": "Det næste kapitel finder dig | Følg en fortælling, og få en notifikation om hvert nyt kapitel. | message | Kapitel 2 er ude ; Koret i saltminen | pink\nVælg en stemning | Søg efter stemning, genre, sprog eller længde. | tags | Livsbekræftende ; Trist ; Uhyggelig ; Mørk ; Håbefuld ; Hyggelig ; Sjov ; Romantisk ; Anspændt | green\nSaml bøger på en hylde | Giv den et navn, fyld den, og del den, eller hold den privat. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nNattilstand på faste tider | Kapitlerne får sort baggrund mellem to klokkeslæt, du vælger. | clock | 22.00 ; til 07.00 | sky", "heading": "Lavet til en kort tur"}'),
  ('read', '9c2a87245cac140e2a0429ee4cb6400d', '{"heading": "Afsluttede fortællinger"}'),
  ('read', '6261b94147199c22a73a42778b054877', '{"items": [{"answer": "Ja. Klassikerne kan du læse helt uden konto. Af andre fortællinger ser du begyndelsen af hvert kapitel, og med en gratis konto kan du læse resten.", "question": "Kan jeg læse uden konto?"}, {"answer": "Ja. Alle klassikere og alle fortællinger på {{productName}} er gratis at læse.", "question": "Er klassikerne gratis?"}, {"answer": "Ja, i telefonens browser. Kontoen husker linjen på alle enheder.", "question": "Kan jeg læse på telefonen?"}, {"answer": "Nej, {{productName}} viser ingen annoncer nu. Hvis annoncerne kommer tilbage, bliver de aldrig tilpasset den enkelte og aldrig vist i en fortælling.", "question": "Er der annoncer?"}, {"answer": "En fortælling med en højere aldersgrænse end medlemmets alder er skjult for den konto. Alle læsere kan rapportere et kapitel, og et menneske læser hver rapport.", "question": "Hvordan beskytter {{productName}} yngre læsere?"}], "heading": "Før du går i gang"}'),
  ('read', '35277dbca207bbddad59a84cdcc9a971', '{"links": "Sammen | Se, hvad læserne siger om en linje | /c/together\nBogklubber | Læs en bog sammen med andre | /c/book-clubs", "heading": "Mere at prøve"}'),
  ('read', '6fd3017ca2e2f0de0060a797f4888d44', '{"body": "Klassikerne kræver ingen konto. Bliv medlem for at følge fortællinger.", "heading": "Find noget til turen i morgen", "second_label": "Bliv medlem gratis"}'),
  ('read', '6e35a630f934b65d54dbfefcd566b29e', '{"title": "Læs fortællinger og gratis klassikere på nettet", "description": "Læs fortællinger og gratis klassikere på nettet, ét kapitel ad gangen. Med en gratis konto fortsætter du, hvor du slap. Klassikerne kræver ingen konto."}'),
  ('story-atlas', '01d289aa31bd35e9ca414f18738a1e57', '{"intro": "I Story Atlas ligger planen ved siden af kapitlerne: hvem alle er, hvordan de hænger sammen, og hvad der sker hvornår.", "title": "Planlæg karakterer, steder og handling", "button_label": "Bliv medlem gratis", "member_button_label": "Åbn Story Atlas"}'),
  ('story-atlas', 'ff353104f80b99b83a260b570792d74c', '{"ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Fru Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Fru Dobre\nFru Dobre | custom | Ilie Pavel | kender til", "areas": "Karakterer | 10\nRelationer | 11\nFortællingens verden | 11\nHandling | 16\nIdéer | 6", "people": "Ana Pavel | mormor\nIon Pavel | tidligere minearbejder\nIlie Pavel | den femtende stemme\nMihai Rus | buschauffør\nElena Rus | sygeplejerske\nMara Rus | hovedperson | protagonist\nTeo Stan | bedste ven\nBianca Ene | halspastiller\nFru Dobre | korleder\nCorina Lup | førstesopran", "heading": "Story Atlas: Koret i saltminen", "cast_lines": "Mara Rus | Tæller alting, synger alt\nTeo Stan | Den bedste ven, hvisker aldrig\nFru Dobre | Leder koret og fører protokollen\nIlie Pavel | Den femtende stemme\nElena Rus | Maras mor, sygeplejerske", "entry_text": "Luften er tolv grader hele året. Lyden bærer langt: En tone, der synges ved den fjerneste væg, kommer tilbage næsten tre sekunder senere. Sådan hører Mara den femtende stemme for første gang.", "idea_lines": "question | Mara Rus | Tæller Mara nogensinde forkert?\nidea | saltminen | Ekkoet er kortere, når Ilie er i salen.\ntodo | elevatoren | Tjek elevatorens køreplan fra 1974.\ndecision | Fru Dobre | Fru Dobre vidste det. Afslør det i kapitel 15. | done", "sheet_role": "Hovedperson · fortæller 10 kapitler", "rules_label": "Regler, der skal holde", "sheet_lines": "appearance | Lille, med et grønt halstørklæde, som hun aldrig tager af under jorden.\nvoice | Tæller lavt for sig selv. Banker to gange på gelænderet i elevatoren.\nwants | At bevise, at det femtende barn er virkeligt.\nsecrets | Hun tog en side fra protokollen i kapitel 9.", "world_names": "Saltminen\nKorsalen\nElevatoren\nTorsdagskoret\nOversvømmelsen i 1974\nDen femtende stemme: regler", "world_rules": "Elevatoren kan tage otte børn, så den kører to gange.\nTelefonerne har ingen dækning under billetkontoret.", "act_chapters": "Akt 1 · Femten | 1 | Femten | Mara Rus | 2400 | published\nAkt 1 · Femten | 2 | Drengen i den grå trøje | Mara Rus | 1980 | published\nAkt 1 · Femten | 3 | Mara spørger sig frem | Mara Rus | 2500 | published\nAkt 2 · Eftersøgningen | 6 | Turisternes billeder | Mara Rus | 2200 | published\nAkt 2 · Eftersøgningen | 8 | Elevatoren stopper halvvejs | Fru Dobre | 2520 | published\nAkt 3 · Det femtende navn | 14 | Protokollen | Mara Rus | 1840 | published\nAkt 3 · Det femtende navn | 16 | Forår | Mara Rus | 240 | draft"}'),
  ('story-atlas', 'db6ce08d42ca7cdbacaa30fbbf97886e', '{"body": "Planen er privat, indtil du viser en del for læserne. Så kan hver karakter ses fra det kapitel, du vælger.", "title": "Skribenten viser", "heading": "Vis planen uden at afsløre for meget", "story_name": "Koret i saltminen", "shared_cast": "Mara Rus | Tæller alting, synger alt | 1\nTeo Stan | Den bedste ven, hvisker aldrig | 1\nElena Rus | Maras mor, sygeplejerske | 3\nFru Dobre | Leder koret og fører protokollen | 9", "reached_label": "En læser, der er nået til:"}'),
  ('story-atlas', '1e8a6a61e396b952d9d211ecbfa9d9e3', '{"cards": "Link et navn til dets side | Skriv et navn i dobbelte kantede parenteser, så bliver det et link. | link | Tager [[Mara Rus]] nogensinde fejl? ; Skrevet som [[Mara Rus]] | pink\nSøg i hele planen | Karakterer, steder, kapitler, scener og noter. | search | elevator ; Elevatoren ; Fortællingens verden ; Elevatoren stopper halvvejs ; Kapitel 8 | green\nÉt Atlas til en hel serie | Bøgerne deler karakterer og steder. | series | Bog 1 ; Bog 2 ; Bog 3 | yellow\nTag det med som PDF | Vælg, hvilke dele du vil downloade. | checks | Karakterer ; Fortællingens verden ; Handling ; Idéer | sky", "heading": "Karakterer, steder og handling hænger sammen"}'),
  ('story-atlas', 'eb3e3035c620a3918f3f65bf9051b570', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-mailadresse. Aldersgrænsen varierer fra land til land.", "title": "Bliv medlem gratis"}, {"body": "Atlasset åbner samtidig.", "title": "Giv fortællingen et navn"}, {"body": "Et navn er nok. Resten kan vente.", "title": "Tilføj den første karakter"}], "heading": "Kom i gang i 3 trin"}'),
  ('story-atlas', 'b4e7138165c2b745017aca19e0d98c08', '{"note": "[Sådan fungerer Story Atlas](/help/how-to-story-atlas)", "items": [{"answer": "Giv hver af dem en side i Story Atlas med udseende, stemme, ønsker og hemmeligheder. Relationskortet og stamtræet viser, hvordan de hænger sammen.", "question": "Hvordan holder jeg styr på mine karakterer?"}, {"answer": "Kun de dele, du viser for læserne, og kun frem til det kapitel, de er nået til. En enkelt karakter eller et enkelt sted kan forblive privat.", "question": "Kan læserne se planen?"}, {"answer": "Ja. Alle medlemmer bruger hele Atlasset gratis, indtil abonnementerne starter.", "question": "Er Story Atlas gratis?"}], "heading": "Før du begynder at planlægge"}'),
  ('story-atlas', '8149c90cbddc9333360f31c097bf8ec0', '{"links": "Skriv | Prøv skrivevisningen | /c/write\nSkriveguider | Sådan bygger du en karakter | /guides", "heading": "Mere at prøve"}'),
  ('story-atlas', '23748e63da1cb1c2d2fdb7c56ce6c6bc', '{"body": "", "heading": "Begynd med ét navn", "second_label": "Se et færdigt Atlas"}'),
  ('story-atlas', '4c437d2c02fd6afe4f941a5f5bbe212e', '{"title": "Planlæg din fortælling i Story Atlas", "description": "Planlæg fortællingen ét sted: karakterer, relationer, steder, handling og idéer. Planen er privat, indtil du viser en del for læserne."}'),
  ('teachers', '448573fe4a17642e82ac55cf8555a07e', '{"intro": "Eleverne skriver, læser og kommenterer hinandens linjer. Kun klassen kan komme ind.", "title": "Kreativ skrivning i skolen, i et privat rum", "button_label": "Åbn et klasserum"}'),
  ('teachers', 'a7b23cd4ef24e6a8cb1ded0d93c0a6c1', '{"heading": "Kreativ skrivning", "task_due": "Frist fredag kl. 23.59", "room_meta": "Privat · 24 elever", "task_title": "En spøgelseshistorie på 500 ord", "student_lines": "Freja Moss | Afleverede i tirsdags\nBlæk & Vedbend | Kladde, 640 ord\nTeo Vale | Afleverede i mandags", "task_reminder": "Påmindelse om torsdagen"}'),
  ('teachers', '996ab10fab16736daba731ed91e39f28', '{"entries": [{"body": "Åbn et klasserum, og del koden ud. Eleverne bruger den til at komme med.", "title": "Gør klassens rum klar"}, {"body": "En opgave, en frist og en påmindelse dagen før.", "title": "Stil den første opgave"}, {"body": "Eleverne kommenterer en klassekammerats linje og giver klassepoint. Ingen ranglister.", "title": "Giv hinanden respons"}, {"body": "Til alle, der blev færdige, eller efter en klassekonkurrence.", "title": "Print diplomer"}], "heading": "Skriveopgaver til de første fire uger"}'),
  ('teachers', '777258fc8e04052c341ead978ef62caa', '{"body": "Hver elev har 10 point om ugen og giver 1 til 3 til en klassekammerats kapitel. Den, der har skrevet det, ser pointene og kommentaren, men aldrig hvem de kommer fra. Læreren slår pointene til.", "heading": "Klassepoint til tekster, der skiller sig ud", "point_lines": "Huset i nummer 0 | Freja Moss | 2\nEt høfligt spøgelse | Teo Vale | 1\nLektier ved midnat | Blæk & Vedbend | 0"}'),
  ('teachers', '18e07a03303082afcf03349e19bd5e81', '{"body": "Vælg farve, mønster og segl: vores kat eller skolens logo. Diplomet viser pseudonymet. En lærer kan skrive rigtige navne på de printede eksemplarer, og {{productName}} gemmer dem aldrig.", "heading": "Diplomer til eleverne i skolens egen stil", "class_name": "Kreativ skrivning", "person_name": "Freja Moss", "teacher_name": "Karen Holm", "programme_name": "spøgelseskonkurrencen"}'),
  ('teachers', 'ac2d2481e7d95ada318aafd5ea93a2b4', '{"entries": [{"body": "Pr. skole. Skriv til os, og bed om et tilbud.", "title": "Pris"}, {"body": "Ingen rigtige navne. Vi gemmer et brugernavn, en e-mailadresse og en fødselsdato. De opbevares i EU, i Irland.", "title": "Elevernes data"}, {"body": "Ingen i klasserummene.", "title": "Annoncer"}, {"body": "Alle elever oplyser deres fødselsdato. En forælder eller værge giver samtykke, hvor loven kræver det.", "title": "Alder og samtykke"}, {"body": "Åbent for skoler i hele verden.", "title": "Lande"}], "heading": "Det spørger skolelederen om først"}'),
  ('teachers', '2b684333fbf6f26ad83cd623a3f88b8a', '{"items": [{"answer": "Læreren og eleverne i den klasse. Vores moderatorteam kan åbne det for at behandle en rapport. Søgemaskiner kan ikke se det.", "question": "Hvem kan se det, eleverne skriver?"}, {"answer": "Med klassekoden eller linket fra læreren. Læreren kan lave en ny kode når som helst, og så holder den gamle op med at virke.", "question": "Hvordan kommer eleverne med i en klasse?"}, {"answer": "Nej. Alle skoler, offentlige som private, betaler for en licens til klasserum. Licensen holder annoncer ude af klassen. Elevernes data bliver aldrig solgt.", "question": "Er det gratis for skoler?"}], "heading": "Før den første time"}'),
  ('teachers', '936264540ba9835e2e31264b502a4658', '{"links": "Skriv | Skrivevisningen, som eleverne bruger | /c/write\nSkuespil | Et stykke til teaterholdet | /c/plays", "heading": "Mere at prøve"}'),
  ('teachers', '440b00a382347de47cf0dd2434c23525', '{"body": "Fortæl os, hvilken skole det drejer sig om, og hvor mange klasser.", "heading": "Åbn et klasserum", "button_label": "Skriv til os"}'),
  ('teachers', 'db6ce06d1f00bc84a23e833aec09977c', '{"title": "Kreativ skrivning for klasser, i et privat rum", "description": "Et privat skriverum til hver klasse. Stil opgaver med frist, hold konkurrencer uden ranglister, og giv diplomer. Ingen annoncer i klasserummene."}'),
  ('together', 'fdcc4ec694a35f8e34bd548ddb7e2f7c', '{"intro": "Tryk på en linje, og se, hvad læserne sagde om den.", "title": "Et skrivefællesskab på nettet, hvor vi taler om fortællinger linje for linje", "button_label": "Bliv medlem gratis", "member_button_label": "Se forummerne"}'),
  ('together', '86d34f7211775db117804c712415bbc3', '{"note": "Ingen kommentar her endnu.", "heading": "Koret i saltminen, kapitel 1", "talk_lines": "# Mara talte stemmerne igen.\n@bookfox | Hun tæller, når hun er bange. Fin detalje.\n> @inkwolf · Skribent | Det har hun lært af sin mormor.\n# Fjorten.\n# Og så, længst nede i minen, én til. | open\n@teo_ink | Den her læste jeg to gange.\n@bookfox | Er det Ilie? Sig, at det er Ilie.\n> @inkwolf · Skribent | Kapitel 3 kender svaret.\n# Ingen vendte sig om.\n@teo_ink | Fire ord, og jeg satte tekanden fra mig."}'),
  ('together', 'a07bff484dc9d4c704a1bb5a2d0395aa', '{"body": "Forummerne er åbne for alle. Et rum er en gruppes eget sted med egne regler.", "heading": "Skriveforummer og rum", "left_link": "Se forummerne | /forums", "left_intro": "Tag for eksempel det her med:", "left_lines": "Bytte: to kapitler mod to kapitler | Respons\nEn skurk, der tror, han har ret | Skrivetips\nHvad læser du på vej til arbejde? | Læsning", "left_title": "Tal med i forummerne", "right_link": "Se, hvordan rum fungerer | /spaces", "right_intro": "Et rum kan handle om:", "right_lines": "Én fortælling | Læserne, ét kapitel ad gangen\nÉn genre | Fantasy, krimi, kærlighedsbreve\nÉn vane | Et digt hver tirsdag", "right_title": "Åbn et rum"}'),
  ('together', '2f2fc85d88988dfcb520423fa5b6bbb4', '{"cards": "På en enkelt linje | Læserne kommenterer præcis de ord, de tænker på, ikke kun til sidst. | message | »… én til.« ; 3 kommentarer | yellow\nBeskeder på dine vilkår | Alle, dem du følger, eller ingen kan skrive til dig. | tags | Alle ; Dem, jeg følger ; Ingen | sky\nBloker en person | Den, der er blokeret, kan ikke kommentere eller skrive til dig. | lock | Blokeret | green\nEt menneske læser hver rapport | Du behøver ingen konto for at sende en. | flag | Rapportér | pink", "heading": "Respons, der gør det næste kapitel bedre"}'),
  ('together', '3288801fd5fb52eabe434202f1146dec', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-mailadresse. Aldersgrænsen varierer fra land til land.", "title": "Bliv medlem gratis"}, {"body": "En fortælling, et forum eller et rum.", "title": "Vælg et sted"}, {"body": "Én linje om én linje er nok.", "title": "Skriv den første kommentar"}], "heading": "Kom i gang i 3 trin"}'),
  ('together', 'be350e58a63bcb9d14ced090743d3340', '{"items": [{"answer": "På linjerne i et publiceret kapitel og i forummerne, hvor skribenter kan bytte kapitler med hinanden.", "question": "Hvor kan jeg få respons på det, jeg skriver?"}, {"answer": "Alle, der har en konto og kan åbne fortællingen. Skribenten kan slå kommentarer fra.", "question": "Hvem kan kommentere en fortælling?"}, {"answer": "Du bestemmer, hvem der kan sende dig beskeder: alle, dem du følger, eller ingen. Voksne kan aldrig sende beskeder til nogen under 16 år. Når du er 16 eller 17 år, er beskeder fra voksne slået fra, indtil du selv slår dem til.", "question": "Hvem kan sende mig beskeder?"}, {"answer": "Vores team og moderatorerne i hvert rum. Et menneske læser hver rapport. Ingen maskine filtrerer det, folk skriver.", "question": "Hvem modererer?"}], "heading": "Før du kaster dig ud i samtalen"}'),
  ('together', 'a49854b9dcaf1262df079067be809542', '{"links": "Bogklubber | Start en gruppe | /c/book-clubs\nSkriv | Udgiv et første kapitel | /c/write", "heading": "Mere at prøve"}'),
  ('together', '78f59bded7ade4a8a94ec586f4f1ef48', '{"body": "Begynd med den linje, du ikke kan holde op med at tænke på.", "heading": "Vær med i samtalen", "second_label": "Se forummerne"}'),
  ('together', '016993b376d3d3340b6ecc448c560b5c', '{"title": "Skrivefællesskab på nettet, med respons på din tekst", "description": "Bliv en del af et skrivefællesskab på nettet. Kommenter en enkelt linje, få respons i forummerne, og åbn et rum for en genre. Et menneske læser hver rapport."}'),
  ('write', '7b63487bb9538c0911e90ee4a7feedfa', '{"note": "Skriv noget, hvad som helst. Intet gemmes, før du bliver medlem.", "intro": "Find dem, der vil læse med. Læserne følger fortællingen og kommenterer de linjer, der rammer.", "title": "Skriv fortællinger på nettet, ét kapitel ad gangen", "button_label": "Bliv medlem gratis", "member_button_label": "Begynd på en fortælling"}'),
  ('write', '414cbbb134c649081e64c97c6f193ab3', '{"body": "", "heading": "Prøv skrivevisningen", "button_label": "Behold teksten: bliv medlem gratis"}'),
  ('write', '27cd1cf7cb2e4f9c02c0c5efbbabd8c0', '{"body": "Ét afsnit, tre trin.", "note": "Læste det to gange i bussen.", "heading": "Fra noter på telefonen til kapitel ét", "note_by": "@bookfox", "passage": "Mara talte stemmerne igen. Fjorten. Og så, længst nede i minen, én til.", "highlight": "Og så, længst nede i minen, én til.", "notes_meta": "Noter · 23.14", "notes_label": "I noterne", "editor_label": "I skrivevisningen", "editor_title": "Femten", "published_label": "Publiceret, med en kommentar", "published_title": "Koret i saltminen · Kapitel 1"}'),
  ('write', '06c2fea64a21e875aed232697a09422d', '{"body": "I Story Atlas ligger karakterer, steder, handling og idéer ved siden af kapitlerne. Alt er privat, indtil du viser en del for læserne.", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Fru Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Fru Dobre\nFru Dobre | custom | Ilie Pavel | kender til", "areas": "Karakterer | 10\nRelationer | 11\nFortællingens verden | 11\nHandling | 16\nIdéer | 6", "people": "Ana Pavel | mormor\nIon Pavel | tidligere minearbejder\nIlie Pavel | den femtende stemme\nMihai Rus | buschauffør\nElena Rus | sygeplejerske\nMara Rus | hovedperson | protagonist\nTeo Stan | bedste ven\nBianca Ene | halspastiller\nFru Dobre | korleder\nCorina Lup | førstesopran", "heading": "Hold styr på alle karaktererne", "link_label": "Se Story Atlas"}'),
  ('write', 'd8fa00db9f9d2cea301092a3aa8fd452', '{"cards": "Alle fortællinger på én profil | Under ét pseudonym. Kladderne er private. | cover | Koret i saltminen | sky\nLæsere, der kommer igen | Følgere får hvert nyt kapitel. | message | Kapitel 2 er ude ; Koret i saltminen | pink\nIntet går tabt | Alt gemmes, mens du skriver, på alle enheder. | devices | Gemt ; Gemt ; Gemt | green\nSkribenten beholder alle rettigheder | Intet salg. Ingen AI-træning. | byline | Skrevet af ; dig | yellow", "heading": "Det får du fra kapitel ét"}'),
  ('write', '6a111fcba22b84bc34da5b720155a821', '{"entries": [{"body": "Med Google, Microsoft, Discord eller en e-mailadresse. Aldersgrænsen varierer fra land til land.", "title": "Bliv medlem gratis"}, {"body": "Omslaget laver sig selv.", "title": "Giv fortællingen et navn"}, {"body": "Publicer i dag, eller hold det privat.", "title": "Skriv kapitel ét"}], "heading": "Kom i gang i 3 trin"}'),
  ('write', 'b9d268e2bcc5e79b38a38adc80d96528', '{"items": [{"answer": "Ja, det er gratis at skrive på {{productName}}. Indtil abonnementerne starter, får alle medlemmer også Premium gratis. [Se abonnementerne](/c/plans)", "question": "Er det gratis at skrive?"}, {"answer": "Skribenten ejer fortællingen. {{productName}} må kun vise den, og kun indtil skribenten sletter den. [Vilkår for brug](/legal/terms)", "question": "Hvem ejer fortællingen?"}, {"answer": "Alle, der er gamle nok til fortællingens aldersgrænse. Uden konto ser man begyndelsen af hvert kapitel. Fortællinger for voksne er lukket for medlemmer under 18 år.", "question": "Hvem kan læse den?"}], "heading": "Før du går i gang"}'),
  ('write', '91ea9119062446186e4e991d5111caa3', '{"links": "Story Atlas | Hold styr på karakterer og steder | /c/story-atlas\nSkuespil | Skriv en scene, så følger opsætningen med | /c/plays\nKogebøger | Opskrifter og vejledninger, trin for trin | /c/cookbooks", "heading": "Mere at prøve"}'),
  ('write', 'dd9967688a30200231a7fcd1a262559d', '{"body": "", "heading": "Publicer kapitel ét", "second_label": "Læs skriveguiderne"}'),
  ('write', 'fe0b73c58f20dabac81ad0248a3b414d', '{"title": "Skriv og publicer fortællinger på nettet, gratis", "description": "Skriv fortællinger, digte og essays på nettet, gratis, ét kapitel ad gangen. Alt gemmes, mens du skriver. Story Atlas holder styr på karakterer og steder."}'),
  ('plans', 'ac36421a8a201dd3ad4ff3d9dfc559bd', '{"intro": "Gratis bliver ved med at være gratis. Premium er åbent for alle lige nu. Bliv medlem senest 31. januar 2027: Pro gratis i 12 måneder.", "title": "Gratis, Pro og Premium.", "button_label": "Bliv medlem gratis", "title_accent": "Pro og Premium kommer snart.", "member_button_label": "Tilbage til læsningen"}'),
  ('plans', '724edb495ea8e451ea521041f69477f6', '{"items": [{"answer": "Priserne er ikke fastsat endnu, og ingen betaler nu. {{productName}} offentliggør priserne, før noget abonnement begynder.", "question": "Hvad kommer Pro og Premium til at koste?"}, {"answer": "Hvert medlem bliver på Gratis eller vælger et abonnement. Medlemmer, der er kommet til senest 31. januar 2027, får Pro gratis i 12 måneder, eller i 24 med et invitationslink.", "question": "Hvad sker der, når prøveperioden slutter?"}, {"answer": "Nej. Elever på en skole med et klasserum får Premium gratis.", "question": "Skal elever betale?"}], "heading": "Før du vælger"}');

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
             else blocks.block || jsonb_build_object('da', translated.words) end
        order by blocks.place)
      from jsonb_array_elements(versions.content -> 'blocks') with ordinality as blocks (block, place)
      left join landing_words as translated on translated.page_slug = pages.slug
        and translated.english_md5 = md5((blocks.block -> 'en')::text)))
    || case when search_words.words is null then '{}'::jsonb
            else jsonb_build_object('search',
              versions.content -> 'search' || jsonb_build_object('da', search_words.words)) end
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
