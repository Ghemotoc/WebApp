/*
 * The word check of a username or pen name answers faster (2 January 2027).
 *
 * Before: the name was folded again for each word of the lists, which took about 0.8 seconds for one
 * name. Now it is folded once. The answers stay the same.
 * Who calls it: name_word_check(), through check_handle() and check_pen_name().
 * Tested in: supabase/tests/database/025-usernames.test.sql (the same answers) and
 * 621-safety-for-each-language.test.sql.
 */
create or replace function public.name_has_listed_word(name text) returns boolean
language sql stable security definer set search_path = '' as $$
  -- "materialized" keeps Postgres from working the words out again for every row of the list.
  with forms as materialized (select public.name_matching_words(name) as words)
  select exists (
    select 1
    from public.username_word_lists as listed, forms
    where listed.folded_word <> ''
      and (
        listed.folded_word = any (forms.words)
        or (listed.match_rule = 'anywhere' and char_length(listed.folded_word) >= 4
            and strpos(forms.words[1], listed.folded_word) > 0)
      )
  );
$$;
