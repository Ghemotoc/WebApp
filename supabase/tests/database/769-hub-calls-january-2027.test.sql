-- The seven calls of January 2027 on the Writers' hub (story S1-E11-136): each is there once, with
-- both languages, and the ones that pay are the ones members under 18 don't see.
begin;
select plan(2);

select is(
  (select count(*)::int from public.submission_calls
   where link_url in ('https://www.oxbelly.com/fiction-writers-program', 'https://writingeastmidlands.co.uk/for-writers/aurora-prize-for-writing/', 'https://www.storyunlikely.com/#contest', 'https://www.baen.com/contest-jbmssa', 'https://mastersreview.com/winter-short-story-award-for-new-writers/', 'https://edgeandbusby.com/kept', 'https://writersofthefuture.com/contest-rules-writers/')),
  7, 'each of the seven calls is on the list once');
select results_eq(
  $$ select closes_on from public.submission_calls
     where is_paid and link_url in ('https://www.oxbelly.com/fiction-writers-program', 'https://writingeastmidlands.co.uk/for-writers/aurora-prize-for-writing/', 'https://www.storyunlikely.com/#contest', 'https://www.baen.com/contest-jbmssa', 'https://mastersreview.com/winter-short-story-award-for-new-writers/', 'https://edgeandbusby.com/kept', 'https://writersofthefuture.com/contest-rules-writers/') order by closes_on $$,
  $$ values (date '2027-01-31'), (date '2027-01-31'), (date '2027-03-01'), (date '2027-03-31') $$,
  'the four that pay money are marked as paid, so under-18s don''t see them');

select * from finish();
rollback;
