-- Sample stories for the pictures of the app screens (APPS-SHOTS-1), on a local database only.
-- Who runs it: a developer recording new answers (README.md beside this file), after `npx supabase db reset`.
-- What it adds to the seed: 28 published stories by three seed personas, with long and short titles,
-- a poem and a play, plus a bookshelf, follows, a place in a chapter and two drafts for `teacher`.
-- Every text is written for this file or is in the public domain. Never run it on staging.

begin;
set local session_replication_role = replica; -- plain sample rows: skip the triggers that need a signed-in writer

-- What the live site has switched on, so the app draws the same doors.
update public.feature_flags set is_enabled = true where key in ('date_of_birth_rules', 'email_code_login', 'picture_uploads');
update public.feature_flags set is_enabled = false where key in ('adults_only', 'picture_check');

-- With the date of birth rules on, a member without a date can only read, so the three members of the pictures have one.
update public.profiles set birth_date = make_date(birth_year, 5, 14) where handle in ('teacher', 'blocker', 'kid_14_waiting');

-- The stories: title, blurb, language, category, genre, mood, cover design and colours.
create temporary table sample (n int, title text, blurb text, lang text, category text, genre text, mood text, bg text, done boolean, rating text);
insert into sample values
 (1, 'The Salt Mine Choir', 'Forty miners sing under the ground every Thursday. One week the walls sing back, and Mara writes down the words.', 'en', 'fiction', 'magical_realism', 'cosy', 'sky', false, 'all_ages'),
 (2, 'Ferry to Nowhere in Particular', 'The night ferry has one rule: nobody asks where it goes.', 'en', 'fiction', 'mystery', 'tense', 'lilac', false, 'all_ages'),
 (3, 'Poppy', 'A dog, a field and the longest summer.', 'en', 'fiction', 'coming_of_age', 'hopeful', 'peach', true, 'all_ages'),
 (4, 'What the Lighthouse Keeper Kept in the Seventh Drawer', 'Six drawers hold maps. The seventh has been locked since 1911, and the new keeper has just found the key in a tin of buttons.', 'en', 'fiction', 'historical_mystery', 'twisty', 'mint', false, '13_plus'),
 (5, 'Under the Lift', 'Two neighbours, one broken lift and eleven floors of gossip.', 'en', 'fiction', 'humorous_fiction', 'funny', 'sky', false, 'all_ages'),
 (6, 'Ward Nine', 'The night nurse counts nine beds. The day nurse counts eight.', 'en', 'fiction', 'horror', 'scary', 'lilac', true, '16_plus'),
 (7, 'Letters I Wrote on the Tram', 'Short poems, one stop long.', 'en', 'poetry', 'free_verse', 'nostalgic', 'peach', false, 'all_ages'),
 (8, 'The Counterfeit Orchard', 'Every apple is painted. Someone has started eating them.', 'en', 'fiction', 'fables', 'dark', 'mint', false, 'all_ages'),
 (9, 'A Kitchen Trial', 'A play for four people and one very late dinner.', 'en', 'plays', 'plays', 'funny', 'sky', true, 'all_ages'),
 (10, 'On Being Bad at Chess', 'An essay about losing to a nine-year-old, forty-one times.', 'en', 'nonfiction_essays', 'humorous_essays', 'funny', 'lilac', true, 'all_ages'),
 (11, 'Block C, 1974', 'The power goes out at nine. The stories start at five past.', 'en', 'fiction', 'historical_fiction', 'nostalgic', 'peach', false, 'all_ages'),
 (12, 'The Cartographer’s Unreasonably Long Winter', 'Snow covers the map faster than she can draw it.', 'en', 'fiction', 'fantasy', 'sad', 'mint', false, 'all_ages'),
 (13, 'Corul din salină', 'Patruzeci de mineri cântă sub pământ în fiecare joi. Într-o săptămână, pereții răspund.', 'ro', 'fiction', 'magical_realism', 'cosy', 'sky', false, 'all_ages'),
 (14, 'Ultimul tren spre Șipotele Sucevei', 'Trenul are un singur vagon și un singur călător care știe unde coboară.', 'ro', 'fiction', 'mystery', 'tense', 'lilac', false, 'all_ages'),
 (15, 'Vecina de la șapte', 'La etajul șapte nu mai locuiește nimeni din 1988. Atunci cine udă florile?', 'ro', 'fiction', 'ghost_stories', 'scary', 'peach', true, '13_plus'),
 (16, 'Poezii scrise pe bilete de tramvai', 'Poezii scurte, cât o stație.', 'ro', 'poetry', 'free_verse', 'nostalgic', 'mint', false, 'all_ages'),
 (17, 'Livada falsă', 'Fiecare măr e pictat. Cineva a început să le mănânce.', 'ro', 'fiction', 'fables', 'dark', 'sky', false, 'all_ages'),
 (18, 'Un proces în bucătărie', 'O piesă pentru patru oameni și o cină foarte târzie.', 'ro', 'plays', 'plays', 'funny', 'lilac', true, 'all_ages'),
 (19, 'Despre cum pierd la șah', 'Un eseu despre patruzeci și una de înfrângeri.', 'ro', 'nonfiction_essays', 'humorous_essays', 'funny', 'peach', true, 'all_ages'),
 (20, 'Iarna nesfârșită a cartografei', 'Zăpada acoperă harta mai repede decât o poate desena.', 'ro', 'fiction', 'fantasy', 'sad', 'mint', false, 'all_ages'),
 (21, 'Clockwork Sparrows', 'They only sing when the town lies.', 'en', 'fiction', 'steampunk', 'twisty', 'sky', false, 'all_ages'),
 (22, 'Seven Sundays', 'A family saga, one lunch at a time.', 'en', 'fiction', 'family_saga', 'hopeful', 'lilac', false, 'all_ages'),
 (23, 'The Understudy', 'She knows every line, also the ones nobody wrote.', 'en', 'fiction', 'thriller', 'tense', 'peach', false, '13_plus'),
 (24, 'Rain Has a Schedule', 'Science fiction about a very punctual cloud.', 'en', 'fiction', 'science_fiction', 'cosy', 'mint', true, 'all_ages'),
 (25, 'The Glass Harbour', 'Boats arrive at night and never cast a shadow.', 'en', 'fiction', 'fantasy', 'romantic', 'sky', false, 'all_ages'),
 (26, 'Soup for Strangers', 'A recipe, a street and everybody who ever sat down.', 'en', 'nonfiction_essays', 'food_writing', 'feel_good', 'lilac', false, 'all_ages'),
 (27, 'Mam’s Radio', 'It plays the news a day early.', 'en', 'fiction', 'science_fiction', 'raw', 'peach', true, 'all_ages'),
 (28, 'Moth Season', 'A love story with very poor lighting.', 'en', 'fiction', 'romance', 'romantic', 'mint', false, '13_plus');

insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating, ai_disclosure,
  genre_slugs, mood_slugs, completion_status, first_published_at, last_chapter_published_at, created_at)
select ('00000000-0000-4000-9100-' || lpad(n::text, 12, '0'))::uuid,
  case when n % 5 = 0 then '00000000-0000-4000-8000-000000000007'::uuid else '00000000-0000-4000-8000-000000000001'::uuid end,
  'sample-' || n, title, blurb, lang, (select id from public.categories where slug = category), rating::public.story_rating, 'no_ai',
  array[genre], array[mood], case when done then 'completed' else 'ongoing' end::public.completion_status,
  now() - make_interval(days => 40 + n), now() - make_interval(hours => n * 9), now() - make_interval(days => 60)
from sample;

-- Six chapters each; the first of sample-1 is a full page of prose with the marks the reader draws.
insert into public.chapters (story_id, user_id, code, position, draft_title, published_title, draft_body, published_body,
  status, first_published_at, last_published_at, updated_at, word_count, published_word_count, layout, is_poem)
select s.id, s.user_id, 'smp' || lpad(p.n::text, 3, '0') || lpad(c::text, 2, '0'), c, t.title, t.title, b.body, b.body,
  'published', s.first_published_at + make_interval(days => c), s.first_published_at + make_interval(days => c * 5), s.first_published_at + make_interval(days => c * 5), 1200 + c * 137, 1200 + c * 137,
  case when p.category = 'poetry' then 'poem' when p.category = 'plays' then 'play' else 'prose' end, p.category = 'poetry'
