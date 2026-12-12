/*
 * Migration: the four landing pages behind the top bar's Read, Write, Together and Classes menus
 * (bundle LANDING-CTA; boards A10d, A10e, A10f and A10g of the website new look; copy from the
 * "Landing pages" doc, version 3 "writer and commuter", Robert, 12 Dec 2026, 06:41 UTC).
 *
 * Why: website page text comes only from the CMS (CLAUDE.md rule 4), so each page is an
 * information landing page staff edit in Website › Landing pages (S1-E11-14, S1-E11-34), at
 * /c/write, /c/read, /c/together and /c/teachers (the address the copy doc gives the Classes page,
 * which speaks to teachers). Robert's rules for these pages (12 Dec 2026): each hero shows the
 * product, not only words; the copy speaks to students around 19 or 20 who write or read on the
 * way, and the Classes page to teachers; Classes ends in "Write to us", because a school signs a
 * contract, and never calls class spaces free.
 *
 * What it adds:
 *   landing_block_field_rules()      the hero's product picture words (showcase_alt, _label,
 *                                    _status, _title, _text, _lines and _meta, all optional), a
 *                                    quote's line beside it (note), and two new blocks a visitor
 *                                    can use before joining: try_editor (board A10d: the small
 *                                    editor, nothing saved) and first_chapter (board A10e: a first
 *                                    chapter picked at random, with "Another one")
 *   landing_block_extra_problems()   a hero's product picture is one of the four we draw (editor,
 *                                    reader, forum, class_space) and needs its description, the
 *                                    picture's alt text, in both languages
 *   four published pages             write, read, together and teachers, in English and Romanian,
 *                                    live from 12 Dec 2026
 *
 * Fields that are the same in both languages, read by the app and never checked here as text:
 * a hero's "showcase" (which picture) and "button_direct" (the button opens its link for visitors
 * too, instead of Sign up first: "Start reading" opens Discover, "Write to us" opens Contact us).
 * What it changes for data already saved: nothing. Every new field is optional and the new block
 * kinds are new, so every saved page still passes its checks.
 * The product name is written {{productName}} where the copy needs it; the public read fills it
 * from the brand config (src/features/landing-pages/lib/brandWords.ts). The search fields name no
 * product, so a link preview needs no filling (as the About us page, ABOUT-1).
 * Safe to run twice: a page that already exists keeps its own versions.
 * Who reads it: landing_page_problems() reads both functions (Publish in the editor and the seed
 * below); src/features/landing-pages draws the pages (LandingPageScreen).
 * Tests: supabase/tests/database/520-landing-pages-cta.test.sql.
 */

/* ---------- 1. The fields of each block ---------- */

/**
 * landing_block_field_rules: the text fields of every block kind with their limits (S1-E11-14),
 * now with the hero's product picture words, a quote's line beside it and the two blocks a
 * visitor can use before joining (LANDING-CTA). The same table is landingFieldRules in
 * src/schemas/landingPages.ts.
 * Inputs: none. Returns one row per kind and field. Errors: none.
 * Where it fits: landing_page_problems().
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
    ('first_chapter', 'body', 300, false), ('first_chapter', 'button_label', 40, true);
$$;

comment on function public.landing_block_field_rules() is
  'Internal: the text fields of each landing page block, with their limits (S1-E11-14; LANDING-CTA adds the product picture words, a quote''s note, try_editor and first_chapter).';

/* ---------- 2. A hero's product picture ---------- */

/**
 * landing_block_extra_problems: a block's problems beyond its text fields. Every block keeps the
 * checks of landing_block_extra_problems_before_hero(); a hero adds its button link (BOOKS-A10)
 * and now its product picture (LANDING-CTA): one of the four pictures we draw, with its
 * description (the picture's alt text, WCAG 2.2, 1.1.1) in both languages.
 * Inputs: block (one block of the content), block_path ("blocks.0").
 * Returns: the problems as "<field path>:<problem>" (empty when none).
 * Errors: none. Where it fits: landing_page_problems().
 */
create or replace function public.landing_block_extra_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := public.landing_block_extra_problems_before_hero(block, block_path);
  hero_link text := btrim(coalesce(block ->> 'link', ''));
  showcase_kind text := btrim(coalesce(block ->> 'showcase', ''));
  has_button boolean;
  language_code text;
