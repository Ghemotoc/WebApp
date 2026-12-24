/*
 * Migration: the German words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for Germany and Austria (story S1-E18-08; Robert, 23 Dec 2026, 06:45 UTC: German is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/de/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: German stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in Germany and Austria.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the German names.
 *   2. The emergency number, helplines and reporting page for Germany and Austria (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in German, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in German, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/673-german-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('de', given.name)
from (values
  ('literary_fiction', 'Literarische Prosa'),
  ('contemporary_fiction', 'Gegenwartsliteratur'),
  ('historical_fiction', 'Historische Romane'),
  ('family_saga', 'Familiensaga'),
  ('coming_of_age', 'Coming-of-Age'),
  ('womens_fiction', 'Frauenromane'),
  ('psychological_fiction', 'Psychologische Romane'),
  ('philosophical_fiction', 'Philosophische Romane'),
  ('political_fiction', 'Politische Romane'),
  ('biographical_fiction', 'Biografische Romane'),
  ('religious_fiction', 'Religiöse und spirituelle Romane'),
  ('lgbtq_fiction', 'LGBTQ+-Literatur'),
  ('war_fiction', 'Kriegs- und Militärromane'),
  ('westerns', 'Western'),
  ('sea_stories', 'Seegeschichten'),
  ('action_adventure', 'Action und Abenteuer'),
  ('humorous_fiction', 'Humorvolle Geschichten'),
  ('satire', 'Satire'),
  ('absurdist_fiction', 'Absurde Literatur'),
  ('experimental_fiction', 'Experimentelle Prosa'),
  ('magical_realism', 'Magischer Realismus'),
  ('short_stories', 'Kurzgeschichten'),
  ('flash_fiction', 'Kürzestgeschichten'),
  ('novellas', 'Novellen'),
  ('epistolary_fiction', 'Briefromane'),
  ('folklore', 'Volkssagen und Legenden'),
  ('myth_retellings', 'Neu erzählte Mythen'),
  ('fables', 'Fabeln'),
  ('holiday_stories', 'Festtagsgeschichten'),
  ('crime', 'Krimi'),
  ('mystery', 'Rätselkrimi'),
  ('detective_fiction', 'Detektivgeschichten'),
  ('cosy_mystery', 'Cosy Crime'),
  ('police_procedural', 'Polizeikrimi'),
  ('historical_mystery', 'Historischer Krimi'),
  ('noir', 'Noir'),
  ('heist', 'Heist'),
  ('thriller', 'Thriller'),
  ('psychological_thriller', 'Psychothriller'),
  ('domestic_thriller', 'Domestic Thriller'),
  ('legal_thriller', 'Justizthriller'),
  ('political_thriller', 'Politthriller'),
  ('medical_thriller', 'Medizinthriller'),
  ('techno_thriller', 'Technothriller'),
  ('espionage', 'Spionage'),
  ('suspense', 'Spannung'),
  ('horror', 'Horror'),
  ('psychological_horror', 'Psychologischer Horror'),
  ('gothic', 'Schauerroman'),
  ('ghost_stories', 'Geistergeschichten'),
  ('cosmic_horror', 'Kosmischer Horror'),
  ('folk_horror', 'Folk Horror'),
  ('paranormal', 'Paranormales'),
  ('vampires', 'Vampire'),
  ('shapeshifters', 'Werwölfe und Gestaltwandler'),
  ('zombies', 'Zombies'),
  ('fantasy', 'Fantasy'),
  ('epic_fantasy', 'Epische Fantasy'),
  ('high_fantasy', 'High Fantasy'),
  ('urban_fantasy', 'Urban Fantasy'),
  ('dark_fantasy', 'Dark Fantasy'),
  ('historical_fantasy', 'Historische Fantasy'),
  ('romantasy', 'Romantasy'),
  ('sword_and_sorcery', 'Sword and Sorcery'),
  ('cosy_fantasy', 'Cosy Fantasy'),
  ('portal_fantasy', 'Portal-Fantasy'),
  ('fairy_tale_retellings', 'Neu erzählte Märchen'),
  ('superheroes', 'Superhelden'),
  ('litrpg', 'LitRPG und GameLit'),
  ('science_fiction', 'Science-Fiction'),
  ('space_opera', 'Space Opera'),
  ('hard_science_fiction', 'Hard Science-Fiction'),
  ('military_science_fiction', 'Military Science-Fiction'),
  ('cyberpunk', 'Cyberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Dystopie'),
  ('utopian', 'Utopie'),
  ('post_apocalyptic', 'Postapokalypse'),
  ('time_travel', 'Zeitreisen'),
  ('alien_contact', 'Erstkontakt mit Außerirdischen'),
  ('alternative_history', 'Alternativweltgeschichten'),
  ('climate_fiction', 'Climate Fiction'),
  ('romance', 'Liebesromane'),
  ('contemporary_romance', 'Zeitgenössische Liebesromane'),
  ('historical_romance', 'Historische Liebesromane'),
  ('regency_romance', 'Regency-Liebesromane'),
  ('romantic_comedy', 'Romantische Komödie'),
  ('romantic_suspense', 'Romantic Suspense'),
  ('paranormal_romance', 'Paranormale Liebesromane'),
  ('fantasy_romance', 'Fantasy-Liebesromane'),
  ('science_fiction_romance', 'Science-Fiction-Liebesromane'),
  ('dark_romance', 'Dark Romance'),
  ('lgbtq_romance', 'LGBTQ+-Liebesromane'),
  ('sports_romance', 'Sports Romance'),
  ('erotic_romance', 'Erotische Liebesromane'),
  ('erotica', 'Erotik'),
  ('young_adult', 'Jugendbuch'),
  ('ya_contemporary', 'Zeitgenössisches Jugendbuch'),
  ('ya_fantasy', 'Jugend-Fantasy'),
  ('ya_romance', 'Liebesgeschichten für Jugendliche'),
  ('ya_science_fiction', 'Jugend-Science-Fiction'),
  ('ya_dystopian', 'Jugend-Dystopie'),
  ('ya_mystery_thriller', 'Jugendkrimi und Jugendthriller'),
  ('ya_horror', 'Jugend-Horror'),
  ('ya_paranormal', 'Paranormales für Jugendliche'),
  ('ya_historical', 'Historisches Jugendbuch'),
  ('new_adult', 'New Adult'),
  ('childrens_fiction', 'Kinderbuch'),
  ('middle_grade', 'Bücher ab 8 Jahren'),
  ('picture_books', 'Bilderbücher'),
  ('early_readers', 'Erstlesebücher'),
  ('fairy_tales', 'Märchen'),
  ('bedtime_stories', 'Gutenachtgeschichten'),
  ('animal_stories', 'Tiergeschichten'),
  ('childrens_adventure', 'Kinderabenteuer'),
  ('childrens_fantasy', 'Kinder-Fantasy'),
  ('childrens_mystery', 'Kinderkrimi'),
  ('school_stories', 'Schulgeschichten'),
  ('funny_stories_for_children', 'Lustige Geschichten für Kinder'),
  ('lyric_poetry', 'Lyrische Gedichte'),
  ('free_verse', 'Freie Verse'),
  ('sonnets', 'Sonette'),
  ('haiku', 'Haiku'),
  ('narrative_poetry', 'Erzählgedichte'),
  ('epic_poetry', 'Versepen'),
  ('prose_poetry', 'Prosagedichte'),
  ('ballads', 'Balladen'),
  ('odes', 'Oden'),
  ('elegies', 'Elegien'),
  ('epigrams', 'Epigramme'),
  ('spoken_word', 'Spoken Word'),
  ('love_poetry', 'Liebesgedichte'),
  ('nature_poetry', 'Naturlyrik'),
  ('spiritual_poetry', 'Spirituelle Lyrik'),
  ('political_poetry', 'Politische Lyrik'),
  ('humorous_poetry', 'Humorvolle Gedichte'),
  ('experimental_poetry', 'Experimentelle Lyrik'),
  ('poetry_for_children', 'Gedichte für Kinder'),
  ('erotic_poetry', 'Erotische Lyrik'),
  ('plays', 'Theaterstücke'),
  ('screenplays', 'Drehbücher'),
  ('monologues', 'Monologe'),
  ('personal_essays', 'Persönliche Essays'),
  ('literary_essays', 'Literarische Essays'),
  ('humorous_essays', 'Humorvolle Essays'),
  ('memoir', 'Memoiren'),
  ('autobiography', 'Autobiografie'),
  ('biography', 'Biografie'),
  ('letters_and_diaries', 'Briefe und Tagebücher'),
  ('travel_writing', 'Reiseliteratur'),
  ('nature_writing', 'Natur und Umwelt'),
  ('food_writing', 'Essen und Trinken'),
  ('history', 'Geschichte'),
  ('military_history', 'Militärgeschichte'),
  ('true_crime', 'True Crime'),
  ('philosophy', 'Philosophie'),
  ('religion_and_spirituality', 'Religion und Spiritualität'),
  ('psychology', 'Psychologie'),
  ('self_help', 'Ratgeber'),
  ('health_and_wellbeing', 'Gesundheit und Wohlbefinden'),
  ('parenting_and_family', 'Eltern und Familie'),
  ('popular_science', 'Populärwissenschaft'),
  ('politics_and_society', 'Politik und Gesellschaft'),
  ('cultural_criticism', 'Kulturkritik'),
  ('literary_criticism', 'Literaturkritik'),
  ('arts_and_music', 'Kunst und Musik'),
  ('film_and_television', 'Film und Fernsehen'),
  ('sport', 'Sport'),
  ('business_and_economics', 'Wirtschaft'),
  ('writing_and_craft', 'Schreibhandwerk'),
  ('cookery', 'Kochen'),
  ('crafts_and_making', 'Basteln und Selbermachen'),
  ('home_and_garden', 'Haus und Garten')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'de';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('de', given.name)
from (values
  ('feel_good', 'Wohltuend'),
  ('sad', 'Traurig'),
  ('scary', 'Gruselig'),
  ('raw', 'Schonungslos'),
  ('twisty', 'Voller Wendungen'),
  ('dark', 'Düster'),
  ('hopeful', 'Hoffnungsvoll'),
  ('cosy', 'Gemütlich'),
  ('funny', 'Lustig'),
  ('romantic', 'Romantisch'),
  ('tense', 'Spannend'),
  ('nostalgic', 'Nostalgisch')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'de';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'de', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Liebe'),
  ('Marriage', 'Ehe'),
  ('Family', 'Familie'),
  ('Childhood', 'Kindheit'),
  ('Youth', 'Jugend'),
  ('Old age', 'Alter'),
  ('Friendship', 'Freundschaft'),
  ('Death', 'Tod'),
  ('Grief', 'Trauer'),
  ('Faith', 'Glaube'),
  ('Nature', 'Natur'),
  ('The sea', 'Das Meer'),
  ('Animals', 'Tiere'),
  ('War', 'Krieg'),
  ('Revolution', 'Revolution'),
  ('History', 'Geschichte'),
  ('Politics', 'Politik'),
  ('Power', 'Macht'),
  ('Social class', 'Soziale Schicht'),
  ('Poverty', 'Armut'),
  ('Wealth', 'Reichtum'),
  ('Rural life', 'Landleben'),
  ('City life', 'Stadtleben'),
  ('Women''s lives', 'Leben von Frauen'),
  ('Injustice', 'Ungerechtigkeit'),
  ('Crime', 'Verbrechen'),
  ('Justice', 'Gerechtigkeit'),
  ('Revenge', 'Rache'),
  ('Honour', 'Ehre'),
  ('Betrayal', 'Verrat'),
  ('Jealousy', 'Eifersucht'),
  ('Ambition', 'Ehrgeiz'),
  ('Morality', 'Moral'),
  ('Guilt', 'Schuld'),
  ('Madness', 'Wahnsinn'),
  ('Dreams', 'Träume'),
  ('Memory', 'Erinnerung'),
  ('Exile', 'Exil'),
  ('Homeland', 'Heimat'),
  ('Emigration', 'Auswanderung'),
  ('National identity', 'Nationale Identität'),
  ('Freedom', 'Freiheit'),
  ('Slavery', 'Sklaverei'),
  ('Colonialism', 'Kolonialismus'),
  ('Adventure', 'Abenteuer'),
  ('Journey', 'Reise'),
  ('The supernatural', 'Das Übernatürliche'),
  ('Myth', 'Mythos'),
  ('Legend', 'Sage'),
  ('Magic', 'Magie'),
  ('Heroes', 'Helden'),
  ('Humour', 'Humor'),
  ('Melancholy', 'Melancholie'),
  ('Loneliness', 'Einsamkeit'),
  ('Art and artists', 'Kunst und Kunstschaffende'),
  ('Education', 'Bildung'),
  ('Science', 'Wissenschaft'),
  ('Mysticism', 'Mystik'),
  ('Desire', 'Begehren'),
  ('Beauty', 'Schönheit'),
  ('Time', 'Zeit'),
  ('Seasons', 'Jahreszeiten'),
  ('Mountains', 'Berge'),
  ('Folk tradition', 'Brauchtum'),
  ('Ancient world', 'Antike'),
  ('Middle Ages', 'Mittelalter'),
  ('16th century', '16. Jahrhundert'),
  ('17th century', '17. Jahrhundert'),
  ('18th century', '18. Jahrhundert'),
  ('19th century', '19. Jahrhundert'),
  ('20th century', '20. Jahrhundert'),
  ('public domain', 'gemeinfrei')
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
  ('DE', 'emergency', 1, 'Notruf 112', '112', 'https://bundesnetzagentur.de/EN/Areas/Telecommunications/ServicerProviderObligation/EmergencyCalls/110U112/110U112_node.html', null, null, 'High'),
  ('DE', 'emergency', 2, 'Polizei 110', '110', 'https://bundesnetzagentur.de/EN/Areas/Telecommunications/ServicerProviderObligation/EmergencyCalls/110U112/110U112_node.html', null, null, 'High'),
  ('DE', 'child_helpline', 1, 'Kinder- und Jugendtelefon', '116 111', 'https://familienportal.de/familienportal/lebenslagen/krise-und-konflikt/krisetelefone-anlaufstellen', 'Mo–Sa 14:00–20:00', 'Luni până sâmbătă, 14:00 până la 20:00', 'High'),
  ('DE', 'csam_hotline', 1, 'Internet-Beschwerdestelle (eco, FSM)', null, 'https://www.internet-beschwerdestelle.de/beschwerde-einreichen/', 'Online', 'Online', 'High'),
  ('DE', 'crisis_youth', 1, 'Telefonseelsorge', '0800 111 0 111', 'https://familienportal.de/familienportal/lebenslagen/krise-und-konflikt/krisetelefone-anlaufstellen', '24/7', '24/7', 'High'),
  ('AT', 'emergency', 1, 'Euro-Notruf 112', '112', 'https://www.oesterreich.gv.at/de/themen/notfaelle_unfaelle_und_kriminalitaet/notrufnummern', null, null, 'High'),
  ('AT', 'emergency', 2, 'Polizei', '133', 'https://www.oesterreich.gv.at/de/themen/notfaelle_unfaelle_und_kriminalitaet/notrufnummern', null, null, 'High'),
  ('AT', 'emergency', 3, 'Rettung', '144', 'https://www.oesterreich.gv.at/de/themen/notfaelle_unfaelle_und_kriminalitaet/notrufnummern', null, null, 'High'),
  ('AT', 'child_helpline', 1, 'Rat auf Draht', '147', 'https://www.oesterreich.gv.at/de/themen/notfaelle_unfaelle_und_kriminalitaet/notrufnummern', '24/7', '24/7', 'High'),
  ('AT', 'csam_hotline', 1, 'Stopline', null, 'https://www.stopline.at/de/melden', 'Online', 'Online', 'High'),
  ('AT', 'crisis_youth', 1, 'Telefonseelsorge', '142', 'https://www.oesterreich.gv.at/de/themen/notfaelle_unfaelle_und_kriminalitaet/notrufnummern', null, null, 'High')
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
select pg_temp.add_translation('help_page', given.page_key, 'de',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Erste Schritte$w$, 'Hier geht es los', false,
   $w$## Dein Konto

Registriere dich mit einer E-Mail-Adresse, Google, Microsoft oder Discord. Gib das vollständige Geburtsdatum an und wähle einen Benutzernamen. Ein Pseudonym kannst du später hinzufügen.

## Die erste Geschichte schreiben

1. Öffne **Schreiben** und wähle **Neue Geschichte**.
2. Gib ihr einen Titel, einen Klappentext, eine Kategorie, eine Sprache und eine Altersfreigabe.
3. Schreib das erste Kapitel. Der Entwurf wird beim Tippen gespeichert und bleibt privat, bis du ihn veröffentlichst.

## Lesen

Finde Geschichten nach Kategorie, Beliebtheit oder Datum unter [Lesen](/discover). Folge jemandem, um von neuen Kapiteln zu erfahren.

## Du brauchst etwas anderes?

Lies, [wie das Melden funktioniert](/help/reporting-and-safety), oder [schreib uns](/contact).$w$),
  ('how-to-block-someone', $w$Jemanden blockieren$w$, 'Anleitungen', false,
   $w$Blockieren wirkt sofort, und die andere Person erfährt es nicht.

## Im Profil blockieren

1. Öffne das Profil der Person.
2. Drücke unter **Stimmt hier etwas nicht?** auf **Blockieren** mit ihrem Namen.
3. Drücke zur Bestätigung noch einmal auf **Blockieren**.

## Im Chat blockieren

Öffne im **Postfach** den Chat, dann **Mehr**, und drücke auf **Blockieren**.

## Was eine Blockierung bewirkt

- Ihr seht gegenseitig weder Profile noch Geschichten oder Kapitel.
- Ihr könnt einander nicht mehr folgen. Wenn ihr euch schon folgt, endet das.
- Die Person kann dir keine Nachrichten schreiben.

## Blockierung aufheben

Drücke im Profil auf **Blockierung aufheben** oder öffne **Blockierte Konten** in den [Einstellungen](/settings#privacy).

Verstößt jemand gegen die Regeln? Dann [melde die Person](/help/how-to-report-something) auch, damit das Moderationsteam handeln kann.$w$),
  ('how-to-change-username-and-avatar', $w$Benutzernamen, Pseudonym oder Avatar ändern$w$, 'Anleitungen', false,
   $w$Das findest du in den [Einstellungen](/settings#profile) unter **Profil**. Andere sehen diese Angaben, deshalb brauchst du nie einen echten Namen.

## Benutzername

Über den Benutzernamen findet und erwähnt man dich. Er hat 3 bis 30 Zeichen und keine Leerzeichen. Gib einen neuen ein und drücke auf **Speichern**. Ändern kannst du ihn alle 30 Tage einmal; die Seite zeigt das nächste Datum.

## Pseudonym

Ein Pseudonym ist freiwillig. Es steht bei Geschichten anstelle des Benutzernamens. Ist das Feld leer, steht dort der Benutzername. Auch das Pseudonym lässt sich alle 30 Tage einmal ändern.

## Wenn ein Name abgelehnt wird

Namen mit Schimpfwörtern und Namen, die nach unserem Team aussehen, sind gesperrt. Wenn wir uns geirrt haben, drücke auf **Das Moderationsteam um Prüfung bitten**.

## Avatar

1. Suche **Avatar** und wähle Gesicht, Haare, Brille und Farben, oder drücke auf **Überrasch mich**.
2. Drücke auf **Avatar speichern**.

Avatare sind gezeichnet, du lädst also kein Foto hoch. Wenn du wieder Initialen möchtest, drücke auf **Stattdessen Initialen verwenden**. Den Kreis dahinter wählst du unter **Farbe der Initialen**.

## Kurzzeile und Kurzbiografie

Die Kurzzeile steht unter dem Namen und hat bis zu 80 Zeichen. Die Kurzbiografie hat bis zu 300. Beides ist öffentlich, also lass Adresse, Schule und Telefonnummer weg.$w$),
  ('how-to-choose-who-reads', $w$Auswählen, wer eine Geschichte liest, sie abschließen oder zurücknehmen$w$, 'Anleitungen', false,
   $w$Wer eine Geschichte schreibt, entscheidet, wer sie liest, und kann das jederzeit ändern.

## Auswählen, wer sie lesen kann

Öffne **Einstellungen der Geschichte** und suche **Wer sie lesen kann**.

- **Öffentlich**: zu finden unter „Lesen“, in der Suche, bei Schlagwörtern und im Profil.
- **Nicht gelistet**: Nur wer den Link hat, kann sie lesen.
- **Privat**: Nur du kannst sie lesen, auch wenn schon Kapitel veröffentlicht sind.

## Eine Geschichte als abgeschlossen markieren

Schalte beim Veröffentlichen des letzten Kapitels **Das ist das letzte Kapitel** ein. Die Geschichte erscheint dann als **Abgeschlossen**. Wenn du weiterschreiben willst, stelle den **Status** in **Einstellungen der Geschichte** wieder auf **Wird fortgesetzt**.

## Ein Kapitel zurücknehmen

Öffne unter **Kapitel verwalten** das Menü des Kapitels und drücke auf **Veröffentlichung zurücknehmen**. Lesende können es dann nicht mehr öffnen. Die Kommentare sind ausgeblendet, nicht gelöscht.

## Ein Kapitel löschen

Drücke im selben Menü auf **Löschen**. Für Lesende ist es sofort weg. Es bleibt 30 Tage unter **Vor Kurzem gelöscht**, und **Wiederherstellen** holt es zurück. Danach ist es endgültig gelöscht.

## Eine Geschichte löschen

1. Suche in **Einstellungen der Geschichte** den Abschnitt **Diese Geschichte löschen** und drücke auf **Geschichte löschen**.
2. Gib zur Bestätigung den Titel ein.

Kapitel, Kommentare und Notizen werden mitgelöscht. **Rückgängig** funktioniert 30 Tage lang. Wenn du eine Kopie behalten willst, [lade die Geschichte vorher herunter](/help/how-to-download-data).$w$),
  ('how-to-class-space', $w$Einem Klassenraum beitreten oder einen leiten$w$, 'Anleitungen', false,
   $w$Ein privater Raum für eine Schulklasse. Nichts darin ist öffentlich, und es gibt keine Werbung und keine Sponsoren.

## Als Schülerin oder Schüler beitreten

1. Öffne den Link der Lehrkraft, oder öffne oben in der Leiste **Gemeinsam** und wähle **Klasse beitreten**.
2. Gib den **Klassencode** ein, den du von der Lehrkraft hast. Die Bindestriche kannst du weglassen.
3. Drücke auf **Klasse finden** und dann auf **Der Klasse beitreten**.

Noch kein Konto? Der Klassencode ist auch eine Einladung: Registriere dich damit, und die Klasse öffnet sich, sobald es das Konto gibt.

## Als Lehrkraft einen leiten

1. Öffne die [Einstellungen](/settings) und suche **Lehrkraft-Abzeichen**. Bestätige eine Schul-E-Mail-Adresse oder lade einen Nachweis hoch, dass du unterrichtest. Nachweise prüfen wir in etwa zwei Arbeitstagen.
2. Eröffne den Klassenraum und erstelle einen Klassencode.
3. Teile den Code oder drucke das Einladungsblatt für die Klasse.

Die Lehrkraft moderiert. Die Klasse teilt Geschichten, veranstaltet Schreibwettbewerbe und bekommt Urkunden.$w$),
  ('how-to-comments-and-reactions', $w$Kommentare, Likes und Reaktionen$w$, 'Anleitungen', false,
   $w$Sag anderen, wie dir ihr Text gefallen hat. Sei freundlich: Jede Meldung wird von einem Menschen gelesen.

## Ein Kapitel liken

Drücke am Ende eines Kapitels auf **Dieses Kapitel gefällt mir**.

## Kommentieren

1. Schreib unter dem Kapitel in das Feld **Kommentar schreiben**.
2. Wenn du etwas verrätst, wähle **Als Spoiler verbergen**.
3. Drücke auf **Kommentar posten**.

Für einen einzelnen Absatz nutzt du **Diesen Absatz kommentieren** daneben. Um jemandem zu antworten, drücke unter dem Kommentar auf **Antworten**.

## Reagieren

Drücke bei einem Kommentar auf **Reagieren** und wähle: Herz, Feuer, Lachen, Wow, Traurig oder Stern. Drücke noch einmal darauf, um die Reaktion zurückzunehmen.

## Für Schreibende

In **Einstellungen der Geschichte** gibt es unter **Wer kommentieren kann** drei Möglichkeiten: **Alle**, **Nur Follower** oder **Niemand**. **Neue Kommentare pausieren** hält neue Kommentare eine Zeit lang an. Kommentare, die gegen die Regeln verstoßen, kannst du [melden](/help/how-to-report-something).$w$),
  ('how-to-covers-and-pictures', $w$Cover und Bilder$w$, 'Anleitungen', false,
   $w$Jede Geschichte hat ein Cover, und in Kapiteln können Bilder stehen. Ein Bild ist zu sehen, sobald es hochgeladen ist.

## Ein Cover auswählen

- **Automatisches Cover**: entsteht aus dem Titel. Du musst nichts tun.
- **Cover zeichnen**: Wähle einen Hintergrund und, wenn du willst, **Farben ändern**. Dafür brauchst du keine Bildrechte, und es ist sofort zu sehen.
- **Bild hochladen**: Speichere zuerst die Geschichte und lade das Bild dann in **Einstellungen der Geschichte** hoch.
- **Canva**: Verbinde in **Einstellungen der Geschichte** ein Canva-Konto und gestalte das Cover dort. Drücke in Canva auf „Zurück“, um es hierher zu holen.

In **Einstellungen der Geschichte** kannst du das Cover jederzeit ändern.

## Ändern, wie der Titel aussieht

Wähle unter **Stil** zwischen **Etikett**, **Großer Titel**, **Anfangsbuchstabe**, **Bild** und **Eigenes**. **Eigenes** zeigt das hochgeladene Bild ohne Titel darauf. Mit **Automatisches Cover verwenden** gehst du zurück.

## Ein Bild in ein Kapitel einfügen

1. Setze im Kapiteleditor den Cursor an die Stelle, an der das Bild stehen soll.
2. Drücke auf **Einfügen**, wähle **Bild** und dann die Datei.
3. Schreib den Alternativtext (Pflichtangabe): eine kurze Beschreibung für alle, die das Bild nicht sehen können.

## Was erlaubt ist

- Orte, Dinge, Zeichnungen und Gestaltungen.
- Nie ein Bild einer echten Person.
- Nur Bilder, die du selbst gemacht hast oder verwenden darfst.

## Wenn ein Bild gegen die Regeln verstößt

Drücke auf **Melden**, dann sieht sich jemand aus dem Moderationsteam das Bild noch am selben Tag an. Ein Bild, das gegen die Regeln verstößt, wird ausgeblendet oder entfernt, und die Person, die es hochgeladen hat, erfährt den Grund.$w$),
  ('how-to-delete-account', $w$Das Konto löschen$w$, 'Anleitungen', false,
   $w$Du kannst das Konto jederzeit auf der Website löschen.

## Bevor du anfängst

Wenn du etwas behalten willst, [lade zuerst die Daten und Geschichten herunter](/help/how-to-download-data). Geschichten, Kapitel, Entwürfe, Kommentare und Nachrichten werden mit dem Konto gelöscht.

## So löschst du es

1. Öffne die [Einstellungen](/settings#delete-account) und suche **Konto löschen**.
2. Drücke auf **Konto löschen**.
3. **Logge dich zur Bestätigung noch einmal ein**, damit es niemand sonst auf einem Gerät tun kann, auf dem du eingeloggt geblieben bist.
4. Gib zur Bestätigung den Benutzernamen ein.
5. Drücke auf **In 14 Tagen löschen**.

Das Konto wird sofort geschlossen, und niemand kann das Profil sehen. 14 Tage später löschen wir es endgültig.

## Anders überlegt?

Logge dich innerhalb dieser 14 Tage ein und wähle **Konto behalten**. Danach lässt sich das Konto nicht mehr zurückholen.

Beiträge in Foren bleiben unter „Gelöschtes Konto“ stehen, damit die Gespräche verständlich bleiben. Wenn ein Beitrag auch verschwinden soll, lösche ihn vorher.$w$),
  ('how-to-download-data', $w$Daten und Geschichten herunterladen$w$, 'Anleitungen', false,
   $w$Nimm jederzeit alles mit.

## Alles herunterladen

1. Öffne die [Einstellungen](/settings#download-my-data) und suche **Daten herunterladen**.
2. Drücke auf **Daten anfordern** und lass den Tab offen. Eine Benachrichtigung sagt dir, wann die Datei fertig ist.
3. Drücke auf **ZIP herunterladen**, während du eingeloggt bist.

Im ZIP liegt jede Geschichte als Word-Datei und als PDF, dazu eine Datendatei (JSON), die andere Apps lesen können: Kapitel und Entwürfe, Kommentare, die Nachrichten, die du gesendet hast, Regale der Bibliothek, das Konto und die Einstellungen.

## Eine einzelne Geschichte herunterladen

Wähle unter **Geschichten herunterladen** in den [Einstellungen](/settings#download-my-stories) eine Geschichte, dann **Word**, **PDF** oder **Beides**, und drücke auf **Dateien holen**. Aus abgeschlossenen Geschichten kann auch ein EPUB für E-Reader werden.

Der Link zum Herunterladen funktioniert sieben Tage lang und nur, wenn du eingeloggt bist. Eine neue Kopie kannst du jederzeit erstellen.$w$),
  ('how-to-follow-writers', $w$Schreibenden und Geschichten folgen$w$, 'Anleitungen', false,
   $w$Folge einer Person oder einer Geschichte, um von neuen Kapiteln zu erfahren.

## Einer Person folgen

1. Öffne ihr Profil über den Namen bei einer Geschichte oder einem Kommentar.
2. Drücke auf **Folgen**. Auf dem Button steht jetzt **Folge ich**.
3. Bei neuen Kapiteln bekommst du jetzt eine Benachrichtigung. Drücke noch einmal auf **Folge ich**, um das zu beenden.

## Einer Geschichte folgen

1. Öffne die Seite der Geschichte.
2. Drücke auf **Geschichte folgen**, um nur von neuen Kapiteln dieser Geschichte zu erfahren.

## Benachrichtigungen

Neue Kapitel stehen im **Postfach**. Welche auch per E-Mail kommen, wählst du unter **Benachrichtigungen** in den [Einstellungen](/settings#notifications).$w$),
  ('how-to-forums-and-spaces', $w$Foren und Räume$w$, 'Anleitungen', false,
   $w$In Foren geht es ums Schreiben und Lesen. Räume sind kleinere Gruppen, die Mitglieder eröffnen.

## Einen Thread starten

1. Öffne oben in der Leiste **Gemeinsam**, dann **Foren**, und wähle ein Forum.
2. Wähle **Neuer Thread**, gib ihm einen Titel und schreib den ersten Beitrag.
3. Drücke auf **Thread posten**.

Auf einen Thread antwortest du unten mit **Antworten**.

## Einem Raum beitreten

Öffne einen Raum und drücke auf **Raum beitreten**. Bei manchen bist du sofort dabei; bei anderen entscheidet die Leitung.

## Einen Raum eröffnen

1. Öffne **Gemeinsam**, dann **Räume**, und wähle **Raum eröffnen**.
2. Gib ihm einen Namen, eine Beschreibung und, wenn du willst, Regeln. Lege fest, wer lesen und posten kann und wie man beitritt.
3. Drücke auf **Raum eröffnen**. Du leitest den Raum und kannst andere einladen, beim Moderieren zu helfen.

Räume trennen die Altersgruppen: In einen Raum, den jemand unter 16 eröffnet hat, kommen nur Mitglieder unter 16, und in einen Raum von jemandem ab 16 nur Mitglieder ab 16.$w$),
  ('how-to-log-in', $w$Einloggen und wieder ins Konto kommen$w$, 'Anleitungen', false,
   $w$Es gibt mehrere Wege ins Konto. Ein vergessenes Passwort heißt deshalb nie, dass das Konto verloren ist.

## Ohne Passwort einloggen

1. Öffne [Einloggen](/sign-in) und gib die E-Mail-Adresse des Kontos ein.
2. Drücke auf **Link per E-Mail senden** oder **Code per E-Mail senden**.
3. Öffne den Link oder gib den 6-stelligen Code ein. Beide gelten eine Stunde.

Nichts angekommen? Sieh im Spam oder unter Werbung nach und sende die E-Mail dann noch einmal.

## Das Passwort zurücksetzen

1. Drücke auf der Seite zum Einloggen auf **Passwort vergessen?**
2. Gib die E-Mail-Adresse ein und drücke auf **Link senden**.
3. Öffne den Link und wähle ein neues Passwort. Der Link funktioniert einmal und gilt eine Stunde.

Mit einem neuen Passwort werden alle anderen Geräte ausgeloggt.

## Mit Google, Microsoft oder Discord einloggen

Drücke auf der Seite zum Einloggen auf den Button mit diesem Namen. Um einen dieser Dienste mit einem Konto zu verbinden, öffne die [Einstellungen](/settings#ways-to-log-in) und suche **Wege zum Einloggen**.

## Einen Passkey verwenden

Ein Passkey öffnet das Konto mit einem Fingerabdruck, dem Gesicht oder der PIN des Geräts. Füge ihn unter **Wege zum Einloggen** mit **Passkey hinzufügen** hinzu. Beim nächsten Mal drückst du auf **Passkey verwenden**.

## Zu viele falsche Versuche

Das Einloggen ist dann ein paar Minuten gesperrt. Die Seite sagt, wann du es wieder versuchen kannst. Das Passwort kannst du sofort zurücksetzen.

## Jemand anderes ist eingeloggt

Öffne **Eingeloggte Geräte** in den [Einstellungen](/settings#account), logge das Gerät aus, das du nicht kennst, und ändere das Passwort.

Du kommst immer noch nicht rein? [Schreib uns](/contact).$w$),
  ('how-to-messages', $w$Nachrichten$w$, 'Anleitungen', false,
   $w$Private Nachrichten sind nur für zwei Personen. Das Moderationsteam liest sie nur, wenn eine von beiden eine Nachricht meldet.

## Einen Chat beginnen

1. Öffne das **Postfach** und drücke auf **Neuer Chat**.
2. Wähle jemanden aus der Liste. Dort stehen die Menschen, denen du folgst und die Nachrichten bekommen können.
3. Bei allen anderen öffnest du das Profil und drückst auf **Nachricht**.

## Nachrichtenanfragen

Die erste Nachricht von jemandem, dem du nicht folgst, landet unter **Anfragen**. Mehr kann die Person erst senden, wenn du auf **Anfrage annehmen** drückst. **Anfrage löschen** entfernt sie, ohne dass die Person es erfährt. **Nein danke** sendet eine kurze, freundliche Antwort, und die Person kann 30 Tage lang nicht wieder anfragen.

## Wer dir schreiben kann

Das wählst du unter **Wer dir schreiben kann** in den [Einstellungen](/settings#messages). Bei Erwachsenen steht dort anfangs **Alle**, bei Mitgliedern unter 18 **Menschen, denen du folgst**.

- Erwachsene können Mitgliedern unter 16 nie Nachrichten schreiben.
- Mit 16 oder 17 bleiben Nachrichten von Erwachsenen ausgeschaltet, es sei denn, du schaltest sie ein.

## Stimmt etwas nicht?

Öffne im Chat **Mehr**, um zu blockieren oder zu melden. Siehe [Jemanden blockieren](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Altersfreigaben und Kennzeichnung$w$, 'Anleitungen', false,
   $w$Die Altersfreigabe sagt, für wen eine Geschichte ist. Niemand sieht eine Geschichte mit einer Altersfreigabe über dem eigenen Alter.

## Die drei Altersfreigaben

- **Für alle**: für alle, die alt genug für eine Mitgliedschaft sind, auch für den Unterricht geeignet. Kann milde Gewalt und Gefahr, einige Schimpfwörter, Romantik ohne sexuelle Einzelheiten und traurige oder unheimliche Themen enthalten.
- **Junge Erwachsene**: für Lesende ab 16. Kann starke Schimpfwörter, heftigere Gewalt, Sex, der erwähnt, aber nicht beschrieben wird, Drogen und Alkohol enthalten. Kann auch Selbstverletzung enthalten, mit Sorgfalt behandelt und mit einem Inhaltshinweis, wo er nötig ist.
- **Erwachsene**: für Lesende ab 18. Kann ausdrücklich beschriebenen Sex zwischen Erwachsenen, drastische Gewalt und das Genre Erotik enthalten, das immer die Freigabe „Erwachsene“ setzt.

Wer unter 16 ist, kann nur „Für alle“ wählen. Wer unter 18 ist, kann „Für alle“ oder „Junge Erwachsene“ wählen.

## Die Altersfreigabe auswählen

1. Suche beim Anlegen einer Geschichte oder später in **Einstellungen der Geschichte** den Abschnitt **Kennzeichnung**.
2. Wähle die **Altersfreigabe**.
3. Wähle bei „Junge Erwachsene“ und „Erwachsene“ jeden Grund aus, der zutrifft, zum Beispiel derbe Sprache oder düstere Themen. Lesende sehen die Gründe, bevor sie anfangen.

## Die anderen Kennzeichnungen

- **Fanfiction** und **Parodie**, wenn die Geschichte auf dem Werk einer anderen Person aufbaut.
- **Handelt von Missbrauch oder Nötigung**: braucht die Altersfreigabe „Junge Erwachsene“ oder „Erwachsene“ und einen Inhaltshinweis.
- **Inhaltshinweis**: ein paar eigene Worte dazu, was in der Geschichte vorkommt.
- **Hast du KI verwendet?**: Gib an, ob und wie KI geholfen hat.

Wenn das Moderationsteam eine Altersfreigabe für falsch hält, kann es sie ändern und sagt dir, warum. Die Worte der Geschichte ändert es nie.$w$),
  ('how-to-reading-settings', $w$Leseeinstellungen$w$, 'Anleitungen', false,
   $w$Mach Kapitel angenehmer für die Augen. Die Auswahl gilt für jedes Kapitel, auf jedem Gerät.

## So änderst du sie

1. Öffne ein beliebiges Kapitel.
2. Drücke auf **Leseeinstellungen** (den Button **Aa**).
3. Ändere, was du willst. Das Kapitel passt sich sofort an, und die Auswahl wird automatisch gespeichert.

## Was du ändern kannst

- **Schriftart**: Literata, Inter, OpenDyslexic oder Atkinson.
- **Textgröße**: größer oder kleiner, oder **Größe des Geräts verwenden**.
- **Zeilenabstand**: Eng, Normal oder Weit.
- **Zeilenbreite**: Schmal, Mittel oder Breit.
- **Papier**: Weiß, Sepia, Grau oder Schwarz. **Nacht nach Uhrzeit** schaltet zwischen zwei Uhrzeiten, die du auswählst, auf Nacht um.
- **Verbleibende Zeit**: zeigt in der Leiste oder auf der Seite, wie viele Minuten das Kapitel noch dauert.
- **Leselineal**: ein Streifen, der der Zeile folgt, die du gerade liest.

Mit „Tag“ und „Nacht“ ganz unten auf der Seite änderst du den Rest der Website.$w$),
  ('how-to-report-something', $w$Etwas melden$w$, 'Anleitungen', false,
   $w$Melde alles, was gegen die Regeln oder das Gesetz verstößt. Ein Mensch aus dem Moderationsteam liest jede Meldung.

## In der App melden

1. Suche den Button **Melden** neben der Geschichte, dem Kapitel, dem Kommentar, dem Profil, dem Bild, der Nachricht, dem Thread, dem Beitrag oder dem Raum.
2. Wähle unter **Warum?** den Grund, der am besten passt.
3. Füge unter **Noch etwas? (optional)** ein paar Worte hinzu, wenn sie helfen.
4. Drücke auf **Meldung senden**.

Die gemeldete Person erfährt nicht, wer sie gemeldet hat.

## Ohne Konto

Das [öffentliche Meldeformular](/report) kann jede Person nutzen. Behörden senden Entfernungsanordnungen über dasselbe Formular.

## Wie es weitergeht

Jemand aus dem Moderationsteam entscheidet und sagt dir Bescheid. Jede Meldung kannst du unter [Meldungen und Entscheidungen](/my-reports) verfolgen. [Melden und Sicherheit](/help/reporting-and-safety) erklärt Entscheidungen und Beschwerden.

Gerade in Gefahr? Ruf den örtlichen Notruf an. In der EU ist das die 112.$w$),
  ('how-to-run-class-competitions', $w$Klassenwettbewerbe, Punkte und Urkunden$w$, 'Anleitungen', false,
   $w$Das alles funktioniert in einem [Klassenraum](/help/how-to-class-space). Nur die Lehrkraft der Klasse startet und leitet es.

## Einen Wettbewerb veranstalten

1. Lege in den Einstellungen der Klasse die **Klassenstufe** fest.
2. Drücke auf der Seite der Klasse auf **Klassenwettbewerb starten**.
3. Gib ihm einen Namen, Termine und 1 bis 6 Kriterien und drücke dann auf **Wettbewerb eröffnen**.
4. Wenn er zu Ende ist, drücke auf **Beiträge bewerten** und bewerte jeden einzelnen.
5. Vergib einen Sieg und, wenn du willst, Plätze im Finale, und drücke dann auf **Ergebnisse veröffentlichen**. Danach lassen sich die Ergebnisse nicht mehr ändern.

Über den Sieg entscheidet immer die Lehrkraft, nie die App. Unter der 8. Klasse gibt es weder Sieg noch Finale: Alle, die mitmachen, bekommen „Teilnahme“.

## In der Klasse bei einem Wettbewerb mitmachen

Öffne die Seite der Klasse und drücke auf **Beim Wettbewerb mitmachen**. Das ist freiwillig, und bis zum Schluss kannst du wieder aussteigen. Die Kriterien stehen von Anfang an auf derselben Karte.

## Klassenpunkte vergeben

Klassenpunkte sind ausgeschaltet, bis die Lehrkraft sie einschaltet. Dann bekommt jede Schülerin und jeder Schüler jede Woche Punkte, um sie für Kapitel aus der Klasse zu vergeben.

1. Lies ein Kapitel aus der Klasse bis zum Ende.
2. Wähle die Punkte, füge, wenn du willst, eine kurze Notiz hinzu und drücke auf **Punkte geben**.

Wer das Kapitel geschrieben hat, sieht die Punkte und die Notiz, aber nie, von wem sie kommen. Nur die Lehrkraft sieht die Summen, und es gibt keine Rangliste. Punkte, die bis Sonntag um 23:59 Uhr rumänischer Zeit nicht vergeben sind, verfallen.

## Urkunden unterschreiben

Drücke nach dem Veröffentlichen der Ergebnisse auf **Urkunden ausstellen**, prüfe die Liste und drücke auf **Bestätigen und unterschreiben**. Auf jeder Urkunde steht der Name der Lehrkraft.

Auf Urkunden steht das Pseudonym oder, wenn es keins gibt, der Benutzername. Für Ausdrucke mit echten Namen nutzt du **Mit echten Namen exportieren**. Die Namen stehen nur in den PDFs, wir speichern sie nie.

## Eine Urkunde finden oder prüfen

Lernende finden ihre Urkunden in den [Einstellungen](/settings) unter **Urkunden**. Auf jeder Urkunde stehen eine Webadresse und ein Code. Alle können die Adresse öffnen und den Code eingeben, um zu sehen, ob die Urkunde echt ist.$w$),
  ('how-to-schedule-chapters', $w$Kapitel planen$w$, 'Anleitungen', false,
   $w$Schreib im Voraus und lass Kapitel an einem gewählten Tag und zu einer gewählten Uhrzeit von selbst erscheinen.

## Ein Kapitel planen

1. Öffne das Kapitel im Editor.
2. Drücke auf **Kapitel veröffentlichen**. Wähle unter **Wann es erscheint** die Option **Später**.
3. Wähle Datum und Uhrzeit. Es gilt die Uhrzeit dieses Geräts, und das Kapitel erscheint spätestens 5 Minuten danach.
4. Drücke auf **Kapitel planen**.

Unter **Kapitel verwalten** steht es als **Geplant**, mit der Zeit, zu der es erscheint. Du kannst bis zu ein Jahr im Voraus planen.

## Ändern oder aufheben

Öffne das Kapitel, wähle eine neue Zeit und plane es neu, oder drücke auf **Planung aufheben**, um es als Entwurf zu behalten.

## Die Reihenfolge ändern

Zieh ein Kapitel unter **Kapitel verwalten** an seinem Griff oder drücke auf **Früher** oder **Später**. Die Kapitelnummern folgen der Reihenfolge. Bevor ein veröffentlichtes Kapitel verschoben wird, fragen wir nach, denn Lesende sehen die neuen Nummern sofort.$w$),
  ('how-to-start-a-story', $w$Eine Geschichte beginnen und ein Kapitel veröffentlichen$w$, 'Anleitungen', false,
   $w$Eine Geschichte beginnt als privater Entwurf und bleibt verborgen, bis ein Kapitel veröffentlicht ist.

## Die Geschichte anlegen

1. Öffne [Schreiben](/write) und wähle **Neue Geschichte**. Das Formular hat kurze Schritte, und **Weiter** öffnet den nächsten.
2. Gib ihr einen Titel und einen Klappentext: ein paar Zeilen, die Lesende sehen, bevor sie die Geschichte öffnen.
3. Wähle die Sprache der Geschichte, eine Kategorie und, wenn du willst, ein paar Schlagwörter.
4. Wähle eine Altersfreigabe. [Altersfreigaben und Kennzeichnung](/help/how-to-ratings-and-labels) erklärt jede.
5. Wähle ein Cover oder behalte das automatische. Unter [Cover und Bilder](/help/how-to-covers-and-pictures) stehen die Möglichkeiten.
6. Wähle, wer sie lesen kann: **Öffentlich**, **Nicht gelistet** (nur wer den Link hat) oder **Privat**.
7. Drücke auf **Erstellen und das erste Kapitel schreiben**.

## Das erste Kapitel schreiben und veröffentlichen

1. Schreib das Kapitel. Der Entwurf wird beim Tippen gespeichert; warte auf „Gespeichert“, bevor du die Seite verlässt.
2. Drücke auf **Kapitel veröffentlichen**, lass **Jetzt** ausgewählt und bestätige.
3. Eine öffentliche Geschichte ist jetzt für Lesende zu sehen. Follower bekommen eine Benachrichtigung, wenn **Follower benachrichtigen** eingeschaltet ist.

## Weitere Kapitel hinzufügen

Öffne unter [Schreiben](/write) bei der Geschichte **Kapitel verwalten** und wähle **Neues Kapitel**. Wie du es später veröffentlichst, steht unter [Kapitel planen](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Eine Geschichte mit dem Story Atlas planen$w$, 'Anleitungen', false,
   $w$Im Story Atlas liegt der Plan jeder Geschichte neben ihren Kapiteln. Nur du siehst ihn.

## So öffnest du ihn

1. Öffne [Schreiben](/write).
2. Drücke oben auf **Story Atlas** und wähle dann die Geschichte.
3. Wähle einen Bereich aus der Liste und fülle ihn aus. Gespeichert wird beim Tippen.

## Die Bereiche

- **Auf einen Blick**: worum es in der Geschichte geht, wie lang sie werden soll und wie weit du bist.
- **Figuren**: alle in der Geschichte, mit Notizen und Bildern.
- **Beziehungen**: wie die Figuren zueinander stehen, als Liste, Karte oder Stammbaum. Füge bei einer Figur eine Beziehung hinzu, dann erscheint sie bei beiden.
- **Welt der Geschichte**: Orte, Dinge, Gruppen und Regeln.
- **Handlungsstrang**: der Plan der Kapitel, der Reihe nach.
- **Ideen**: Notizen, auf die du zurückkommen willst.
- **Marketing**: der Pitch, ein Klappentext für die Buchrückseite und Notizen zum Start.
- **Lesende**: was Lesende sehen können.

Der Plan bleibt privat, bis du unter **Lesende** einen Bereich einschaltest; dieser Bereich ist dann bei der veröffentlichten Geschichte zu sehen. Wenn du [deine Daten herunterlädst](/help/how-to-download-data), ist der Plan der Geschichte dabei.$w$),
  ('how-to-use-the-library', $w$Geschichten in der Bibliothek behalten$w$, 'Anleitungen', false,
   $w$Die Bibliothek merkt sich die Geschichten, die du liest, und die Stelle, an der du aufgehört hast.

## Eine Geschichte speichern

1. Öffne die Seite der Geschichte und drücke auf **Zur Bibliothek hinzufügen**.
2. Wähle unter **Bibliothek** die Option **Für später**.

Auf dem Button steht jetzt **In der Bibliothek**.

## Sie wiederfinden

Öffne oben in der Leiste **Bibliothek**. Dort gibt es vier Tabs:

- **Regale**: die Bücherregale, die du anlegst.
- **Leselisten**: Geschichten, sortiert nach **Lese ich gerade**, **Für später** und **Gelesen**.
- **Folge ich**: die Schreibenden, Geschichten, Genres und Schlagwörter, denen du folgst.
- **Verlauf**: die Geschichten, die du angefangen hast. Drücke auf **Weiterlesen**, um an derselben Stelle weiterzumachen.

Eine Geschichte, die du öffnest, kommt von selbst zu **Lese ich gerade**. Eine, die du zu Ende liest, kommt zu **Gelesen**.

## Ein Bücherregal anlegen

In einem Bücherregal stehen Geschichten, die zusammengehören.

1. Drücke auf der Seite einer Geschichte auf **Zur Bibliothek hinzufügen** und dann auf **Neues Bücherregal**.
2. Gib einen Namen ein und drücke auf **Bücherregal erstellen**. Die Geschichte steht dann darin.

Um eine weitere Geschichte hinzuzufügen, öffne ihre Seite, drücke auf denselben Button und wähle das Bücherregal.

## Auswählen, wer ein Bücherregal sieht

Ein neues Bücherregal ist privat. Öffne es und suche **Wer es sieht**. Mit **Nur du** bleibt es privat. Bei **Alle, die den Link haben** sind sein Name, seine Geschichten und dein Benutzername zu sehen, und es steht in deinem Profil.

Bis 18 sind Bücherregale privat. Ab 18 wählst du, welche andere sehen.

## Ein Bücherregal umbenennen oder löschen

Öffne das Bücherregal und drücke auf **Umbenennen** oder **Bücherregal löschen**. Die Geschichten werden dabei nicht gelöscht.

## Ein Leseziel setzen

Drücke unter **Regale** auf **Ziel setzen** und wähle, wie viele Geschichten du im Monat lesen willst. Eine Geschichte zählt, sobald sie unter **Gelesen** steht. Nur du siehst das Ziel.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Gedichte, Theaterstücke und Übersetzungen schreiben$w$, 'Anleitungen', false,
   $w$Jedes Kapitel hat ein Layout. Es legt fest, wie der Text für Lesende aussieht.

## Das Layout auswählen

Öffne ein Kapitel im Editor. Wähle unter **Layout** zwischen **Prosa**, **Theaterstück** und **Gedicht**.

## Ein Gedicht schreiben

- Drücke einmal Enter für eine neue Zeile und zweimal für eine neue Strophe.
- Drücke Tab, um eine Zeile einzurücken.
- Wähle unter **Dieses Gedicht**, ob es links oder in der Mitte steht, und schalte **Zeilennummern** ein, wenn Lesende sie brauchen.

Wähle beim Anlegen einer Geschichte die Kategorie **Lyrik**, dann wird daraus ein Gedichtband. Ein Gedicht kann eine höhere Altersfreigabe haben als das Buch, nie eine niedrigere.

## Ein Theaterstück schreiben

1. Gib den Namen einer Figur ein und drücke Enter. In der nächsten Zeile steht, was sie sagt.
2. Drücke noch einmal Enter für den nächsten Namen.
3. Beginne eine Zeile mit ( für eine Regieanweisung.

Drücke unter **Besetzung** auf **Zur Besetzung hinzufügen**, um die Figuren aufzulisten. Lesende sehen die Besetzung auf der Seite der Geschichte.

## Eine Geschichte übersetzen

Eine Übersetzung hinzufügen kann nur, wer die Geschichte geschrieben hat. Zum Übersetzen brauchst du ein Tablet oder einen Computer, weil das Original neben der Übersetzung steht.

1. Öffne die Einstellungen der Geschichte und suche **Sprachen und Klasse**. Drücke auf **Sprachen verwalten**.
2. Wähle unter **Sprache hinzufügen** die Sprache, gib den Titel ein und drücke auf **Sprache hinzufügen**.
3. Drücke neben einem Kapitel auf **Übersetzen** und schreib.
4. Drücke auf **Veröffentlichen** mit der Sprache in Klammern. Das Kapitel im Original muss zuerst veröffentlicht sein.

Lesende wechseln die Sprache in jedem Kapitel. Likes und Aufrufe aus allen Sprachen zählen für dieselbe Geschichte zusammen. Ein Kapitel ohne Übersetzung verlinkt auf das Original.$w$),
  ('inbox-and-notifications', $w$Das Postfach nutzen und Benachrichtigungen auswählen$w$, 'Anleitungen', false,
   $w$Im Postfach sind Chats und Mitteilungen an einem Ort. Eine Zahl neben **Postfach** oben in der Leiste zeigt, wie viele neu sind.

## Finden, was du brauchst

- **Alles**: Chats und Mitteilungen zusammen.
- **Nachrichten**: private Chats.
- **Mitteilungen**: Antworten, Kommentare, neue Kapitel, neue Follower und Entscheidungen des Moderationsteams.
- **Anfragen**: erste Nachrichten von Menschen, denen du nicht folgst.

Drücke unter **Mitteilungen** auf **Alles als gelesen markieren**, wenn du alles gesehen hast.

## Auf einen Kommentar antworten

Öffne die Mitteilung, schreib darunter und drücke auf **Antworten**. Die Antwort steht dann beim Kapitel, wo andere sie sehen. Sie ist keine private Nachricht.

## Auf eine Anfrage antworten

Drücke auf **Annehmen**, **Ablehnen** oder **Blockieren**. Wenn du jemanden ablehnst, erfährt die Person es nicht.

## Auswählen, welche E-Mails du bekommst

Öffne die [Einstellungen](/settings#notifications) und suche **Benachrichtigungen**. Wähle für jede Art **Sofort**, **Einmal am Tag** oder **Aus**. Bei „Einmal am Tag“ kommt morgens eine E-Mail, aber nur, wenn etwas passiert ist. Wenn du eine E-Mail ausschaltest, bleibt die Mitteilung im Postfach.

E-Mails zum Konto, zur Sicherheit und zu rechtlichen Änderungen senden wir immer.

## E-Mails zu Nachrichten

Öffne in den [Einstellungen](/settings#messages) **Privatsphäre und Sicherheit** und suche **E-Mails zu Nachrichten**. In diesen E-Mails steht, wer geschrieben hat, nie, was.

Während der Ruhezeiten warten sie bis zum Morgen. Unter 18 sind die Ruhezeiten immer an und gelten von 22:00 bis 07:00 Uhr rumänischer Zeit.$w$),
  ('join-as-a-teenager', $w$Als Jugendliche oder Jugendlicher registrieren$w$, 'Hier geht es los', true,
   $w$In jedem Land gibt es ein Alter, ab dem man selbst in die Verarbeitung der eigenen Daten einwilligen kann. Bist du jünger, muss ein Elternteil oder eine sorgeberechtigte Person zustimmen, bevor du posten kannst. In Rumänien liegt das Alter bei 16. „Altersgrenzen nach Land“ unter den [Nutzungsbedingungen](/legal/terms) nennt die anderen Länder.

## Warum wir nach dem Geburtsdatum fragen

Es entscheidet, welche Geschichten du siehst und welche Schutzeinstellungen an sind. Kein anderes Mitglied sieht es. Es muss stimmen. Wenn wir daran zweifeln, bitten wir zuerst um einen Nachweis. Bei einem falschen Datum wird das Konto geschlossen.

## Einen Elternteil oder eine sorgeberechtigte Person fragen

1. Gib die E-Mail-Adresse der Person ein und drücke auf **E-Mail senden**.
2. Der Elternteil oder die sorgeberechtigte Person öffnet den Link und antwortet.
3. Nach dem Ja kannst du veröffentlichen, kommentieren, posten und Nachrichten schreiben.

Lesen kannst du, während du wartest. Das Konto und seine Daten werden gelöscht, wenn die Antwort Nein ist oder innerhalb von 14 Tagen keine kommt. Ein Elternteil oder eine sorgeberechtigte Person kann das Ja jederzeit zurücknehmen; dann kann man mit dem Konto nur noch lesen.

## Die Altersprüfung im Vereinigten Königreich, in Australien und in Brasilien

Das Gesetz verlangt dort eine Altersprüfung. Didit schätzt das Alter anhand eines Selfies, und wir bekommen das Foto nie. Bis die Prüfung bestanden ist, kannst du nur lesen. Ohne bestandene Prüfung oder Altersnachweis wird das Konto nach 14 Tagen gelöscht.

## Wenn die Prüfung nicht zum Geburtsdatum passt

Wir schließen ein Konto nie allein wegen der Schätzung anhand des Selfies. Drücke auf **Nachweis senden** und sende ein Dokument, auf dem das Geburtsdatum steht. Zeig das ganze Dokument, ohne etwas abzudecken. Kein Ausweis? Ein Elternteil oder eine sorgeberechtigte Person kann den eigenen zusammen mit der Geburtsurkunde senden. Ein Mensch prüft das, meistens innerhalb von 2 Arbeitstagen. Die Datei wird nach der Entscheidung gelöscht, spätestens nach 30 Tagen.

## Das Geburtsdatum ist falsch

[Schreib uns](/contact). Mitglieder können es nicht selbst ändern. Wir berichtigen es, sobald wir überzeugt sind, dass das neue Datum stimmt.

## Schutz für alle unter 18

- Erwachsene können Mitgliedern unter 16 nie Nachrichten schreiben.
- Mit 16 oder 17 bleiben Nachrichten von Erwachsenen ausgeschaltet, es sei denn, du schaltest sie ein.
- Geschichten mit einer Altersfreigabe über deinem Alter bleiben verborgen.
- Nur Mitglieder ab 18 können Geschichten ab 18 veröffentlichen.$w$),
  ('night-mode-and-contrast', $w$Nachtmodus, hoher Kontrast und weniger Bewegung$w$, 'Anleitungen', false,
   $w$Damit änderst du, wie die ganze Website aussieht. Die Auswahl wird im Konto gespeichert und gilt deshalb auf jedem Gerät.

## Den Nachtmodus einschalten

Drücke ganz unten auf der Seite auf **Nacht**. Derselbe Button heißt **Tag**, wenn du zurückwechseln willst.

Mehr Auswahl findest du in den [Einstellungen](/settings#reading) unter **Lesen und Aussehen**. Wähle unter **Modus** zwischen **Hell**, **Nacht** und **Wie das Gerät**.

## Text besser lesbar machen

Schalte an derselben Stelle **Hoher Kontrast** ein. Die Seiten werden ganz weiß, nachts schwarz, und am Tag sind Text und Ränder dunkler.

## Animationen anhalten

Schalte **Weniger Bewegung** ein. Animationen hören auf, und Seiten wechseln sofort.

## Wenn ein Schalter an bleibt

Dann verlangt schon das Handy oder der Computer mehr Kontrast oder weniger Bewegung, und die Website richtet sich danach. Ändern kannst du das in den Einstellungen des Geräts.

Wie du Schrift und Textgröße in Kapiteln änderst, steht unter [Leseeinstellungen](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Tarife und kostenloses Pro$w$, 'Anleitungen', false,
   $w$Es gibt drei Tarife: Kostenlos, Pro und Premium. Bezahlen kann man noch nicht, deshalb nutzen alle Mitglieder die Premium-Funktionen kostenlos.

## Den Tarif eines Kontos ansehen

Öffne die [Einstellungen](/settings#plan) und suche **Tarif**. Dort steht, welchen Tarif das Konto hat, warum und bis wann.

## Wer Pro kostenlos bekommt

- Wer sich über eine Einladung registriert, bekommt Pro 24 Monate kostenlos.
- Alle, die sich bis zum 31. Januar 2027 registrieren, bekommen es 12 Monate kostenlos.

Pro ist ab dem Anlegen des Kontos dabei, du musst also keinen Code eingeben.

## Die Tarife vergleichen

Die [Seite mit den Tarifen](/c/plans) zeigt, was jeder Tarif enthält.

## Was mit fertigen Arbeiten passiert

Geschichten und Pläne, die du schon geschrieben hast, bleiben und lassen sich weiter bearbeiten, auch wenn sie über eine Grenze des kostenlosen Tarifs hinausgehen.$w$),
  ('reporting-and-safety', $w$Melden und Sicherheit$w$, 'Sicherheit', true,
   $w$## Etwas melden

Jede Geschichte, jedes Kapitel, jeder Kommentar und jedes Profil hat einen Button **Melden**. Wähle, was nicht stimmt, füge, wenn du willst, ein paar Worte hinzu und sende die Meldung ab. Ein Mensch aus unserem Moderationsteam liest jede Meldung.

Du kannst auch [ohne Konto etwas melden](/report). Behörden senden Entfernungsanordnungen über dasselbe Formular.

## Wie es weitergeht

Jemand aus dem Moderationsteam entscheidet, was passiert, und sagt dir, warum. Wenn wir etwas ausblenden oder entfernen, bekommt die Person, die es gepostet hat, eine Begründung und kann Beschwerde einlegen. Deine Meldungen verfolgst du unter [Meldungen und Entscheidungen](/my-reports).

## Wenn du in Gefahr bist

Wenn du oder jemand anderes gerade in Gefahr ist, ruf den örtlichen Notruf an. In der EU ist das die 112.$w$),
  ('rules-walkthrough-1-kindness', $w$Sei freundlich$w$, 'Regeln der Community', true,
   $w$Jede Geschichte hier hat ein echter Mensch geschrieben. Sag, was dir gefallen hat und was nicht, und sprich dabei über den Text, nie über die Person.

Keine Beleidigungen, keine Drohungen, und niemand macht gemeinsam mit anderen jemanden fertig. Was du niemandem ins Gesicht sagen würdest, das poste auch nicht.$w$),
  ('rules-walkthrough-2-privacy', $w$Behalte persönliche Angaben für dich$w$, 'Regeln der Community', true,
   $w$Teile weder Telefonnummer, E-Mail-Adresse und Anschrift noch deine Schule, und frag auch andere nicht danach.

Wenn jemand woanders weiterschreiben oder sich treffen will, sprich mit einer erwachsenen Person, der du vertraust, und melde es.$w$),
  ('rules-walkthrough-3-ratings', $w$Mit Altersfreigaben steht jede Geschichte am richtigen Platz$w$, 'Regeln der Community', true,
   $w$Jede Geschichte hat eine Altersfreigabe: „Für alle“, „Junge Erwachsene“ oder „Erwachsene“. Du siehst nur Geschichten, die für dein Alter freigegeben sind.

Wähle beim Schreiben die Altersfreigabe, die passt. Wenn eine Geschichte falsch eingestuft aussieht, melde sie.$w$),
  ('rules-walkthrough-4-report', $w$Melde oder blockiere, wenn sich etwas falsch anfühlt$w$, 'Regeln der Community', true,
   $w$Bei jeder Geschichte, jedem Kommentar, jedem Beitrag, jeder Nachricht und jedem Profil steht **Melden**. Das Moderationsteam liest jede Meldung, und die gemeldete Person erfährt nicht, von wem sie kommt.

**Blockieren** heißt: Ihr seht die Geschichten des anderen nicht mehr, und die Person kann dein Profil nicht finden, dir nicht folgen und dir keine Nachrichten senden. Sie erfährt es nicht.$w$),
  ('warnings-limits-and-appeals', $w$Warnungen, Einschränkungen und Beschwerden$w$, 'Sicherheit', true,
   $w$Wenn etwas gegen die Regeln verstößt, entscheidet ein Mensch aus unserem Team, was passiert. Wir sagen dir, warum, und du kannst Beschwerde einlegen. Wir warten damit nur, wenn das Gesetz es von uns verlangt, zum Beispiel während polizeilicher Ermittlungen.

## Eine Entscheidung ansehen

Öffne [Meldungen und Entscheidungen](/my-reports). Bei jeder Entscheidung steht, was wir getan haben, warum, um welche Regel es geht und wie wir darauf aufmerksam geworden sind.

## Was eine Verwarnung bewirkt

Bei den meisten Regeln warnen wir normalerweise zuerst. Jeder Verstoß ist eine Verwarnung und bleibt 12 Monate beim Konto.

1. **Erste Verwarnung**: Wir warnen dich und erklären, was du ändern musst.
2. **Zweite Verwarnung**: Wir warnen dich und schränken dein Konto für 7 Tage ein. Du kannst dann zum Beispiel keine Kommentare oder Nachrichten schreiben.
3. **Dritte Verwarnung**: Wir warnen dich und sperren dein Konto vorübergehend für 30 Tage. Du kannst dich weiter einloggen, lesen, Beschwerde einlegen und deine Daten herunterladen. Posten, kommentieren und Nachrichten schreiben kannst du nicht.
4. Nach drei Verwarnungen schließen wir das Konto beim nächsten Verstoß. Solange der Ausschluss dauert, darfst du kein neues eröffnen.

Bei einem schweren Verstoß können Schritte wegfallen.

## Wann ein Konto sofort geschlossen wird

Wir können ein Konto bei jedem Verstoß ohne Warnung schließen. Bei Verstößen gegen das Gesetz oder die Sicherheitsregeln passiert das immer. Beispiele sind Schaden an Kindern oder Jugendlichen, ernst gemeinte Drohungen, ein falsches Geburtsdatum und das Umgehen einer Altersprüfung. Die vollständige Liste steht in den [Community-Richtlinien](/legal/guidelines).

## Gegen eine Entscheidung Beschwerde einlegen

Eine Beschwerde ist kostenlos. Du hast ab der Entscheidung sechs Monate Zeit.

1. Öffne [Meldungen und Entscheidungen](/my-reports) und suche die Entscheidung.
2. Drücke auf **Beschwerde einlegen**.
3. Schreib, warum die Entscheidung falsch ist, und drücke auf **Beschwerde senden**.

Wenn möglich, prüft sie eine andere Person aus dem Moderationsteam. Wir schreiben dir das Ergebnis und die Gründe. Wenn wir falsch lagen, machen wir die Entscheidung sofort rückgängig.

Wenn du dich nicht einloggen kannst, [schreib uns](/contact).

Wenn du etwas gemeldet hast und mit unserer Antwort nicht einverstanden bist, kannst du ebenfalls Beschwerde einlegen. [Schreib uns](/contact) innerhalb von sechs Monaten.

## Was wir nie tun

Unser Team ändert nie deine Worte und schreibt nie einen neuen Titel für dich.$w$),
  ('writers-rights', $w$Rechte von Schreibenden$w$, 'Rechte', false,
   $w$Geschichten gehören den Menschen, die sie schreiben. In den [Nutzungsbedingungen](/legal/terms) steht das vollständig; hier sind die kurzen Antworten.

## Wem gehört, was ich schreibe?

Dir. Du behältst das Urheberrecht an deinen Geschichten, Gedichten, Essays, Kommentaren, Beiträgen und Bildern und deine Rechte als Urheberin oder Urheber: so genannt zu werden, wie du es möchtest, und dass dein Werk unversehrt bleibt.

## Was erlaube ich euch, wenn ich hier veröffentliche?

Nur eines: Wir zeigen das Werk den Lesenden, dort, wo du es willst. Wir dürfen es nicht verkaufen, drucken, übersetzen, außerhalb der App für unsere Werbung nutzen oder an andere weitergeben. Falls wir das jemals möchten, fragen wir dich vorher, gesondert und schriftlich. Es gibt eine Ausnahme: Wird eine Geschichte gemeldet und unser Moderationsteam kann ihre Sprache nicht lesen, darf eine Maschine sie für das Team übersetzen, nur um über die Meldung zu entscheiden. Wir nutzen es nicht, um KI zu trainieren, und wir lassen das auch niemand anderen tun.

## Kann das Team meine Worte ändern?

Nein, auch nicht, wenn du darum bittest. Wenn ein Teil einer Geschichte gegen das Gesetz oder die Regeln verstößt, kann das Moderationsteam die Geschichte ausblenden oder genau diese Stelle herausnehmen; dort steht dann „[Vom Moderationsteam entfernt]“, und du erfährst, warum. Du kannst [gegen die Entscheidung Beschwerde einlegen](/help/reporting-and-safety).

## Wer entscheidet, wer eine Geschichte lesen kann?

Du. Wähle in **Einstellungen der Geschichte** zwischen **Öffentlich**, **Nicht gelistet** (nur wer den Link hat) und **Privat**.

## Kann ich meine Geschichten mitnehmen?

Ja, jederzeit: Über [Daten und Geschichten herunterladen](/help/how-to-download-data) bekommst du jede Geschichte als Word-Datei und als PDF.

## Kann ich alles löschen?

Ja. [Lösche das Konto](/help/how-to-delete-account), dann werden die Geschichten mitgelöscht.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'de',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$Was ist {{productName}}?$w$, 'home', false, 0,
   $w${{productName}} ist eine kostenlose Website, auf der du Geschichten, Gedichte, Theaterstücke und Essays lesen und schreiben kannst. Wer schreibt, veröffentlicht Kapitel für Kapitel und behält die Rechte am eigenen Text. Wer liest, kommentiert einzelne Zeilen, redet in den Foren mit und kann {{classicsCount}} Klassiker ohne Konto vollständig lesen. Lehrkräfte können einen privaten Raum für eine Klasse eröffnen.$w$),
  ('is-it-free', $w$Ist {{productName}} kostenlos?$w$, 'both', false, 1,
   $w$Ja. Lesen, Schreiben und Kommentieren bleiben kostenlos. Wenn du dich bis zum 31. Januar 2027 registrierst, ist Pro 12 Monate kostenlos, mit einem Einladungslink sogar 24.$w$),
  ('who-owns-my-story', $w$Wem gehört eine Geschichte?$w$, 'both', false, 2,
   $w$Die Geschichte gehört der Person, die sie geschrieben hat. Wer auf {{productName}} veröffentlicht, erlaubt {{productName}} nur, die Geschichte zu zeigen, und diese Erlaubnis endet, wenn die Geschichte gelöscht wird. Dieselbe Geschichte darf auch anderswo erscheinen. [Nutzungsbedingungen](/legal/terms)$w$),
  ('ai-training', $w$Werden Geschichten zum Trainieren von KI verwendet?$w$, 'both', true, 3,
   $w$Nein. {{productName}} trainiert nie eine KI mit Geschichten und verkauft sie nie. Die Website fordert KI-Crawler außerdem auf, keine Kapitel zu sammeln, wie es in den Nutzungsbedingungen steht. [Nutzungsbedingungen](/legal/terms)$w$),
  ('who-can-join', $w$Wer kann sich registrieren?$w$, 'both', true, 4,
   $w$Alle, die in ihrem Land alt genug sind; das Alter ist von Land zu Land verschieden. Bei manchen jüngeren Mitgliedern muss außerdem ein Elternteil oder eine sorgeberechtigte Person zustimmen. Im Vereinigten Königreich, in Australien und in Brasilien kommt eine Altersprüfung dazu.$w$),
  ('age-check', $w$Wie prüft ihr das Alter?$w$, 'both', true, 5,
   $w$Du gibst beim Registrieren dein vollständiges Geburtsdatum an. Bei einem falschen Datum wird das Konto geschlossen. Im Vereinigten Königreich, in Australien und in Brasilien kommt eine Altersprüfung dazu.$w$),
  ('keeping-safe', $w$Wie sorgt ihr für Sicherheit?$w$, 'both', true, 6,
   $w$Ein Mensch liest jede Meldung und erklärt die Entscheidung. Altersfreigaben blenden Geschichten aus, für die jemand zu jung ist. Erwachsene können Mitgliedern unter 16 nie Nachrichten schreiben.$w$),
  ('how-do-ads-work', $w$Gibt es Werbung?$w$, 'both', false, 7,
   $w$Im Moment gibt es keine Werbung. Falls sie zurückkommt, wird sie nie personalisiert und erscheint nie in einer Geschichte oder einer Klasse.$w$),
  ('class-space', $w$Was ist ein Klassenraum?$w$, 'both', false, 8,
   $w$Ein Klassenraum ist ein privater Raum für eine Schulklasse. Lernende treten mit einem Code der Lehrkraft bei, und niemand außerhalb der Klasse kann ihn sehen. In Klassenräumen gibt es nie Werbung.$w$),
  ('read-without-account', $w$Kann ich ohne Konto lesen?$w$, 'both', false, 9,
   $w$Ja, zum Teil. Klassiker sind vollständig lesbar. Bei anderen Geschichten siehst du den Anfang jedes Kapitels, und mit einem kostenlosen Konto liest du auch den Rest. Dazu kommen Kommentare, eine Bibliothek und die Möglichkeit, anderen zu folgen.$w$),
  ('pro-and-premium', $w$Was bieten Pro und Premium zusätzlich?$w$, 'both', false, 10,
   $w$Mit Pro bekommst du mehr Leselisten, einen längeren Versionsverlauf und ausführlichere Statistiken zu Geschichten. Premium hat keine Werbung und keine Grenzen. Offline lesen kannst du, sobald es die Apps gibt. Bis die Tarife starten, haben alle Mitglieder alle Premium-Funktionen kostenlos.

[Tarife ansehen](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'de', $w${
  "lede": "Schreibe und veröffentliche Geschichten, Gedichte und Essays online, Kapitel für Kapitel. Lies kostenlos, was andere schreiben, und Tausende Klassiker.",
  "stay": {
    "note": "Bei dieser Zeile musste ich kurz innehalten.",
    "cards": [
      {
        "body": "{{classicsCount}} Klassiker, von Goethe bis Charles Dickens. Du kannst sie ohne Konto lesen.",
        "link": "Klassiker entdecken",
        "title": "Klassiker kostenlos lesen"
      },
      {
        "body": "Rechne mit Überraschungen. Was andere zu deiner erfundenen Welt schreiben, macht sie ein bisschen besser.",
        "link": "So funktionieren Kommentare",
        "title": "Feedback zu einer einzigen Zeile"
      },
      {
        "body": "Hier probiert sich die Klasse selbst im Schreiben aus.",
        "link": "Für Lehrkräfte",
        "title": "Gemacht für Klassen"
      }
    ],
    "answer": "Danke! Sie war die schwierigste von allen.",
    "heading": "Das bekommst du, kostenlos"
  },
  "steps": {
    "items": [
      {
        "body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse. Das Mindestalter ist je nach Land verschieden.",
        "title": "Kostenlos Mitglied werden"
      },
      {
        "body": "So bekommst du Geschichten, die passen.",
        "title": "Genres aussuchen"
      },
      {
        "body": "Lies eins oder fang selbst eins an. Veröffentliche, wenn du so weit bist.",
        "title": "Kapitel eins lesen oder schreiben"
      }
    ],
    "button": "Kostenlos Mitglied werden",
    "heading": "In 3 Schritten dabei"
  },
  "search": {
    "title": "Geschichten und Gedichte online lesen und schreiben",
    "hidden": false,
    "description": "Lies kostenlos Geschichten, Gedichte und Klassiker online. Schreibe eine Geschichte, veröffentliche sie Kapitel für Kapitel und rede mit anderen darüber."
  },
  "closing": {
    "body": "Es macht nichts, wenn du nicht weißt, wo du anfangen sollst. Die kostenlosen Schreibratgeber zeigen, wie man eine Geschichte beginnt, Dialoge schreibt, ein Kapitel beendet und den Text für die Veröffentlichung vorbereitet.",
    "heading": "Jede Geschichte beginnt als Knäuel.",
    "primaryButton": "Jetzt schreiben",
    "secondaryButton": "Schreibratgeber lesen"
  },
  "eyebrow": "",
  "heroNote": "Lesen und Schreiben sind kostenlos.",
  "factsLine": "Kommentare zu jeder Zeile · Kein KI-Training mit Geschichten · Kostenlos mitmachen",
  "storyParts": {
    "lede": "Entdecke, was {{productName}} kann.",
    "read": {
      "tab": "Lesen",
      "body": "Lies, wo du willst. Erstelle heute ein Konto, dann bleibt dein Lesezeichen auf der richtigen Seite.",
      "link": "Jetzt lesen",
      "heading": "Lies kostenlos Geschichten online, Kapitel für Kapitel"
    },
    "write": {
      "tab": "Schreiben",
      "body": "Liegt eine Geschichte in deiner Notiz-App? Gib ihr ein Cover und veröffentliche Kapitel eins. Oder teile Omas Geheimrezept.",
      "link": "Mehr zum Schreiben",
      "button": "Behalten: kostenlos beitreten",
      "heading": "Schreibe und teile deine Geschichten online"
    },
    "classes": {
      "tab": "Klassen",
      "body": "Lesen und Schreiben zusammen fördern Fantasie und Wortschatz. Ein Raum für Sprachunterricht, Schreibkurse und Schulen.",
      "link": "Für Lehrkräfte",
      "figure": "10",
      "points": [
        "Aufgaben",
        "Wettbewerbe",
        "Urkunden"
      ],
      "heading": "Ein privater Schreibraum für jede Klasse",
      "figureLabel": "Klassenpunkte pro Woche für Texte, die herausstechen"
    },
    "heading": "Alles, was eine Geschichte braucht",
    "together": {
      "tab": "Gemeinsam",
      "body": "Mach jemandem, der schreibt, den Tag schöner. Sag, was dir gefallen hat und was besser werden kann. In den Foren geben sich Schreibende Feedback und reden über Texte, an denen sie gerade arbeiten.",
      "line": "Der letzte Brief war an sie.",
      "link": "Zum Bereich Gemeinsam",
      "note": "Damit habe ich nicht gerechnet.",
      "answer": "Danke! Ich habe die Stelle viermal umgeschrieben.",
      "heading": "Sag denen, die du gern liest, was du denkst",
      "lineRest": "Die anderen hatte sie der Reihe nach gelesen, jeden Abend einen, ein Jahr lang."
    }
  },
  "headlineFirst": "Lies mehr. Schreib mehr.",
  "primaryButton": "Jetzt schreiben",
  "headlineSecond": "Sprich darüber.",
  "secondaryButton": "Jetzt lesen",
  "questionsHeading": "Bevor du Mitglied wirst"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'de',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Schreibratgeber',
   'Kurze, praktische Ratgeber zum Schreiben von Geschichten, Gedichten und Theaterstücken, jeder mit einer Übung zum Ausprobieren.'),
  ('start', 1, 'Anfangen',
   'Eine Geschichte beginnen, eine Idee finden und dranbleiben.'),
  ('characters', 2, 'Figuren',
   'Figuren, die einem ans Herz wachsen: was sie wollen, was sie aufhält und was sie verlieren könnten.'),
  ('scenes-and-structure', 3, 'Szenen und Aufbau',
   'Dialog, Zeigen und Erzählen und Szenen, die die Geschichte voranbringen.'),
  ('serial-writing', 4, 'Fortsetzungsgeschichten',
   'Kapitel, die man zu Ende liest, und Schlüsse, die Lust auf das nächste machen.'),
  ('poems-plays-non-fiction', 5, 'Gedichte, Theaterstücke und Sachtexte',
   'Erste Gedichte, Theaterstücke und wahre Geschichten, jeder Text in seiner eigenen Form.'),
  ('edit-and-share', 6, 'Überarbeiten und teilen',
   'Den eigenen Entwurf überarbeiten und Rückmeldungen geben und bekommen, die weiterhelfen.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'de', given.name, given.description, given.posting_hint
from (values
  ('community', 'Community', '',
   ''),
  ('writing-craft', 'Schreibhandwerk', '',
   ''),
  ('reading', 'Lesen', '',
   ''),
  ('introductions', 'Vorstellungsrunde', 'Sag Hallo und erzähl, was du schreibst',
   ''),
  ('first-chapters', 'Erste Kapitel', 'Anfänge und die ersten 1.000 Wörter einer Geschichte',
   'In „Erste Kapitel“ postest du höchstens 2.000 Wörter auf einmal. Schreib dazu, welche Art von Feedback du möchtest.'),
  ('fantasy-and-sci-fi-openings', 'Anfänge aus Fantasy und Science-Fiction', '',
   ''),
  ('school-and-everyday-life', 'Schule und Alltag', '',
   ''),
  ('long-reads', 'Längere Texte (über 3.000 Wörter)', '',
   ''),
  ('poetry-swaps', 'Gedichte tauschen', '',
   ''),
  ('feedback-swap', 'Feedback tauschen', 'Tauscht Kapitel und gebt euch ehrliches Feedback',
   ''),
  ('worldbuilding', 'Weltenbau', 'Karten, Magiesysteme und erfundene Orte',
   ''),
  ('language-help', 'Sprachhilfe', 'Grammatik, Sonderzeichen und Schreiben auf Rumänisch oder Englisch',
   ''),
  ('book-talk', 'Büchergespräche', 'Was du gerade liest und wie du es findest',
   ''),
  ('school-reading-list', 'Schullektüre', 'Sprecht über die Bücher, die ihr für die Schule lesen müsst',
   ''),
  ('contests', 'Wettbewerbe', 'Schreibwettbewerbe, Schreibideen und Herausforderungen',
   ''),
  ('essays-and-true-stories', 'Essays und wahre Geschichten', '',
   ''),
  ('essays-and-opinion', 'Essays und Meinung', 'Persönliche Essays, Meinungstexte und wie man ein Argument aufbaut',
   ''),
  ('true-stories-and-memoir', 'Wahre Geschichten und Memoiren', 'Schreiben über das eigene Leben, die Familie und vertraute Orte',
   ''),
  ('help-and-ideas', 'Hilfe und Ideen', 'Fragen zur App, Fehlermeldungen und Ideen für neue Funktionen',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'de'
);

/* ---------- 5. The offer banner ---------- */

