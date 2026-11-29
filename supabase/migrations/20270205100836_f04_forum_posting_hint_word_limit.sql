/*
 * F04: a posting hint for each forum and a word limit for a forum's posts (board F04-NewThread,
 * user story 7.4; a parked follow-up of the design books bundle, Robert: "all of them").
 *
 * The board draws, under "First post": "In First chapters, post up to 2,000 words at a time and
 * say what kind of feedback you want." That line belongs to the forum, so:
 * - forum_names.posting_hint: one hint per forum and language, at most 200 characters, empty by
 *   default; staff write it beside the forum's name and description (admin_save_forum's names
 *   JSON gains "posting_hint").
 * - forums.post_word_limit: the most words one post in the forum may have; null means no limit
 *   beyond the 20,000 characters every post has. First chapters gets 2,000, as the board says.
 * - forum_posts_keep_word_limit: a trigger that refuses a longer post however it is written (a
 *   new thread, a reply or an edit), with the hint "body:too_many_words".
 * - forum_posting_rules(): the hint in the reader's language and the limit, for the New thread
 *   page; anyone may call it, signed out included, like forum_index().
 * Who calls it: NewThreadPage (through useForumPostingRules) and the staff forum form.
 */

-- Step 1: the two columns, with the rules the tables keep.
alter table public.forum_names
  add column posting_hint text not null default '';
alter table public.forum_names
  add constraint forum_names_posting_hint_length check (char_length(posting_hint) <= 200);
comment on column public.forum_names.posting_hint is
  'What to know before posting in this forum, shown under "First post" on New thread; at most 200 characters (F04).';

alter table public.forums
  add column post_word_limit integer;
alter table public.forums
  add constraint forums_post_word_limit_range check (post_word_limit is null or post_word_limit between 50 and 5000);
comment on column public.forums.post_word_limit is
  'The most words one post in this forum may have; null for no limit beyond 20,000 characters (F04).';

/*
 * forum_post_word_count: how many words a post has, the way a reader counts them: every run of
 * characters between spaces is one word, so Markdown marks on their own ("**") count too.
 * Input: the post's text. Returns: the number of words (0 for empty text).
 * Where it fits: forum_posts_keep_word_limit() below.
 */
create or replace function public.forum_post_word_count(post_text text)
returns integer
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_length(regexp_split_to_array(btrim(coalesce(post_text, '')), '\s+'), 1), 0)
    * (btrim(coalesce(post_text, '')) <> '')::integer;
$$;

comment on function public.forum_post_word_count(text) is
  'Internal: the words in a forum post, counted between spaces (F04).';

revoke execute on function public.forum_post_word_count(text) from public, anon, authenticated;

/*
 * forum_posts_keep_word_limit: refuses a post with more words than its forum takes.
 * Runs before a post is added or its text changes. Raises check_violation with the hint
 * "body:too_many_words", which the app shows under the editor. A post in a forum without a limit,
 * and a post being deleted (its text emptied), pass.
 * Where it fits: every write of forum_posts (start_forum_thread, reply_to_forum_thread, edits).
 */
create or replace function public.forum_posts_keep_word_limit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  word_limit integer;
begin
  -- Step 1: the forum's limit, through the post's thread.
  select forums.post_word_limit into word_limit
  from public.forum_threads
  join public.forums on forums.id = forum_threads.forum_id
  where forum_threads.id = new.thread_id;
  -- Step 2: no limit, or a deleted post: nothing to check.
  if word_limit is null or new.deleted_at is not null then
    return new;
  end if;
  -- Step 3: refuse a longer post, in words the editor can show.
  if public.forum_post_word_count(new.body) > word_limit then
    raise exception 'A post in this forum is at most % words.', word_limit
      using errcode = 'check_violation', hint = 'body:too_many_words';
  end if;
  return new;
end;
$$;

comment on function public.forum_posts_keep_word_limit() is
  'Trigger: refuses a forum post with more words than its forum takes (F04).';

revoke execute on function public.forum_posts_keep_word_limit() from public, anon, authenticated;

create trigger forum_posts_keep_word_limit
  before insert or update of body on public.forum_posts
  for each row execute function public.forum_posts_keep_word_limit();

/*
 * forum_posting_rules: what the New thread page says under "First post" for one forum.
 * Inputs: the forum's address (slug) and the reader's interface language.
 * Returns: {"hint": the posting hint in that language, else Romanian, else any, else "";
 * "word_limit": the forum's limit or null}; null for a forum that isn't there, is deleted or
 * belongs to a space.
 * Where it fits: NewThreadPage → useForumPostingRules → this.
 */
create or replace function public.forum_posting_rules(forum_slug text, language_code text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'hint', coalesce((select forum_names.posting_hint from public.forum_names
      where forum_names.forum_id = forums.id and forum_names.posting_hint <> ''
      order by (forum_names.language_code = forum_posting_rules.language_code) desc,
        (forum_names.language_code = 'ro') desc, forum_names.language_code
      limit 1), ''),
    'word_limit', forums.post_word_limit)
  from public.forums
  where forums.slug = forum_posting_rules.forum_slug
    and forums.deleted_at is null and forums.space_id is null;
