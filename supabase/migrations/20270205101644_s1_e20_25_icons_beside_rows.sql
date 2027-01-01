/*
 * Migration: icons beside the rows of two public pages (story S1-E20-25; Robert, 1 Jan 2027, 02:13 UTC:
 * "add phosphor also in landing pages where needed"; the icons are DESIGN's choice of the same day).
 *
 * Why: the five rows under "What a principal asks first" look the same, and a principal looks for one
 * of them. On Together, visitors mix up forums and spaces.
 * What it does:
 *   1. landing_row_icon_problems() checks the new field row_icons of a facts table and of two lists.
 *   2. landing_icon_card_problems() calls it, so Publish checks the field like every other icon.
 *   3. One new version of /c/teachers and of /c/together: the live words as they are, plus the icons.
 * The Help page's icons are in the website's code (src/features/website/lib/helpTopicIcon.ts).
 * Who reads the versions: landing_page(), which anyone may call.
 * Errors: raises check_violation when a version would not pass the checks that Publish runs.
 * Undo: publish the version before it again in Staff > Website.
 * Tested in: supabase/tests/database/746-icons-beside-rows.test.sql.
 */

/* ---------- 1. The names of the icons ---------- */

/*
 * landing_row_icon_problems: the icons beside a block's rows, one name for each row in order with
 * commas between them ("tag, lock, globe"). The same list as placeIconNames in src/lib/place-icons.ts.
 * A block without the field, or with an empty one, has no icons and no problem.
 * Input: the block and its path in the page. Returns: the problems, empty when all is right.
 */
create function public.landing_row_icon_problems(block jsonb, block_path text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select case
    when block ->> 'kind' not in ('facts_table', 'two_lists') then '{}'::text[]
    when btrim(coalesce(block ->> 'row_icons', '')) = '' then '{}'::text[]
    when exists (
      select 1 from unnest(string_to_array(block ->> 'row_icons', ',')) as names (name)
      where btrim(names.name) not in ('plant', 'wrench', 'shield', 'users_three', 'scales', 'tag', 'lock',
        'megaphone', 'signature', 'globe', 'chats_circle')
    ) then array[block_path || '.row_icons:unknown']
    else '{}'::text[]
  end;
$$;

comment on function public.landing_row_icon_problems(jsonb, text) is
  'Internal: the icons beside the rows of a landing page block, row_icons (S1-E20-25).';
revoke all on function public.landing_row_icon_problems(jsonb, text) from public;

/* ---------- 2. Publish checks them ---------- */

/*
 * landing_icon_card_problems: the lines of the icon cards block, as before; S1-E20-25 adds the icons
 * beside the rows of the other blocks.
 */
create or replace function public.landing_icon_card_problems(block jsonb, block_path text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select case when block ->> 'kind' = 'icon_cards' then
    public.landing_about_lines_problems(block, block_path, 'icon_lines', 2, 4,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(key|eye|chat|tag|text_lines|members|cap|library|pen|megaphone) *'
      || '(\| *(lilac|sky|yellow|pink|green)? *'
      || '(\| *[^|;>]*[^|;> ][^|;>]*> */[a-z0-9_-][a-z0-9/_-]* *'
      || '(; *[^|;>]*[^|;> ][^|;>]*> */[a-z0-9_-][a-z0-9/_-]* *)*)?)?$')
  else public.landing_row_icon_problems(block, block_path) end;
$$;

comment on function public.landing_icon_card_problems(jsonb, text) is
  'Internal: the line format of the landing page block with icon cards, icon_cards, and the icons beside the rows of other blocks (S1-E20-22, S1-E20-16, S1-E20-25).';
revoke all on function public.landing_icon_card_problems(jsonb, text) from public;

/* ---------- 3. The new versions of the two pages ---------- */

do $$
declare
  change record;
  new_content jsonb;
  content_problems text[];
begin
  for change in
    select pages.id, pages.page_type, pages.slug, live.content, live.languages, icons.block_kind, icons.names
    from (values
      -- Price, students' data, ads, age and consent, countries.
      ('teachers', 'facts_table', 'tag, lock, megaphone, signature, globe'),
      -- Talk in the forums, start a space.
      ('together', 'two_lists', 'chats_circle, users_three')
    ) as icons (slug, block_kind, names)
    join public.landing_pages as pages on pages.slug = icons.slug
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.archived_at is null and live.content is not null
  loop
    -- Step 1: the live page as it stands, with the icons in its one block of that kind.
    select jsonb_set(change.content, '{blocks}', jsonb_agg(
        case when blocks.block ->> 'kind' = change.block_kind
          then blocks.block || jsonb_build_object('row_icons', change.names) else blocks.block end
        order by blocks.place))
    into new_content
    from jsonb_array_elements(change.content -> 'blocks') with ordinality as blocks (block, place);

    -- Step 2: the same checks as Publish; a problem stops the release.
    content_problems := public.landing_page_problems(change.page_type, new_content);
    if cardinality(content_problems) > 0 then
      raise exception 'The page % has problems: %', change.slug, content_problems
        using errcode = 'check_violation';
    end if;

    -- Step 3: publish it from today. The older version stays in the list.
    insert into public.landing_page_versions
      (page_id, content, status, show_from, published_at, languages)
    values
      (change.id, new_content, 'published', public.romania_today(), clock_timestamp(), change.languages);
  end loop;
end;
$$;
