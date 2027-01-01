-- Database tests for "what changed" in the member's own language (S1-E14-22).
-- What it proves: a member reads the line in their language; English stands in when that language
-- has no version or no line; the newest version decides, never an older one in the own language;
-- a member sees one line per document; and a visitor can't ask at all (denied).
-- Test data: three new important versions of the terms, rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- Signs adult_writer in, reading the site in the given language.
create function pg_temp.member_reads(wanted_locale text) returns table (version_label text, change_summary text)
language plpgsql as $$
begin
  reset role;
  update public.profiles set locale = wanted_locale where id = '00000000-0000-4000-8000-000000000001';
  perform set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
  set local role authenticated;
  return query select documents.version_label, documents.change_summary
    from public.my_legal_documents_to_accept() as documents where documents.document_slug = 'terms';
end;
$$;

-- One important version in three languages. The Swedish one came a little later, and the German one
-- has no line about what changed.
insert into public.legal_document_versions (document_id, version_label, language, title, body_markdown,
  is_material, published_at, change_summary)
select documents.id, 'test-722', versions.language, 'Terms', '## In short', true,
  now() - versions.age, versions.line
from public.legal_documents as documents
cross join (values
  ('en', interval '2 minutes', 'Clearer rules'),
  ('ro', interval '2 minutes', 'Reguli mai clare'),
  ('sv', interval '1 minute', 'Tydligare regler'),
  ('de', interval '2 minutes', null)) as versions (language, age, line)
where documents.slug = 'terms';

select results_eq($$ select * from pg_temp.member_reads('ro') $$,
  $$ values ('test-722', 'Reguli mai clare') $$, 'a member who reads in Romanian gets the Romanian line, once');
select results_eq($$ select * from pg_temp.member_reads('en') $$,
  $$ values ('test-722', 'Clearer rules') $$, 'one who reads in English gets the English line, also when another language came later');
select results_eq($$ select * from pg_temp.member_reads('fr') $$,
  $$ values ('test-722', 'Clearer rules') $$, 'a language without a version reads the English line');
select results_eq($$ select * from pg_temp.member_reads('de') $$,
  $$ values ('test-722', 'Clearer rules') $$, 'and so does one whose version has no line');

-- A newer version exists only in English.
reset role;
insert into public.legal_document_versions (document_id, version_label, language, title, body_markdown,
  is_material, published_at, change_summary)
select documents.id, 'test-722b', 'en', 'Terms', '## In short', true, now(), 'Newer rules'
from public.legal_documents as documents where documents.slug = 'terms';
select results_eq($$ select * from pg_temp.member_reads('ro') $$,
  $$ values ('test-722b', 'Newer rules') $$, 'the newest version decides, never an older Romanian line');

reset role;
select ok(not has_function_privilege('anon', 'public.my_legal_documents_to_accept()', 'execute'),
  'denied: a visitor can''t ask');

select * from finish();
rollback;
