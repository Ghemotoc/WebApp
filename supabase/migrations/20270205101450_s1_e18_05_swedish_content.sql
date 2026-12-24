/*
 * Migration: the Swedish words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for Sweden (story S1-E18-05; Robert, 23 Dec 2026, 06:45 UTC: Swedish is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/sv/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: Swedish stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in Sweden.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the Swedish names.
 *   2. The emergency number, helplines and reporting page for Sweden (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in Swedish, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in Swedish, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/668-swedish-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('sv', given.name)
from (values
  ('literary_fiction', 'Litterära romaner'),
  ('contemporary_fiction', 'Samtidsromaner'),
  ('historical_fiction', 'Historiska romaner'),
  ('family_saga', 'Släktkrönikor'),
  ('coming_of_age', 'Uppväxtskildringar'),
  ('womens_fiction', 'Relationsromaner'),
  ('psychological_fiction', 'Psykologiska romaner'),
  ('philosophical_fiction', 'Filosofiska romaner'),
  ('political_fiction', 'Politiska romaner'),
  ('biographical_fiction', 'Biografiska romaner'),
  ('religious_fiction', 'Religiösa och andliga romaner'),
  ('lgbtq_fiction', 'Hbtqi-litteratur'),
  ('war_fiction', 'Krigsromaner'),
  ('westerns', 'Västern'),
  ('sea_stories', 'Sjöberättelser'),
  ('action_adventure', 'Action och äventyr'),
  ('humorous_fiction', 'Humor'),
  ('satire', 'Satir'),
  ('absurdist_fiction', 'Absurdism'),
  ('experimental_fiction', 'Experimentell prosa'),
  ('magical_realism', 'Magisk realism'),
  ('short_stories', 'Noveller'),
  ('flash_fiction', 'Mikronoveller'),
  ('novellas', 'Kortromaner'),
  ('epistolary_fiction', 'Brevromaner'),
  ('folklore', 'Folktro och sägner'),
  ('myth_retellings', 'Myter i ny tappning'),
  ('fables', 'Fabler'),
  ('holiday_stories', 'Högtidsberättelser'),
  ('crime', 'Kriminalromaner'),
  ('mystery', 'Mysterier'),
  ('detective_fiction', 'Detektivromaner'),
  ('cosy_mystery', 'Mysdeckare'),
  ('police_procedural', 'Polisromaner'),
  ('historical_mystery', 'Historiska deckare'),
  ('noir', 'Noir'),
  ('heist', 'Kupphistorier'),
  ('thriller', 'Thriller'),
  ('psychological_thriller', 'Psykologisk thriller'),
  ('domestic_thriller', 'Domestic noir'),
  ('legal_thriller', 'Juridisk thriller'),
  ('political_thriller', 'Politisk thriller'),
  ('medical_thriller', 'Medicinsk thriller'),
  ('techno_thriller', 'Teknothriller'),
  ('espionage', 'Spionromaner'),
  ('suspense', 'Spänning'),
  ('horror', 'Skräck'),
  ('psychological_horror', 'Psykologisk skräck'),
  ('gothic', 'Gotiska romaner'),
  ('ghost_stories', 'Spökhistorier'),
  ('cosmic_horror', 'Kosmisk skräck'),
  ('folk_horror', 'Folkskräck'),
  ('paranormal', 'Paranormalt'),
  ('vampires', 'Vampyrer'),
  ('shapeshifters', 'Varulvar och hamnskiftare'),
  ('zombies', 'Zombier'),
  ('fantasy', 'Fantasy'),
  ('epic_fantasy', 'Episk fantasy'),
  ('high_fantasy', 'High fantasy'),
  ('urban_fantasy', 'Urban fantasy'),
  ('dark_fantasy', 'Dark fantasy'),
  ('historical_fantasy', 'Historisk fantasy'),
  ('romantasy', 'Romantasy'),
  ('sword_and_sorcery', 'Svärd och svartkonst'),
  ('cosy_fantasy', 'Mysig fantasy'),
  ('portal_fantasy', 'Portalfantasy'),
  ('fairy_tale_retellings', 'Sagor i ny tappning'),
  ('superheroes', 'Superhjältar'),
  ('litrpg', 'LitRPG och GameLit'),
  ('science_fiction', 'Science fiction'),
  ('space_opera', 'Rymdopera'),
  ('hard_science_fiction', 'Hård science fiction'),
  ('military_science_fiction', 'Militär science fiction'),
  ('cyberpunk', 'Cyberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Dystopier'),
  ('utopian', 'Utopier'),
  ('post_apocalyptic', 'Postapokalyps'),
  ('time_travel', 'Tidsresor'),
  ('alien_contact', 'Möten med utomjordingar'),
  ('alternative_history', 'Alternativhistoria'),
  ('climate_fiction', 'Klimatfiktion'),
  ('romance', 'Romance'),
  ('contemporary_romance', 'Samtida romance'),
  ('historical_romance', 'Historisk romance'),
  ('regency_romance', 'Regency-romance'),
  ('romantic_comedy', 'Romantisk komedi'),
  ('romantic_suspense', 'Romantisk spänning'),
  ('paranormal_romance', 'Paranormal romance'),
  ('fantasy_romance', 'Fantasy med romantik'),
  ('science_fiction_romance', 'Science fiction med romantik'),
  ('dark_romance', 'Dark romance'),
  ('lgbtq_romance', 'Hbtqi-romance'),
  ('sports_romance', 'Sportromance'),
  ('erotic_romance', 'Erotisk romance'),
  ('erotica', 'Erotik'),
  ('young_adult', 'Unga vuxna'),
  ('ya_contemporary', 'Samtida för unga vuxna'),
  ('ya_fantasy', 'Fantasy för unga vuxna'),
  ('ya_romance', 'Romance för unga vuxna'),
  ('ya_science_fiction', 'Science fiction för unga vuxna'),
  ('ya_dystopian', 'Dystopier för unga vuxna'),
  ('ya_mystery_thriller', 'Mysterier och thriller för unga vuxna'),
  ('ya_horror', 'Skräck för unga vuxna'),
  ('ya_paranormal', 'Paranormalt för unga vuxna'),
  ('ya_historical', 'Historiskt för unga vuxna'),
  ('new_adult', 'New adult'),
  ('childrens_fiction', 'Barnböcker'),
  ('middle_grade', 'Mellanåldern'),
  ('picture_books', 'Bilderböcker'),
  ('early_readers', 'Börja läsa själv'),
  ('fairy_tales', 'Sagor'),
  ('bedtime_stories', 'Godnattsagor'),
  ('animal_stories', 'Djurberättelser'),
  ('childrens_adventure', 'Äventyr för barn'),
  ('childrens_fantasy', 'Fantasy för barn'),
  ('childrens_mystery', 'Mysterier för barn'),
  ('school_stories', 'Skolberättelser'),
  ('funny_stories_for_children', 'Roliga berättelser för barn'),
  ('lyric_poetry', 'Lyrisk poesi'),
  ('free_verse', 'Fri vers'),
  ('sonnets', 'Sonetter'),
  ('haiku', 'Haiku'),
  ('narrative_poetry', 'Berättande poesi'),
  ('epic_poetry', 'Episk poesi'),
  ('prose_poetry', 'Prosapoesi'),
  ('ballads', 'Ballader'),
  ('odes', 'Oden'),
  ('elegies', 'Elegier'),
  ('epigrams', 'Epigram'),
  ('spoken_word', 'Spoken word'),
  ('love_poetry', 'Kärleksdikter'),
  ('nature_poetry', 'Naturlyrik'),
  ('spiritual_poetry', 'Andlig poesi'),
  ('political_poetry', 'Politisk poesi'),
  ('humorous_poetry', 'Humoristisk poesi'),
  ('experimental_poetry', 'Experimentell poesi'),
  ('poetry_for_children', 'Dikter för barn'),
  ('erotic_poetry', 'Erotisk poesi'),
  ('plays', 'Pjäser'),
  ('screenplays', 'Filmmanus'),
  ('monologues', 'Monologer'),
  ('personal_essays', 'Personliga essäer'),
  ('literary_essays', 'Litterära essäer'),
  ('humorous_essays', 'Humoristiska essäer'),
  ('memoir', 'Memoarer'),
  ('autobiography', 'Självbiografier'),
  ('biography', 'Biografier'),
  ('letters_and_diaries', 'Brev och dagböcker'),
  ('travel_writing', 'Reseskildringar'),
  ('nature_writing', 'Natur och miljö'),
  ('food_writing', 'Mat och dryck'),
  ('history', 'Historia'),
  ('military_history', 'Militärhistoria'),
  ('true_crime', 'True crime'),
  ('philosophy', 'Filosofi'),
  ('religion_and_spirituality', 'Religion och andlighet'),
  ('psychology', 'Psykologi'),
  ('self_help', 'Självhjälp'),
  ('health_and_wellbeing', 'Hälsa och välmående'),
  ('parenting_and_family', 'Föräldraskap och familj'),
  ('popular_science', 'Populärvetenskap'),
  ('politics_and_society', 'Politik och samhälle'),
  ('cultural_criticism', 'Kulturkritik'),
  ('literary_criticism', 'Litteraturkritik'),
  ('arts_and_music', 'Konst och musik'),
  ('film_and_television', 'Film och tv'),
  ('sport', 'Sport'),
  ('business_and_economics', 'Företagande och ekonomi'),
  ('writing_and_craft', 'Om skrivande'),
  ('cookery', 'Matlagning'),
  ('crafts_and_making', 'Hantverk och pyssel'),
  ('home_and_garden', 'Hem och trädgård')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'sv';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('sv', given.name)
from (values
  ('feel_good', 'Feelgood'),
  ('sad', 'Sorglig'),
  ('scary', 'Läskig'),
  ('raw', 'Rå'),
  ('twisty', 'Oväntade vändningar'),
  ('dark', 'Mörk'),
  ('hopeful', 'Hoppfull'),
  ('cosy', 'Mysig'),
  ('funny', 'Rolig'),
  ('romantic', 'Romantisk'),
  ('tense', 'Spännande'),
  ('nostalgic', 'Nostalgisk')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'sv';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'sv', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Kärlek'),
  ('Marriage', 'Äktenskap'),
  ('Family', 'Familj'),
  ('Childhood', 'Barndom'),
  ('Youth', 'Ungdom'),
  ('Old age', 'Ålderdom'),
  ('Friendship', 'Vänskap'),
  ('Death', 'Döden'),
  ('Grief', 'Sorg'),
  ('Faith', 'Tro'),
  ('Nature', 'Natur'),
  ('The sea', 'Havet'),
  ('Animals', 'Djur'),
  ('War', 'Krig'),
  ('Revolution', 'Revolution'),
  ('History', 'Historia'),
  ('Politics', 'Politik'),
  ('Power', 'Makt'),
  ('Social class', 'Samhällsklass'),
  ('Poverty', 'Fattigdom'),
  ('Wealth', 'Rikedom'),
  ('Rural life', 'Livet på landet'),
  ('City life', 'Livet i stan'),
  ('Women''s lives', 'Kvinnors liv'),
  ('Injustice', 'Orättvisa'),
  ('Crime', 'Brott'),
  ('Justice', 'Rättvisa'),
  ('Revenge', 'Hämnd'),
  ('Honour', 'Heder'),
  ('Betrayal', 'Svek'),
  ('Jealousy', 'Svartsjuka'),
  ('Ambition', 'Ambition'),
  ('Morality', 'Moral'),
  ('Guilt', 'Skuldkänslor'),
  ('Madness', 'Vansinne'),
  ('Dreams', 'Drömmar'),
  ('Memory', 'Minnen'),
  ('Exile', 'Exil'),
  ('Homeland', 'Hemland'),
  ('Emigration', 'Emigration'),
  ('National identity', 'Nationell identitet'),
  ('Freedom', 'Frihet'),
  ('Slavery', 'Slaveri'),
  ('Colonialism', 'Kolonialism'),
  ('Adventure', 'Äventyr'),
  ('Journey', 'Resa'),
  ('The supernatural', 'Det övernaturliga'),
  ('Myth', 'Myter'),
  ('Legend', 'Sägner'),
  ('Magic', 'Magi'),
  ('Heroes', 'Hjältar'),
  ('Humour', 'Humor'),
  ('Melancholy', 'Melankoli'),
  ('Loneliness', 'Ensamhet'),
  ('Art and artists', 'Konst och konstnärer'),
  ('Education', 'Utbildning'),
  ('Science', 'Vetenskap'),
  ('Mysticism', 'Mystik'),
  ('Desire', 'Begär'),
  ('Beauty', 'Skönhet'),
  ('Time', 'Tid'),
  ('Seasons', 'Årstider'),
  ('Mountains', 'Berg'),
  ('Folk tradition', 'Folktradition'),
  ('Ancient world', 'Antiken'),
  ('Middle Ages', 'Medeltiden'),
  ('16th century', '1500-talet'),
  ('17th century', '1600-talet'),
  ('18th century', '1700-talet'),
  ('19th century', '1800-talet'),
  ('20th century', '1900-talet'),
  ('public domain', 'Fri från upphovsrätt')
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
  ('SE', 'emergency', 1, 'Nödnumret 112', '112', 'https://www.krisinformation.se/en/finding-help-and-services/important-phone-numbers', null, null, 'High'),
  ('SE', 'child_helpline', 1, 'Bris', '116 111', 'https://www.krisinformation.se/en/finding-help-and-services/important-phone-numbers', '24/7', '24/7', 'High'),
  ('SE', 'csam_hotline', 1, 'ECPAT Hotline', null, 'https://ecpat.se/hotline/', 'Online', 'Online', 'High'),
  ('SE', 'police_online_child', 1, 'Polisen, ej akut', '114 14', 'https://www.krisinformation.se/en/finding-help-and-services/important-phone-numbers', null, null, 'High'),
  ('SE', 'crisis_youth', 1, 'Självmordslinjen (Mind)', '90101', 'https://mind.se/en/are-you-experiencing-suicidal-thoughts/', '24/7', '24/7', 'High')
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
select pg_temp.add_translation('help_page', given.page_key, 'sv',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Kom igång$w$, 'Börja här', false,
   $w$## Kontot

Gå med via e-post, Google, Microsoft eller Discord. Ange hela födelsedatumet och välj ett användarnamn. En pseudonym kan du lägga till senare.

## Skriv din första berättelse

1. Öppna **Skriv** och välj **Ny berättelse**.
2. Ange titel, baksidestext, kategori, språk och åldersgräns.
3. Skriv kapitel ett. Utkastet sparas medan du skriver och är privat tills du publicerar.

## Läs

Hitta berättelser efter kategori, popularitet eller datum i [Läs](/discover). Följ en skribent för att få veta när nya kapitel kommer.

## Behöver du något annat?

Läs [hur anmälningar fungerar](/help/reporting-and-safety) eller [skriv till oss](/contact).$w$),
  ('how-to-block-someone', $w$Blockera någon$w$, 'Så gör du', false,
   $w$En blockering gäller direkt, och den andra personen får inte veta det.

## Blockera från en profil

1. Öppna personens profil.
2. Under **Är något fel här?** trycker du på **Blockera** med personens namn.
3. Tryck på **Blockera** igen för att bekräfta.

## Blockera från en chatt

Öppna chatten i **Inkorg**, öppna **Mer** och tryck på **Blockera**.

## Det här gör en blockering

- Ni ser inte varandras profiler, berättelser eller kapitel.
- Ingen av er kan följa den andra. Om ni följer varandra upphör det.
- Personen kan inte skicka meddelanden till dig.

## Sluta blockera

Tryck på **Sluta blockera** på personens profil, eller öppna **Blockerade konton** i [Inställningar](/settings#privacy).

Bryter någon mot reglerna? [Anmäl personen](/help/how-to-report-something) också, så att en moderator kan göra något.$w$),
  ('how-to-change-username-and-avatar', $w$Byt användarnamn, pseudonym eller profilbild$w$, 'Så gör du', false,
   $w$Det gör du i [Inställningar](/settings#profile), under **Profil**. Andra ser dem, så du behöver aldrig använda ditt riktiga namn.

## Användarnamn

Med användarnamnet hittar och nämner andra dig. Det har 3 till 30 tecken och inga mellanslag. Skriv ett nytt och tryck på **Spara**. Du kan byta en gång var 30:e dag, och sidan visar nästa datum.

## Pseudonym

En pseudonym är valfri. Den visas på berättelserna i stället för användarnamnet. Om fältet är tomt visas användarnamnet. Även pseudonymen kan du byta en gång var 30:e dag.

## Om ett namn inte godkänns

Namn med svordomar och namn som liknar vårt teams är spärrade. Om det blev fel trycker du på **Be en moderator kontrollera det**.

## Profilbild

1. Gå till **Profilbild** och välj ansikte, hår, glasögon och färger, eller tryck på **Överraska mig**.
2. Tryck på **Spara profilbilden**.

Profilbilderna är tecknade, så det finns inget foto att ladda upp. För att gå tillbaka till initialer trycker du på **Använd initialer i stället**. Välj cirkeln bakom dem under **Initialernas färg**.

## Rubrik och presentation

Rubriken är en rad under namnet, med högst 80 tecken. Presentationen har högst 300. Alla kan se båda, så skriv inte adress, skola eller telefonnummer.$w$),
  ('how-to-choose-who-reads', $w$Välj vem som kan läsa en berättelse, avsluta den eller ta ner den$w$, 'Så gör du', false,
   $w$Skribenten bestämmer vem som kan läsa en berättelse och kan ändra det när som helst.

## Välj vem som kan läsa den

Öppna **Berättelsens inställningar** och gå till **Vem som kan läsa den**.

- **Offentlig**: finns i Läs, i sökningen, bland taggarna och på profilen.
- **Olistad**: bara den som har länken kan läsa.
- **Privat**: bara skribenten kan läsa, även om kapitel är ute.

## Markera en berättelse som avslutad

När du publicerar det sista kapitlet slår du på **Det här är sista kapitlet**. Berättelsen visas då som **Avslutad**. Om du vill skriva mer ändrar du **Status** till **Pågående** i **Berättelsens inställningar**.

## Ta ner ett kapitel

Öppna kapitlets meny i **Hantera kapitel** och tryck på **Avpublicera**. Då kan läsarna inte öppna det längre. Kommentarerna döljs men raderas inte.

## Radera ett kapitel

Tryck på **Radera** i samma meny. Kapitlet försvinner direkt för läsarna. Det ligger kvar under **Nyligen raderat** i 30 dagar, och med **Återställ** får du tillbaka det. Sedan är det borta för gott.

## Radera en berättelse

1. Gå till **Radera berättelsen** i **Berättelsens inställningar** och tryck på **Radera berättelsen**.
2. Skriv titeln för att bekräfta.

Kapitlen, kommentarerna och anteckningarna försvinner också. **Ångra** fungerar i 30 dagar. Om du vill ha en kopia [laddar du ner berättelsen](/help/how-to-download-data) först.$w$),
  ('how-to-class-space', $w$Gå med i eller led ett klassrum$w$, 'Så gör du', false,
   $w$Ett privat rum för en skolklass. Inget i det är offentligt, och det har varken annonser eller sponsorer.

## Gå med som elev

1. Öppna länken från läraren, eller öppna **Tillsammans** i toppmenyn och välj **Gå med i en klass**.
2. Skriv **Klasskod**, koden du har fått av läraren. Du behöver inte skriva bindestrecken.
3. Tryck på **Hitta klassen** och sedan på **Gå med i klassen**.

Är du ny här? Klasskoden är också en inbjudan. Gå med genom den, så öppnas klassen så fort kontot finns.

## Led ett klassrum som lärare

1. Öppna [Inställningar](/settings) och gå till **Lärarmärke**. Bekräfta en e-postadress från skolan eller ladda upp ett bevis på att du undervisar. Vi kontrollerar beviset inom ungefär två arbetsdagar.
2. Skapa klassrummet och en klasskod.
3. Dela koden eller skriv ut inbjudan till klassen.

Läraren är moderator. Klassen delar berättelser, har skrivtävlingar och får diplom.$w$),
  ('how-to-comments-and-reactions', $w$Kommentarer, gilla-markeringar och reaktioner$w$, 'Så gör du', false,
   $w$Berätta för skribenterna vad du tyckte. Var snäll. En människa läser varje anmälan.

## Gilla ett kapitel

Tryck på **Gilla kapitlet** i slutet av ett kapitel.

## Kommentera

1. Skriv i **Lägg till en kommentar** under kapitlet.
2. Kryssa i **Dölj som spoiler** om du avslöjar något.
3. Tryck på **Skicka kommentar**.

För ett enskilt stycke använder du **Kommentera stycket** bredvid det. För att svara någon trycker du på **Svara** under kommentaren.

## Reagera

Tryck på **Lägg till en reaktion** vid en kommentar och välj Hjärta, Eld, Skratt, Wow, Ledsen eller Stjärna. Tryck på den igen för att ta bort den.

## För skribenter

I **Berättelsens inställningar** har **Vem som kan kommentera** tre val: **Alla**, **Bara följare** eller **Ingen**. **Pausa nya kommentarer** stoppar nya kommentarer ett tag. Kommentarer som bryter mot reglerna kan [anmälas](/help/how-to-report-something).$w$),
  ('how-to-covers-and-pictures', $w$Omslag och bilder$w$, 'Så gör du', false,
   $w$Varje berättelse har ett omslag, och kapitlen kan ha bilder. En bild visas så fort den är uppladdad.

## Välj ett omslag

- **Automatiskt omslag**: görs av titeln. Du behöver inte göra något.
- **Rita ett omslag**: välj en av bakgrunderna och sedan **Ändra färgerna** om du vill. Det kräver inga bildrättigheter och visas direkt.
- **Ladda upp en bild**: spara berättelsen först och ladda sedan upp bilden i **Berättelsens inställningar**.
- **Canva**: anslut ett Canva-konto i **Berättelsens inställningar** och gör omslaget där. Tryck på Return i Canva för att få med dig omslaget tillbaka.

Du kan byta omslag när som helst i **Berättelsens inställningar**.

## Ändra hur titeln ser ut

Under **Stil** väljer du **Etikett**, **Stor titel**, **Initial**, **Bild** eller **Eget**. **Eget** visar den uppladdade bilden utan titel. Tryck på **Använd det automatiska omslaget** för att gå tillbaka.

## Lägg till en bild i ett kapitel

1. Ställ markören där bilden ska vara i kapitlet.
2. Tryck på **Infoga**, välj **Bild** och sedan filen.
3. Skriv en alternativtext (krävs): en kort beskrivning för läsare som inte kan se bilden.

## Vad som är tillåtet

- Platser, saker, teckningar och mönster.
- Aldrig en bild av en verklig person.
- Bara bilder som du har gjort själv eller har rätt att använda.

## När en bild bryter mot reglerna

Tryck på **Anmäl**, så tittar en moderator på bilden samma dag. En bild som bryter mot reglerna döljs eller tas bort, och den som laddade upp den får veta varför.$w$),
  ('how-to-delete-account', $w$Radera kontot$w$, 'Så gör du', false,
   $w$Du kan radera kontot när som helst, på webbplatsen.

## Innan du börjar

Vill du ha kvar det du har skrivit? [Ladda ner uppgifter och berättelser](/help/how-to-download-data) först. Berättelser, kapitel, utkast, kommentarer och meddelanden raderas tillsammans med kontot.

## Radera det

1. Öppna [Inställningar](/settings#delete-account) och gå till **Radera kontot**.
2. Tryck på **Radera kontot**.
3. **Logga in igen för att bekräfta**, så att ingen annan kan göra det på en enhet där du är inloggad.
4. Skriv användarnamnet för att bekräfta.
5. Tryck på **Radera om 14 dagar**.

Kontot stängs direkt och ingen kan se profilen. Vi raderar det för gott 14 dagar senare.

## Har du ändrat dig?

Logga in inom de 14 dagarna och välj **Behåll kontot**. Efter det går kontot inte att få tillbaka.

Inlägg i forumen ligger kvar under ”Raderat konto”, så att samtalen går att följa. Radera ett inlägg först om det också ska bort.$w$),
  ('how-to-download-data', $w$Ladda ner uppgifter och berättelser$w$, 'Så gör du', false,
   $w$Ta med dig allt, när du vill.

## Ladda ner allt

1. Öppna [Inställningar](/settings#download-my-data) och gå till **Ladda ner uppgifter**.
2. Tryck på **Begär uppgifter** och låt fliken vara öppen. Du får en notis när filen är klar.
3. Tryck på **Ladda ner ZIP** medan du är inloggad.

ZIP-filen innehåller varje berättelse som Word-fil och PDF, och en datafil (JSON) som andra appar kan läsa. I datafilen finns kapitel och utkast, kommentarer, meddelanden du har skickat, hyllorna i biblioteket, kontot och inställningarna.

## Ladda ner en berättelse

Under **Ladda ner berättelser** i [Inställningar](/settings#download-my-stories) väljer du en berättelse, sedan **Word**, **PDF** eller **Båda**, och trycker på **Hämta filer**. En avslutad berättelse kan också bli en EPUB för läsplattor.

Länken fungerar i sju dagar och bara när du är inloggad. Du kan göra en ny kopia när som helst.$w$),
  ('how-to-follow-writers', $w$Följ skribenter och berättelser$w$, 'Så gör du', false,
   $w$Följ en skribent eller en berättelse för att få veta när nya kapitel kommer.

## Följ en skribent

1. Öppna skribentens profil genom namnet vid en berättelse eller kommentar.
2. Tryck på **Följ**. Nu står det **Följer** på knappen.
3. Du får en notis för varje nytt kapitel. Tryck på **Följer** igen för att sluta.

## Följ en berättelse

1. Öppna berättelsens sida.
2. Tryck på **Följ berättelsen** för att bara få veta när just den berättelsen får nya kapitel.

## Notiser

Nya kapitel visas i **Inkorg**. Välj vilka som också ska komma som mejl under **Notiser** i [Inställningar](/settings#notifications).$w$),
  ('how-to-forums-and-spaces', $w$Forum och rum$w$, 'Så gör du', false,
   $w$I forumen pratar du om att skriva och läsa. Rum är mindre grupper som medlemmar startar.

## Starta en tråd

1. Öppna **Tillsammans** i toppmenyn, sedan **Forum**, och välj ett forum.
2. Välj **Ny tråd**, ge den en titel och skriv det första inlägget.
3. Tryck på **Publicera tråden**.

Svara i en tråd med **Svara** längst ner.

## Gå med i ett rum

Öppna ett rum och tryck på **Gå med i rummet**. I vissa rum kommer du in direkt, i andra måste ägaren godkänna dig.

## Skapa ett rum

1. Öppna **Tillsammans**, sedan **Rum**, och välj **Skapa ett rum**.
2. Ge det ett namn, en beskrivning och regler om du vill. Välj vem som kan läsa, vem som kan skriva och hur man går med.
3. Tryck på **Skapa rum**. Som ägare kan du välja moderatorer som hjälper till.

Rummen håller isär åldersgrupperna. Ett rum som startas av någon under 16 år tar bara emot medlemmar under 16, och ett rum som startas av någon som är 16 eller äldre tar bara emot medlemmar från 16 år.$w$),
  ('how-to-log-in', $w$Logga in och kom tillbaka till ett konto$w$, 'Så gör du', false,
   $w$Det finns flera sätt att logga in, så ett borttappat lösenord betyder aldrig ett borttappat konto.

## Logga in utan lösenord

1. Öppna [Logga in](/sign-in) och skriv e-postadressen som hör till kontot.
2. Tryck på **Mejla mig en länk** eller **Mejla mig en kod**.
3. Öppna länken eller skriv den sexsiffriga koden. Båda gäller i en timme.

Kom inget mejl? Titta i skräpposten eller under reklam och skicka det sedan igen.

## Återställ lösenordet

1. Tryck på **Glömt lösenordet?** på inloggningssidan.
2. Skriv e-postadressen och tryck på **Skicka länken**.
3. Öppna länken och välj ett nytt lösenord. Länken fungerar en gång och gäller i en timme.

Ett nytt lösenord loggar ut alla andra enheter.

## Logga in med Google, Microsoft eller Discord

Tryck på knappen med det namnet på inloggningssidan. För att ansluta en av dem till ett konto öppnar du [Inställningar](/settings#ways-to-log-in) och går till **Inloggningssätt**.

## Använd en lösennyckel

En lösennyckel öppnar kontot med fingeravtryck, ansikte eller enhetens pinkod. Lägg till en under **Inloggningssätt** med **Lägg till en lösennyckel**. Nästa gång trycker du på **Använd en lösennyckel**.

## För många fel i rad

Inloggningen pausas i några minuter. Sidan säger när du kan försöka igen. Att återställa lösenordet går bra direkt.

## Någon annan är inloggad

Öppna **Inloggade enheter** i [Inställningar](/settings#account), logga ut enheten du inte känner igen och byt lösenord.

Kommer du fortfarande inte in? [Skriv till oss](/contact).$w$),
  ('how-to-messages', $w$Meddelanden$w$, 'Så gör du', false,
   $w$Privata meddelanden är mellan två personer. Moderatorerna läser dem bara när en av de två anmäler ett meddelande.

## Starta en chatt

1. Öppna **Inkorg** och tryck på **Ny chatt**.
2. Välj någon i listan. Den visar de personer du följer som kan ta emot meddelanden.
3. För någon annan öppnar du personens profil och trycker på **Meddelande**.

## Meddelandeförfrågningar

Det första meddelandet från någon du inte följer hamnar under **Förfrågningar**. Personen kan inte skicka fler förrän du trycker på **Godkänn förfrågan**. **Radera förfrågan** tar bort den utan att personen får veta det. **Nej tack** skickar ett kort och vänligt svar, och personen kan inte fråga igen på 30 dagar.

## Vem som kan skriva till dig

Välj det under **Vem som kan skriva till dig** i [Inställningar](/settings#messages). Vuxna börjar med **Alla** och medlemmar under 18 börjar med **Personer du följer**.

- Vuxna kan aldrig skicka meddelanden till någon under 16 år.
- Om du är 16 eller 17 är meddelanden från vuxna av tills du själv slår på dem.

## Är något fel?

Öppna **Mer** i chatten för att blockera eller anmäla. Läs mer i [Blockera någon](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Åldersgränser och märkning$w$, 'Så gör du', false,
   $w$Åldersgränsen säger vem en berättelse är till för. Ingen ser en berättelse med högre åldersgräns än sin egen ålder.

## De tre åldersgränserna

- **För alla**: för alla som är gamla nog att gå med, och passar i skolan. Får innehålla lindrigt våld och fara, några svordomar, romantik utan sexuella detaljer, sorgliga eller läskiga teman.
- **Unga vuxna**: för läsare från 16 år. Får innehålla grova svordomar, mer intensivt våld, sex som nämns men inte skildras, droger och alkohol. Får också innehålla självskada som skildras med omsorg, med en innehållsvarning där det behövs.
- **Vuxna**: för läsare från 18 år. Får innehålla detaljerat sex mellan vuxna, grovt våld och genren Erotik, som alltid ger åldersgränsen Vuxna.

Skribenter under 16 år kan bara välja För alla. Skribenter under 18 år kan välja För alla eller Unga vuxna.

## Välj åldersgräns

1. Gå till **Märkning** när du startar en berättelse, eller senare i **Berättelsens inställningar**.
2. Välj **Åldersgräns**.
3. För Unga vuxna och Vuxna kryssar du i varje skäl som stämmer, till exempel grovt språk eller mörka teman. Läsarna ser skälen innan de börjar.

## Annan märkning

- **Fanfiction** och **Parodi**, när berättelsen bygger på någon annans verk.
- **Handlar om övergrepp eller tvång**: kräver åldersgränsen Unga vuxna eller Vuxna och en innehållsvarning.
- **Innehållsvarning**: några egna ord om vad som finns i berättelsen.
- **Har du använt AI?**: skriv om AI har hjälpt till, och hur.

Om en moderator tycker att en åldersgräns är fel kan moderatorn ändra den och berätta varför. Moderatorn ändrar aldrig orden i berättelsen.$w$),
  ('how-to-reading-settings', $w$Läsinställningar$w$, 'Så gör du', false,
   $w$Gör kapitlen skönare för ögonen. Valen gäller alla kapitel, på alla enheter.

## Ändra dem

1. Öppna ett kapitel.
2. Tryck på **Läsinställningar** (knappen **Aa**).
3. Ändra det du vill. Kapitlet ändras direkt, och valen sparas av sig själva.

## Det här kan du ändra

- **Typsnitt**: Literata, Inter, OpenDyslexic eller Atkinson.
- **Textstorlek**: större eller mindre, eller **Använd enhetens storlek**.
- **Radavstånd**: Tätt, Normalt eller Luftigt.
- **Radbredd**: Smal, Medel eller Bred.
- **Papper**: Vitt, Sepia, Grått eller Svart. **Natt efter klockan** byter till natt mellan två tider du väljer.
- **Tid kvar**: visar hur många minuter som är kvar av kapitlet, i fältet eller på sidan.
- **Läslinjal**: ett band som följer raden du läser.

Knappen för dag och natt i sidfoten ändrar resten av webbplatsen.$w$),
  ('how-to-report-something', $w$Anmäl något$w$, 'Så gör du', false,
   $w$Anmäl allt som bryter mot reglerna eller lagen. En människa bland våra moderatorer läser varje anmälan.

## Anmäl i appen

1. Leta upp knappen **Anmäl** vid berättelsen, kapitlet, kommentaren, profilen, bilden, meddelandet, tråden, inlägget eller rummet.
2. Under **Varför?** väljer du det skäl som passar bäst.
3. Skriv några ord under **Något mer? (valfritt)** om det hjälper.
4. Tryck på **Skicka anmälan**.

Personen du anmäler får inte veta vem som gjorde anmälan.

## Utan konto

Alla kan använda [det öppna anmälningsformuläret](/report). Myndigheter skickar avlägsnandeordrar genom samma formulär.

## Det här händer sedan

En moderator fattar ett beslut och berättar det för dig. Följ dina anmälningar i [Anmälningar och beslut](/my-reports). [Anmälningar och trygghet](/help/reporting-and-safety) förklarar beslut och överklaganden.

Är du i fara just nu? Ring det lokala nödnumret. I EU är det 112.$w$),
  ('how-to-run-class-competitions', $w$Klasstävlingar, poäng och diplom$w$, 'Så gör du', false,
   $w$De här verktygen fungerar i ett [klassrum](/help/how-to-class-space). Bara klassens lärare startar och leder dem.

## Håll en tävling

1. Välj **Årskurs** i klassens inställningar. Gymnasiet år 1 till 3 är årskurs 10 till 12.
2. Tryck på **Starta en klasstävling** på klassens sida.
3. Ge den ett namn, datum och 1 till 6 kriterier, och tryck på **Öppna tävlingen**.
4. När den är slut trycker du på **Bedöm bidragen** och ger poäng till vart och ett.
5. Välj en Vinnare och eventuella Finalister och tryck på **Publicera resultaten**. Efter det går resultaten inte att ändra.

Läraren väljer alltid vinnaren. Appen gör det aldrig. Under årskurs 8 finns ingen Vinnare eller Finalist, och alla elever som är med är Deltagare.

## Var med i en tävling som elev

Öppna klassens sida och tryck på **Delta i tävlingen**. Det är frivilligt, och du kan lämna tävlingen tills den stänger. Kriterierna står på samma kort från början.

## Ge klasspoäng

Klasspoäng är av tills läraren slår på dem. Då får varje elev poäng varje vecka att ge till klasskamraters kapitel.

1. Läs en klasskamrats kapitel till slutet.
2. Välj antal poäng, skriv en kort kommentar om du vill och tryck på **Ge poäng**.

Skribenten ser poängen och kommentaren, aldrig vem som gav dem. Bara läraren ser summorna, och det finns ingen rangordning. Poäng som du inte har gett före söndag 23.59 rumänsk tid (22.59 svensk tid) försvinner.

## Skriv under diplom

När resultaten är publicerade trycker du på **Utfärda diplom**, kontrollerar listan och trycker på **Godkänn och skriv under**. Lärarens namn trycks på varje diplom.

Diplomen visar pseudonymen, eller användarnamnet om det inte finns någon pseudonym. För papperskopior med riktiga namn använder du **Exportera med riktiga namn**. Namnen finns bara i PDF-filerna, och vi sparar dem aldrig.

## Hitta eller kontrollera ett diplom

Elever hittar sina i [Inställningar](/settings), under **Diplom**. Varje diplom visar en webbadress och en kod. Vem som helst kan öppna adressen och skriva in koden för att se om diplomet är äkta.$w$),
  ('how-to-schedule-chapters', $w$Schemalägg kapitel$w$, 'Så gör du', false,
   $w$Skriv i förväg och låt kapitlen publiceras av sig själva, den dag och tid du väljer.

## Schemalägg ett kapitel

1. Öppna kapitlet i redigeraren.
2. Tryck på **Publicera kapitlet**. Under **När det ska publiceras** väljer du **Senare**.
3. Välj datum och tid. Tiden följer klockan på den här enheten, och kapitlet kommer ut inom 5 minuter från den.
4. Tryck på **Schemalägg kapitlet**.

**Hantera kapitel** visar det som **Schemalagt**, med tiden då det kommer ut. Du kan schemalägga upp till ett år i förväg.

## Ändra eller avbryt

Öppna kapitlet, välj en ny tid och schemalägg igen, eller tryck på **Avbryt schemaläggningen** för att behålla det som utkast.

## Ändra ordningen

I **Hantera kapitel** drar du ett kapitel i handtaget eller trycker på **Tidigare** eller **Senare**. Kapitelnumren följer ordningen. Om du flyttar ett publicerat kapitel får du först en fråga, eftersom läsarna ser de nya numren direkt.$w$),
  ('how-to-start-a-story', $w$Starta en berättelse och publicera ett kapitel$w$, 'Så gör du', false,
   $w$En berättelse börjar som ett privat utkast och är dold tills ett kapitel är publicerat.

## Starta berättelsen

1. Öppna [Skriv](/write) och välj **Ny berättelse**. Formuläret har korta steg, och **Nästa** öppnar nästa steg.
2. Ge den en titel och en baksidestext: några rader som läsarna ser innan de öppnar den.
3. Välj berättelsens språk, en kategori och några taggar.
4. Välj åldersgräns. [Åldersgränser och märkning](/help/how-to-ratings-and-labels) förklarar var och en.
5. Välj ett omslag eller behåll det automatiska. [Omslag och bilder](/help/how-to-covers-and-pictures) visar valen.
6. Välj vem som kan läsa: **Offentlig**, **Olistad** (bara den som har länken) eller **Privat**.
7. Tryck på **Skapa och skriv kapitel ett**.

## Skriv och publicera kapitel ett

1. Skriv kapitlet. Utkastet sparas medan du skriver. Vänta tills det står ”Sparat” innan du lämnar sidan.
2. Tryck på **Publicera kapitlet**, behåll **Nu** och bekräfta.
3. En offentlig berättelse syns nu för läsarna. Följarna får en notis när **Berätta för följarna** är på.

## Lägg till fler kapitel

Öppna berättelsens **Hantera kapitel** från [Skriv](/write) och välj **Nytt kapitel**. Vill du publicera senare? Läs [Schemalägg kapitel](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Planera en berättelse med Story Atlas$w$, 'Så gör du', false,
   $w$I Story Atlas ligger planen för varje berättelse bredvid kapitlen. Bara du ser den.

## Öppna den

1. Öppna [Skriv](/write).
2. Tryck på **Story Atlas** högst upp och välj berättelsen.
3. Välj en del i listan och börja fylla i. Allt sparas medan du skriver.

## Delarna

- **Översikt**: vad berättelsen handlar om, hur lång den ska bli och hur långt du har kommit.
- **Karaktärer**: alla i berättelsen, med anteckningar och bilder.
- **Relationer**: hur karaktärerna hör ihop, som en lista, en karta eller ett släktträd. Lägg till en relation hos en karaktär, så visas den hos båda.
- **Berättelsens värld**: platser, föremål, grupper och regler.
- **Handling**: planen för kapitlen, i ordning.
- **Idéer**: anteckningar att komma tillbaka till.
- **Marknadsföring**: säljtexten, en baksidestext och anteckningar inför lanseringen.
- **Läsare**: det som läsarna kan se.

Planen är privat tills du slår på en del under **Läsare**. Då visas den delen tillsammans med den publicerade berättelsen. Berättelsens plan följer med när du [laddar ner dina uppgifter](/help/how-to-download-data).$w$),
  ('how-to-use-the-library', $w$Spara berättelser i biblioteket$w$, 'Så gör du', false,
   $w$Biblioteket sparar berättelserna du läser och platsen där du slutade.

## Spara en berättelse

1. Öppna berättelsens sida och tryck på **Lägg till i biblioteket**.
2. Under **Bibliotek** väljer du **Sparat till senare**.

Nu står det **I biblioteket** på knappen.

## Hitta den igen

Öppna **Bibliotek** i toppmenyn. Där finns fyra flikar:

- **Hyllor**: bokhyllorna du gör.
- **Läslistor**: berättelser sorterade i **Läser**, **Sparat** och **Läst klart**.
- **Följer**: skribenter, berättelser, genrer och taggar som du följer.
- **Historik**: berättelserna du har börjat på. Tryck på **Fortsätt** för att läsa vidare från samma ställe.

En berättelse du öppnar hamnar i **Läser** av sig själv. En som du läser till slutet hamnar i **Läst klart**.

## Gör en bokhylla

En bokhylla samlar berättelser som hör ihop.

1. Tryck på **Lägg till i biblioteket** på en berättelses sida och sedan på **Ny bokhylla**.
2. Skriv ett namn och tryck på **Skapa bokhylla**. Berättelsen ställs på hyllan.

För att lägga till en till berättelse öppnar du dess sida, trycker på samma knapp och väljer bokhyllan.

## Välj vem som ser en bokhylla

En ny bokhylla är privat. Öppna den och gå till **Vem som ser den**. **Bara du** håller den privat. **Alla som har länken** visar hyllans namn, berättelserna och ditt användarnamn, och hyllan syns på din profil.

Bokhyllor är privata tills du fyller 18. Från 18 år väljer du vilka andra får se.

## Byt namn på eller radera en bokhylla

Öppna bokhyllan och tryck på **Byt namn** eller **Radera bokhyllan**. Berättelserna raderas inte när du raderar hyllan.

## Sätt ett läsmål

I **Hyllor** trycker du på **Sätt ett mål** och väljer hur många berättelser du vill läsa varje månad. En berättelse räknas när den kommer till **Läst klart**. Bara du ser målet.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Skriv dikter, pjäser och översättningar$w$, 'Så gör du', false,
   $w$Varje kapitel har en layout. Den bestämmer hur texten ser ut för läsarna.

## Välj layout

Öppna ett kapitel i redigeraren. Under **Layout** väljer du **Prosa**, **Pjäs** eller **Dikt**.

## Skriv en dikt

- Tryck på Enter för en ny rad och två gånger på Enter för en ny strof.
- Tryck på Tab för att dra in en rad.
- Under **Den här dikten** väljer du vänster eller centrerat och slår på **Radnummer** om läsarna behöver dem.

Välj kategorin **Poesi** när du startar en berättelse, så blir den en diktsamling. En dikt kan ha högre åldersgräns än boken, aldrig lägre.

## Skriv en pjäs

1. Skriv en karaktärs namn och tryck på Enter. Nästa rad är repliken.
2. Tryck på Enter igen för nästa namn.
3. Börja en rad med ( för en scenanvisning.

Under **Rollista** trycker du på **Lägg till i rollistan** för att lista karaktärerna. Läsarna ser rollistan på berättelsens sida.

## Översätt en berättelse

Bara skribenten kan lägga till en översättning. Det behövs en surfplatta eller dator, eftersom originalet ligger bredvid översättningen.

1. Öppna berättelsens inställningar och gå till **Språk och klass**. Tryck på **Hantera språk**.
2. Under **Lägg till ett språk** väljer du språket, skriver titeln och trycker på **Lägg till språket**.
3. Tryck på **Översätt** bredvid ett kapitel och skriv.
4. Tryck på **Publicera på** och språket. Originalkapitlet måste vara ute först.

Läsarna kan byta språk från vilket kapitel som helst. Gilla-markeringar och läsningar från alla språk räknas ihop för en och samma berättelse. Ett kapitel som inte är översatt länkar till originalet.$w$),
  ('inbox-and-notifications', $w$Använd inkorgen och välj notiser$w$, 'Så gör du', false,
   $w$Inkorgen samlar chattar och notiser på ett ställe. En siffra bredvid **Inkorg** i toppmenyn visar hur många som är nya.

## Hitta det du behöver

- **Allt**: chattar och notiser tillsammans.
- **Meddelanden**: privata chattar.
- **Notiser**: svar, kommentarer, nya kapitel, nya följare och beslut från moderatorerna.
- **Förfrågningar**: första meddelandet från personer du inte följer.

Tryck på **Markera allt som läst** i **Notiser** när du har sett dem.

## Svara på en kommentar

Öppna notisen, skriv under den och tryck på **Svara**. Svaret hamnar i kapitlet, där andra läsare ser det. Det är inget privat meddelande.

## Svara på en förfrågan

Tryck på **Godkänn**, **Avböj** eller **Blockera**. Den du avböjer får inte veta det.

## Välj vilka mejl du får

Öppna [Inställningar](/settings#notifications) och gå till **Notiser**. För varje sort väljer du **Direkt**, **Samlat varje dag** eller **Av**. Samlat varje dag är ett mejl varje morgon, bara när något har hänt. Om du stänger av ett mejl finns notisen ändå kvar i inkorgen.

Mejl om kontot, säkerhet och ändringar i villkoren skickas alltid.

## Mejl om meddelanden

Öppna **Integritet och trygghet** i [Inställningar](/settings#messages) och gå till **Mejl om meddelanden**. Mejlen säger vem som skrev, aldrig vad personen skrev.

Under tysta timmar väntar mejlen till morgonen. För dig som är under 18 är tysta timmar alltid på, från 22.00 till 07.00 rumänsk tid (21.00 till 06.00 svensk tid).$w$),
  ('join-as-a-teenager', $w$Gå med som tonåring$w$, 'Börja här', true,
   $w$I varje land finns en ålder då man själv får godkänna hur ens uppgifter används. Medlemmar som är yngre än så behöver ett ja från en förälder eller vårdnadshavare innan de kan lägga upp något. I Rumänien är åldern 16 år. ”Åldersgränser per land”, under [Användarvillkoren](/legal/terms), visar de andra länderna.

## Varför vi frågar efter födelsedatum

Det avgör vilka berättelser du ser och vilka skydd som är på. Ingen annan medlem ser det. Datumet måste vara sant. Om vi tvivlar på det ber vi först om bevis. Om datumet är falskt stänger vi kontot.

## Fråga en förälder eller vårdnadshavare

1. Skriv deras e-postadress och tryck på **Skicka mejlet**.
2. De öppnar länken och svarar.
3. När de har sagt ja kan du publicera, kommentera, skriva inlägg och skicka meddelanden.

Du kan läsa medan du väntar. Om de säger nej eller inte svarar inom 14 dagar raderas kontot och dess uppgifter. En förälder eller vårdnadshavare kan ta tillbaka sitt ja när som helst, och då kan kontot bara användas för att läsa.

## Ålderskontrollen i Storbritannien, Australien och Brasilien

Lagen där kräver en ålderskontroll. Didit uppskattar åldern från en selfie, och vi får aldrig bilden. Tills kontrollen är godkänd kan du bara läsa. Utan godkänd kontroll eller åldersbevis raderas kontot efter 14 dagar.

## När kontrollen inte stämmer

Vi stänger aldrig ett konto bara på grund av uppskattningen från en selfie. Tryck på **Skicka åldersbevis** och skicka ett dokument som visar födelsedatumet. Visa hela dokumentet, utan att täcka något. Har du ingen id-handling? En förälder eller vårdnadshavare kan skicka sin egen tillsammans med ditt födelsebevis eller personbevis. En människa kontrollerar det, oftast inom 2 arbetsdagar. Filen raderas efter beslutet, inom högst 30 dagar.

## Födelsedatumet är fel

[Skriv till oss](/contact). Medlemmar kan inte ändra det själva. Vi rättar det när vi är säkra på att det nya datumet stämmer.

## Skydd för dig som är under 18

- Vuxna kan aldrig skicka meddelanden till någon under 16 år.
- Om du är 16 eller 17 är meddelanden från vuxna av tills du själv slår på dem.
- Berättelser med en högre åldersgräns än din ålder är dolda.
- Bara medlemmar som har fyllt 18 kan publicera berättelser för vuxna.$w$),
  ('night-mode-and-contrast', $w$Nattläge, hög kontrast och mindre rörelse$w$, 'Så gör du', false,
   $w$De här valen ändrar hur hela webbplatsen ser ut. De sparas på kontot, så de följer med till alla dina enheter.

## Slå på nattläge

Tryck på **Natt** i sidfoten. Samma knapp heter **Dag** när du vill tillbaka.

Fler val finns i [Inställningar](/settings#reading), under **Läsning och utseende**. Under **Läge** väljer du **Ljust**, **Natt** eller **Som enheten**.

## Gör texten lättare att se

Slå på **Hög kontrast** på samma ställe. Sidorna blir helt vita, eller svarta på natten. På dagen blir text och kanter mörkare.

## Stoppa animationer

Slå på **Mindre rörelse**. Animationerna stannar, och sidorna byts direkt.

## Om en inställning inte går att stänga av

Då ber mobilen eller datorn redan om mer kontrast eller mindre rörelse, och webbplatsen följer det. Ändra det i enhetens inställningar.

Vill du byta typsnitt och textstorlek i kapitlen? Läs [Läsinställningar](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Abonnemang och gratis Pro$w$, 'Så gör du', false,
   $w$Det finns tre abonnemang: Free, Pro och Premium. Betalningarna har inte startat, så alla medlemmar använder funktionerna i Premium gratis.

## Se kontots abonnemang

Öppna [Inställningar](/settings#plan) och gå till **Abonnemang**. Där står vilket abonnemang kontot har, varför och vilket datum det tar slut.

## Vem som får Pro gratis

- Den som går med genom en inbjudan får Pro gratis i 24 månader.
- Alla som går med senast den 31 januari 2027 får det gratis i 12 månader.

Pro läggs till när kontot skapas, så det finns ingen kod att skriva.

## Jämför abonnemangen

[Sidan om abonnemang](/c/plans) visar vad som ingår i varje abonnemang.

## Vad händer med det du redan har gjort

Berättelser och planer som du har skrivit finns kvar och går att redigera, även när de går över en gräns i Free.$w$),
  ('reporting-and-safety', $w$Anmälningar och trygghet$w$, 'Trygghet', true,
   $w$## Anmäl något

Varje berättelse, kapitel, kommentar och profil har knappen **Anmäl**. Välj vad som är fel, skriv några ord om du vill och skicka. En människa bland våra moderatorer läser varje anmälan.

Du kan också [anmäla något utan konto](/report). Myndigheter skickar avlägsnandeordrar genom samma formulär.

## Det här händer sedan

En moderator bestämmer vad som händer och berättar varför för dig. Om vi döljer eller tar bort något får den som publicerade det en motivering och kan överklaga. Du kan följa dina anmälningar i [Anmälningar och beslut](/my-reports).

## Om du är i fara

Om du eller någon annan är i fara just nu, ring det lokala nödnumret. I EU är det 112.$w$),
  ('rules-walkthrough-1-kindness', $w$Var snäll$w$, 'Regler', true,
   $w$Varje berättelse här är skriven av en verklig person. Säg vad du tyckte fungerade och vad som inte gjorde det. Prata om texten, aldrig om den som skrev den.

Inga förolämpningar, hot eller drev. Om du inte skulle säga det till någon ansikte mot ansikte, skriv det inte.$w$),
  ('rules-walkthrough-2-privacy', $w$Håll personliga uppgifter privata$w$, 'Regler', true,
   $w$Dela inte ditt telefonnummer, din e-postadress, din hemadress eller din skola, och be ingen annan om deras.

Om någon vill flytta chatten någon annanstans eller träffas, berätta för en vuxen du litar på och anmäl det.$w$),
  ('rules-walkthrough-3-ratings', $w$Åldersgränser håller berättelserna på rätt plats$w$, 'Regler', true,
   $w$Varje berättelse har en åldersgräns: För alla, Unga vuxna eller Vuxna. Du ser bara berättelser som passar din ålder.

Välj den åldersgräns som stämmer när du skriver. Om en berättelse verkar ha fel åldersgräns, anmäl den.$w$),
  ('rules-walkthrough-4-report', $w$Anmäl eller blockera när något känns fel$w$, 'Regler', true,
   $w$Varje berättelse, kommentar, inlägg, meddelande och profil har **Anmäl**. Moderatorerna läser varje anmälan, och personen du anmäler får inte veta vem som skickade den.

**Blockera** betyder att ni inte ser varandras berättelser och att personen inte kan hitta din profil, följa dig eller skicka meddelanden till dig. Personen får inte veta det.$w$),
  ('warnings-limits-and-appeals', $w$Varningar, begränsningar och överklaganden$w$, 'Trygghet', true,
   $w$När något bryter mot reglerna bestämmer en person i vårt team vad som händer. Vi berättar varför, och du kan överklaga. Vi väntar med att berätta bara när lagen kräver det, till exempel under en polisutredning.

## Se ett beslut

Öppna [Anmälningar och beslut](/my-reports). Varje beslut säger vad vi har gjort, varför, vilken regel det gäller och hur vi upptäckte det.

## Vad en anmärkning gör

För de flesta regler varnar vi oftast först. Varje regelbrott ger en anmärkning, och den ligger kvar på kontot i 12 månader.

1. **Första anmärkningen**: en varning, och vi förklarar vad du ska ändra.
2. **Andra anmärkningen**: en varning och en begränsning i 7 dagar, till exempel inga kommentarer eller meddelanden.
3. **Tredje anmärkningen**: en varning, och kontot är tillfälligt avstängt i 30 dagar. Du kan fortfarande logga in, läsa, överklaga och ladda ner dina uppgifter. Du kan inte skriva inlägg, kommentarer eller meddelanden.
4. Efter tre anmärkningar stängs kontot vid nästa regelbrott. Du får inte öppna ett nytt så länge spärren gäller.

Vid ett allvarligt regelbrott kan vi hoppa över steg.

## När ett konto stängs direkt

Ett regelbrott av vilket slag som helst kan leda till att kontot stängs utan varning. Brott mot lagen eller säkerhetsreglerna gör det alltid. Exempel är att skada ett barn, verkliga hot, ett falskt födelsedatum och att kringgå en ålderskontroll. Hela listan finns i [Riktlinjerna för gemenskapen](/legal/guidelines).

## Överklaga ett beslut

Det är gratis att överklaga. Du har sex månader på dig från beslutet.

1. Öppna [Anmälningar och beslut](/my-reports) och leta upp beslutet.
2. Tryck på **Överklaga beslutet**.
3. Skriv varför beslutet är fel och tryck på **Skicka överklagandet**.

När det är möjligt tittar en annan moderator på det. Vi skriver till dig med resultatet och skälen. Om vi hade fel upphäver vi beslutet direkt.

Om du inte kan logga in, [skriv till oss](/contact).

Om du har anmält något och inte håller med om vårt svar kan du också överklaga. [Skriv till oss](/contact) inom sex månader.

## Det här gör vi aldrig

Vårt team ändrar aldrig dina ord och skriver aldrig en ny titel åt dig.$w$),
  ('writers-rights', $w$Skribenters rättigheter$w$, 'Rättigheter', false,
   $w$Berättelserna tillhör dem som skriver dem. Hela texten finns i [villkoren](/legal/terms). Här är de korta svaren.

## Vem äger det jag skriver?

Det gör du. Du behåller upphovsrätten till dina berättelser, dikter, essäer, kommentarer, inlägg och bilder. Du behåller också dina rättigheter som upphovsperson: att bli namngiven på det sätt du väljer och att ingen ändrar ditt verk på ett sätt som skadar ditt namn eller din egenart som skribent.

## Vad får ni göra när jag publicerar här?

Bara visa verket för läsare, där du väljer. Vi får inte sälja det, trycka det, översätta det, använda det i vår reklam utanför appen eller ge det till någon annan. Om vi någon gång vill göra det frågar vi dig först, separat och skriftligt. Ett undantag finns: om en berättelse anmäls och våra moderatorer inte kan läsa språket får vi låta en maskin översätta den åt dem, bara för att de ska kunna avgöra anmälan. Vi använder det inte för att träna AI, och vi låter ingen annan göra det.

## Kan teamet ändra mina ord?

Nej, inte ens om du ber om det. Om en del av en berättelse bryter mot lagen eller reglerna kan en moderator dölja berättelsen eller klippa bort just det avsnittet. Då står det ”[Borttaget av moderatorerna]” där, och moderatorn berättar varför. Du kan [överklaga beslutet](/help/reporting-and-safety).

## Vem bestämmer vem som kan läsa en berättelse?

Det gör du. I **Berättelsens inställningar** väljer du **Offentlig**, **Olistad** (bara den som har länken) eller **Privat**.

## Kan jag ta med mig mina berättelser?

Ja, när som helst. [Ladda ner uppgifter och berättelser](/help/how-to-download-data) ger dig varje berättelse som Word-fil och PDF.

## Kan jag radera allt?

Ja. [Radera kontot](/help/how-to-delete-account), så försvinner berättelserna också. Inlägg i forumen ligger kvar under ”Raderat konto”, så radera dem först om de också ska bort.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'sv',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$Vad är {{productName}}?$w$, 'home', false, 0,
   $w${{productName}} är en gratis webbplats där du kan läsa och skriva berättelser, dikter, pjäser och essäer. Skribenter publicerar ett kapitel i taget och behåller rättigheterna till det de skriver. Läsare kommenterar enskilda rader, pratar i forumen och läser {{classicsCount}} klassiker i sin helhet utan konto. Lärare kan öppna ett privat rum för en klass.$w$),
  ('is-it-free', $w$Är {{productName}} gratis?$w$, 'both', false, 1,
   $w$Ja. Att läsa, skriva och kommentera är och förblir gratis. Gå med senast den 31 januari 2027, så är Pro gratis i 12 månader, eller i 24 med en inbjudningslänk.$w$),
  ('who-owns-my-story', $w$Vem äger en berättelse?$w$, 'both', false, 2,
   $w$Skribenten äger berättelsen. Att publicera på {{productName}} ger bara {{productName}} tillstånd att visa den, och tillståndet upphör när skribenten raderar den. Skribenten kan publicera samma berättelse på andra ställen också. [Användarvillkor](/legal/terms)$w$),
  ('ai-training', $w$Används berättelser för att träna AI?$w$, 'both', true, 3,
   $w$Nej. {{productName}} använder aldrig berättelser för att träna AI och säljer dem aldrig. Webbplatsen säger också till AI-robotar att inte samla in berättelsernas kapitel, som det står i användarvillkoren. [Användarvillkor](/legal/terms)$w$),
  ('who-can-join', $w$Vem kan gå med?$w$, 'both', true, 4,
   $w$Alla som är gamla nog i sitt land kan gå med, och åldern skiljer sig mellan länder. Vissa yngre medlemmar behöver också ett ja från en förälder eller vårdnadshavare. I Storbritannien, Australien och Brasilien tillkommer en ålderskontroll.$w$),
  ('age-check', $w$Hur kontrollerar ni åldern?$w$, 'both', true, 5,
   $w$Du anger hela ditt födelsedatum när du går med. Om datumet är falskt stänger vi kontot. I Storbritannien, Australien och Brasilien tillkommer en ålderskontroll.$w$),
  ('keeping-safe', $w$Hur håller ni människor trygga?$w$, 'both', true, 6,
   $w$En människa läser varje anmälan och förklarar beslutet. Åldersgränser döljer berättelser som läsaren är för ung för. Vuxna kan aldrig skicka meddelanden till någon under 16 år.$w$),
  ('how-do-ads-work', $w$Finns det annonser?$w$, 'both', false, 7,
   $w$Just nu finns inga annonser. Om de kommer tillbaka blir de aldrig personanpassade och visas aldrig i en berättelse eller en klass.$w$),
  ('class-space', $w$Vad är ett klassrum?$w$, 'both', false, 8,
   $w$Ett klassrum är ett privat rum för en skolklass. Eleverna går med genom en kod från läraren, och ingen utanför klassen kan se det. Klassrum visar aldrig annonser.$w$),
  ('read-without-account', $w$Kan jag läsa utan konto?$w$, 'both', false, 9,
   $w$Ja, delvis. Klassikerna går att läsa helt. Andra berättelser visar början av varje kapitel, och med ett gratis konto öppnas resten. Då kan du också kommentera, följa och ha ett bibliotek.$w$),
  ('pro-and-premium', $w$Vad ger Pro och Premium?$w$, 'both', false, 10,
   $w$Pro ger fler läslistor, en längre versionshistorik och utförligare statistik om berättelserna. Premium har inga annonser och inga gränser. Läsning offline kommer med apparna. Tills abonnemangen startar får alla medlemmar alla funktioner i Premium gratis.

[Visa abonnemang](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'sv', $w${
  "lede": "Skriv och publicera berättelser, dikter och essäer på nätet, ett kapitel i taget. Läs andra skribenter och tusentals klassiker gratis.",
  "stay": {
    "note": "Den här raden fick mig att stanna upp.",
    "cards": [
      {
        "body": "{{classicsCount}} klassiker, från Selma Lagerlöf till August Strindberg. Läs dem utan konto.",
        "link": "Utforska klassikerna",
        "title": "Läs klassiker gratis"
      },
      {
        "body": "Räkna med det oväntade. Läsarnas kommentarer gör din påhittade värld lite bättre.",
        "link": "Så fungerar det",
        "title": "Respons på en enda rad"
      },
      {
        "body": "Eleverna får prova på skrivandets hantverk.",
        "link": "För lärare",
        "title": "Gjort för klasser"
      }
    ],
    "answer": "Tack! Den var svårast av alla att skriva.",
    "heading": "Det här får du, gratis"
  },
  "steps": {
    "items": [
      {
        "body": "Med Google, Microsoft, Discord eller en e-postadress. Åldersgränsen varierar mellan länder.",
        "title": "Gå med gratis"
      },
      {
        "body": "Få berättelser som passar.",
        "title": "Välj genrer"
      },
      {
        "body": "Läs ett, eller börja på ett eget. Publicera när du är redo.",
        "title": "Läs eller skriv kapitel ett"
      }
    ],
    "button": "Gå med gratis",
    "heading": "Kom igång i 3 steg"
  },
  "search": {
    "title": "Läs och skriv berättelser och dikter på nätet, gratis",
    "hidden": false,
    "description": "Läs gratis berättelser, dikter och klassiker på nätet. Skriv en berättelse, publicera den kapitel för kapitel och prata om den med läsarna."
  },
  "closing": {
    "body": "Det gör inget om du inte vet var du ska börja. I skrivguiderna, som är gratis, lär du dig att börja en berättelse, skriva dialog, avsluta ett kapitel och göra texten redo att publicera.",
    "heading": "Alla berättelser är lite trassliga i början.",
    "primaryButton": "Börja skriva",
    "secondaryButton": "Läs skrivguiderna"
  },
  "eyebrow": "",
  "heroNote": "Gratis att läsa och skriva.",
  "factsLine": "Kommentera vilken rad som helst · Ingen AI-träning på berättelser · Gratis att gå med",
  "storyParts": {
    "lede": "Upptäck vad {{productName}} kan göra.",
    "read": {
      "tab": "Läs",
      "body": "Läs var du än är. Skapa ett konto i dag så ligger bokmärket kvar på rätt sida.",
      "link": "Börja läsa",
      "heading": "Läs gratis berättelser på nätet, kapitel för kapitel"
    },
    "write": {
      "tab": "Skriv",
      "body": "Ligger det en berättelse i anteckningsappen? Ge den ett omslag och publicera kapitel ett. Eller dela mormors hemliga recept.",
      "link": "Mer om att skriva",
      "button": "Behåll texten: gå med gratis",
      "heading": "Skriv och dela dina berättelser på nätet"
    },
    "classes": {
      "tab": "Klasser",
      "body": "Låt eleverna läsa och skriva om vartannat, så växer både fantasin och ordförrådet. Ett rum för språklärare, skrivarkurser och skolor.",
      "link": "För lärare",
      "figure": "10",
      "points": [
        "Uppgifter",
        "Tävlingar",
        "Diplom"
      ],
      "heading": "Ett privat skrivrum för varje klass",
      "figureLabel": "klasspoäng i veckan till texter som sticker ut"
    },
    "heading": "Allt en berättelse behöver",
    "together": {
      "tab": "Tillsammans",
      "body": "Gör en skribents dag lite bättre. Säg vad du tyckte om och vad som kan bli bättre. I forumen kan de som skriver ge varandra respons och prata om texter de håller på med.",
      "line": "Det sista brevet var till henne.",
      "link": "Mer om Tillsammans",
      "note": "Det där såg jag inte komma.",
      "answer": "Tack! Jag skrev om raden fyra gånger.",
      "heading": "Berätta för dina favoritskribenter vad du tycker",
      "lineRest": "De andra hade hon läst i ordning, ett varje kväll, i ett år."
    }
  },
  "headlineFirst": "Läs mer. Skriv mer.",
  "primaryButton": "Börja skriva",
  "headlineSecond": "Prata om det.",
  "secondaryButton": "Börja läsa",
  "questionsHeading": "Innan du går med"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'sv',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Skrivguider',
   'Korta, praktiska guider till att skriva berättelser, dikter och pjäser, var och en med en övning att prova.'),
  ('start', 1, 'Kom igång',
   'Börja på en berättelse, hitta en idé och håll i gång.'),
  ('characters', 2, 'Karaktärer',
   'Människor som läsarna bryr sig om: vad de vill, vad som hindrar dem och vad de kan förlora.'),
  ('scenes-and-structure', 3, 'Scener och struktur',
   'Dialog, att gestalta och berätta, och scener som för berättelsen framåt.'),
  ('serial-writing', 4, 'Skriva följetong',
   'Kapitel som läsarna läser klart, och slut som får dem att komma tillbaka till nästa.'),
  ('poems-plays-non-fiction', 5, 'Dikter, pjäser och facklitteratur',
   'De första dikterna, pjäserna och sanna berättelserna, var och en med sin egen form.'),
  ('edit-and-share', 6, 'Redigera och dela',
   'Redigera ditt eget utkast, och ge och få respons som hjälper.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'sv', given.name, given.description, given.posting_hint
from (values
  ('community', 'Gemenskap', '',
   ''),
  ('writing-craft', 'Skrivande', '',
   ''),
  ('reading', 'Läsning', '',
   ''),
  ('introductions', 'Presentationer', 'Säg hej och berätta vad du skriver',
   ''),
  ('first-chapters', 'Första kapitlen', 'Inledningar och de första 1 000 orden i en berättelse',
   'I Första kapitlen lägger du upp högst 2 000 ord åt gången. Skriv också vilken sorts feedback du vill ha.'),
  ('fantasy-and-sci-fi-openings', 'Inledningar i fantasy och science fiction', '',
   ''),
  ('school-and-everyday-life', 'Skola och vardag', '',
   ''),
  ('long-reads', 'Längre texter (över 3 000 ord)', '',
   ''),
  ('poetry-swaps', 'Byt dikter med varandra', '',
   ''),
  ('feedback-swap', 'Byt feedback', 'Byt kapitel och ge varandra ärlig feedback',
   ''),
  ('worldbuilding', 'Världsbygge', 'Kartor, magisystem och påhittade platser',
   ''),
  ('language-help', 'Språkhjälp', 'Grammatik, diakritiska tecken och att skriva på rumänska eller engelska',
   ''),
  ('book-talk', 'Bokprat', 'Vad du läser och vad du tycker om det',
   ''),
  ('school-reading-list', 'Skolans läslista', 'Prata om böckerna ni läser i skolan',
   ''),
  ('contests', 'Tävlingar', 'Skrivtävlingar, skrividéer och utmaningar',
   ''),
  ('essays-and-true-stories', 'Essäer och sanna berättelser', '',
   ''),
  ('essays-and-opinion', 'Essäer och åsikter', 'Personliga essäer, åsiktstexter och hur man bygger ett argument',
   ''),
  ('true-stories-and-memoir', 'Sanna berättelser och memoarer', 'Att skriva om sitt eget liv, sin familj och platserna man känner',
   ''),
  ('help-and-ideas', 'Hjälp och idéer', 'Frågor om appen, felrapporter och idéer till nya funktioner',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'sv'
);

/* ---------- 5. The offer banner ---------- */

-- The Swedish line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'sv', $w$Gå med senast 31 januari 2027: Pro gratis i 12 månader.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'sv'
  );
