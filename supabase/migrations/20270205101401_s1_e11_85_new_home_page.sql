-- s1_e11_85_new_home_page: the new home page's words, in English and Romanian, and the fields its
-- drawing adds.
--
-- Story: S1-E11-85 (the home page in the look of About us; approved by Robert, 23 Dec 2026,
-- 12:55 UTC). Drawing and texts: the WEBSITE PAGES thread; search fields: the SEO thread; Romanian:
-- the LANGUAGES thread.
-- Why: website page text lives only in the CMS (CLAUDE.md rule 4), so a new page is new content.
-- What it does:
--   1. cms_home_added_problems()   the checks of the fields the drawing adds: the line a reader
--                                  marks in Together (storyParts.together.line and lineRest), the
--                                  three class tools (storyParts.classes.points) and the last
--                                  band (closing). Each group is optional, so older versions and
--                                  other languages stay valid.
--   2. cms_home_page_problems()    also runs those checks.
--   3. The home page               every text of the drawing, in both languages. Buttons, tabs
--                                  and lines that stay the same are not touched. The Romanian
--                                  offer line above Join free follows the drawing too.
--   4. The questions               a new first question, "What is {{productName}}?", on the home
--                                  page only, and American spelling in two English answers
--                                  (Robert, 23 Dec 2026, 07:38 UTC).
--   5. /c/write (S1-E11-90)        the answer to "Who can read it?" says what the site does today.
-- Who reads it: website_content(), so the home page (src/features/website/components/) and its
-- first HTML (server/website-head.ts); staff change it in Staff › Website › Home page.
-- Personal data: none. RLS and grants: unchanged (no new table).

/* ---------- 1. The checks of the new fields ---------- */

/**
 * cms_home_added_problems: the checks for the fields the new home page adds (S1-E11-85). Internal.
 * Inputs: page, the home page content. Returns: the problems, 'field:problem', in the editor's
 * order; none for a page saved before this story. Errors: none.
 * Where it fits: cms_home_page_problems().
 */
