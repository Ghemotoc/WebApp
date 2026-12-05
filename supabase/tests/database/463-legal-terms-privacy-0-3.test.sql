-- Database tests for Terms and Privacy notice 0.3 (story LEGAL-2; Robert approved publishing on
-- 5 Dec 2026, Romanian included).
-- What it proves: version 0.3 of the Terms and the Privacy notice is live in English and Romanian;
-- it is not an important ("material") change, so nobody is asked to accept again; it is not marked
-- as checked by a lawyer; it names the operator through {{operatorName}}; and it keeps out the
-- lawyer-only notes and the old age check vendor.
begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

-- Both documents have a 0.3 version in both languages (decided 17 Oct 2026, 19:43, Q1).
select results_eq(
  $$ select documents.slug, array_agg(versions.language order by versions.language)
     from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where versions.version_label = '0.3' and documents.slug in ('terms', 'privacy')
     group by documents.slug order by documents.slug $$,
  $$ values ('privacy', array['en', 'ro']), ('terms', array['en', 'ro']) $$,
  'Terms and Privacy notice 0.3 exist in English and Romanian'
);

-- 0.3 only writes down open sign-up, free Pro and the ad rules: no re-acceptance (LEGAL-2 brief).
select is_empty(
  $$ select versions.id from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where versions.version_label = '0.3' and documents.slug in ('terms', 'privacy')
       and (versions.is_material or versions.is_lawyer_reviewed) $$,
  '0.3 is neither an important change nor marked as checked by a lawyer'
);

select is_empty(
  $$ select versions.id from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where versions.version_label = '0.3' and documents.slug in ('terms', 'privacy')
       and versions.body_markdown not like '%{{operatorName}}%' $$,
  'the 0.3 Terms and Privacy notice name the operator through {{operatorName}}'
);

select is_empty(
  $$ select versions.id from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where versions.version_label = '0.3' and documents.slug in ('terms', 'privacy')
       and (versions.body_markdown like '%Drafting notes for the lawyer%'
            or versions.body_markdown ilike '%yoti%') $$,
  'neither the lawyer-only notes nor the old age check vendor are stored in 0.3'
);

-- adult_writer accepted the last important versions, and 0.3 asks for nothing new.
select is_empty(
  $$ select slug from public.legal_documents_to_accept('00000000-0000-4000-8000-000000000001') $$,
  'a seed persona needs to accept nothing new after 0.3'
);

select * from finish();
rollback;
