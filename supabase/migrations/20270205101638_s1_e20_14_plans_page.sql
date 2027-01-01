/*
 * Migration: the Plans page on the shared page design (story S1-E20-14; Anna's drawing and words,
 * approved by Robert, 31 Dec 2026: "Approve the three").
 *
 * Why: the page said the same things several times and its table scrolled sideways on phones.
 * What it does:
 *   1. landing_block_extra_problems() knows the new hero with a card of words ("words_card").
 *   2. landing_block_field_rules() knows the line above a plan table, which says from when it holds.
 *   3. Two new versions of /c/plans in ten languages: today's, with the early member offer in the
 *      card and in one answer, and the one that starts on 1 February 2027 without the offer card
 *      and with the answer Laura wrote for that day.
 * How the offer ends by itself: landing_page_live_version() shows the published version with the
 *   latest start date that has come, in Romanian time, so nobody has to press anything.
 * Who reads the versions: landing_page(), which anyone may call.
 * Errors: raises check_violation when a version would not pass the checks that Publish runs.
 * Tested in: supabase/tests/database/732-plans-page-on-the-template.test.sql.
 */

/* ---------- 1. The hero with a card of words ---------- */

/*
 * landing_block_extra_problems: a block's problems beyond its text fields. The same body as before;
 * S1-E20-14 adds the hero with a card of words.
 */
create or replace function public.landing_block_extra_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := public.landing_block_extra_problems_before_hero(block, block_path)
                     || public.landing_plan_problems(block, block_path)
                     || public.landing_signature_problems(block, block_path)
                     || public.landing_about_problems(block, block_path)
                     || public.landing_tool_problems(block, block_path);
  hero_link text := btrim(coalesce(block ->> 'link', ''));
  showcase_kind text := btrim(coalesce(block ->> 'showcase', ''));
  has_button boolean;
  language_code text;
