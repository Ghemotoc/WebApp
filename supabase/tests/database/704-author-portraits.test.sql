-- Database tests: portraits of classic writers and the number of works counted by hand (S1-E5-33;
-- Oscar and Charlie, 26 Dec 2026). Migration 20270205101604_s1_e5_33_author_portraits.
-- What it proves:
-- - staff with the Classics area add a portrait, a member, a moderator and a visitor don't;
-- - only for a writer who died, under the writer's own address, never for a collection;
-- - anyone opens one portrait that a page uses, and nobody lists the folder or opens an unused one;
-- - a number counted by hand gives a page to a writer whose works are spread over languages;
-- - a reader who can't open every book gets the count by titles instead.
-- Test data: made up, rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(27);

-- The seed personas: 01 is adult_writer, 09 is admin, 10 is moderator.
create function pg_temp.sign_in(persona_number text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub',
      '00000000-0000-4000-8000-0000000000' || persona_number, 'role', 'authenticated')::text, true),
    set_config('role', 'authenticated', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "anon"}', true), set_config('role', 'anon', true);
$$;
create function pg_temp.writer(address text) returns uuid language sql as $$
  select id from public.classic_authors where slug = address;
$$;
-- How many portraits the caller opens, while Storage does one kind of call.
create function pg_temp.opens(file_name text, operation text default 'storage.object.sign')
returns integer language sql as $$
  select set_config('storage.operation', operation, true);
  select count(*)::integer from storage.objects
  where bucket_id = 'author-portraits' and (file_name is null or name = file_name);
$$;
-- The upload as Storage does it.
create function pg_temp.upload(file_name text) returns void language sql as $$
  insert into storage.objects (bucket_id, name, owner_id)
  values ('author-portraits', file_name, (select auth.uid())::text);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

insert into public.classic_authors (name, slug, died_year) values
  ('Ana Portret', 'ana-portret-704', 1890), ('Ion Portret', 'ion-portret-704', 1901),
  ('Eva Vie', 'eva-vie-704', null), ('Traditional (704)', 'traditional-704', 1800),
  ('Ion Limbi', 'ion-limbi-704', 1850);

/* ---------- 1. Who adds a portrait ---------- */

select pg_temp.sign_in('09');
select lives_ok($$ select pg_temp.upload('ana-portret-704.webp') $$,
  'allowed: author_portraits_insert_classics_staff lets an admin add a portrait');
select lives_ok($$ select pg_temp.upload('ana-portret-704-2.jpg') $$, 'and a second one with a number');
select throws_ok($$ select pg_temp.upload('eva-vie-704.webp') $$, '42501', null,
  'never of a writer without a year of death');
select throws_ok($$ select pg_temp.upload('traditional-704.webp') $$, '42501', null, 'never of a collection');
select throws_ok($$ select pg_temp.upload('nobody-704.webp') $$, '42501', null, 'never under an unknown address');
select throws_ok($$ select pg_temp.upload('ana-portret-704.svg') $$, '42501', null, 'never in another format');
select throws_ok($$ select pg_temp.upload('x/ana-portret-704.webp') $$, '42501', null, 'never in a folder');
select pg_temp.sign_in('01');
select throws_ok($$ select pg_temp.upload('ion-portret-704.webp') $$, '42501', null,
  'denied: author_portraits_insert_classics_staff refuses a member');
select pg_temp.sign_in('10');
select throws_ok($$ select pg_temp.upload('ion-portret-704.webp') $$, '42501', null, 'and a moderator');
select pg_temp.sign_out();
select throws_ok($$ select pg_temp.upload('ion-portret-704.webp') $$, '42501', null, 'and a visitor');

/* ---------- 2. Who sees it ---------- */

select is(pg_temp.opens('ana-portret-704.webp'), 0,
  'denied: author_portraits_select_shown hides a portrait no page uses yet');
select pg_temp.sign_in('01');
select is(pg_temp.opens('ana-portret-704.webp'), 0,
  'denied: author_portraits_select_classics_staff doesn''t open it for a member');
select pg_temp.sign_in('09');
select is(pg_temp.opens('ana-portret-704.webp'), 1,
  'allowed: author_portraits_select_classics_staff lets an admin look at it first');