create or replace function public.cms_home_added_problems(page jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select
    -- Together: the sentence a reader marked and the words after it.
    public.cms_optional_group_problems(
      array[page #>> '{storyParts,together,line}', page #>> '{storyParts,together,lineRest}'],
      array['storyParts.together.line', 'storyParts.together.lineRest'],
      array[80, 160])
    -- Classes: the three class tools beside the figure.
    || public.cms_optional_group_problems(
      array[page #>> '{storyParts,classes,points,0}', page #>> '{storyParts,classes,points,1}',
        page #>> '{storyParts,classes,points,2}'],
      array['storyParts.classes.points.0', 'storyParts.classes.points.1',
        'storyParts.classes.points.2'],
      array[30, 30, 30])
    -- The last band: a heading, its text and two buttons.
    || public.cms_optional_group_problems(
      array[page #>> '{closing,heading}', page #>> '{closing,body}',
        page #>> '{closing,primaryButton}', page #>> '{closing,secondaryButton}'],
      array['closing.heading', 'closing.body', 'closing.primaryButton', 'closing.secondaryButton'],
      array[60, 260, 30, 30]);
$$;

comment on function public.cms_home_added_problems(jsonb) is
  'Internal: the checks for the home page''s marked line, class tools and last band (S1-E11-85).';
revoke execute on function public.cms_home_added_problems(jsonb) from public, anon, authenticated;

/* ---------- 2. The home page's checks ---------- */

/**
 * cms_home_page_problems: the home page's field checks (S1-E11-06 criterion 5), for the landing
 * in the new look (NEWLOOK-3b, board A02). Internal. Since LANDING-FIX-1a the small line above the
 * title (eyebrow) may be empty; since S1-E11-85 it also checks the marked line in Together, the
 * class tools and the last band.
 * Inputs: page, the content. Returns: the problems, 'field:problem', in the editor's order.
 * Errors: none. Where it fits: cms_content_problems() → admin_publish_cms_version().
 */
create or replace function public.cms_home_page_problems(page jsonb)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
  headline text := coalesce(page ->> 'headlineFirst', '') || ' ' || coalesce(page ->> 'headlineSecond', '');
begin
  -- Step 1: the hero. The line above the title is optional (LANDING-FIX-1a). The two headline
  -- lines share 60 characters since the new look; the word once underlined is no longer checked.
  if char_length(coalesce(page ->> 'eyebrow', '')) > 50 then problems := problems || 'eyebrow:too_long'::text; end if;
  problems := problems
    || public.cms_text_problem(page ->> 'headlineFirst', 'headlineFirst', 60)
    || public.cms_text_problem(page ->> 'headlineSecond', 'headlineSecond', 60);
  if char_length(btrim(headline)) > 60 then problems := problems || 'headlineSecond:too_long'::text; end if;
  problems := problems || public.cms_text_problem(page ->> 'lede', 'lede', 170)
    || public.cms_text_problem(page ->> 'primaryButton', 'primaryButton', 20)
    || public.cms_text_problem(page ->> 'secondaryButton', 'secondaryButton', 20);
  -- Step 2: the note under the buttons and the facts line, each optional.
  if char_length(coalesce(page ->> 'heroNote', '')) > 160 then problems := problems || 'heroNote:too_long'::text; end if;
  if char_length(coalesce(page ->> 'factsLine', '')) > 160 then problems := problems || 'factsLine:too_long'::text; end if;
  -- Step 3: the optional blocks, in the page's order, then the fields S1-E11-85 added to them.
  problems := problems
    || public.cms_landing_parts_problems(coalesce(page -> 'storyParts', '{}'::jsonb))
    || public.cms_landing_lists_problems(page)
    || public.cms_home_added_problems(page);
  -- Step 4: the questions heading.
  problems := problems || public.cms_text_problem(page ->> 'questionsHeading', 'questionsHeading', 60);
  -- Step 5: the parts the new landing no longer draws, while a page still holds them.
  problems := problems || public.cms_home_retired_problems(page);
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_home_page_problems(jsonb) is
  'Internal: the home page''s field checks (S1-E11-06): the hero, the tabs, three steps, what people get and the last band (NEWLOOK-3b, S1-E11-85).';
revoke execute on function public.cms_home_page_problems(jsonb) from public, anon, authenticated;

/* ---------- 3. The home page's words ---------- */

/**
 * pg_temp.publish_home_copy: lays new words over the live home page of one language and puts the
 * result live. A temporary function, dropped at the end of this migration.
 * Inputs: the language and the changes, [{"path": [...], "words": ...}], in order.
 * Errors: raises check_violation when the result would not pass Publish in the editor.
 */
create function pg_temp.publish_home_copy(wanted_language text, changes jsonb)
returns void
language plpgsql
as $$
declare
  live_row public.cms_versions;
  new_content jsonb;
  change jsonb;
  content_problems text[];
begin
  for live_row in
    select * from public.cms_live_versions('home_page') as live
    where live.entry_key = 'home' and live.language_code = wanted_language
  loop
    -- Step 1: lay each change over the live content; a path whose parent is missing is skipped.
    new_content := live_row.content;
    for change in select * from jsonb_array_elements(changes) loop
      new_content := jsonb_set(new_content,
        array(select jsonb_array_elements_text(change -> 'path')), change -> 'words', true);
    end loop;
    -- Step 2: the same checks as Publish.
    content_problems := public.cms_home_page_problems(new_content)
      || public.cms_search_problems(new_content -> 'search');
    if cardinality(content_problems) > 0 then
      raise exception 'The % home page has problems: %', wanted_language, content_problems
        using errcode = 'check_violation';
    end if;
    -- Step 3: a seeded version (no staff author) is changed where it stands, as the earlier copy
    -- migrations did; a version staff published stays in its history and a new one goes on top.
    if new_content is distinct from live_row.content and live_row.user_id is null then
      update public.cms_versions set content = new_content where id = live_row.id;
    elsif new_content is distinct from live_row.content then
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (live_row.content_kind, live_row.entry_key, live_row.market_code,
        live_row.language_code, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$$;

select pg_temp.publish_home_copy('en', $json$[
  {"path": ["lede"], "words": "Write and publish stories, poems and essays online, one chapter at a time. Read other writers, and thousands of classic books for free."},
  {"path": ["storyParts", "heading"], "words": "Everything a story needs"},
  {"path": ["storyParts", "lede"], "words": "Find out what {{productName}} can do."},
  {"path": ["storyParts", "write", "heading"], "words": "Write and share your stories online"},
  {"path": ["storyParts", "write", "body"], "words": "Got a story sitting in a notes app? Give it a cover and post chapter one. Or share your grandma’s secret recipe."},
  {"path": ["storyParts", "read", "heading"], "words": "Read free stories online, chapter by chapter"},
  {"path": ["storyParts", "read", "body"], "words": "Read wherever you are. Sign up today to keep your bookmark on the right page."},
  {"path": ["storyParts", "together", "heading"], "words": "Share your thoughts with your favorite writers"},
  {"path": ["storyParts", "together", "body"], "words": "Make a writer’s day better. Tell them what you liked and what could go better. In the forums, the writing community can swap feedback and talk about work in progress."},
  {"path": ["storyParts", "together", "line"], "words": "The last letter was addressed to her."},
  {"path": ["storyParts", "together", "lineRest"], "words": "She had read the others in order, one a night, for a year."},
  {"path": ["storyParts", "classes", "heading"], "words": "A private writing space for each class"},
  {"path": ["storyParts", "classes", "body"], "words": "Combine reading and writing to build students’ imagination and vocabulary. A space for language teachers, creative writing classes and schools."},
  {"path": ["storyParts", "classes", "figureLabel"], "words": "class points a week to reward writing that stands out"},
  {"path": ["storyParts", "classes", "points"], "words": ["Tasks", "Competitions", "Certificates"]},
  {"path": ["stay", "cards", "0", "title"], "words": "Read classics for free"},
  {"path": ["stay", "cards", "0", "body"], "words": "{{classicsCount}} classics, from Charles Dickens to Charlotte Brontë. Read them without an account."},
  {"path": ["stay", "cards", "1", "title"], "words": "Feedback on a single line"},
  {"path": ["stay", "cards", "1", "body"], "words": "Expect the unexpected, with readers leaving feedback that makes your imaginary world a little bit better."},
  {"path": ["stay", "cards", "2", "body"], "words": "Students are invited to take part in the craft of literature."},
  {"path": ["closing"], "words": {
    "heading": "Every story starts tangled.",
    "body": "It’s okay if you don’t know where to start. The free writing guides show how to start a story, write dialogue, end a chapter and get ready to publish.",
    "primaryButton": "Start writing",
    "secondaryButton": "Read the writing guides"}},
  {"path": ["search", "title"], "words": "Read and write stories and poems online, free"},
  {"path": ["search", "description"], "words": "Read free stories, poems and classic books online. Write a story, publish it one chapter at a time and talk about it with readers. Free to join."}
]$json$::jsonb);

select pg_temp.publish_home_copy('ro', $json$[
  {"path": ["lede"], "words": "Scrie și publică online povești, poezii și eseuri, capitol cu capitol. Citește gratuit ce scriu alții și mii de cărți clasice."},
  {"path": ["heroNote"], "words": "Cititul și scrisul sunt gratuite."},
  {"path": ["storyParts", "heading"], "words": "Tot ce-i trebuie unei povești"},
  {"path": ["storyParts", "lede"], "words": "Descoperă ce poate face {{productName}}."},
  {"path": ["storyParts", "write", "heading"], "words": "Scrie și publică povești online"},
  {"path": ["storyParts", "write", "body"], "words": "Ai o poveste uitată în notițele din telefon? Pune-i o copertă și publică primul capitol. Sau dă mai departe rețeta secretă a bunicii."},
  {"path": ["storyParts", "write", "link"], "words": "Vezi cum scrii aici"},
  {"path": ["storyParts", "read", "heading"], "words": "Citește povești online gratuit, capitol cu capitol"},
  {"path": ["storyParts", "read", "body"], "words": "Citește oriunde te-ai afla. Creează-ți cont azi, iar semnul de carte te așteaptă la pagina la care ai rămas."},
  {"path": ["storyParts", "together", "heading"], "words": "Spune-le scriitorilor preferați ce crezi"},
  {"path": ["storyParts", "together", "body"], "words": "Înseninează ziua unui scriitor. Spune-i ce ți-a plăcut și ce ar mai putea îmbunătăți. Pe forumuri, scriitorii pot face schimb de păreri și pot vorbi despre textele la care lucrează."},
  {"path": ["storyParts", "together", "line"], "words": "Ultima scrisoare era pentru ea."},
  {"path": ["storyParts", "together", "lineRest"], "words": "Pe celelalte le citise în ordine, câte una pe seară, timp de un an."},
  {"path": ["storyParts", "classes", "heading"], "words": "Un spațiu privat în care fiecare clasă scrie"},
  {"path": ["storyParts", "classes", "body"], "words": "Cititul și scrisul, împreună, dezvoltă imaginația și vocabularul elevilor. Un spațiu pentru profesori de română și de limbi străine, cursuri de scriere creativă și școli."},
  {"path": ["storyParts", "classes", "figureLabel"], "words": "puncte pe săptămână pentru textele care se remarcă"},
  {"path": ["storyParts", "classes", "points"], "words": ["Teme", "Concursuri", "Diplome"]},
  {"path": ["steps", "items", "0", "title"], "words": "Înscrie-te gratuit"},
  {"path": ["steps", "items", "1", "body"], "words": "Primești povești pe gustul tău."},
  {"path": ["steps", "items", "2", "body"], "words": "Citește unul sau începe unul. Publici când e gata."},
  {"path": ["steps", "button"], "words": "Înscrie-te gratuit"},
  {"path": ["stay", "cards", "0", "title"], "words": "Citește clasicii gratuit"},
  {"path": ["stay", "cards", "0", "body"], "words": "{{classicsCount}} clasici, de la Mihai Eminescu la Charles Dickens. Îi poți citi și fără cont."},
  {"path": ["stay", "cards", "1", "title"], "words": "Păreri rând cu rând"},
  {"path": ["stay", "cards", "1", "body"], "words": "Așteaptă-te la orice: cititorii îți lasă păreri care fac lumea ta imaginară un pic mai bună."},
  {"path": ["stay", "cards", "1", "link"], "words": "Cum funcționează comentariile"},
  {"path": ["stay", "cards", "2", "body"], "words": "Elevii sunt invitați să învețe meșteșugul scrisului."},
  {"path": ["closing"], "words": {
    "heading": "Orice poveste începe încâlcită.",
    "body": "Nu-i nimic dacă nu știi de unde să începi. Ghidurile gratuite de scris îți arată cum să începi o poveste, să scrii dialoguri, să închei un capitol și să-ți pregătești textul de publicare.",
    "primaryButton": "Începe să scrii",
    "secondaryButton": "Citește ghidurile de scris"}},
  {"path": ["search", "title"], "words": "Citește și scrie povești și poezii online, gratuit"},
  {"path": ["search", "description"], "words": "Citește gratuit online povești, poezii și cărți clasice. Scrie o poveste, public-o capitol cu capitol și discută despre ea cu cititorii."}
]$json$::jsonb);

drop function pg_temp.publish_home_copy(text, jsonb);

-- The offer line above Join free is the offer banner's own line, so the banner on the other pages
-- changes with it (the LANGUAGES thread, 23 Dec 2026). A line staff wrote themselves stays.
update public.join_prompt_promotions as promotions
set words = 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni, după ce pornesc planurile.'
where promotions.language_code = 'ro' and promotions.placement = 'offer_banner'
  and promotions.words = 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni când se deschid planurile.';

/* ---------- 4. The questions ---------- */

-- Step 1: "What is {{productName}}?", first on the home page (position 0) and not in Help. Nothing
-- is added in a language that already has it, so running this twice adds nothing.
insert into public.cms_versions
  (content_kind, entry_key, language_code, content, status, show_from, published_at)
select 'question', 'what-is-the-site', words.language_code,
  jsonb_build_object('question', words.question, 'answer', words.answer,
    'position', 0, 'showOn', 'home', 'isLegal', false),
  'published', public.romania_today(), clock_timestamp()
from (values
  ('en', 'What is {{productName}}?', '{{productName}} is a free website to read and write stories, poems, plays and essays. Writers publish one chapter at a time and keep the rights to what they write. Readers comment on a line, talk in the forums and open {{classicsCount}} classics in full without an account. Teachers can open a private space for a class.'),
  ('ro', 'Ce este {{productName}}?', '{{productName}} e un site gratuit unde citești și scrii povești, poezii, piese de teatru și eseuri. Scriitorii publică capitol cu capitol și își păstrează drepturile asupra textelor. Cititorii comentează rânduri, discută pe forumuri și au la dispoziție {{classicsCount}} clasici, în întregime și fără cont. Profesorii pot deschide un spațiu privat pentru clasă.')
) as words (language_code, question, answer)
where not exists (
  select 1 from public.cms_versions as versions
  where versions.content_kind = 'question' and versions.entry_key = 'what-is-the-site'
    and versions.language_code = words.language_code);

-- Step 2: American spelling and "students" in two English answers; an answer staff changed since
-- is left alone, because only the exact words are replaced.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, '{answer}', to_jsonb(replace(live.content ->> 'answer', changes.old_words, changes.new_words))),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('question') as live
join (values
  ('how-do-ads-work', 'never be personalised', 'never be personalized'),
  ('class-space', 'Pupils join with a code', 'Students join with a code')
) as changes (entry_key, old_words, new_words) on changes.entry_key = live.entry_key
where live.language_code = 'en' and position(changes.old_words in live.content ->> 'answer') > 0;

/* ---------- 5. Who can read a story, on /c/write (S1-E11-90) ---------- */

/*
 * pg_temp.lay_out_page: publishes, from today, a new version of one landing page made from its
 * live version with a few changes, so staff edits stay. The same temporary function as in
 * 20270205101257 (COPY-SKILLS-2), gone at the end of this file.
 * Inputs: the page's address after /c/ and the changes; this file uses only
 *   {"merge": "<block id>", "fields": {…}}   lays the words of "en" and "ro" over the block
 * It does nothing when the page has no live version, and running it twice adds nothing.
 * Errors: raises check_violation when the new content would not pass Publish in the editor.
 */
create function pg_temp.lay_out_page(page_slug text, changes jsonb)
returns void
language plpgsql
as $$
declare
  found_page_id uuid;
  page_content jsonb;
  blocks jsonb;
  change jsonb;
  target_id text;
  place integer;
  content_problems text[];
begin
  -- Step 1: the page and its live version; nothing to do without them.
  select pages.id, live.content into found_page_id, page_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = page_slug and live.id is not null;
  if found_page_id is null then
    return;
  end if;
  blocks := page_content -> 'blocks';
  -- Step 2: each change in order, finding its block by id (positions start at 0).
  for change in select value from jsonb_array_elements(changes) loop
    -- A block the page already holds, word for word, is not added again (a second run).
    if change ? 'block' and blocks @> jsonb_build_array(change -> 'block') then
      continue;
    end if;
    target_id := coalesce(change ->> 'after', change ->> 'replace', change ->> 'drop', change ->> 'merge');
    select (each_block.place - 1)::integer into place
    from jsonb_array_elements(blocks) with ordinality as each_block (value, place)
    where each_block.value ->> 'id' = target_id;
    if change ? 'after' or change ? 'replace' then
      -- A block staff removed: the new one goes before the page's last block (its call to action).
      if place is null then
        blocks := jsonb_insert(blocks, array[(jsonb_array_length(blocks) - 1)::text], change -> 'block');
      elsif change ? 'after' then
        blocks := jsonb_insert(blocks, array[place::text], change -> 'block', true);
      else
        blocks := jsonb_set(blocks, array[place::text], change -> 'block');
      end if;
    elsif place is not null and change ? 'drop' then
      blocks := blocks - place;
    elsif place is not null and change ? 'merge' then
      blocks := jsonb_set(blocks, array[place::text],
        (blocks -> place) || ((change -> 'fields') - 'en' - 'ro')
        || jsonb_build_object(
             'en', coalesce(blocks -> place -> 'en', '{}'::jsonb) || coalesce(change #> '{fields,en}', '{}'::jsonb),
             'ro', coalesce(blocks -> place -> 'ro', '{}'::jsonb) || coalesce(change #> '{fields,ro}', '{}'::jsonb)));
    end if;
  end loop;
  page_content := jsonb_set(page_content, '{blocks}', blocks);
  -- Step 3: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 4: one published version from today, unless it is already there.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  select found_page_id, page_content, 'published', public.romania_today(), clock_timestamp()
  where not exists (
    select 1 from public.landing_page_versions as versions
    where versions.page_id = found_page_id and versions.show_from = public.romania_today()
      and versions.content = page_content);
end;
$$;


-- The first two answers are the live ones, word for word; a merge replaces the whole list.
select pg_temp.lay_out_page('write', $json$[
 {
  "merge": "write-questions",
  "fields": {
   "en": {
    "items": [
     {
      "question": "Is writing free?",
      "answer": "Yes, writing on {{productName}} is free. Until plans start, every member also gets Premium free. [See plans](/c/plans)"
     },
     {
      "question": "Who owns the story?",
      "answer": "The writer owns the story. {{productName}} may only show it, and only until the writer deletes it. [Terms of use](/legal/terms)"
     },
     {
      "question": "Who can read it?",
      "answer": "Anyone old enough for the story’s rating. Without an account, they see the start of each chapter. Adult stories are closed to members under 18."
     }
    ]
   },
   "ro": {
    "items": [
     {
      "question": "Scrisul e gratuit?",
      "answer": "Da, scrisul pe {{productName}} e gratuit. Până pornesc planurile, fiecare membru are și Premium gratuit. [Vezi planurile](/c/plans)"
     },
     {
      "question": "Al cui e povestea?",
      "answer": "Povestea îi aparține scriitorului. {{productName}} doar o arată, și doar până când scriitorul o șterge. [Termenii de utilizare](/legal/terms)"
     },
     {
      "question": "Cine o poate citi?",
      "answer": "Oricine are vârsta cerută de clasificarea poveștii. Fără cont, se vede doar începutul fiecărui capitol. Membrii sub 18 ani nu pot deschide poveștile pentru adulți."
     }
    ]
   }
  }
 }
]$json$);

drop function pg_temp.lay_out_page(text, jsonb);