from sample p join public.stories s on s.slug = 'sample-' || p.n
cross join generate_series(1, 6) c
cross join lateral (select (array['The first Thursday', 'What the walls said', '', 'Forty lamps', 'A very long chapter title about the foreman, his brother and the borrowed accordion', 'Echo'])[c] as title) t
cross join lateral (select case
  when p.category = 'poetry' then E'The tram is late.\nThe rain is not.\n\nI hold a ticket\n    like a very small umbrella.\n\n*Next stop,* says the voice,\nand means it.'
  when p.category = 'plays' then E'# Scene one\n\n*(A kitchen. The clock says ten. Nobody has eaten.)*\n\n**ILINCA:** Who took the good spoon?\n\n**RADU:** *(hiding the spoon)* What spoon?\n\n**ILINCA:** The court will come to order.'
  else E'The lamps went out at nine, as they did every Thursday, and the singing started.\n\nMara had counted forty voices on her first night. Tonight she counted **forty-one**. The last one was low and a little late, the way an echo is late, but no wall in the salt mine had ever known the words.\n\n> “Again,” said the foreman. “From the river.”\n\nSo they sang it again, from the river. Mara put down her pencil. *She had not written that verse.* Nobody had.\n\n***\n\nIn the morning there were footprints in the salt, small ones, going the wrong way.\n\n## Below the third gallery\n\nThe foreman kept a list of things that should not be there:\n\n- a window\n- the smell of apples\n- a child’s glove, still warm\n\nHe read it to the new men on their first day. He never said which of them he had seen for himself, and nobody had the courage to ask. The lift went down for eleven minutes. After the ninth minute people stopped talking.\n\n“You’ll hear it,” he said. “Everybody hears it. The trick is not to answer.”\n\nMara had answered on the very first night.' end as body) b;

-- Reads, so the lists have an order and "Trending" isn't empty.
insert into public.chapter_reads (chapter_id, read_on, total)
select id, current_date - d, 60 - position * 5 + d from public.chapters cross join generate_series(0, 6) d where code like 'smp%';
insert into public.story_scores (story_id, score) select id, 100 - substr(slug, 8)::int from public.stories where slug like 'sample-%';

-- `teacher` is the reader in the pictures: she follows a writer, is in the middle of a chapter and
-- keeps three stories in Reading, one finished and a bookshelf.
insert into public.follows_users (user_id, followed_user_id)
values ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000001');
insert into public.library_entries (user_id, story_id, shelf)
select '00000000-0000-4000-8000-000000000007', id, case when slug = 'sample-3' then 'finished' else 'reading' end::public.library_shelf
from public.stories where slug in ('sample-1', 'sample-2', 'sample-3', 'sample-4');
insert into public.reading_positions (user_id, story_id, chapter_id, percent, furthest_percent, device_kind)
select '00000000-0000-4000-8000-000000000007', c.story_id, c.id, 40, 40, 'phone'
from public.chapters c where c.code in ('smp00103', 'smp00201', 'smp00402');
insert into public.reading_lists (id, user_id, name)
values ('00000000-0000-4000-9200-000000000001', '00000000-0000-4000-8000-000000000007', 'For a rainy Sunday');
insert into public.reading_list_stories (list_id, user_id, story_id)
select '00000000-0000-4000-9200-000000000001', '00000000-0000-4000-8000-000000000007', id
from public.stories where slug in ('sample-5', 'sample-8', 'sample-11', 'sample-12');

-- She writes too: one chapter to go on with, one with a list that only the website can change, and a
-- story without a chapter (S1-E16-13).
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status, word_count, draft_version, draft_saved_at)
select s.id, s.user_id, d.code, 7, d.title, d.body, 'draft', d.words, 3, now() - d.age
from (values
  ('sample-5', 'smp00507', 'The night porter', 88, interval '2 hours', E'The lift stopped between six and seven, which was where Mrs. Pop kept her opinions.\n\n“Again,” said the voice from above. It was *not* a question.\n\n***\n\nBy ten the porter had found the key, the torch and **both** of the missing cats. He had not found the eleventh floor. The stairs went up from ten and arrived on twelve, and nobody in the building would say since when.\n\nHe wrote it in the book. Someone had already written it, in his own hand, on every page since March.'),
  ('sample-10', 'smp01007', 'Openings I have lost with', 42, interval '3 days', E'My opponent is nine. She has a system.\n\n- the Italian, twice before breakfast\n- the London, with a biscuit\n- one that she calls the Goose\n\nI asked her where the Goose came from. *“From losing,”* she said. “You should have several by now.”')
) as d(slug, code, title, words, age, body) join public.stories s on s.slug = d.slug;
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, ai_disclosure, created_at)
select '00000000-0000-4000-9100-000000000099', '00000000-0000-4000-8000-000000000007', 'sample-99', 'Postcards from the Depot', 'en',
  id, 'all_ages', 'no_ai', now() - interval '1 day' from public.categories where slug = 'fiction';

-- The skipped triggers also fill what Search looks in, so it is filled here.
select public.rebuild_story_search_documents();

commit;