begin
  if block ->> 'kind' <> 'hero' then
    return problems;
  end if;
  -- Step 1 (LANDING-CTA): a product picture is one we draw, and says what it shows in both
  -- languages, because a screen reader reads that description instead of the drawing.
  if showcase_kind <> '' then
    if showcase_kind not in ('editor', 'reader', 'forum', 'class_space') then
      problems := problems || (block_path || '.showcase:unknown');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_alt'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_alt:empty');
      end if;
    end loop;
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
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link and product picture included (S1-E11-14, BOOKS-A10, LANDING-CTA).';

/* ---------- 3. The four pages ---------- */

/**
 * seed_information_page: adds one information landing page with a published version, unless a
 * page with that address already exists. Internal to this migration (dropped at the end); the same
 * steps as …_about1_about_us_page.sql.
 * Inputs: page_slug (the address after /c/) and page_content (the theme and blocks).
 * Errors: raises check_violation when the content would not pass the publish checks, so a copy
 * mistake stops the migration instead of reaching the site.
 */
create function pg_temp.seed_information_page(page_slug text, page_content jsonb)
returns void
language plpgsql
as $$
declare
  new_page_id uuid;
  content_problems text[];
begin
  -- Step 1: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 2: the page itself, unless staff (or an earlier run) already made one at this address.
  insert into public.landing_pages (slug, page_type)
  values (page_slug, 'information')
  on conflict (slug) do nothing
  returning id into new_page_id;
  if new_page_id is null then
    return;
  end if;
  -- Step 3: one published version, live from the day the menus link to it.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (new_page_id, page_content, 'published', date '2026-12-12', now());
end;
$$;

/* Write (/c/write, board A10d): for the writer with a story in a notes app. */