begin
  if block ->> 'kind' <> 'hero' then
    return problems;
  end if;
  -- Step 1 (LANDING-CTA): a product picture is one we draw, and says what it shows in both
  -- languages, because a screen reader reads that description instead of the drawing. ABOUT-3:
  -- the About us wall of covers is one of them; its description names the wall.
  -- S1-E11-92: a product page's hero ("tool") draws the page's own try box, which is read as text
  -- and has its own words, so there is no picture to describe.
  -- S1-E20-14: the Plans page's hero ("words_card") is only text too: a white card with a few words
  -- (showcase_text). A page without those words has no card, so both main languages may leave them
  -- out, but not one of the two alone.
  if showcase_kind = 'words_card' then
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_text'], '')) = ''
        and btrim(coalesce(block #>> '{ro,showcase_text}', '') || coalesce(block #>> '{en,showcase_text}', '')) <> '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_text:empty');
      end if;
    end loop;
  end if;
  if showcase_kind not in ('', 'tool', 'words_card') then
    if showcase_kind not in ('editor', 'reader', 'forum', 'class_space', 'cover_wall', 'who_can_read') then
      problems := problems || (block_path || '.showcase:unknown');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_alt'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_alt:empty');
      end if;
    end loop;
  end if;
  -- S1-E20-22: the card with a writer's choice has its own words: a title, one to three choices, one
  -- a line, and what the first one means.
  if showcase_kind = 'who_can_read' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'showcase_lines', 1, 3,
      '^[^|]*[^| ][^|]*$');
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_title'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_title:empty');
      end if;
      if btrim(coalesce(block #>> array[language_code, 'showcase_text'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_text:empty');
      end if;
    end loop;
  end if;
  -- ABOUT-3: the cover wall's button jumps to the journey on the same page, so it has no link.
  if showcase_kind = 'cover_wall' then
    return problems;
  end if;
  -- Step 2: a hero needs a link only when either language shows a button.
  has_button := btrim(coalesce(block #>> '{ro,button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{en,button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{ro,member_button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{en,member_button_label}', '')) <> '';
  if not has_button then
    return problems;
  end if;
  -- Step 3: the same rule as a call to action: one of our pages or an https address, never "//".
  if hero_link = '' then
    problems := problems || (block_path || '.link:empty');
  elsif hero_link !~ '^(/([a-z0-9_-][a-z0-9/_-]*)?|https://[^\s]+)$' then
    problems := problems || (block_path || '.link:bad_link');
  end if;
  return problems;
end;
$$;

comment on function public.landing_block_extra_problems(jsonb, text) is
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link, product picture or card of words and the plan, signature, About us and product page blocks'' lines included (S1-E11-14, BOOKS-A10, LANDING-CTA, PLANS-1, LANDING-FIX-1b, ABOUT-3, S1-E11-92, S1-E20-14).';
revoke all on function public.landing_block_extra_problems(jsonb, text) from public;

/* ---------- 2. The line above the plan table ---------- */

/*
 * landing_block_field_rules: the text fields of each landing page block, with their limits. Every
 * line as before; S1-E20-14 adds the line between a plan table's heading and the table ("From the
 * day plans open", Laura, 1 Jan 2027: the table says what holds once plans open, not today).
 */
create or replace function public.landing_block_field_rules()
returns table (block_kind text, field_name text, longest integer, is_required boolean)
language sql
immutable
set search_path = ''
as $$
  values
    ('hero', 'title', 80, true), ('hero', 'intro', 300, false),
    -- BOOKS-A10: the kicker, the violet second line and the two buttons, all optional.
    ('hero', 'kicker', 80, false), ('hero', 'title_accent', 80, false),
    ('hero', 'button_label', 40, false), ('hero', 'member_button_label', 40, false),
    -- NEWLOOK-3d: the note under the buttons, optional (board A10).
    ('hero', 'note', 200, false),
    -- LANDING-CTA: the words inside the product picture beside the title (boards A10d to A10g).
    -- Optional here; landing_block_extra_problems() asks for the description once a picture is on.
    ('hero', 'showcase_alt', 200, false), ('hero', 'showcase_label', 80, false),
    ('hero', 'showcase_status', 80, false), ('hero', 'showcase_title', 120, false),
    ('hero', 'showcase_text', 600, false), ('hero', 'showcase_lines', 600, false),
    ('hero', 'showcase_meta', 120, false),
    ('text', 'heading', 80, true), ('text', 'body', 4000, true),
    ('key_dates', 'heading', 80, true), ('key_dates', 'note', 300, false),
    ('who_can_enter', 'heading', 80, true), ('who_can_enter', 'body', 1000, true),
    ('prize', 'heading', 80, true), ('prize', 'body', 1000, true),
    ('how_to_enter', 'heading', 80, true), ('how_to_enter', 'body', 2000, true),
    ('rules', 'heading', 80, true), ('rules', 'body', 1000, false), ('rules', 'link_label', 80, true),
    ('questions', 'heading', 80, true),
    ('featured', 'heading', 80, true), ('featured', 'intro', 300, false),
    ('remind_me', 'heading', 80, true), ('remind_me', 'intro', 300, false),
    ('picture_text', 'heading', 80, true), ('picture_text', 'body', 2000, true),
    ('cards', 'heading', 80, true),
    ('steps', 'heading', 80, true),
    ('quote', 'quote', 300, true), ('quote', 'source', 80, false),
    -- LANDING-CTA: the line beside a quote, optional (boards A10d to A10g).
    ('quote', 'note', 200, false),
    ('call_to_action', 'heading', 80, true), ('call_to_action', 'body', 300, false),
    ('call_to_action', 'button_label', 40, true),
    -- LANDING-CTA: try the editor (board A10d) and read a first chapter now (board A10e).
    ('try_editor', 'kicker', 80, false), ('try_editor', 'heading', 80, true),
    ('try_editor', 'body', 300, false), ('try_editor', 'button_label', 40, true),
    ('first_chapter', 'kicker', 80, false), ('first_chapter', 'heading', 80, true),
    ('first_chapter', 'body', 300, false), ('first_chapter', 'button_label', 40, true),
    -- PLANS-1 (board A10b): the plan cards and the plans side by side.
    ('plan_cards', 'heading', 80, true), ('plan_cards', 'plans', 3000, true),
    ('plan_table', 'heading', 80, true), ('plan_table', 'columns', 400, true),
    -- S1-E20-14: the line between the heading and the table, optional: from when the plans hold.
    ('plan_table', 'intro', 120, false),
    ('plan_table', 'rows', 8000, true), ('plan_table', 'note', 300, false),
    -- LANDING-FIX-1b: a hero's facts beside the title (Classes, board A10gp), one a line.
    ('hero', 'facts', 400, false),
    -- LANDING-FIX-1b: Write's one paragraph three ways (board A10dp).
    ('three_ways', 'heading', 80, true), ('three_ways', 'body', 200, false),
    ('three_ways', 'notes_label', 60, true), ('three_ways', 'notes_meta', 40, false),
    ('three_ways', 'editor_label', 60, true), ('three_ways', 'editor_title', 120, true),
    ('three_ways', 'published_label', 60, true), ('three_ways', 'published_title', 120, true),
    ('three_ways', 'passage', 300, true), ('three_ways', 'highlight', 200, false),
    ('three_ways', 'note_by', 40, false), ('three_ways', 'note', 200, false),
    -- LANDING-FIX-1b: Read's Trending and Completed shelves (board A10ep), a heading at most.
    ('story_shelves', 'heading', 80, false),
    -- LANDING-FIX-1b: Together's noticeboard (board A10fp).
    ('noticeboard', 'heading', 80, true),
    ('noticeboard', 'forums_heading', 120, true), ('noticeboard', 'forums', 800, true),
    ('noticeboard', 'spaces_heading', 120, true), ('noticeboard', 'spaces', 800, true),
    ('noticeboard', 'facts', 400, false),
    -- LANDING-FIX-1b: Classes' term on one line and the facts a head teacher asks (board A10gp).
    ('timeline', 'heading', 80, true),
    ('facts_table', 'heading', 80, true),
    -- ABOUT-3 (About us, board v5.8): the About us page's own sections. Their line-by-line
    -- fields are checked by landing_about_problems().
    ('mission_values', 'heading', 80, true), ('mission_values', 'mission_label', 40, true),
    ('mission_values', 'mission', 200, true), ('mission_values', 'vision_label', 40, true),
    ('mission_values', 'vision', 200, true), ('mission_values', 'values', 1200, true),
    ('name_meanings', 'heading', 80, true), ('name_meanings', 'intro', 300, false),
    ('name_meanings', 'meanings', 1200, true), ('name_meanings', 'quote', 200, false),
    ('founder_story', 'quote', 300, true), ('founder_story', 'body', 2000, true),
    ('founder_story', 'name', 40, true), ('founder_story', 'role', 40, false),
    ('founder_story', 'photo_alt', 200, true),
    ('person_facts', 'heading', 80, true), ('person_facts', 'statement', 200, false),
    ('person_facts', 'body', 400, false), ('person_facts', 'link_label', 40, false),
    ('person_facts', 'fact_lines', 1500, true),
    ('big_numbers', 'heading', 80, true), ('big_numbers', 'numbers', 1200, true),
    ('big_numbers', 'body', 600, false), ('big_numbers', 'sources', 1200, false),
    ('goal_cards', 'heading', 80, true), ('goal_cards', 'intro', 300, false),
    ('goal_cards', 'goals', 2500, true), ('goal_cards', 'note', 200, false),
    ('goal_cards', 'link_label', 40, false),
    ('journey', 'heading', 80, true), ('journey', 'intro', 300, false),
    ('journey', 'stops', 3000, true), ('journey', 'here_label', 40, false),
    ('journey', 'end_when', 40, false), ('journey', 'end_title', 80, false),
    ('journey', 'end_words', 300, false),
    ('icon_tiles', 'heading', 80, true), ('icon_tiles', 'tiles', 1500, true),
    ('help_band', 'heading', 80, true), ('help_band', 'body', 800, false),
    ('help_band', 'ways', 2000, true), ('help_band', 'button_label', 60, false)
  union all
  -- S1-E11-92: the product pages' own blocks.
  select tool_rules.block_kind, tool_rules.field_name, tool_rules.longest, tool_rules.is_required
  from public.landing_tool_field_rules() as tool_rules;
$$;

comment on function public.landing_block_field_rules() is
  'Internal: the text fields of each landing page block, with their limits (S1-E11-14; LANDING-CTA, PLANS-1, LANDING-FIX-1b and ABOUT-3 added blocks; S1-E11-92 adds landing_tool_field_rules(); S1-E20-14 the plan table''s line).';
revoke all on function public.landing_block_field_rules() from public;

/* ---------- 3. The two versions of the page ---------- */

do $$
declare
  plans_page public.landing_pages;
  -- The offer's last day is 31 January 2027, so the version without it starts the day after.
  first_day_without_offer constant date := date '2027-02-01';
  page_languages constant text[] := array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
  content_with_offer constant jsonb := $json$
{
 "theme": "plum",
 "search": {
  "hidden": false,
  "en": {
   "title": "Free, Pro and Premium plans",
   "description": "Reading and writing on {{productName}} are free. Compare the Free, Pro and Premium plans. Every member gets Premium for free until plans open."
  },
  "ro": {
   "title": "Planurile Gratuit, Pro și Premium",
   "description": "Cititul și scrisul pe {{productName}} sunt gratuite. Compară planurile Gratuit, Pro și Premium. Fiecare membru are Premium gratuit până se deschid planurile."
  },
  "sv": {
   "title": "Abonnemangen Gratis, Pro och Premium",
   "description": "Det är gratis att läsa och skriva på {{productName}}. Jämför Gratis, Pro och Premium. Alla medlemmar får Premium gratis tills abonnemangen öppnar."
  },
  "nb": {
   "title": "Abonnementene Gratis, Pro og Premium",
   "description": "Det er gratis å lese og skrive på {{productName}}. Sammenlign Gratis, Pro og Premium. Alle medlemmer får Premium gratis til abonnementene åpner."
  },
  "da": {
   "title": "Gratis, Pro og Premium",
   "description": "Det er gratis at læse og skrive på {{productName}}. Sammenlign Gratis, Pro og Premium. Alle medlemmer får Premium gratis, indtil abonnementerne åbner."
  },
  "de": {
   "title": "Kostenlos, Pro und Premium",
   "description": "Lesen und Schreiben auf {{productName}} ist kostenlos. Vergleiche Kostenlos, Pro und Premium. Alle Mitglieder haben Premium kostenlos, bis die Tarife starten."
  },
  "fr": {
   "title": "Les formules Gratuit, Pro et Premium",
   "description": "Lire et écrire sur {{productName}}, c’est gratuit. Compare Gratuit, Pro et Premium. Chaque membre a Premium gratuitement jusqu’à l’ouverture des formules."
  },
  "es": {
   "title": "Planes Gratis, Pro y Premium",
   "description": "Leer y escribir en {{productName}} es gratis. Compara los planes Gratis, Pro y Premium. Cada miembro tiene Premium gratis hasta que abran los planes."
  },
  "it": {
   "title": "I piani Gratis, Pro e Premium",
   "description": "Leggere e scrivere su {{productName}} è gratis. Confronta i piani Gratis, Pro e Premium. Ogni membro ha Premium gratis finché non aprono i piani."
  },
  "pt": {
   "title": "Planos Grátis, Pro e Premium",
   "description": "Ler e escrever no {{productName}} é grátis. Compare os planos Grátis, Pro e Premium. Cada membro tem o Premium de graça até os planos abrirem."
  }
 },
 "blocks": [
  {
   "id": "plans-hero",
   "kind": "hero",
   "link": "/discover",
   "tint": "lilac",
   "showcase": "words_card",
   "en": {
    "title": "Free, Pro and Premium plans",
    "intro": "Every member gets Premium for free until plans open.",
    "button_label": "Join free",
    "member_button_label": "Back to reading",
    "showcase_text": "Join by 31 January 2027 and get **Pro free for 12 months**, starting the day plans open."
   },
   "ro": {
    "title": "Planurile Gratuit, Pro și Premium",
    "intro": "Fiecare membru are Premium gratuit până se deschid planurile.",
    "button_label": "Înscrie-te gratuit",
    "member_button_label": "Înapoi la citit",
    "showcase_text": "Înscrie-te până pe 31 ianuarie 2027 și ai **Pro gratuit 12 luni**, din ziua în care se deschid planurile."
   },
   "sv": {
    "title": "Abonnemangen Gratis, Pro och Premium",
    "intro": "Alla medlemmar får Premium gratis tills abonnemangen öppnar.",
    "button_label": "Gå med gratis",
    "member_button_label": "Tillbaka till läsningen",
    "showcase_text": "Gå med senast den 31 januari 2027 och få **Pro gratis i 12 månader**, från dagen då abonnemangen öppnar."
   },
   "nb": {
    "title": "Abonnementene Gratis, Pro og Premium",
    "intro": "Alle medlemmer får Premium gratis til abonnementene åpner.",
    "button_label": "Bli med gratis",
    "member_button_label": "Tilbake til lesingen",
    "showcase_text": "Bli med senest 31. januar 2027 og få **Pro gratis i 12 måneder**, fra den dagen abonnementene åpner."
   },
   "da": {
    "title": "Abonnementerne Gratis, Pro og Premium",
    "intro": "Alle medlemmer får Premium gratis, indtil abonnementerne åbner.",
    "button_label": "Bliv medlem gratis",
    "member_button_label": "Tilbage til læsningen",
    "showcase_text": "Bliv medlem senest den 31. januar 2027, og få **Pro gratis i 12 måneder** fra den dag, abonnementerne åbner."
   },
   "de": {
    "title": "Die Tarife Kostenlos, Pro und Premium",
    "intro": "Alle Mitglieder haben Premium kostenlos, bis die Tarife starten.",
    "button_label": "Kostenlos Mitglied werden",
    "member_button_label": "Zurück zum Lesen",
    "showcase_text": "Werde bis zum 31. Januar 2027 Mitglied und nutze **Pro 12 Monate kostenlos**, ab dem Tag, an dem die Tarife starten."
   },
   "fr": {
    "title": "Les formules Gratuit, Pro et Premium",
    "intro": "Chaque membre a Premium gratuitement jusqu’à l’ouverture des formules.",
    "button_label": "S’inscrire gratuitement",
    "member_button_label": "Retour à la lecture",
    "showcase_text": "Inscris-toi au plus tard le 31 janvier 2027 : **Pro est gratuit pendant 12 mois**, à partir du jour où les formules ouvrent."
   },
   "es": {
    "title": "Planes Gratis, Pro y Premium",
    "intro": "Cada miembro tiene Premium gratis hasta que abran los planes.",
    "button_label": "Regístrate gratis",
    "member_button_label": "Volver a leer",
    "showcase_text": "Regístrate a más tardar el 31 de enero de 2027 y ten **Pro gratis durante 12 meses**, desde el día en que abran los planes."
   },
   "it": {
    "title": "I piani Gratis, Pro e Premium",
    "intro": "Ogni membro ha Premium gratis finché non aprono i piani.",
    "button_label": "Iscriviti gratis",
    "member_button_label": "Torna a leggere",
    "showcase_text": "Iscriviti entro il 31 gennaio 2027 e avrai **Pro gratis per 12 mesi**, dal giorno in cui aprono i piani."
   },
   "pt": {
    "title": "Planos Grátis, Pro e Premium",
    "intro": "Cada membro tem o Premium de graça até os planos abrirem.",
    "button_label": "Criar conta grátis",
    "member_button_label": "Voltar a ler",
    "showcase_text": "Crie a conta até 31 de janeiro de 2027 e tenha o **Pro grátis por 12 meses**, a partir do dia em que os planos abrirem."
   }
  },
  {
   "id": "plans-cards",
   "kind": "plan_cards",
   "en": {
    "heading": "What’s in each plan",
    "plans": "## Free | Open now\nRead, write and talk\n3 bookshelves of 10 stories\nStats for the last 30 days\nA small Story Atlas, for notes on characters and places\n## Pro | Coming soon | Everything in Free, plus\n10 bookshelves, no story limit\n30 chapters offline, once the apps are out\nStats for 12 months\nSeries Atlas for 2 series\n## Premium | Free until plans open | Everything in Pro, plus\nNo limit on bookshelves or offline chapters\nSeries Atlas for every series\nStory Atlas with no limits\nEvery stat, for any dates"
   },
   "ro": {
    "heading": "Ce găsești în fiecare plan",
    "plans": "## Gratuit | Deschis acum\nCitești, scrii și discuți\n3 rafturi a câte 10 povești\nStatistici pe ultimele 30 de zile\nUn Story Atlas mic, pentru notițe despre personaje și locuri\n## Pro | În curând | Tot ce are Gratuit, plus\n10 rafturi, oricâte povești\n30 de capitole offline, când apar aplicațiile\nStatistici pe 12 luni\nSeries Atlas pentru 2 serii\n## Premium | Gratuit până se deschid planurile | Tot ce are Pro, plus\nRafturi și capitole offline fără limită\nSeries Atlas pentru fiecare serie\nStory Atlas fără limite\nToate statisticile, pentru orice perioadă"
   },
   "sv": {
    "heading": "Det här ingår i varje abonnemang",
    "plans": "## Gratis | Öppet nu\nLäs, skriv och prata\n3 bokhyllor med 10 berättelser i varje\nStatistik för de senaste 30 dagarna\nEn liten Story Atlas, för anteckningar om karaktärer och platser\n## Pro | Kommer snart | Allt i Gratis, och dessutom\n10 bokhyllor, hur många berättelser som helst\n30 kapitel offline, när apparna är här\nStatistik för 12 månader\nStory Atlas för 2 serier\n## Premium | Gratis tills abonnemangen öppnar | Allt i Pro, och dessutom\nIngen gräns för bokhyllor eller kapitel offline\nStory Atlas för alla serier\nStory Atlas utan gränser\nAll statistik, för vilka datum som helst"
   },
   "nb": {
    "heading": "Dette får du i hvert abonnement",
    "plans": "## Gratis | Åpent nå\nLes, skriv og snakk\n3 bokhyller med 10 fortellinger i hver\nStatistikk for de siste 30 dagene\nEt lite Story Atlas, for notater om karakterer og steder\n## Pro | Kommer snart | Alt i Gratis, og i tillegg\n10 bokhyller, så mange fortellinger du vil\n30 kapitler uten nett, når appene er klare\nStatistikk for 12 måneder\nStory Atlas for 2 serier\n## Premium | Gratis til abonnementene åpner | Alt i Pro, og i tillegg\nIngen grense for bokhyller eller kapitler uten nett\nStory Atlas for alle serier\nStory Atlas uten grenser\nAll statistikk, for hvilke datoer som helst"
   },
   "da": {
    "heading": "Det får du i hvert abonnement",
    "plans": "## Gratis | Åbent nu\nLæs, skriv og snak\n3 boghylder med 10 fortællinger på hver\nStatistik for de seneste 30 dage\nEt lille Story Atlas til noter om karakterer og steder\n## Pro | Kommer snart | Alt i Gratis, plus\n10 boghylder, så mange fortællinger du vil\n30 kapitler offline, når appsene er klar\nStatistik for 12 måneder\nStory Atlas til 2 serier\n## Premium | Gratis, indtil abonnementerne åbner | Alt i Pro, plus\nIngen grænse for boghylder eller offlinekapitler\nStory Atlas til alle serier\nStory Atlas uden grænser\nAl statistik, for alle datoer"
   },
   "de": {
    "heading": "Das steckt in jedem Tarif",
    "plans": "## Kostenlos | Jetzt verfügbar\nLesen, schreiben und reden\n3 Bücherregale mit je 10 Geschichten\nStatistik der letzten 30 Tage\nEin kleiner Story Atlas für Notizen zu Figuren und Orten\n## Pro | Kommt bald | Alles aus Kostenlos, dazu\n10 Bücherregale, beliebig viele Geschichten\n30 Kapitel offline, sobald die Apps da sind\nStatistik für 12 Monate\nStory Atlas für 2 Reihen\n## Premium | Kostenlos, bis die Tarife starten | Alles aus Pro, dazu\nUnbegrenzt viele Bücherregale und Kapitel offline\nStory Atlas für alle Reihen\nStory Atlas ohne Grenzen\nAlle Statistiken, für jeden Zeitraum"
   },
   "fr": {
    "heading": "Le contenu de chaque formule",
    "plans": "## Gratuit | Ouvert maintenant\nLire, écrire et discuter\n3 étagères de 10 histoires\nStatistiques des 30 derniers jours\nUn petit Story Atlas, pour des notes sur les personnages et les lieux\n## Pro | Bientôt | Tout ce qu’il y a dans Gratuit, plus\n10 étagères, sans limite d’histoires\n30 chapitres hors connexion, dès la sortie des applis\nStatistiques sur 12 mois\nStory Atlas pour 2 séries\n## Premium | Gratuit jusqu’à l’ouverture des formules | Tout ce qu’il y a dans Pro, plus\nÉtagères et chapitres hors connexion sans limite\nStory Atlas pour chaque série\nStory Atlas sans limite\nToutes les statistiques, pour toutes les dates"
   },
   "es": {
    "heading": "Qué hay en cada plan",
    "plans": "## Gratis | Ya abierto\nLeer, escribir y conversar\n3 estanterías de 10 historias\nEstadísticas de los últimos 30 días\nUn Story Atlas pequeño, para notas sobre personajes y lugares\n## Pro | Próximamente | Todo lo de Gratis, y además\n10 estanterías, sin límite de historias\n30 capítulos sin conexión, cuando salgan las aplicaciones\nEstadísticas de 12 meses\nStory Atlas para 2 series\n## Premium | Gratis hasta que abran los planes | Todo lo de Pro, y además\nEstanterías y capítulos sin conexión, sin límite\nStory Atlas para todas las series\nStory Atlas sin límites\nTodas las estadísticas, para cualquier fecha"
   },
   "it": {
    "heading": "Che cosa c’è in ogni piano",
    "plans": "## Gratis | Già aperto\nLeggere, scrivere e parlare\n3 librerie da 10 storie\nStatistiche degli ultimi 30 giorni\nUn piccolo Story Atlas, per gli appunti su personaggi e luoghi\n## Pro | In arrivo | Tutto quello di Gratis, più\n10 librerie, senza limite di storie\n30 capitoli offline, quando usciranno le app\nStatistiche per 12 mesi\nStory Atlas per 2 serie\n## Premium | Gratis finché non aprono i piani | Tutto quello di Pro, più\nLibrerie e capitoli offline senza limiti\nStory Atlas per ogni serie\nStory Atlas senza limiti\nTutte le statistiche, per qualsiasi data"
   },
   "pt": {
    "heading": "O que há em cada plano",
    "plans": "## Grátis | Já aberto\nLer, escrever e conversar\n3 estantes de 10 histórias\nEstatísticas dos últimos 30 dias\nUm pequeno Story Atlas, para notas sobre personagens e lugares\n## Pro | Em breve | Tudo do Grátis e mais\n10 estantes, sem limite de histórias\n30 capítulos offline, quando os aplicativos saírem\nEstatísticas de 12 meses\nStory Atlas para 2 séries\n## Premium | Grátis até os planos abrirem | Tudo do Pro e mais\nEstantes e capítulos offline sem limite\nStory Atlas para todas as séries\nStory Atlas sem limites\nTodas as estatísticas, para qualquer período"
   }
  },
  {
   "id": "plans-table",
   "kind": "plan_table",
   "en": {
    "heading": "Compare the plans",
    "intro": "From the day plans open",
    "columns": "Free | Open now\nPro | Coming soon\nPremium | Free until plans open",
    "rows": "# Reading\nStories and classics | New stories and {{classicsCount}} classics | ✓ | ✓ | ✓\nBookshelves | Private until you share | 3 shelves of 10 stories | 10 shelves, no story limit | No limit\nOffline chapters | In the apps, once out | ✗ | 30 chapters | No limit\n# Writing\nWrite, publish and talk | Chapters, comments on lines, forums and spaces | ✓ | ✓ | ✓\nVersion history | Bring back an earlier version | 14 days | 30 days | No limit\nStory Atlas | Notes on characters and places, beside the draft | Every part, with limits | More room than Free | No limits\nSeries Atlas | One set of notes for a whole series | ✗ | 2 series | Every series\n# Readers and stats\nTotal reads, likes and comments | Since the first chapter | ✓ | ✓ | ✓\nStats by date | See how a story did last month | Last 30 days | Up to 12 months | Any dates\nRead-through and countries | How many people read on, and from which countries | ✗ | ✓ | ✓\nLikes and comments per 100 reads | A fair way to compare chapters | ✗ | ✓ | ✓\nDownload the stats | As a spreadsheet (CSV) | ✗ | ✗ | ✓",
    "note": "There are no ads on {{productName}} now. If we add them one day, they won’t be personalized."
   },
   "ro": {
    "heading": "Compară planurile",
    "intro": "Din ziua în care se deschid planurile",
    "columns": "Gratuit | Deschis acum\nPro | În curând\nPremium | Gratuit până se deschid planurile",
    "rows": "# Citit\nPovești și clasici | Povești noi și {{classicsCount}} clasici | ✓ | ✓ | ✓\nRafturi | Private până le împarți | 3 rafturi a câte 10 povești | 10 rafturi, oricâte povești | Fără limită\nCapitole offline | În aplicații, când apar | ✗ | 30 de capitole | Fără limită\n# Scris\nScrii, publici și discuți | Capitole, comentarii pe rânduri, forumuri și spații | ✓ | ✓ | ✓\nIstoricul versiunilor | Readuci o versiune mai veche | 14 zile | 30 de zile | Fără limită\nStory Atlas | Notițe despre personaje și locuri, lângă ciornă | Fiecare parte, cu limite | Mai mult loc decât Gratuit | Fără limite\nSeries Atlas | Aceleași notițe pentru o serie întreagă | ✗ | 2 serii | Fiecare serie\n# Cititori și statistici\nTotal citiri, aprecieri și comentarii | De la primul capitol | ✓ | ✓ | ✓\nStatistici pe perioade | Vezi cum i-a mers unei povești luna trecută | Ultimele 30 de zile | Până la 12 luni | Orice perioadă\nCitire până la capăt și țări | Câți citesc mai departe și din ce țări | ✗ | ✓ | ✓\nAprecieri și comentarii la 100 de citiri | Un mod corect de a compara capitolele | ✗ | ✓ | ✓\nDescarci statisticile | Ca tabel (CSV) | ✗ | ✗ | ✓",
    "note": "Acum nu sunt reclame pe {{productName}}. Dacă le adăugăm într-o zi, nu vor fi personalizate."
   },
   "sv": {
    "heading": "Jämför abonnemangen",
    "intro": "Från den dag abonnemangen öppnar",
    "columns": "Gratis | Öppet nu\nPro | Kommer snart\nPremium | Gratis tills abonnemangen öppnar",
    "rows": "# Läsa\nBerättelser och klassiker | Nya berättelser och {{classicsCount}} klassiker | ✓ | ✓ | ✓\nBokhyllor | Privata tills du delar dem | 3 hyllor med 10 berättelser i varje | 10 hyllor, hur många berättelser som helst | Ingen gräns\nKapitel offline | I apparna, när de är här | ✗ | 30 kapitel | Ingen gräns\n# Skriva\nSkriv, publicera och prata | Kapitel, kommentarer på rader, forum och rum | ✓ | ✓ | ✓\nVersionshistorik | Ta tillbaka en tidigare version | 14 dagar | 30 dagar | Ingen gräns\nStory Atlas | Anteckningar om karaktärer och platser, bredvid utkastet | Alla delar, med gränser | Mer plats än Gratis | Inga gränser\nAtlas för serier | Samma anteckningar för en hel serie | ✗ | 2 serier | Alla serier\n# Läsare och statistik\nLäsningar, gilla-markeringar och kommentarer totalt | Sedan första kapitlet | ✓ | ✓ | ✓\nStatistik per period | Se hur det gick för en berättelse förra månaden | Senaste 30 dagarna | Upp till 12 månader | Vilka datum som helst\nLäser vidare och länder | Hur många som läser vidare, och från vilka länder | ✗ | ✓ | ✓\nGilla-markeringar och kommentarer per 100 läsningar | Ett rättvist sätt att jämföra kapitel | ✗ | ✓ | ✓\nLadda ner statistiken | Som kalkylblad (CSV) | ✗ | ✗ | ✓",
    "note": "Det finns inga annonser på {{productName}} nu. Om vi lägger till dem en dag kommer de inte att vara personanpassade."
   },
   "nb": {
    "heading": "Sammenlign abonnementene",
    "intro": "Fra dagen abonnementene åpner",
    "columns": "Gratis | Åpent nå\nPro | Kommer snart\nPremium | Gratis til abonnementene åpner",
    "rows": "# Lesing\nFortellinger og klassikere | Nye fortellinger og {{classicsCount}} klassikere | ✓ | ✓ | ✓\nBokhyller | Private til du deler dem | 3 hyller med 10 fortellinger i hver | 10 hyller, så mange fortellinger du vil | Ingen grense\nKapitler uten nett | I appene, når de er klare | ✗ | 30 kapitler | Ingen grense\n# Skriving\nSkriv, publiser og snakk | Kapitler, kommentarer på linjer, forum og rom | ✓ | ✓ | ✓\nVersjonshistorikk | Hent tilbake en tidligere versjon | 14 dager | 30 dager | Ingen grense\nStory Atlas | Notater om karakterer og steder, ved siden av utkastet | Alle deler, med grenser | Mer plass enn Gratis | Ingen grenser\nAtlas for serier | Felles notater for en hel serie | ✗ | 2 serier | Alle serier\n# Lesere og statistikk\nLesninger, likerklikk og kommentarer totalt | Siden første kapittel | ✓ | ✓ | ✓\nStatistikk per periode | Se hvordan det gikk med en fortelling forrige måned | Siste 30 dager | Opptil 12 måneder | Hvilke datoer som helst\nVidere lesing og land | Hvor mange som leser videre, og fra hvilke land | ✗ | ✓ | ✓\nLikerklikk og kommentarer per 100 lesninger | En rettferdig måte å sammenligne kapitler på | ✗ | ✓ | ✓\nLast ned statistikken | Som regneark (CSV) | ✗ | ✗ | ✓",
    "note": "Det er ingen annonser på {{productName}} nå. Hvis vi legger dem til en dag, blir de ikke personlig tilpasset."
   },
   "da": {
    "heading": "Sammenlign abonnementerne",
    "intro": "Fra den dag, abonnementerne åbner",
    "columns": "Gratis | Åbent nu\nPro | Kommer snart\nPremium | Gratis, indtil abonnementerne åbner",
    "rows": "# Læsning\nFortællinger og klassikere | Nye fortællinger og {{classicsCount}} klassikere | ✓ | ✓ | ✓\nBoghylder | Private, til du deler dem | 3 hylder med 10 fortællinger på hver | 10 hylder, så mange fortællinger du vil | Ingen grænse\nOfflinekapitler | I appsene, når de er klar | ✗ | 30 kapitler | Ingen grænse\n# Skrivning\nSkriv, publicer og snak | Kapitler, kommentarer til linjer, forummer og rum | ✓ | ✓ | ✓\nVersionshistorik | Hent en tidligere version frem igen | 14 dage | 30 dage | Ingen grænse\nStory Atlas | Noter om karakterer og steder ved siden af kladden | Alle dele, med grænser | Mere plads end i Gratis | Ingen grænser\nAtlas for serier | Fælles noter til en hel serie | ✗ | 2 serier | Alle serier\n# Læsere og statistik\nLæsninger, likes og kommentarer i alt | Siden første kapitel | ✓ | ✓ | ✓\nStatistik for en periode | Se, hvordan det gik en fortælling i sidste måned | Seneste 30 dage | Op til 12 måneder | Alle datoer\nVidere læsning og lande | Hvor mange der læser videre, og fra hvilke lande | ✗ | ✓ | ✓\nLikes og kommentarer pr. 100 læsninger | En fair måde at sammenligne kapitler på | ✗ | ✓ | ✓\nDownload statistikken | Som regneark (CSV) | ✗ | ✗ | ✓",
    "note": "Der er ingen annoncer på {{productName}} nu. Hvis vi tilføjer dem en dag, bliver de ikke tilpasset den enkelte."
   },
   "de": {
    "heading": "Vergleiche die Tarife",
    "intro": "Ab dem Tag, an dem die Tarife starten",
    "columns": "Kostenlos | Jetzt verfügbar\nPro | Kommt bald\nPremium | Kostenlos, bis die Tarife starten",
    "rows": "# Lesen\nGeschichten und Klassiker | Neue Geschichten und {{classicsCount}} Klassiker | ✓ | ✓ | ✓\nBücherregale | Privat, bis du sie teilst | 3 Regale mit je 10 Geschichten | 10 Regale, beliebig viele Geschichten | Unbegrenzt\nKapitel offline | In den Apps, sobald sie da sind | ✗ | 30 Kapitel | Unbegrenzt\n# Schreiben\nSchreiben, veröffentlichen, reden | Kapitel, Kommentare zu Zeilen, Foren und Räume | ✓ | ✓ | ✓\nVersionsverlauf | Hol eine frühere Version zurück | 14 Tage | 30 Tage | Unbegrenzt\nStory Atlas | Notizen zu Figuren und Orten, neben dem Entwurf | Alle Teile, mit Grenzen | Mehr Platz als bei Kostenlos | Ohne Grenzen\nAtlas für Reihen | Gemeinsame Notizen für eine ganze Reihe | ✗ | 2 Reihen | Alle Reihen\n# Publikum und Statistik\nAufrufe, Likes und Kommentare insgesamt | Seit dem ersten Kapitel | ✓ | ✓ | ✓\nStatistiken nach Zeitraum | Sieh nach, wie eine Geschichte letzten Monat lief | Letzte 30 Tage | Bis zu 12 Monate | Jeder Zeitraum\nWeiterlesen und Länder | Wie viele weiterlesen und aus welchen Ländern | ✗ | ✓ | ✓\nLikes und Kommentare pro 100 Aufrufe | So lassen sich Kapitel fair vergleichen | ✗ | ✓ | ✓\nStatistik herunterladen | Als Tabelle (CSV) | ✗ | ✗ | ✓",
    "note": "Auf {{productName}} gibt es im Moment keine Anzeigen. Falls wir eines Tages welche einführen, werden sie nicht personalisiert sein."
   },
   "fr": {
    "heading": "Compare les formules",
    "intro": "Dès le jour de l’ouverture des formules",
    "columns": "Gratuit | Ouvert maintenant\nPro | Bientôt\nPremium | Gratuit jusqu’à l’ouverture des formules",
    "rows": "# Lecture\nHistoires et classiques | De nouvelles histoires et {{classicsCount}} classiques | ✓ | ✓ | ✓\nÉtagères | Privées jusqu’à ce que tu les partages | 3 étagères de 10 histoires | 10 étagères, sans limite d’histoires | Sans limite\nChapitres hors connexion | Dans les applis, dès leur sortie | ✗ | 30 chapitres | Sans limite\n# Écriture\nÉcrire, publier et discuter | Chapitres, commentaires sur les phrases, forums et espaces | ✓ | ✓ | ✓\nHistorique des versions | Retrouve une version précédente | 14 jours | 30 jours | Sans limite\nStory Atlas | Des notes sur les personnages et les lieux, à côté du brouillon | Chaque partie, avec des limites | Plus de place que dans Gratuit | Sans limite\nAtlas de série | Les mêmes notes pour toute une série | ✗ | 2 séries | Chaque série\n# Public et statistiques\nTotal des lectures, J’aime et commentaires | Depuis le premier chapitre | ✓ | ✓ | ✓\nStatistiques par période | Vois comment une histoire a marché le mois dernier | 30 derniers jours | Jusqu’à 12 mois | Toutes les dates\nSuite de la lecture et pays | Combien de personnes lisent la suite, et depuis quels pays | ✗ | ✓ | ✓\nJ’aime et commentaires pour 100 lectures | Une façon juste de comparer les chapitres | ✗ | ✓ | ✓\nTélécharger les statistiques | Dans un tableur (CSV) | ✗ | ✗ | ✓",
    "note": "Il n’y a pas de publicité sur {{productName}} en ce moment. Si nous en ajoutons un jour, elle ne sera pas personnalisée."
   },
   "es": {
    "heading": "Compara los planes",
    "intro": "Desde el día en que abran los planes",
    "columns": "Gratis | Ya abierto\nPro | Próximamente\nPremium | Gratis hasta que abran los planes",
    "rows": "# Lectura\nHistorias y clásicos | Historias nuevas y {{classicsCount}} clásicos | ✓ | ✓ | ✓\nEstanterías | Privadas hasta que las compartas | 3 estanterías de 10 historias | 10 estanterías, sin límite de historias | Sin límite\nCapítulos sin conexión | En las aplicaciones, cuando salgan | ✗ | 30 capítulos | Sin límite\n# Escritura\nEscribir, publicar y conversar | Capítulos, comentarios en las líneas, foros y espacios | ✓ | ✓ | ✓\nHistorial de versiones | Recupera una versión anterior | 14 días | 30 días | Sin límite\nStory Atlas | Notas sobre personajes y lugares, junto al borrador | Todas las partes, con límites | Más espacio que en Gratis | Sin límites\nAtlas de la serie | Las mismas notas para toda una serie | ✗ | 2 series | Todas las series\n# Lectores y estadísticas\nTotal de lecturas, me gusta y comentarios | Desde el primer capítulo | ✓ | ✓ | ✓\nEstadísticas por fechas | Mira cómo le fue a una historia el mes pasado | Últimos 30 días | Hasta 12 meses | Cualquier fecha\nContinuidad de lectura y países | Cuántas personas siguen leyendo y desde qué países | ✗ | ✓ | ✓\nMe gusta y comentarios por cada 100 lecturas | Una forma justa de comparar capítulos | ✗ | ✓ | ✓\nDescargar las estadísticas | En una hoja de cálculo (CSV) | ✗ | ✗ | ✓",
    "note": "Ahora no hay publicidad en {{productName}}. Si algún día la agregamos, no será personalizada."
   },
   "it": {
    "heading": "Confronta i piani",
    "intro": "Dal giorno in cui aprono i piani",
    "columns": "Gratis | Già aperto\nPro | In arrivo\nPremium | Gratis finché non aprono i piani",
    "rows": "# Lettura\nStorie e classici | Nuove storie e {{classicsCount}} classici | ✓ | ✓ | ✓\nLibrerie | Private finché non le condividi | 3 librerie da 10 storie | 10 librerie, senza limite di storie | Senza limiti\nCapitoli offline | Nelle app, quando usciranno | ✗ | 30 capitoli | Senza limiti\n# Scrittura\nScrivere, pubblicare e parlare | Capitoli, commenti alle righe, forum e spazi | ✓ | ✓ | ✓\nCronologia delle versioni | Riporta indietro una versione precedente | 14 giorni | 30 giorni | Senza limiti\nStory Atlas | Appunti su personaggi e luoghi, accanto alla bozza | Ogni parte, con limiti | Più spazio che in Gratis | Senza limiti\nAtlas di serie | Gli stessi appunti per un’intera serie | ✗ | 2 serie | Ogni serie\n# Lettori e statistiche\nTotale di letture, mi piace e commenti | Dal primo capitolo | ✓ | ✓ | ✓\nStatistiche per periodo | Guarda com’è andata una storia il mese scorso | Ultimi 30 giorni | Fino a 12 mesi | Qualsiasi data\nChi continua a leggere e paesi | Quante persone vanno avanti, e da quali paesi | ✗ | ✓ | ✓\nMi piace e commenti ogni 100 letture | Un modo giusto di confrontare i capitoli | ✗ | ✓ | ✓\nScaricare le statistiche | In un foglio di calcolo (CSV) | ✗ | ✗ | ✓",
    "note": "Adesso non c’è pubblicità su {{productName}}. Se un giorno la aggiungiamo, non sarà personalizzata."
   },
   "pt": {
    "heading": "Compare os planos",
    "intro": "A partir do dia em que os planos abrirem",
    "columns": "Grátis | Já aberto\nPro | Em breve\nPremium | Grátis até os planos abrirem",
    "rows": "# Leitura\nHistórias e clássicos | Histórias novas e {{classicsCount}} clássicos | ✓ | ✓ | ✓\nEstantes | Privadas até você compartilhar | 3 estantes de 10 histórias | 10 estantes, sem limite de histórias | Sem limite\nCapítulos offline | Nos aplicativos, quando saírem | ✗ | 30 capítulos | Sem limite\n# Escrita\nEscrever, publicar e conversar | Capítulos, comentários em frases, fóruns e espaços | ✓ | ✓ | ✓\nHistórico de versões | Recupere uma versão anterior | 14 dias | 30 dias | Sem limite\nStory Atlas | Notas sobre personagens e lugares, ao lado do rascunho | Todas as partes, com limites | Mais espaço que no Grátis | Sem limites\nAtlas da série | As mesmas notas para uma série inteira | ✗ | 2 séries | Todas as séries\n# Leitores e estatísticas\nTotal de leituras, curtidas e comentários | Desde o primeiro capítulo | ✓ | ✓ | ✓\nEstatísticas por período | Veja como uma história foi no mês passado | Últimos 30 dias | Até 12 meses | Qualquer período\nContinuidade da leitura e países | Quantas pessoas continuam lendo e de quais países | ✗ | ✓ | ✓\nCurtidas e comentários por 100 leituras | Um jeito justo de comparar capítulos | ✗ | ✓ | ✓\nBaixar as estatísticas | Em uma planilha (CSV) | ✗ | ✗ | ✓",
    "note": "Não há anúncios no {{productName}} agora. Se um dia adicionarmos anúncios, eles não serão personalizados."
   }
  },
  {
   "id": "plans-questions",
   "kind": "questions",
   "en": {
    "heading": "Questions about plans",
    "items": [
     {
      "question": "How much will Pro and Premium cost?",
      "answer": "We haven’t set the prices yet, but we’ll publish them before any plan starts."
     },
     {
      "question": "What happens when plans open?",
      "answer": "You stay on Free or pick a plan. If you join by 31 January 2027, Pro is free for 12 months, starting the day plans open. With an invite link it’s 24 months."
     },
     {
      "question": "Do students pay?",
      "answer": "They can stay on Free, like everybody else. If their school has a class space, they get Premium for free."
     }
    ]
   },
   "ro": {
    "heading": "Întrebări despre planuri",
    "items": [
     {
      "question": "Cât vor costa Pro și Premium?",
      "answer": "Încă nu am stabilit prețurile, dar le publicăm înainte să înceapă vreun plan."
     },
     {
      "question": "Ce se întâmplă când se deschid planurile?",
      "answer": "Rămâi pe Gratuit sau alegi un plan. Dacă te înscrii până pe 31 ianuarie 2027, Pro e gratuit 12 luni, din ziua în care se deschid planurile. Cu un link de invitație sunt 24 de luni."
     },
     {
      "question": "Elevii plătesc?",
      "answer": "Pot rămâne pe Gratuit, ca toată lumea. Dacă școala lor are un spațiu de clasă, au Premium gratuit."
     }
    ]
   },
   "sv": {
    "heading": "Frågor om abonnemangen",
    "items": [
     {
      "question": "Vad kommer Pro och Premium att kosta?",
      "answer": "Vi har inte bestämt priserna än, men vi publicerar dem innan något abonnemang börjar."
     },
     {
      "question": "Vad händer när abonnemangen öppnar?",
      "answer": "Du stannar på Gratis eller väljer ett abonnemang. Om du går med senast den 31 januari 2027 är Pro gratis i 12 månader, från dagen då abonnemangen öppnar. Med en inbjudningslänk blir det 24 månader."
     },
     {
      "question": "Betalar elever?",
      "answer": "De kan stanna på Gratis, precis som alla andra. Om skolan har ett klassrum hos oss får de Premium gratis."
     }
    ]
   },
   "nb": {
    "heading": "Spørsmål om abonnementene",
    "items": [
     {
      "question": "Hva kommer Pro og Premium til å koste?",
      "answer": "Vi har ikke bestemt prisene ennå, men vi publiserer dem før noe abonnement starter."
     },
     {
      "question": "Hva skjer når abonnementene åpner?",
      "answer": "Du blir på Gratis eller velger et abonnement. Hvis du blir med senest 31. januar 2027, er Pro gratis i 12 måneder, fra den dagen abonnementene åpner. Med en invitasjonslenke blir det 24 måneder."
     },
     {
      "question": "Betaler elevene?",
      "answer": "De kan bli på Gratis, akkurat som alle andre. Hvis skolen har et klasserom hos oss, får de Premium gratis."
     }
    ]
   },
   "da": {
    "heading": "Spørgsmål om abonnementerne",
    "items": [
     {
      "question": "Hvad kommer Pro og Premium til at koste?",
      "answer": "Vi har ikke fastsat priserne endnu, men vi offentliggør dem, før noget abonnement begynder."
     },
     {
      "question": "Hvad sker der, når abonnementerne åbner?",
      "answer": "Du bliver på Gratis eller vælger et abonnement. Hvis du bliver medlem senest den 31. januar 2027, er Pro gratis i 12 måneder fra den dag, abonnementerne åbner. Med et invitationslink er det 24 måneder."
     },
     {
      "question": "Skal elever betale?",
      "answer": "De kan blive på Gratis ligesom alle andre. Hvis deres skole har et klasserum hos os, får de Premium gratis."
     }
    ]
   },
   "de": {
    "heading": "Fragen zu den Tarifen",
    "items": [
     {
      "question": "Was werden Pro und Premium kosten?",
      "answer": "Die Preise stehen noch nicht fest, aber wir veröffentlichen sie, bevor ein Tarif startet."
     },
     {
      "question": "Was passiert, wenn die Tarife starten?",
      "answer": "Du bleibst bei Kostenlos oder wählst einen Tarif. Wenn du bis zum 31. Januar 2027 Mitglied wirst, ist Pro 12 Monate kostenlos, ab dem Tag, an dem die Tarife starten. Mit einem Einladungslink sind es 24 Monate."
     },
     {
      "question": "Müssen Schülerinnen und Schüler zahlen?",
      "answer": "Sie können bei Kostenlos bleiben, wie alle anderen auch. Wenn ihre Schule einen Klassenraum bei uns hat, bekommen sie Premium kostenlos."
     }
    ]
   },
   "fr": {
    "heading": "Questions sur les formules",
    "items": [
     {
      "question": "Combien coûteront Pro et Premium ?",
      "answer": "Nous n’avons pas encore fixé les prix, mais nous les publierons avant le début de toute formule."
     },
     {
      "question": "Que se passe-t-il à l’ouverture des formules ?",
      "answer": "Tu restes sur Gratuit ou tu choisis une formule. Si tu t’inscris au plus tard le 31 janvier 2027, Pro est gratuit pendant 12 mois, à partir du jour où les formules ouvrent. Avec un lien d’invitation, c’est 24 mois."
     },
     {
      "question": "Les élèves paient-ils ?",
      "answer": "Ils peuvent rester sur Gratuit, comme tout le monde. Si leur école a un espace de classe, ils ont Premium gratuitement."
     }
    ]
   },
   "es": {
    "heading": "Preguntas sobre los planes",
    "items": [
     {
      "question": "¿Cuánto costarán Pro y Premium?",
      "answer": "Todavía no hemos fijado los precios, pero los publicaremos antes de que empiece cualquier plan."
     },
     {
      "question": "¿Qué pasa cuando abran los planes?",
      "answer": "Te quedas en Gratis o eliges un plan. Si te registras a más tardar el 31 de enero de 2027, Pro es gratis durante 12 meses, desde el día en que abran los planes. Con un enlace de invitación son 24 meses."
     },
     {
      "question": "¿Pagan los estudiantes?",
      "answer": "Pueden quedarse en Gratis, como todo el mundo. Si su escuela tiene un espacio de clase, tienen Premium gratis."
     }
    ]
   },
   "it": {
    "heading": "Domande sui piani",
    "items": [
     {
      "question": "Quanto costeranno Pro e Premium?",
      "answer": "Non abbiamo ancora deciso i prezzi, ma li pubblicheremo prima che parta qualsiasi piano."
     },
     {
      "question": "Che cosa succede quando aprono i piani?",
      "answer": "Resti su Gratis o scegli un piano. Se ti iscrivi entro il 31 gennaio 2027, Pro è gratis per 12 mesi, dal giorno in cui aprono i piani. Con un link di invito sono 24 mesi."
     },
     {
      "question": "Gli studenti pagano?",
      "answer": "Possono restare su Gratis, come tutti gli altri. Se la loro scuola ha uno spazio classe, hanno Premium gratis."
     }
    ]
   },
   "pt": {
    "heading": "Perguntas sobre os planos",
    "items": [
     {
      "question": "Quanto vão custar o Pro e o Premium?",
      "answer": "Ainda não definimos os preços, mas vamos publicá-los antes de qualquer plano começar."
     },
     {
      "question": "O que acontece quando os planos abrirem?",
      "answer": "Você continua no Grátis ou escolhe um plano. Se você criar a conta até 31 de janeiro de 2027, o Pro é grátis por 12 meses, a partir do dia em que os planos abrirem. Com um link de convite, são 24 meses."
     },
     {
      "question": "Os estudantes pagam?",
      "answer": "Podem continuar no Grátis, como todo mundo. Se a escola tiver um espaço de turma, eles têm o Premium de graça."
     }
    ]
   }
  },
  {
   "id": "plans-end",
   "kind": "closing",
   "tint": "sky",
   "closing_picture": "fluff",
   "link": "/write/new",
   "en": {
    "heading": "Join now, decide later",
    "body": "Nobody pays without choosing a plan.",
    "second_label": "Start a story"
   },
   "ro": {
    "heading": "Înscrie-te acum, alegi mai târziu",
    "body": "Nimeni nu plătește fără să aleagă un plan.",
    "second_label": "Începe o poveste"
   },
   "sv": {
    "heading": "Gå med nu, bestäm dig sen",
    "body": "Ingen betalar utan att ha valt ett abonnemang.",
    "second_label": "Börja på en berättelse"
   },
   "nb": {
    "heading": "Bli med nå, bestem deg senere",
    "body": "Ingen betaler uten å ha valgt et abonnement.",
    "second_label": "Begynn på en fortelling"
   },
   "da": {
    "heading": "Kom med nu, og vælg senere",
    "body": "Ingen betaler uden at have valgt et abonnement.",
    "second_label": "Begynd på en fortælling"
   },
   "de": {
    "heading": "Jetzt mitmachen, später entscheiden",
    "body": "Niemand zahlt, ohne einen Tarif gewählt zu haben.",
    "second_label": "Geschichte beginnen"
   },
   "fr": {
    "heading": "Inscris-toi maintenant, décide plus tard",
    "body": "Personne ne paie sans avoir choisi une formule.",
    "second_label": "Commencer une histoire"
   },
   "es": {
    "heading": "Regístrate ahora, decide después",
    "body": "Nadie paga sin haber elegido un plan.",
    "second_label": "Empezar una historia"
   },
   "it": {
    "heading": "Iscriviti ora, decidi dopo",
    "body": "Nessuno paga senza aver scelto un piano.",
    "second_label": "Comincia una storia"
   },
   "pt": {
    "heading": "Crie a conta agora, decida depois",
    "body": "Ninguém paga sem escolher um plano.",
    "second_label": "Começar uma história"
   }
  }
 ]
}
$json$::jsonb;
  -- "What happens when plans open?" from 1 February 2027 (Laura's words).
  answers_after_offer constant jsonb := $json$
{
 "en": "Stay on Free or pick a plan. If you joined by 31 January 2027, Pro is free for 12 months. If you join through an invite link, it’s free for 24 months. The free months start the day plans open.",
 "ro": "Rămâi pe Gratuit sau alegi un plan. Dacă te-ai înscris până pe 31 ianuarie 2027, Pro e gratuit 12 luni. Dacă te înscrii printr-un link de invitație, e gratuit 24 de luni. Lunile gratuite încep în ziua în care se deschid planurile.",
 "sv": "Stanna på Gratis eller välj ett abonnemang. Om du gick med senast den 31 januari 2027 är Pro gratis i 12 månader. Om du går med via en inbjudningslänk är det gratis i 24 månader. Gratismånaderna börjar den dag då abonnemangen öppnar.",
 "nb": "Bli på Gratis eller velg et abonnement. Hvis du ble med senest 31. januar 2027, er Pro gratis i 12 måneder. Hvis du blir med gjennom en invitasjonslenke, er det gratis i 24 måneder. Gratismånedene starter den dagen abonnementene åpner.",
 "da": "Bliv på Gratis, eller vælg et abonnement. Hvis du blev medlem senest den 31. januar 2027, er Pro gratis i 12 måneder. Hvis du bliver medlem via et invitationslink, er det gratis i 24 måneder. De gratis måneder begynder den dag, abonnementerne åbner.",
 "de": "Bleib bei Kostenlos oder wähle einen Tarif. Wenn du bis zum 31. Januar 2027 Mitglied geworden bist, ist Pro 12 Monate kostenlos. Wenn du über einen Einladungslink Mitglied wirst, ist es 24 Monate kostenlos. Die kostenlosen Monate beginnen an dem Tag, an dem die Tarife starten.",
 "fr": "Reste sur Gratuit ou choisis une formule. Si ton inscription date du 31 janvier 2027 au plus tard, Pro est gratuit pendant 12 mois. Si tu t’inscris avec un lien d’invitation, il est gratuit pendant 24 mois. Les mois gratuits commencent le jour de l’ouverture des formules.",
 "es": "Quédate en Gratis o elige un plan. Si te registraste a más tardar el 31 de enero de 2027, Pro es gratis durante 12 meses. Si te registras con un enlace de invitación, es gratis durante 24 meses. Los meses gratis empiezan el día en que abran los planes.",
 "it": "Resta su Gratis o scegli un piano. Se la tua iscrizione è avvenuta entro il 31 gennaio 2027, Pro è gratis per 12 mesi. Se ti iscrivi con un link di invito, è gratis per 24 mesi. I mesi gratis cominciano il giorno dell’apertura dei piani.",
 "pt": "Continue no Grátis ou escolha um plano. Se você criou a conta até 31 de janeiro de 2027, o Pro é grátis por 12 meses. Se você criar a conta por um link de convite, ele é grátis por 24 meses. Os meses grátis começam no dia da abertura dos planos."
}
$json$::jsonb;
  content_after_offer jsonb := content_with_offer;
  content_problems text[];
  language_code text;
begin
  select pages.* into strict plans_page from public.landing_pages as pages where pages.slug = 'plans';

  -- Step 1: the February version is today's without the card, with the later answer.
  foreach language_code in array page_languages loop
    content_after_offer := content_after_offer #- array['blocks', '0', language_code, 'showcase_text'];
    content_after_offer := jsonb_set(content_after_offer,
      array['blocks', '3', language_code, 'items', '1', 'answer'], answers_after_offer -> language_code);
  end loop;

  -- Step 2: the same checks as Publish; a problem stops the release.
  content_problems := public.landing_page_problems(plans_page.page_type, content_with_offer)
    || public.landing_page_problems(plans_page.page_type, content_after_offer);
  if cardinality(content_problems) > 0 then
    raise exception 'The plans page has problems: %', content_problems using errcode = 'check_violation';
  end if;

  -- Step 3: publish both. The first dates also hold in a test database built after the offer ended,
  -- where the older versions of this page start on the day the database is built.
  update public.landing_page_versions
  set show_from = first_day_without_offer
  where page_id = plans_page.id and show_from > first_day_without_offer;
  insert into public.landing_page_versions
    (page_id, content, status, show_from, published_at, languages)
  values
    (plans_page.id, content_with_offer, 'published',
      least(public.romania_today(), first_day_without_offer - 1), clock_timestamp(), page_languages),
    (plans_page.id, content_after_offer, 'published', first_day_without_offer,
      clock_timestamp(), page_languages);
end;
$$;
