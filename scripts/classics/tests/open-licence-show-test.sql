-- Local test of pg_temp.open_licence_show (27 Dec 2026). Run against the local database only:
-- psql <local url> -q -f scripts/classics/tests/open-licence-show-test.sql ; everything is rolled back.
-- Expected: 1 shown (translator, open_licence, the 3.0 link, countries set, title and chapter renamed);
-- 2 a second run answers "already shown"; 3 an NC link, 4 an ND link, 5 no translator with CC BY-SA,
-- 6 a wrong source: refused; 7 the audit row holds before and after; 8 rating and blurb unchanged;
-- 9 blurb and chapter title changed from their exact old text, then "already shown".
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
create temp table t as select s.id, s.title, s.language_code, w.source_url, s.blurb, s.rating
from stories s join classic_works w on w.story_id = s.id
where s.deleted_at is null and exists (select 1 from chapters c where c.story_id = s.id and c.deleted_at is null) limit 1;
update stories set hidden_in_countries = array['AD','AE'] where id = (select id from t);
update chapters set draft_title = (select title from t), published_title = (select title from t) where id = (select id from chapters where story_id = (select id from t) order by position limit 1);
-- 1: shown
select pg_temp.open_licence_show(jsonb_build_object('id','x','source_url',(select source_url from t),'title',(select title from t),
  'language',(select language_code from t),'translator_name','ਚਰਨ ਗਿੱਲ','licence_url','https://creativecommons.org/licenses/by-sa/3.0/',
  'countries','[]'::jsonb,'new_title','ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ','reason','test'));
select case when s.title = 'ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ' and w.translator_name = 'ਚਰਨ ਗਿੱਲ' and w.translation_rights = 'open_licence'
  and w.translation_licence_url = 'https://creativecommons.org/licenses/by-sa/3.0/' and coalesce(s.hidden_in_countries,'{}') = '{}'
  and exists (select 1 from chapters c where c.story_id = s.id and c.published_title = 'ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ' and c.draft_title = 'ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ')
  then 'ok' else 'FAIL' end as test_1, public.open_licence_name(w.translation_licence_url) as licence_name
from stories s join classic_works w on w.story_id = s.id where s.id = (select id from t);
-- 2: second run
select pg_temp.open_licence_show(jsonb_build_object('id','x','source_url',(select source_url from t),'title',(select title from t),
  'language',(select language_code from t),'translator_name','ਚਰਨ ਗਿੱਲ','licence_url','https://creativecommons.org/licenses/by-sa/3.0/',
  'countries','[]'::jsonb,'new_title','ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ','reason','test')) as test_2;
-- 3: NC
savepoint a;
select pg_temp.open_licence_show(jsonb_build_object('id','x','source_url',(select source_url from t),'title','ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ',
  'language',(select language_code from t),'translator_name','ਚਰਨ ਗਿੱਲ','licence_url','https://creativecommons.org/licenses/by-nc-sa/3.0/',
  'countries','[]'::jsonb,'reason','test'));
rollback to savepoint a;
-- 4: ND
savepoint b;
select pg_temp.open_licence_show(jsonb_build_object('id','x','source_url',(select source_url from t),'title','ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ',
  'language',(select language_code from t),'translator_name','ਚਰਨ ਗਿੱਲ','licence_url','https://creativecommons.org/licenses/by-nd/4.0/',
  'countries','[]'::jsonb,'reason','test'));
rollback to savepoint b;
-- 5: no translator
savepoint c;
select pg_temp.open_licence_show(jsonb_build_object('id','x','source_url',(select source_url from t),'title','ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ',
  'language',(select language_code from t),'translator_name','  ','licence_url','https://creativecommons.org/licenses/by-sa/3.0/',
  'countries','[]'::jsonb,'reason','test'));
rollback to savepoint c;
-- 6: wrong source
savepoint d;
select pg_temp.open_licence_show(jsonb_build_object('id','x','source_url','https://pa.wikisource.org/w/index.php?oldid=0','title','ਫ਼ਾਕੇਕੱਟ ਕਲਾਕਾਰ',
  'language',(select language_code from t),'translator_name','ਚਰਨ ਗਿੱਲ','licence_url','https://creativecommons.org/licenses/by-sa/3.0/',
  'countries','[]'::jsonb,'reason','test'));
rollback to savepoint d;
-- 7: audit
select case when count(*) = 1 and bool_and(before_values ? 'classic_works' and after_values #>> '{classic_works,translation_rights}' = 'open_licence'
  and before_values ->> 'hidden_in_countries' = '["AD", "AE"]') then 'ok' else 'FAIL' end as test_7
from audit_log where target_id = (select id::text from t) and reason like 'Translation under an open license shown%';
-- 8: rating and blurb unchanged
select case when s.rating is not distinct from (select rating from t) and s.blurb is not distinct from (select blurb from t) then 'ok' else 'FAIL' end as test_8
from stories s where s.id = (select id from t);
-- 9: blurb and chapter title changed only from their exact old text
create temp table t2 as select s.id, s.title, s.language_code, w.source_url, s.blurb
from stories s join classic_works w on w.story_id = s.id
where s.deleted_at is null and s.id <> (select id from t) and s.blurb is not null
  and exists (select 1 from chapters c where c.story_id = s.id and c.deleted_at is null) limit 1;
update chapters set draft_title = 'The Chorus Girl', published_title = 'The Chorus Girl'
where id = (select id from chapters where story_id = (select id from t2) order by position limit 1);
select pg_temp.open_licence_show(jsonb_build_object('id','y','source_url',(select source_url from t2),'title',(select title from t2),
  'language',(select language_code from t2),'translator_name','ਚਰਨ ਗਿੱਲ','licence_url','https://creativecommons.org/licenses/by-sa/3.0/',
  'countries','[]'::jsonb,'chapter_title_from','The Chorus Girl','chapter_title_to','ਗਾਉਣ ਵਾਲੀ ਕੁੜੀ',
  'blurb_from',(select blurb from t2),'blurb_to','ਨਵਾਂ ਬਲਰਬ।','reason','test'));
select case when s.blurb = 'ਨਵਾਂ ਬਲਰਬ।' and exists (select 1 from chapters c where c.story_id = s.id and c.published_title = 'ਗਾਉਣ ਵਾਲੀ ਕੁੜੀ')
  and not exists (select 1 from chapters c where c.story_id = s.id and c.published_title = 'The Chorus Girl') then 'ok' else 'FAIL' end as test_9
from stories s where s.id = (select id from t2);
select pg_temp.open_licence_show(jsonb_build_object('id','y','source_url',(select source_url from t2),'title',(select title from t2),
  'language',(select language_code from t2),'translator_name','ਚਰਨ ਗਿੱਲ','licence_url','https://creativecommons.org/licenses/by-sa/3.0/',
  'countries','[]'::jsonb,'chapter_title_from','The Chorus Girl','chapter_title_to','ਗਾਉਣ ਵਾਲੀ ਕੁੜੀ',
  'blurb_from',(select blurb from t2),'blurb_to','ਨਵਾਂ ਬਲਰਬ।','reason','test')) as test_9b_already;
rollback;