select pg_temp.seed_information_page('write', $json${"theme": "plum",
  "search": {"hidden": false,
    "en": {"title": "Write and publish stories online, free", "description": "Write stories, poems and essays online, one chapter at a time. Every word saves as you type. Readers follow the story and comment on the lines they liked."},
    "ro": {"title": "Scrie și publică povești online, gratuit", "description": "Scrie povești, poezii și eseuri online, câte un capitol pe rând. Fiecare cuvânt se salvează. Cititorii urmăresc povestea și comentează rândurile care le-au plăcut."}},
  "blocks": [
  {"id": "write-hero", "kind": "hero", "link": "/write/new", "showcase": "editor",
   "en": {"kicker": "Write", "title": "Write stories online, one chapter at a time", "title_accent": "and find the people who want to read them",
     "intro": "Get real readers for the story in your notes app. Post it one chapter at a time. Readers follow it and tell you which lines they liked.",
     "button_label": "Join free", "member_button_label": "Start a story",
     "showcase_alt": "The editor, with a reader’s comment on a paragraph",
     "showcase_status": "Saved · 2,140 words",
     "showcase_title": "Chapter 4 · The forty-first voice",
     "showcase_text": "> The choir counted forty voices every night. Tonight, in the deepest gallery, Ana heard forty-one, and the last one knew her name",
     "showcase_lines": "bookfox: Read it on the bus. This line made me laugh out loud.",
     "showcase_meta": "Goes up Friday, 18:00"},
   "ro": {"kicker": "Scrie", "title": "Scrie povești online, câte un capitol pe rând", "title_accent": "și găsește oamenii care vor să le citească",
     "intro": "Găsește cititori adevărați pentru povestea din aplicația de notițe. Public-o câte un capitol pe rând. Cititorii o urmăresc și îți spun ce rânduri le-au plăcut.",
     "button_label": "Înscrie-te gratuit", "member_button_label": "Începe o poveste",
     "showcase_alt": "Editorul, cu comentariul unui cititor pe un paragraf",
     "showcase_status": "Salvat · 2.140 de cuvinte",
     "showcase_title": "Capitolul 4 · Al patruzeci și unulea glas",
     "showcase_text": "> Corul număra patruzeci de glasuri în fiecare noapte. În seara asta, în galeria cea mai adâncă, Ana a auzit patruzeci și unu, iar ultimul îi știa numele",
     "showcase_lines": "bookfox: Am citit-o în autobuz. Rândul ăsta m-a făcut să râd în hohote.",
     "showcase_meta": "Apare vineri, la 18:00"}},
  {"id": "write-try", "kind": "try_editor",
   "en": {"kicker": "Try it first", "heading": "Try the editor", "body": "Type a paragraph and see how it reads. Pick prose, a poem or a play.", "button_label": "Join free to write for real"},
   "ro": {"kicker": "Încearcă întâi", "heading": "Încearcă editorul", "body": "Scrie un paragraf și vezi cum se citește. Alege proză, poezie sau piesă.", "button_label": "Înscrie-te ca să scrii de-adevăratelea"}},
  {"id": "write-quote", "kind": "quote",
   "en": {"quote": "Tonight, in the deepest gallery, Ana heard forty-one voices, and the last one knew her name.", "source": "inkwolf · The Salt Mine Choir, chapter 4", "note": "12 readers left a note on this line the night it went up."},
   "ro": {"quote": "În seara asta, în galeria cea mai adâncă, Ana a auzit patruzeci și unu de glasuri, iar ultimul îi știa numele.", "source": "inkwolf · Corul din salină, capitolul 4", "note": "12 cititori au lăsat o notă pe rândul ăsta în seara în care a apărut."}},
  {"id": "write-cards", "kind": "cards",
   "en": {"heading": "What you get from chapter one", "entries": [
     {"title": "A place that’s yours.", "body": "A profile, a pen name and every story in one place. Drafts stay private until you publish."},
     {"title": "Readers who come back.", "body": "Followers get each new chapter. They comment on the exact line they liked."},
     {"title": "Nothing gets lost.", "body": "Every word saves as you type. Start on the laptop, carry on from the phone at the same word."},
     {"title": "The story stays yours.", "body": "Every right stays with you. We never sell stories or train AI on them."}]},
   "ro": {"heading": "Ce primești de la primul capitol", "entries": [
     {"title": "Un loc care e al tău.", "body": "Un profil, un pseudonim și toate poveștile într-un singur loc. Ciornele rămân private până le publici."},
     {"title": "Cititori care revin.", "body": "Cei care te urmăresc primesc fiecare capitol nou. Comentează exact rândul care le-a plăcut."},
     {"title": "Nu se pierde nimic.", "body": "Fiecare cuvânt se salvează pe măsură ce scrii. Începi pe laptop și continui de pe telefon de la același cuvânt."},
     {"title": "Povestea rămâne a ta.", "body": "Toate drepturile rămân la tine. Nu vindem povești și nu antrenăm AI pe ele."}]}},
  {"id": "write-kinds", "kind": "text",
   "en": {"heading": "Write novels, poems and plays in any language", "body": "Thousands of languages. Poem mode keeps every line break. Plays get a cast list. Stuck? Free guides on villains, point of view and structure get the chapter moving."},
   "ro": {"heading": "Scrie romane, poezii și piese în orice limbă", "body": "Mii de limbi. Modul poezie păstrează fiecare rând. Piesele au listă de personaje. Te-ai blocat? Ghidurile gratuite despre personaje negative, punct de vedere și structură pun capitolul în mișcare."}},
  {"id": "write-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [
     {"title": "Join free", "body": "With an email address."},
     {"title": "Name the story", "body": "A cover appears on its own. Change it any time."},
     {"title": "Write chapter one", "body": "Keep it private or publish it today."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [
     {"title": "Înscrie-te gratuit", "body": "Cu o adresă de email."},
     {"title": "Dă-i un nume poveștii", "body": "Coperta apare singură. O schimbi oricând."},
     {"title": "Scrie primul capitol", "body": "Păstrează-l privat sau publică-l azi."}]}},
  {"id": "write-questions", "kind": "questions",
   "en": {"heading": "Before you start", "items": [
     {"question": "Is writing free?", "answer": "Yes. Writing, publishing and comments cost nothing. Paid plans are coming soon."},
     {"question": "Who owns the story?", "answer": "You do. Publishing only lets {{productName}} show it, until you delete it."},
     {"question": "Who can read it?", "answer": "Anyone old enough for its rating. Adult stories never reach readers under 18."}]},
   "ro": {"heading": "Înainte să începi", "items": [
     {"question": "Scrisul e gratuit?", "answer": "Da. Scrisul, publicarea și comentariile nu costă nimic. Planurile plătite vin în curând."},
     {"question": "Al cui e povestea?", "answer": "A ta. Publicarea îi permite lui {{productName}} doar s-o arate, până o ștergi."},
     {"question": "Cine o poate citi?", "answer": "Oricine are vârsta potrivită pentru clasificarea ei. Poveștile pentru adulți nu ajung la cititori sub 18 ani."}]}},
  {"id": "write-end", "kind": "call_to_action", "link": "/sign-up",
   "en": {"heading": "Post chapter one", "body": "", "button_label": "Join free"},
   "ro": {"heading": "Publică primul capitol", "body": "", "button_label": "Înscrie-te gratuit"}}]}$json$::jsonb);

