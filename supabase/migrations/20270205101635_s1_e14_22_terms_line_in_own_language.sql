-- S1-E14-22: "what changed" in the member's own language.
--
-- When a legal page gets an important new version, members see a box with one line about what
-- changed. The line was always English, because the English version came first among versions of the
-- same moment. Now it comes in the member's language, and in English when that language has none.
-- The function keeps its name, its input and its output, so the website and the apps need no change.
-- Test: 722-terms-line-in-own-language.test.sql.

/**
 * my_legal_documents_to_accept: the legal pages that wait for the signed-in person's acceptance.
 * Returns: for each one its slug, the label of the newest version and the line about what changed,
 * in the person's language, else in English. The line is empty when nobody wrote one.
 * Who may call it: signed-in people, and each one reads only their own list. A visitor gets nothing.
 * Who calls it: useLegalAcceptance on the website, and the terms screen of the apps.
 */
create or replace function public.my_legal_documents_to_accept()
returns table (document_slug text, version_label text, change_summary text)
language sql stable security definer set search_path = ''
as $$
  select documents.slug, newest.version_label, own_words.change_summary
  from public.legal_documents_to_accept((select auth.uid())) as documents
  -- Step 1: which version is the newest one that is live, in any language.
  cross join lateral (
    select versions.version_label
    from public.legal_document_versions as versions
    where versions.document_id = documents.id and versions.published_at <= now()
    order by versions.published_at desc, versions.language = 'en' desc
    limit 1
  ) as newest
  -- Step 2: that version's line, first in the person's language, then in English.
  left join lateral (
    select versions.change_summary
    from public.legal_document_versions as versions
    where versions.document_id = documents.id
      and versions.version_label = newest.version_label
      and versions.published_at <= now()
      and versions.change_summary is not null
      and versions.language in ('en', (select profiles.locale from public.profiles
                                       where profiles.id = (select auth.uid())))
    order by versions.language = 'en', versions.published_at desc
    limit 1
  ) as own_words on true
  where (select auth.uid()) is not null
  order by documents.sort_order;
$$;

comment on function public.my_legal_documents_to_accept() is
  'The signed-in person''s legal documents waiting for acceptance, with what changed in their own language, else in English (S1-E14-01, S1-E14-22).';
