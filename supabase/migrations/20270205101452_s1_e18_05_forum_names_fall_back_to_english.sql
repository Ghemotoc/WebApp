/**
 * S1-E18-05: a reader whose language has no name for a forum reads the English name.
 *
 * Why: with two languages the fallback was Romanian. With Swedish and more languages open, a
 * Swedish reader would see Romanian forum names. Every other text of the site falls back to
 * English, so forums do the same now. Romanian readers see no change.
 *
 * What changes: two functions, forum_name_in() and forum_posting_rules(). Only the order of the
 * fallback changes: the wanted language, English, Romanian, then any.
 * Who calls them: forum_index(), forum_new_for_you() and the forum pages; the reply box.
 * Test: supabase/tests/database/221-forum-categories.test.sql and
 * 435-forum-posting-hint-word-limit.test.sql.
 */

/**
 * public.forum_name_in: a forum's name and description in a language.
 * Inputs: the forum and the reader's language.
 * Returns one row: the wanted language, else English, else Romanian, else any. No row when the
 * forum has no name at all. Raises nothing.
 */
create or replace function public.forum_name_in(target_forum_id uuid, wanted_language text)
returns table (name text, description text)
language sql
stable
set search_path = ''
as $$
  select forum_names.name, forum_names.description
  from public.forum_names
  where forum_names.forum_id = target_forum_id
  order by (forum_names.language_code = wanted_language) desc,
    (forum_names.language_code = 'en') desc, (forum_names.language_code = 'ro') desc,
    forum_names.language_code
  limit 1;
$$;
comment on function public.forum_name_in(uuid, text) is
  'A forum''s name and description in a language, else English, else Romanian, else any (FORUMS-1a, S1-E18-05).';

/**
 * public.forum_posting_rules: the hint above the reply box and the forum's word limit.
 * Inputs: the forum's address and the reader's language.
 * Returns {hint, word_limit}; the hint falls back like the name above and is empty when no language
 * has one. Null when no such public forum exists. Raises nothing.
 * Security definer, as before: it reads only what every visitor may read.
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
        (forum_names.language_code = 'en') desc, (forum_names.language_code = 'ro') desc,
        forum_names.language_code
      limit 1), ''),
    'word_limit', forums.post_word_limit)
  from public.forums
  where forums.slug = forum_posting_rules.forum_slug
    and forums.deleted_at is null and forums.space_id is null;
$$;
