-- Database tests: the job that draws link pictures again, once, after a change of the drawing (S1-E18-42).
-- What it proves:
-- - it waits until its time, then makes every picture of the given kinds due, and no other;
-- - it removes its own job, and the job of S1-E18-41 that it replaces is gone;
-- - members and visitors can't start it.
-- No table or policy is added, so there is no new allowed and denied pair. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

insert into public.link_cards (subject_kind, subject_id)
values ('story', '00000000-0000-4000-9000-000000000001'), ('site', public.link_card_fixed_subject('sv')),
  ('invite', public.link_card_fixed_subject('sv'))
on conflict on constraint link_cards_one_per_subject do nothing;
update public.link_cards set stale = false, drawn_version = 'before';
-- The migration's job may have done its work and left already, so it is planned again here.
select cron.schedule('redraw-link-pictures-once', '*/5 * * * *', 'select 1');

select is(public.redraw_link_pictures_once(array['site', 'invite'], now() + interval '1 minute'), 0,
  'before its time it draws nothing');
select is((select count(*)::integer from public.link_cards where stale), 0, 'and marks nothing');
select ok(public.redraw_link_pictures_once(array['site', 'invite'], now()) >= 2, 'at its time it finds the pictures');
select is((select count(*)::integer from public.link_cards where subject_kind in ('site', 'invite')
             and not (stale and drawn_version is null)), 0, 'every picture of the given kinds is due');
select is((select count(*)::integer from public.link_cards where subject_kind not in ('site', 'invite')
             and (stale or drawn_version is distinct from 'before')), 0, 'and no other, such as a story''s');
select is((select count(*)::integer from cron.job where jobname = 'redraw-link-pictures-once'), 0,
  'the job removes itself');
select is((select count(*)::integer from cron.job where jobname = 'redraw-website-link-pictures'), 0,
  'the job it replaces is gone');
select ok(not has_function_privilege('authenticated', 'public.redraw_link_pictures_once(text[], timestamptz)', 'execute'),
  'members can''t start it');
select ok(not has_function_privilege('anon', 'public.redraw_link_pictures_once(text[], timestamptz)', 'execute'),
  'nor can visitors');

select * from finish();
rollback;
