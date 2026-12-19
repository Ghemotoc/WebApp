/*
 * Migration: a page for every classic author (bundle AUTHOR-1, part a: the data; Robert,
 * 18 Dec 2026, 20:43 to 20:45 UTC: "a page per author with all works, a bio and a fun fact staff
 * can edit, portraits only for authors who died"; board A20, canvas 1797627120-0bc7).
 *
 * What it adds:
 * - On classic_authors: the page's address (slug), the year of birth, the pronoun the "life"
 *   heading uses, whether the name is a collection rather than a person ("Unknown lyricist",
 *   "Traditional (Romanian)"), the staff-written lines per interface language (lede, hook, bio,
 *   fun fact), source links and the Wikidata ID, a portrait with its credit and licence, the
 *   staff pick for "Start with", and staff_edited_fields, the fields the loader leaves alone.
 * - classic_author_old_slugs: the addresses an author had before a rename, so an old link
 *   answers with a redirect (301) instead of a missing page.
 * - admin_update_classic_author() for Staff › Classics (audit row in the same transaction) and
 *   admin_classic_author_details() to fill its form.
 * - fill_classic_author_details() for the classics loader (scripts/classics/load-classic.sql):
 *   it fills the same fields but never one staff edited. classic_author_merged() keeps a merged
 *   author's addresses pointing at the author they were merged into.
 * - The story list "classic_author" (browse_stories): one author's works, every reader rule
 *   applied (rating, blocks, the countries a work is hidden in), with the Kind filter in the key
 *   ("<author id>:poem") and A to Z as its own order.
 * - classic_author_page(): what the page shows a reader, counting only the works this reader may
 *   open; nothing (a 404) when none is left.
 * - story_classic_author() now also gives the author's slug, so every name can link to the page.
 *
 * Who calls it: the author page and Staff › Classics (AUTHOR-1b), the classics loader. Tests:
 * supabase/tests/database/553-author1-classic-author-pages.test.sql.
 */

/* ---------- 1. Shapes the new columns must keep ---------- */

/**
 * classic_author_text_views_ok: is a set of staff-written lines, one per interface language,
 * well formed?
 * Input: views ({"en": "...", "ro": "..."}), longest (the most characters a line may have).
 * Returns: true for an object whose keys are language codes and whose values are non-blank text
 *   of at most `longest` characters; an empty object is fine (nothing written yet).
 * Where it fits: the checks on classic_authors' *_views columns.
 */