$$;

comment on function public.forum_posting_rules(text, text) is
  'A forum''s posting hint in one language and its word limit, for New thread (F04).';

revoke execute on function public.forum_posting_rules(text, text) from public;
grant execute on function public.forum_posting_rules(text, text) to anon, authenticated;

-- Step 2: staff write the hint beside the name and description.

/* write_forum_names: as in FORUMS-1a, plus the posting hint (F04). */
create or replace function public.write_forum_names(target_forum_id uuid, names jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.forum_names (forum_id, language_code, name, description, posting_hint)
  select target_forum_id, given.key,
    regexp_replace(btrim(given.value ->> 'name'), '\s+', ' ', 'g'),
    btrim(coalesce(given.value ->> 'description', '')),
    btrim(coalesce(given.value ->> 'posting_hint', ''))
  from jsonb_each(coalesce(names, '{}')) as given
  on conflict on constraint forum_names_one_per_language do update
    set name = excluded.name, description = excluded.description,
      posting_hint = excluded.posting_hint;
$$;

/* forum_name_problems: as in MARKETS-2a, plus a posting hint over 200 characters (F04). */
create or replace function public.forum_name_problems(names jsonb)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select array(
    select languages.code || ':empty' from public.languages
    where languages.is_interface and languages.status = 'open' and coalesce(btrim(names -> languages.code ->> 'name'), '') = ''
    union all
    select given.key || ':unknown_language' from jsonb_each(coalesce(names, '{}')) as given
    where not exists (select 1 from public.languages where languages.code = given.key)
    union all
    select given.key || ':too_long' from jsonb_each(coalesce(names, '{}')) as given
    where char_length(btrim(coalesce(given.value ->> 'name', ''))) > 80
    union all
    select given.key || ':description_too_long' from jsonb_each(coalesce(names, '{}')) as given
    where char_length(btrim(coalesce(given.value ->> 'description', ''))) > 200
    union all
    select given.key || ':hint_too_long' from jsonb_each(coalesce(names, '{}')) as given
    where char_length(btrim(coalesce(given.value ->> 'posting_hint', ''))) > 200
  );
$$;

/* forum_as_json: as in FORUMS-1a, plus the posting hint, so the audit log shows it changing (F04). */
create or replace function public.forum_as_json(target_forum_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select to_jsonb(forums) - 'created_at' - 'updated_at'
    || jsonb_build_object('names', coalesce((select jsonb_object_agg(forum_names.language_code,
        jsonb_build_object('name', forum_names.name, 'description', forum_names.description,
          'posting_hint', forum_names.posting_hint))
      from public.forum_names where forum_names.forum_id = forums.id), '{}'::jsonb))
  from public.forums where forums.id = target_forum_id;
$$;

/* admin_list_forums: as in MARKETS-2a, plus each language's posting hint (F04). */
create or replace function public.admin_list_forums()
returns table(id uuid, parent_id uuid, level smallint, slug text, "position" integer, is_pinned boolean,
  accent public.forum_accent, names jsonb, missing_languages text[])
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Only forum staff may see the list.
  perform public.require_forum_staff();
  -- Every live public forum, with its names per language and the interface languages it lacks.
  return query
  select forums.id, forums.parent_id, forums.level, forums.slug, forums.position, forums.is_pinned,
    forums.accent,
    coalesce((select jsonb_object_agg(forum_names.language_code,
        jsonb_build_object('name', forum_names.name, 'description', forum_names.description,
          'posting_hint', forum_names.posting_hint))
      from public.forum_names where forum_names.forum_id = forums.id), '{}'::jsonb),
    array(select languages.code from public.languages
      where languages.is_interface and languages.status = 'open' and not exists (
        select 1 from public.forum_names
        where forum_names.forum_id = forums.id and forum_names.language_code = languages.code)
      order by languages.code)
  from public.forums
  where forums.deleted_at is null and forums.space_id is null
  order by forums.level, forums.position, forums.slug;
end;
$$;

-- Step 3: First chapters as the board draws it: 2,000 words a post, and the hint in both
-- languages. Other forums keep no hint and no limit until staff add one.
update public.forums set post_word_limit = 2000 where slug = 'first-chapters';
update public.forum_names
set posting_hint = case forum_names.language_code
    when 'en' then 'In First chapters, post up to 2,000 words at a time and say what kind of feedback you want.'
    when 'ro' then 'În Primele capitole, postează cel mult 2.000 de cuvinte odată și spune ce fel de păreri vrei.'
    else forum_names.posting_hint
  end
where forum_names.forum_id = (select forums.id from public.forums where forums.slug = 'first-chapters');
