-- Database tests for members' paragraphs in "Guess the title" (story S1-E11-114; privacy and legal
-- rules by Vera and Laura, 25 December 2026).
-- What it proves:
-- - while the switch is off, only classics answer and writers see no choice;
-- - only an adult writer of the story can say yes, to one to three paragraphs that fit the rules;
-- - each rule has an allowed and a denied check: age, switch, rating, visibility, class, app, country,
--   review, hidden by staff, suspended, blocked both ways, edited, unpublished, deleted, too long a part;
-- - stopping always works, and the yes goes with the story and is in the data copy;
-- - the first paragraph of the page is never a member's.
-- Personas: adult_writer (…01), teen_17, teacher (…07). Test data: rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select no_plan();

create function pg_temp.sign_in(persona_suffix text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona_suffix, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.as_visitor() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role":"anon"}', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The stories a person gets a paragraph from, over many turns of the game.
create function pg_temp.stories_shown() returns text[] language sql as $$
  select array_agg(distinct public.game_passage('en', null) ->> 'story_slug') from generate_series(1, 30);
$$;
create function pg_temp.member_shows() returns boolean language sql as $$
  select 'game-777' = any (pg_temp.stories_shown());
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Three classics and one story by a member ---------- */

update public.stories set hidden_in_countries = array['ZZ'] where classic_author_id is not null;
insert into public.classic_authors (name, died_year) values ('Test Writer 777', 1890);
insert into public.stories (user_id, slug, title, blurb, language_code, category_id, completion_status, rating,
  first_published_at, last_chapter_published_at, genre_slugs, classic_author_id)
select given.writer::uuid, given.slug, given.title, 'x', 'en', (select id from public.categories where slug = 'fiction'),
  'completed', 'all_ages', now(), now(), array['short_stories'],
  case when given.is_classic then (select id from public.classic_authors where name = 'Test Writer 777') end
from (values
  ('00000000-0000-4000-8000-000000000001', 'classic-777-a', 'The Quiet Harbor', true),
  ('00000000-0000-4000-8000-000000000001', 'classic-777-b', 'The Glass Orchard', true),
  ('00000000-0000-4000-8000-000000000001', 'classic-777-c', 'The Paper Lighthouse', true),
  ('00000000-0000-4000-8000-000000000001', 'game-777', 'Under the Lift', false)
) as given (writer, slug, title, is_classic);
-- The member's chapter: four paragraphs that fit, one that names the story, one that names the writer.
create temporary table words_777 as select
  'The light in the hall made one long sound, the kind nobody hears until somebody talks about it out loud.' as one,
  'He peeled the first orange in one piece and held it out as if they had known each other for many years.' as two,
  'Somewhere above them a door opened and closed, and for a second they were children who wait on the stairs.' as three,
  'By the third orange she had told him about the exam, the flat and the brother who never called her back.' as four,
  'They met again under the lift, where the same two lamps were still out and the same rain came through.' as titled,
  'Lia Scrie once sat here too, and told the man at the desk that the whole building would be a story one day.' as named;
alter table words_777 add column titled_key text;
update words_777 set titled_key = public.paragraph_key_of(titled);
grant select on words_777 to anon, authenticated;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, given.code, 1, 'Chapter 1', 'x', 1, 'published', 'Chapter 1', given.body, 400, now()
from public.stories
join (select 'classic-777-a' as slug, 'cl72aaaa' as code, one as body from words_777
      union all select 'classic-777-b', 'cl72bbbb', two from words_777
      union all select 'classic-777-c', 'cl72cccc', three from words_777
      union all select 'game-777', 'ga72aaaa',
        one || E'\n\n' || two || E'\n\n' || three || E'\n\n' || four || E'\n\n' || titled || E'\n\n' || named from words_777
     ) as given on given.slug = stories.slug;

/* ---------- 2. Switched off ---------- */

select pg_temp.sign_in('01');
select is(public.my_guess_game('game-777'), null, 'switch off: the writer sees no choice');
select is(public.save_my_guess_game_picks('game-777', '[]'::jsonb) ->> 'outcome', 'not_available',
  'switch off: a yes is refused');
select is((select count(*) from public.my_guess_game_paragraphs('game-777', 'ga72aaaa')), 0::bigint,
  'switch off: no paragraphs to pick');
select pg_temp.as_visitor();
select is(pg_temp.stories_shown(), array['classic-777-a', 'classic-777-b', 'classic-777-c'], 'switch off: only classics show');
select pg_temp.as_postgres();
select is((select is_enabled from public.feature_flags where key = 'guess_game_members'), false, 'the switch starts off');
update public.feature_flags set is_enabled = true where key = 'guess_game_members';

/* ---------- 3. What the writer can pick ---------- */

select pg_temp.sign_in('01');
select is((select array_agg(passage) from public.my_guess_game_paragraphs('game-777', 'ga72aaaa')),
  (select array[one, two, three, four] from words_777),
  'the writer can pick the paragraphs that fit, word for word and in order, and none that names the story or the writer');
select is(public.my_guess_game('game-777') ->> 'state', 'ready', 'the choice is there');
select is(public.my_guess_game('game-777') ->> 'picked', '0', 'and nothing shows before a yes');
select pg_temp.as_visitor();
select is(pg_temp.member_shows(), false, 'without a yes the story never shows');
select pg_temp.sign_in('07');
select is(public.my_guess_game('game-777'), null, 'denied: somebody else sees nothing of the choice');
select is((select count(*) from public.my_guess_game_paragraphs('game-777', 'ga72aaaa')), 0::bigint,
  'denied: nor the paragraphs');

/* ---------- 4. The yes ---------- */

create function pg_temp.pick(how_many integer) returns jsonb language sql as $$
  select coalesce(jsonb_agg(jsonb_build_object('chapter_code', 'ga72aaaa', 'paragraph_key', listed.paragraph_key)), '[]')
  from (select paragraph_key from public.my_guess_game_paragraphs('game-777', 'ga72aaaa') limit how_many) as listed;
$$;
grant execute on function pg_temp.pick(integer) to authenticated;
select pg_temp.sign_in('01');
create temporary table kept_777 as select pg_temp.pick(1) as one_pick, pg_temp.pick(3) as three_picks, pg_temp.pick(4) as four_picks;
grant select on kept_777 to anon, authenticated;
select is(public.save_my_guess_game_picks('game-777', four_picks) ->> 'outcome', 'pick_one_to_three', 'four are too many') from kept_777;
select is(public.save_my_guess_game_picks('game-777', '[]') ->> 'outcome', 'pick_one_to_three', 'none is no yes');
select is(public.save_my_guess_game_picks('game-777', null) ->> 'outcome', 'pick_one_to_three', 'nor is an empty answer');
select is(public.save_my_guess_game_picks('game-777', '{"a": 1}') ->> 'outcome', 'pick_one_to_three', 'nor something that is not a list');
select is(public.save_my_guess_game_picks('game-777', jsonb_build_array(jsonb_build_object('chapter_code', 'ga72aaaa',
    'paragraph_key', titled_key))) ->> 'outcome', 'paragraph_changed',
  'denied: a paragraph that names the story can''t be sent in by hand') from words_777;
select is(public.save_my_guess_game_picks('game-777', three_picks) ->> 'outcome', 'ok', 'allowed: three paragraphs') from kept_777;
select is(public.my_guess_game('game-777') ->> 'picked', '3', 'three show now');
select is(public.save_my_guess_game_picks('game-777', one_pick) ->> 'outcome', 'ok', 'the writer changes it to one') from kept_777;
select is(public.my_guess_game('game-777') -> 'picks' -> 0 ->> 'passage', one, 'the page shows the paragraph in the game') from words_777;
select is((select count(*) from public.guess_game_picks), 1::bigint, 'allowed: guess_game_picks_select_own, the writer reads the own yes');
select throws_ok('insert into public.guess_game_picks (user_id, story_id, chapter_id, paragraph_key) select user_id, story_id, chapter_id, md5(''x'') from public.guess_game_picks',
  '42501', null, 'denied: nobody writes the table directly');
select pg_temp.sign_in('07');
select is((select count(*) from public.guess_game_picks), 0::bigint, 'denied: guess_game_picks_select_own, another member reads nobody''s yes');
select is(public.save_my_guess_game_picks('game-777', one_pick) ->> 'outcome', 'not_available', 'denied: nor says yes for them') from kept_777;

/* ---------- 5. The game ---------- */

select pg_temp.as_visitor();
select is(pg_temp.member_shows(), true, 'allowed: a visitor can get the paragraph');
create temporary table shown_777 on commit drop as
  select turn.answer from generate_series(1, 60) as tries (number)
  cross join lateral (select public.game_passage('en', null) as answer where tries.number > 0) as turn;
select is((select count(distinct answer ->> 'passage') from shown_777 where (answer ->> 'is_member')::boolean), 1::bigint,
  'only the picked paragraph shows');
select is((select distinct answer ->> 'author' from shown_777 where (answer ->> 'is_member')::boolean), 'Lia Scrie',
  'with the pen name');
select is((select min(jsonb_array_length(answer -> 'choices')) from shown_777 where (answer ->> 'is_member')::boolean), 3,
  'and three titles to choose from');
select is((select count(*) from shown_777 where not answer -> 'choices' @> jsonb_build_array(jsonb_build_object('title', answer ->> 'story_title'))),
  0::bigint, 'the right title is always among them');
select is((select count(*) from shown_777 where answer::text ~ '00000000-0000-4000-8000-0000000000'), 0::bigint,
  'the answer holds no account ID');
select is((select array_agg(distinct public.landing_passage('en', null) ->> 'story_slug') from generate_series(1, 30)),
  array['classic-777-a', 'classic-777-b', 'classic-777-c'], 'the first paragraph of the page is always a classic''s');
select is((select count(*) from generate_series(1, 20) where public.game_passage('en', 'game-777') ->> 'story_slug' = 'game-777'),
  0::bigint, 'the story shown now doesn''t come twice in a row');

/* ---------- 6. Each rule takes it out, and lifting it brings it back ---------- */

-- Runs one change as the database, asks the game as a visitor, then undoes the change.
create function pg_temp.shows_while(change text) returns boolean language plpgsql as $$
declare
  answer boolean;
begin
  begin
    perform pg_temp.as_postgres();
    execute change;
    perform pg_temp.as_visitor();
    answer := pg_temp.member_shows();
    raise exception 'undo' using errcode = 'P0777';
  exception when sqlstate 'P0777' then
    return answer;
  end;
end;
$$;
select pg_temp.as_postgres();
select is(pg_temp.shows_while('select 1'), true, 'allowed: nothing changed');
select is(pg_temp.shows_while($$update public.stories set rating = '13_plus' where slug = 'game-777'$$), true, 'allowed: rated 13+');
select is(pg_temp.shows_while($$update public.stories set rating = '16_plus' where slug = 'game-777'$$), false, 'denied: a higher rating');
select is(pg_temp.shows_while($$update public.chapters set own_rating = '16_plus' where code = 'ga72aaaa'$$), false, 'denied: a higher rating of the chapter');
select is(pg_temp.shows_while($$update public.stories set visibility = 'unlisted' where slug = 'game-777'$$), false, 'denied: unlisted');
select is(pg_temp.shows_while($$update public.stories set visibility = 'private' where slug = 'game-777'$$), false, 'denied: private');
select is(pg_temp.shows_while($$update public.stories set class_only = true where slug = 'game-777'$$), false, 'denied: only for a class');
select is(pg_temp.shows_while($$update public.stories set is_app_only = true where slug = 'game-777'$$), false, 'denied: only in the apps');
select is(pg_temp.shows_while($$update public.stories set hidden_in_countries = array['RO'] where slug = 'game-777'$$), false, 'denied: hidden in a country');
select is(pg_temp.shows_while($$update public.stories set title_hidden_at = now() where slug = 'game-777'$$), false, 'denied: its title is hidden');
select is(pg_temp.shows_while($$update public.stories set deleted_at = now() where slug = 'game-777'$$), false, 'denied: deleted');
select is(pg_temp.shows_while($$update public.chapters set deleted_at = now() where code = 'ga72aaaa'$$), false, 'denied: the chapter is deleted');
select is(pg_temp.shows_while($$update public.chapters set status = 'draft' where code = 'ga72aaaa'$$), false, 'denied: the chapter is unpublished');
select is(pg_temp.shows_while($$update public.chapters set published_title = 'Notes' where code = 'ga72aaaa'$$), false, 'denied: a chapter of notes');
select is(pg_temp.shows_while($$update public.chapters set published_body = replace(published_body, 'one long sound', 'a long sound') where code = 'ga72aaaa'$$),
  false, 'denied: the paragraph was edited');
select is(pg_temp.shows_while($$update public.chapters set published_body = replace(published_body, 'first orange', 'first pear') where code = 'ga72aaaa'$$),
  true, 'allowed: another paragraph was edited');
select is(pg_temp.shows_while($$update public.chapters set published_word_count = 150 where code = 'ga72aaaa'$$), false,
  'denied: the paragraph is more than one tenth of the story');
select is(pg_temp.shows_while($$update public.stories set genre_slugs = array['cooking'] where slug = 'game-777'; update public.settings set value = '["cooking"]' where key = 'guess_game_hidden_genres'$$), false,
  'denied: a genre that staff keep out');
select is(pg_temp.shows_while($$insert into public.cases (reference, item_type, item_id, user_id, source, tier, deadline_at) select 'C-777', 'story', id, user_id, 'report', 'two_days', now() + interval '1 day' from public.stories where slug = 'game-777'$$),
  false, 'denied: the story is under review');
select is(pg_temp.shows_while($$insert into public.cases (reference, item_type, item_id, user_id, source, tier, deadline_at) select 'C-777', 'chapter', id, user_id, 'report', 'two_days', now() + interval '1 day' from public.chapters where code = 'ga72aaaa'$$),
  false, 'denied: the chapter is under review');
select is(pg_temp.shows_while($$insert into public.moderated_items (item_type, item_id, state, user_id, moderated_by_user_id, note) select 'story', id, 'hidden', user_id, '00000000-0000-4000-8000-000000000010', 'x' from public.stories where slug = 'game-777'$$),
  false, 'denied: staff hid the story');
select is(pg_temp.shows_while($$insert into public.sanctions (user_id, kind, ends_at, applied_by_user_id, note) values ('00000000-0000-4000-8000-000000000001', 'suspension', now() + interval '3 days', '00000000-0000-4000-8000-000000000010', 'x')$$),
  false, 'denied: the writer is suspended');
select is(pg_temp.shows_while($$update public.feature_flags set is_enabled = false where key = 'guess_game_members'$$), false, 'denied: the switch goes off');
select is(pg_temp.shows_while($$update public.stories set language_code = 'ro' where slug = 'game-777'$$), false, 'a visitor gets members'' stories in the language asked for');

-- A report by a visitor or a member is enough; nobody has to decide first.
select pg_temp.as_postgres();
grant select on shown_777 to authenticated;
select pg_temp.sign_in('07');
select lives_ok(format('select public.report_item(''chapter'', %L, ''spam'')', (select answer ->> 'chapter_id' from shown_777 where (answer ->> 'is_member')::boolean limit 1)),
  'a member reports the paragraph''s chapter');
select pg_temp.as_visitor();
select is(pg_temp.member_shows(), false, 'denied: once reported, it is out of the game at once');
select pg_temp.as_postgres();
update public.cases set status = 'decided', decision = 'no_action', decided_at = now(),
  decided_by_user_id = '00000000-0000-4000-8000-000000000010'
where item_type = 'chapter' and item_id = (select id from public.chapters where code = 'ga72aaaa');
select pg_temp.as_visitor();
select is(pg_temp.member_shows(), true, 'allowed: staff found nothing wrong, so it is back');

-- A writer under 18, even with a row that says yes.
select pg_temp.as_postgres();
insert into public.stories (user_id, slug, title, blurb, language_code, category_id, completion_status, rating,
  first_published_at, last_chapter_published_at, genre_slugs)
select '00000000-0000-4000-8000-000000000002', 'teen-777', 'The Long Corridor', 'x', 'en', category_id, 'completed', 'all_ages',
  now(), now(), array['short_stories'] from public.stories where slug = 'game-777';
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at)
select id, user_id, 'te72aaaa', 1, 'Chapter 1', 'x', 1, 'published', 'Chapter 1', (select four from words_777), 400, now()
from public.stories where slug = 'teen-777';
insert into public.guess_game_picks (user_id, story_id, chapter_id, paragraph_key)
select user_id, story_id, id, public.paragraph_key_of(published_body) from public.chapters where code = 'te72aaaa';
select is(public.age_band_of('00000000-0000-4000-8000-000000000002'), '16_to_17', 'the second writer is 17');
select pg_temp.as_visitor();
select is((select 'teen-777' = any (pg_temp.stories_shown())), false, 'denied: a writer under 18 never shows, even with a yes');
select pg_temp.sign_in('02');
select is(public.my_guess_game('teen-777'), null, 'denied: a writer under 18 sees no choice');
select is(public.save_my_guess_game_picks('teen-777', '[{}]') ->> 'outcome', 'not_available', 'denied: and can''t say yes');
select pg_temp.as_postgres();
delete from public.stories where slug = 'teen-777';