/* Read (/c/read, board A10e): for the reader on the bus, tram or metro. */

select pg_temp.seed_information_page('read', $json${"theme": "plum",
  "search": {"hidden": false,
    "en": {"title": "Read stories and free classics online", "description": "Read stories and free classics online. Each chapter opens where you stopped, so a ride is enough. First chapters need no account."},
    "ro": {"title": "Citește povești și clasici gratuiți online", "description": "Citește povești și clasici gratuiți online. Fiecare capitol se deschide unde te-ai oprit, așa că ajunge un drum. Primele capitole nu cer cont."}},
  "blocks": [
  {"id": "read-hero", "kind": "hero", "link": "/discover", "button_direct": true, "showcase": "reader",
   "en": {"kicker": "Read", "title": "Read stories online, free", "title_accent": "for the ride in and the ride home",
     "intro": "Read on the ride and pick up at the same line tomorrow. Open a chapter before the doors close. The first chapter needs no account.",
     "button_label": "Start reading",
     "showcase_alt": "The reader at night, with the text size bar",
     "showcase_label": "The Salt Mine Choir · Chapter 3",
     "showcase_text": "They went down at nine, when the tourists had gone and the lamps hummed in the salt.\n\n> “Count with me,” said the choir master. Thirty-nine, forty, and then a breath where no breath should be.\n\nAna did not turn round. Nobody ever turned round.",
     "showcase_meta": "62% · the place is kept for next time"},
   "ro": {"kicker": "Citește", "title": "Citește povești online, gratuit", "title_accent": "pentru drumul dus și drumul întors",
     "intro": "Citești pe drum și continui mâine de la același rând. Deschizi un capitol până se închid ușile. Primul capitol nu cere cont.",
     "button_label": "Începe să citești",
     "showcase_alt": "Cititorul noaptea, cu bara pentru mărimea textului",
     "showcase_label": "Corul din salină · Capitolul 3",
     "showcase_text": "Au coborât la nouă, după ce plecaseră turiștii și lămpile bâzâiau în sare.\n\n> „Numărați cu mine”, a spus dirijorul. Treizeci și nouă, patruzeci și apoi o suflare acolo unde nu trebuia să fie nicio suflare.\n\nAna nu s-a întors. Nimeni nu se întorcea vreodată.",
     "showcase_meta": "62% · locul rămâne păstrat pentru data viitoare"}},
  {"id": "read-first", "kind": "first_chapter",
   "en": {"kicker": "No account needed", "heading": "Read a first chapter now", "body": "A random first chapter, free and complete. Not for you? Another one is a tap away.", "button_label": "Read chapter 1"},
   "ro": {"kicker": "Fără cont", "heading": "Citește acum un prim capitol", "body": "Un prim capitol la întâmplare, gratuit și complet. Nu e pentru tine? Altul e la o atingere distanță.", "button_label": "Citește capitolul 1"}},
  {"id": "read-quote", "kind": "quote",
   "en": {"quote": "“Christmas won’t be Christmas without any presents,” grumbled Jo, lying on the rug.", "source": "Louisa May Alcott · Little Women, 1868", "note": "The first line of a classic, free and complete, one tap from here."},
   "ro": {"quote": "„Crăciunul nu e Crăciun fără cadouri”, bombăni Jo, întinsă pe covor.", "source": "Louisa May Alcott · Micuțele doamne, 1868", "note": "Primul rând al unui clasic, gratuit și complet, la o atingere de aici."}},
  {"id": "read-cards", "kind": "cards",
   "en": {"heading": "Made for a short ride", "entries": [
     {"title": "Back at the same line.", "body": "Close it at your stop. Open it tomorrow and it’s where you left off."},
     {"title": "The next chapter is waiting.", "body": "Follow a story and new chapters show up in Continue reading."},
     {"title": "Something for every ride.", "body": "New writers every day and thousands of free classics. Pick by genre or language, finished or still going."},
     {"title": "Easy on the eyes.", "body": "Night mode and bigger text, one tap away."}]},
   "ro": {"heading": "Făcut pentru un drum scurt", "entries": [
     {"title": "Înapoi la același rând.", "body": "O închizi la stația ta. O deschizi mâine și e unde ai rămas."},
     {"title": "Următorul capitol te așteaptă.", "body": "Urmărești o poveste și capitolele noi apar la Continuă lectura."},
     {"title": "Ceva pentru fiecare drum.", "body": "Scriitori noi în fiecare zi și mii de clasici gratuiți. Alegi după gen sau limbă, terminate sau în curs."},
     {"title": "Ușor pentru ochi.", "body": "Modul de noapte și textul mai mare, la o atingere distanță."}]}},
  {"id": "read-classics", "kind": "text",
   "en": {"heading": "Free classics, in the language they were written in", "body": "Thousands of public-domain classics, from Romanian poets to Finnish novels, sit beside new stories. Each shows its source, so you know the text is whole."},
   "ro": {"heading": "Clasici gratuiți, în limba în care au fost scriși", "body": "Mii de clasici din domeniul public, de la poeți români la romane finlandeze, stau lângă poveștile noi. Fiecare își arată sursa, ca să știi că textul e întreg."}},
  {"id": "read-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [
     {"title": "Open a story", "body": "No account needed."},
     {"title": "Join free", "body": "The site remembers where you stopped."},
     {"title": "Follow it", "body": "The next chapter reaches you on its own."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [
     {"title": "Deschide o poveste", "body": "Nu ai nevoie de cont."},
     {"title": "Înscrie-te gratuit", "body": "Site-ul ține minte unde ai rămas."},
     {"title": "Urmărește-o", "body": "Capitolul următor ajunge singur la tine."}]}},
  {"id": "read-questions", "kind": "questions",
   "en": {"heading": "Before you start", "items": [
     {"question": "Is reading free?", "answer": "Yes. Every story and every classic."},
     {"question": "Are there ads?", "answer": "Not now. When ads come back, they are never personalised."},
     {"question": "Is it safe for younger readers?", "answer": "Stories rated above a reader’s age never show. Anyone can report a chapter."}]},
   "ro": {"heading": "Înainte să începi", "items": [
     {"question": "Cititul e gratuit?", "answer": "Da. Fiecare poveste și fiecare clasic."},
     {"question": "Sunt reclame?", "answer": "Nu acum. Când revin, nu sunt niciodată personalizate."},
     {"question": "E sigur pentru cititorii mai tineri?", "answer": "Poveștile peste vârsta cititorului nu i se arată. Oricine poate raporta un capitol."}]}},
  {"id": "read-end", "kind": "call_to_action", "link": "/discover",
   "en": {"heading": "Find something for tomorrow’s ride", "body": "", "button_label": "Start reading"},
   "ro": {"heading": "Găsește ceva pentru drumul de mâine", "body": "", "button_label": "Începe să citești"}}]}$json$::jsonb);

