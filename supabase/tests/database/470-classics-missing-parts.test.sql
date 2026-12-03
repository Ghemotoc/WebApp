-- Database test: missing parts of a classic collection (boards B21 and B22; Robert, 1 Dec 2026:
-- the parts we don't have stay in the contents, greyed out).
-- Covers: story_missing_parts() lists a story's missing parts in the work's order for a visitor
-- and a member (allowed); it lists nothing for a story the caller may not open, a private one
-- (denied); staff with Stories view read the table (allowed), a member reads none of it (denied);
-- visitors can't read the table at all; only the database owner writes it.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- The seed story with one published chapter, so it opens, and three missing parts around it.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'mpt470a1',
  1, 'Ghazal 1', 'x', 1, 'published', 'Ghazal 1', 'Text.', 300, now());
insert into public.story_missing_parts (story_id, after_position, sequence, title) values
  ('00000000-0000-4000-9000-000000000001', 1, 2, 'Ghazal 3'),
  ('00000000-0000-4000-9000-000000000001', 0, 1, 'Opening'),
  ('00000000-0000-4000-9000-000000000001', 1, 1, 'Ghazal 2');

create function pg_temp.sign_in_as(user_id uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object(
    'sub', user_id, 'role', 'authenticated',
    'amr', json_build_array(json_build_object('method', 'password', 'timestamp', extract(epoch from now())::bigint))
  )::text, true);
$$;

-- 1 and 2. A visitor sees the parts in the work's order.
set local role anon;
select is(jsonb_array_length(public.story_missing_parts('statia-meteo-seed01')), 3,
  'a visitor sees every missing part of a story that opens');
select is(
  (select jsonb_agg(part ->> 'title') from jsonb_array_elements(public.story_missing_parts('statia-meteo-seed01')) as part),
  '["Opening", "Ghazal 2", "Ghazal 3"]'::jsonb,
  'the parts come in the work''s order: by the chapter they follow, then their sequence');

-- 3. A visitor can't read the table itself.
select throws_ok($$ select count(*) from public.story_missing_parts $$, '42501', null,
  'a visitor may not read the table itself');
reset role;

-- 4. A story the caller may not open gives nothing away.
update public.stories set visibility = 'private' where id = '00000000-0000-4000-9000-000000000001';
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000002');
set local role authenticated;
select is(public.story_missing_parts('statia-meteo-seed01'), '[]'::jsonb,
  'a member gets no missing parts of a story they may not open');
reset role;
update public.stories set visibility = 'public' where id = '00000000-0000-4000-9000-000000000001';

-- 5 and 6. Staff with Stories view read the table (allowed); a member reads none (denied).
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000009');
set local role authenticated;
select is((select count(*) from public.story_missing_parts
           where story_id = '00000000-0000-4000-9000-000000000001'), 3::bigint,
  'allowed: story_missing_parts_select_staff: an admin reads a classic''s missing parts');
reset role;
select pg_temp.sign_in_as('00000000-0000-4000-8000-000000000002');
set local role authenticated;
select is((select count(*) from public.story_missing_parts), 0::bigint,
  'denied: story_missing_parts_select_staff: a member reads none of the table');

-- 7. Nobody but the database owner writes it.
select throws_ok($$ insert into public.story_missing_parts (story_id, after_position, sequence, title)
  values ('00000000-0000-4000-9000-000000000001', 2, 1, 'Ghazal 4') $$, '42501', null,
  'a member may not add a missing part');
reset role;

-- 8. A part needs a title.
select throws_ok($$ insert into public.story_missing_parts (story_id, after_position, sequence, title)
  values ('00000000-0000-4000-9000-000000000001', 2, 1, '  ') $$, '23514', null,
  'a missing part without a title is refused');

select * from finish();