create or replace function public.classic_author_text_views_ok(views jsonb, longest integer)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(views) = 'object'
    and not exists (
      select 1 from jsonb_each(views) as lines (language_code, line)
      where lines.language_code !~ '^[a-z]{2,3}$'
         or jsonb_typeof(lines.line) <> 'string'
         or char_length(btrim(lines.line #>> '{}')) not between 1 and longest);
$$;
comment on function public.classic_author_text_views_ok(jsonb, integer) is
  'Internal: a classic author''s per-language lines ({"en": "...", "ro": "..."}) have the right shape (AUTHOR-1a).';
revoke execute on function public.classic_author_text_views_ok(jsonb, integer) from public;

/**
 * classic_author_source_links_ok: are an author's source links well formed?
 * Input: links, a list of {"label": "Wikidata", "url": "https://..."}.
 * Returns: true for at most 6 links, each with a short label and an https address.
 * Where it fits: the check on classic_authors.source_links (the page's "Sources" line).
 */
create or replace function public.classic_author_source_links_ok(links jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(links) = 'array'
    and jsonb_array_length(links) <= 6
    and not exists (
      select 1 from jsonb_array_elements(links) as link
      where jsonb_typeof(link) <> 'object'
         or char_length(btrim(coalesce(link ->> 'label', ''))) not between 1 and 60
         or coalesce(link ->> 'url', '') !~ '^https://[^\s]+$'
         or char_length(link ->> 'url') > 500
         or exists (select 1 from jsonb_object_keys(link) as link_key where link_key not in ('label', 'url')));
$$;
comment on function public.classic_author_source_links_ok(jsonb) is
  'Internal: a classic author''s source links are at most 6 {label, https url} pairs (AUTHOR-1a).';
revoke execute on function public.classic_author_source_links_ok(jsonb) from public;

/* ---------- 2. The new columns ---------- */

alter table public.classic_authors
  add column slug text,
  add column birth_year integer
    check (birth_year between -3000 and 2100 and birth_year <> 0),
  add column pronoun text check (pronoun in ('he', 'she', 'they')),
  add column is_collection boolean not null default false,
  add column lede_views jsonb not null default '{}'::jsonb
    constraint classic_authors_lede_views_shape check (public.classic_author_text_views_ok(lede_views, 160)),
  add column hook_views jsonb not null default '{}'::jsonb
    constraint classic_authors_hook_views_shape check (public.classic_author_text_views_ok(hook_views, 200)),
  add column bio_views jsonb not null default '{}'::jsonb
    constraint classic_authors_bio_views_shape check (public.classic_author_text_views_ok(bio_views, 1200)),
  add column fun_fact_views jsonb not null default '{}'::jsonb
    constraint classic_authors_fun_fact_views_shape check (public.classic_author_text_views_ok(fun_fact_views, 400)),
  add column source_links jsonb not null default '[]'::jsonb
    constraint classic_authors_source_links_shape check (public.classic_author_source_links_ok(source_links)),
  add column wikidata_id text check (wikidata_id ~ '^Q[1-9][0-9]{0,11}$'),
  add column portrait_path text
    check (char_length(portrait_path) between 1 and 200 and portrait_path !~ '\.\.'),
  add column portrait_credit text
    check (char_length(btrim(portrait_credit)) between 1 and 200),
  add column portrait_licence text
    check (portrait_licence in ('public_domain', 'cc0', 'cc_by', 'cc_by_sa')),
  add column portrait_source_url text
    check (portrait_source_url ~ '^https://[^\s]+$' and char_length(portrait_source_url) <= 500),
  add column best_story_id uuid references public.stories (id) on delete set null,
  add column staff_edited_fields text[] not null default '{}';

-- Robert, 18 Dec 2026, 20:44 UTC: portraits ONLY for authors who died (the one exception to "no
-- pictures of real people"), never for a collection, and with a free licence: public domain or
-- CC0, or CC BY / CC BY-SA with the credit line the licence asks for.
alter table public.classic_authors add constraint classic_authors_portrait_rules check (
  portrait_path is null
  or (not is_collection and died_year is not null and portrait_licence is not null
      and portrait_source_url is not null
      and (portrait_licence in ('public_domain', 'cc0') or portrait_credit is not null)));
alter table public.classic_authors add constraint classic_authors_born_before_died check (
  birth_year is null or died_year is null or birth_year <= died_year);
alter table public.classic_authors add constraint classic_authors_slug_shape check (
  slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug) <= 120);

comment on column public.classic_authors.slug is
  'The author page''s address (/authors/<slug>, /ro/autori/<slug>); made from the name, unique; a rename keeps the old one in classic_author_old_slugs for a redirect (AUTHOR-1a).';
comment on column public.classic_authors.birth_year is
  'Year of birth, when known; negative for BC (AUTHOR-1a).';
comment on column public.classic_authors.pronoun is
  'he, she or they, for the "His life" / "Her life" heading; null gives "Life" (board A20, AUTHOR-1a).';
comment on column public.classic_authors.is_collection is
  'True for a name that isn''t one person ("Unknown lyricist", "Traditional (Romanian)", "Christian scripture"): its page shows no years, portrait or bio (AUTHOR-1a).';
comment on column public.classic_authors.lede_views is
  'One line on who the author was, per interface language ({"en": "Romanian storyteller from Humulești"}), at most 160 characters (board A20, AUTHOR-1a).';
comment on column public.classic_authors.hook_views is
  'The hero''s hook line per interface language, staff-written, at most 200 characters (board A20, AUTHOR-1a).';
comment on column public.classic_authors.bio_views is
  'The "life" section per interface language, our own words, about 60 to 90 words, fit for 13+; living people get their public role only (board A20, AUTHOR-1a).';
comment on column public.classic_authors.fun_fact_views is
  'The Fun fact card per interface language, our own words, at most 400 characters (board A20, AUTHOR-1a).';
comment on column public.classic_authors.source_links is
  'The page''s Sources line: at most 6 {label, url} pairs such as Wikidata and Wikipedia (AUTHOR-1a).';
comment on column public.classic_authors.wikidata_id is
  'The author''s Wikidata item (Q…), for the page''s structured data sameAs (AUTHOR-1a).';
comment on column public.classic_authors.portrait_path is
  'The portrait''s path in the author-portraits bucket; shown only once its picture check passed (CLAUDE.md rule 19), and only for an author who died (AUTHOR-1a).';
comment on column public.classic_authors.portrait_credit is
  'The credit line the portrait''s licence asks for ("Photo: Nadar, CC BY-SA 4.0, via Wikimedia Commons") (AUTHOR-1a).';
comment on column public.classic_authors.portrait_licence is
  'public_domain, cc0, cc_by or cc_by_sa (AUTHOR-1a).';
comment on column public.classic_authors.portrait_source_url is
  'Where the portrait was found, such as its Wikimedia Commons page (AUTHOR-1a).';
comment on column public.classic_authors.best_story_id is
  'Staff''s pick for the page''s "Start with" button; null means the most read work (board A20, AUTHOR-1a).';
comment on column public.classic_authors.staff_edited_fields is
  'The fields staff changed in Staff › Classics; the classics loader never overwrites them (AUTHOR-1a).';

/* ---------- 3. Addresses: made from the name, kept after a rename ---------- */

/**
 * classic_author_old_slugs: an address an author's page had before a rename or a merge. The page
 * answers it with a redirect (301) to the author's address today. Platform data, like the
 * authors themselves, so it has no user_id.
 */
create table public.classic_author_old_slugs (
  slug text primary key check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug) <= 120),
  author_id uuid not null references public.classic_authors (id) on delete cascade,
  created_at timestamptz not null default now()
);
comment on table public.classic_author_old_slugs is
  'kind: platform. Earlier addresses of classic author pages, answered with a redirect (AUTHOR-1a).';
create index classic_author_old_slugs_author_id_idx on public.classic_author_old_slugs (author_id);

alter table public.classic_author_old_slugs enable row level security;

/**
 * Policy classic_author_old_slugs_select_everyone: anyone, signed in or not, may read an old
 * address; it only says which author page it moved to, as public as the page itself. Writes come
 * only from the triggers and functions below (security definer), so there is no write policy.
 */
create policy classic_author_old_slugs_select_everyone
  on public.classic_author_old_slugs for select to anon, authenticated
  using (true);
comment on policy classic_author_old_slugs_select_everyone on public.classic_author_old_slugs is
  'Allows everyone to read which author page an old address moved to (AUTHOR-1a).';
grant select on public.classic_author_old_slugs to anon, authenticated;

/**
 * classic_author_slug_base: the address an author's name gives, before it is made unique.
 * Input: author_name. Returns: lower-case letters and digits joined by hyphens, diacritics taken
 *   off ("Ion Creangă" -> "ion-creanga"), at most 100 characters; "author" when nothing is left
 *   (a name in another script).
 * Where it fits: classic_author_free_slug().
 */
create or replace function public.classic_author_slug_base(author_name text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  folded text := public.normalise_tag(author_name);
begin
  -- Step 1: letters a diacritic strip doesn't reach are spelled out (ł, ø, ß, æ, œ, þ, đ).
  folded := replace(replace(replace(replace(translate(folded, 'łøđðı', 'loddi'), 'ß', 'ss'), 'æ', 'ae'), 'œ', 'oe'), 'þ', 'th');
  -- Step 2: Cyrillic and Greek names in Latin letters ("Лев Толстой" -> "lev-tolstoi"), the
  -- letters that take two or more first.
  folded := replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
    folded, 'щ', 'shch'), 'ж', 'zh'), 'х', 'kh'), 'ц', 'ts'), 'ч', 'ch'), 'ш', 'sh'), 'ю', 'yu'), 'я', 'ya'),
    'є', 'ye'), 'ї', 'yi'), 'θ', 'th'), 'ψ', 'ps');
  folded := replace(replace(replace(folded, 'љ', 'lj'), 'њ', 'nj'), 'ѓ', 'g');
  folded := translate(folded, 'абвгґдеёзиійклмнопрстуфыэђјћџαβγδεζηικλμνξοπρσςτυφχωъь',
                              'abvggdeeziiiklmnoprstufyedjcdabgdeziiklmnxoprsstyfxo');
  -- Step 3: everything else that isn't a letter or a digit becomes one hyphen.
  return coalesce(nullif(left(btrim(regexp_replace(folded, '[^a-z0-9]+', '-', 'g'), '-'), 100), ''), 'author');