reset role;
select public.fill_classic_author_details('Ana Portret', '{"portrait_path": "ana-portret-704.webp",
  "portrait_licence": "public_domain", "portrait_source_url": "https://example.com/704"}');
select pg_temp.sign_out();
select is(pg_temp.opens('ana-portret-704.webp'), 1,
  'allowed: author_portraits_select_shown opens it for a visitor once a page uses it');
select is(pg_temp.opens('ana-portret-704-2.jpg'), 0, 'but not the other file');
select is(pg_temp.opens(null, 'storage.object.list'), 0, 'and nobody lists the folder');
reset role;
select throws_ok($$ update public.classic_authors set portrait_path = 'ana-portret-704.webp',
    portrait_licence = 'cc0', portrait_source_url = 'https://example.com/704' where slug = 'ion-portret-704' $$,
  '23505', null, 'two writers can''t share one portrait');

/* ---------- 3. The number of works, counted by hand ---------- */

create function pg_temp.add_book(number integer, book_title text, language text,
  book_rating public.story_rating default 'all_ages', owner text default 'ion-limbi-704')
returns void language plpgsql as $$
declare
  new_id uuid := ('00000000-0000-4000-9704-' || lpad(number::text, 12, '0'))::uuid;
begin
  insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
    first_published_at, last_chapter_published_at, classic_author_id)
  values (new_id, '00000000-0000-4000-8000-000000000001', 'book704-' || number, book_title, language,
    (select id from public.categories where slug = 'fiction'), book_rating, now(), now(), pg_temp.writer(owner));
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  values (new_id, '00000000-0000-4000-8000-000000000001', 'b704' || lpad(number::text, 4, '0'), 1, 'Unu', 'x', 1,
    'published', 'Unu', 'Un capitol.', 2, now());
  insert into public.classic_works (story_id, kind, original_language, source_title, source_url, added_by_user_id)
  values (new_id, 'novel', language, 'Made up', 'https://example.com/704', '00000000-0000-4000-8000-000000000001');
end;
$$;
-- The same work the job does every 10 minutes, then the byline's address for the caller.
create function pg_temp.byline() returns text language sql as $$
  select public.refresh_story_row_entries();
  select public.refresh_classic_author_totals();
  select public.story_classic_author('00000000-0000-4000-9704-000000000001') ->> 'slug';
$$;
create function pg_temp.works_on(address text) returns integer language sql as $$
  select (public.classic_author_page(address) ->> 'works_count')::integer;
$$;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
-- Ion: four different works, two in Romanian, one in English, one in French.
select pg_temp.add_book(1, 'Prima carte', 'ro');
select pg_temp.add_book(2, 'A doua carte', 'ro');
select pg_temp.add_book(3, 'The Third Book', 'en');
select pg_temp.add_book(4, 'Le Quatrième Livre', 'fr');
select is(pg_temp.works_on('ion-limbi-704'), null, 'works spread over languages give no page by themselves');
select is(pg_temp.byline(), null, 'and no link');
select matches(public.fill_classic_author_details('Ion Limbi', '{"works_by_hand": 4}'), 'set works_by_hand',
  'the loader sets the number that a person counted');
select is(pg_temp.works_on('ion-limbi-704'), 4, 'the page is there and says that number');
select is(pg_temp.byline(), 'ion-limbi-704', 'and the name links to it');
select is((public.story_classic_author('00000000-0000-4000-9704-000000000001') ->> 'classics_count')::integer, 4,
  'the card says the same number');
-- One of the four is for adults: a visitor can't open it, so the number would be too high.
update public.stories set rating = '18_plus' where slug = 'book704-4';
select is(pg_temp.works_on('ion-limbi-704'), null, 'a visitor who can''t open every book gets the count by titles');
select is(pg_temp.byline(), null, 'and no link');
update public.stories set rating = 'all_ages' where slug = 'book704-4';
select throws_ok($$ select public.fill_classic_author_details('Ion Limbi', '{"works_by_hand": 2}') $$, '23514', null,
  'a number under three is refused');
select pg_temp.add_book(number, 'Cartea ' || number, 'ro') from generate_series(5, 8) as number;
select is(pg_temp.works_on('ion-limbi-704'), 6, 'when the count by titles is higher, it shows');

select * from finish();
rollback;