-- Blocks, both ways, for the person looking.
select pg_temp.sign_in('07');
select is(pg_temp.member_shows(), true, 'allowed: a member with no block');
select pg_temp.as_postgres();
insert into public.blocks (user_id, blocked_user_id) values ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000001');
select pg_temp.sign_in('07');
select is(pg_temp.member_shows(), false, 'denied: the reader blocked the writer');
select pg_temp.as_postgres();
delete from public.blocks where user_id = '00000000-0000-4000-8000-000000000007';
insert into public.blocks (user_id, blocked_user_id) values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007');
select pg_temp.sign_in('07');
select is(pg_temp.member_shows(), false, 'denied: the writer blocked the reader');

/* ---------- 7. What the writer's page says, and stopping ---------- */

select pg_temp.as_postgres();
update public.chapters set published_body = replace(published_body, 'one long sound', 'a long sound') where code = 'ga72aaaa';
select pg_temp.sign_in('01');
select is((select (answer ->> 'picked') || ',' || (answer ->> 'left') from public.my_guess_game('game-777') as answer), '0,1',
  'after an edit the page says that one left');
select is(public.save_my_guess_game_picks('game-777', one_pick) ->> 'outcome', 'paragraph_changed', 'the old words can''t be picked again') from kept_777;
select is(public.save_my_guess_game_picks('game-777', pg_temp.pick(1)) ->> 'outcome', 'ok', 'the new ones can');
select pg_temp.as_postgres();
update public.stories set rating = '16_plus' where slug = 'game-777';
select pg_temp.sign_in('01');
select is(public.my_guess_game('game-777') ->> 'state', 'not_now', 'a story that can''t show now still lets the writer stop');
select pg_temp.as_postgres();
update public.stories set rating = 'all_ages' where slug = 'game-777';
update public.chapters set published_word_count = 50 where code = 'ga72aaaa';
select pg_temp.sign_in('01');
select is(public.my_guess_game('game-777') ->> 'state', 'too_short', 'a story that is too short says so');
select pg_temp.sign_in('07');
select public.stop_my_guess_game('game-777');
select pg_temp.as_postgres();
select is((select count(*) from public.guess_game_picks), 1::bigint, 'denied: nobody stops it for the writer');
update public.feature_flags set is_enabled = false where key = 'guess_game_members';
select pg_temp.sign_in('01');
select public.stop_my_guess_game('game-777');
select pg_temp.as_postgres();
select is((select count(*) from public.guess_game_picks), 0::bigint, 'allowed: the writer stops it, also while the switch is off');