end;
$$;
comment on function public.classic_author_slug_base(text) is
  'Internal: an author''s name as an address, before it is made unique (AUTHOR-1a).';
revoke execute on function public.classic_author_slug_base(text) from public;

/**
 * classic_author_slug_taken: is an address used by an author other than this one, today or as
 * an old address?
 * Input: wanted_slug, author_id (the author asking; null for a new one).
 * Where it fits: classic_author_free_slug() and admin_update_classic_author().
 */
create or replace function public.classic_author_slug_taken(wanted_slug text, author_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.classic_authors
                 where classic_authors.slug = wanted_slug
                   and classic_authors.id is distinct from classic_author_slug_taken.author_id)
      or exists (select 1 from public.classic_author_old_slugs as old_slugs
                 where old_slugs.slug = wanted_slug
                   and old_slugs.author_id is distinct from classic_author_slug_taken.author_id);
$$;
comment on function public.classic_author_slug_taken(text, uuid) is
  'Internal: true when another author uses the address, today or as an old one (AUTHOR-1a).';
revoke execute on function public.classic_author_slug_taken(text, uuid) from public;

/**
 * classic_author_free_slug: an address for an author nobody else uses.
 * Input: author_name, died (year of death, or null), author_id (null for a new author).
 * Returns: the name's address; when taken, with the year of death added ("ion-creanga-1889");
 *   then with 2, 3, … added.
 * Where it fits: the classic_authors_keep_slug trigger, and the backfill below.
 */
