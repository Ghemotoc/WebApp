-- Local test of the S1-E5-40 merge into load-classic.sql (27 Dec 2026). Run against the local database only:
-- psql <local url> -q -f scripts/classics/tests/open-licence-load-test.sql ; everything is rolled back.
-- Until the local database has main's S1-E5-40 schema, step 0 adds the column, its three checks and
-- open_licence_name inside the transaction, as main's supabase/schema.sql has them.
-- Expected: 1 a new open-licence translation saves its license link, translator and rights (one row,
-- "ok"); 2 a public-domain book still saves no link; 3 rights open_licence with no link is refused.
\set ON_ERROR_STOP off
begin;
-- 0: main's schema for S1-E5-40, only if missing
do $$ begin
  if not exists (select 1 from information_schema.columns where table_schema = 'public'
                 and table_name = 'classic_works' and column_name = 'translation_licence_url') then
    execute $f$create or replace function public.open_licence_name(licence_url text) returns text
      language sql immutable set search_path to '' as $b$ select case
        when licence_url = 'https://creativecommons.org/publicdomain/zero/1.0/' then 'CC0 1.0'
        when licence_url ~ '^https://creativecommons\.org/licenses/(by|by-sa)/[1-4]\.[0-9]/([a-z]{2}/)?$' then
          rtrim('CC ' || upper(split_part(licence_url, '/', 5)) || ' ' || split_part(licence_url, '/', 6)
            || ' ' || upper(split_part(licence_url, '/', 7))) end $b$ $f$;
    alter table public.classic_works add column translation_licence_url text;
    alter table public.classic_works drop constraint classic_works_translation_rights_check;
    alter table public.classic_works add constraint classic_works_translation_rights_check check
      (translation_rights = any (array['public_domain', 'signed_licence', 'made_for_platform', 'open_licence']));
    alter table public.classic_works add constraint classic_works_open_licence_has_link check
      ((not (translation_rights is distinct from 'open_licence')) = (translation_licence_url is not null));
    alter table public.classic_works add constraint classic_works_open_licence_known check
      (translation_licence_url is null or public.open_licence_name(translation_licence_url) is not null);
    alter table public.classic_works add constraint classic_works_open_licence_names_translator check
      (translation_licence_url is null or translator_name is not null
       or translation_licence_url = 'https://creativecommons.org/publicdomain/zero/1.0/');
  end if;
end $$;
\i scripts/classics/load-classic.sql
-- 1: a new open-licence translation
savepoint a;
select pg_temp.load_classic($w49dc9a09${"title": "Test open licence translation zq", "author": "江木翼", "author_died": 1932, "language": "ja", "kind": "essay", "first_published": 1930, "source_title": "Wikisource, CC BY-SA 4.0; formatting adapted", "source_url": "https://pa.wikisource.org/w/index.php?oldid=1", "_cut_words": 7, "category": "nonfiction_essays", "rating": "all_ages", "blurb": "肥薩線の西国分停車場を国分停車場と改称する鉄道省の告示。", "original_language": "ru", "translator_name": "ਚਰਨ ਗਿੱਲ", "translator_died_year": null, "translation_rights": "open_licence", "translation_licence_url": "https://creativecommons.org/licenses/by-sa/4.0/", "chapter_total": 1, "chapters": [{"position": 1, "title": "肥薩線西國分停車場改稱", "body": "**◎鐡道省告示第二百四十號**\n\n昭和五年九月十五日ヨリ肥薩線西國分停車場ヲ「隼人」ト改稱ス\n\n昭和五年九月三日\n\n鐡道大臣 江木 翼"}]}$w49dc9a09$::jsonb);
select case when count(*) = 1 then 'ok' else 'FAIL' end as test_1, max(w.translator_name) as translator,
       max(w.translation_rights) as rights, max(w.translation_licence_url) as licence
from public.stories s join public.classic_works w on w.story_id = s.id where s.title = 'Test open licence translation zq';
rollback to savepoint a;
-- 2: the same book as public domain saves no link
savepoint b;
select pg_temp.load_classic($w49dc9a09${"title": "Test open licence translation zq", "author": "江木翼", "author_died": 1932, "language": "ja", "kind": "essay", "first_published": 1930, "source_title": "Wikisource, CC BY-SA 4.0; formatting adapted", "source_url": "https://pa.wikisource.org/w/index.php?oldid=1", "_cut_words": 7, "category": "nonfiction_essays", "rating": "all_ages", "blurb": "肥薩線の西国分停車場を国分停車場と改称する鉄道省の告示。", "original_language": "ru", "translator_name": "ਚਰਨ ਗਿੱਲ", "translator_died_year": null, "translation_rights": "public_domain", "chapter_total": 1, "chapters": [{"position": 1, "title": "肥薩線西國分停車場改稱", "body": "**◎鐡道省告示第二百四十號**\n\n昭和五年九月十五日ヨリ肥薩線西國分停車場ヲ「隼人」ト改稱ス\n\n昭和五年九月三日\n\n鐡道大臣 江木 翼"}]}$w49dc9a09$::jsonb);
select case when count(*) = 1 and bool_and(w.translation_licence_url is null) then 'ok' else 'FAIL' end as test_2
from public.stories s join public.classic_works w on w.story_id = s.id where s.title = 'Test open licence translation zq';
rollback to savepoint b;
-- 3: open_licence with no link is refused by the table's check: the expected result is the error "violates check constraint classic_works_open_licence_has_link"
savepoint c;
select pg_temp.load_classic($w49dc9a09${"title": "Test open licence translation zq", "author": "江木翼", "author_died": 1932, "language": "ja", "kind": "essay", "first_published": 1930, "source_title": "Wikisource, CC BY-SA 4.0; formatting adapted", "source_url": "https://pa.wikisource.org/w/index.php?oldid=1", "_cut_words": 7, "category": "nonfiction_essays", "rating": "all_ages", "blurb": "肥薩線の西国分停車場を国分停車場と改称する鉄道省の告示。", "original_language": "ru", "translator_name": "ਚਰਨ ਗਿੱਲ", "translator_died_year": null, "translation_rights": "open_licence", "chapter_total": 1, "chapters": [{"position": 1, "title": "肥薩線西國分停車場改稱", "body": "**◎鐡道省告示第二百四十號**\n\n昭和五年九月十五日ヨリ肥薩線西國分停車場ヲ「隼人」ト改稱ス\n\n昭和五年九月三日\n\n鐡道大臣 江木 翼"}]}$w49dc9a09$::jsonb);
select case when count(*) = 0 then 'ok (refused)' else 'FAIL' end as test_3
from public.stories s join public.classic_works w on w.story_id = s.id where s.title = 'Test open licence translation zq';
rollback to savepoint c;
rollback;
