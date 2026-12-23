/*
 * Migration: step 3 on the Romanian home page is written correctly (goes out with S1-E5-18; asked
 * for by the language review on 23 Dec 2026).
 *
 * Why: step 3 is called "Citește sau scrie primul capitol" (Read or write the first chapter), and
 * "capitol" takes "unul", not "una". The line said "Citește una sau începe una."
 * What changes: that one line, in every live Romanian version of the home page that still has the
 * old words. A line staff wrote themselves stays as it is, and so does every other field.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the home
 * page, through the published website content.
 * Guarded by supabase/tests/database/505-headline1-home-v57.test.sql.
 */
do $$
declare
  line_path constant text[] := array['steps', 'items', '2', 'body'];
  old_words constant text := 'Citește una sau începe una. Publici când e gata.';
  new_words constant text := 'Citește unul sau începe unul. Publici când e gata.';
  live_row public.cms_versions;
  new_content jsonb;
begin
  for live_row in
    select * from public.cms_live_versions('home_page') as live
    where live.entry_key = 'home'
      and live.language_code = 'ro'
      and live.content #>> line_path = old_words
  loop
    new_content := jsonb_set(live_row.content, line_path, to_jsonb(new_words));
    if live_row.user_id is null then
      -- A seeded version (no staff author) is changed where it stands, as earlier copy migrations
      -- did (LANDING-FIX-1a), so the page keeps one seeded version per language.
      update public.cms_versions set content = new_content where id = live_row.id;
    else
      -- A version staff published stays in its history, and the corrected one goes live on top.
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (live_row.content_kind, live_row.entry_key, live_row.market_code,
        live_row.language_code, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$$;