create or replace function public.classic_author_free_slug(author_name text, died integer, author_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  base text := public.classic_author_slug_base(author_name);
  candidate text := base;
  attempt integer := 2;
begin
  -- Step 1: the plain name, then the name and the year of death (two people with one name).
  if not public.classic_author_slug_taken(candidate, author_id) then
    return candidate;
  end if;
  if died is not null then
    candidate := base || '-' || replace(died::text, '-', 'bc');
    if not public.classic_author_slug_taken(candidate, author_id) then
      return candidate;
    end if;
  end if;
  -- Step 2: a number on the end until one is free.
  loop
    candidate := base || '-' || attempt;
    exit when not public.classic_author_slug_taken(candidate, author_id);
    attempt := attempt + 1;
  end loop;
  return candidate;
end;
$$;
comment on function public.classic_author_free_slug(text, integer, uuid) is
  'Internal: an unused address for an author page, from the name (AUTHOR-1a).';
revoke execute on function public.classic_author_free_slug(text, integer, uuid) from public;

/**
 * classic_authors_keep_slug: trigger before a new author or a change. A new author gets an
 * address from the name; a renamed author whose address wasn't set by hand gets one from the new
 * name. Staff may also choose an address (admin_update_classic_author()).
 */
create or replace function public.classic_authors_keep_slug()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    if new.slug is null then
      new.slug := public.classic_author_free_slug(new.name, new.died_year, null);
    end if;
  elsif new.name is distinct from old.name and new.slug is not distinct from old.slug then
    new.slug := public.classic_author_free_slug(new.name, new.died_year, new.id);
  end if;
  return new;
end;
$$;
comment on function public.classic_authors_keep_slug() is
  'Trigger: gives a new or renamed classic author an address from the name (AUTHOR-1a).';
revoke execute on function public.classic_authors_keep_slug() from public;

create trigger classic_authors_keep_slug
  before insert or update of name, slug on public.classic_authors
  for each row execute function public.classic_authors_keep_slug();

/**
 * classic_authors_remember_old_slug: trigger after an author's address changed. The old address
 * is kept for a redirect; if the new address was one of this author's old ones, it is one again.
 */
create or replace function public.classic_authors_remember_old_slug()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.classic_author_old_slugs (slug, author_id) values (old.slug, new.id)
  on conflict (slug) do update set author_id = excluded.author_id;
  delete from public.classic_author_old_slugs where classic_author_old_slugs.slug = new.slug;
  return null;
end;
$$;
comment on function public.classic_authors_remember_old_slug() is
  'Trigger: keeps a classic author''s earlier address so old links redirect (AUTHOR-1a).';
revoke execute on function public.classic_authors_remember_old_slug() from public;

-- Not "after update of slug": a rename changes the slug in the trigger above, which a column
-- trigger wouldn't see.
create trigger classic_authors_remember_old_slug
  after update on public.classic_authors
  for each row when (old.slug is not null and old.slug is distinct from new.slug)
  execute function public.classic_authors_remember_old_slug();

-- Step: a plain index on the address before the backfill. Every author's address is checked
-- against every address given so far (classic_author_slug_taken()); without an index each check
-- read the whole table, so the backfill slowed with every author and hit the hosted database's
-- statement timeout (AUTHOR-1a-FIX, 19 Dec 2026: the staging deploy stopped here). The unique
-- key added below replaces it, so it is dropped again at the end of this section.
create index classic_authors_slug_backfill_idx on public.classic_authors (slug);

-- Step: every author already listed gets an address, oldest first, so the earlier of two people
-- with one name keeps the plain one.
do $backfill$
declare
  author record;
begin
  for author in select id, name, died_year from public.classic_authors order by created_at, name loop
    update public.classic_authors
    set slug = public.classic_author_free_slug(author.name, author.died_year, author.id)
    where classic_authors.id = author.id;
  end loop;
end;
$backfill$;

-- The names in the library that stand for a tradition or several people rather than one person
-- (the classics loader's lyricist and scripture rows). Staff can change it either way.
update public.classic_authors set is_collection = true
where name ~* '^(unknown|various|traditional|anonymous|anon\.|folk|necunoscut|anonim|diverși|popular)\M'
   or name ~* '\mscripture\M';

alter table public.classic_authors alter column slug set not null;
alter table public.classic_authors add constraint classic_authors_slug_key unique (slug);
-- The backfill's index has done its job: the unique key's own index serves every lookup now.
drop index public.classic_authors_slug_backfill_idx;

/* ---------- 4. Changing an author's page: one function for staff and the loader ---------- */

/**
 * classic_author_editable_fields: the fields of an author page staff and the loader may set.
 * The year of death stays with the loader's fixes (fix_classic_author), because it decides where
 * a work is free to read.
 */
create or replace function public.classic_author_editable_fields()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['name', 'slug', 'birth_year', 'pronoun', 'is_collection', 'lede_views', 'hook_views',
    'bio_views', 'fun_fact_views', 'source_links', 'wikidata_id', 'portrait_path', 'portrait_credit',
    'portrait_licence', 'portrait_source_url', 'best_story_id'];
$$;
comment on function public.classic_author_editable_fields() is
  'Internal: the classic author fields Staff › Classics and the loader may set (AUTHOR-1a).';
revoke execute on function public.classic_author_editable_fields() from public;

/**
 * apply_classic_author_changes: sets some fields of an author page.
 * Input: target_author_id; changes ({"bio_views": {...}, "birth_year": 1837, …}; JSON null clears
 *   a field); from_staff (true: staff's own change, which is then remembered as staff's; false:
 *   the loader, which skips every field staff changed).
 * Returns: {"fields": [...], "before": {...}, "after": {...}} for the fields it actually set.
 * Errors: no_data_found for an unknown author; invalid_parameter_value for a field that can't be
 *   set; check_violation for an address in use or a "Start with" work by someone else; the
 *   table's checks refuse anything out of shape (a portrait for a living author, a long bio).
 * Where it fits: admin_update_classic_author() and fill_classic_author_details().
 */
create or replace function public.apply_classic_author_changes(
  target_author_id uuid, changes jsonb, from_staff boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  before_row public.classic_authors;
  after_row public.classic_authors;
  fields text[];
  wanted jsonb;
begin
  -- Step 1: the author, locked, and only fields that can be set.
  select * into before_row from public.classic_authors
  where classic_authors.id = target_author_id for update;
  if not found then
    raise exception 'No such author.' using errcode = 'no_data_found';
  end if;
  if jsonb_typeof(changes) is distinct from 'object' or exists (
      select 1 from jsonb_object_keys(changes) as field
      where field <> all (public.classic_author_editable_fields())) then
    raise exception 'One of those fields can''t be changed here.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 2: the loader leaves alone every field staff changed.
  fields := array(select field from jsonb_object_keys(changes) as field
                  where from_staff or field <> all (before_row.staff_edited_fields) order by field);
  wanted := (select coalesce(jsonb_object_agg(field, changes -> field), '{}'::jsonb)
             from unnest(fields) as field);
  -- Step 3: tidy the name like admin_add_classic_author() does; check the address and the pick.
  if wanted ? 'name' then
    wanted := jsonb_set(wanted, '{name}', to_jsonb(public.normalise_romanian_letters(
      regexp_replace(btrim(coalesce(wanted ->> 'name', '')), '\s+', ' ', 'g'))));
  end if;
  if wanted ? 'slug' and public.classic_author_slug_taken(wanted ->> 'slug', target_author_id) then
    raise exception 'Another author uses that address.' using errcode = 'check_violation', hint = 'slug_taken';
  end if;
  if wanted ->> 'best_story_id' is not null and not exists (
      select 1 from public.stories
      where stories.id = (wanted ->> 'best_story_id')::uuid and stories.classic_author_id = target_author_id
        and stories.deleted_at is null) then
    raise exception 'That work isn''t by this author.' using errcode = 'check_violation', hint = 'not_this_author';
  end if;
  -- Step 4: the new values over the old ones; the table's checks refuse anything out of shape.
  after_row := jsonb_populate_record(before_row, wanted);
  update public.classic_authors set
    name = after_row.name, slug = after_row.slug, birth_year = after_row.birth_year,
    pronoun = after_row.pronoun, is_collection = after_row.is_collection,
    lede_views = coalesce(after_row.lede_views, '{}'::jsonb),
    hook_views = coalesce(after_row.hook_views, '{}'::jsonb),
    bio_views = coalesce(after_row.bio_views, '{}'::jsonb),
    fun_fact_views = coalesce(after_row.fun_fact_views, '{}'::jsonb),
    source_links = coalesce(after_row.source_links, '[]'::jsonb),
    wikidata_id = after_row.wikidata_id, portrait_path = after_row.portrait_path,
    portrait_credit = after_row.portrait_credit, portrait_licence = after_row.portrait_licence,
    portrait_source_url = after_row.portrait_source_url, best_story_id = after_row.best_story_id,
    staff_edited_fields = case when from_staff
      then array(select distinct field from unnest(before_row.staff_edited_fields || fields) as field order by field)
      else before_row.staff_edited_fields end
  where classic_authors.id = target_author_id
  returning * into after_row;
  -- Step 5: what changed, for the audit log and the caller.
  return jsonb_build_object('fields', to_jsonb(fields),
    'before', (select coalesce(jsonb_object_agg(field, to_jsonb(before_row) -> field), '{}'::jsonb) from unnest(fields) as field),
    'after', (select coalesce(jsonb_object_agg(field, to_jsonb(after_row) -> field), '{}'::jsonb) from unnest(fields) as field));
end;
$$;
comment on function public.apply_classic_author_changes(uuid, jsonb, boolean) is
  'Internal: sets fields of a classic author page; the loader skips fields staff changed (AUTHOR-1a).';
revoke execute on function public.apply_classic_author_changes(uuid, jsonb, boolean) from public;

/**
 * admin_update_classic_author: staff change an author's page in Staff › Classics.
 * Input: target_author_id; changes (see apply_classic_author_changes()); reason_given (why, for
 *   the audit log; required).
 * Returns: the fields set, with their values before and after.
 * Errors: insufficient_privilege for anyone without Classics (owner and admin); invalid_parameter_value
 *   without a reason; the errors of apply_classic_author_changes().
 * Where it fits: the author form in Staff › Classics (AUTHOR-1b). Each field staff set is then
 *   theirs: the loader no longer fills it (Robert's rule via the coordinator, 18 Dec 2026).
 */
create or replace function public.admin_update_classic_author(
  target_author_id uuid, changes jsonb, reason_given text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  outcome jsonb;
begin
  -- Step 1: Classics staff only, with a reason (architecture 1.8.1: every staff change says why).
  perform public.require_classics_staff();
  if char_length(btrim(coalesce(reason_given, ''))) not between 1 and 500 then
    raise exception 'Say why, in at most 500 characters.' using errcode = 'invalid_parameter_value', hint = 'reason_needed';
  end if;
  -- Step 2: the change and its audit row, in one transaction.
  outcome := public.apply_classic_author_changes(target_author_id, changes, true);
  perform public.log_staff_action('classics.author_updated', 'classic_authors', target_author_id::text,
    null, btrim(reason_given), outcome -> 'before', outcome -> 'after');
  return outcome;
end;
$$;
comment on function public.admin_update_classic_author(uuid, jsonb, text) is
  'Staff change a classic author''s page; owner and admin only; logged; the loader then leaves those fields alone (AUTHOR-1a).';
revoke execute on function public.admin_update_classic_author(uuid, jsonb, text) from public, anon;
grant execute on function public.admin_update_classic_author(uuid, jsonb, text) to authenticated;

/**
 * admin_classic_author_details: everything on one author's page, for the staff form.
 * Input: target_author_id. Returns: the author row as JSON with works_count (every work, hidden
 *   ones included); null for an unknown author.
 * Errors: insufficient_privilege for anyone without Classics.
 */
create or replace function public.admin_classic_author_details(target_author_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_classics_staff();
  return (
    select to_jsonb(classic_authors) || jsonb_build_object('works_count', (
      select count(*) from public.stories
      where stories.classic_author_id = classic_authors.id and stories.deleted_at is null
        and stories.edition_of_story_id is null))
    from public.classic_authors where classic_authors.id = target_author_id);
end;
$$;
comment on function public.admin_classic_author_details(uuid) is
  'Staff read one classic author''s page fields for the edit form; owner and admin only (AUTHOR-1a).';
revoke execute on function public.admin_classic_author_details(uuid) from public, anon;
grant execute on function public.admin_classic_author_details(uuid) to authenticated;

/**
 * fill_classic_author_details: the classics loader fills an author's page.
 * Input: author_name (as in the pack); details (the same fields as admin_update_classic_author()).
 * Returns: a line for the loader's report ("Ion Creangă: set bio_views, lede_views; kept staff's
 *   fun_fact_views").
 * Errors: as apply_classic_author_changes(). No client role may run it: the loader runs as the
 *   database owner (scripts/classics/load-classic.sql).
 */
create or replace function public.fill_classic_author_details(author_name text, details jsonb)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  author public.classic_authors;
  outcome jsonb;
  kept text[];
begin
  select * into author from public.classic_authors where classic_authors.name = btrim(author_name);
  if not found then
    return btrim(author_name) || ': no such author, nothing filled';
  end if;
  outcome := public.apply_classic_author_changes(author.id, details, false);
  kept := array(select field from jsonb_object_keys(details) as field
                where field = any (author.staff_edited_fields) order by field);
  return author.name || ': set ' || coalesce(nullif(array_to_string(array(
      select jsonb_array_elements_text(outcome -> 'fields')), ', '), ''), 'nothing')
    || case when cardinality(kept) > 0 then '; kept staff''s ' || array_to_string(kept, ', ') else '' end;
end;
$$;
comment on function public.fill_classic_author_details(text, jsonb) is
  'Loader only: fills a classic author''s page fields, never one staff changed (AUTHOR-1a).';
revoke execute on function public.fill_classic_author_details(text, jsonb) from public, anon, authenticated;

/**
 * classic_author_merged: keeps a merged author's addresses. Call it before the loader deletes an
 * author merged into another (fix_classic_author's merge_into), so old links redirect to the
 * author they were merged into.
 * Input: merged_author_id (about to be deleted), into_author_id.
 */
create or replace function public.classic_author_merged(merged_author_id uuid, into_author_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.classic_author_old_slugs set author_id = into_author_id
  where classic_author_old_slugs.author_id = merged_author_id;
  insert into public.classic_author_old_slugs (slug, author_id)
  select classic_authors.slug, into_author_id from public.classic_authors
  where classic_authors.id = merged_author_id
  on conflict (slug) do update set author_id = excluded.author_id;
end;
$$;
comment on function public.classic_author_merged(uuid, uuid) is
  'Loader only: a merged author''s addresses redirect to the author it was merged into (AUTHOR-1a).';
revoke execute on function public.classic_author_merged(uuid, uuid) from public, anon, authenticated;

/* ---------- 5. One author's works as a story list ---------- */

/**
 * is_story_list_kind: the lists browse_stories() accepts; AUTHOR-1a adds "classic_author".
 */
create or replace function public.is_story_list_kind(list_kind text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select list_kind in ('updated', 'new', 'popular', 'rising', 'completed', 'category', 'tag',
    'following', 'writer', 'search', 'classics', 'library', 'picked', 'reader_library', 'shared', 'reading_list',
    'trending', 'classic_author');
$$;
comment on function public.is_story_list_kind(text) is
  'Internal: the story lists browse_stories() accepts (S1-E5-06, GAPS-6, AUDIT-2, AUTHOR-1a).';

/**
 * list_default_sort: a list's own order; an author's works read A to Z (board A20).
 */
create or replace function public.list_default_sort(list_kind text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case list_kind
    when 'new' then 'newest'
    when 'updated' then 'updated'
    when 'following' then 'updated'
    when 'library' then 'updated'
    when 'reading_list' then 'updated'
    when 'search' then 'relevance'
    when 'shared' then 'shared'
    when 'classic_author' then 'title_az'
    else 'popular'
  end;
$$;
comment on function public.list_default_sort(text) is
  'Internal: a list''s own order (S1-E5-02, S1-E5-03, GAPS-6, AUTHOR-1a).';

/**
 * classic_work_kind_group: which group of an author page a work is in: an anthem (any kind of
 * anthem, ANTHEM-FLAGS-1) or its kind. Read from the first edition's classic_works row.
 * Input: work_story_id (the first edition). Returns: novel, short_story, fairy_tale, poem, play,
 *   essay or anthem; null for a story that isn't a classic.
 */
create or replace function public.classic_work_kind_group(work_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case when works.anthem_kind is not null then 'anthem' else works.kind::text end
  from public.classic_works as works where works.story_id = work_story_id;
$$;
comment on function public.classic_work_kind_group(uuid) is
  'Internal: the group of an author page a classic belongs in: its kind, or anthem (AUTHOR-1a).';
revoke execute on function public.classic_work_kind_group(uuid) from public;

/**
 * list_holds_story: does a story belong to a list, before the reader's rules. AUTHOR-1a adds
 * "classic_author": its key is the author's ID, with ":<group>" for the Kind filter
 * ("<author id>:poem"); an unreadable key holds nothing.
 */
create or replace function public.list_holds_story(target public.stories, list_kind text, list_key text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case list_kind
    when 'updated' then true
    when 'new' then true
    when 'popular' then true
    when 'rising' then (
      select min(earlier.first_published_at) from public.stories as earlier
      where earlier.user_id = target.user_id and earlier.deleted_at is null
    ) >= now() - make_interval(days => coalesce(public.setting_value('rising_writer_days') #>> '{}', '90')::integer)
    when 'completed' then target.completion_status = 'completed'
    -- AUDIT-2: Trending holds only stories the hourly job scored above 0, so a story nobody has
    -- read is never "trending".
    when 'trending' then exists (
      select 1 from public.story_scores
      where story_scores.story_id = target.id and story_scores.score > 0)
    when 'category' then exists (
      select 1 from public.categories where categories.id = target.category_id and categories.slug = list_key)
    -- CMS-1e: the tag a name stands for in any language ("fantezie" is Fantasy), approved only.
    when 'tag' then exists (
      select 1 from public.story_tags
      where story_tags.story_id = target.id and story_tags.tag_id = public.tag_for_name(list_key))
    when 'following' then exists (
      select 1 from public.follows_users
      where follows_users.user_id = (select auth.uid()) and follows_users.followed_user_id = target.user_id)
    when 'writer' then target.user_id = (select profile.id from public.profile_for_handle(list_key) as profile)
    -- S1-E5-04: the stories that answer the search term.
    when 'search' then public.story_matches_search(target, list_key)
    -- S1-E5-06: the public-domain classics.
    when 'classics' then target.classic_author_id is not null
    -- AUTHOR-1a: one author's works, and with ":<group>" one group of them (board A20's Kind filter).
    when 'classic_author' then coalesce(
      list_key ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(:[a-z_]+)?$'
      and target.classic_author_id = split_part(list_key, ':', 1)::uuid
      and (split_part(list_key, ':', 2) = ''
           or public.classic_work_kind_group(coalesce(target.edition_of_story_id, target.id))
              = split_part(list_key, ':', 2)), false)
    -- S1-E4-03: one shelf of the caller's own library.
    when 'library' then exists (
      select 1 from public.library_entries
      where library_entries.user_id = (select auth.uid()) and library_entries.story_id = target.id
        and library_entries.shelf::text = list_key)
    -- S1-E2-06: the caller's own likes.
    when 'picked' then exists (
      select 1 from public.reading_preferences
      where reading_preferences.user_id = (select auth.uid())
        and ((reading_preferences.preference_kind = 'read' and reading_preferences.category_id = target.category_id)
          or (reading_preferences.preference_kind = 'topic' and exists (
            select 1 from public.story_tags
            where story_tags.story_id = target.id and story_tags.tag_id = reading_preferences.tag_id))))
    -- S1-E13-01: someone's library, by their username, when they let the caller see it.
    when 'reader_library' then exists (
      select 1 from public.profile_for_handle(list_key) as owner
      join public.library_entries on library_entries.user_id = owner.id
      where library_entries.story_id = target.id
        and public.library_is_open_to(owner, (select auth.uid())))
    -- IDEAS-1e: shared at least once in the last 7 days.
    when 'shared' then public.story_shares_this_week(target.id) > 0
    -- GAPS-6: one reading list, by its ID, when the caller may see the list (their own, or a
    -- public one that moderators haven't taken away and whose owner isn't blocked either way).
    when 'reading_list' then exists (
      select 1 from public.reading_list_stories as entries
      join public.reading_lists on reading_lists.id = entries.list_id
      where entries.story_id = target.id
        and reading_lists.id::text = list_key
        and public.reading_list_is_visible(reading_lists))
    else false
  end;
$$;
comment on function public.list_holds_story(public.stories, text, text) is
  'Internal: does a story belong to a list, before the reader''s rules (S1-E5-01, GAPS-6, AUDIT-2, AUTHOR-1a).';

/* ---------- 6. What the page shows a reader ---------- */

/**
 * classic_author_line: one of an author's per-language lines in the page's language, else in
 * English, else null.
 */
create or replace function public.classic_author_line(views jsonb, page_language text)
returns text
language sql
immutable
set search_path = ''
as $$
  select coalesce(views ->> page_language, views ->> 'en');
$$;
comment on function public.classic_author_line(jsonb, text) is
  'Internal: an author page line in the page''s language, falling back to English (AUTHOR-1a).';
revoke execute on function public.classic_author_line(jsonb, text) from public;

/**
 * classic_author_page: an author page as this reader sees it.
 * Input: author_slug (from /authors/<slug>); page_language (the interface language, for the
 *   staff-written lines; English when a line has no text in it).
 * Returns: null when there is no such author or this reader may open none of the works (a 404:
 *   rating, blocks and the countries a work is hidden in all count, COUNTRY-1);
 *   {"moved_to": "<slug>"} for an old address (a 301); otherwise {slug, name, is_collection,
 *   birth_year, died_year, pronoun, lede, hook, bio, fun_fact, source_links, wikidata_id,
 *   portrait {path, credit, licence, source_url} or null, works_count, kinds [{kind, count}],
 *   languages [{code, count}] (the languages the works were written in), in_english (works with
 *   an English edition), best (the "Start with" card), updated_at}. A collection shows no years,
 *   portrait, bio or fun fact (board A20); a portrait only once its picture check passed (CLAUDE.md
 *   rule 19), and only for an author who died.
 * Where it fits: the author page and its head (AUTHOR-1b); the works list itself is
 *   browse_stories('classic_author', '<author id>[:<group>]').
 */
create or replace function public.classic_author_page(author_slug text, page_language text default 'en')
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  author public.classic_authors;
  moved_to text;
  shown_ids uuid[];
  best_id uuid;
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
  -- Step 2: the works this reader may open, one edition each (listed_stories() applies every rule).
  shown_ids := array(select listed.id
                     from public.listed_stories('classic_author', author.id::text, null, null, null) as listed);
  if cardinality(shown_ids) = 0 then
    return null;
  end if;
  -- Step 3: "Start with": staff's pick when this reader may open it, else the most read work.
  select shown.id into best_id
  from public.stories as shown
  where shown.id = any (shown_ids)
  order by (author.best_story_id in (shown.id, shown.edition_of_story_id)) is true desc,
           public.story_read_total(shown.id) desc, shown.title
  limit 1;
  -- Step 4: the page.
  return jsonb_build_object(
    'slug', author.slug,
    'name', author.name,
    'is_collection', author.is_collection,
    'birth_year', case when not author.is_collection then author.birth_year end,
    'died_year', case when not author.is_collection then author.died_year end,
    'pronoun', author.pronoun,
    'lede', public.classic_author_line(author.lede_views, page_language),
    'hook', public.classic_author_line(author.hook_views, page_language),
    'bio', case when not author.is_collection then public.classic_author_line(author.bio_views, page_language) end,
    'fun_fact', case when not author.is_collection then public.classic_author_line(author.fun_fact_views, page_language) end,
    'source_links', author.source_links,
    'wikidata_id', author.wikidata_id,
    'portrait', case
      when author.portrait_path is not null and not author.is_collection and author.died_year is not null
           and public.picture_is_visible('author-portraits', author.portrait_path)
      then jsonb_build_object('path', author.portrait_path, 'credit', author.portrait_credit,
             'licence', author.portrait_licence, 'source_url', author.portrait_source_url) end,
    'works_count', cardinality(shown_ids),
    'kinds', (
      select coalesce(jsonb_agg(jsonb_build_object('kind', groups.kind_group, 'count', groups.total)
                                order by array_position(
                                  array['novel', 'short_story', 'fairy_tale', 'poem', 'play', 'essay', 'anthem'],
                                  groups.kind_group)), '[]'::jsonb)
      from (select public.classic_work_kind_group(coalesce(shown.edition_of_story_id, shown.id)) as kind_group,
                   count(*) as total
            from public.stories as shown where shown.id = any (shown_ids)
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
comment on function public.classic_author_page(text, text) is
  'An author page as this reader sees it; null when none of the works is open to them, {moved_to} for an old address (AUTHOR-1a).';
revoke execute on function public.classic_author_page(text, text) from public;
grant execute on function public.classic_author_page(text, text) to anon, authenticated;

/**
 * story_classic_author: a classic's real author; AUTHOR-1a adds the author page's slug and
 * is_collection, so the name links to the page wherever it shows (story page, reader, cards).
 */
create or replace function public.story_classic_author(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('name', classic_authors.name, 'died_year', classic_authors.died_year,
    'slug', classic_authors.slug, 'is_collection', classic_authors.is_collection,
    'source_title', works.source_title, 'source_url', works.source_url,
    'translator_name', works.translator_name,
    'first_published_year', stories.first_published_year,
    -- ANTHEM-FLAGS-1: only an official national anthem carries its flag.
    'anthem_kind', works.anthem_kind,
    'anthem_flag', case when works.anthem_kind = 'national_official' then works.flag_country end,
    -- ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC, boards B09, B21, B24): the author card's
    -- "N classics in the library": this author's published works, one indexed count.
    'classics_count', (select count(*) from public.stories as same_author
      where same_author.classic_author_id = stories.classic_author_id
        and same_author.deleted_at is null and same_author.first_published_at is not null))
  from public.stories
  join public.classic_authors on classic_authors.id = stories.classic_author_id
  left join public.classic_works as works on works.story_id = stories.id
  where stories.id = target_story_id;
$$;
comment on function public.story_classic_author(uuid) is
  'Internal: a classic''s real author {name, died_year, slug, is_collection, source, first_published_year, anthem_kind, anthem_flag, classics_count}, or null (S1-E5-06; ANTHEM-FLAGS-1; AUTHOR-1a).';
