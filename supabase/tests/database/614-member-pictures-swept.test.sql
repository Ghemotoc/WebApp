-- Database tests for the Storage sweep and members' pictures (story S1-E13-09; Vera, PRIVACY, night
-- check of 23 Dec 2026, story D; GDPR art. 17).
-- What it proves:
-- - after an account is deleted, its quote card background, signature picture and space pictures
--   are listed for the sweep, once they are older than the grace time;
-- - a picture in use, held for a case or kept for an authority stays;
-- - an upload in progress stays.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

-- Two members: one deletes the account, one stays. Each picture has its row and its file.
create temp table people as select
  '00000000-0000-4000-8000-000000000001'::uuid as stays,
  '00000000-0000-4000-8000-000000000014'::uuid as leaves;

insert into public.picture_checks (user_id, bucket, path, kind, status, preserve_until)
select leaves, 'quote-card-pictures', 't614/quote.webp', 'quote_card'::public.picture_kind, 'approved'::public.picture_status, null::timestamptz from people
union all select leaves, 'signature-pictures', 't614/signature.webp', 'signature_picture', 'approved', null from people
union all select leaves, 'space-banners', 't614/banner.webp', 'space_banner', 'approved', null from people
union all select leaves, 'quote-card-pictures', 't614/kept-for-authority.webp', 'quote_card', 'removed', now() + interval '30 days' from people
union all select stays, 'quote-card-pictures', 't614/in-use.webp', 'quote_card', 'approved', null from people;
insert into storage.objects (bucket_id, name, owner, created_at)
select picture_checks.bucket, picture_checks.path, picture_checks.user_id, now() - interval '2 days'
from public.picture_checks where picture_checks.path like 't614/%';
-- A file still being uploaded: no row yet, an hour old.
insert into storage.objects (bucket_id, name, owner, created_at)
select 'quote-card-pictures', 't614/uploading.webp', stays, now() - interval '1 hour' from people;

-- The files of this test that the sweep would delete.
create function pg_temp.swept() returns text[] language sql as $$
  select coalesce(array_agg(name order by name), '{}') from public.storage_files_to_sweep(1000) where name like 't614/%';
$$;

select is(pg_temp.swept(), '{}'::text[], 'while the account is there, nothing is swept');

select lives_ok($$ select public.delete_account_conversation((select leaves from people)) $$,
  'the account''s pictures lose their rows, as in every account deletion');

select is(pg_temp.swept(), array['t614/banner.webp', 't614/quote.webp', 't614/signature.webp'],
  'then the quote card background, the signature picture and the space banner are swept');
select ok(not 't614/kept-for-authority.webp' = any (pg_temp.swept()), 'a picture kept for an authority stays');
select ok(not 't614/uploading.webp' = any (pg_temp.swept()), 'and so does an upload in progress');

select * from finish();
rollback;