/* ---------- 7b. A title and a name as a wrong choice, and gone after the stop ---------- */

-- A second member's story, by another writer, with a yes. Both stories are in the game now.
update public.feature_flags set is_enabled = true where key = 'guess_game_members';
update public.chapters set published_word_count = 400 where code = 'ga72aaaa';
insert into public.stories (user_id, slug, title, blurb, language_code, category_id, completion_status, rating,
  first_published_at, last_chapter_published_at, genre_slugs)
values ('00000000-0000-4000-8000-000000000007', 'game-778', 'A Map of Kitchens', 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now(), array['short_stories']);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'ga72bbbb', 1, 'Chapter 1', 'x', 1, 'published', 'Chapter 1', words_777.two, 400, now()
from public.stories, words_777 where stories.slug = 'game-778';
insert into public.guess_game_picks (user_id, story_id, chapter_id, paragraph_key)
select chapters.user_id, chapters.story_id, chapters.id, public.paragraph_key_of(words_777.two)
from public.chapters, words_777 where chapters.code in ('ga72aaaa', 'ga72bbbb');
-- How often the first story's title or writer stands anywhere in the game: as the answer or as a choice.
create function pg_temp.turns_with_first_story(as_wrong_choice boolean) returns bigint language sql as $$
  select count(*) from generate_series(1, 60) as tries (number)
  cross join lateral (select public.game_passage('en', null) as answer where tries.number > 0) as turn
  where turn.answer::text ~ '(Under the Lift|Lia Scrie)'
    and (not as_wrong_choice or turn.answer ->> 'story_slug' = 'game-778');