-- The German line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'de', $w$Bis 31. Januar 2027 Mitglied werden: 12 Monate Pro kostenlos.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'de'
  );

/* ---------- The words of the pages at /c/ ---------- */

-- Plans, About us and the other landing pages keep each language's words beside the English ones, in
-- every block and in the search fields (S1-E18-21). Each row names the page, the fingerprint (md5) of
-- the English words a block holds, and the German words for it. A block whose English a member of
-- staff changed in the meantime has another fingerprint: it stays as it is, readers get the whole
-- English page, and the page builder shows staff which texts are missing.
create temporary table landing_words (page_slug text, english_md5 text, words jsonb) on commit drop;
insert into landing_words (page_slug, english_md5, words) values
  ('about', '7a463916a928b9b7dd350b36ce35a0c6', '{"intro": "{{productName}} ist ein kostenloser Ort für Geschichten, Gedichte, Theaterstücke und Sachtexte. Schreibende veröffentlichen Kapitel für Kapitel, Lesende reden darüber, und Lehrkräfte öffnen einen privaten Raum für ihre Klasse. Hier steht, wer dahintersteckt, warum es das gibt und wohin es geht.", "title": "Jede Geschichte beginnt", "button_label": "Dem Faden folgen", "showcase_alt": "Geschichten auf {{productName}}, bei jedem Besuch neu gemischt", "title_accent": "als Knäuel."}'),
  ('about', '54a790c2b12719ea81119e7bfa80a7d9', '{"values": "Kreativ und frei | Geschichten, Gedichte, Theaterstücke und Essays, in jedem Genre und jeder Sprache. Schreib, was nur du schreiben würdest, und behalte alle Rechte daran. | notebook | Foto: Nasim Keshmiri auf Unsplash\nPrivatsphäre zuerst | In Europa gemacht, mit europäischem Datenschutz. Keine Werbung, die dich verfolgt, kein Verkauf von Daten, und mit den Geschichten der Mitglieder wird nie eine KI trainiert. | journal | Foto: Tamika Rybinski auf Unsplash\nDen Blick nach vorn | Heute ist Etappe eins von sieben. Wir bauen für dich, wie du in zehn Jahren schreibst, und für die Menschen, die dich noch nicht entdeckt haben. | road | Foto: Rafael Peier auf Unsplash", "vision": "Eine Welt, in der alle schreiben und lesen können und Schreibende behalten, was sie schaffen.", "heading": "Mission, Vision und Werte", "mission": "Schreibende und Lesende zusammenbringen, an einem Ort, an dem die Kunst des Schreibens wachsen kann.", "vision_label": "Unsere Vision", "mission_label": "Unsere Mission"}'),
  ('about', '7161f78589e1fa128e6b8b5a0fee19be', '{"body": "Ein Mensch liest jede Nachricht und antwortet per E-Mail.", "heading": "Fragen oder Ideen?", "button_label": "Kontakt"}'),
  ('about', 'c4becf7a05dbce24b6aeb073276b5d06', '{"intro": "Wenn wir Häagen-Dazs aussprechen können, schaffen wir auch {{productName}}. Sieh nach, was es bedeutet. Das Wort ist rumänisch.", "quote": "Jede Geschichte beginnt als Knäuel aus Ideen. Hier wird daraus ein Faden, dem jemand folgen kann.", "heading": "Was bedeutet der Name?", "meanings": "Wollknäuel | Ein ghem ist ein kleines Wollknäuel. Häng -otoc an, und es wird noch kleiner und weicher. | yarn\nFussel | Ein {{productName}} ist eine kleine Fusselkugel, wie du sie in der Hosentasche findest. | fluff\nEingerollte Katze | Eine schlafende Katze, zu einem {{productName}} eingerollt. | cat\nZerknülltes Blatt | Eine Seite, die du aus dem Heft reißt, zusammenknüllst und wegwirfst. Viele Texte beginnen mit genau dieser Seite. | paper"}'),
  ('about', 'aa041ebe7d6bb335f3463e4d1a6e7f63', '{"body": "Ich wollte schreiben, als Autor oder Journalist. In Foren lasen Fremde meine Kapitel, stritten über meine Figuren und warteten auf das nächste. Für einen Teenager in Rumänien war das eine völlig neue Welt.\nJahre später setzte ich mich hin, um mein eigenes Buch zu schreiben, und fand keinen einzigen Ort, an dem alles ging: schreiben, planen, gelesen werden und über die Kapitel reden. Und dabei meine Rechte behalten, ohne Angst, dass jemand meine Texte kopiert. Deshalb habe ich angefangen, einen zu bauen.\nIch baue {{productName}} für diesen 14-Jährigen und für alle, die irgendwo eine verschüttete Geschichte haben. Ich wünsche mir, dass Menschen {{productName}} auf dem Weg zur Arbeit öffnen, in der Pause oder beim Warten auf ihr Date, statt endlos durch schlechte Nachrichten zu scrollen. Und dass sie eines Tages sagen: Hier habe ich meine Stimme gefunden.", "name": "Robert", "role": "Gründer", "quote": "Ich habe mit 14 angefangen zu schreiben. Der Ort, an dem es sich möglich anfühlte, war ein Forum für Harry-Potter-Fanfiction.", "photo_alt": "Robert, der Gründer von {{productName}}, lächelt, mit Brille und rosa Pullover vor grünem Hintergrund."}'),
  ('about', '476e55a23613dad3aa655374708bb9de', '{"body": "Egal, woher wir kommen und woran wir glauben: Wir alle wollen, dass uns jemand zuhört. Komm her und teile deine Gedanken mit Menschen, die ähnlich ticken.", "heading": "Das ist Robert", "statement": "{{productName}} gehört einer Person mit **Migrationsgeschichte**, die **LSBTIQ+** ist, und wird von ihr gebaut und geleitet.", "fact_lines": "globe | Rumäne, lebt seit sechs Jahren in Schweden.\nheart | Offen queer. War ehrenamtlich bei Cinema Queer dabei, dem queeren Filmfestival in Stockholm.\ncap | Hat Soziologie (Coventry), Sozialanthropologie (Stockholm, mit einer Abschlussarbeit über rumänische Frauen, die ins Ausland gezogen sind) und Medien, Demokratie und Menschenrechte (Linnaeus-Universität) studiert. Studiert jetzt Management in Stockholm.\nchat | Hat in globalen Unternehmen in Personalarbeit, Unternehmenskultur und interner Kommunikation gearbeitet und für Kolleginnen und Kollegen in mehr als 30 Ländern geschrieben.\nlanguages | Spricht Rumänisch, Englisch, Französisch und Spanisch. Lernt Schwedisch.", "link_label": "Robert auf LinkedIn"}'),
  ('about', '716b105495a6a16be85a3be08dd65ed1', '{"body": "Jedes Jahr lesen weniger junge Menschen zum Vergnügen, und Millionen haben nie lesen gelernt. Die Forschung zeigt einen Weg zurück: Lesen und Schreiben werden gemeinsam besser. Deshalb bringt {{productName}} beides an einen Ort. Schreib ein Kapitel, finde Menschen, die es lesen, und lies dann, was neben dir entsteht.", "heading": "Warum das wichtig ist", "numbers": "28 | Punkte weniger beim Lesen in den OECD-Ländern seit 2015, der niedrigste Wert, den PISA je gemessen hat (OECD, 2026).\n754 Mio. | Erwachsene weltweit können nicht lesen. Fast zwei von drei sind Frauen (Vereinte Nationen, 2025).\n1 von 3 | Kindern und Jugendlichen zwischen 8 und 18 im Vereinigten Königreich liest gern, der niedrigste Wert seit 20 Jahren (National Literacy Trust, 2025).\n2 → 1 | Unterricht, der Lesen und Schreiben verbindet, verbessert beides (Graham et al., 2018).", "sources": "OECD, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nVereinte Nationen, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham et al., 2018 | https://doi.org/10.1002/rrq.194"}'),
  ('about', '303780b18e13a7e63cbcd5149e94ac6d', '{"note": "{{productName}} unterstützt die Ziele für nachhaltige Entwicklung der Vereinten Nationen.", "goals": "4 | Hochwertige Bildung | Kostenlose Geschichten, Ratgeber und private Klassenräume helfen jungen Menschen, mehr zu lesen und besser zu schreiben. **Unterziele 4.6 und 4.7:** Lesen, Schreiben und Lernen für alle.\n5 | Geschlechtergleichheit | Fast zwei von drei Erwachsenen, die nicht lesen können, sind Frauen. Ein kostenloser Ort zum Lesen und Schreiben, den Menschen moderieren, hilft, diese Lücke zu schließen. **Unterziel 5.b:** Technologie, die Frauen stärkt.\n8 | Menschenwürdige Arbeit und Wirtschaftswachstum | Schreibende behalten alle Rechte an ihren Texten, und die nächsten Etappen bringen bezahlte Arbeit fürs Schreiben, fürs Lektorat und für Freie. **Unterziel 8.3:** Kreativität und kleine Kreativunternehmen.\n10 | Weniger Ungleichheiten | Kostenlos lesen und schreiben, in jeder Sprache, aus jedem Land. Gebaut von einem queeren Gründer mit Migrationsgeschichte, für Menschen, die oft außen vor bleiben. **Unterziel 10.2:** Inklusion für alle.\n16 | Frieden, Gerechtigkeit und starke Institutionen | Freie Meinungsäußerung mit Menschen in der Moderation, eine Redaktion, die noch kommt, und am Ende des Weges eine kostenlose öffentliche Bibliothek. **Unterziel 16.10:** öffentlicher Zugang zu Informationen.", "intro": "Fünf der UN-Ziele für nachhaltige Entwicklung passen zu dem, was {{productName}} jeden Tag tut. Und zwar so:", "heading": "Die UN-Ziele, für die wir arbeiten", "link_label": "Mehr über die Ziele"}'),
  ('about', '64f3dc066e75262c35abdea4d3628f03', '{"intro": "Sieh dir an, wo wir stehen, wie wir hierhergekommen sind und wohin wir wollen.", "stops": "pen | Mit 14 Jahren | Ein Fanfiction-Forum | Robert stellt Kapitel ein, und Fremde lesen sie. So entsteht die Idee: schreiben, während andere mitlesen.\nbook | Jahre später | Ein Buch, aber kein Ort für alles | Schreiben, Planen, Publikum und Rechte waren über zu viele Werkzeuge verstreut. Also beginnt er, eines zu bauen.\npin | Etappe 1 · Jetzt | Die Plattform | Schreiben, Lesen, Kommentare, Foren, private Nachrichten und Klassenräume, dazu {{classicsCount}} Klassiker, kostenlos neben neuen Texten. Offen für Schreibende überall, in Europa gemacht, mit europäischem Datenschutz. | now\nnews | Etappe 2 | Redaktion | Essays, Meinung und Journalismus bekommen einen eigenen Bereich, und Schreibende verschicken Newsletter, ohne ihre private E-Mail-Adresse herauszugeben.\nhands | Etappe 3 | Freie Mitarbeit | Wer lektoriert, übersetzt oder als Ghostwriter arbeitet, findet bezahlte Arbeit bei Schreibenden, und Kundschaft kann Drehbücher und Theaterstücke in Auftrag geben. Ein lizenzierter Anbieter wickelt die Zahlungen ab.\nbuilding | Etappe 4 | Verlage | Verlage suchen neue Talente und schicken Angebote. Schreibende entscheiden selbst und können immer auch anderswo veröffentlichen.\nbookmark | Etappe 5 | Unser eigener Verlag | Ein Verlag, bei dem sich Schreibende bewerben. Er bezahlt Lektorat, Gestaltung und Marketing für jedes Buch, das er annimmt, und eröffnet später Zeitungen, Land für Land.\ncap | Etappe 6 | Wissenschaft | Offene Preprints, ein Schwarzes Brett für Promotionsstellen und Zeitschriften mit eigener Begutachtung.\nlibrary | Etappe 7 | Eine kostenlose Bibliothek | Eine eigenständige gemeinnützige Organisation für eine kostenlose digitale Bibliothek, die allen Schulkindern offensteht, eine Leseschule und eines Tages eine kostenlose Universität.", "heading": "Die Reise bis heute, und was als Nächstes kommt", "end_when": "Und dann", "end_title": "Noch nicht geschrieben", "end_words": "Was nach der Bibliothek kommt, wissen wir noch nicht. Aber etwas kommt ganz bestimmt, und du kannst dabei helfen.", "here_label": "Hier sind wir"}'),
  ('about', '8e8cad7ee5e1a53c18bfae628358597f', '{"tiles": "key | Die Rechte bleiben bei den Schreibenden | Jede Geschichte gehört der Person, die sie geschrieben hat. Du kannst sie jederzeit anderswo veröffentlichen, herunterladen oder löschen.\nno_ai | Geschichten trainieren nie eine KI | Die Geschichten der Mitglieder werden nie zum Training von KI genutzt und nie dafür verkauft oder weitergegeben.\neye_off | Werbung verfolgt hier niemanden | Anzeigen sind nie personalisiert, stehen nie in einer Geschichte und nie in Klassenräumen.\nperson_check | Menschen moderieren, keine Bots | Ein Mensch liest jede Meldung, entscheidet, was passiert, und sagt, warum.", "heading": "Unsere Versprechen"}'),
  ('about', '9f8723eb25b183815e366dd4d643e8d3', '{"body": "{{productName}} wurde von Robert gegründet und wird von einem kleinen, unabhängigen Team gemacht. Ideen und Rückmeldungen der Mitglieder fließen direkt in das ein, was wir als Nächstes bauen.\n{{productName}} verdient noch kein Geld, deshalb zählt jede Hilfe. Hier sind vier Wege, dabei zu sein.", "ways": "pen | Schreiben, lesen und teilen | Stell ein Kapitel ein, hinterlass einen Kommentar zu einer Zeile, die du liebst, und schick eine Geschichte an Freunde. Alle, die bleiben, machen die nächste Etappe möglich.\ncode | Zeig, was du kannst | Design, Code, Übersetzung, Illustration, Marketing, Moderation oder Recht. Schreib uns, was du machst und wie viele Stunden du hast, und wir finden etwas Passendes.\nhands | Partner werden | Schulen, Bibliotheken, Verlage, Schreibgruppen und Vereine für Leseförderung: Macht mit uns einen Klassenraum, einen Wettbewerb oder ein Leseprogramm.\ncoins | Die nächste Etappe fördern | Stiftungen, Business Angels und Impact-Fonds, denen Lesen am Herzen liegt: Wir zeigen euch gern den Plan für die sieben Etappen.", "heading": "Von einem kleinen Team gemacht, von Mitgliedern geprägt", "button_label": "An {{contactEmail}} schreiben"}'),
  ('about', '5cd9a88f9523374408244ae3cd38aeeb', '{"title": "Über uns: ein Zuhause fürs Schreiben und Lesen", "description": "Eine kostenlose Website für Geschichten, Gedichte, Theaterstücke und Sachtexte. Schreibende behalten ihre Rechte, und Menschen moderieren."}'),
  ('apps', 'd8f9abb7d22a29d730ea2ade5983df18', '{"intro": "{{productName}} ist heute eine Website. Als Nächstes kommen Apps für Handy, Tablet und Computer.", "title": "Die Apps"}'),
  ('apps', '7b9ec399af30f4f40893fef84ca8a51b', '{"entries": [{"body": "Das Konto von der Website funktioniert auch in den Apps.", "title": "Ein Konto"}, {"body": "Alles, was du auf der Website schreibst oder speicherst, ist auch in den Apps da.", "title": "Dieselben Geschichten"}], "heading": "Was dich erwartet"}'),
  ('apps', '14ab227f87ed3e5209fa81daedb58ecf', '{"body": "Lies und schreib im Browser, schon heute.", "heading": "Starte auf der Website", "button_label": "Jetzt lesen"}'),
  ('book-clubs', '3281c77487d1b09a25763f03bffa54cd', '{"intro": "Gib der Gruppe einen Namen, wähle eine Farbe und schreib die Regeln. Der Raum ist sofort offen.", "title": "Gründe online einen Buchclub oder eine Schreibgruppe", "button_label": "Raum eröffnen"}'),
  ('book-clubs', 'bdc62d8eb5269e6a21fce03fd65130b1', '{"body": "Ein Buch im Monat, im Tempo der Person, die am langsamsten liest.", "heading": "Club der langsamen Leseratten", "owner_name": "inkwolf", "space_rules": "Schreib dazu, bei welchem Kapitel du bist.\nVerrate kein Ende im Titel.\nNoch nicht durch? Komm trotzdem.", "thread_lines": "Zuerst lesen: So läuft es im Club | inkwolf | pinned\nKapitel 1 bis 5: Wem trauen wir? | bookfox | letzte Antwort gestern\nIch bin noch bei Kapitel 2 | teo_ink | letzte Antwort heute"}'),
  ('book-clubs', '754ed2df9987509b5c14d913b362eb67', '{"cards": "Ein Buchclub | Ein Buch, ein Thread pro Kapitel und eine Regel für Spoiler. | list | Kapitel 1 bis 5 ; Kapitel 6 bis 10 | yellow\nEine Schreibgruppe | Poste ein Kapitel, lies ein Kapitel, sag etwas, das hilft. | message | Wer liest diese Woche meins? ; Deins habe ich am Sonntag gelesen. | pink\nAlle, die eine Geschichte lesen | Wer die Geschichte schreibt, eröffnet einen Raum für alle, die ihr folgen. | cover | Der Chor im Salzbergwerk | green\nHilfe beim Moderieren | Bestimme, wer mitmoderiert und wer dabei was darf. | checks | Anfragen beantworten ; Einen Beitrag entfernen | sky", "heading": "Buchclubs und Schreibgruppen, für die ein Raum passt"}'),
  ('book-clubs', '7510f6a7cd6a941734223cd5bc455df0', '{"entries": [{"body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse. Das Mindestalter ist je nach Land verschieden.", "title": "Kostenlos Mitglied werden"}, {"body": "Ein Name, eine Farbe und drei Regeln genügen.", "title": "Einen Raum eröffnen"}, {"body": "An die zwei, die immer Ja sagen.", "title": "Den Link verschicken"}], "heading": "In 3 Schritten loslegen"}'),
  ('book-clubs', '350e6d2d59203e05e7a595ff85c49283', '{"items": [{"answer": "Räume für Mitglieder ab 16 können alle lesen. Mitglieder unter 16 haben eigene Räume, und die Leitung bestimmt, wer sie lesen kann.", "question": "Wer kann einen Raum lesen?"}, {"answer": "Das entscheidet die Leitung: Man tritt sofort oder auf Anfrage bei, und die Leitung bestimmt, wer posten darf.", "question": "Wer kann beitreten und posten?"}, {"answer": "Ja. Jedes Mitglied kann einen Raum eröffnen.", "question": "Ist es kostenlos?"}, {"answer": "Ja, an jemanden aus der Moderation des Raums.", "question": "Kann ich den Raum an jemand anderen übergeben?"}], "heading": "Bevor du die Tür aufmachst"}'),
  ('book-clubs', '4adb3f3f80ac683316084258b6c9fa4d', '{"links": "Lesen | Das nächste Buch finden | /c/read\nGemeinsam | So funktionieren Kommentare | /c/together", "heading": "Mehr zum Ausprobieren"}'),
  ('book-clubs', '5eaaf0627345c9f94272f98bdc45edc4', '{"body": "Eröffne einen Raum und verschick einen Link.", "heading": "Zwei sind schon eine Gruppe", "second_label": "Foren ansehen"}'),
  ('book-clubs', '84d0905cf499f387c0257d2a0755dd06', '{"title": "Buchclub oder Schreibgruppe online gründen", "description": "Eröffne einen Raum für ein Buch, eine Reihe oder eine Schreibgruppe. Bestimme, wer beitritt und postet, schreib die Regeln und tausch dich aus. Kostenlos."}'),
  ('cookbooks', '40ba001148cbf8f6199ff2bab8d43c69', '{"intro": "Ändere unten die Portionen. Die Mengen ändern sich mit.", "title": "Schreib ein Kochbuch online, Rezept für Rezept", "button_label": "Kostenlos Mitglied werden", "member_button_label": "Kochbuch beginnen"}'),
  ('cookbooks', 'e4fff643d62c5bf07a4fc2d07088c32e', '{"serves": "4", "heading": "Omas Bohnensuppe", "ingredients": "300 | g | getrocknete weiße Bohnen\n2 |  | Zwiebeln\n2 |  | Möhren\n2 | tbsp | Tomatenmark\n2 | l | Wasser", "recipe_steps": "Die Bohnen über Nacht in kaltem Wasser einweichen, dann abgießen.\nMit frischem Wasser bedecken und 10 Minuten sprudelnd kochen. Wieder abgießen. | 10\nDas Gemüse und das abgemessene Wasser dazugeben. Köcheln lassen, bis die Bohnen weich sind. | 60\nDas Tomatenmark einrühren und am Ende salzen."}'),
  ('cookbooks', '7810787cceeb4d374d0f2b346364e9bc', '{"body": "Große Schrift und eingebaute Timer, damit du auch vom Herd aus mitlesen kannst.", "heading": "Die Kochansicht: ein Schritt nach dem anderen", "recipe_steps": "Die Bohnen über Nacht in kaltem Wasser einweichen, dann abgießen.\nMit frischem Wasser bedecken und 10 Minuten sprudelnd kochen. Wieder abgießen. | 10\nDas Gemüse und das abgemessene Wasser dazugeben. Köcheln lassen, bis die Bohnen weich sind. | 60 | start\nDas Tomatenmark einrühren und am Ende salzen."}'),
  ('cookbooks', 'c959c861687d5fcb91184bd549357043', '{"body": "Material, Werkzeug und Sicherheitshinweise stehen ganz oben. Bei scharfem Werkzeug, Hitze oder Chemikalien ist ein Sicherheitshinweis Pflicht.", "parts": "Material | Holzleim, ein Lappen\nWerkzeug | Schraubendreher, zwei Schraubzwingen\nSicherheit | Ein Fenster öffnen, solange der Leim trocknet.", "title": "Einen wackligen Stuhl reparieren", "heading": "Anleitungen, bei denen die Sicherheit zuerst kommt"}'),
  ('cookbooks', 'a747310cb69b596ce2f42227bc40f3cd', '{"cards": "Felder zum Ausfüllen | Portionen, Zeiten, Zutaten, Schritte und Tipps. Um das Layout musst du dich nicht kümmern. | checks | Portionen ; Zutaten ; Schritte | sky\nEine Seite auf Papier | Ein Rezept passt beim Drucken auf eine Seite. Mitglieder können das ganze Buch drucken, mit Inhaltsverzeichnis. | list | Suppen ; Sonntagsessen ; Alles mit Äpfeln | pink", "heading": "Ein Familienkochbuch, das wirklich benutzt wird"}'),
  ('cookbooks', '10594e01de2329d4eb55c12e6b490be1', '{"entries": [{"body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse. Das Mindestalter ist je nach Land verschieden.", "title": "Kostenlos Mitglied werden"}, {"body": "Die Felder sind schon da.", "title": "Kochbuch oder Anleitung wählen"}, {"body": "Beginne mit dem, nach dem dich immer jemand fragt.", "title": "Ein Rezept aufschreiben"}], "heading": "In 3 Schritten loslegen"}'),
  ('cookbooks', '6db39093e98699b4e9c55b33a768bceb', '{"items": [{"answer": "Beginne ein Kochbuch, füge ein Rezept als Kapitel hinzu und veröffentliche es, wenn es fertig ist. Bis dahin bleibt es privat.", "question": "Wie mache ich ein Familienkochbuch?"}, {"answer": "Ja. Du kannst ein einzelnes Rezept drucken oder das ganze Buch mit Inhaltsverzeichnis.", "question": "Kann ich es drucken?"}, {"answer": "Ja, von 1 bis 99, und die Mengen ändern sich mit.", "question": "Können Lesende die Portionen ändern?"}, {"answer": "Nein. Für ein Rezept ist verantwortlich, wer es schreibt, und wer es liest, kann einen Fehler melden.", "question": "Kocht ihr die Rezepte nach?"}], "heading": "Bevor du loskochst"}'),
  ('cookbooks', 'd9360fa89040458fce82bc3875c4c9f8', '{"links": "Schreiben | Jedes Layout in einem Editor | /c/write\nFür Lehrkräfte | Eine Anleitung als Aufgabe | /c/teachers", "heading": "Mehr zum Ausprobieren"}'),
  ('cookbooks', 'ce5001c3294eddc746637249a5906de2', '{"body": "", "heading": "Schreib das Rezept auf, das jeder haben will", "second_label": "So funktioniert das Schreiben"}'),
  ('cookbooks', '45e474ffbde1b1aa4a1fe6387a1b2c32', '{"title": "Kochbuch oder Anleitung online schreiben", "description": "Schreib Rezepte und Anleitungen online, Schritt für Schritt. Wer sie liest, ändert die Portionen und folgt einem Schritt nach dem anderen. Kostenlos."}'),
  ('partners', 'f779f7545eb8e7c69f58d9b586aeb744', '{"intro": "Schulen, Bibliotheken, Verlage und Sponsoren: Erzählt uns, was ihr vorhabt.", "title": "Arbeitet mit uns zusammen"}'),
  ('partners', '2e66d23e5efad9f43db018816911f389', '{"entries": [{"body": "Private Klassenräume, in denen Lernende schreiben und gegenseitig ihre Texte lesen, geleitet von einer Lehrkraft.", "title": "Schulen"}, {"body": "Schreibmonate, Schreibimpulse und Wettbewerbe für alle, die lesen.", "title": "Bibliotheken und Festivals"}, {"body": "Anzeigen, die zur Seite passen, für alle gleich und nie in einer Geschichte.", "title": "Sponsoren"}], "heading": "Mit wem wir arbeiten"}'),
  ('partners', 'a7c7593f116d3605999a93c12f28e158', '{"body": "Ein Mensch liest jede Nachricht.", "heading": "Schreibt uns", "button_label": "Kontakt"}'),
  ('plans', '23e822a590afdd68bdbfd6c1d791972f', '{"intro": "Kostenlos bleibt kostenlos. Premium ist im Moment für alle offen. Werde bis zum 31. Januar 2027 Mitglied: Pro für 12 Monate kostenlos.", "title": "Kostenlos, Pro und Premium.", "button_label": "Kostenlos Mitglied werden", "title_accent": "Pro und Premium kommen bald.", "member_button_label": "Zurück zum Lesen"}'),
  ('plans', 'c2038fe3ec88e3f4491f3fac634e38b1', '{"plans": "## Kostenlos | Jetzt verfügbar\nLesen, schreiben und kommentieren\nForen und Räumen beitreten\n3 Bücherregale mit je 10 Geschichten\nStatistik für 30 Tage\nVersionsverlauf für 14 Tage\n## Pro | Kommt bald | Alles aus Kostenlos, dazu:\n10 Bücherregale, beliebig viele Geschichten\n30 Kapitel offline, sobald die Apps da sind\nStatistik für 12 Monate, auch wie weit gelesen wird und in welchen Ländern\nVersionsverlauf für 30 Tage\nStory Atlas für 2 Reihen\n## Premium | In der Testphase für alle Mitglieder offen | Alles aus Pro, dazu:\nKeine Anzeigen\nUnbegrenzt viele Bücherregale\nUnbegrenzt viele Kapitel offline\nStory Atlas für alle Reihen\nKompletter Versionsverlauf\nAlle Statistiken, auch als CSV zum Herunterladen", "heading": "Was jeder Tarif bietet"}'),
  ('plans', '36576572d31baac19f5a421451327ff7', '{"note": "Anzeigen sind im Moment ausgesetzt. Wenn sie zurückkommen, sind sie nie personalisiert.", "rows": "# Lesen\nGeschichten und Klassiker | Neue Geschichten und {{classicsCount}} Klassiker | ✓ | ✓ | ✓\nBücherregale | Privat, bis du sie teilst | 3 Regale mit je 10 Geschichten | 10 Regale, beliebig viele Geschichten | Unbegrenzt\nKapitel offline | In den Apps, sobald sie da sind | ✗ | 30 Kapitel | Unbegrenzt\nKeine Anzeigen | Nichts zwischen dir und der nächsten Seite | ✗ | ✗ | ✓\n# Schreiben\nSchreiben, veröffentlichen, reden | Kapitel, Kommentare zu Zeilen, Foren und Räume | ✓ | ✓ | ✓\nVersionsverlauf | Hol jeden Entwurf zurück | 14 Tage | 30 Tage | Jede Version\nStory Atlas | Figuren, Orte, Ideen und Akte neben dem Entwurf | Alle Teile, mit Grenzen | Mehr Platz als bei Kostenlos | Ohne Grenzen | Teile: Figuren, Welt der Geschichte, Ideen, Handlungsstrang, Kapitelpläne und Marketing, in jedem Tarif und auf jedem Gerät. Kostenlos: bis zu 5 Figuren pro Geschichte, 3 Gruppen von Angaben pro Figur, 30 Einträge in der Welt der Geschichte, 10 Ideen und 3 Akte. Pro: von allem mehr als bei Kostenlos und ein gemeinsamer Atlas für eine Reihe, für bis zu 2 Reihen. Premium: keine Grenze für irgendeinen Teil und ein gemeinsamer Atlas für jede Reihe. Nichts, was du vorher angelegt hast, wird gelöscht, wenn eine Grenze gilt.\nAtlas für Reihen | Eine gemeinsame Welt für alle Bände einer Reihe | ✗ | 2 Reihen | Alle Reihen\nEine Geschichte vor Suchmaschinen verbergen | Auf {{productName}} ist sie weiter zu finden | ✗ | ✗ | ✓\n# Publikum und Statistik\nGesamtzahlen seit Kapitel 1 | Aufrufe, Likes und Kommentare zu jeder Geschichte | ✓ | ✓ | ✓\nStatistik der Geschichten | Welche Kapitel zum Weiterlesen bringen | 30 Tage | 12 Monate | Alle Statistiken, von Anfang an\nWie weit gelesen wird, und Länder | Wo Lesende aufhören und woher sie kommen | ✗ | ✓ | ✓\nLikes und Kommentare pro 100 Aufrufe | Fair, egal wie lang ein Kapitel ist | ✗ | ✓ | ✓\nStatistik als CSV herunterladen | Alle Zahlen in einer Tabelle | ✗ | ✗ | ✓", "columns": "Kostenlos | Jetzt verfügbar\nPro | Kommt bald\nPremium | In der Testphase für alle Mitglieder offen", "heading": "Die Tarife im Vergleich"}'),
  ('plans', 'af4db99b804c244ae70cf285cd59211f', '{"body": "Premium ist kostenlos, bis die Tarife starten. Niemand zahlt, ohne sich dafür zu entscheiden.", "heading": "In der Testphase ist jede Funktion offen"}'),
  ('plans', '8d10e17c630ae11f56739d6b03d9f8c3', '{"items": [{"answer": "Die Preise stehen noch nicht fest, und niemand zahlt jetzt. {{productName}} veröffentlicht die Preise, bevor ein Tarif startet.", "question": "Was werden Pro und Premium kosten?"}, {"answer": "Jedes Mitglied bleibt bei Kostenlos oder wählt einen Tarif. Wer bis zum 31. Januar 2027 Mitglied wird, bekommt Pro 12 Monate kostenlos, mit einem Einladungslink 24 Monate.", "question": "Was passiert, wenn die Testphase endet?"}, {"answer": "Nein. Lernende an einer Schule mit Klassenraum bekommen Premium kostenlos.", "question": "Müssen Schülerinnen und Schüler zahlen?"}], "heading": "Bevor du wählst"}'),
  ('plans', '00ef36d70c168eaad3b230d0d9853b2e', '{"heading": "Teste jetzt alle Funktionen", "button_label": "Kostenlos Mitglied werden"}'),
  ('plans', '1cea01b29edfcfa155ffddeebb23f267', '{"title": "Kostenlos, Pro und Premium", "description": "Vergleiche Kostenlos, Pro und Premium. Lesen und Schreiben bleiben kostenlos. Pro und Premium kommen bald. In der Testphase haben alle Mitglieder Premium."}'),
  ('plays', '76c0ce1603e143d16fb729000efb3251', '{"intro": "Gib einen Namen ein, drück Enter und schreib den Text.", "title": "Schreib ein Theaterstück online. Das Layout macht sich von selbst.", "button_label": "Kostenlos Mitglied werden", "member_button_label": "Geschichte beginnen"}'),
  ('plays', 'c9cd444b9efba1cb63928d5c2ad95569', '{"scene": "(Ein Aufzugsschacht. Zwei Taschenlampen.)\nMARA: Warst du das?\nTEO: Das wollte ich dich gerade fragen.\n(Der Aufzug bleibt auf halber Strecke stehen.)\nMARA: Und wer singt dann?", "heading": "Probier das Layout für Theaterstücke aus", "typed_label": "Getippt oder eingefügt", "readers_label": "So sehen es Lesende"}'),
  ('plays', '9498158446b6fc6da75837d9dc014c67', '{"body": "Ändere den Namen in der Besetzung, und der Text der offenen Szene ändert sich mit.", "name": "Mara", "scene": "Mara: Warst du das?\nTeo: Das wollte ich dich gerade fragen.\n(Der Aufzug bleibt auf halber Strecke stehen.)\nMara: Und wer singt dann?", "heading": "Den Namen einer Figur nur einmal ändern", "field_label": "Name in der Besetzung"}'),
  ('plays', '381f0ef44ce88b17e94bde8c74787059', '{"cards": "Eine Besetzung | Bis zu 60 Figuren, jede mit einer kurzen Zeile dazu. | list | Mara, zählt alles ; Teo, flüstert nie\nNamen schreiben sich selbst | Tipp einen Buchstaben und wähle aus der Besetzung. | pick | M ; Mara ; Frau Dobre\nRegieanweisungen | Beginne mit einer Klammer. Der Text wird kursiv. | direction | (Licht aus.)\nEin Plan in Akten | Der Story Atlas merkt sich die Akte und wer in welcher Szene auftritt. | list | Akt 1, drei Szenen ; Akt 2, zwei Szenen", "heading": "Ein Layout, das für die Bühne gemacht ist"}'),
  ('plays', 'e68ea4cb46a4c9500d65778159ab6881', '{"entries": [{"body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse. Das Mindestalter ist je nach Land verschieden.", "title": "Kostenlos Mitglied werden"}, {"body": "Der Editor öffnet sich im Layout für die Bühne.", "title": "Theaterstücke wählen"}, {"body": "Zwei Personen und ein Problem genügen.", "title": "Die erste Szene schreiben"}], "heading": "In 3 Schritten loslegen"}'),
  ('plays', '34eecf270e0d12ec8dff17af210357de', '{"items": [{"answer": "Ja. Wenn jede Zeile mit einem Namen und einem Doppelpunkt beginnt, landen Namen und Text an der richtigen Stelle.", "question": "Kann ich ein fertiges Stück einfügen?"}, {"answer": "Ja. In der Bibliothek stehen klassische Stücke, die du ohne Konto lesen kannst.", "question": "Kann ich hier auch Theaterstücke lesen?"}, {"answer": "Noch nicht. An einem Stück schreibt eine Person.", "question": "Können zwei Personen zusammen daran schreiben?"}, {"answer": "Nein. Das Layout ist für die Bühne gemacht.", "question": "Geht das auch für Drehbücher?"}], "heading": "Bevor sich der Vorhang hebt"}'),
  ('plays', '1a45bbe7e35f461591d311818626ee83', '{"links": "Schreiben | Jedes Layout in einem Editor | /c/write\nStory Atlas | Besetzung und Handlung planen | /c/story-atlas", "heading": "Mehr zum Ausprobieren"}'),
  ('plays', 'abd758202d65bc7f6aa7ab27af563aaf', '{"body": "", "heading": "Schreib die erste Szene", "second_label": "Ein klassisches Stück lesen"}'),
  ('plays', '053a1af07d24fa659c8c216c5395235a', '{"title": "Theaterstück online schreiben, mit fertigem Layout", "description": "Schreib ein Theaterstück online. Gib einen Namen ein, drück Enter und schreib den Text. Besetzung und Layout sind schon da, kostenlos."}'),
  ('read', 'b6094e094dfe4d9f666a2684681deef4', '{"intro": "Hör auf, wo du willst. Lies morgen genau bei dieser Zeile weiter.", "title": "Geschichten online lesen, kostenlos. Für den Hinweg und den Heimweg.", "button_label": "Jetzt lesen"}'),
  ('read', '8dc145528c5ff9fdafd107f9e1a0eb14', '{"note": "Tippe auf eine Zeile, um das Lesezeichen zu verschieben.", "heading": "Die Verwandlung", "link_label": "Kapitel 1 lesen", "chapter_path": "/s/die-verwandlung-0a8gs1/dg6ozn77", "passage_lines": "Als Gregor Samsa eines Morgens aus unruhigen Träumen erwachte,\nfand er sich in seinem Bett zu einem ungeheueren Ungeziefer verwandelt.\nEr lag auf seinem panzerartig harten Rücken und sah, wenn er den Kopf ein wenig hob, seinen gewölbten, braunen, von bogenförmigen Versteifungen geteilten Bauch,\nauf dessen Höhe sich die Bettdecke, zum gänzlichen Niedergleiten bereit, kaum noch erhalten konnte.\n»Was ist mit mir geschehen?« dachte er."}'),
  ('read', 'bc38d9427f31deeb94940aa31698632f', '{"heading": "Beliebte Geschichten diese Woche"}'),
  ('read', 'fcf86d1ed0cf04e234e96567fee1a867', '{"body": "{{classicsCount}} Klassiker, und bei jedem steht die Quelle. Du brauchst kein Konto.", "heading": "Kostenlose Klassiker in der Sprache, in der sie geschrieben wurden", "link_label": "Klassiker entdecken", "classic_lines": "de | Deutsch | Als Gregor Samsa eines Morgens aus unruhigen Träumen erwachte, fand er sich in seinem Bett zu einem ungeheueren Ungeziefer verwandelt. | Die Verwandlung, Franz Kafka\nen | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nit | Italiano | C’era una volta…. — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi"}'),
  ('read', 'd5d4ba445f379a9316437d3e6de66440', '{"cards": "Das nächste Kapitel findet dich | Folge einer Geschichte und bekomm eine Benachrichtigung zu jedem neuen Kapitel. | message | Kapitel 2 ist da ; Der Chor im Salzbergwerk | pink\nSuch dir eine Stimmung aus | Suche nach Stimmung, Genre, Sprache oder Länge. | tags | Wohltuend ; Traurig ; Gruselig ; Düster ; Hoffnungsvoll ; Gemütlich ; Lustig ; Romantisch ; Spannend | green\nBücher ins Regal stellen | Gib dem Regal einen Namen, füll es und teile es oder behalte es für dich. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nNachtmodus nach Uhrzeit | Zwischen zwei Uhrzeiten, die du wählst, haben Kapitel einen schwarzen Hintergrund. | clock | 22:00 ; bis 07:00 | sky", "heading": "Gemacht für kurze Fahrten"}'),
  ('read', '9c2a87245cac140e2a0429ee4cb6400d', '{"heading": "Abgeschlossene Geschichten"}'),
  ('read', '6261b94147199c22a73a42778b054877', '{"items": [{"answer": "Ja. Klassiker kannst du ohne Konto ganz lesen. Bei anderen Geschichten siehst du den Anfang jedes Kapitels, und mit einem kostenlosen Konto liest du den Rest.", "question": "Kann ich ohne Konto lesen?"}, {"answer": "Ja. Jeden Klassiker und jede Geschichte auf {{productName}} kannst du kostenlos lesen.", "question": "Sind die Klassiker kostenlos?"}, {"answer": "Ja, im Browser des Handys. Das Konto merkt sich die Zeile auf jedem Gerät.", "question": "Kann ich auf dem Handy lesen?"}, {"answer": "Nein, {{productName}} zeigt zurzeit keine Anzeigen. Falls Anzeigen zurückkommen, sind sie nie personalisiert und stehen nie in einer Geschichte.", "question": "Gibt es Anzeigen?"}, {"answer": "Eine Geschichte, deren Altersfreigabe über dem Alter des Mitglieds liegt, ist für dieses Konto nicht zu sehen. Alle, die lesen, können ein Kapitel melden, und ein Mensch liest jede Meldung.", "question": "Wie schützt {{productName}} jüngere Lesende?"}], "heading": "Bevor du anfängst"}'),
  ('read', '35277dbca207bbddad59a84cdcc9a971', '{"links": "Gemeinsam | Was andere zu einer Zeile sagen | /c/together\nBuchclubs | Ein Buch in der Gruppe lesen | /c/book-clubs", "heading": "Mehr zum Ausprobieren"}'),
  ('read', '6fd3017ca2e2f0de0060a797f4888d44', '{"body": "Für Klassiker brauchst du kein Konto. Werde Mitglied, um Geschichten zu folgen.", "heading": "Such dir etwas für die Fahrt morgen", "second_label": "Kostenlos Mitglied werden"}'),
  ('read', '6e35a630f934b65d54dbfefcd566b29e', '{"title": "Geschichten und kostenlose Klassiker online lesen", "description": "Lies Geschichten und kostenlose Klassiker online, Kapitel für Kapitel. Mit einem kostenlosen Konto liest du dort weiter, wo du aufgehört hast."}'),
  ('story-atlas', '01d289aa31bd35e9ca414f18738a1e57', '{"intro": "Im Story Atlas liegt der Plan neben den Kapiteln: wer die Figuren sind, wie sie zusammenhängen und was wann passiert.", "title": "Plane Figuren, Orte und Handlung", "button_label": "Kostenlos Mitglied werden", "member_button_label": "Story Atlas öffnen"}'),
  ('story-atlas', 'ff353104f80b99b83a260b570792d74c', '{"ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Frau Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Frau Dobre\nFrau Dobre | custom | Ilie Pavel | weiß Bescheid über", "areas": "Figuren | 10\nBeziehungen | 11\nWelt der Geschichte | 11\nHandlung | 16\nIdeen | 6", "people": "Ana Pavel | Großmutter\nIon Pavel | früher Bergmann\nIlie Pavel | die fünfzehnte Stimme\nMihai Rus | Busfahrer\nElena Rus | Krankenschwester\nMara Rus | Hauptfigur | protagonist\nTeo Stan | bester Freund\nBianca Ene | Halsbonbons\nFrau Dobre | Chorleiterin\nCorina Lup | erster Sopran", "heading": "Story Atlas: Der Chor im Salzbergwerk", "cast_lines": "Mara Rus | Zählt alles, singt Alt\nTeo Stan | Bester Freund, flüstert nie\nFrau Dobre | Leitet den Chor, führt das Namensbuch\nIlie Pavel | Die fünfzehnte Stimme\nElena Rus | Maras Mutter, Krankenschwester", "entry_text": "Die Luft hat das ganze Jahr zwölf Grad. Geräusche tragen weit: Ein Ton, den man an der hinteren Wand singt, kommt fast drei Sekunden später zurück. So hört Mara die fünfzehnte Stimme zum ersten Mal.", "idea_lines": "question | Mara Rus | Verzählt sich Mara jemals?\nidea | das Salzbergwerk | Das Echo ist kürzer, wenn Ilie im Saal ist.\ntodo | der Aufzug | Den Fahrplan des Aufzugs von 1974 nachsehen.\ndecision | Frau Dobre | Frau Dobre wusste es. In Kapitel 15 verraten. | done", "sheet_role": "Hauptfigur · erzählt 10 Kapitel", "rules_label": "Regeln, die gelten", "sheet_lines": "appearance | Klein, mit einem grünen Schal, den sie unter der Erde nie ablegt.\nvoice | Zählt leise vor sich hin. Klopft im Aufzug zweimal ans Geländer.\nwants | Beweisen, dass es das fünfzehnte Kind wirklich gibt.\nsecrets | Sie hat in Kapitel 9 eine Seite aus dem Namensbuch genommen.", "world_names": "Das Salzbergwerk\nDer Chorsaal\nDer Aufzug\nDer Donnerstagschor\nDie Flut von 1974\nDie fünfzehnte Stimme: Regeln", "world_rules": "In den Aufzug passen acht Kinder, also fährt er zweimal.\nUnterhalb der Kasse haben Handys keinen Empfang.", "act_chapters": "Akt 1 · Fünfzehn | 1 | Fünfzehn | Mara Rus | 2400 | published\nAkt 1 · Fünfzehn | 2 | Der Junge im grauen Pullover | Mara Rus | 1980 | published\nAkt 1 · Fünfzehn | 3 | Mara fragt herum | Mara Rus | 2500 | published\nAkt 2 · Die Suche | 6 | Die Fotos der Touristen | Mara Rus | 2200 | published\nAkt 2 · Die Suche | 8 | Der Aufzug bleibt stehen | Frau Dobre | 2520 | published\nAkt 3 · Der fünfzehnte Name | 14 | Das Namensbuch | Mara Rus | 1840 | published\nAkt 3 · Der fünfzehnte Name | 16 | Frühling | Mara Rus | 240 | draft"}'),
  ('story-atlas', 'db6ce08d42ca7cdbacaa30fbbf97886e', '{"body": "Der Plan bleibt privat, bis du einen Bereich für Lesende freigibst. Dann ist jede Figur ab dem Kapitel zu sehen, das du wählst.", "title": "Freigegeben für Lesende", "heading": "Den Plan zeigen, ohne zu viel zu verraten", "story_name": "Der Chor im Salzbergwerk", "shared_cast": "Mara Rus | Zählt alles, singt Alt | 1\nTeo Stan | Bester Freund, flüstert nie | 1\nElena Rus | Maras Mutter, Krankenschwester | 3\nFrau Dobre | Leitet den Chor, führt das Namensbuch | 9", "reached_label": "Gelesen bis:"}'),
  ('story-atlas', '1e8a6a61e396b952d9d211ecbfa9d9e3', '{"cards": "Einen Namen mit seiner Seite verlinken | Setz einen Namen in doppelte eckige Klammern, und er wird zum Link. | link | Verzählt sich [[Mara Rus]] jemals? ; Getippt als [[Mara Rus]] | pink\nDen ganzen Plan durchsuchen | Figuren, Orte, Kapitel, Szenen und Notizen. | search | aufzug ; Der Aufzug ; Welt der Geschichte ; Der Aufzug bleibt stehen ; Kapitel 8 | green\nEin Atlas für eine ganze Reihe | Die Bände teilen sich Figuren und Orte. | series | Band 1 ; Band 2 ; Band 3 | yellow\nAls PDF mitnehmen | Wähle aus, was du herunterladen willst. | checks | Figuren ; Welt der Geschichte ; Handlung ; Ideen | sky", "heading": "Figuren, Orte und Handlung hängen zusammen"}'),
  ('story-atlas', 'eb3e3035c620a3918f3f65bf9051b570', '{"entries": [{"body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse. Das Mindestalter ist je nach Land verschieden.", "title": "Kostenlos Mitglied werden"}, {"body": "Der Atlas ist dann auch schon da.", "title": "Der Geschichte einen Titel geben"}, {"body": "Ein Name genügt. Der Rest kann warten.", "title": "Die erste Figur anlegen"}], "heading": "In 3 Schritten loslegen"}'),
  ('story-atlas', 'b4e7138165c2b745017aca19e0d98c08', '{"note": "[So funktioniert der Story Atlas](/help/how-to-story-atlas)", "items": [{"answer": "Gib jeder im Story Atlas eine eigene Seite mit Aussehen, Stimme, Wünschen und Geheimnissen. Die Karte der Beziehungen und der Stammbaum zeigen, wie sie zusammenhängen.", "question": "Wie behalte ich meine Figuren im Blick?"}, {"answer": "Nur die Bereiche, die du für Lesende freigibst, und nur bis zu dem Kapitel, das sie erreicht haben. Eine einzelne Figur oder ein Ort kann privat bleiben.", "question": "Können Lesende den Plan sehen?"}, {"answer": "Ja. Bis die Tarife starten, nutzt jedes Mitglied den ganzen Atlas kostenlos.", "question": "Ist der Story Atlas kostenlos?"}], "heading": "Bevor du mit dem Planen anfängst"}'),
  ('story-atlas', '8149c90cbddc9333360f31c097bf8ec0', '{"links": "Schreiben | Den Editor ausprobieren | /c/write\nSchreibratgeber | Wie du eine Figur entwickelst | /guides", "heading": "Mehr zum Ausprobieren"}'),
  ('story-atlas', '23748e63da1cb1c2d2fdb7c56ce6c6bc', '{"body": "", "heading": "Beginne mit einem einzigen Namen", "second_label": "Einen fertigen Atlas ansehen"}'),
  ('story-atlas', '4c437d2c02fd6afe4f941a5f5bbe212e', '{"title": "Geschichte planen im Story Atlas", "description": "Plane eine Geschichte an einem Ort: Figuren, Beziehungen, Orte, Handlung und Ideen. Der Plan bleibt privat, bis du einen Bereich für Lesende freigibst."}'),
  ('teachers', '448573fe4a17642e82ac55cf8555a07e', '{"intro": "Die Klasse schreibt, liest und kommentiert die Zeilen der anderen. Nur die Klasse kommt hinein.", "title": "Kreatives Schreiben für Schulen, in einem privaten Raum", "button_label": "Einen Klassenraum eröffnen"}'),
  ('teachers', 'a7b23cd4ef24e6a8cb1ded0d93c0a6c1', '{"heading": "Kreatives Schreiben", "task_due": "Abgabe Freitag, 23:59 Uhr", "room_meta": "Privat · 24 Lernende", "task_title": "Eine Gruselgeschichte in 500 Wörtern", "student_lines": "Romy Moos | Am Dienstag abgegeben\nTinte & Efeu | Entwurf, 640 Wörter\nTeo Vale | Am Montag abgegeben", "task_reminder": "Erinnerung am Donnerstag"}'),
  ('teachers', '996ab10fab16736daba731ed91e39f28', '{"entries": [{"body": "Eröffne einen Klassenraum und gib den Code weiter. Damit tritt die Klasse bei.", "title": "Den Raum einrichten"}, {"body": "Eine Aufgabe, ein Abgabetermin und eine Erinnerung am Tag davor.", "title": "Die erste Aufgabe stellen"}, {"body": "Die Lernenden kommentieren eine Zeile von jemandem aus der Klasse und vergeben Klassenpunkte. Keine Ranglisten.", "title": "Feedback geben"}, {"body": "Für alle, die fertig geworden sind, oder nach einem Wettbewerb in der Klasse.", "title": "Urkunden drucken"}], "heading": "Schreibaufgaben für die ersten vier Wochen"}'),
  ('teachers', '777258fc8e04052c341ead978ef62caa', '{"body": "Alle in der Klasse haben 10 Punkte pro Woche und geben einem Kapitel von jemand anderem 1 bis 3 davon. Wer es geschrieben hat, sieht die Punkte und den Kommentar, aber nie, von wem sie kommen. Die Lehrkraft schaltet die Punkte ein.", "heading": "Klassenpunkte für Texte, die auffallen", "point_lines": "Das Haus mit der Nummer 0 | Romy Moos | 2\nEin höfliches Gespenst | Teo Vale | 1\nHausaufgaben um Mitternacht | Tinte & Efeu | 0"}'),
  ('teachers', '18e07a03303082afcf03349e19bd5e81', '{"body": "Wähle eine Farbe, ein Muster und das Siegel: unsere Katze oder das Schullogo. Auf der Urkunde steht das Pseudonym. Die Lehrkraft kann für den Ausdruck echte Namen eintippen, und {{productName}} speichert sie nie.", "heading": "Urkunden im Stil der Schule", "class_name": "Kreatives Schreiben", "person_name": "Romy Moos", "teacher_name": "Katrin Eck", "programme_name": "dem Gruselgeschichten-Wettbewerb"}'),
  ('teachers', 'ac2d2481e7d95ada318aafd5ea93a2b4', '{"entries": [{"body": "Pro Schule. Schreibt uns, und ihr bekommt ein Angebot.", "title": "Preis"}, {"body": "Keine echten Namen. Wir speichern einen Benutzernamen, eine E-Mail-Adresse und ein Geburtsdatum, in der EU, in Irland.", "title": "Daten der Lernenden"}, {"body": "Keine in Klassenräumen.", "title": "Anzeigen"}, {"body": "Alle Lernenden geben ein Geburtsdatum an. Wo das Gesetz es verlangt, stimmt ein Elternteil zu.", "title": "Alter und Einwilligung"}, {"body": "Offen für Schulen weltweit.", "title": "Länder"}], "heading": "Was die Schulleitung zuerst fragt"}'),
  ('teachers', '2b684333fbf6f26ad83cd623a3f88b8a', '{"items": [{"answer": "Die Lehrkraft und die Lernenden dieser Klasse. Unser Moderationsteam kann es öffnen, um eine Meldung zu bearbeiten. Suchmaschinen können es nicht.", "question": "Wer kann sehen, was die Klasse schreibt?"}, {"answer": "Mit dem Klassencode oder dem Link von der Lehrkraft. Die Lehrkraft kann jederzeit einen neuen Code erstellen, dann funktioniert der alte nicht mehr.", "question": "Wie treten die Lernenden einer Klasse bei?"}, {"answer": "Nein. Jede Schule, staatlich oder privat, zahlt eine Lizenz für Klassenräume. Die Lizenz hält Anzeigen aus der Klasse heraus. Die Daten der Lernenden werden nie verkauft.", "question": "Ist es für Schulen kostenlos?"}], "heading": "Vor der ersten Stunde"}'),
  ('teachers', '936264540ba9835e2e31264b502a4658', '{"links": "Schreiben | Der Editor, mit dem die Klasse schreibt | /c/write\nTheaterstücke | Ein Stück für die Theater-AG | /c/plays", "heading": "Mehr zum Ausprobieren"}'),
  ('teachers', '440b00a382347de47cf0dd2434c23525', '{"body": "Nennt uns die Schule und die Anzahl der Klassen.", "heading": "Einen Klassenraum eröffnen", "button_label": "Schreibt uns"}'),
  ('teachers', 'db6ce06d1f00bc84a23e833aec09977c', '{"title": "Kreatives Schreiben für Klassen, im privaten Raum", "description": "Ein privater Schreibraum für jede Klasse: Aufgaben mit Abgabetermin, Wettbewerbe ohne Ranglisten und Urkunden. Keine Anzeigen im Klassenraum."}'),
  ('together', 'fdcc4ec694a35f8e34bd548ddb7e2f7c', '{"intro": "Tippe auf eine Zeile und lies, was andere dazu gesagt haben.", "title": "Eine Schreib-Community, die über Geschichten redet, Zeile für Zeile", "button_label": "Kostenlos Mitglied werden", "member_button_label": "Foren ansehen"}'),
  ('together', '86d34f7211775db117804c712415bbc3', '{"note": "Hier gibt es noch keinen Kommentar.", "heading": "Der Chor im Salzbergwerk, Kapitel 1", "talk_lines": "# Mara zählte die Stimmen noch einmal.\n@bookfox | Sie zählt, wenn sie Angst hat. Schönes Detail.\n> @inkwolf · schreibt die Geschichte | Das hat sie von ihrer Großmutter.\n# Vierzehn.\n# Dann, von ganz unten im Bergwerk, noch eine. | open\n@teo_ink | Das habe ich zweimal gelesen.\n@bookfox | Ist es Ilie? Bitte sag, dass es Ilie ist.\n> @inkwolf · schreibt die Geschichte | Das verrät Kapitel 3.\n# Niemand drehte sich um.\n@teo_ink | Vier Wörter, und ich musste die Teekanne abstellen."}'),
  ('together', 'a07bff484dc9d4c704a1bb5a2d0395aa', '{"body": "Die Foren sind für alle offen. Ein Raum ist der eigene Platz einer Gruppe, mit eigenen Regeln.", "heading": "Foren und Räume zum Schreiben", "left_link": "Foren ansehen | /forums", "left_intro": "Darüber kannst du zum Beispiel reden:", "left_lines": "Tausche: zwei Kapitel gegen zwei Kapitel | Feedback\nEin Bösewicht, der glaubt, im Recht zu sein | Schreibtipps\nWas liest du auf dem Weg zur Arbeit? | Lesen", "left_title": "In den Foren mitreden", "right_link": "So funktionieren Räume | /spaces", "right_intro": "In einem Raum kann es gehen um:", "right_lines": "Eine Geschichte | Alle lesen mit, Kapitel für Kapitel\nEin Genre | Fantasy, Krimi, Liebesbriefe\nEine Gewohnheit | Jeden Dienstag ein Gedicht", "right_title": "Einen Raum eröffnen"}'),
  ('together', '2f2fc85d88988dfcb520423fa5b6bbb4', '{"cards": "Zu einer einzelnen Zeile | Kommentare stehen genau bei den Worten, um die es geht, nicht nur am Ende. | message | „… noch eine.“ ; 3 Kommentare | yellow\nNachrichten, wie du sie willst | Dir schreiben können alle, Menschen, denen du folgst, oder niemand. | tags | Alle ; Menschen, denen ich folge ; Niemand | sky\nEine Person blockieren | Wer blockiert ist, kann weder kommentieren noch dir schreiben. | lock | Blockiert | green\nEin Mensch liest jede Meldung | Zum Melden brauchst du kein Konto. | flag | Melden | pink", "heading": "Feedback, das dem nächsten Kapitel hilft"}'),
  ('together', '3288801fd5fb52eabe434202f1146dec', '{"entries": [{"body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse. Das Mindestalter ist je nach Land verschieden.", "title": "Kostenlos Mitglied werden"}, {"body": "Eine Geschichte, ein Forum oder einen Raum.", "title": "Einen Ort aussuchen"}, {"body": "Eine Zeile zu einer Zeile genügt.", "title": "Den ersten Kommentar schreiben"}], "heading": "In 3 Schritten dabei"}'),
  ('together', 'be350e58a63bcb9d14ced090743d3340', '{"items": [{"answer": "Bei den Zeilen eines veröffentlichten Kapitels und in den Foren, wo Schreibende Kapitel tauschen.", "question": "Wo bekomme ich Feedback zu meinen Texten?"}, {"answer": "Alle, die ein Konto haben und die Geschichte öffnen können. Wer sie schreibt, kann Kommentare ausschalten.", "question": "Wer kann eine Geschichte kommentieren?"}, {"answer": "Du bestimmst, wer dir schreiben darf: alle, Menschen, denen du folgst, oder niemand. Erwachsene können unter 16-Jährigen nie schreiben. Mit 16 und 17 sind Nachrichten von Erwachsenen ausgeschaltet, bis du sie einschaltest.", "question": "Wer darf mir schreiben?"}, {"answer": "Unser Team, zusammen mit der Moderation jedes Raums. Ein Mensch liest jede Meldung. Keine Maschine filtert, was Menschen schreiben.", "question": "Wer moderiert?"}], "heading": "Bevor du mitredest"}'),
  ('together', 'a49854b9dcaf1262df079067be809542', '{"links": "Buchclubs | Eine Gruppe gründen | /c/book-clubs\nSchreiben | Ein erstes Kapitel veröffentlichen | /c/write", "heading": "Mehr zum Ausprobieren"}'),
  ('together', '78f59bded7ade4a8a94ec586f4f1ef48', '{"body": "Beginne mit der Zeile, die dir nicht aus dem Kopf geht.", "heading": "Rede mit", "second_label": "Foren ansehen"}'),
  ('together', '016993b376d3d3340b6ecc448c560b5c', '{"title": "Schreib-Community im Netz mit Feedback zum Text", "description": "Werde Teil einer Schreib-Community. Kommentiere eine einzelne Zeile, hol dir Feedback in Foren und eröffne einen Raum. Ein Mensch liest jede Meldung."}'),
  ('write', '7b63487bb9538c0911e90ee4a7feedfa', '{"note": "Schreib einfach etwas. Gespeichert wird erst, wenn du Mitglied wirst.", "intro": "Finde Menschen, die sie lesen wollen. Sie folgen der Geschichte und kommentieren die Zeilen, die ihnen gefallen.", "title": "Schreib Geschichten online, Kapitel für Kapitel", "button_label": "Kostenlos Mitglied werden", "member_button_label": "Geschichte beginnen"}'),
  ('write', '414cbbb134c649081e64c97c6f193ab3', '{"body": "", "heading": "Probier den Editor aus", "button_label": "Text behalten: Mitglied werden"}'),
  ('write', '27cd1cf7cb2e4f9c02c0c5efbbabd8c0', '{"body": "Ein Absatz, drei Schritte.", "note": "Im Bus gleich zweimal gelesen.", "heading": "Von der Notiz-App zum ersten Kapitel", "note_by": "@bookfox", "passage": "Mara zählte die Stimmen noch einmal. Vierzehn. Dann, von ganz unten im Bergwerk, noch eine.", "highlight": "Dann, von ganz unten im Bergwerk, noch eine.", "notes_meta": "Notizen · 23:14", "notes_label": "In der Notiz-App", "editor_label": "Im Editor", "editor_title": "Fünfzehn", "published_label": "Veröffentlicht, mit einem Kommentar", "published_title": "Der Chor im Salzbergwerk · Kapitel 1"}'),
  ('write', '06c2fea64a21e875aed232697a09422d', '{"body": "Im Story Atlas liegen Figuren, Orte, Handlung und Ideen direkt neben den Kapiteln. Alles bleibt privat, bis du einen Bereich für Lesende freigibst.", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Frau Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Frau Dobre\nFrau Dobre | custom | Ilie Pavel | weiß Bescheid über", "areas": "Figuren | 10\nBeziehungen | 11\nWelt der Geschichte | 11\nHandlung | 16\nIdeen | 6", "people": "Ana Pavel | Großmutter\nIon Pavel | früher Bergmann\nIlie Pavel | die fünfzehnte Stimme\nMihai Rus | Busfahrer\nElena Rus | Krankenschwester\nMara Rus | Hauptfigur | protagonist\nTeo Stan | bester Freund\nBianca Ene | Halsbonbons\nFrau Dobre | Chorleiterin\nCorina Lup | erster Sopran", "heading": "Behalte jede Figur im Blick", "link_label": "Story Atlas ansehen"}'),
  ('write', 'd8fa00db9f9d2cea301092a3aa8fd452', '{"cards": "Jede Geschichte in einem Profil | Unter einem Pseudonym. Entwürfe bleiben privat. | cover | Der Chor im Salzbergwerk | sky\nLesende, die wiederkommen | Wer dir folgt, bekommt jedes neue Kapitel. | message | Kapitel 2 ist da ; Der Chor im Salzbergwerk | pink\nNichts geht verloren | Alles wird beim Tippen gespeichert, auf jedem Gerät. | devices | Gespeichert ; Gespeichert ; Gespeichert | green\nAlle Rechte bleiben bei dir | Kein Verkauf. Kein KI-Training. | byline | Geschrieben von ; dir | yellow", "heading": "Das hast du ab dem ersten Kapitel"}'),
  ('write', '6a111fcba22b84bc34da5b720155a821', '{"entries": [{"body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse. Das Mindestalter ist je nach Land verschieden.", "title": "Kostenlos Mitglied werden"}, {"body": "Ein Cover entsteht von selbst.", "title": "Der Geschichte einen Titel geben"}, {"body": "Heute veröffentlichen oder privat lassen.", "title": "Kapitel 1 schreiben"}], "heading": "In 3 Schritten loslegen"}'),
  ('write', 'b9d268e2bcc5e79b38a38adc80d96528', '{"items": [{"answer": "Ja, Schreiben ist auf {{productName}} kostenlos. Bis die Tarife starten, bekommt jedes Mitglied auch Premium kostenlos. [Tarife ansehen](/c/plans)", "question": "Ist Schreiben kostenlos?"}, {"answer": "Die Geschichte gehört der Person, die sie schreibt. {{productName}} darf sie nur zeigen, und nur, bis diese Person sie löscht. [Nutzungsbedingungen](/legal/terms)", "question": "Wem gehört die Geschichte?"}, {"answer": "Alle, die alt genug für die Altersfreigabe der Geschichte sind. Ohne Konto ist der Anfang jedes Kapitels zu sehen. Geschichten für Erwachsene sind für Mitglieder unter 18 gesperrt.", "question": "Wer kann sie lesen?"}], "heading": "Bevor du anfängst"}'),
  ('write', '91ea9119062446186e4e991d5111caa3', '{"links": "Story Atlas | Figuren und Orte im Blick behalten | /c/story-atlas\nTheaterstücke | Eine Szene tippen, das Layout kommt von selbst | /c/plays\nKochbücher | Rezepte und Anleitungen, Schritt für Schritt | /c/cookbooks", "heading": "Mehr zum Ausprobieren"}'),
  ('write', 'dd9967688a30200231a7fcd1a262559d', '{"body": "", "heading": "Veröffentliche Kapitel 1", "second_label": "Schreibratgeber lesen"}'),
  ('write', 'fe0b73c58f20dabac81ad0248a3b414d', '{"title": "Geschichten online schreiben und veröffentlichen", "description": "Schreib Geschichten, Gedichte und Essays online, kostenlos, Kapitel für Kapitel. Alles wird beim Tippen gespeichert. Der Story Atlas merkt sich die Figuren."}'),
  ('plans', 'ac36421a8a201dd3ad4ff3d9dfc559bd', '{"intro": "Kostenlos bleibt kostenlos. Premium ist im Moment für alle offen. Werde bis zum 31. Januar 2027 Mitglied: Pro für 12 Monate kostenlos.", "title": "Kostenlos, Pro und Premium.", "button_label": "Kostenlos Mitglied werden", "title_accent": "Pro und Premium kommen bald.", "member_button_label": "Zurück zum Lesen"}'),
  ('plans', '724edb495ea8e451ea521041f69477f6', '{"items": [{"answer": "Die Preise stehen noch nicht fest, und niemand zahlt jetzt. {{productName}} veröffentlicht die Preise, bevor ein Tarif startet.", "question": "Was werden Pro und Premium kosten?"}, {"answer": "Jedes Mitglied bleibt bei Kostenlos oder wählt einen Tarif. Wer bis zum 31. Januar 2027 Mitglied wird, bekommt Pro 12 Monate kostenlos, mit einem Einladungslink 24 Monate.", "question": "Was passiert, wenn die Testphase endet?"}, {"answer": "Nein. Lernende an einer Schule mit Klassenraum bekommen Premium kostenlos.", "question": "Müssen Schülerinnen und Schüler zahlen?"}], "heading": "Bevor du wählst"}');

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
             else blocks.block || jsonb_build_object('de', translated.words) end
        order by blocks.place)
      from jsonb_array_elements(versions.content -> 'blocks') with ordinality as blocks (block, place)
      left join landing_words as translated on translated.page_slug = pages.slug
        and translated.english_md5 = md5((blocks.block -> 'en')::text)))
    || case when search_words.words is null then '{}'::jsonb
            else jsonb_build_object('search',
              versions.content -> 'search' || jsonb_build_object('de', search_words.words)) end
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
