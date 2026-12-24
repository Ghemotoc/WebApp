/*
 * Migration: the Italian words of Help, its questions, the home page, the tags, genres, moods and forums, and
 * the help numbers for Italy (story S1-E18-11; Robert, 23 Dec 2026, 06:45 UTC: Italian is one of
 * the site's languages; 24 Dec 2026, 01:44 UTC: "as soon as possible").
 *
 * Why a migration: website page text, names and help numbers live in the database, never in the
 * locale files (CLAUDE.md rule 4). The interface texts and emails are in src/locales/it/, and the five
 * legal pages are in the next migration.
 * Nothing opens here: Italian stays closed. No page, sitemap or language menu offers it until an admin
 * opens it, and admin_set_language_status() refuses that while a check is missing (S1-E18-04). The one
 * thing people see at once is the help numbers, on the safety pages of a reader in Italy.
 * What it does:
 *   1. genres.names, moods.names and tag_names get the Italian names.
 *   2. The emergency number, helplines and reporting page for Italy (SAFETY thread, checked
 *      24 Dec 2026).
 *   3. 33 Help pages, eleven questions, the home page and the top lines of the Guides page and its six
 *      areas in Italian, one shared version each. The guides themselves come later (S1-E18-17).
 *   4. The forums' names, descriptions and posting hints.
 *   5. The offer banner's line in Italian, for the same days as the English one.
 * Words by the LANGUAGES thread, checked by LEGAL and SAFETY. Generated from their files with the
 * same lines, links and bold names as the English pages; do not edit the texts by hand.
 * What stays: a name, page or number that is there already. Running the file twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * website_content(), promotion_line_now(), safety_contacts_for() and the lists of genres, moods and
 * tags. Guarded by supabase/tests/database/676-italian-content.test.sql.
 */

/* ---------- 1. Names ---------- */

-- Genres: the name joins the other languages in the "names" column, by the genre's key.
update public.genres
set names = genres.names || jsonb_build_object('it', given.name)
from (values
  ('literary_fiction', 'Narrativa letteraria'),
  ('contemporary_fiction', 'Narrativa contemporanea'),
  ('historical_fiction', 'Romanzo storico'),
  ('family_saga', 'Saga familiare'),
  ('coming_of_age', 'Romanzo di formazione'),
  ('womens_fiction', 'Narrativa al femminile'),
  ('psychological_fiction', 'Narrativa psicologica'),
  ('philosophical_fiction', 'Narrativa filosofica'),
  ('political_fiction', 'Narrativa politica'),
  ('biographical_fiction', 'Biografia romanzata'),
  ('religious_fiction', 'Narrativa religiosa e spirituale'),
  ('lgbtq_fiction', 'Narrativa LGBTQ+'),
  ('war_fiction', 'Storie di guerra e militari'),
  ('westerns', 'Western'),
  ('sea_stories', 'Storie di mare'),
  ('action_adventure', 'Azione e avventura'),
  ('humorous_fiction', 'Narrativa umoristica'),
  ('satire', 'Satira'),
  ('absurdist_fiction', 'Narrativa dell’assurdo'),
  ('experimental_fiction', 'Narrativa sperimentale'),
  ('magical_realism', 'Realismo magico'),
  ('short_stories', 'Racconti'),
  ('flash_fiction', 'Microracconti'),
  ('novellas', 'Romanzi brevi'),
  ('epistolary_fiction', 'Romanzo epistolare'),
  ('folklore', 'Folclore e leggende'),
  ('myth_retellings', 'Miti rivisitati'),
  ('fables', 'Favole'),
  ('holiday_stories', 'Storie per le feste'),
  ('crime', 'Crimine'),
  ('mystery', 'Giallo'),
  ('detective_fiction', 'Romanzo investigativo'),
  ('cosy_mystery', 'Giallo cozy'),
  ('police_procedural', 'Poliziesco'),
  ('historical_mystery', 'Giallo storico'),
  ('noir', 'Noir'),
  ('heist', 'Storie di grandi colpi'),
  ('thriller', 'Thriller'),
  ('psychological_thriller', 'Thriller psicologico'),
  ('domestic_thriller', 'Thriller domestico'),
  ('legal_thriller', 'Thriller giudiziario'),
  ('political_thriller', 'Thriller politico'),
  ('medical_thriller', 'Thriller medico'),
  ('techno_thriller', 'Techno-thriller'),
  ('espionage', 'Spionaggio'),
  ('suspense', 'Suspense'),
  ('horror', 'Horror'),
  ('psychological_horror', 'Horror psicologico'),
  ('gothic', 'Gotico'),
  ('ghost_stories', 'Storie di fantasmi'),
  ('cosmic_horror', 'Orrore cosmico'),
  ('folk_horror', 'Folk horror'),
  ('paranormal', 'Paranormale'),
  ('vampires', 'Vampiri'),
  ('shapeshifters', 'Lupi mannari e mutaforma'),
  ('zombies', 'Zombie'),
  ('fantasy', 'Fantasy'),
  ('epic_fantasy', 'Epic fantasy'),
  ('high_fantasy', 'High fantasy'),
  ('urban_fantasy', 'Urban fantasy'),
  ('dark_fantasy', 'Dark fantasy'),
  ('historical_fantasy', 'Fantasy storico'),
  ('romantasy', 'Romantasy'),
  ('sword_and_sorcery', 'Spada e stregoneria'),
  ('cosy_fantasy', 'Cozy fantasy'),
  ('portal_fantasy', 'Portal fantasy'),
  ('fairy_tale_retellings', 'Fiabe rivisitate'),
  ('superheroes', 'Supereroi'),
  ('litrpg', 'LitRPG e GameLit'),
  ('science_fiction', 'Fantascienza'),
  ('space_opera', 'Space opera'),
  ('hard_science_fiction', 'Fantascienza hard'),
  ('military_science_fiction', 'Fantascienza militare'),
  ('cyberpunk', 'Cyberpunk'),
  ('steampunk', 'Steampunk'),
  ('dystopian', 'Distopia'),
  ('utopian', 'Utopia'),
  ('post_apocalyptic', 'Post-apocalittico'),
  ('time_travel', 'Viaggi nel tempo'),
  ('alien_contact', 'Contatto alieno'),
  ('alternative_history', 'Ucronia'),
  ('climate_fiction', 'Climate fiction'),
  ('romance', 'Romance'),
  ('contemporary_romance', 'Romance contemporaneo'),
  ('historical_romance', 'Romance storico'),
  ('regency_romance', 'Romance Regency'),
  ('romantic_comedy', 'Commedia romantica'),
  ('romantic_suspense', 'Romantic suspense'),
  ('paranormal_romance', 'Paranormal romance'),
  ('fantasy_romance', 'Fantasy romance'),
  ('science_fiction_romance', 'Romance di fantascienza'),
  ('dark_romance', 'Dark romance'),
  ('lgbtq_romance', 'Romance LGBTQ+'),
  ('sports_romance', 'Sport romance'),
  ('erotic_romance', 'Romance erotico'),
  ('erotica', 'Erotica'),
  ('young_adult', 'Young adult'),
  ('ya_contemporary', 'Young adult contemporaneo'),
  ('ya_fantasy', 'Young adult fantasy'),
  ('ya_romance', 'Young adult romance'),
  ('ya_science_fiction', 'Young adult di fantascienza'),
  ('ya_dystopian', 'Young adult distopico'),
  ('ya_mystery_thriller', 'Young adult giallo e thriller'),
  ('ya_horror', 'Young adult horror'),
  ('ya_paranormal', 'Young adult paranormale'),
  ('ya_historical', 'Young adult storico'),
  ('new_adult', 'New adult'),
  ('childrens_fiction', 'Narrativa per bambini'),
  ('middle_grade', 'Dagli 8 ai 12 anni'),
  ('picture_books', 'Albi illustrati'),
  ('early_readers', 'Prime letture'),
  ('fairy_tales', 'Fiabe'),
  ('bedtime_stories', 'Storie della buonanotte'),
  ('animal_stories', 'Storie di animali'),
  ('childrens_adventure', 'Avventura per bambini'),
  ('childrens_fantasy', 'Fantasy per bambini'),
  ('childrens_mystery', 'Gialli per bambini'),
  ('school_stories', 'Storie di scuola'),
  ('funny_stories_for_children', 'Storie divertenti per bambini'),
  ('lyric_poetry', 'Poesia lirica'),
  ('free_verse', 'Verso libero'),
  ('sonnets', 'Sonetti'),
  ('haiku', 'Haiku'),
  ('narrative_poetry', 'Poesia narrativa'),
  ('epic_poetry', 'Poesia epica'),
  ('prose_poetry', 'Poesia in prosa'),
  ('ballads', 'Ballate'),
  ('odes', 'Odi'),
  ('elegies', 'Elegie'),
  ('epigrams', 'Epigrammi'),
  ('spoken_word', 'Spoken word'),
  ('love_poetry', 'Poesia d’amore'),
  ('nature_poetry', 'Poesia della natura'),
  ('spiritual_poetry', 'Poesia spirituale'),
  ('political_poetry', 'Poesia politica'),
  ('humorous_poetry', 'Poesia umoristica'),
  ('experimental_poetry', 'Poesia sperimentale'),
  ('poetry_for_children', 'Poesia per bambini'),
  ('erotic_poetry', 'Poesia erotica'),
  ('plays', 'Opere teatrali'),
  ('screenplays', 'Sceneggiature'),
  ('monologues', 'Monologhi'),
  ('personal_essays', 'Saggi personali'),
  ('literary_essays', 'Saggi letterari'),
  ('humorous_essays', 'Saggi umoristici'),
  ('memoir', 'Memorie'),
  ('autobiography', 'Autobiografia'),
  ('biography', 'Biografia'),
  ('letters_and_diaries', 'Lettere e diari'),
  ('travel_writing', 'Letteratura di viaggio'),
  ('nature_writing', 'Natura e ambiente'),
  ('food_writing', 'Cibo e bevande'),
  ('history', 'Storia'),
  ('military_history', 'Storia militare'),
  ('true_crime', 'True crime'),
  ('philosophy', 'Filosofia'),
  ('religion_and_spirituality', 'Religione e spiritualità'),
  ('psychology', 'Psicologia'),
  ('self_help', 'Crescita personale'),
  ('health_and_wellbeing', 'Salute e benessere'),
  ('parenting_and_family', 'Genitori e famiglia'),
  ('popular_science', 'Divulgazione scientifica'),
  ('politics_and_society', 'Politica e società'),
  ('cultural_criticism', 'Critica culturale'),
  ('literary_criticism', 'Critica letteraria'),
  ('arts_and_music', 'Arte e musica'),
  ('film_and_television', 'Cinema e televisione'),
  ('sport', 'Sport'),
  ('business_and_economics', 'Affari ed economia'),
  ('writing_and_craft', 'Scrittura e mestiere'),
  ('cookery', 'Cucina'),
  ('crafts_and_making', 'Artigianato e fai da te'),
  ('home_and_garden', 'Casa e giardino')
) as given (slug, name)
where genres.slug = given.slug and not genres.names ? 'it';

-- Moods: the same.
update public.moods
set names = moods.names || jsonb_build_object('it', given.name)
from (values
  ('feel_good', 'Mette di buonumore'),
  ('sad', 'Triste'),
  ('scary', 'Spaventosa'),
  ('raw', 'Cruda'),
  ('twisty', 'Piena di colpi di scena'),
  ('dark', 'Cupa'),
  ('hopeful', 'Piena di speranza'),
  ('cosy', 'Accogliente'),
  ('funny', 'Divertente'),
  ('romantic', 'Romantica'),
  ('tense', 'Tesa'),
  ('nostalgic', 'Nostalgica')
) as given (slug, name)
where moods.slug = given.slug and not moods.names ? 'it';

