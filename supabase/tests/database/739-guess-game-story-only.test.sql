-- Database test for "Guess the title" showing only text from the story (S1-E5-54; migration
-- s1_e5_54_guess_game_story_only).
-- What it proves: a chapter called Notes, Preface and the like is never quoted, in ten languages, and an
-- opening comes from the first chapter after it; staff can change the words; a paragraph with a note
-- mark, a list of chapters or words about the printed book is never the puzzle; real story text is.
-- Personas: the classics account of the seed. Test data: one classic with two chapters, gone at the end.
-- Who runs it: CI's database job.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- Only the classic of this test may answer: the seed's own are set aside.
update public.stories set hidden_in_countries = array['ZZ'] where classic_author_id is not null;
insert into public.classic_authors (name, died_year) values ('Test Writer 739', 1890);
insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
  completion_status, rating, first_published_at, last_chapter_published_at, genre_slugs, classic_author_id)
select '00000000-0000-4000-8000-000000000001', 'game-739', 'The Quiet Harbor', 'x', 'en',
  (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now(),
  array['short_stories'], (select id from public.classic_authors where name = 'Test Writer 739');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, given.code, given.place, given.title, 'x', 1, 'published', given.title,
  'On the first evening the old boatman lit his lamp, and the whole street came down to look at the water.',
  20, now()
from public.stories
cross join (values ('gam39pre', 1, 'Preface to the story'), ('gam39one', 2, 'Chapter 1')) as given (code, place, title)
where stories.slug = 'game-739';

-- Which chapters are quoted over many tries.
create function pg_temp.quoted_chapters() returns text[] language sql as $$
  select array_agg(distinct public.landing_passage('en', null) ->> 'chapter_code') from generate_series(1, 40);
$$;

select is(pg_temp.quoted_chapters(), array['gam39one'],
  'a chapter with Preface in its title is never quoted');
set local role anon;
select is((select array_agg(distinct public.first_chapter_passage('en', null) ->> 'chapter_code')
           from generate_series(1, 10)), array['gam39one'],
  'allowed: a visitor who asks for an opening gets the first chapter of the story itself');
reset role;

-- One title for each of Oscar's words in each language: none may be quoted, whatever its capitals.
create temporary table front_matter (title text) on commit drop;
insert into front_matter values
  ('CONTENTS'), ('Notes'), ('Footnotes:'), ('The Author''s Dedication'), ('Introduction'), ('Glossary'), ('Index'), ('Appendix A'),
  ('Cuprins'), ('Note'), ('Dedicație'), ('Prefaţă'), ('Introducere'), ('Glosar'), ('Anexe'),
  ('Innehåll'), ('Anmärkningar'), ('Förord'), ('Inledning'), ('Ordlista'), ('Bilaga'),
  ('Innhold'), ('Fotnoter'), ('Innledning'), ('Ordliste'), ('Tillegg'),
  ('Indhold'), ('Forord'), ('Indledning'), ('Tillæg'),
  ('Inhaltsverzeichnis'), ('Anmerkungen'), ('Widmung'), ('Vorwort'), ('Einleitung'), ('Anhang'),
  ('Table des matières'), ('Dédicace'), ('Préface'), ('Avant-propos'), ('Glossaire'), ('Appendice'),
  ('Índice'), ('Notas'), ('Dedicatoria'), ('Prefacio'), ('Introducción'), ('Glosario'), ('Apéndice'),
  ('Indice'), ('Dedica'), ('Prefazione'), ('Introduzione'), ('Glossario'),
  ('Sumário'), ('Dedicatória'), ('Prefácio'), ('Introdução'), ('Glossário'), ('Apêndice');
create function pg_temp.still_quoted() returns text language plpgsql as $$
declare
  given record;
  quoted text[] := '{}';
begin
  for given in select title from front_matter loop
    update public.chapters set published_title = given.title where code = 'gam39one';
    if public.landing_passage('en', null) is not null then
      quoted := quoted || given.title;
    end if;
  end loop;
  return nullif(array_to_string(quoted, ', '), '');
end;
$$;
select is(pg_temp.still_quoted(), null, 'notes, contents, dedications and the like stay out in all ten languages');

-- A Prologue is part of the story, and a word inside another word doesn't count.
update public.chapters set published_title = 'Prologue: the noteworthy guest' where code = 'gam39one';
select is(pg_temp.quoted_chapters(), array['gam39one'],
  'a prologue is quoted, and so is a title that only holds such a word inside a longer one');

-- Staff change the list without a release; an empty list leaves nothing out.
update public.settings set value = '[]' where key = 'guess_game_hidden_chapters';
select is(pg_temp.quoted_chapters(), array['gam39one', 'gam39pre'],
  'staff empty the list and every chapter can be quoted');
select is((select is_public from public.settings where key = 'guess_game_hidden_chapters'), false,
  'visitors can''t read the list');

-- The paragraph itself.
create temporary table paragraphs_739 (passage text, is_story boolean) on commit drop;
insert into paragraphs_739 values
  ('[43] The captain of the ship was a real person who lived in the town until the end of the war.', false),
  ('The captain of the ship [43] was a real person who lived in the town until the end of the war.', false),
  ('43. The captain of the ship was a real person who lived in the town until the end of the war.', false),
  ('The captain of the ship appears for the first time in the second edition, which the printer made in haste.', false),
  ('This paragraph was missing from the book that came out first, and a later printer put it back here.', false),
  ('Chapter one, the storm at sea. Chapter two, the island. Chapter three, the long way home to the harbor.', false),
  ('The storm at sea ........ 12 The island ........ 40 The long way home to the harbor in the winter ........ 77.', false),
  ('Dieser Text folgt der ersten Ausgabe, die der Drucker in großer Eile und mit vielen Fehlern gemacht hat.', false),
  ('Cette édition suit le manuscrit que la famille a gardé dans une armoire pendant plus de quarante ans.', false),
  ('That chapter of my life was over, and I walked down to the harbor to see whether the boat had come.', true),
  ('In 1843 the old captain came home to the harbor and never said a word about where he had been.', true),
  ('12 boats lay in the harbor that morning, and not one of them had a light in its window or a flag.', true);
select is((select string_agg(passage, ' / ') from paragraphs_739
           where not is_story and public.passage_reads_alone(passage, 'The Quiet Harbor', 'Test Writer', false)),
  null, 'notes, lists of chapters and words about the printed book are never the puzzle');
select is((select string_agg(passage, ' / ') from paragraphs_739
           where is_story and not public.passage_reads_alone(passage, 'The Quiet Harbor', 'Test Writer', false)),
  null, 'story text stays, also with one mention of a chapter or a number in it');

select * from finish();
rollback;