/* Together (/c/together, board A10f): for both, the writer and the reader. */

select pg_temp.seed_information_page('together', $json${"theme": "plum",
  "search": {"hidden": false,
    "en": {"title": "A community to talk about stories and writing", "description": "Comment on a paragraph, talk books in forums, start a space for a genre and message people you follow. A person reads every report."},
    "ro": {"title": "Comunitate de cititori și scriitori", "description": "Comentează un paragraf, vorbește despre cărți pe forum, deschide un spațiu pentru un gen și scrie-le celor pe care îi urmărești. Un om citește fiecare raport."}},
  "blocks": [
  {"id": "together-hero", "kind": "hero", "link": "/forums", "showcase": "forum",
   "en": {"kicker": "Together", "title": "Talk about stories, line by line", "title_accent": "with the people reading them too",
     "intro": "Finished a chapter and need to talk about it? Comment on the line, start a thread in the forums or open a space for one story.",
     "button_label": "Join free", "member_button_label": "See forums",
     "showcase_alt": "A forum thread where the writer replies",
     "showcase_label": "Together › Mystery",
     "showcase_status": "38 replies",
     "showcase_title": "Who is the forty-first voice? (chapter 3 spoilers)",
     "showcase_text": "“Thirty-nine, forty, and then a breath where no breath should be.”",
     "showcase_lines": "bookfox: Didn’t see that coming. Who is the forty-first?\n> inkwolf · Writer: Chapter 6 is out on Friday.\nteo_ink: I think it’s the lamp keeper.",
     "showcase_meta": "Report · Reply · Follow thread"},
   "ro": {"kicker": "Împreună", "title": "Vorbește despre povești, rând cu rând", "title_accent": "cu oamenii care le citesc și ei",
     "intro": "Ai terminat un capitol și vrei să vorbești despre el? Comentezi rândul, pornești o discuție pe forum sau deschizi un spațiu pentru o singură poveste.",
     "button_label": "Înscrie-te gratuit", "member_button_label": "Vezi forumurile",
     "showcase_alt": "O discuție pe forum în care răspunde autorul",
     "showcase_label": "Împreună › Mister",
     "showcase_status": "38 de răspunsuri",
     "showcase_title": "Cine e al patruzeci și unulea glas? (spoilere din capitolul 3)",
     "showcase_text": "„Treizeci și nouă, patruzeci și apoi o suflare acolo unde nu trebuia să fie nicio suflare.”",
     "showcase_lines": "bookfox: Nu mă așteptam. Cine e al patruzeci și unulea?\n> inkwolf · Autor: Capitolul 6 apare vineri.\nteo_ink: Cred că e paznicul lămpilor.",
     "showcase_meta": "Raportează · Răspunde · Urmărește discuția"}},
  {"id": "together-quote", "kind": "quote",
   "en": {"quote": "Thirty-nine, forty, and then a breath where no breath should be.", "source": "inkwolf · The Salt Mine Choir, chapter 3", "note": "12 readers stopped on this line and said so. The writer answered two of them."},
   "ro": {"quote": "Treizeci și nouă, patruzeci și apoi o suflare acolo unde nu trebuia să fie nicio suflare.", "source": "inkwolf · Corul din salină, capitolul 3", "note": "12 cititori s-au oprit pe rândul ăsta și au spus-o. Autorul le-a răspuns la doi dintre ei."}},
  {"id": "together-cards", "kind": "cards",
   "en": {"heading": "Where the talking happens", "entries": [
     {"title": "Comment on the exact line.", "body": "The writer sees what worked. Other readers answer."},
     {"title": "Forums for every kind of reader.", "body": "Genres, writing tips, swaps, book talk."},
     {"title": "A space for the people who read the same books.", "body": "Start one for a story, a genre or a writing group."},
     {"title": "A person reads every report.", "body": "Anyone can report, even without an account."}]},
   "ro": {"heading": "Unde se discută", "entries": [
     {"title": "Comentezi exact rândul.", "body": "Scriitorul vede ce a mers. Ceilalți cititori răspund."},
     {"title": "Forumuri pentru orice cititor.", "body": "Genuri, sfaturi de scris, schimburi, discuții despre cărți."},
     {"title": "Un spațiu pentru cei care citesc aceleași cărți.", "body": "Pornești unul pentru o poveste, un gen sau un grup de scris."},
     {"title": "Un om citește fiecare raportare.", "body": "Oricine poate raporta, chiar și fără cont."}]}},
  {"id": "together-groups", "kind": "text",
   "en": {"heading": "Book clubs and writing groups online", "body": "Open a space. Decide who joins and who posts. Keep one book’s talk in one place, and know when a followed thread moves."},
   "ro": {"heading": "Cluburi de carte și grupuri de scris online", "body": "Deschizi un spațiu. Decizi cine intră și cine postează. Ții discuția despre o carte într-un loc și afli când continuă o discuție urmărită."}},
  {"id": "together-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [
     {"title": "Join free", "body": "With an email address."},
     {"title": "Pick a forum or a space", "body": "By genre, by book or by writing group."},
     {"title": "Post a first comment", "body": "One line on one paragraph is enough."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [
     {"title": "Înscrie-te gratuit", "body": "Cu o adresă de email."},
     {"title": "Alege un forum sau un spațiu", "body": "După gen, după carte sau după grupul de scris."},
     {"title": "Scrie primul comentariu", "body": "Un rând despre un paragraf e de ajuns."}]}},
  {"id": "together-questions", "kind": "questions",
   "en": {"heading": "Before you join in", "items": [
     {"question": "Is it free?", "answer": "Yes. Comments, forums, spaces and messages cost nothing."},
     {"question": "Who moderates?", "answer": "Our team, plus each space’s own moderators. No machine filters what people write."}]},
   "ro": {"heading": "Înainte să intri în discuție", "items": [
     {"question": "E gratuit?", "answer": "Da. Comentariile, forumurile, spațiile și mesajele nu costă nimic."},
     {"question": "Cine moderează?", "answer": "Echipa noastră, plus moderatorii fiecărui spațiu. Niciun program nu filtrează ce scriu oamenii."}]}},
  {"id": "together-end", "kind": "call_to_action", "link": "/sign-up",
   "en": {"heading": "Join the conversation", "body": "", "button_label": "Join free"},
   "ro": {"heading": "Intră în discuție", "body": "", "button_label": "Înscrie-te gratuit"}}]}$json$::jsonb);

