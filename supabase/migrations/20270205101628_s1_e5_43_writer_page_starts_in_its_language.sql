-- s1_e5_43_writer_page_starts_in_its_language: a writer's page starts with a work in its own language.
--
-- Story: S1-E5-43. Who calls the function: the writer page (src/features/authors/api/authorPage.ts) and
--   its first HTML (server/author-head.ts), which also gives search engines "Start with <title>".
-- Why: the work to start with was the most read one in any language. A translation that is a book of its
--   own could win, so an English page offered a Portuguese title.
-- What changes: one line in the order of step 3. The works, the count and who may open them stay.
-- Personal data: none. Undo: create the function again as in 20270205101604.

/**
 * classic_author_page: a classic writer's page, as this reader sees it.
 *
 * Input: author_slug, the writer's address name. The page's language comes from the request
 *   (page_language()) and the reader's country and age from the session.
 * Returns: the page; {moved_to} for an address that changed; null with fewer than three works, for a
 *   collection and for an unknown address.
 * Errors: none. Who may use it: everyone, because the page is public.
 */
create or replace function public.classic_author_page(author_slug text) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  author public.classic_authors;
  moved_to text;
  shown_ids uuid[];
  works_total integer;
  best_id uuid;
  page_language_code text := public.page_language();
begin
  -- Step 1: the author by address, or the address it moved to.
  select * into author from public.classic_authors where classic_authors.slug = lower(btrim(author_slug));
  if not found then
    select classic_authors.slug into moved_to
    from public.classic_author_old_slugs as old_slugs
    join public.classic_authors on classic_authors.id = old_slugs.author_id
    where old_slugs.slug = lower(btrim(author_slug));
    return case when moved_to is not null then jsonb_build_object('moved_to', moved_to) end;
  end if;
  -- S1-E5-17: a collection ("Traditional") is not a writer, so it has no page.
  if author.is_collection then
    return null;
  end if;
  -- Step 2: the works this reader may open, one edition each (listed_stories() applies every rule).
  shown_ids := array(select listed.id
                     from public.listed_stories('classic_author', author.id::text, null, null, null) as listed);
  -- S1-E5-17 (Robert, 26 Dec 2026): a page only from three works, counted for this reader.
  works_total := public.classic_works_count(shown_ids);
  -- S1-E5-33: works spread over languages are counted by a person. That number is right only for a
  -- reader who may open every book, and never with fewer than three books here.
  if author.works_by_hand > works_total and cardinality(shown_ids) >= public.classic_author_page_minimum()
     and public.classic_author_shows_every_book(author.id) then
    works_total := author.works_by_hand;
  end if;
  if works_total < public.classic_author_page_minimum() then
    return null;
  end if;
  -- Step 3: "Start with": a work in the page's language first, so the reader can read it (S1-E5-43).
  -- Among those, or when there is none: staff's pick when this reader may open it, else the most read.
  select shown.id into best_id
  from public.stories as shown
  where shown.id = any (shown_ids)
  order by (shown.language_code = page_language_code
            -- The site's Norwegian is Bokmål; a book may only say "Norwegian" or Nynorsk.
            or (page_language_code = 'nb' and shown.language_code in ('no', 'nn'))) is true desc,
           (author.best_story_id in (shown.id, shown.edition_of_story_id)) is true desc,
           public.story_read_total(shown.id) desc, shown.title
  limit 1;
  -- Step 4: the page.
  return jsonb_build_object(
    -- The key of the list of works, browse_stories('classic_author', id). An author isn't a member,
    -- so this is no user ID.
    'id', author.id,
    'slug', author.slug,
    'name', author.name,
    'birth_year', author.birth_year,
    'died_year', author.died_year,
    'pronoun', author.pronoun,
    'texts', public.classic_author_texts(
      author.lede_views, author.hook_views, author.bio_views, author.fun_fact_views),
    'source_links', author.source_links,
    'wikidata_id', author.wikidata_id,
    'portrait', case
      when public.author_portrait_is_shown(author.portrait_path)
      then jsonb_build_object('path', author.portrait_path, 'credit', author.portrait_credit,
             'licence', author.portrait_licence, 'source_url', author.portrait_source_url) end,
    'works_count', works_total,
    -- The kinds of the other works: the page's grid leaves out the one under "Start here".
    'kinds', (
      select coalesce(jsonb_agg(jsonb_build_object('kind', groups.kind_group, 'count', groups.total)
                                order by array_position(
                                  array['novel', 'short_story', 'fairy_tale', 'poem', 'play', 'essay', 'anthem'],
                                  groups.kind_group)), '[]'::jsonb)
      from (select public.classic_work_kind_group(coalesce(shown.edition_of_story_id, shown.id)) as kind_group,
                   count(*) as total
            from public.stories as shown where shown.id = any (shown_ids) and shown.id <> best_id
            group by 1) as groups
      where groups.kind_group is not null),
    'languages', (
      select coalesce(jsonb_agg(jsonb_build_object('code', languages.code, 'count', languages.total)
                                order by languages.total desc, languages.code), '[]'::jsonb)
      from (select works.original_language as code, count(*) as total
            from public.stories as shown
            join public.classic_works as works on works.story_id = coalesce(shown.edition_of_story_id, shown.id)
            where shown.id = any (shown_ids)
            group by works.original_language) as languages),
    'in_english', (
      select count(*) from public.stories as shown
      where shown.id = any (shown_ids)
        and exists (select 1 from public.stories as editions
                    where coalesce(editions.edition_of_story_id, editions.id)
                          = coalesce(shown.edition_of_story_id, shown.id)
                      and editions.language_code = 'en' and editions.deleted_at is null
                      and editions.first_published_at is not null)),
    'best', public.story_card_json(best_id),
    'updated_at', author.updated_at);
end;
$$;

comment on function public.classic_author_page(text) is
  'A classic writer''s page as this reader sees it, starting with a work in the page''s language; null under three works or for a collection, {moved_to} for an old address. Public (AUTHOR-1a, S1-E5-17, S1-E5-43).';