$$;
grant execute on function pg_temp.turns_with_first_story(boolean) to anon, authenticated;
-- Fresh counts make Postgres join in another order, which once lost the shuffle: the same story came up
-- every time. Both stories must get their turns with fresh counts too.
analyze public.stories;
select pg_temp.as_visitor();
select is((select array_agg(shown.slug order by shown.slug) from unnest(pg_temp.stories_shown()) as shown (slug)
  where shown.slug like 'game-77%'), array['game-777', 'game-778'], 'two stories with a yes both get their turns');
select cmp_ok(pg_temp.turns_with_first_story(true), '>', 0::bigint,
  'a member''s title and name can be a wrong choice under another paragraph, as the words beside the yes say');
select pg_temp.sign_in('01');
select public.stop_my_guess_game('game-777');
select pg_temp.as_visitor();
select is(pg_temp.turns_with_first_story(false), 0::bigint, 'after the stop the title and the name are in no choice either');
select pg_temp.as_postgres();
delete from public.guess_game_picks;

/* ---------- 8. Who may call what, and where the yes goes ---------- */

select is((select count(*) from unnest(array['my_guess_game(text)', 'my_guess_game_paragraphs(text,text)',
    'save_my_guess_game_picks(text,jsonb)', 'stop_my_guess_game(text)']) as given (name)
  where has_function_privilege('anon', 'public.' || given.name, 'execute')), 0::bigint, 'a visitor can''t call the writer''s functions');
select is((select count(*) from unnest(array['pick_member_passage(text,text)', 'guess_game_picks_now(public.stories)',
    'guess_game_paragraphs(public.stories,public.chapters)', 'guess_game_story_fits(public.stories)',
    'guess_game_chapter_fits(public.chapters)', 'guess_game_writer_fits(uuid)',
    'guess_game_is_under_review(public.reportable_type,uuid)']) as given (name)
  where has_function_privilege('authenticated', 'public.' || given.name, 'execute')), 0::bigint, 'nobody calls the inner functions');
select is((select action from public.account_deletion_rules() where table_name = 'guess_game_picks'), 'delete',
  'the yes goes with the account');
select is((select is_included from public.data_export_tables() where table_name = 'guess_game_picks'), true,
  'and is in the writer''s copy of their data');
insert into public.guess_game_picks (user_id, story_id, chapter_id, paragraph_key)
  select user_id, story_id, id, md5('x') from public.chapters where code = 'ga72aaaa';
delete from public.chapters where code = 'ga72aaaa';
select is((select count(*) from public.guess_game_picks), 0::bigint, 'and with the chapter');

select * from finish();
rollback;
