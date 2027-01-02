-- Tests for the Help page with the dictionary's sources (story S1-E4-18).
begin;
select plan(5);

select is((select content ->> 'title' from public.website_content('help_page', null, 'en') where entry_key = 'dictionary-sources'),
  'Where word meanings come from', 'the page is published in English');
select is((select content ->> 'group' from public.website_content('help_page', null, 'en') where entry_key = 'dictionary-sources'),
  'read', 'it stands in the group Read');
select ok((select content ->> 'body' like '%[Open English WordNet](https://en-word.net/), based on Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)%'
    from public.website_content('help_page', null, 'en') where entry_key = 'dictionary-sources'),
  'it carries the credit line with both links');
select ok((select content ->> 'body' like '%## What we changed%'
    from public.website_content('help_page', null, 'en') where entry_key = 'dictionary-sources'),
  'it says what was changed, as CC BY asks');
select is((select count(*) from public.cms_live_versions('help_page') as live where live.entry_key = 'dictionary-sources'
    and live.language_code = any (public.interface_language_codes())),
  (select cardinality(public.interface_language_codes())::bigint), 'the page is published in every site language');

select * from finish();
rollback;