-- Tags: found by their English name, because a tag has no key. A database without one of these tags
-- skips it. Staff name a tag that isn't in this list in Staff › Tags › Languages.
insert into public.tag_names (tag_id, language_code, name, normalised_name)
select english.tag_id, 'it', given.name, public.normalise_tag(given.name)
from (values
  ('Love', 'Amore'),
  ('Marriage', 'Matrimonio'),
  ('Family', 'Famiglia'),
  ('Childhood', 'Infanzia'),
  ('Youth', 'Giovinezza'),
  ('Old age', 'Vecchiaia'),
  ('Friendship', 'Amicizia'),
  ('Death', 'Morte'),
  ('Grief', 'Lutto'),
  ('Faith', 'Fede'),
  ('Nature', 'Natura'),
  ('The sea', 'Il mare'),
  ('Animals', 'Animali'),
  ('War', 'Guerra'),
  ('Revolution', 'Rivoluzione'),
  ('History', 'Storia'),
  ('Politics', 'Politica'),
  ('Power', 'Potere'),
  ('Social class', 'Classe sociale'),
  ('Poverty', 'Povertà'),
  ('Wealth', 'Ricchezza'),
  ('Rural life', 'Vita di campagna'),
  ('City life', 'Vita di città'),
  ('Women''s lives', 'Vita delle donne'),
  ('Injustice', 'Ingiustizia'),
  ('Crime', 'Crimine'),
  ('Justice', 'Giustizia'),
  ('Revenge', 'Vendetta'),
  ('Honour', 'Onore'),
  ('Betrayal', 'Tradimento'),
  ('Jealousy', 'Gelosia'),
  ('Ambition', 'Ambizione'),
  ('Morality', 'Morale'),
  ('Guilt', 'Senso di colpa'),
  ('Madness', 'Follia'),
  ('Dreams', 'Sogni'),
  ('Memory', 'Memoria'),
  ('Exile', 'Esilio'),
  ('Homeland', 'Patria'),
  ('Emigration', 'Emigrazione'),
  ('National identity', 'Identità nazionale'),
  ('Freedom', 'Libertà'),
  ('Slavery', 'Schiavitù'),
  ('Colonialism', 'Colonialismo'),
  ('Adventure', 'Avventura'),
  ('Journey', 'Viaggio'),
  ('The supernatural', 'Il soprannaturale'),
  ('Myth', 'Mito'),
  ('Legend', 'Leggenda'),
  ('Magic', 'Magia'),
  ('Heroes', 'Eroi'),
  ('Humour', 'Umorismo'),
  ('Melancholy', 'Malinconia'),
  ('Loneliness', 'Solitudine'),
  ('Art and artists', 'Arte e artisti'),
  ('Education', 'Istruzione'),
  ('Science', 'Scienza'),
  ('Mysticism', 'Misticismo'),
  ('Desire', 'Desiderio'),
  ('Beauty', 'Bellezza'),
  ('Time', 'Tempo'),
  ('Seasons', 'Stagioni'),
  ('Mountains', 'Montagne'),
  ('Folk tradition', 'Tradizione popolare'),
  ('Ancient world', 'Mondo antico'),
  ('Middle Ages', 'Medioevo'),
  ('16th century', 'XVI secolo'),
  ('17th century', 'XVII secolo'),
  ('18th century', 'XVIII secolo'),
  ('19th century', 'XIX secolo'),
  ('20th century', 'XX secolo'),
  ('public domain', 'Pubblico dominio')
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
  ('IT', 'emergency', 1, 'Numero unico di emergenza 112', '112', 'https://www.italia.it/it/italia/informazioni/numeri-emergenza-e-assistenza', null, null, 'High'),
  ('IT', 'child_helpline', 1, 'Telefono Azzurro', '19696', 'https://azzurro.it/', '24/7', '24/7', 'High'),
  ('IT', 'child_helpline', 2, '114 Emergenza Infanzia', '114', 'https://azzurro.it/', null, null, 'High'),
  ('IT', 'csam_hotline', 1, 'Clicca e segnala (Telefono Azzurro)', null, 'https://azzurro.it/clicca-e-segnala/', 'Online', 'Online', 'High')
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
select pg_temp.add_translation('help_page', given.page_key, 'it',
  jsonb_build_object('title', given.title, 'section', given.section, 'isLegal', given.is_legal,
    'body', given.body))
from (values
  ('getting-started', $w$Primi passi$w$, 'Per iniziare', false,
   $w$## L’account

Iscriviti con un indirizzo email, Google, Microsoft o Discord. Indica la data di nascita completa e scegli un nome utente. Lo pseudonimo si può aggiungere dopo.

## Scrivere la prima storia

1. Apri **Scrivi** e scegli **Nuova storia**.
2. Dalle un titolo, una trama, una categoria, una lingua e una classificazione.
3. Scrivi il primo capitolo. La bozza si salva mentre scrivi e resta privata finché non la pubblichi.

## Leggere

Trova le storie per categoria, popolarità o data in [Leggi](/discover). Segui un autore per sapere quando escono nuovi capitoli.

## Serve altro?

Leggi [come funzionano le segnalazioni](/help/reporting-and-safety) o [scrivici](/contact).$w$),
  ('how-to-block-someone', $w$Bloccare qualcuno$w$, 'Come si fa', false,
   $w$Il blocco è immediato, e l’altra persona non riceve nessun avviso.

## Bloccare da un profilo

1. Apri il profilo della persona.
2. Sotto **C’è qualcosa che non va?**, premi **Blocca** con il suo nome.
3. Premi di nuovo **Blocca** per confermare.

## Bloccare da una conversazione

In **Posta in arrivo**, apri la conversazione, apri **Altre opzioni** e premi **Blocca**.

## Che cosa fa un blocco

- Non vedete più i profili, le storie e i capitoli l’uno dell’altro.
- Nessuno dei due può seguire l’altro, e se vi seguivate non vi seguite più.
- L’altra persona non può mandarti messaggi.

## Sbloccare

Premi **Sblocca** sul suo profilo, oppure apri **Account bloccati** nelle [Impostazioni](/settings#privacy).

Qualcuno viola le regole? Allora [segnala la persona](/help/how-to-report-something), così un moderatore può intervenire.$w$),
  ('how-to-change-username-and-avatar', $w$Cambiare nome utente, pseudonimo o avatar$w$, 'Come si fa', false,
   $w$Si trovano nelle [Impostazioni](/settings#profile), sotto **Profilo**. Gli altri li vedono, quindi il nome vero non serve mai.

## Nome utente

Le persone ti trovano e ti menzionano con il nome utente. Ha da 3 a 30 caratteri e nessuno spazio. Scrivine uno nuovo e premi **Salva**. Si può cambiare una volta ogni 30 giorni, e la pagina mostra la prossima data.

## Pseudonimo

Lo pseudonimo è facoltativo. Compare sulle storie al posto del nome utente. Se è vuoto, si vede il nome utente. Anche questo si può cambiare una volta ogni 30 giorni.

## Se un nome viene rifiutato

I nomi con parolacce e quelli che sembrano del nostro team sono bloccati. Se abbiamo sbagliato, premi **Chiedi al team di moderazione di controllarlo**.

## Avatar

1. Trova **Avatar** e scegli viso, capelli, occhiali e colori, oppure premi **Sorprendimi**.
2. Premi **Salva l’avatar**.

Gli avatar sono disegnati, quindi non c’è nessuna foto da caricare. Per tornare alle iniziali, premi **Usa le iniziali**. Scegli il cerchio dietro le iniziali sotto **Colore delle iniziali**.

## Frase di presentazione e bio

La frase di presentazione è una riga sotto il nome, fino a 80 caratteri. La bio ne ha fino a 300. Tutte e due sono pubbliche, quindi non scrivere indirizzo, scuola o numero di telefono.$w$),
  ('how-to-choose-who-reads', $w$Scegliere chi legge una storia, concluderla o ritirarla$w$, 'Come si fa', false,
   $w$Chi scrive decide chi legge una storia e può cambiare idea in qualsiasi momento.

## Scegliere chi può leggerla

Apri **Impostazioni della storia** e trova **Chi può leggerla**.

- **Pubblica**: si trova in Leggi, nella ricerca, nei tag e sul profilo.
- **Solo con il link**: può leggerla solo chi ha il link.
- **Privata**: può leggerla solo chi l’ha scritta, anche se ci sono capitoli pubblicati.

## Segnare una storia come conclusa

Quando pubblichi il capitolo finale, attiva **È l’ultimo capitolo**. La storia risulta allora **Conclusa**. Per scrivere ancora, riporta **Stato** su **In corso** nelle **Impostazioni della storia**.

## Ritirare un capitolo

In **Gestisci i capitoli**, apri il menu del capitolo e premi **Ritira**. I lettori non possono più aprirlo. I suoi commenti vengono nascosti, non eliminati.

## Eliminare un capitolo

Nello stesso menu, premi **Elimina**. Per i lettori sparisce subito. Resta in **Eliminati di recente** per 30 giorni, e **Ripristina** lo riporta indietro. Dopo è perso per sempre.

## Eliminare una storia

1. Nelle **Impostazioni della storia**, trova **Elimina questa storia** e premi **Elimina la storia**.
2. Scrivi il titolo per confermare.

Insieme alla storia vanno via i capitoli, i commenti e le note. **Annulla l’eliminazione** funziona per 30 giorni. Per tenerne una copia, prima [scarica la storia](/help/how-to-download-data).$w$),
  ('how-to-class-space', $w$Entrare in uno spazio classe o gestirne uno$w$, 'Come si fa', false,
   $w$Uno spazio privato per una sola classe di scuola. Niente di quello che contiene è pubblico, e non ha pubblicità né sponsor.

## Entrare come studente

1. Apri il link che ti ha dato il docente, oppure apri **Insieme** nella barra in alto e scegli **Entra in una classe**.
2. Scrivi il **Codice della classe** che ti ha dato il docente. I trattini sono facoltativi.
3. Premi **Trova la classe**, poi **Entra nella classe**.

Non hai ancora un account? Il codice della classe è anche un invito: usalo per iscriverti, e la classe si apre appena l’account esiste.

## Gestirne uno come docente

1. Apri le [Impostazioni](/settings) e trova **Badge Docente**. Conferma un indirizzo email della scuola o carica una prova che insegni. Controlliamo le prove in circa due giorni lavorativi.
2. Crea lo spazio classe e un codice della classe.
3. Condividi il codice o stampa il foglio di invito per la classe.

Il docente fa da moderatore. La classe condivide storie, organizza concorsi di scrittura e riceve attestati.$w$),
  ('how-to-comments-and-reactions', $w$Commenti, mi piace e reazioni$w$, 'Come si fa', false,
   $w$Racconta agli autori che cosa ne pensi. Usa gentilezza: ogni segnalazione viene letta da una persona.

## Mettere mi piace a un capitolo

Alla fine di un capitolo, premi **Mi piace questo capitolo**.

## Commentare

1. Sotto il capitolo, scrivi in **Aggiungi un commento**.
2. Se svela qualcosa della storia, spunta **Nascondi come spoiler**.
3. Premi **Pubblica il commento**.

Per un solo paragrafo, usa **Commenta questo paragrafo** lì accanto. Per rispondere a qualcuno, premi **Rispondi** sotto il commento.

## Reagire

Premi **Aggiungi una reazione** su un commento e scegline una: Cuore, Fuoco, Risata, Wow, Triste o Stella. Premila di nuovo per toglierla.

## Per chi scrive

Nelle **Impostazioni della storia**, **Chi può commentare** ha tre scelte: **Tutti**, **Solo i follower** o **Nessuno**. **Metti in pausa i nuovi commenti** ferma quelli nuovi per un po’. I commenti che violano le regole si possono [segnalare](/help/how-to-report-something).$w$),
  ('how-to-covers-and-pictures', $w$Copertine e immagini$w$, 'Come si fa', false,
   $w$Ogni storia ha una copertina, e i capitoli possono contenere immagini. Un’immagine si vede appena viene caricata.

## Scegliere una copertina

- **Copertina automatica**: nasce dal titolo. Non devi fare niente.
- **Disegna una copertina**: scegli uno degli sfondi e poi, se vuoi, **Cambia i colori**. Non servono diritti su immagini e si vede subito.
- **Carica un’immagine**: prima salva la storia, poi carica l’immagine nelle **Impostazioni della storia**.
- **Canva**: nelle **Impostazioni della storia**, collega un account Canva e crea lì la copertina. Premi il pulsante per tornare in Canva e la copertina arriva qui.

Puoi cambiare la copertina in qualsiasi momento nelle **Impostazioni della storia**.

## Cambiare l’aspetto del titolo

Sotto **Stile**, scegli **Etichetta**, **Titolo grande**, **Iniziale**, **Immagine** o **Su misura**. **Su misura** mostra l’immagine caricata senza titolo sopra. Premi **Usa la copertina automatica** per tornare indietro.

## Aggiungere un’immagine a un capitolo

1. Nell’editor del capitolo, metti il cursore dove deve andare l’immagine.
2. Premi **Inserisci**, scegli **Immagine** e seleziona il file.
3. Scrivi il testo alternativo (obbligatorio): una breve descrizione per i lettori che non possono vederla.

## Che cosa è permesso

- Luoghi, oggetti, disegni e grafiche.
- Mai l’immagine di una persona reale.
- Solo immagini che hai fatto tu o che hai il diritto di usare.

## Quando un’immagine viola le regole

Premi **Segnala** e un moderatore guarda l’immagine il giorno stesso. Un’immagine che viola le regole viene nascosta o rimossa, e chi l’ha caricata riceve la spiegazione.$w$),
  ('how-to-delete-account', $w$Eliminare l’account$w$, 'Come si fa', false,
   $w$Puoi eliminare l’account in qualsiasi momento, sul sito.

## Prima di iniziare

Per conservarli, prima [scarica i dati e le storie](/help/how-to-download-data). Storie, capitoli, bozze, commenti e messaggi vengono eliminati insieme all’account.

## Eliminarlo

1. Apri le [Impostazioni](/settings#delete-account) e trova **Elimina l’account**.
2. Premi **Elimina l’account**.
3. **Accedi di nuovo per confermare**, così nessun altro può farlo da un dispositivo rimasto connesso.
4. Scrivi il nome utente per confermare.
5. Premi **Elimina tra 14 giorni**.

L’account si chiude subito e nessuno può vedere il profilo. Lo eliminiamo per sempre 14 giorni dopo.

## Hai cambiato idea?

Accedi entro quei 14 giorni e scegli **Tieni l’account**. Dopo, l’account non può più tornare.

I post nei forum restano sotto “Account eliminato”, così le conversazioni si capiscono ancora. Se vuoi che vada via anche un post, eliminalo prima.$w$),
  ('how-to-download-data', $w$Scaricare i dati e le storie$w$, 'Come si fa', false,
   $w$Porta tutto con te, in qualsiasi momento.

## Scaricare tutto

1. Apri le [Impostazioni](/settings#download-my-data) e trova **Scarica i dati**.
2. Premi **Richiedi i dati** e tieni aperta la scheda. Una notifica dice quando il file è pronto.
3. Premi **Scarica lo ZIP** dopo aver fatto l’accesso.

Lo ZIP contiene ogni storia in Word e in PDF, più un file di dati (JSON) che altre app possono leggere: capitoli e bozze, commenti, i messaggi che hai mandato, gli scaffali della biblioteca, l’account e le impostazioni.

## Scaricare una storia

Sotto **Scarica le storie** nelle [Impostazioni](/settings#download-my-stories), scegli una storia, poi **Word**, **PDF** o **Tutti e due**, e premi **Crea i file**. Le storie concluse possono diventare anche un EPUB per gli e-reader.

Il link per scaricare funziona per sette giorni, solo dopo l’accesso. Puoi creare una nuova copia in qualsiasi momento.$w$),
  ('how-to-follow-writers', $w$Seguire autori e storie$w$, 'Come si fa', false,
   $w$Segui un autore o una storia per sapere quando escono nuovi capitoli.

## Seguire un autore

1. Apri il profilo dell’autore dal suo nome su una storia o un commento.
2. Premi **Segui**. Ora il pulsante dice **Segui già**.
3. Da adesso i nuovi capitoli mandano una notifica. Premi di nuovo **Segui già** per smettere.

## Seguire una storia

1. Apri la pagina della storia.
2. Premi **Segui la storia** per sapere solo dei nuovi capitoli di quella storia.

## Notifiche

I nuovi capitoli compaiono nella **Posta in arrivo**. Scegli quali arrivano anche per email sotto **Notifiche** nelle [Impostazioni](/settings#notifications).$w$),
  ('how-to-forums-and-spaces', $w$Forum e spazi$w$, 'Come si fa', false,
   $w$I forum servono a parlare di scrittura e lettura. Gli spazi sono gruppi più piccoli creati dai membri.

## Aprire una discussione

1. Apri **Insieme** nella barra in alto, poi **Forum**, e scegli un forum.
2. Scegli **Nuova discussione**, dalle un titolo e scrivi il primo post.
3. Premi **Pubblica la discussione**.

Rispondi a una discussione con **Rispondi** in fondo.

## Entrare in uno spazio

Apri uno spazio e premi **Entra nello spazio**. Alcuni fanno entrare subito; in altri decide il responsabile.

## Creare uno spazio

1. Apri **Insieme**, poi **Spazi**, e scegli **Crea uno spazio**.
2. Dagli un nome, una descrizione e, se vuoi, delle regole. Scegli chi può leggere, chi può pubblicare e come si entra.
3. Premi **Crea lo spazio**. Come responsabile, scegli dei moderatori che ti aiutino.

Gli spazi tengono separate le fasce d’età: uno spazio creato da chi ha meno di 16 anni accoglie solo persone sotto i 16 anni, e uno spazio creato da chi ha 16 anni o più accoglie solo persone dai 16 anni in su.$w$),
  ('how-to-log-in', $w$Accedere e rientrare in un account$w$, 'Come si fa', false,
   $w$Ci sono più modi per entrare, quindi una password persa non vuol dire mai un account perso.

## Accedere senza password

1. Apri [Accedi](/sign-in) e scrivi l’indirizzo email dell’account.
2. Premi **Mandami un link per email** o **Mandami un codice per email**.
3. Apri il link, o scrivi il codice di 6 cifre. Tutti e due valgono un’ora.

Non è arrivato niente? Guarda nello spam o nelle promozioni, poi richiedilo.

## Reimpostare la password

1. Nella pagina di accesso, premi **Password dimenticata?**
2. Scrivi l’indirizzo email e premi **Invia il link**.
3. Apri il link e scegli una nuova password. Il link funziona una volta sola, per un’ora.

Una nuova password disconnette tutti gli altri dispositivi.

## Accedere con Google, Microsoft o Discord

Premi il pulsante con quel nome nella pagina di accesso. Per collegarne uno a un account, apri le [Impostazioni](/settings#ways-to-log-in) e trova **Modi per accedere**.

## Usare una passkey

Una passkey apre l’account con l’impronta digitale, il viso o il PIN del dispositivo. Aggiungine una sotto **Modi per accedere** con **Aggiungi una passkey**. La volta dopo, premi **Usa una passkey**.

## Troppi tentativi sbagliati

L’accesso si ferma per qualche minuto. La pagina dice quando riprovare. Reimpostare la password funziona subito.

## Qualcun altro è entrato nell’account

Apri **Dispositivi connessi** nelle [Impostazioni](/settings#account), disconnetti il dispositivo che non riconosci e cambia la password.

Non riesci ancora a entrare? [Scrivici](/contact).$w$),
  ('how-to-messages', $w$Messaggi$w$, 'Come si fa', false,
   $w$I messaggi privati sono tra due persone. I moderatori li leggono solo quando una delle due segnala un messaggio.

## Iniziare una conversazione

1. Apri **Posta in arrivo** e premi **Nuova conversazione**.
2. Scegli qualcuno dall’elenco. Mostra le persone che segui e che possono ricevere messaggi.
3. Per chiunque altro, apri il suo profilo e premi **Messaggio**.

## Richieste di messaggio

Il primo messaggio di qualcuno che non segui arriva sotto **Richieste**. Quella persona non può mandarne altri finché non premi **Accetta la richiesta**. **Elimina la richiesta** la toglie senza dire niente. **No, grazie** manda una risposta breve e gentile, e quella persona non può chiedere di nuovo per 30 giorni.

## Chi può mandarti messaggi

Sceglilo sotto **Chi può mandarti messaggi** nelle [Impostazioni](/settings#messages). Per gli adulti all’inizio vale **Tutti**, per i membri con meno di 18 anni **Persone che segui**.

- Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni.
- A 16 o 17 anni, i messaggi degli adulti restano disattivati, a meno che tu non li attivi.

## Qualcosa non va?

Apri **Altre opzioni** nella conversazione per bloccare o segnalare. Vedi [Bloccare qualcuno](/help/how-to-block-someone).$w$),
  ('how-to-ratings-and-labels', $w$Classificazioni ed etichette$w$, 'Come si fa', false,
   $w$La classificazione dice per chi è una storia. Nessuno vede una storia classificata per un’età superiore alla sua.

## Le tre classificazioni

- **Per tutti**: per chiunque abbia l’età per iscriversi, e va bene per la classe. Può contenere violenza e pericoli lievi, qualche parolaccia, storie d’amore senza dettagli sessuali, temi tristi o che fanno paura.
- **Giovani adulti**: per lettori dai 16 anni in su. Può contenere un linguaggio forte, violenza più intensa, sesso menzionato ma non descritto, droghe e alcol. Può contenere anche l’autolesionismo, trattato con cura e con una nota sul contenuto dove serve.
- **Adulti**: per lettori dai 18 anni in su. Può contenere sesso esplicito tra adulti, violenza cruda e il genere Erotica, che comporta sempre la classificazione Adulti.

Chi scrive e ha meno di 16 anni può scegliere solo Per tutti. Chi scrive e ha meno di 18 anni può scegliere Per tutti o Giovani adulti.

## Scegliere la classificazione

1. Quando inizi una storia, o più tardi nelle **Impostazioni della storia**, trova **Etichette**.
2. Scegli la **Classificazione**.
3. Per Giovani adulti e Adulti, spunta tutti i motivi che valgono, per esempio linguaggio volgare o temi cupi. I lettori vedono i motivi prima di iniziare.

## Le altre etichette

- **Fan fiction** e **Parodia**, quando la storia parte dall’opera di qualcun altro.
- **Parla di abusi o coercizione**: richiede la classificazione Giovani adulti o Adulti e una nota sul contenuto.
- **Nota sul contenuto**: poche parole tue su quello che c’è nella storia.
- **Hai usato l’IA?**: di’ se l’IA ha aiutato e come.

Se un moderatore pensa che una classificazione sia sbagliata, può cambiarla e ti dice perché. Non cambia mai le parole della storia.$w$),
  ('how-to-reading-settings', $w$Impostazioni di lettura$w$, 'Come si fa', false,
   $w$Rendi i capitoli più riposanti per gli occhi. Le scelte valgono per ogni capitolo, su ogni dispositivo.

## Cambiarle

1. Apri un capitolo qualsiasi.
2. Premi **Impostazioni di lettura** (il pulsante **Aa**).
3. Cambia quello che vuoi. Il capitolo si aggiorna subito, e le scelte si salvano da sole.

## Che cosa puoi cambiare

- **Carattere**: Literata, Inter, OpenDyslexic o Atkinson.
- **Dimensione del testo**: più grande o più piccola, oppure **Usa la dimensione del dispositivo**.
- **Interlinea**: Stretta, Normale o Ampia.
- **Larghezza delle righe**: Stretta, Media o Ampia.
- **Carta**: Bianca, Seppia, Grigia o Nera. **Notte a orario** passa alla notte tra due orari che scegli tu.
- **Tempo rimasto**: mostra i minuti che mancano alla fine del capitolo, nella barra o sulla pagina.
- **Righello di lettura**: una striscia che segue la riga che stai leggendo.

L’interruttore giorno e notte in fondo alla pagina cambia il resto del sito.$w$),
  ('how-to-report-something', $w$Segnalare qualcosa$w$, 'Come si fa', false,
   $w$Segnala tutto quello che viola le regole o la legge. Una persona del team di moderazione legge ogni segnalazione.

## Segnalare dall’app

1. Trova il pulsante **Segnala** accanto alla storia, al capitolo, al commento, al profilo, all’immagine, al messaggio, alla discussione, al post o allo spazio.
2. Sotto **Perché?**, scegli il motivo più adatto.
3. Aggiungi qualche parola sotto **Altro da aggiungere? (facoltativo)** se può aiutare.
4. Premi **Invia la segnalazione**.

La persona che segnali non viene a sapere chi l’ha segnalata.

## Senza un account

Chiunque può usare il [modulo di segnalazione pubblico](/report). Le autorità inviano gli ordini di rimozione con lo stesso modulo.

## Che cosa succede dopo

Un moderatore decide e te lo comunica. Segui ogni segnalazione in [Segnalazioni e decisioni](/my-reports). [Segnalazioni e sicurezza](/help/reporting-and-safety) spiega le decisioni e i reclami.

Sei in pericolo adesso? Chiama il numero di emergenza locale. Nell’UE è il 112.$w$),
  ('how-to-run-class-competitions', $w$Concorsi di classe, punti e attestati$w$, 'Come si fa', false,
   $w$Questi strumenti funzionano dentro uno [spazio classe](/help/how-to-class-space). Solo il docente della classe li avvia e li gestisce.

## Organizzare un concorso

1. Nelle impostazioni della classe, indica l’**Anno di scuola**.
2. Nella pagina della classe, premi **Avvia un concorso di classe**.
3. Dagli un nome, delle date e da 1 a 6 criteri, poi premi **Apri il concorso**.
4. Quando finisce, premi **Valuta i lavori** e dai un punteggio a ognuno.
5. Scegli un Primo premio e, se vuoi, dei Finalisti, poi premi **Pubblica i risultati**. Dopo, i risultati non si possono più cambiare.

Chi vince lo sceglie sempre il docente. L’app non lo fa mai. Prima dell’8º anno di scuola non ci sono Primo premio né Finalisti, e ogni studente che partecipa è un Partecipante.

## Partecipare a un concorso come studente

Apri la pagina della classe e premi **Partecipa al concorso**. Partecipare è facoltativo, e puoi ritirarti finché il concorso non chiude. I criteri sono nello stesso riquadro fin dall’inizio.

## Dare punti di classe

I punti di classe sono disattivati finché il docente non li attiva. Da quel momento ogni studente riceve ogni settimana dei punti da dare ai capitoli dei compagni.

1. Leggi fino in fondo il capitolo di un compagno.
2. Scegli i punti, aggiungi una breve nota se vuoi e premi **Dai punti**.

Chi ha scritto il capitolo vede i punti e la nota, mai chi li ha dati. Solo il docente vede i totali, e non c’è nessuna classifica. I punti non dati entro domenica alle 23:59, ora della Romania, si perdono.

## Firmare gli attestati

Dopo la pubblicazione dei risultati, premi **Rilascia gli attestati**, controlla l’elenco e premi **Approva e firma**. Il nome del docente viene stampato su ognuno.

Sugli attestati si legge lo pseudonimo, o il nome utente se non c’è uno pseudonimo. Per le copie su carta con i nomi veri, usa **Esporta con i nomi veri**. I nomi vanno solo nei PDF, e non li salviamo mai.

## Trovare o controllare un attestato

Gli studenti trovano i loro nelle [Impostazioni](/settings), sotto **Attestati**. Ogni attestato mostra un indirizzo web e un codice. Chiunque può aprire l’indirizzo e scrivere il codice per vedere se l’attestato è autentico.$w$),
  ('how-to-schedule-chapters', $w$Programmare i capitoli$w$, 'Come si fa', false,
   $w$Scrivi in anticipo e lascia che i capitoli escano da soli, nel giorno e all’ora che scegli.

## Programmare un capitolo

1. Apri il capitolo nell’editor.
2. Premi **Pubblica il capitolo**. Sotto **Quando pubblicare**, scegli **Più tardi**.
3. Scegli la data e l’ora. L’ora è quella di questo dispositivo, e il capitolo esce entro 5 minuti da quell’ora.
4. Premi **Programma il capitolo**.

**Gestisci i capitoli** lo mostra come **Programmato**, con l’ora in cui esce. Puoi programmare fino a un anno prima.

## Cambiare o annullare

Apri il capitolo, scegli un’altra ora e programmalo di nuovo, oppure premi **Annulla la programmazione** per tenerlo come bozza.

## Cambiare l’ordine

In **Gestisci i capitoli**, trascina un capitolo dalla maniglia o premi **Prima** o **Dopo**. I numeri dei capitoli seguono l’ordine. Se sposti un capitolo pubblicato, il sito chiede prima conferma, perché i lettori vedono subito i nuovi numeri.$w$),
  ('how-to-start-a-story', $w$Iniziare una storia e pubblicare un capitolo$w$, 'Come si fa', false,
   $w$Una storia nasce come bozza privata, nascosta finché non pubblichi un capitolo.

## Iniziare la storia

1. Apri [Scrivi](/write) e scegli **Nuova storia**. Il modulo ha passaggi brevi, e **Avanti** apre il successivo.
2. Dalle un titolo e una trama: poche righe che i lettori vedono prima di aprirla.
3. Scegli la lingua della storia, una categoria e qualche tag.
4. Scegli una classificazione. [Classificazioni ed etichette](/help/how-to-ratings-and-labels) le spiega una per una.
5. Scegli una copertina, o lascia quella automatica. In [Copertine e immagini](/help/how-to-covers-and-pictures) trovi le possibilità.
6. Scegli chi può leggerla: **Pubblica**, **Solo con il link** (solo chi ha il link) o **Privata**.
7. Premi **Crea e scrivi il primo capitolo**.

## Scrivere e pubblicare il primo capitolo

1. Scrivi il capitolo. La bozza si salva mentre scrivi; aspetta di vedere “Salvato” prima di uscire.
2. Premi **Pubblica il capitolo**, lascia **Adesso** e conferma.
3. Se la storia è pubblica, ora i lettori la vedono. I follower ricevono una notifica quando **Avvisa i follower** è attivo.

## Aggiungere altri capitoli

Da [Scrivi](/write), apri **Gestisci i capitoli** della storia e scegli **Nuovo capitolo**. Per pubblicare più tardi, vedi [Programmare i capitoli](/help/how-to-schedule-chapters).$w$),
  ('how-to-story-atlas', $w$Pianificare una storia con Story Atlas$w$, 'Come si fa', false,
   $w$Story Atlas tiene il piano di ogni storia accanto ai suoi capitoli. Lo vedi solo tu.

## Aprirlo

1. Apri [Scrivi](/write).
2. Premi **Story Atlas** in alto, poi scegli la storia.
3. Scegli una sezione dall’elenco e inizia a compilarla. Si salva mentre scrivi.

## Le sezioni

- **In sintesi**: di che cosa parla la storia, quanto deve essere lunga e a che punto sei.
- **Personaggi**: tutti quelli che compaiono nella storia, con note e immagini.
- **Relazioni**: i legami tra i personaggi, come elenco, mappa o albero genealogico. Aggiungine una a un personaggio e si vede su tutti e due.
- **Mondo della storia**: luoghi, oggetti, gruppi e regole.
- **Filo narrativo**: il piano dei capitoli, in ordine.
- **Idee**: appunti da riprendere più tardi.
- **Promozione**: la presentazione, il testo per la quarta di copertina e gli appunti per il lancio.
- **Lettori**: che cosa possono vedere i lettori.

Il piano resta privato finché non attivi una sezione sotto **Lettori**; da quel momento quella sezione si vede insieme alla storia pubblicata. Il piano di una storia è compreso quando [scarichi i dati](/help/how-to-download-data).$w$),
  ('how-to-use-the-library', $w$Tenere le storie in Biblioteca$w$, 'Come si fa', false,
   $w$La Biblioteca conserva le storie che leggi e il punto in cui ti sei fermato.

## Salvare una storia

1. Apri la pagina della storia e premi **Aggiungi alla biblioteca**.
2. Sotto **Biblioteca**, scegli **Da leggere**.

Ora il pulsante dice **In biblioteca**.

## Ritrovarla

Apri **Biblioteca** nella barra in alto. Ha quattro schede:

- **Scaffali**: le librerie che crei.
- **Elenchi di lettura**: le storie divise in **In lettura**, **Da leggere** e **Lette**.
- **Che cosa segui**: gli autori, le storie, i generi e i tag che segui.
- **Cronologia**: le storie che hai iniziato. Premi **Continua** per riprendere dallo stesso punto.

Una storia che apri va da sola in **In lettura**. Una che leggi fino alla fine va in **Lette**.

## Creare una libreria

Una libreria raccoglie storie che stanno bene insieme.

1. Nella pagina di una storia, premi **Aggiungi alla biblioteca**, poi **Nuova libreria**.
2. Scrivi un nome e premi **Crea la libreria**. La storia finisce lì.

Per aggiungere un’altra storia, apri la sua pagina, premi lo stesso pulsante e scegli la libreria.

## Scegliere chi vede una libreria

Una nuova libreria è privata. Aprila e trova **Chi la vede**. **Solo tu** la tiene privata. **Chiunque abbia il link** mostra il suo nome, le sue storie e il tuo nome utente, e la fa comparire sul tuo profilo.

Fino ai 18 anni le librerie sono private. Dai 18 anni scegli tu quali possono vedere gli altri.

## Rinominare o eliminare una libreria

Apri la libreria e premi **Rinomina** o **Elimina la libreria**. Eliminarla non elimina le storie.

## Fissare un obiettivo di lettura

In **Scaffali**, premi **Fissa un obiettivo** e scegli quante storie leggere ogni mese. Una storia conta quando arriva in **Lette**. L’obiettivo lo vedi solo tu.$w$),
  ('how-to-write-poems-plays-and-translations', $w$Scrivere poesie, testi teatrali e traduzioni$w$, 'Come si fa', false,
   $w$Ogni capitolo ha un’impaginazione. Decide come i lettori vedono il testo.

## Scegliere l’impaginazione

Apri un capitolo nell’editor. Sotto **Impaginazione**, scegli **Prosa**, **Teatro** o **Poesia**.

## Scrivere una poesia

- Premi Invio per un nuovo verso e due volte Invio per una nuova strofa.
- Premi Tab per far rientrare un verso.
- Sotto **Questa poesia**, scegli a sinistra o al centro e attiva **Numeri dei versi** se servono ai lettori.

Se scegli la categoria **Poesia** quando inizi una storia, diventa una raccolta di poesie. Una poesia può avere una classificazione più alta della raccolta, mai più bassa.

## Scrivere un testo teatrale

1. Scrivi il nome di un personaggio e premi Invio. La riga dopo è la sua battuta.
2. Premi di nuovo Invio per il nome successivo.
3. Inizia una riga con ( per una didascalia.

Sotto **Personaggi**, premi **Aggiungi ai personaggi** per fare l’elenco. I lettori vedono i personaggi nella pagina della storia.

## Tradurre una storia

Solo chi ha scritto la storia può aggiungere una traduzione. Per tradurre serve un tablet o un computer, perché l’originale sta accanto alla traduzione.

1. Apri le impostazioni della storia e trova **Lingue e classe**. Premi **Gestisci le lingue**.
2. Sotto **Aggiungi una lingua**, scegli la lingua, scrivi il titolo e premi **Aggiungi la lingua**.
3. Premi **Traduci** accanto a un capitolo e scrivi.
4. Premi **Pubblica in** seguito dalla lingua. Il capitolo originale deve uscire prima.

I lettori cambiano lingua da qualsiasi capitolo. I mi piace e le letture di tutte le lingue si sommano in un’unica storia. Un capitolo senza traduzione rimanda all’originale.$w$),
  ('inbox-and-notifications', $w$Usare la Posta in arrivo e scegliere le notifiche$w$, 'Come si fa', false,
   $w$La Posta in arrivo riunisce conversazioni e avvisi. Un numero accanto a **Posta in arrivo** nella barra in alto dice quanti sono nuovi.

## Trovare quello che cerchi

- **Tutto**: conversazioni e avvisi insieme.
- **Messaggi**: conversazioni private.
- **Notifiche**: risposte, commenti, nuovi capitoli, nuovi follower e decisioni del team di moderazione.
- **Richieste**: primi messaggi di persone che non segui.

In **Notifiche**, premi **Segna tutto come letto** quando li hai visti.

## Rispondere a un commento

Apri l’avviso, scrivi lì sotto e premi **Rispondi**. La risposta va nel capitolo, dove la vedono gli altri lettori. Non è un messaggio privato.

## Rispondere a una richiesta

Premi **Accetta**, **Rifiuta** o **Blocca**. Se rifiuti, la persona non riceve nessun avviso.

## Scegliere quali email ricevere

Apri le [Impostazioni](/settings#notifications) e trova **Notifiche**. Per ogni tipo, scegli **Subito**, **Riepilogo quotidiano** o **Disattivate**. Il riepilogo quotidiano è una sola email ogni mattina, solo se è successo qualcosa. Disattivare un’email non disattiva l’avviso nella Posta in arrivo.

Le email sull’account, sulla sicurezza e sulle modifiche legali arrivano sempre.

## Email sui messaggi

Nelle [Impostazioni](/settings#messages), apri **Privacy e sicurezza** e trova **Email sui messaggi**. Queste email dicono chi ha scritto, mai che cosa.

Le ore di silenzio le trattengono fino al mattino. Sotto i 18 anni le ore di silenzio sono sempre attive e vanno dalle 22:00 alle 07:00, ora della Romania.$w$),
  ('join-as-a-teenager', $w$Iscriversi da adolescenti$w$, 'Per iniziare', true,
   $w$Se un membro non ha ancora l’età per dare il consenso al trattamento dei propri dati nel suo paese, un genitore o tutore deve dare il suo prima che possa pubblicare. In Romania l’età è 16 anni. “Età per paese”, sotto le [Condizioni d’uso](/legal/terms), elenca le altre.

## Perché chiediamo la data di nascita

Decide quali storie vedi e quali protezioni sono attive. Nessun altro membro la vede. Deve essere vera. Se abbiamo dei dubbi, prima chiediamo una prova. Una data falsa porta alla chiusura dell’account.

## Chiedere a un genitore o tutore

1. Scrivi il suo indirizzo email e premi **Invia l’email**.
2. La persona apre il link e risponde.
3. Dopo il suo sì, si aprono pubblicazione, commenti, post e messaggi.

Mentre aspetti puoi leggere. L’account e i suoi dati vengono eliminati se la risposta è no o se non arriva entro 14 giorni. Un genitore o tutore può revocare il consenso in qualsiasi momento, e da allora l’account può solo leggere.

## La verifica dell’età nel Regno Unito, in Australia e in Brasile

Lì la legge richiede una verifica dell’età. Didit stima l’età da un selfie, e noi non riceviamo mai la foto. Finché la verifica non è superata, puoi solo leggere. Senza una verifica superata o una prova dell’età, l’account viene eliminato dopo 14 giorni.

## Quando la verifica non corrisponde

Non chiudiamo mai un account solo per la stima fatta dal selfie. Premi **Invia la prova** e manda un documento che mostri la data di nascita. Il documento deve vedersi per intero, senza niente di coperto. Non hai un documento? Un genitore o tutore può mandare il suo insieme al certificato di nascita. Lo controlla una persona, di solito entro 2 giorni lavorativi. Il file viene eliminato dopo la decisione, al massimo entro 30 giorni.

## La data di nascita è sbagliata

[Scrivici](/contact). I membri non possono cambiarla da soli. La correggiamo quando abbiamo la certezza che la nuova data è giusta.

## Protezioni per chi ha meno di 18 anni

- Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni.
- A 16 o 17 anni, i messaggi degli adulti restano disattivati, a meno che tu non li attivi.
- Le storie classificate per un’età superiore alla tua restano nascoste.
- Solo i membri dai 18 anni in su possono pubblicare storie Adulti.$w$),
  ('night-mode-and-contrast', $w$Modalità notte, contrasto alto e meno movimento$w$, 'Come si fa', false,
   $w$Queste scelte cambiano l’aspetto di tutto il sito. Si salvano nell’account, quindi ti seguono su ogni dispositivo.

## Attivare la modalità notte

Premi **Notte** in fondo alla pagina. Lo stesso pulsante dice **Giorno** quando vuoi tornare indietro.

Per altre scelte, apri le [Impostazioni](/settings#reading), poi **Lettura e aspetto**. Sotto **Modalità**, scegli **Chiara**, **Notte** o **Come il dispositivo**.

## Rendere il testo più leggibile

Nello stesso posto, attiva **Contrasto alto**. Le pagine diventano tutte bianche, o nere di notte, con testo e bordi più scuri di giorno.

## Fermare le animazioni

Attiva **Meno movimento**. Le animazioni si fermano, e le pagine cambiano di colpo.

## Se un interruttore resta attivo

Il telefono o il computer chiede già più contrasto o meno movimento, e il sito lo rispetta. Per cambiarlo, usa le impostazioni del dispositivo.

Per cambiare il carattere e la dimensione del testo nei capitoli, vedi [Impostazioni di lettura](/help/how-to-reading-settings).$w$),
  ('plans-and-free-pro', $w$Piani e Pro gratis$w$, 'Come si fa', false,
   $w$Ci sono tre piani: Gratis, Pro e Premium. I pagamenti non sono ancora partiti, quindi ogni membro usa gratis le funzioni di Premium.

## Vedere il piano di un account

Apri le [Impostazioni](/settings#plan) e trova **Piano**. Dice il nome del piano, perché l’account ce l’ha e in che data finisce.

## Chi ha Pro gratis

- Chi si iscrive con un invito ha Pro gratis per 24 mesi.
- Chiunque si iscriva entro il 31 gennaio 2027 lo ha gratis per 12 mesi.

Pro viene aggiunto quando nasce l’account, quindi non c’è nessun codice da scrivere.

## Confrontare i piani

La [pagina dei piani](/c/plans) mostra che cosa comprende ognuno.

## Che cosa succede a quello che hai già scritto

Le storie e i piani scritti finora restano e si possono ancora modificare, anche quando superano un limite del piano Gratis.$w$),
  ('reporting-and-safety', $w$Segnalazioni e sicurezza$w$, 'Sicurezza', true,
   $w$## Segnalare qualcosa

Ogni storia, capitolo, commento e profilo ha un pulsante **Segnala**. Scegli che cosa non va, aggiungi qualche parola se vuoi e invia. Una persona del nostro team di moderazione legge ogni segnalazione.

Puoi anche [segnalare qualcosa senza un account](/report). Le autorità inviano gli ordini di rimozione con lo stesso modulo.

## Che cosa succede dopo

Un moderatore decide che cosa fare e ti dice perché. Se nascondiamo o rimuoviamo qualcosa, chi l’ha pubblicato riceve una motivazione e può presentare un reclamo. Puoi seguire le tue segnalazioni in [Segnalazioni e decisioni](/my-reports).

## Se sei in pericolo

Se tu o qualcun altro siete in pericolo adesso, chiama il numero di emergenza locale. Nell’UE è il 112.$w$),
  ('rules-walkthrough-1-kindness', $w$Sii gentile$w$, 'Regole della community', true,
   $w$Ogni storia qui è stata scritta da una persona vera. Di’ che cosa ti è piaciuto e che cosa no, parlando del testo, mai di chi l’ha scritto.

Niente insulti, minacce o attacchi di gruppo. Se non lo diresti in faccia a qualcuno, non pubblicarlo.$w$),
  ('rules-walkthrough-2-privacy', $w$Non condividere dati personali$w$, 'Regole della community', true,
   $w$Non condividere il tuo numero di telefono, l’indirizzo email, l’indirizzo di casa o la scuola, e non chiedere a nessuno i suoi.

Se qualcuno ti chiede di continuare la conversazione altrove o di incontrarvi, dillo a un adulto di cui ti fidi e segnalalo.$w$),
  ('rules-walkthrough-3-ratings', $w$Le classificazioni tengono ogni storia al suo posto$w$, 'Regole della community', true,
   $w$Ogni storia ha una classificazione: Per tutti, Giovani adulti o Adulti. Vedi solo le storie adatte alla tua età.

Quando scrivi, scegli la classificazione giusta. Se quella di una storia ti sembra sbagliata, segnalala.$w$),
  ('rules-walkthrough-4-report', $w$Segnala o blocca quando qualcosa non ti convince$w$, 'Regole della community', true,
   $w$Ogni storia, commento, post, messaggio e profilo ha **Segnala**. Il team di moderazione legge ogni segnalazione, e la persona che segnali non viene a sapere chi l’ha inviata.

**Blocca** vuol dire che non vedete più le storie l’uno dell’altro, e che la persona non può trovare il tuo profilo, seguirti o mandarti messaggi. Non riceve nessun avviso.$w$),
  ('warnings-limits-and-appeals', $w$Avvertimenti, limiti e reclami$w$, 'Sicurezza', true,
   $w$Quando qualcosa viola le regole, una persona del nostro team decide che cosa succede. Ti diciamo perché, e puoi presentare un reclamo. Aspettiamo a dirtelo solo quando la legge ce lo chiede, per esempio durante un’indagine della polizia.

## Vedere una decisione

Apri [Segnalazioni e decisioni](/my-reports). Ogni decisione dice che cosa abbiamo fatto, perché, quale regola riguarda e come l’abbiamo scoperto.

## Che cosa fa un’ammonizione

Per la maggior parte delle regole di solito prima avvertiamo. Ogni violazione è un’ammonizione, che resta sull’account per 12 mesi.

1. **Prima ammonizione**: un avvertimento, e spieghiamo che cosa cambiare.
2. **Seconda ammonizione**: un avvertimento e un limite per 7 giorni, per esempio niente commenti o messaggi.
3. **Terza ammonizione**: un avvertimento e una sospensione per 30 giorni. Puoi ancora accedere, leggere, presentare un reclamo e scaricare i tuoi dati. Non puoi pubblicare, commentare o mandare messaggi.
4. Dopo tre ammonizioni, la violazione successiva chiude l’account. Non puoi aprirne un altro finché dura l’espulsione.

Una violazione grave può saltare dei passaggi.

## Quando un account si chiude subito

Qualsiasi violazione può chiudere un account senza avvertimento. Violare la legge o le regole di sicurezza lo fa sempre. Per esempio: danni a un minore, minacce reali, una data di nascita falsa e l’aggirare una verifica dell’età. L’elenco completo è nelle [Regole della community](/legal/guidelines).

## Contestare una decisione

I reclami sono gratuiti. Hai sei mesi dalla decisione.

1. Apri [Segnalazioni e decisioni](/my-reports) e trova la decisione.
2. Premi **Contesta la decisione**.
3. Scrivi perché la decisione è sbagliata e premi **Invia il reclamo**.

Dove possibile, lo esamina un altro moderatore. Ti scriviamo il risultato e i motivi. Se abbiamo sbagliato, annulliamo subito la decisione.

Se non riesci ad accedere, [scrivici](/contact).

Se hai segnalato qualcosa e non condividi la nostra risposta, puoi presentare un reclamo anche tu. [Scrivici](/contact) entro sei mesi.

## Che cosa non facciamo mai

Il nostro team non modifica mai le tue parole e non scrive mai un nuovo titolo al posto tuo.$w$),
  ('writers-rights', $w$I diritti di chi scrive$w$, 'Diritti', false,
   $w$Le storie restano di chi le scrive. Le [condizioni](/legal/terms) lo dicono per esteso; qui trovi le risposte in breve.

## Di chi è quello che scrivo?

Tuo. Conservi il diritto d’autore sulle tue storie, poesie, saggi, commenti, post e immagini, e i tuoi diritti come autore: essere nominato come scegli tu e vedere la tua opera rispettata nella sua integrità.

## Che cosa potete fare se pubblico qui?

Solo mostrare l’opera ai lettori, dove scegli tu. Non possiamo venderla, stamparla, tradurla, usarla per la nostra pubblicità fuori dall’app o darla a qualcun altro. Se un giorno vorremo farlo, te lo chiederemo prima, a parte e per iscritto. C’è un’eccezione: se una storia viene segnalata e il nostro team di moderazione non sa leggere la sua lingua, una macchina può tradurla per il team, solo per decidere sulla segnalazione. Non la usiamo per addestrare l’IA e non permettiamo a nessun altro di farlo.

## Il team può cambiare le mie parole?

No, nemmeno se lo chiedi. Se una parte di una storia viola la legge o le regole, un moderatore può nascondere la storia o togliere esattamente quel passaggio, lasciando “[Rimosso dal team di moderazione]”, e ti dice perché. Puoi [contestare la decisione](/help/reporting-and-safety).

## Chi decide chi può leggere una storia?

Tu. Nelle **Impostazioni della storia**, scegli **Pubblica**, **Solo con il link** (solo chi ha il link) o **Privata**.

## Posso portare con me le mie storie?

Sì, in qualsiasi momento: [Scaricare i dati e le storie](/help/how-to-download-data) ti dà ogni storia in Word e in PDF.

## Posso eliminare tutto?

Sì. [Elimina l’account](/help/how-to-delete-account) e le storie vanno via con lui.$w$)
) as given (page_key, title, section, is_legal, body);

-- Questions: key, question, where it shows, whether it is legal wording, its place and the answer.
select pg_temp.add_translation('question', given.page_key, 'it',
  jsonb_build_object('question', given.question, 'showOn', given.show_on, 'isLegal', given.is_legal,
    'position', given.place, 'answer', given.answer))
from (values
  ('what-is-the-site', $w$Che cos’è {{productName}}?$w$, 'home', false, 0,
   $w${{productName}} è un sito gratuito per leggere e scrivere storie, poesie, opere teatrali e saggi. Chi scrive pubblica un capitolo alla volta e conserva i diritti su quello che scrive. Chi legge commenta una riga, parla nei forum e può leggere per intero {{classicsCount}} classici senza un account. I docenti possono aprire uno spazio privato per una classe.$w$),
  ('is-it-free', $w${{productName}} è gratis?$w$, 'both', false, 1,
   $w$Sì. Leggere, scrivere e commentare restano gratis. Se ti iscrivi entro il 31 gennaio 2027, Pro è gratis per 12 mesi, o per 24 con un link di invito.$w$),
  ('who-owns-my-story', $w$Di chi è una storia?$w$, 'both', false, 2,
   $w$La storia è di chi la scrive. Pubblicarla su {{productName}} dà a {{productName}} solo il permesso di mostrarla, e quel permesso finisce quando chi l’ha scritta la elimina. La stessa storia si può pubblicare anche da qualsiasi altra parte. [Condizioni d’uso](/legal/terms)$w$),
  ('ai-training', $w$Le storie servono ad addestrare l’IA?$w$, 'both', true, 3,
   $w$No. {{productName}} non usa mai le storie per addestrare l’IA e non le vende mai. Il sito dice anche ai crawler dell’IA di non raccogliere i capitoli, come scritto nelle Condizioni d’uso. [Condizioni d’uso](/legal/terms)$w$),
  ('who-can-join', $w$Chi può iscriversi?$w$, 'both', true, 4,
   $w$Può iscriversi chiunque abbia l’età richiesta nel suo paese, e l’età cambia da un paese all’altro. Per alcuni membri più giovani serve anche il consenso di un genitore o tutore. Nel Regno Unito, in Australia e in Brasile c’è in più una verifica dell’età.$w$),
  ('age-check', $w$Come controllate l’età?$w$, 'both', true, 5,
   $w$Quando ti iscrivi indichi la data di nascita completa. Una data falsa porta alla chiusura dell’account. Nel Regno Unito, in Australia e in Brasile c’è in più una verifica dell’età.$w$),
  ('keeping-safe', $w$Come proteggete le persone?$w$, 'both', true, 6,
   $w$Una persona legge ogni segnalazione e spiega la decisione. Le classificazioni nascondono le storie non adatte all’età di chi legge. Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni.$w$),
  ('how-do-ads-work', $w$C’è pubblicità?$w$, 'both', false, 7,
   $w$Al momento non c’è pubblicità. Se tornerà, non sarà mai personalizzata e non comparirà mai in una storia o in una classe.$w$),
  ('class-space', $w$Che cos’è uno spazio classe?$w$, 'both', false, 8,
   $w$Uno spazio classe è uno spazio privato per una sola classe di scuola. Gli studenti entrano con un codice che ricevono dal docente, e nessuno fuori dalla classe può vederlo. Gli spazi classe non mostrano mai pubblicità.$w$),
  ('read-without-account', $w$Posso leggere senza un account?$w$, 'both', false, 9,
   $w$Sì, in parte. I classici si aprono per intero. Le altre storie mostrano l’inizio di ogni capitolo, e un account gratis apre il resto. In più dà i commenti, la possibilità di seguire autori e storie e una biblioteca.$w$),
  ('pro-and-premium', $w$Che cosa aggiungono Pro e Premium?$w$, 'both', false, 10,
   $w$Pro aggiunge altri elenchi di lettura, una cronologia delle versioni più lunga e statistiche più complete sulle storie. Premium non ha pubblicità né limiti. La lettura offline arriva con le app. Finché i piani non partono, ogni membro ha gratis tutte le funzioni di Premium.

[Vedi i piani](/c/plans)$w$)
) as given (page_key, question, show_on, is_legal, place, answer);

-- The home page: every part that is drawn. The retired parts (points, bands and cards from before the
-- new look) stay out, and cms_is_fully_translated() doesn't ask for them.
select pg_temp.add_translation('home_page', 'home', 'it', $w${
  "lede": "Scrivi e pubblica online storie, poesie e saggi, un capitolo alla volta. Leggi gratis quello che scrivono gli altri e migliaia di classici.",
  "stay": {
    "note": "A questa riga mi sono dovuta fermare.",
    "cards": [
      {
        "body": "{{classicsCount}} classici, da Dante a Manzoni. Puoi leggerli senza un account.",
        "link": "Scopri i classici",
        "title": "Leggi i classici gratis"
      },
      {
        "body": "Aspettati di tutto: chi legge lascia pareri che rendono un po’ più bello il tuo mondo immaginario.",
        "link": "Come funzionano i commenti",
        "title": "Pareri su una sola riga"
      },
      {
        "body": "Gli studenti imparano il mestiere di scrivere.",
        "link": "Per i docenti",
        "title": "Fatto per le classi"
      }
    ],
    "answer": "Grazie! È stata la più difficile da scrivere.",
    "heading": "Che cosa hai, gratis"
  },
  "steps": {
    "items": [
      {
        "body": "Con Google, Microsoft, Discord o un indirizzo email. L’età minima cambia da paese a paese.",
        "title": "Iscriviti gratis"
      },
      {
        "body": "Trova storie che fanno per te.",
        "title": "Scegli i generi"
      },
      {
        "body": "Leggine uno, o iniziane uno. Pubblica quando vuoi.",
        "title": "Leggi o scrivi il primo capitolo"
      }
    ],
    "button": "Iscriviti gratis",
    "heading": "Inizia in 3 passi"
  },
  "search": {
    "title": "Leggi e scrivi storie e poesie online, gratis",
    "hidden": false,
    "description": "Leggi gratis online storie, poesie e classici. Scrivi una storia, pubblicala capitolo dopo capitolo e parlane con chi la legge."
  },
  "closing": {
    "body": "Non importa se non sai da dove cominciare. Le guide di scrittura gratuite mostrano come iniziare una storia, scrivere dialoghi, chiudere un capitolo e preparare il testo per la pubblicazione.",
    "heading": "Ogni storia comincia ingarbugliata.",
    "primaryButton": "Inizia a scrivere",
    "secondaryButton": "Leggi le guide di scrittura"
  },
  "eyebrow": "",
  "heroNote": "Leggere e scrivere è gratis.",
  "factsLine": "Commenti su ogni riga · Le storie non addestrano l’IA · Iscrizione gratis",
  "storyParts": {
    "lede": "Scopri che cosa può fare {{productName}}.",
    "read": {
      "tab": "Leggi",
      "body": "Leggi ovunque ti trovi. Iscriviti oggi e il segnalibro resta alla pagina giusta.",
      "link": "Inizia a leggere",
      "heading": "Leggi storie gratis online, capitolo dopo capitolo"
    },
    "write": {
      "tab": "Scrivi",
      "body": "Hai una storia ferma nelle note del telefono? Dalle una copertina e pubblica il primo capitolo. O condividi la ricetta segreta della nonna.",
      "link": "Scopri come si scrive qui",
      "button": "Tienilo: iscriviti gratis",
      "heading": "Scrivi e condividi le tue storie online"
    },
    "classes": {
      "tab": "Classi",
      "body": "Alternare lettura e scrittura fa crescere la fantasia e il vocabolario degli studenti. Uno spazio per docenti di lingue, corsi di scrittura e scuole.",
      "link": "Per i docenti",
      "figure": "10",
      "points": [
        "Compiti",
        "Concorsi",
        "Attestati"
      ],
      "heading": "Uno spazio di scrittura privato per ogni classe",
      "figureLabel": "punti di classe a settimana per i testi che si distinguono"
    },
    "heading": "Tutto quello che serve a una storia",
    "together": {
      "tab": "Insieme",
      "body": "Rendi migliore la giornata di chi scrive. Racconta che cosa ti è piaciuto e che cosa può migliorare. Nei forum chi scrive scambia pareri e parla dei testi a cui sta lavorando.",
      "line": "L’ultima lettera era per lei.",
      "link": "Vai a Insieme",
      "note": "Questa non me l’aspettavo.",
      "answer": "Grazie! L’ho riscritta quattro volte.",
      "heading": "Di’ la tua a chi ha scritto la storia che ami",
      "lineRest": "Le altre le aveva lette in ordine, una ogni sera, per un anno."
    }
  },
  "headlineFirst": "Leggi di più. Scrivi di più.",
  "primaryButton": "Inizia a scrivere",
  "headlineSecond": "Parlane.",
  "secondaryButton": "Inizia a leggere",
  "questionsHeading": "Prima di iscriverti"
}$w$::jsonb);

-- Every migration of a new database runs in one session, so the next language can make its own.
-- The Guides page and its areas: the place in the list ("order") is the English one's.
select pg_temp.add_translation('guide_area', given.page_key, 'it',
  jsonb_build_object('order', given.place, 'title', given.title, 'summary', given.summary))
from (values
  ('home', 0, 'Guide alla scrittura',
   'Guide brevi e pratiche per scrivere storie, poesie e opere teatrali, ognuna con un esercizio da provare.'),
  ('start', 1, 'Primi passi',
   'Cominciare una storia, trovare un’idea e andare avanti.'),
  ('characters', 2, 'Personaggi',
   'Personaggi a cui ci si affeziona: che cosa vogliono, che cosa li ostacola e che cosa potrebbero perdere.'),
  ('scenes-and-structure', 3, 'Scene e struttura',
   'Dialoghi, mostrare e raccontare, e scene che fanno avanzare la storia.'),
  ('serial-writing', 4, 'Scrivere a puntate',
   'Capitoli che si leggono fino in fondo e finali che fanno venire voglia del successivo.'),
  ('poems-plays-non-fiction', 5, 'Poesie, teatro e non-fiction',
   'Prime poesie, opere teatrali e storie vere, ognuna con una forma tutta sua.'),
  ('edit-and-share', 6, 'Rivedere e condividere',
   'Rivedere la propria bozza, e dare e ricevere commenti utili.')
) as given (page_key, place, title, summary);

drop function pg_temp.add_translation(text, text, text, jsonb);

/* ---------- 4. The forums ---------- */

-- Found by their address. A forum that staff removed or renamed the address of is skipped.
insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
select forums.id, 'it', given.name, given.description, given.posting_hint
from (values
  ('community', 'Community', '',
   ''),
  ('writing-craft', 'Il mestiere di scrivere', '',
   ''),
  ('reading', 'Lettura', '',
   ''),
  ('introductions', 'Presentazioni', 'Saluta e racconta che cosa scrivi',
   ''),
  ('first-chapters', 'Primi capitoli', 'Inizi e prime 1.000 parole di una storia',
   'In Primi capitoli pubblica al massimo 2.000 parole per volta e scrivi che tipo di commenti cerchi.'),
  ('fantasy-and-sci-fi-openings', 'Inizi fantasy e di fantascienza', '',
   ''),
  ('school-and-everyday-life', 'Scuola e vita di tutti i giorni', '',
   ''),
  ('long-reads', 'Testi lunghi (oltre 3.000 parole)', '',
   ''),
  ('poetry-swaps', 'Scambio di poesie', '',
   ''),
  ('feedback-swap', 'Scambio di pareri', 'Scambiatevi i capitoli e datevi pareri sinceri',
   ''),
  ('worldbuilding', 'Creazione di mondi', 'Mappe, sistemi di magia e luoghi inventati',
   ''),
  ('language-help', 'Aiuto con la lingua', 'Grammatica, segni diacritici e scrittura in rumeno o in inglese',
   ''),
  ('book-talk', 'Parliamo di libri', 'Che cosa leggi e che cosa ne pensi',
   ''),
  ('school-reading-list', 'Letture per la scuola', 'Per parlare dei libri da leggere per la scuola',
   ''),
  ('contests', 'Concorsi', 'Concorsi di scrittura, spunti e sfide',
   ''),
  ('essays-and-true-stories', 'Saggi e storie vere', '',
   ''),
  ('essays-and-opinion', 'Saggi e opinioni', 'Saggi personali, testi di opinione e come costruire un’argomentazione',
   ''),
  ('true-stories-and-memoir', 'Storie vere e memorie', 'Scrivere della propria vita, della famiglia e dei luoghi che si conoscono',
   ''),
  ('help-and-ideas', 'Aiuto e idee', 'Domande sull’app, segnalazioni di errori e idee per nuove funzioni',
   '')
) as given (slug, name, description, posting_hint)
join public.forums on forums.slug = given.slug and forums.space_id is null
where not exists (
  select 1 from public.forum_names as present
  where present.forum_id = forums.id and present.language_code = 'it'
);

/* ---------- 5. The offer banner ---------- */

-- The Italian line starts and ends with the English line that says the same. Without an English line
-- there is no offer, so nothing is added.
insert into public.join_prompt_promotions (placement, language_code, words, shows_from, ends_at)
select english.placement, 'it', $w$Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi.$w$, english.shows_from, english.ends_at
from public.join_prompt_promotions as english
where english.placement in ('offer_banner', 'join_prompt') and english.language_code = 'en'
  and english.words = 'Join by 31 January 2027: Pro free for 12 months.'
  and not exists (
    select 1 from public.join_prompt_promotions as present
    where present.placement = english.placement and present.language_code = 'it'
  );

/* ---------- The words of the pages at /c/ ---------- */

-- Plans, About us and the other landing pages keep each language's words beside the English ones, in
-- every block and in the search fields (S1-E18-21). Each row names the page, the fingerprint (md5) of
-- the English words a block holds, and the Italian words for it. A block whose English a member of
-- staff changed in the meantime has another fingerprint: it stays as it is, readers get the whole
-- English page, and the page builder shows staff which texts are missing.
create temporary table landing_words (page_slug text, english_md5 text, words jsonb) on commit drop;
insert into landing_words (page_slug, english_md5, words) values
  ('about', '7a463916a928b9b7dd350b36ce35a0c6', '{"intro": "{{productName}} è una casa gratuita per storie, poesie, testi teatrali e saggistica. Chi scrive pubblica un capitolo alla volta, i lettori seguono e ne parlano, e i docenti aprono uno spazio privato per la classe. Ecco chi lo fa, perché esiste e dove va.", "title": "Ogni storia nasce", "button_label": "Segui il filo", "showcase_alt": "Storie su {{productName}}, mescolate a ogni visita", "title_accent": "ingarbugliata."}'),
  ('about', '54a790c2b12719ea81119e7bfa80a7d9', '{"values": "Liberi di creare | Storie, poesie, testi teatrali e saggi, di qualsiasi genere e in qualsiasi lingua. Scrivi quello che scriveresti solo tu, e tieni ogni diritto. | notebook | Foto: Nasim Keshmiri su Unsplash\nAttenti alla privacy | Fatto in Europa, con la privacy europea. Nessuna pubblicità che ti traccia, nessun dato venduto, e le storie dei membri non addestrano mai l’IA. | journal | Foto: Tamika Rybinski su Unsplash\nFissati con il futuro | Oggi siamo alla prima di sette tappe. Costruiamo per la penna che sarai tra dieci anni, e per i lettori che non ti hanno ancora trovato. | road | Foto: Rafael Peier su Unsplash", "vision": "Un mondo in cui chiunque può scrivere, chiunque può leggere e chi scrive conserva quello che crea.", "heading": "Missione, visione e valori", "mission": "Far incontrare chi scrive e chi legge, in un posto dove coltivare l’arte della letteratura.", "vision_label": "La nostra visione", "mission_label": "La nostra missione"}'),
  ('about', '7161f78589e1fa128e6b8b5a0fee19be', '{"body": "Una persona legge ogni messaggio e risponde via email.", "heading": "Domande o idee?", "button_label": "Contattaci"}'),
  ('about', 'c4becf7a05dbce24b6aeb073276b5d06', '{"intro": "Se riusciamo a pronunciare Häagen-Dazs, riesci a pronunciare anche {{productName}}. Guarda che cosa vuol dire. È rumeno.", "quote": "Ogni storia nasce come un groviglio di idee; qui diventa un filo che qualcuno può seguire.", "heading": "Che cosa c’è in un nome", "meanings": "Gomitolo di lana | Un ghem è un piccolo gomitolo. Aggiungi -otoc e diventa ancora più piccolo e morbido. | yarn\nBatuffolo di lanugine | Un {{productName}} è una pallina di lanugine, di quelle che si trovano in fondo a una tasca. | fluff\nGatto acciambellato | Un gatto che dorme acciambellato, raccolto in un {{productName}}. | cat\nFoglio appallottolato | Una pagina strappata da un quaderno, accartocciata e buttata via. Molta scrittura comincia da quella pagina. | paper"}'),
  ('about', 'aa041ebe7d6bb335f3463e4d1a6e7f63', '{"body": "Volevo fare lo scrittore o il giornalista. Sui forum, degli sconosciuti leggevano i miei capitoli, discutevano dei miei personaggi e aspettavano il capitolo dopo. Per un adolescente in Romania era un mondo tutto nuovo.\nAnni dopo mi sono messo a scrivere un libro mio e non ho trovato un solo posto che facesse tutto: scrivere, pianificare, trovare lettori e parlare dei capitoli. E tenere i miei diritti, senza la paura che qualcuno copiasse quello che scrivevo. Per questo ho iniziato a costruirne uno.\nCostruisco {{productName}} per quel ragazzo di 14 anni, e per chiunque abbia una storia persa da qualche parte. Mi piacerebbe che le persone aprissero {{productName}} in viaggio, in pausa o mentre aspettano che arrivi il loro appuntamento, invece di scorrere brutte notizie sul telefono. E che un giorno dicessero: è qui che ho trovato la mia voce.", "name": "Robert", "role": "Fondatore", "quote": "Ho iniziato a scrivere a 14 anni. Il posto che me l’ha fatto sembrare possibile era un forum di fan fiction su Harry Potter.", "photo_alt": "Robert, il fondatore di {{productName}}, sorridente, con gli occhiali e un maglione rosa su sfondo verde."}'),
  ('about', '476e55a23613dad3aa655374708bb9de', '{"body": "Da qualsiasi parte veniamo e in qualsiasi cosa crediamo, tutti vogliamo essere ascoltati. Vieni a condividere i tuoi pensieri con chi ti capisce.", "heading": "Ti presentiamo Robert", "statement": "{{productName}} è costruito, guidato e posseduto da una persona **migrante** e **LGBTQIA+**.", "fact_lines": "globe | Rumeno, vive in Svezia da sei anni.\nheart | Apertamente queer. Ha fatto volontariato per CinemaQueer, il festival di cinema queer di Stoccolma.\ncap | Ha studiato sociologia (Coventry), antropologia sociale (Stoccolma, con una tesi sulle donne rumene emigrate all’estero) e media, democrazia e diritti umani (Linnaeus). Ora studia management a Stoccolma.\nchat | Ha lavorato nelle risorse umane, nella cultura aziendale e nella comunicazione interna di aziende globali, scrivendo per colleghi in più di 30 paesi.\nlanguages | Parla rumeno, inglese, francese e spagnolo. Sta imparando lo svedese.", "link_label": "Robert su LinkedIn"}'),
  ('about', '716b105495a6a16be85a3be08dd65ed1', '{"body": "Ogni anno meno giovani leggono per piacere, e milioni di persone non hanno mai imparato a leggere. La ricerca indica una via d’uscita: lettura e scrittura migliorano insieme. Per questo {{productName}} le mette nello stesso posto. Scrivi un capitolo, trova lettori, poi leggi chi scrive accanto a te.", "heading": "Perché è importante", "numbers": "28 | punti persi in lettura nei paesi OCSE dal 2015, il valore più basso mai misurato da PISA (OCSE, 2026).\n754 mln | di adulti nel mondo non sanno leggere. Quasi due su tre sono donne (Nazioni Unite, 2025).\n1 su 3 | dei ragazzi tra gli 8 e i 18 anni nel Regno Unito ama leggere, il valore più basso in 20 anni (National Literacy Trust, 2025).\n2 → 1 | Le lezioni che uniscono lettura e scrittura migliorano entrambe (Graham et al., 2018).", "sources": "OCSE, 2026 | https://www.oecd.org/en/publications/pisa-2025-results-volume-i_73451bc5-en.html\nNazioni Unite, 2025 | https://unstats.un.org/sdgs/report/2025/Goal-04/\nNational Literacy Trust, 2025 | https://literacytrust.org.uk/research-services/research-reports/children-and-young-peoples-reading-in-2025\nGraham et al., 2018 | https://doi.org/10.1002/rrq.194"}'),
  ('about', '303780b18e13a7e63cbcd5149e94ac6d', '{"note": "{{productName}} sostiene gli Obiettivi di sviluppo sostenibile delle Nazioni Unite.", "goals": "4 | Istruzione di qualità | Storie gratis, guide e spazi classe privati aiutano i giovani a leggere di più e a scrivere meglio. **Traguardi 4.6 e 4.7:** alfabetizzazione e apprendimento per tutti.\n5 | Parità di genere | Quasi due adulti su tre che non sanno leggere sono donne. Un posto gratuito per leggere e scrivere, moderato da persone, aiuta a colmare questo divario. **Traguardo 5.b:** tecnologia che dà più forza alle donne.\n8 | Lavoro dignitoso e crescita economica | Chi scrive conserva ogni diritto sulla propria opera, e le prossime tappe portano lavoro pagato ad autori, editor e freelance. **Traguardo 8.3:** creatività e piccole imprese creative.\n10 | Ridurre le disuguaglianze | Leggere e scrivere è gratis, in qualsiasi lingua, da qualsiasi paese. Creato da un fondatore migrante e queer, per chi spesso resta escluso. **Traguardo 10.2:** inclusione per tutti.\n16 | Pace, giustizia e istituzioni solide | Libertà di espressione con persone che moderano, una redazione in arrivo e una biblioteca pubblica gratuita alla fine della strada. **Traguardo 16.10:** accesso pubblico alle informazioni.", "intro": "Cinque degli Obiettivi di sviluppo sostenibile delle Nazioni Unite corrispondono a quello che {{productName}} fa ogni giorno. Ecco come.", "heading": "Gli obiettivi ONU per cui lavoriamo", "link_label": "Scopri gli obiettivi"}'),
  ('about', '64f3dc066e75262c35abdea4d3628f03', '{"intro": "Guarda a che punto siamo, la strada fatta e dove stiamo andando.", "stops": "pen | 14 anni | Un forum di fan fiction | Robert pubblica capitoli e degli sconosciuti li leggono. L’idea diventa scrivere insieme ai lettori.\nbook | Anni dopo | Un libro, e nessun posto che basti | Scrittura, piano, lettori e diritti erano sparsi tra troppi strumenti. Così inizia a costruirne uno.\npin | Tappa 1 · Adesso | La piattaforma | Scrittura, lettura, commenti, forum, messaggi privati e spazi classe, più {{classicsCount}} classici gratis accanto alle nuove storie. Aperta a chi scrive ovunque, fatta in Europa con la privacy europea. | now\nnews | Tappa 2 | Redazione | Saggi, opinioni e giornalismo hanno una sezione tutta loro, e chi scrive manda newsletter senza dare la propria email personale.\nhands | Tappa 3 | Freelance | Editor, traduttori e ghostwriter trovano lavoro pagato con gli autori, e i clienti possono commissionare sceneggiature e testi teatrali. Il denaro passa da un fornitore autorizzato.\nbuilding | Tappa 4 | Case editrici | Le case editrici cercano nuovi autori e mandano offerte. Gli autori scelgono, e possono sempre pubblicare altrove.\nbookmark | Tappa 5 | Il nostro marchio editoriale | Una casa editrice a cui gli autori si candidano. Paga l’editor, la grafica e la promozione di ogni libro che accetta, e più avanti apre giornali, un paese alla volta.\ncap | Tappa 6 | Università | Preprint aperti, una bacheca per i posti di dottorato e riviste con la loro revisione tra pari.\nlibrary | Tappa 7 | Una biblioteca gratuita | Un’organizzazione senza scopo di lucro separata, per una biblioteca digitale gratuita aperta a ogni bambino in età scolare, una scuola di lettura e, un giorno, un’università gratuita.", "heading": "La strada fatta, e quella che viene", "end_when": "Poi", "end_title": "Non ancora scritto", "end_words": "Non sappiamo ancora che cosa viene dopo la biblioteca. Ma qualcosa verrà di sicuro, e puoi aiutarci a farlo succedere.", "here_label": "Siamo qui"}'),
  ('about', '8e8cad7ee5e1a53c18bfae628358597f', '{"tiles": "key | I diritti restano a chi scrive | Ogni storia è della persona che l’ha scritta. Puoi pubblicarla da qualsiasi altra parte, scaricarla o eliminarla in qualsiasi momento.\nno_ai | Le storie non addestrano mai l’IA | Le storie dei membri non vengono mai usate per addestrare l’IA, e non vengono mai vendute o cedute per farlo.\neye_off | La pubblicità non segue mai nessuno | Gli annunci non sono mai personalizzati, mai dentro una storia e mai negli spazi classe.\nperson_check | A moderare sono persone, non bot | Una persona legge ogni segnalazione, decide che cosa succede e dice perché.", "heading": "Le nostre promesse"}'),
  ('about', '9f8723eb25b183815e366dd4d643e8d3', '{"body": "{{productName}} è stato fondato da Robert ed è fatto da un piccolo team indipendente. Le idee e i pareri dei membri entrano direttamente in quello che costruiamo dopo.\n{{productName}} non guadagna ancora niente, quindi ogni aiuto conta. Ecco quattro modi per partecipare.", "ways": "pen | Scrivi, leggi e condividi | Pubblica un capitolo, lascia un commento a una riga che ti è piaciuta e manda una storia a un amico. Ogni lettore che resta rende possibile la prossima tappa.\ncode | Offri una competenza | Design, programmazione, traduzione, illustrazione, marketing, moderazione o diritto. Dicci che cosa sai fare e quante ore hai, e troviamo il modo.\nhands | Diventa partner | Scuole, biblioteche, case editrici, gruppi di scrittura e associazioni per la lettura: organizziamo insieme uno spazio classe, un concorso o un programma di lettura.\ncoins | Finanzia la prossima tappa | Enti che danno contributi, business angel e fondi a impatto sociale che tengono alla lettura: vorremmo mostrarvi il piano per le sette tappe.", "heading": "Fatto da un piccolo team, con le idee dei membri", "button_label": "Scrivi a {{contactEmail}}"}'),
  ('about', '5cd9a88f9523374408244ae3cd38aeeb', '{"title": "Chi siamo: una casa per chi scrive e chi legge", "description": "Un sito gratuito per storie, poesie, testi teatrali e saggistica, dove chi scrive conserva i diritti e a moderare sono persone."}'),
  ('apps', 'd8f9abb7d22a29d730ea2ade5983df18', '{"intro": "Oggi {{productName}} è un sito web. Poi arrivano le app per telefono, tablet e computer.", "title": "Le app"}'),
  ('apps', '7b9ec399af30f4f40893fef84ca8a51b', '{"entries": [{"body": "L’account creato sul sito funziona anche nelle app.", "title": "Un solo account"}, {"body": "Tutto quello che scrivi o salvi sul sito si ritrova nelle app.", "title": "Le stesse storie"}], "heading": "Che cosa aspettarsi"}'),
  ('apps', '14ab227f87ed3e5209fa81daedb58ecf', '{"body": "Leggi e scrivi nel browser, già da oggi.", "heading": "Inizia dal sito", "button_label": "Inizia a leggere"}'),
  ('book-clubs', '3281c77487d1b09a25763f03bffa54cd', '{"intro": "Dagli un nome, scegli un colore e scrivi le regole. Si apre subito.", "title": "Crea un gruppo di lettura o di scrittura online", "button_label": "Crea uno spazio"}'),
  ('book-clubs', 'bdc62d8eb5269e6a21fce03fd65130b1', '{"body": "Un libro al mese, al ritmo di chi se la prende più comoda.", "heading": "Il club della lettura senza fretta", "owner_name": "inkwolf", "space_rules": "Di’ a che capitolo sei.\nNiente finali nel titolo.\nNon hai finito il libro? Vieni lo stesso.", "thread_lines": "Leggi prima questo: come funziona il club | inkwolf | pinned\nCapitoli da 1 a 5: di chi ci fidiamo? | bookfox | ultima risposta ieri\nIo sono ancora al capitolo 2 | teo_ink | ultima risposta oggi"}'),
  ('book-clubs', '754ed2df9987509b5c14d913b362eb67', '{"cards": "Un gruppo di lettura | Un libro, una discussione per capitolo e una regola contro gli spoiler. | list | Capitoli da 1 a 5 ; Capitoli da 6 a 10 | yellow\nUn gruppo di scrittura | Pubblica un capitolo, leggi un capitolo, di’ una cosa utile. | message | Chi legge il mio questa settimana? ; Il tuo lo leggo domenica. | pink\nI lettori di una storia | Chi la scrive apre uno spazio per le persone che la seguono. | cover | Il coro della miniera di sale | green\nUn aiuto per moderare | Scegli chi modera e che cosa può fare ogni persona. | checks | Rispondere alle richieste ; Rimuovere un post | sky", "heading": "Gruppi di lettura e di scrittura, ognuno nel suo spazio"}'),
  ('book-clubs', '7510f6a7cd6a941734223cd5bc455df0', '{"entries": [{"body": "Con Google, Microsoft, Discord o un indirizzo email. L’età minima cambia da paese a paese.", "title": "Iscriviti gratis"}, {"body": "Bastano un nome, un colore e tre regole.", "title": "Crea uno spazio"}, {"body": "Alle due persone che dicono sempre di sì.", "title": "Manda il link"}], "heading": "Inizia in 3 passi"}'),
  ('book-clubs', '350e6d2d59203e05e7a595ff85c49283', '{"items": [{"answer": "Chiunque può leggere uno spazio per membri dai 16 anni in su. I membri con meno di 16 anni hanno spazi separati, e chi gestisce ognuno sceglie chi lo legge.", "question": "Chi può leggere uno spazio?"}, {"answer": "Lo decide chi gestisce lo spazio: si entra subito o su richiesta, ed è la stessa persona a scegliere chi può pubblicare.", "question": "Chi può entrare e pubblicare?"}, {"answer": "Sì. Ogni membro può creare uno spazio.", "question": "È gratis?"}, {"answer": "Sì, a qualcuno che già lo modera.", "question": "Posso affidare lo spazio a un’altra persona?"}], "heading": "Prima di aprire la porta"}'),
  ('book-clubs', '4adb3f3f80ac683316084258b6c9fa4d', '{"links": "Leggere | Trova il prossimo libro | /c/read\nCommunity | Vedi come funzionano i commenti | /c/together", "heading": "Altre cose da provare"}'),
  ('book-clubs', '5eaaf0627345c9f94272f98bdc45edc4', '{"body": "Crea uno spazio e manda un link.", "heading": "In due si è già un gruppo", "second_label": "Vedi i forum"}'),
  ('book-clubs', '84d0905cf499f387c0257d2a0755dd06', '{"title": "Crea un gruppo di lettura o di scrittura online", "description": "Crea uno spazio per un libro, una serie o un gruppo di scrittura. Scegli chi entra e chi pubblica, scrivi le regole e parla delle storie. Gratis."}'),
  ('cookbooks', '40ba001148cbf8f6199ff2bab8d43c69', '{"intro": "Cambia le porzioni qui sotto. Le quantità si adattano da sole.", "title": "Scrivi un ricettario online, una ricetta alla volta", "button_label": "Iscriviti gratis", "member_button_label": "Inizia un ricettario"}'),
  ('cookbooks', 'e4fff643d62c5bf07a4fc2d07088c32e', '{"serves": "4", "heading": "La zuppa di fagioli della nonna", "ingredients": "300 | g | fagioli bianchi secchi\n2 |  | cipolle\n2 |  | carote\n2 | tbsp | concentrato di pomodoro\n2 | l | acqua", "recipe_steps": "Lascia i fagioli in acqua fredda per tutta la notte, poi scolali.\nCoprili con acqua pulita e falli bollire forte per 10 minuti. Scolali di nuovo. | 10\nAggiungi le verdure e l’acqua misurata. Cuoci a fuoco lento finché i fagioli sono teneri. | 60\nUnisci il concentrato di pomodoro e aggiungi il sale alla fine."}'),
  ('cookbooks', '7810787cceeb4d374d0f2b346364e9bc', '{"body": "Testo grande e timer, da leggere anche dall’altra parte della cucina.", "heading": "In cucina, un passaggio alla volta", "recipe_steps": "Lascia i fagioli in acqua fredda per tutta la notte, poi scolali.\nCoprili con acqua pulita e falli bollire forte per 10 minuti. Scolali di nuovo. | 10\nAggiungi le verdure e l’acqua misurata. Cuoci a fuoco lento finché i fagioli sono teneri. | 60 | start\nUnisci il concentrato di pomodoro e aggiungi il sale alla fine."}'),
  ('cookbooks', 'c959c861687d5fcb91184bd549357043', '{"body": "Materiali, attrezzi e note di sicurezza vengono prima. Con oggetti taglienti, calore o sostanze chimiche serve sempre una nota di sicurezza.", "parts": "Materiali | Colla per legno, un panno\nAttrezzi | Cacciavite, due morsetti\nSicurezza | Apri una finestra mentre la colla asciuga.", "title": "Aggiustare una sedia che traballa", "heading": "Guide pratiche, con la sicurezza prima del primo passaggio"}'),
  ('cookbooks', 'a747310cb69b596ce2f42227bc40f3cd', '{"cards": "Riquadri da compilare | Porzioni, tempi, ingredienti, passaggi e consigli. Non c’è niente da impaginare. | checks | Porzioni ; Ingredienti ; Passaggi | sky\nUna pagina di carta | Ogni ricetta si stampa su una pagina. I membri possono stampare tutto il libro, con l’indice. | list | Zuppe ; Pranzo della domenica ; Dolci con le mele | pink", "heading": "Un ricettario di famiglia che si usa davvero"}'),
  ('cookbooks', '10594e01de2329d4eb55c12e6b490be1', '{"entries": [{"body": "Con Google, Microsoft, Discord o un indirizzo email. L’età minima cambia da paese a paese.", "title": "Iscriviti gratis"}, {"body": "I riquadri sono già pronti.", "title": "Scegli Ricettario o Guida pratica"}, {"body": "Comincia da quella che ti chiedono sempre.", "title": "Scrivi una ricetta"}], "heading": "Inizia in 3 passi"}'),
  ('cookbooks', '6db39093e98699b4e9c55b33a768bceb', '{"items": [{"answer": "Inizia un ricettario, aggiungi una ricetta come capitolo e pubblicala quando è pronta. Fino ad allora resta privata.", "question": "Come faccio un ricettario di famiglia?"}, {"answer": "Sì. Puoi stampare una sola ricetta o tutto il libro con l’indice.", "question": "Posso stamparlo?"}, {"answer": "Sì, da 1 a 99, e le quantità cambiano di conseguenza.", "question": "I lettori possono cambiare le porzioni?"}, {"answer": "No. Di ogni ricetta risponde chi la scrive, e qualsiasi lettore può segnalare un errore.", "question": "Provate voi le ricette?"}], "heading": "Prima di metterti ai fornelli"}'),
  ('cookbooks', 'd9360fa89040458fce82bc3875c4c9f8', '{"links": "Scrivere | Tutti i formati in un solo editor | /c/write\nPer docenti | Una guida pratica come compito | /c/teachers", "heading": "Altre cose da provare"}'),
  ('cookbooks', 'ce5001c3294eddc746637249a5906de2', '{"body": "", "heading": "Scrivi la ricetta che ti chiedono tutti", "second_label": "Vedi come si scrive qui"}'),
  ('cookbooks', '45e474ffbde1b1aa4a1fe6387a1b2c32', '{"title": "Scrivi un ricettario o una guida pratica online", "description": "Scrivi ricette e guide pratiche online, passo dopo passo. I lettori cambiano le porzioni e seguono un passaggio alla volta. È gratis."}'),
  ('partners', 'f779f7545eb8e7c69f58d9b586aeb744', '{"intro": "Scuole, biblioteche, case editrici e sponsor: raccontateci che cosa avete in mente.", "title": "Lavorate con noi"}'),
  ('partners', '2e66d23e5efad9f43db018816911f389', '{"entries": [{"body": "Spazi classe privati in cui gli studenti scrivono e leggono i lavori dei compagni, con un docente responsabile.", "title": "Scuole"}, {"body": "Mesi della scrittura, spunti e concorsi per i lettori.", "title": "Biblioteche e festival"}, {"body": "Annunci adatti alla pagina, uguali per tutti, mai dentro una storia.", "title": "Sponsor"}], "heading": "Con chi lavoriamo"}'),
  ('partners', 'a7c7593f116d3605999a93c12f28e158', '{"body": "Una persona legge ogni messaggio.", "heading": "Mettetevi in contatto", "button_label": "Contattaci"}'),
  ('plans', '23e822a590afdd68bdbfd6c1d791972f', '{"intro": "Gratis resta gratis. Per ora Premium è aperto a tutti. Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi.", "title": "I piani Gratis, Pro e Premium.", "button_label": "Iscriviti gratis", "title_accent": "Pro e Premium arrivano presto.", "member_button_label": "Torna a leggere"}'),
  ('plans', 'c2038fe3ec88e3f4491f3fac634e38b1', '{"plans": "## Gratis | Già aperto\nLeggere, scrivere e commentare\nEntrare in forum e spazi\n3 librerie da 10 storie\nStatistiche per 30 giorni\nCronologia delle versioni per 14 giorni\n## Pro | In arrivo | Tutto quello di Gratis, più:\n10 librerie, senza limite di storie\n30 capitoli offline, quando usciranno le app\nStatistiche per 12 mesi, con lettura fino in fondo e paesi\nCronologia delle versioni per 30 giorni\nStory Atlas per 2 serie\n## Premium | Aperto a ogni membro durante la prova | Tutto quello di Pro, più:\nNessuna pubblicità\nLibrerie senza limiti\nCapitoli offline senza limiti\nStory Atlas per ogni serie\nCronologia completa delle versioni\nTutte le statistiche, da scaricare in CSV", "heading": "Che cosa dà ogni piano"}'),
  ('plans', '36576572d31baac19f5a421451327ff7', '{"note": "Per ora la pubblicità è in pausa. Quando tornerà, non sarà mai personalizzata.", "rows": "# Lettura\nStorie e classici | Nuove storie e {{classicsCount}} classici | ✓ | ✓ | ✓\nLibrerie | Private finché non le condividi | 3 librerie da 10 storie | 10 librerie, senza limite di storie | Senza limiti\nCapitoli offline | Nelle app, quando usciranno | ✗ | 30 capitoli | Senza limiti\nNessuna pubblicità | Niente tra te e la pagina dopo | ✗ | ✗ | ✓\n# Scrittura\nScrivere, pubblicare e parlare | Capitoli, commenti alle righe, forum e spazi | ✓ | ✓ | ✓\nCronologia delle versioni | Riporta indietro qualsiasi bozza | 14 giorni | 30 giorni | Ogni versione\nStory Atlas | Personaggi, luoghi, idee e atti accanto alla bozza | Ogni parte, con limiti | Più spazio che in Gratis | Senza limiti | Parti: Personaggi, Mondo della storia, Idee, Filo narrativo, Piani dei capitoli e pagina Promozione, in ogni piano e su ogni dispositivo. Gratis: fino a 5 personaggi per storia, 3 gruppi di dettagli per personaggio, 30 voci del mondo della storia, 10 idee e 3 atti. Pro: più di ognuna di queste cose rispetto a Gratis, e un Atlas condiviso da una serie, per un massimo di 2 serie. Premium: nessun limite in nessuna parte, e un Atlas condiviso per ogni serie. Quando si applica un limite, niente di quello che hai già creato viene eliminato.\nAtlas di serie | Un mondo condiviso per tutti i libri di una serie | ✗ | 2 serie | Ogni serie\nNascondere una storia ai motori di ricerca | I lettori su {{productName}} la trovano lo stesso | ✗ | ✗ | ✓\n# Lettori e statistiche\nTotali dal capitolo 1 | Letture, mi piace e commenti su ogni storia | ✓ | ✓ | ✓\nStatistiche della storia | Quali capitoli trattengono i lettori | 30 giorni | 12 mesi | Tutte le statistiche, dall’inizio\nLettura fino in fondo e paesi | Dove si fermano i lettori, e dove si trovano | ✗ | ✓ | ✓\nMi piace e commenti ogni 100 letture | Un confronto giusto tra capitoli lunghi e brevi | ✗ | ✓ | ✓\nScaricare le statistiche in CSV | Tutti i numeri, in un foglio di calcolo | ✗ | ✗ | ✓", "columns": "Gratis | Già aperto\nPro | In arrivo\nPremium | Aperto a ogni membro durante la prova", "heading": "I piani a confronto"}'),
  ('plans', 'af4db99b804c244ae70cf285cd59211f', '{"body": "Premium è gratis finché i piani non partono. Nessuno paga senza averlo scelto.", "heading": "Durante la prova ogni funzione è aperta"}'),
  ('plans', '8d10e17c630ae11f56739d6b03d9f8c3', '{"items": [{"answer": "I prezzi non sono ancora decisi, e adesso nessuno paga. {{productName}} pubblica i prezzi prima che parta qualsiasi piano.", "question": "Quanto costeranno Pro e Premium?"}, {"answer": "Ogni membro resta su Gratis o sceglie un piano. Chi si iscrive entro il 31 gennaio 2027 ha Pro gratis per 12 mesi, o per 24 con un link di invito.", "question": "Che cosa succede quando finisce la prova?"}, {"answer": "No. Gli studenti di una scuola con uno spazio classe hanno Premium gratis.", "question": "Gli studenti pagano?"}], "heading": "Prima di scegliere"}'),
  ('plans', '00ef36d70c168eaad3b230d0d9853b2e', '{"heading": "Prova subito ogni funzione", "button_label": "Iscriviti gratis"}'),
  ('plans', '1cea01b29edfcfa155ffddeebb23f267', '{"title": "I piani Gratis, Pro e Premium", "description": "Confronta Gratis, Pro e Premium. Leggere e scrivere resta gratis. Pro e Premium arrivano presto, e durante la prova ogni membro ha Premium."}'),
  ('plays', '76c0ce1603e143d16fb729000efb3251', '{"intro": "Digita un nome, premi Invio e scrivi la battuta.", "title": "Scrivi un testo teatrale online. L’impaginazione si fa da sola.", "button_label": "Iscriviti gratis", "member_button_label": "Inizia una storia"}'),
  ('plays', 'c9cd444b9efba1cb63928d5c2ad95569', '{"scene": "(Il pozzo di un ascensore. Due torce.)\nMARA: Eri tu?\nTEO: Stavo per chiederlo a te.\n(L’ascensore si ferma a metà strada.)\nMARA: Allora chi sta cantando?", "heading": "Prova l’impaginazione per il teatro", "typed_label": "Scritto o incollato", "readers_label": "Quello che vedono i lettori"}'),
  ('plays', '9498158446b6fc6da75837d9dc014c67', '{"body": "Cambia il nome nell’elenco dei personaggi, e cambia anche nelle battute della scena aperta.", "name": "Mara", "scene": "Mara: Eri tu?\nTeo: Stavo per chiederlo a te.\n(L’ascensore si ferma a metà strada.)\nMara: Allora chi sta cantando?", "heading": "Cambia il nome di un personaggio una volta sola", "field_label": "Nome nell’elenco"}'),
  ('plays', '381f0ef44ce88b17e94bde8c74787059', '{"cards": "Un elenco dei personaggi | Fino a 60 personaggi, ognuno con una riga che dice chi è. | list | Mara, conta tutto ; Teo, non sussurra mai\nI nomi si completano da soli | Digita una lettera e scegli dall’elenco. | pick | M ; Mara ; Sig.ra Dobre\nDidascalie | Comincia con una parentesi. Le parole vanno in corsivo. | direction | (Buio.)\nUn piano diviso in atti | Lo Story Atlas tiene gli atti e chi c’è in ogni scena. | list | Atto 1, tre scene ; Atto 2, due scene", "heading": "Un’impaginazione pensata per il palcoscenico"}'),
  ('plays', 'e68ea4cb46a4c9500d65778159ab6881', '{"entries": [{"body": "Con Google, Microsoft, Discord o un indirizzo email. L’età minima cambia da paese a paese.", "title": "Iscriviti gratis"}, {"body": "L’editor si apre già impaginato per il teatro.", "title": "Scegli Teatro"}, {"body": "Bastano due persone e un problema.", "title": "Scrivi la prima scena"}], "heading": "Inizia in 3 passi"}'),
  ('plays', '34eecf270e0d12ec8dff17af210357de', '{"items": [{"answer": "Sì. Se ogni battuta comincia con un nome e i due punti, i nomi e le battute vanno al loro posto.", "question": "Posso incollare un testo già finito?"}, {"answer": "Sì. In biblioteca ci sono opere teatrali classiche che si leggono senza account.", "question": "Qui posso anche leggere testi teatrali?"}, {"answer": "Non ancora. Ogni testo teatrale lo scrive una sola persona.", "question": "Possiamo scriverlo in due?"}, {"answer": "No. L’impaginazione è pensata per il teatro.", "question": "Va bene anche per le sceneggiature?"}], "heading": "Prima che si alzi il sipario"}'),
  ('plays', '1a45bbe7e35f461591d311818626ee83', '{"links": "Scrivere | Tutti i formati in un solo editor | /c/write\nStory Atlas | Progettare personaggi e trama | /c/story-atlas", "heading": "Altre cose da provare"}'),
  ('plays', 'abd758202d65bc7f6aa7ab27af563aaf', '{"body": "", "heading": "Scrivi la prima scena", "second_label": "Leggi un classico del teatro"}'),
  ('plays', '053a1af07d24fa659c8c216c5395235a', '{"title": "Scrivi un testo teatrale online, già impaginato", "description": "Scrivi un testo teatrale online. Digita un nome, premi Invio e scrivi la battuta. L’elenco dei personaggi e l’impaginazione ci sono già, gratis."}'),
  ('read', 'b6094e094dfe4d9f666a2684681deef4', '{"intro": "Fermati a qualsiasi riga. Domani riprendi da lì.", "title": "Leggi storie online, gratis. Per l’andata e per il ritorno.", "button_label": "Inizia a leggere"}'),
  ('read', '8dc145528c5ff9fdafd107f9e1a0eb14', '{"note": "Clicca su una riga per spostare il segnalibro.", "heading": "Le avventure di Pinocchio, di Carlo Collodi", "link_label": "Leggi il capitolo 1", "chapter_path": "/s/le-avventure-di-pinocchio-95auq0/sn7ngirs", "passage_lines": "C’era una volta....\n— Un re! — diranno subito i miei piccoli lettori.\n— No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno.\nNon era un legno di lusso, ma un semplice pezzo da catasta,\ndi quelli che d’inverno si mettono nelle stufe e nei caminetti per accendere il fuoco e per riscaldare le stanze."}'),
  ('read', 'bc38d9427f31deeb94940aa31698632f', '{"heading": "Le storie più seguite della settimana"}'),
  ('read', 'fcf86d1ed0cf04e234e96567fee1a867', '{"body": "{{classicsCount}} classici, e per ognuno diciamo da dove viene il testo. Non serve un account.", "heading": "Libri classici gratis, nella lingua in cui sono stati scritti", "link_label": "Esplora i classici", "classic_lines": "it | Italiano | C’era una volta.... — Un re! — diranno subito i miei piccoli lettori. — No, ragazzi, avete sbagliato. C’era una volta un pezzo di legno. | Le avventure di Pinocchio, Carlo Collodi\nen | English | Marley was dead, to begin with. There is no doubt whatever about that. | A Christmas Carol, Charles Dickens\nfr | Français | Pendant la guerre fédérale des États-Unis, un nouveau club très-influent s’établit dans la ville de Baltimore, en plein Maryland. | De la Terre à la Lune, Jules Verne | open\nde | Deutsch | Als Gregor Samsa eines Morgens aus unruhigen Träumen erwachte, fand er sich in seinem Bett zu einem ungeheueren Ungeziefer verwandelt. | Die Verwandlung, Franz Kafka"}'),
  ('read', 'd5d4ba445f379a9316437d3e6de66440', '{"cards": "Il prossimo capitolo arriva da te | Segui una storia e ricevi una notifica per ogni nuovo capitolo. | message | È uscito il capitolo 2 ; Il coro della miniera di sale | pink\nScegli un’atmosfera | Cerca per atmosfera, genere, lingua o lunghezza. | tags | Mette di buonumore ; Triste ; Spaventosa ; Cupa ; Piena di speranza ; Accogliente ; Divertente ; Romantica ; Tesa | green\nTieni i libri su uno scaffale | Dagli un nome, riempilo, condividilo o tienilo privato. | series | A Christmas Carol ; Goblin Market ; Dubliners | yellow\nModalità notte all’ora che vuoi | Tra i due orari che scegli, i capitoli si aprono su sfondo nero. | clock | 22:00 ; fino alle 07:00 | sky", "heading": "Fatto per un viaggio breve"}'),
  ('read', '9c2a87245cac140e2a0429ee4cb6400d', '{"heading": "Storie concluse"}'),
  ('read', '6261b94147199c22a73a42778b054877', '{"items": [{"answer": "Sì. I classici si leggono per intero senza account. Delle altre storie si vede l’inizio di ogni capitolo, e un account gratuito apre il resto.", "question": "Posso leggere storie senza un account?"}, {"answer": "Sì. Tutti i classici e tutte le storie su {{productName}} si leggono gratis.", "question": "I libri classici sono gratis?"}, {"answer": "Sì, nel browser del telefono. L’account ricorda la riga su ogni dispositivo.", "question": "Posso leggere sul telefono?"}, {"answer": "No, ora {{productName}} non mostra pubblicità. Se tornerà, non sarà mai personalizzata e non comparirà mai in una storia.", "question": "C’è pubblicità?"}, {"answer": "Una storia classificata per un’età superiore a quella di un membro resta nascosta a quell’account. Qualsiasi lettore può segnalare un capitolo, e una persona legge ogni segnalazione.", "question": "Come protegge {{productName}} i lettori più giovani?"}], "heading": "Prima di iniziare"}'),
  ('read', '35277dbca207bbddad59a84cdcc9a971', '{"links": "Community | Vedi che cosa dicono i lettori di una riga | /c/together\nGruppi di lettura | Leggi un libro in gruppo | /c/book-clubs", "heading": "Altre cose da provare"}'),
  ('read', '6fd3017ca2e2f0de0060a797f4888d44', '{"body": "Per i classici non serve un account. Iscriviti per seguire le storie.", "heading": "Trova qualcosa per il viaggio di domani", "second_label": "Iscriviti gratis"}'),
  ('read', '6e35a630f934b65d54dbfefcd566b29e', '{"title": "Leggi storie e classici gratis online", "description": "Leggi storie e libri classici gratis online, un capitolo alla volta. Con un account gratuito riprendi da dove eri. Per i classici non serve un account."}'),
  ('story-atlas', '01d289aa31bd35e9ca414f18738a1e57', '{"intro": "Lo Story Atlas tiene il piano accanto ai capitoli: chi è ogni personaggio, che cosa lega gli uni agli altri e che cosa succede, e quando.", "title": "Progetta personaggi, luoghi e trama", "button_label": "Iscriviti gratis", "member_button_label": "Apri lo Story Atlas"}'),
  ('story-atlas', 'ff353104f80b99b83a260b570792d74c', '{"ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Sig.ra Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Sig.ra Dobre\nSig.ra Dobre | custom | Ilie Pavel | sa la verità su", "areas": "Personaggi | 10\nRelazioni | 11\nMondo della storia | 11\nFilo narrativo | 16\nIdee | 6", "people": "Ana Pavel | nonna\nIon Pavel | ex minatore\nIlie Pavel | la quindicesima voce\nMihai Rus | autista di autobus\nElena Rus | infermiera\nMara Rus | protagonista | protagonist\nTeo Stan | migliore amico\nBianca Ene | caramelle per la gola\nSig.ra Dobre | maestra del coro\nCorina Lup | primo soprano", "heading": "Story Atlas: Il coro della miniera di sale", "cast_lines": "Mara Rus | Conta tutto, canta da contralto\nTeo Stan | Migliore amico, non sussurra mai\nSig.ra Dobre | Dirige il coro, tiene il registro\nIlie Pavel | La quindicesima voce\nElena Rus | La madre di Mara, infermiera", "entry_text": "L’aria resta a dodici gradi tutto l’anno. Il suono arriva lontano: una nota cantata contro la parete di fondo torna indietro quasi tre secondi dopo. È così che Mara sente per la prima volta la quindicesima voce.", "idea_lines": "question | Mara Rus | Mara sbaglia mai a contare?\nidea | la miniera di sale | L’eco è più breve quando Ilie è nella sala.\ntodo | l’ascensore | Controllare gli orari dell’ascensore nel 1974.\ndecision | Sig.ra Dobre | La sig.ra Dobre lo sapeva. Si scopre nel capitolo 15. | done", "sheet_role": "Protagonista · racconta 10 capitoli", "rules_label": "Regole da rispettare", "sheet_lines": "appearance | Bassa, con una sciarpa verde che sottoterra non toglie mai.\nvoice | Conta sottovoce. Batte due volte sul corrimano dell’ascensore.\nwants | Dimostrare che il quindicesimo bambino esiste.\nsecrets | Nel capitolo 9 ha strappato una pagina dal registro.", "world_names": "La miniera di sale\nLa sala del coro\nL’ascensore\nIl coro del giovedì\nL’alluvione del 1974\nLa quindicesima voce: le regole", "world_rules": "Nell’ascensore entrano otto bambini, quindi fa due viaggi.\nSotto la biglietteria i telefoni non prendono.", "act_chapters": "Atto 1 · Quindici | 1 | Quindici | Mara Rus | 2400 | published\nAtto 1 · Quindici | 2 | Il bambino con il maglione grigio | Mara Rus | 1980 | published\nAtto 1 · Quindici | 3 | Mara chiede in giro | Mara Rus | 2500 | published\nAtto 2 · La ricerca | 6 | Le foto dei turisti | Mara Rus | 2200 | published\nAtto 2 · La ricerca | 8 | L’ascensore si ferma a metà strada | Sig.ra Dobre | 2520 | published\nAtto 3 · Il quindicesimo nome | 14 | Il registro | Mara Rus | 1840 | published\nAtto 3 · Il quindicesimo nome | 16 | Primavera | Mara Rus | 240 | draft"}'),
  ('story-atlas', 'db6ce08d42ca7cdbacaa30fbbf97886e', '{"body": "Il piano è privato finché non apri una parte ai lettori. Da quel momento ogni personaggio compare a partire dal capitolo che scegli.", "title": "Quello che vedono i lettori", "heading": "Condividi il piano senza svelare il finale", "story_name": "Il coro della miniera di sale", "shared_cast": "Mara Rus | Conta tutto, canta da contralto | 1\nTeo Stan | Migliore amico, non sussurra mai | 1\nElena Rus | La madre di Mara, infermiera | 3\nSig.ra Dobre | Dirige il coro, tiene il registro | 9", "reached_label": "Per chi ha letto fino al:"}'),
  ('story-atlas', '1e8a6a61e396b952d9d211ecbfa9d9e3', '{"cards": "Collega un nome alla sua pagina | Scrivi un nome tra doppie parentesi quadre e diventa un link. | link | [[Mara Rus]] sbaglia mai? ; Si scrive [[Mara Rus]] | pink\nCerca in tutto il piano | Personaggi, luoghi, capitoli, scene e note. | search | ascensore ; L’ascensore ; Mondo della storia ; L’ascensore si ferma a metà strada ; Capitolo 8 | green\nUn solo Atlas per tutta la serie | I libri condividono personaggi e luoghi. | series | Libro 1 ; Libro 2 ; Libro 3 | yellow\nPortalo con te in PDF | Scegli le parti da scaricare. | checks | Personaggi ; Mondo della storia ; Filo narrativo ; Idee | sky", "heading": "Personaggi, luoghi e trama, collegati"}'),
  ('story-atlas', 'eb3e3035c620a3918f3f65bf9051b570', '{"entries": [{"body": "Con Google, Microsoft, Discord o un indirizzo email. L’età minima cambia da paese a paese.", "title": "Iscriviti gratis"}, {"body": "L’Atlas si apre insieme alla storia.", "title": "Dai un titolo alla storia"}, {"body": "Basta un nome. Il resto può aspettare.", "title": "Aggiungi il primo personaggio"}], "heading": "Inizia in 3 passi"}'),
  ('story-atlas', 'b4e7138165c2b745017aca19e0d98c08', '{"note": "[Come funziona lo Story Atlas](/help/how-to-story-atlas)", "items": [{"answer": "Dai a ognuno una pagina nello Story Atlas: aspetto, voce, desideri e segreti. La mappa delle relazioni e l’albero genealogico mostrano che cosa li lega.", "question": "Come faccio a non perdermi tra i miei personaggi?"}, {"answer": "Solo le parti che apri ai lettori, e solo fino al capitolo a cui sono arrivati. Un singolo personaggio o luogo può restare privato.", "question": "I lettori possono vedere il piano?"}, {"answer": "Sì. Finché i piani non partono, ogni membro lo usa tutto gratis.", "question": "Lo Story Atlas è gratis?"}], "heading": "Prima di cominciare a progettare"}'),
  ('story-atlas', '8149c90cbddc9333360f31c097bf8ec0', '{"links": "Scrivere | Prova l’editor | /c/write\nGuide di scrittura | Come costruire un personaggio | /guides", "heading": "Altre cose da provare"}'),
  ('story-atlas', '23748e63da1cb1c2d2fdb7c56ce6c6bc', '{"body": "", "heading": "Comincia da un nome solo", "second_label": "Vedi un Atlas finito"}'),
  ('story-atlas', '4c437d2c02fd6afe4f941a5f5bbe212e', '{"title": "Story Atlas: progetta una storia e i suoi personaggi", "description": "Progetta una storia in un solo posto: personaggi, relazioni, luoghi, trama e idee. Il piano è privato finché non apri una parte ai lettori."}'),
  ('teachers', '448573fe4a17642e82ac55cf8555a07e', '{"intro": "Gli studenti scrivono, si leggono e commentano le righe degli altri. Entra solo la classe.", "title": "Scrittura creativa per le scuole, in uno spazio privato", "button_label": "Crea uno spazio classe"}'),
  ('teachers', 'a7b23cd4ef24e6a8cb1ded0d93c0a6c1', '{"heading": "Scrittura creativa", "task_due": "Scadenza: venerdì, 23:59", "room_meta": "Privato · 24 studenti", "task_title": "Una storia di fantasmi in 500 parole", "student_lines": "Viola Muschi | Consegnato martedì\nInchiostro & Edera | Bozza, 640 parole\nTeo Vale | Consegnato lunedì", "task_reminder": "Promemoria giovedì"}'),
  ('teachers', '996ab10fab16736daba731ed91e39f28', '{"entries": [{"body": "Apri uno spazio classe e distribuisci il codice. Gli studenti entrano con quello.", "title": "Prepara la classe"}, {"body": "Una consegna, una scadenza e un promemoria il giorno prima.", "title": "Assegna il primo compito"}, {"body": "Ogni studente commenta una riga di qualcuno della classe e dà punti di classe. Senza classifiche.", "title": "Fai scambiare i pareri"}, {"body": "Per chi è arrivato alla fine, o per un concorso della classe.", "title": "Stampa gli attestati"}], "heading": "Compiti di scrittura per le prime quattro settimane"}'),
  ('teachers', '777258fc8e04052c341ead978ef62caa', '{"body": "Ogni studente ha 10 punti a settimana e ne dà da 1 a 3 al capitolo di qualcuno della classe. Chi l’ha scritto vede i punti e il messaggio, mai chi li ha mandati. I punti li attiva l’insegnante.", "heading": "Punti di classe per i testi che si fanno notare", "point_lines": "La casa al numero 0 | Viola Muschi | 2\nUn fantasma educato | Teo Vale | 1\nCompiti a mezzanotte | Inchiostro & Edera | 0"}'),
  ('teachers', '18e07a03303082afcf03349e19bd5e81', '{"body": "Scegli un colore, un motivo e il sigillo: il nostro gatto o lo stemma della scuola. L’attestato mostra lo pseudonimo. L’insegnante può scrivere i nomi veri per le copie stampate, e {{productName}} non li salva mai.", "heading": "Attestati per gli studenti, nei colori della scuola", "class_name": "Scrittura creativa", "person_name": "Viola Muschi", "teacher_name": "Chiara Ferri", "programme_name": "il concorso di storie di fantasmi"}'),
  ('teachers', 'ac2d2481e7d95ada318aafd5ea93a2b4', '{"entries": [{"body": "Per scuola. Scrivici per un preventivo.", "title": "Prezzo"}, {"body": "Nessun nome vero. Conserviamo un nome utente, un indirizzo email e una data di nascita, nell’UE, in Irlanda.", "title": "Dati degli studenti"}, {"body": "Nessuna negli spazi classe.", "title": "Pubblicità"}, {"body": "Ogni studente indica la data di nascita. Un genitore o tutore dà il consenso dove la legge lo richiede.", "title": "Età e consenso"}, {"body": "Aperto alle scuole di tutto il mondo.", "title": "Paesi"}], "heading": "Le prime domande di un dirigente scolastico"}'),
  ('teachers', '2b684333fbf6f26ad83cd623a3f88b8a', '{"items": [{"answer": "L’insegnante e gli studenti di quella classe. Il nostro team di moderazione può aprirla per gestire una segnalazione. I motori di ricerca non hanno accesso.", "question": "Chi può vedere quello che scrivono gli studenti?"}, {"answer": "Con il codice o il link dell’insegnante. Si può creare un nuovo codice in qualsiasi momento, e quello vecchio smette di funzionare.", "question": "Come entrano gli studenti in una classe?"}, {"answer": "No. Ogni scuola, pubblica o privata, paga una licenza per gli spazi classe. La licenza tiene la pubblicità fuori dalla classe. I dati degli studenti non vengono mai venduti.", "question": "È gratis per le scuole?"}], "heading": "Prima della prima lezione"}'),
  ('teachers', '936264540ba9835e2e31264b502a4658', '{"links": "Scrivere | L’editor che usano gli studenti | /c/write\nTeatro | Un testo per il gruppo di teatro | /c/plays", "heading": "Altre cose da provare"}'),
  ('teachers', '440b00a382347de47cf0dd2434c23525', '{"body": "Dicci qual è la scuola e quante sono le classi.", "heading": "Crea uno spazio classe", "button_label": "Scrivici"}'),
  ('teachers', 'db6ce06d1f00bc84a23e833aec09977c', '{"title": "Scrittura creativa in classe, in uno spazio privato", "description": "Uno spazio di scrittura privato per ogni classe, con compiti a scadenza, concorsi senza classifiche e attestati. Niente pubblicità negli spazi classe."}'),
  ('together', 'fdcc4ec694a35f8e34bd548ddb7e2f7c', '{"intro": "Clicca su una riga per vedere che cosa ne hanno detto i lettori.", "title": "Una community di scrittura che parla di storie, riga per riga", "button_label": "Iscriviti gratis", "member_button_label": "Vedi i forum"}'),
  ('together', '86d34f7211775db117804c712415bbc3', '{"note": "Qui non ci sono ancora commenti.", "heading": "Il coro della miniera di sale, capitolo 1", "talk_lines": "# Mara contò di nuovo le voci.\n@bookfox | Conta quando ha paura. Bel dettaglio.\n> @inkwolf · scrive la storia | L’ha imparato dalla nonna.\n# Quattordici.\n# Poi, dal fondo della miniera, un’altra. | open\n@teo_ink | Questa l’ho letta due volte.\n@bookfox | È Ilie? Dimmi che è Ilie.\n> @inkwolf · scrive la storia | Il capitolo 3 lo sa.\n# Nessuno si voltò.\n@teo_ink | Tre parole, e ho dovuto posare la tazza."}'),
  ('together', 'a07bff484dc9d4c704a1bb5a2d0395aa', '{"body": "I forum sono aperti a tutti. Uno spazio è l’angolo di un gruppo, con le sue regole.", "heading": "Forum e spazi per chi scrive", "left_link": "Vedi i forum | /forums", "left_intro": "Per esempio, di questo:", "left_lines": "Scambio: due capitoli per due capitoli | Pareri\nUn cattivo convinto di avere ragione | Tecniche di scrittura\nChe cosa leggete andando al lavoro? | Lettura", "left_title": "Parla nei forum", "right_link": "Vedi come funzionano gli spazi | /spaces", "right_intro": "Uno spazio può parlare di:", "right_lines": "Una storia | Con i suoi lettori, un capitolo alla volta\nUn genere | Fantasy, giallo, lettere d’amore\nUn’abitudine | Una poesia ogni martedì", "right_title": "Crea uno spazio"}'),
  ('together', '2f2fc85d88988dfcb520423fa5b6bbb4', '{"cards": "Su una sola riga | I lettori commentano le parole esatte, non solo alla fine. | message | “… un’altra”. ; 3 commenti | yellow\nMessaggi, come vuoi tu | Ti possono scrivere tutti, solo le persone che segui o nessuno. | tags | Tutti ; Le persone che seguo ; Nessuno | sky\nBlocca una persona | Chi è bloccato non può commentare né scriverti. | lock | Persona bloccata | green\nUna persona legge ogni segnalazione | Per segnalare non serve un account. | flag | Segnala | pink", "heading": "Pareri che aiutano il prossimo capitolo"}'),
  ('together', '3288801fd5fb52eabe434202f1146dec', '{"entries": [{"body": "Con Google, Microsoft, Discord o un indirizzo email. L’età minima cambia da paese a paese.", "title": "Iscriviti gratis"}, {"body": "Una storia, un forum o uno spazio.", "title": "Scegli un posto"}, {"body": "Basta una frase su una riga.", "title": "Pubblica il primo commento"}], "heading": "Inizia in 3 passi"}'),
  ('together', 'be350e58a63bcb9d14ced090743d3340', '{"items": [{"answer": "Sulle righe di un capitolo pubblicato e nei forum, dove chi scrive può scambiare capitoli.", "question": "Dove posso ricevere pareri su quello che scrivo?"}, {"answer": "Chiunque abbia un account e possa aprire la storia. Chi la scrive può disattivare i commenti.", "question": "Chi può commentare una storia?"}, {"answer": "Scegli tu chi ti può scrivere: tutti, le persone che segui o nessuno. Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni. A 16 e 17 anni i messaggi degli adulti restano disattivati finché non li attivi.", "question": "Chi può mandarmi messaggi?"}, {"answer": "Il nostro team e chi modera ogni spazio. Una persona legge ogni segnalazione. Nessuna macchina filtra quello che le persone scrivono.", "question": "Chi modera?"}], "heading": "Prima di partecipare"}'),
  ('together', 'a49854b9dcaf1262df079067be809542', '{"links": "Gruppi di lettura | Crea un gruppo | /c/book-clubs\nScrivere | Pubblica un primo capitolo | /c/write", "heading": "Altre cose da provare"}'),
  ('together', '78f59bded7ade4a8a94ec586f4f1ef48', '{"body": "Comincia dalla riga che non ti esce dalla testa.", "heading": "Entra nella conversazione", "second_label": "Vedi i forum"}'),
  ('together', '016993b376d3d3340b6ecc448c560b5c', '{"title": "Community di scrittura online, con i commenti dei lettori", "description": "Entra in una community di scrittura. Commenta una sola riga, scambia pareri nei forum e crea uno spazio. Una persona legge ogni segnalazione."}'),
  ('write', '7b63487bb9538c0911e90ee4a7feedfa', '{"note": "Dai, scrivi qualcosa. Non si salva niente finché non ti iscrivi.", "intro": "Trova chi ha voglia di leggerle. I lettori seguono la storia e commentano le righe che li colpiscono.", "title": "Scrivi storie online, un capitolo alla volta", "button_label": "Iscriviti gratis", "member_button_label": "Inizia una storia"}'),
  ('write', '414cbbb134c649081e64c97c6f193ab3', '{"body": "", "heading": "Prova l’editor", "button_label": "Tienilo: iscriviti gratis"}'),
  ('write', '27cd1cf7cb2e4f9c02c0c5efbbabd8c0', '{"body": "Un paragrafo, tre passi.", "note": "L’ho letta due volte in autobus.", "heading": "Dalle note del telefono al primo capitolo", "note_by": "@bookfox", "passage": "Mara contò di nuovo le voci. Quattordici. Poi, dal fondo della miniera, un’altra.", "highlight": "Poi, dal fondo della miniera, un’altra.", "notes_meta": "Note · 23:14", "notes_label": "Nelle note del telefono", "editor_label": "Nell’editor", "editor_title": "Quindici", "published_label": "Pubblicato, con un commento", "published_title": "Il coro della miniera di sale · Capitolo 1"}'),
  ('write', '06c2fea64a21e875aed232697a09422d', '{"body": "Lo Story Atlas tiene personaggi, luoghi, trama e idee accanto ai capitoli. Tutto è privato finché non apri una parte ai lettori.", "ties": "Ana Pavel | partner_of | Ion Pavel\nIon Pavel | sibling_of | Ilie Pavel\nIon Pavel | parent_of | Elena Rus\nMihai Rus | partner_of | Elena Rus\nElena Rus | parent_of | Mara Rus\nMihai Rus | parent_of | Mara Rus\nMara Rus | friend_of | Teo Stan\nCorina Lup | ally_of | Sig.ra Dobre\nTeo Stan | loves | Bianca Ene\nMara Rus | enemy_of | Sig.ra Dobre\nSig.ra Dobre | custom | Ilie Pavel | sa la verità su", "areas": "Personaggi | 10\nRelazioni | 11\nMondo della storia | 11\nFilo narrativo | 16\nIdee | 6", "people": "Ana Pavel | nonna\nIon Pavel | ex minatore\nIlie Pavel | la quindicesima voce\nMihai Rus | autista di autobus\nElena Rus | infermiera\nMara Rus | protagonista | protagonist\nTeo Stan | migliore amico\nBianca Ene | caramelle per la gola\nSig.ra Dobre | maestra del coro\nCorina Lup | primo soprano", "heading": "Non perdere di vista nessun personaggio", "link_label": "Vedi lo Story Atlas"}'),
  ('write', 'd8fa00db9f9d2cea301092a3aa8fd452', '{"cards": "Tutte le storie su un solo profilo | Con un solo pseudonimo. Le bozze restano private. | cover | Il coro della miniera di sale | sky\nLettori che tornano | Chi ti segue riceve ogni nuovo capitolo. | message | È uscito il capitolo 2 ; Il coro della miniera di sale | pink\nNon si perde niente | Si salva mentre scrivi, su ogni dispositivo. | devices | Salvato ; Salvato ; Salvato | green\nTutti i diritti restano a chi scrive | Non vendiamo le storie e non le usiamo per addestrare l’IA. | byline | Scritto da ; te | yellow", "heading": "Che cosa hai fin dal primo capitolo"}'),
  ('write', '6a111fcba22b84bc34da5b720155a821', '{"entries": [{"body": "Con Google, Microsoft, Discord o un indirizzo email. L’età minima cambia da paese a paese.", "title": "Iscriviti gratis"}, {"body": "La copertina compare da sola.", "title": "Dai un titolo alla storia"}, {"body": "Pubblicalo oggi, o tienilo privato.", "title": "Scrivi il primo capitolo"}], "heading": "Inizia in 3 passi"}'),
  ('write', 'b9d268e2bcc5e79b38a38adc80d96528', '{"items": [{"answer": "Sì, scrivere su {{productName}} è gratis. Finché i piani non partono, ogni membro ha gratis anche Premium. [Vedi i piani](/c/plans)", "question": "Scrivere è gratis?"}, {"answer": "La storia è di chi la scrive. {{productName}} può solo mostrarla, e solo finché chi l’ha scritta non la elimina. [Condizioni d’uso](/legal/terms)", "question": "Di chi è la storia?"}, {"answer": "Chiunque abbia l’età prevista dalla classificazione della storia. Senza un account si vede l’inizio di ogni capitolo. Le storie classificate Adulti sono chiuse ai membri con meno di 18 anni.", "question": "Chi può leggerla?"}], "heading": "Prima di iniziare"}'),
  ('write', '91ea9119062446186e4e991d5111caa3', '{"links": "Story Atlas | Tieni traccia di personaggi e luoghi | /c/story-atlas\nTeatro | Scrivi una scena, l’impaginazione viene da sé | /c/plays\nRicettari | Ricette e guide pratiche, passo dopo passo | /c/cookbooks", "heading": "Altre cose da provare"}'),
  ('write', 'dd9967688a30200231a7fcd1a262559d', '{"body": "", "heading": "Pubblica il primo capitolo", "second_label": "Leggi le guide di scrittura"}'),
  ('write', 'fe0b73c58f20dabac81ad0248a3b414d', '{"title": "Scrivi e pubblica storie online, gratis", "description": "Scrivi storie, poesie e saggi online, gratis, un capitolo alla volta. Tutto si salva da solo. Lo Story Atlas ricorda ogni personaggio e ogni luogo."}'),
  ('plans', 'ac36421a8a201dd3ad4ff3d9dfc559bd', '{"intro": "Gratis resta gratis. Per ora Premium è aperto a tutti. Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi.", "title": "I piani Gratis, Pro e Premium.", "button_label": "Iscriviti gratis", "title_accent": "Pro e Premium arrivano presto.", "member_button_label": "Torna a leggere"}'),
  ('plans', '724edb495ea8e451ea521041f69477f6', '{"items": [{"answer": "I prezzi non sono ancora decisi, e adesso nessuno paga. {{productName}} pubblica i prezzi prima che parta qualsiasi piano.", "question": "Quanto costeranno Pro e Premium?"}, {"answer": "Ogni membro resta su Gratis o sceglie un piano. Chi si iscrive entro il 31 gennaio 2027 ha Pro gratis per 12 mesi, o per 24 con un link di invito.", "question": "Che cosa succede quando finisce la prova?"}, {"answer": "No. Gli studenti di una scuola con uno spazio classe hanno Premium gratis.", "question": "Gli studenti pagano?"}], "heading": "Prima di scegliere"}');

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
             else blocks.block || jsonb_build_object('it', translated.words) end
        order by blocks.place)
      from jsonb_array_elements(versions.content -> 'blocks') with ordinality as blocks (block, place)
      left join landing_words as translated on translated.page_slug = pages.slug
        and translated.english_md5 = md5((blocks.block -> 'en')::text)))
    || case when search_words.words is null then '{}'::jsonb
            else jsonb_build_object('search',
              versions.content -> 'search' || jsonb_build_object('it', search_words.words)) end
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
