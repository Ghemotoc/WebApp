-- Database tests for writing guides as their own kind of website content (story GUIDES-1;
-- CLAUDE.md rule 1: an allowed and a denied test for every policy).
-- What it proves:
-- - staff with the Guides area (owner, admin, content editor) save guide drafts; a moderator and a
--   member are refused (criterion 1);
-- - cms_versions_select_guides_staff lets a content editor read guide versions but not the home
--   page's; a moderator reads none; guide_reviews_select_staff the same for reviews;
-- - the author can't approve their own guide; someone else can, and sending back needs a note;
-- - a content editor can't publish; an admin can, and an incomplete guide is refused with the
--   list of fields (GUIDES-4 criterion 2);
-- - drafts never show; a published English guide shows to a Romanian visitor in English
--   (criteria 2 and 3), filtered by area, without the review date (in either public read);
-- - saves, reviews, publishes and unpublishes are in the audit log (GUIDES-4 criterion 4);
-- - a link to a guide that doesn't exist is refused.
begin;

create extension if not exists pgtap with schema extensions;

select plan(26);

-- The launch guides (guides6_launch_guides) are cleared inside this transaction, so these
-- tests start from no guides at all; the rollback at the end brings them back.
delete from public.cms_versions where content_kind in ('guide', 'guide_area', 'guide_author');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- The hint of the error a statement raises, or null when it doesn't raise.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return coalesce(raised_hint, sqlstate);
end;
$$;
-- A complete guide in the Start area by Robert, ready to publish.
create function pg_temp.full_guide() returns jsonb language sql as $$
  select jsonb_build_object(
    'title', 'How to start a story',
    'summary', 'Start when something changes, and end the first scene on a question.',
    'subtitle', 'Start late, give readers one person to follow and one question to carry.',
    'area', 'start', 'level', 'first_steps', 'order', 1, 'minutes', 5,
    'intro', 'A good opening makes one promise: something is about to change.',
    'steps', jsonb_build_array(
      jsonb_build_object('heading', 'Start when something changes.', 'body', 'Begin on the day that is different.'),
      jsonb_build_object('heading', 'End the first scene with a question.', 'body', 'That question turns the page.')),
    'example', jsonb_build_object('title', 'The Metamorphosis', 'author', 'Franz Kafka', 'text', 'The change is in the first sentence.'),
    'tryIt', jsonb_build_object('title', 'Your first 150 words', 'text', 'Write the first 150 words.', 'minutes', 10),
    'related', jsonb_build_array(), 'author', 'robert', 'reviewBy', '2027-05-28');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table kept (label text primary key, id uuid) on commit drop;
grant all on kept to authenticated;

/* ---------- Writing drafts: who may ---------- */

-- The admin makes the Start area and the author, and publishes them (a guide needs both live).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_publish_guide(public.admin_save_guide_draft('guide_area', 'start', 'en',
  '{"title": "Start", "summary": "Begin a story, find an idea and keep going.", "order": 1}'::jsonb));
select public.admin_publish_guide(public.admin_save_guide_draft('guide_author', 'robert', 'en',
  '{"name": "Robert", "role": "Founder", "bio": "Wrote the first guides."}'::jsonb));

-- A content editor writes the guide (allowed).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000012');
insert into kept (label, id)
select 'draft', public.admin_save_guide_draft('guide', 'how-to-start-a-story', 'en', pg_temp.full_guide());
select isnt((select id from kept where label = 'draft'), null, 'a content editor saves a guide draft');
select is(pg_temp.hint_of($$select public.admin_save_guide_draft('help_page', 'x', 'en', '{}'::jsonb)$$),
  'unknown_kind', 'the guides editor saves no other kind');
select is(pg_temp.hint_of($$select public.admin_save_guide_draft('guide', 'home', 'en', '{}'::jsonb)$$),
  'bad_address', 'a guide can''t take the Guides home page''s address');
select is(pg_temp.hint_of($$select public.admin_save_guide_draft('guide_area', 'authors', 'en', '{}'::jsonb)$$),
  'bad_address', 'no area can take the author pages'' address');

-- A moderator and a member are refused (denied).
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(pg_temp.hint_of($$select public.admin_save_guide_draft('guide', 'other', 'en', '{}'::jsonb)$$),
  'not_allowed', 'a moderator can''t save a guide');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.hint_of($$select public.admin_save_guide_draft('guide', 'other', 'en', '{}'::jsonb)$$),
  'not_allowed', 'a member can''t save a guide');

