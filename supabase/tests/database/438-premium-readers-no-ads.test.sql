-- Database tests for premium readers and ads (WIDE-3; Robert, 27 Nov 2026: "no ads for premium
-- readers, under-16s, class spaces or Erotica"; the other three are proved in 425 and 277).
-- What it proves:
-- - nobody is premium yet, so an adult still gets ads on Discover and on a story;
-- - once is_premium_reader() says yes (a stand-in for the plans story, swapped in here), that
--   reader gets no ad at all on any page, house ads included, while others still do;
-- - no client role can call is_premium_reader() directly.
-- Personas: adult_writer (…01), teen_17 (…02).
-- Test data: the function is swapped inside the transaction; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

-- Step 1: today nobody is premium, so the adult sees ads.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select ok(jsonb_array_length(public.page_ads('discover')) > 0,
  'with no paid plans yet, an adult still sees ads on Discover');
select throws_ok($$ select public.is_premium_reader() $$, '42501', null,
  'a member can''t call is_premium_reader() directly');

-- Step 2: make adult_writer premium, as the plans story will.
reset role;
create or replace function public.is_premium_reader()
returns boolean language sql stable security definer set search_path = '' as $$
  select auth.uid() = '00000000-0000-4000-8000-000000000001'::uuid;
$$;

-- Step 3: the premium reader gets nothing anywhere; another reader still gets ads.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(jsonb_array_length(public.page_ads('discover')), 0,
  'a premium reader sees no ad on Discover');
select is(jsonb_array_length(public.page_ads('story', '{"story_slug": "statia-meteo-seed01"}'::jsonb)), 0,
  'nor on a story page');
select is(jsonb_array_length(public.page_ads('library')), 0,
  'nor in the Library');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select ok(jsonb_array_length(public.page_ads('discover')) > 0,
  'a reader without premium still sees ads');

select * from finish();
rollback;
