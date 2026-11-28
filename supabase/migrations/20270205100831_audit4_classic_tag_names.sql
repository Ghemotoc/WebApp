/*
 * AUDIT-4: the classics' "domeniu public" tag gets its English name (live vs design audit,
 * Robert, 28 Nov 2026: English pages showed the Romanian tag "domeniu public" on English classics).
 *
 * The 20 demo classics were tagged in Romanian ("domeniu public"), so that is the tag's stored name.
 * Every screen already shows a tag in the reader's language through tag_names (CMS-1e: the
 * catalogue's tagNameIn() and story_search_tags() pick the name in that language, then fall back
 * to the stored name), but this tag had no names, so English readers saw the Romanian words.
 * This migration gives it its name in both interface languages; the stories keep the same tag.
 *
 * Who calls it: the migration itself, once; the database test 431 calls the function directly.
 * What it calls next: nothing. Personal data: none.
 */

/**
 * name_public_domain_tag: gives the "domeniu public" tag its names in the interface languages,
 * "public domain" in English and "domeniu public" in Romanian (AUDIT-4).
 * Inputs: none. Returns: how many names it added (0 when the tag doesn't exist or is named already).
 * Errors: none; a name another tag already uses in that language is left alone.
 * Where it fits: run once below; safe to run again (it only adds what is missing).
 */
create or replace function public.name_public_domain_tag()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  public_domain_tag_id uuid;
  added_count integer;
begin
  -- Step 1: find the tag by its normalised Romanian or English name; stop when there is none.
  select tags.id into public_domain_tag_id
  from public.tags
  where tags.normalised_name in (public.normalise_tag('domeniu public'), public.normalise_tag('public domain'))
  order by tags.created_at
  limit 1;
  if public_domain_tag_id is null then
    return 0;
  end if;

  -- Step 2: add the missing names. "on conflict do nothing" keeps any name staff already gave it,
  -- and never takes a name another tag already holds in that language.
  insert into public.tag_names (tag_id, language_code, name, normalised_name)
  values (public_domain_tag_id, 'en', 'public domain', public.normalise_tag('public domain')),
         (public_domain_tag_id, 'ro', 'domeniu public', public.normalise_tag('domeniu public'))
  on conflict do nothing;
  get diagnostics added_count = row_count;
  return added_count;
end;
$$;

comment on function public.name_public_domain_tag() is
  'Gives the classics'' public-domain tag its English and Romanian names, so English pages read "public domain" (AUDIT-4).';

-- Only migrations and database tests run it: nobody signed in needs it.
revoke execute on function public.name_public_domain_tag() from public, anon, authenticated;

-- Name the tag now, where it exists (staging holds it from the demo content top-up).
select public.name_public_domain_tag();
