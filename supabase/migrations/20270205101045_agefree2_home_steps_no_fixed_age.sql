/*
 * AGEFREE-2: the new home page's "Join free" step names no fixed joining age.
 *
 * Why: AGEFREE-1 (…100955, on main) took "from 13" and "no card" out of the website's live copy,
 * because the minimum age differs by country (Robert, 10 Dec 2026, 10:41 UTC: public copy never
 * names a minimum age). Bringing main into newlook runs AGEFREE-1 before NEWLOOK-3b (…101002),
 * which seeds the new home page with "18 or over for now, from 13 once the age check is ready."
 * in its first step. HEADLINE-1 (…101044) already replaced the note under the buttons; this
 * migration replaces the step's words, so supabase/tests/database/465-no-fixed-joining-age.test.sql
 * finds no fixed age in live copy.
 *
 * What it changes: the body of the first item of `steps` in the seeded home page versions
 * (content_kind 'home_page', entry_key 'home', user_id null), English and Romanian, only while
 * the seeded words are still there. A version staff edited keeps their words; running it twice
 * changes nothing.
 * Who reads it: website_content('home_page', …) through cms_live_versions(); the landing's
 * "Start in 3 steps" section (board A01).
 */

-- English: the first step keeps how to join and says the age depends on the country.
update public.cms_versions
set content = jsonb_set(content, '{steps,items,0,body}',
  to_jsonb('With Google, Apple or an email address. The minimum age differs by country.'::text))
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'en'
  and user_id is null
  and content #>> '{steps,items,0,body}'
    = 'With Google, Apple or an email address. 18 or over for now, from 13 once the age check is ready.';

-- Romanian: the same, with ș and ț (comma below).
update public.cms_versions
set content = jsonb_set(content, '{steps,items,0,body}',
  to_jsonb('Cu Google, Apple sau o adresă de email. Vârsta minimă diferă de la o țară la alta.'::text))
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'ro'
  and user_id is null
  and content #>> '{steps,items,0,body}'
    = 'Cu Google, Apple sau o adresă de email. Deocamdată de la 18 ani, de la 13 ani când verificarea vârstei e gata.';
