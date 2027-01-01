-- Database test for the age-check ticket and the ready answers in ten languages (S1-E18-55).
-- What it proves: both subjects and the fourteen ready answers have words in each language, with the
-- same placeholders as the English ones; and a member who reads the site in Swedish gets the ticket
-- and its message in Swedish.
-- Who runs it: CI's database job. What it checks: migration s1_e18_55_age_ticket_in_every_language.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- The eight languages besides English and Romanian.
create temporary table eight_languages on commit drop as
select codes.code from unnest(public.interface_language_codes()) as codes (code) where codes.code not in ('en', 'ro');

select is(
  (select count(*)::integer from public.settings
   where key in ('age_check_proof_ticket_subject', 'birth_date_ticket_subject')
     and value ?& public.interface_language_codes()),
  2, 'both subjects of the age-check ticket have words in ten languages');
select is(
  (select count(*)::integer from public.support_canned_replies
   where deleted_at is null and other_languages ?& (select array_agg(code) from eight_languages)),
  14, 'the fourteen ready answers have words in the eight other languages');

-- The placeholders of a text, in alphabetical order.
create function pg_temp.placeholders_of(words text) returns text language sql as $$
  select string_agg(found.parts[1], ' ' order by found.parts[1])
  from regexp_matches(words, '\{\{\w+\}\}', 'g') as found (parts);
$$;
select is(
  (select string_agg(replies.title || ' ' || translations.key, ', ')
   from public.support_canned_replies as replies
   cross join lateral jsonb_each_text(replies.other_languages) as translations
   where pg_temp.placeholders_of(translations.value) is distinct from pg_temp.placeholders_of(replies.body_en)),
  null, 'each translation has the placeholders of the English words');
select is(
  (select value ->> 'en' from public.settings where key = 'age_check_proof_ticket_subject'),
  'Age check: proof of age needed', 'the English subject stays as it was');

-- A member who reads the site in Swedish.
update public.profiles set locale = 'sv' where id = '00000000-0000-4000-8000-000000000006';
select public.open_age_proof_ticket('00000000-0000-4000-8000-000000000006');
create temporary table swedish_ticket on commit drop as
select tickets.subject, messages.body from public.support_tickets as tickets
join public.support_ticket_messages as messages on messages.ticket_id = tickets.id and messages.is_automatic
where tickets.requester_user_id = '00000000-0000-4000-8000-000000000006' and 'age-check' = any (tickets.tags);
select is((select subject from swedish_ticket), 'Ålderskontroll: åldersbevis behövs',
  'a Swedish reader gets the subject in Swedish');
select ok((select body ~ '^Hej [^{]+,' and body ~ 'inom 14 dagar' from swedish_ticket),
  'and the message in Swedish, with the name and the 14 days');

select * from finish();
rollback;
