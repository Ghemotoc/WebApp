-- Database tests for the home headline of canvas Version 57 (HEADLINE-1; Robert, 11 Dec 2026,
-- 17:18 UTC, and the Romanian line, 17:42 UTC).
-- What it proves:
-- - version 1 of the home page (the seeded one, no author) says "Read more. Write more." /
--   "Talk about it." in English and "Citește mai mult. Scrie mai mult." / "Discută cu lumea."
--   in Romanian, and the old "Write stories." / "Get read." lines are gone;
-- - the note under the buttons names no age and never says "No card needed" (public copy rule,
--   Robert, 10 Dec 2026, 10:41 UTC);
-- - the search description says what people can do on the site, in both languages (the SEO
--   thread's words since S1-E11-85, 23 Dec 2026; before, it started with the headline);
-- - step 3 in Romanian agrees with its title ("primul capitol" takes "unul"; 23 Dec 2026).
-- No personas: it reads the seeded rows only. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- The seeded home page version for one language (no author: the seed, not a staff edit).
create function pg_temp.home(language text) returns jsonb language sql as $$
  select content from public.cms_versions
  where content_kind = 'home_page' and entry_key = 'home' and language_code = language
    and user_id is null
  order by created_at
  limit 1;
$$;

select is(pg_temp.home('en') ->> 'headlineFirst', 'Read more. Write more.',
  'the English headline starts with "Read more. Write more."');
select is(pg_temp.home('en') ->> 'headlineSecond', 'Talk about it.',
  'the English headline ends with "Talk about it."');
select is(pg_temp.home('ro') ->> 'headlineFirst', 'Citește mai mult. Scrie mai mult.',
  'the Romanian headline starts with "Citește mai mult. Scrie mai mult."');
select is(pg_temp.home('ro') ->> 'headlineSecond', 'Discută cu lumea.',
  'the Romanian headline ends with "Discută cu lumea."');
select is(
  (select count(*)::integer from public.cms_versions
   where content_kind = 'home_page' and entry_key = 'home' and user_id is null
     and content ->> 'headlineFirst' in ('Write stories.', 'Scrie povești.')),
  0, 'no seeded home page keeps the old "Write stories." headline');
select is(pg_temp.home('en') ->> 'heroNote', 'Free to read and write.',
  'the English note under the buttons names no age and no card');
select ok(pg_temp.home('en') #>> '{search,description}' like 'Read free stories, poems and classic books online.%',
  'the English search description says what people can do (S1-E11-85)');
select ok(pg_temp.home('ro') #>> '{search,description}' like 'Citește gratuit online povești, poezii și cărți clasice.%',
  'the Romanian search description says what people can do (S1-E11-85)');
select is(pg_temp.home('ro') #>> '{steps,items,2,body}',
  'Citește un capitol sau începe unul. Publici când e gata.',
  'step 3 on the Romanian home page agrees with its title');

select * from finish();
rollback;