/* ---------- Reading versions: cms_versions_select_guides_staff ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000012');
select is((select count(*)::integer from public.cms_versions where content_kind = 'guide'), 1,
  'a content editor reads guide versions (allowed: cms_versions_select_guides_staff)');
select is((select count(*)::integer from public.cms_versions where content_kind = 'home_page'), 0,
  'a content editor still reads no home page versions');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select count(*)::integer from public.cms_versions where content_kind = 'guide'), 0,
  'a moderator reads no guide versions (denied: cms_versions_select_guides_staff)');

/* ---------- Review ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000012');
select public.admin_request_guide_review((select id from kept where label = 'draft'));
select is((select state from public.guide_reviews where version_id = (select id from kept where label = 'draft')), 'waiting',
  'a content editor reads the review waiting (allowed: guide_reviews_select_staff)');
select is(pg_temp.hint_of($$select public.admin_review_guide((select id from kept where label = 'draft'), true)$$),
  'own_guide', 'the author can''t approve their own guide');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.guide_reviews), 0, 'a member reads no reviews (denied: guide_reviews_select_staff)');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(pg_temp.hint_of($$select public.admin_review_guide((select id from kept where label = 'draft'), false, ' ')$$),
  'note_needed', 'sending a guide back needs a note');
select public.admin_review_guide((select id from kept where label = 'draft'), true);
select is((select state from public.guide_reviews where version_id = (select id from kept where label = 'draft')), 'approved',
  'someone else approves it');

/* ---------- Publishing ---------- */

-- A draft never shows.
select pg_temp.sign_out();
select is((select count(*)::integer from public.published_guides('RO', 'en')), 0, 'a draft guide is not shown');

-- A content editor can't publish; an admin can.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000012');
select is(pg_temp.hint_of($$select public.admin_publish_guide((select id from kept where label = 'draft'))$$),
  'not_allowed_to_publish', 'a content editor can''t publish a guide');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select ok(
  pg_temp.hint_of($$select public.admin_publish_guide(public.admin_save_guide_draft('guide', 'empty-guide', 'en', '{"area": "nowhere"}'::jsonb))$$)
    ~ 'title:empty.*area:unknown.*author:unknown.*steps:empty.*tryIt.title:empty.*reviewBy:empty',
  'an incomplete guide is refused, listing the fields to fix');
select is(
  pg_temp.hint_of($$select public.admin_publish_guide(public.admin_save_guide_draft('guide', 'bad-link', 'en',
    pg_temp.full_guide() || '{"intro": "See [this](/guides/start/no-such-guide)."}'::jsonb))$$),
  'intro:broken_link:/guides/start/no-such-guide', 'a link to a guide that doesn''t exist is refused');
select public.admin_publish_guide((select id from kept where label = 'draft'));

select pg_temp.sign_out();
select is((select entry_key from public.published_guides('RO', 'en')), 'how-to-start-a-story',
  'a published guide shows to a visitor');
select is((select language_code from public.published_guides('RO', 'ro')), 'en',
  'a Romanian visitor reads the English guide while there is no translation (LOCALISE-2)');
select is((select count(*)::integer from public.published_guides('RO', 'en', 'characters')), 0,
  'another area''s list leaves it out');
select ok(not ((select content from public.published_guides('RO', 'en', 'start')) ? 'reviewBy'),
  'the public list leaves out the review date');
select ok(not ((select content from public.website_content('guide', 'RO', 'en')) ? 'reviewBy'),
  'the shared website read leaves out the review date too');

/* ---------- Taking down, and the log ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_unpublish_guide('guide', 'how-to-start-a-story', 'en');
select pg_temp.sign_out();
select is((select count(*)::integer from public.published_guides('RO', 'en')), 0, 'an unpublished guide is gone');

reset role;
select is(
  (select array_agg(distinct action order by action) from public.audit_log
   where action like 'guide.%' and target_type = 'cms_versions'),
  array['guide.approved', 'guide.published', 'guide.review_asked', 'guide.saved', 'guide.unpublished'],
  'every save, review, publish and unpublish is in the audit log');
select ok(
  (select bool_and(after_values ? 'content') from public.audit_log where action = 'guide.saved'),
  'a save is logged with the content after it');

select * from finish();
rollback;
