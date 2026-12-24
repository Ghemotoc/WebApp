/*
 * Migration: the Romanian button under the home page's small editor says what it keeps
 * (story S1-E11-103).
 *
 * Why: "Păstrează: cont gratuit" doesn't say what is kept. The new words name the text, as the
 * Write page's button does ("Păstrează textul: înscrie-te gratuit", S1-E11-93). They are shorter
 * than that one, because this button holds 30 characters at most (cms_landing_parts_problems()).
 * What it does: changes only this button on the live Romanian home page. A seeded version (no
 *   staff author) is changed where it stands, as the earlier copy migrations did; a version that
 *   staff published stays in the page's history and a new one goes on top.
 * What stays: a button that staff worded themselves. Running the file twice changes nothing the
 *   second time.
 * What reads the result: website_content() for the home page (WebsiteHomePage).
 * Tested in: supabase/tests/database/684-home-editor-button.test.sql.
 */
do $$
declare
  live_row public.cms_versions;
  new_content jsonb;
begin
  for live_row in
    select * from public.cms_live_versions('home_page') as live
    where live.language_code = 'ro'
      and live.content #>> '{storyParts,write,button}' = 'Păstrează: cont gratuit'
  loop
    new_content := jsonb_set(live_row.content, '{storyParts,write,button}',
      '"Păstrează textul: cont gratuit"');
    if live_row.user_id is null then
      update public.cms_versions set content = new_content where id = live_row.id;
    else
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (live_row.content_kind, live_row.entry_key, live_row.market_code,
        live_row.language_code, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$$;