/* Classes (/c/teachers, board A10g): for the teacher. Ends in "Write to us": a school signs a
   contract, and class spaces are never free (Robert, 10 and 12 Dec 2026). */

select pg_temp.seed_information_page('teachers', $json${"theme": "plum",
  "search": {"hidden": false,
    "en": {"title": "Creative writing for classes, in a private space", "description": "Give each class a private writing space. Set assignments with due dates, run competitions without rankings and give certificates. No ads, ever."},
    "ro": {"title": "Scriere creativă la clasă, într-un spațiu privat", "description": "Dă-i fiecărei clase un spațiu privat de scris. Dai teme cu termen, organizezi concursuri fără clasamente și oferi diplome. Fără reclame, niciodată."}},
  "blocks": [
  {"id": "teachers-hero", "kind": "hero", "link": "/contact", "button_direct": true, "showcase": "class_space",
   "en": {"kicker": "For teachers", "title": "Creative writing for schools, in a private space", "title_accent": "where pupils write and read each other",
     "intro": "Get the class writing, and reading each other’s work. Set a task, read every draft in one place and comment on the exact paragraph. Nothing goes public.",
     "button_label": "Write to us",
     "showcase_alt": "A private class space, teacher’s view",
     "showcase_label": "Year 8 · Creative writing",
     "showcase_status": "Private · 24 pupils",
     "showcase_title": "Task: a ghost story in 500 words",
     "showcase_text": "Due Friday 23:59 · reminder goes out Thursday",
     "showcase_lines": "Wren Moss: Handed in · Tue\nInk & Ivy: Draft, 640 words\nTeo Vale: Handed in · Mon",
     "showcase_meta": "10 class points left to give this week"},
   "ro": {"kicker": "Pentru profesori", "title": "Scriere creativă pentru școli, într-un spațiu privat", "title_accent": "unde elevii scriu și se citesc unii pe alții",
     "intro": "Pune clasa să scrie și să se citească între ei. Dai o temă, citești toate ciornele într-un singur loc și comentezi pe paragraful exact. Nimic nu devine public.",
     "button_label": "Scrie-ne",
     "showcase_alt": "Un spațiu de clasă privat, cum îl vede profesorul",
     "showcase_label": "Clasa a VIII-a · Scriere creativă",
     "showcase_status": "Privat · 24 de elevi",
     "showcase_title": "Temă: o poveste cu fantome în 500 de cuvinte",
     "showcase_text": "Termen: vineri, 23:59 · amintirea pleacă joi",
     "showcase_lines": "Wren Moss: Predat · marți\nInk & Ivy: Ciornă, 640 de cuvinte\nTeo Vale: Predat · luni",
     "showcase_meta": "10 puncte de clasă rămase de dat săptămâna asta"}},
  {"id": "teachers-quote", "kind": "quote",
   "en": {"quote": "The corridor was empty, but the lockers were breathing.", "source": "Wren Moss · Year 8, a ghost story in 500 words (sample)", "note": "One line from a pupil’s draft, read by the class first."},
   "ro": {"quote": "Coridorul era gol, dar dulapurile respirau.", "source": "Wren Moss · clasa a VIII-a, o poveste cu fantome în 500 de cuvinte (exemplu)", "note": "Un rând din ciorna unui elev, citit întâi de clasă."}},
  {"id": "teachers-cards", "kind": "cards",
   "en": {"heading": "What a class space gives the class", "entries": [
     {"title": "Private, with no ads.", "body": "Only invited pupils and the teacher get in."},
     {"title": "Tasks with due dates.", "body": "Pupils get a reminder the day before."},
     {"title": "Pupils read each other.", "body": "They comment on lines and give classmates weekly points. Nobody is ranked."},
     {"title": "Certificates without stored names.", "body": "They show a pen name or username. The teacher can add real names at export. We never keep them."}]},
   "ro": {"heading": "Ce primește clasa într-un spațiu de clasă", "entries": [
     {"title": "Privat și fără reclame.", "body": "Intră doar elevii invitați și profesorul."},
     {"title": "Teme cu termen.", "body": "Elevii primesc o amintire cu o zi înainte."},
     {"title": "Elevii se citesc între ei.", "body": "Comentează pe rânduri și își dau puncte săptămânal. Nimeni nu e clasat."},
     {"title": "Diplome fără nume păstrate.", "body": "Arată pseudonimul sau numele de utilizator. Profesorul poate adăuga nume reale la export. Noi nu le păstrăm."}]}},
  {"id": "teachers-tools", "kind": "text",
   "en": {"heading": "Real writing tools, with the classics beside them", "body": "Pupils write poems, stories and plays in the same editor writers use. Thousands of free classics sit one click away, in the languages they were written in. The school pays and signs one contract. Every pupil gets Premium free, with no ads."},
   "ro": {"heading": "Unelte de scris adevărate, cu clasicii alături", "body": "Elevii scriu poezii, povești și piese în același editor pe care îl folosesc scriitorii. Mii de clasici gratuiți sunt la un clic distanță, în limbile în care au fost scriși. Școala plătește și semnează un singur contract. Fiecare elev primește Premium gratuit, fără reclame."}},
  {"id": "teachers-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [
     {"title": "Write to us", "body": "Name the school and the number of classes."},
     {"title": "Sign the contract", "body": "We set up the class space."},
     {"title": "Pupils join with a class code", "body": "The first task can go out that day."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [
     {"title": "Scrie-ne", "body": "Spune-ne școala și câte clase are."},
     {"title": "Semnează contractul", "body": "Noi pregătim spațiul de clasă."},
     {"title": "Elevii intră cu un cod de clasă", "body": "Prima temă poate pleca în aceeași zi."}]}},
  {"id": "teachers-questions", "kind": "questions",
   "en": {"heading": "Before you write to us", "items": [
     {"question": "Is it free for state schools?", "answer": "No. Every school pays, so ads and data never do."},
     {"question": "What about age and consent?", "answer": "Each pupil gives a date of birth. Where the law asks, a parent or guardian agrees first."},
     {"question": "Which countries?", "answer": "Schools in Sweden, Denmark, Norway, Romania and Moldova."}]},
   "ro": {"heading": "Înainte să ne scrii", "items": [
     {"question": "E gratuit pentru școlile de stat?", "answer": "Nu. Plătește fiecare școală, ca să nu plătească reclamele sau datele."},
     {"question": "Cum rămâne cu vârsta și acordul?", "answer": "Fiecare elev își dă data nașterii. Unde legea cere, un părinte sau tutore își dă acordul înainte."},
     {"question": "Ce țări?", "answer": "Școli din Suedia, Danemarca, Norvegia, România și Moldova."}]}},
  {"id": "teachers-end", "kind": "call_to_action", "link": "/contact",
   "en": {"heading": "Start a class space", "body": "", "button_label": "Write to us"},
   "ro": {"heading": "Pornește un spațiu de clasă", "body": "", "button_label": "Scrie-ne"}}]}$json$::jsonb);

drop function pg_temp.seed_information_page(text, jsonb);
