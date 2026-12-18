-- Accessibility statement 0.3 (LEGAL-1; Robert, 18 Dec 2026): the "Parts we don't fully control"
-- paragraph shows and names the live sign-in services; the Didit sentence (age_check) and the
-- music and video sentence (media_embeds) stay hidden until those switch on.
-- Who runs it: CI's database job. What it checks: the rows written by
-- 20270205101215_legal_accessibility_0_3_third_party_paragraph.sql.
begin;
select plan(4);

-- Step 1: the English statement 0.3 shows the paragraph with Discord among the sign-in services.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'accessibility' and versions.version_label = '0.3' and versions.language = 'en'
      and versions.body_markdown like '%Google, Apple, Microsoft or Discord%'
  ),
  'the English accessibility statement 0.3 names the live sign-in services'
);

-- Step 2: the Romanian statement 0.3 shows the same paragraph.
select ok(
  exists (
    select 1 from public.legal_document_versions versions
    join public.legal_documents documents on documents.id = versions.document_id
    where documents.slug = 'accessibility' and versions.version_label = '0.3' and versions.language = 'ro'
      and versions.body_markdown like '%Google, Apple, Microsoft sau Discord%'
  ),
  'the Romanian accessibility statement 0.3 names the live sign-in services'
);

-- Step 3: Didit stays hidden until the age check is switched on.
select is(
  (select count(*)::int from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'accessibility' and versions.version_label = '0.3'
     and versions.body_markdown ilike '%didit%'),
  0,
  'the accessibility statement 0.3 does not name Didit yet'
);

-- Step 4: 0.3 is not an important change, so nobody accepts it again.
select is(
  (select bool_or(versions.is_material) from public.legal_document_versions versions
   join public.legal_documents documents on documents.id = versions.document_id
   where documents.slug = 'accessibility' and versions.version_label = '0.3'),
  false,
  'accessibility statement 0.3 is not an important change'
);

select * from finish();
rollback;
