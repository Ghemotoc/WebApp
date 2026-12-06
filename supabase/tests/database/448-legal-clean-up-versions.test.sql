-- Database tests for the legal clean-up versions (story LEGAL-1, 30 Nov 2026).
-- What it proves: Terms 0.2, Privacy 0.2, Guidelines 0.2, Accessibility 0.2 and Contact 0.3 are
-- live in English and Romanian; only the Terms and the Privacy notice are important ("material"),
-- so only those two ask members to accept again; none is marked as checked by a lawyer yet; the
-- founder's name and address are stored as tokens, not values (CLAUDE.md, names are settings);
-- and the seed personas have accepted the newest versions, so they can still write.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- Every new version exists in both languages (decided 17 Oct 2026, 19:43, Q1).
select results_eq(
  $$ select documents.slug, versions.version_label, array_agg(versions.language order by versions.language)
     from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where (versions.version_label = '0.2' and documents.slug in ('terms', 'privacy', 'guidelines', 'accessibility'))
        or (versions.version_label = '0.3' and documents.slug = 'contact')
     group by documents.slug, versions.version_label order by documents.slug $$,
  $$ values ('accessibility', '0.2', array['en', 'ro']), ('contact', '0.3', array['en', 'ro']),
            ('guidelines', '0.2', array['en', 'ro']), ('privacy', '0.2', array['en', 'ro']),
            ('terms', '0.2', array['en', 'ro']) $$,
  'the clean-up versions of all five documents exist in English and Romanian'
);

-- Only the Terms and the Privacy notice changed in a way members must accept (LEGAL brief).
-- The 5 Dec 2026 versions (Terms and Privacy 0.3, LEGAL-2) are left out here; 463 covers them.
select results_eq(
  $$ select distinct documents.slug, versions.is_material
     from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where versions.version_label in ('0.2', '0.3') and versions.published_at >= '2026-11-30'
       and versions.published_at < '2026-12-05'
     order by documents.slug $$,
  $$ values ('accessibility', false), ('contact', false), ('guidelines', false), ('privacy', true), ('terms', true) $$,
  'the Terms and the Privacy notice 0.2 are important changes; the other three are not'
);

select is_empty(
  $$ select id from public.legal_document_versions
     where published_at >= '2026-11-30' and is_lawyer_reviewed $$,
  'no clean-up version claims a lawyer has checked it yet'
);

-- The operator's name is a brand setting (src/config/brand.ts), so it is stored as a token.
select is_empty(
  $$ select documents.slug from public.legal_document_versions as versions
     join public.legal_documents as documents on documents.id = versions.document_id
     where versions.published_at >= '2026-11-30' and documents.slug in ('terms', 'privacy', 'contact')
       and versions.body_markdown not like '%{{operatorName}}%' $$,
  'the Terms, the Privacy notice and the Contact page name the operator through {{operatorName}}'
);

select is_empty(
  $$ select id from public.legal_document_versions
     where published_at >= '2026-11-30'
       and (body_markdown like '%Drafting notes for the lawyer%' or body_markdown like '%Yoti%') $$,
  'neither the lawyer-only notes nor the lines about the switched-off age check are stored'
);

-- adult_writer accepted the newest versions in the seed, so nothing is waiting to be accepted.
select is_empty(
  $$ select slug from public.legal_documents_to_accept('00000000-0000-4000-8000-000000000001') $$,
  'a seed persona has accepted the newest Terms and Privacy notice and can still write'
);

select * from finish();
rollback;
