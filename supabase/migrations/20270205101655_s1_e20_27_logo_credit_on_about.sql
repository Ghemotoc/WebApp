/*
 * Migration: About us names the person who drew the cat in the logo (S1-E20-27; epic S1-E20).
 *
 * Why: the paper about the logo says we name the illustrator, and no page did (Bruno, BRAND, and
 * Laura, LEGAL, 1 Jan 2027).
 * What it does: one new version of /c/about from today. In "What's in a name", the line about the
 * sleeping cat gets one more sentence in each of the ten languages. The picture and every other word
 * stay, also words that staff changed. A line that names the illustrator already stays as it is, so
 * running it again changes nothing.
 * The sentences: English by Arthur (COPY), the other nine by Robin (LANGUAGES).
 * Who reads the result: landing_page(), which anyone may call.
 * Errors: raises check_violation when the page would not pass the checks that Publish runs.
 * Undo: publish the version before it again in Staff > Website.
 * Tested in: supabase/tests/database/751-logo-credit-on-about.test.sql.
 */

-- One sentence for each language.
create temporary table credit_sentences (language_code text primary key, sentence text not null);
insert into credit_sentences (language_code, sentence) values
  ('en', $t$Nicole Salazar Gomez drew the cat in our logo.$t$),
  ('ro', $t$Nicole Salazar Gomez a desenat pisica din logoul nostru.$t$),
  ('sv', $t$Nicole Salazar Gomez har ritat katten i vår logotyp.$t$),
  ('nb', $t$Nicole Salazar Gomez har tegnet katten i logoen vår.$t$),
  ('da', $t$Nicole Salazar Gomez har tegnet katten i vores logo.$t$),
  ('de', $t$Nicole Salazar Gomez hat die Katze in unserem Logo gezeichnet.$t$),
  ('fr', $t$Nicole Salazar Gomez a dessiné le chat de notre logo.$t$),
  ('es', $t$Nicole Salazar Gomez dibujó el gato de nuestro logotipo.$t$),
  ('it', $t$Nicole Salazar Gomez ha disegnato il gatto del nostro logo.$t$),
  ('pt', $t$Nicole Salazar Gomez desenhou o gato do nosso logotipo.$t$);

do $$
declare
  about_page record;
  new_content jsonb;
  credit record;
  text_path text[];
  old_lines text;
  new_lines text;
  content_problems text[];
begin
  select pages.id, pages.page_type, live.content into about_page
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'about' and pages.archived_at is null;
  new_content := about_page.content;

  -- Step 1: each language's line that ends in "| cat" gets its sentence after the words it has.
  for credit in
    select credit_sentences.*, (blocks.place - 1)::text as block_place
    from credit_sentences
    join jsonb_array_elements(about_page.content -> 'blocks') with ordinality as blocks (block, place)
      on blocks.block ->> 'id' = 'about-name'
  loop
    text_path := array['blocks', credit.block_place, credit.language_code, 'meanings'];
    old_lines := new_content #>> text_path;
    select string_agg(
      case when lines.line ~ '\|\s*cat\s*$' and strpos(lines.line, 'Nicole Salazar Gomez') = 0
        then regexp_replace(lines.line, '\s*\|\s*cat\s*$', '') || ' ' || credit.sentence || ' | cat'
        else lines.line end, E'\n' order by lines.place)
    into new_lines
    from regexp_split_to_table(old_lines, E'\n') with ordinality as lines (line, place);
    if new_lines is not null then
      new_content := jsonb_set(new_content, text_path, to_jsonb(new_lines));
    end if;
  end loop;

  -- Step 2: a new version from today, after the same checks as Publish in the editor.
  if new_content is distinct from about_page.content then
    content_problems := public.landing_page_problems(about_page.page_type, new_content);
    if cardinality(content_problems) > 0 then
      raise exception 'The page about has problems: %', content_problems using errcode = 'check_violation';
    end if;
    insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
    values (about_page.id, new_content, 'published', public.romania_today(), clock_timestamp());
  end if;
end;
$$;

drop table credit_sentences;
