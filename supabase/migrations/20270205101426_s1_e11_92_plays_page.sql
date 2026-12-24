-- S1-E11-92: the Plays page at /c/plays and the blocks every product page is built from.
--
-- What it does:
-- 1. Four new landing page blocks: picture_cards (tinted cards with a small note beside the words),
--    closing (a page's last band), try_play (type a scene and see it as readers do) and rename_cast
--    (rename a character in a scene). Their fields sit in a function of their own, so the next
--    product pages add their try boxes without touching the long list again.
-- 2. The publish checks of those blocks, and a hero whose product picture is "tool": the page's try
--    box stands in the hero.
-- 3. The Plays page itself, published in English and Romanian and checked with the same rules as
--    Publish in the editor. Staff can change any of it afterwards.
-- Who reads it: landing_page() for /c/plays, the staff editor and the sitemap.

/* ---------- 1. The fields of the new blocks ---------- */

/*
 * landing_tool_field_rules: the text fields of the product pages' own blocks, with their limits.
 * The same rows as in landingFieldRules in src/schemas/landingPages.ts.
 * Inputs: none. Returns: one row per field. Errors: none.
 * Where it fits: landing_block_field_rules() adds these rows to its own.
 */
create or replace function public.landing_tool_field_rules()
returns table (block_kind text, field_name text, longest integer, is_required boolean)
language sql
immutable
set search_path = ''
as $$
  values
    ('picture_cards', 'heading', 80, true), ('picture_cards', 'cards', 2000, true),
    ('closing', 'heading', 80, true), ('closing', 'body', 300, false),
    ('closing', 'second_label', 40, false),
    ('try_play', 'heading', 80, true), ('try_play', 'typed_label', 60, true),
    ('try_play', 'readers_label', 60, true), ('try_play', 'scene', 600, true),
    ('rename_cast', 'heading', 80, true), ('rename_cast', 'body', 300, false),
    ('rename_cast', 'field_label', 60, true), ('rename_cast', 'name', 24, true),
    ('rename_cast', 'scene', 600, true);
$$;

comment on function public.landing_tool_field_rules() is
  'Internal: the text fields of the product pages'' own landing page blocks, with their limits (S1-E11-92).';
revoke all on function public.landing_tool_field_rules() from public;

/*
 * landing_block_field_rules: the text fields of each landing page block, with their limits. Every
 * earlier row stays word for word; S1-E11-92 adds the product pages' rows at the end.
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
  'Internal: the text fields of each landing page block, with their limits (S1-E11-14; LANDING-CTA, PLANS-1, LANDING-FIX-1b and ABOUT-3 added blocks; S1-E11-92 adds landing_tool_field_rules()).';
revoke all on function public.landing_block_field_rules() from public;

/* ---------- 2. The publish checks of the new blocks ---------- */

/*
 * landing_tool_problems: what the product pages' blocks need beyond their text fields.
 * Inputs: the block and its path ("blocks.3"). Returns: the problems, empty when the block is fine.
 *   - picture_cards: 2 to 6 lines, the same number in both languages, each
 *     "Title | words | picture | item ; item" with a picture the page can draw
 *     (pictureCardKinds in src/features/landing-pages/lib/pictureCardLines.ts);
 *   - any block with a tint: one of the five tints (landingTints in src/schemas/landingPages.ts);
 *   - closing: a second link's words need an address, and the address is one of our own pages, a
 *     query allowed ("/discover/all/classics?category=plays"), or an https address.
 * Where it fits: landing_block_extra_problems(), for every block. Errors: none.
 */
create or replace function public.landing_tool_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := '{}';
  second_link text := btrim(coalesce(block ->> 'link', ''));
  has_second_label boolean;
begin
  -- Step 1: the cards' lines.
  if block ->> 'kind' = 'picture_cards' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'cards', 2, 6,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(list|pick|direction) *\|[^|]*[^| ][^|]*$');
  end if;
  -- Step 2: the band's tint, when one is set.
  if block ? 'tint' and coalesce(block ->> 'tint', '') not in ('lilac', 'sky', 'yellow', 'pink', 'green') then
    problems := problems || (block_path || '.tint:unknown');
  end if;
  -- Step 3: the closing band's second link.
  if block ->> 'kind' = 'closing' then
    has_second_label := btrim(coalesce(block #>> '{ro,second_label}', '')) <> ''
      or btrim(coalesce(block #>> '{en,second_label}', '')) <> '';
    if second_link = '' and has_second_label then
      problems := problems || (block_path || '.link:empty');
    elsif second_link <> ''
      and second_link !~ '^(/([a-z0-9_-][a-z0-9/_-]*(\?[a-z0-9_=&-]+)?)?|https://[^\s]+)$' then
      problems := problems || (block_path || '.link:bad_link');
    end if;
  end if;
  return problems;
end;
$$;

comment on function public.landing_tool_problems(jsonb, text) is
  'Internal: a product page block''s problems beyond its text fields: card lines, tint and second link (S1-E11-92).';
revoke all on function public.landing_tool_problems(jsonb, text) from public;

/*
 * landing_block_extra_problems: a block's problems beyond its text fields. The same body as before;
 * S1-E11-92 adds landing_tool_problems() and the hero that draws the page's try box.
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
  if showcase_kind not in ('', 'tool') then
    if showcase_kind not in ('editor', 'reader', 'forum', 'class_space', 'cover_wall') then
      problems := problems || (block_path || '.showcase:unknown');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_alt'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_alt:empty');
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
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link, product picture and the plan, signature, About us and product page blocks'' lines included (S1-E11-14, BOOKS-A10, LANDING-CTA, PLANS-1, LANDING-FIX-1b, ABOUT-3, S1-E11-92).';
revoke all on function public.landing_block_extra_problems(jsonb, text) from public;

/* ---------- 3. The Plays page ---------- */

/*
 * pg_temp.seed_information_page: adds one information landing page with a published version, unless
 * a page with that address already exists. A temporary function, gone when the migration's session
 * ends; the same steps as in …_landing_pages_write_read_together_classes.sql.
 * Inputs: page_slug (the address after /c/) and page_content (the theme, search words and blocks).
 * Errors: raises check_violation when the content would not pass Publish in the editor.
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
  -- Step 3: one published version, live from today in Romania, where every page's day starts.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (new_page_id, page_content, 'published', public.romania_today(), now());
end;
$$;

select pg_temp.seed_information_page('plays', $json${"theme": "plum",
  "search": {"hidden": false, "en": {"title": "Write a play online with stage script layout", "description": "Write a play online. Type a name, press Enter and write the line. The cast list and script layout come with it, free."}, "ro": {"title": "Scrie o piesă de teatru online", "description": "Scrie o piesă de teatru online. Scrii numele, apeși Enter și scrii replica. Primești și lista personajelor, gratuit."}},
  "blocks": [
  {"id": "plays-hero", "kind": "hero", "link": "/write/new", "showcase": "tool", "tint": "lilac",
   "en": {"title": "Write a play online. The layout does itself.", "intro": "Type a name, press Enter and write the line.", "button_label": "Join free", "member_button_label": "Start a story"},
   "ro": {"title": "Scrie o piesă de teatru online. Textul se așază singur în pagină.", "intro": "Scrii un nume, apeși Enter și scrii replica.", "button_label": "Înscrie-te gratuit", "member_button_label": "Începe o poveste"}},
  {"id": "plays-try", "kind": "try_play",
   "en": {"heading": "Try the play layout", "typed_label": "Typed or pasted", "readers_label": "What readers see", "scene": "(An elevator shaft. Two flashlights.)\nMARA: Was that you?\nTEO: I was going to ask you.\n(The elevator stops halfway.)\nMARA: Then who is singing?"},
   "ro": {"heading": "Încearcă textul de teatru", "typed_label": "Scrii sau lipești", "readers_label": "Ce văd cititorii", "scene": "(Puțul unui lift. Două lanterne.)\nMARA: Tu ai fost?\nTEO: Voiam să te întreb eu.\n(Liftul se oprește la jumătate.)\nMARA: Atunci cine cântă?"}},
  {"id": "plays-rename", "kind": "rename_cast", "tint": "sky",
   "en": {"heading": "Change a character’s name once", "body": "Rename a character in the cast, and the lines of the open scene follow.", "field_label": "Name in the cast", "name": "Mara", "scene": "Mara: Was that you?\nTeo: I was going to ask you.\n(The elevator stops halfway.)\nMara: Then who is singing?"},
   "ro": {"heading": "Schimbă numele unui personaj o singură dată", "body": "Îl schimbi în distribuție și se schimbă și la replicile din scena deschisă.", "field_label": "Numele din distribuție", "name": "Mara", "scene": "Mara: Tu ai fost?\nTeo: Voiam să te întreb eu.\n(Liftul se oprește la jumătate.)\nMara: Atunci cine cântă?"}},
  {"id": "plays-cards", "kind": "picture_cards",
   "en": {"heading": "A script layout made for the stage", "cards": "A cast list | Up to 60 characters, each with a short line about them. | list | Mara, counts everything ; Teo, never whispers\nNames finish themselves | Type one letter and pick from the cast. | pick | M ; Mara ; Mrs. Dobre\nStage directions | Start with a bracket. The words go in italics. | direction | (Lights out.)\nA plan in acts | The Story Atlas keeps the acts and who is in each scene. | list | Act 1, three scenes ; Act 2, two scenes"},
   "ro": {"heading": "Pagina arată ca un text de teatru", "cards": "O distribuție | Până la 60 de personaje, cu câteva cuvinte despre fiecare. | list | Mara, numără tot ; Teo, nu șoptește niciodată\nNumele se completează singure | Scrii o literă și alegi din distribuție. | pick | M ; Mara ; Doamna Dobre\nIndicații de scenă | Începi cu o paranteză. Textul devine cursiv. | direction | (Se stinge lumina.)\nUn plan pe acte | În Atlasul poveștii notezi actele și cine apare în fiecare scenă. | list | Actul 1, trei scene ; Actul 2, două scene"}},
  {"id": "plays-steps", "kind": "steps",
   "en": {"heading": "Start in 3 steps", "entries": [{"title": "Join free", "body": "With Google, Microsoft, Discord or an email address. The minimum age differs by country."}, {"title": "Pick Plays", "body": "The editor opens in the play layout."}, {"title": "Write scene one", "body": "Two people and a problem are enough."}]},
   "ro": {"heading": "Începe în 3 pași", "entries": [{"title": "Înscrie-te gratuit", "body": "Cu Google, Microsoft, Discord sau o adresă de email. Vârsta minimă diferă de la o țară la alta."}, {"title": "Alege Teatru", "body": "Editorul se deschide pregătit pentru teatru."}, {"title": "Scrie prima scenă", "body": "Doi oameni și o problemă sunt de ajuns."}]}},
  {"id": "plays-questions", "kind": "questions",
   "en": {"heading": "Before the curtain", "items": [{"question": "Can I paste a finished script?", "answer": "Yes. When each line starts with a name and a colon, the names and lines take their places."}, {"question": "Can I read plays here too?", "answer": "Yes. The library has classic plays that open without an account."}, {"question": "Can two people write it together?", "answer": "Not yet. A play has one writer."}, {"question": "Is it for film scripts?", "answer": "No. The layout is made for the stage."}]},
   "ro": {"heading": "Înainte să se ridice cortina", "items": [{"question": "Pot lipi un text gata scris?", "answer": "Da. Dacă fiecare rând începe cu un nume și două puncte, numele și replicile se așază singure la locul lor."}, {"question": "Pot și citi teatru aici?", "answer": "Da. Printre clasici găsești piese de teatru pe care le citești fără cont."}, {"question": "Pot scrie două persoane la aceeași piesă?", "answer": "Încă nu. O piesă are un singur autor."}, {"question": "Merge și pentru scenarii de film?", "answer": "Nu. E făcut doar pentru teatru."}]}},
  {"id": "plays-end", "kind": "closing", "link": "/discover/all/classics?category=plays", "tint": "pink", "offer_line": true,
   "en": {"heading": "Write scene one", "body": "", "second_label": "Read a classic play"},
   "ro": {"heading": "Scrie prima scenă", "body": "", "second_label": "Citește o piesă clasică"}}]}$json$::jsonb);

drop function pg_temp.seed_information_page(text, jsonb);
