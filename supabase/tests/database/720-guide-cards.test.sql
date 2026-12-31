-- Database tests for the guides' short answers (story S1-E5-42).
-- What it proves:
-- - guide_cards() lists the same guides, in the same language, as website_content() does, and holds
--   only the card's fields;
-- - guide_by_address() gives one guide with every field but the review date, for a visitor and a member;
-- - a guide whose translation isn't finished comes whole in English in both, and in its own language
--   once it is finished;
-- - a draft, a guide that starts later, one taken down and an unknown address give nothing.
-- Who runs it: CI's database job. Personas: adult_writer (a member).
-- Test data: made-up guides, gone with the rollback.
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

-- The published guides are cleared inside this transaction; the rollback brings them back.
delete from public.cms_versions where content_kind = 'guide';

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;

-- A guide with every kind of field: words, settings, steps and the staff's review day.
create function pg_temp.guide_words(title text, intro text) returns jsonb language sql as $$
  select jsonb_build_object(
    'title', title, 'summary', 'A card line.', 'subtitle', 'An answer line.', 'area', 'start',
    'level', 'first_steps', 'order', 1, 'minutes', 5, 'intro', intro,
    'steps', jsonb_build_array(jsonb_build_object('heading', 'One step.', 'body', 'Its text.')),
    'tryIt', jsonb_build_object('title', 'Try it', 'text', 'Write a line.', 'minutes', 10),
    'related', jsonb_build_array('another-guide'), 'picks', jsonb_build_array('hub'),
    'author', 'robert', 'reviewBy', '2027-05-28');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Five guides: finished in Swedish, half finished in Swedish, a draft, one for tomorrow, one taken down.
insert into public.cms_versions
  (content_kind, entry_key, language_code, content, status, show_from, published_at, is_removal)
values
  ('guide', 'finished', 'en', pg_temp.guide_words('Finished', 'Intro.'), 'published', public.romania_today() - 2, now(), false),
  ('guide', 'finished', 'sv', pg_temp.guide_words('Färdig', 'Inledning.'), 'published', public.romania_today() - 2, now(), false),
  ('guide', 'half', 'en', pg_temp.guide_words('Half', 'Intro.'), 'published', public.romania_today() - 2, now(), false),
  ('guide', 'half', 'sv', pg_temp.guide_words('Halv', ''), 'published', public.romania_today() - 2, now(), false),
  ('guide', 'draft', 'en', pg_temp.guide_words('Draft', 'Intro.'), 'draft', null, null, false),
  ('guide', 'tomorrow', 'en', pg_temp.guide_words('Tomorrow', 'Intro.'), 'published', public.romania_today() + 1, now(), false),
  ('guide', 'gone', 'en', pg_temp.guide_words('Gone', 'Intro.'), 'published', public.romania_today() - 2, now() - interval '1 day', false),
  ('guide', 'gone', 'en', '{}'::jsonb, 'published', public.romania_today() - 1, now(), true);

/* ---------- The cards ---------- */

select pg_temp.sign_out();
select is(
  (select array_agg(entry_key || ' ' || language_code || ' ' || (content ->> 'title') order by entry_key)
   from public.guide_cards('SE', 'sv')),
  array['finished sv Färdig', 'half en Half'],
  'a visitor gets a card for each live guide, the half translated one in English');
select is(
  (select array_agg(distinct names.name order by names.name)
   from public.guide_cards('SE', 'sv') as cards, jsonb_object_keys(cards.content) as names (name)),
  array['area', 'author', 'level', 'minutes', 'order', 'picks', 'related', 'summary', 'title'],
  'a card holds only the card''s fields');
select is(
  (select array_agg(entry_key || language_code || show_from order by entry_key) from public.guide_cards('SE', 'sv')),
  (select array_agg(entry_key || language_code || show_from order by entry_key)
   from public.website_content('guide', 'SE', 'sv')),
  'the cards are the guides, languages and days of website_content()');
select is(
  (select array_agg(content ->> 'title' order by entry_key) from public.guide_cards()),
  array['Finished', 'Half'], 'without a country or a language the cards are in English');

/* ---------- One guide ---------- */

select is(
  (select content from public.guide_by_address('finished', 'SE', 'sv')),
  pg_temp.guide_words('Färdig', 'Inledning.') - 'reviewBy',
  'a visitor gets one guide with every field but the review date');
select is((select count(*)::integer from public.guide_by_address('finished', 'SE', 'sv')), 1,
  'and only that guide');
select is(
  (select language_code || ' ' || (content ->> 'title') from public.guide_by_address('half', 'SE', 'sv')),
  'en Half', 'a guide with a text missing in Swedish comes whole in English');
select is((select count(*)::integer from public.guide_by_address('draft', 'SE', 'en')), 0,
  'a draft gives nothing');
select is((select count(*)::integer from public.guide_by_address('tomorrow', 'SE', 'en')), 0,
  'a guide that starts tomorrow gives nothing');
select is((select count(*)::integer from public.guide_by_address('gone', 'SE', 'en')), 0,
  'a guide that was taken down gives nothing');
select is((select count(*)::integer from public.guide_by_address('no-such-guide', 'SE', 'en')), 0,
  'an unknown address gives nothing');
select is((select count(*)::integer from public.guide_by_address(null, 'SE', 'en')), 0,
  'no address gives nothing');

/* ---------- A member reads the same ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.guide_cards('SE', 'sv')), 2, 'a member gets the same cards');
select is((select content ->> 'title' from public.guide_by_address('finished', 'SE', 'sv')), 'Färdig',
  'a member gets the same guide');

select * from finish();
rollback;
