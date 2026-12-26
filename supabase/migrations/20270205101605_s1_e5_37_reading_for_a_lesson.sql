/*
 * Migration: three lists for a lesson on the page for teachers (S1-E5-37; epic S1-E5).
 *
 * Why: a teacher finds something short to read for a class straight from /c/teachers, and search
 * engines find the lists there (Robert, 26 Dec 2026, 19:18 UTC: "Try them all if they are low impact").
 * What it does: one box with links to the Fables, Fairy tales and Short stories lists goes under the
 * first four weeks, in the ten languages of the site. It is a "more_links" block, which the page
 * builder already has, so staff can change or remove it. The words don't say that a work is suitable
 * or checked for any age: ratings work on the lists as everywhere.
 * What it leaves alone: a page that isn't live, and one that already links to the Fables list, so
 * running it again changes nothing. A version staff have planned for a later day doesn't get the box.
 * No table, rule or function changes.
 * Who reads the result: landing_page(), for /c/teachers (src/features/landing-pages/).
 */
do $migration$
declare
  reading_box constant jsonb := $json${
  "id": "teachers-reading",
  "kind": "more_links",
  "en": {"heading": "Short reading for a lesson", "links": "Fables | Small tales, often with animals | /discover/g/fables\nFairy tales | Witches, wolves and wishes | /discover/g/fairy_tales\nShort stories | To read in one sitting | /discover/g/short_stories"},
  "ro": {"heading": "Lecturi scurte pentru clasă", "links": "Fabule | Povești scurte, adesea cu animale | /discover/g/fables\nBasme | Zmei, zâne și dorințe | /discover/g/fairy_tales\nProză scurtă | De citit dintr-o suflare | /discover/g/short_stories"},
  "sv": {"heading": "Korta texter till lektionen", "links": "Fabler | Små berättelser, ofta med djur | /discover/g/fables\nSagor | Häxor, vargar och önskningar | /discover/g/fairy_tales\nNoveller | Att läsa i ett svep | /discover/g/short_stories"},
  "nb": {"heading": "Korte tekster til timen", "links": "Fabler | Små fortellinger, ofte med dyr | /discover/g/fables\nEventyr | Hekser, ulver og ønsker | /discover/g/fairy_tales\nNoveller | Kan leses i ett strekk | /discover/g/short_stories"},
  "da": {"heading": "Korte tekster til timen", "links": "Fabler | Små fortællinger, ofte med dyr | /discover/g/fables\nEventyr | Hekse, ulve og ønsker | /discover/g/fairy_tales\nNoveller | Kan læses i ét stræk | /discover/g/short_stories"},
  "de": {"heading": "Kurze Texte für den Unterricht", "links": "Fabeln | Kleine Geschichten, oft mit Tieren | /discover/g/fables\nMärchen | Hexen, Wölfe und Wünsche | /discover/g/fairy_tales\nKurzgeschichten | In einem Rutsch zu lesen | /discover/g/short_stories"},
  "fr": {"heading": "Lectures courtes pour la classe", "links": "Fables | De petits récits, souvent avec des animaux | /discover/g/fables\nContes de fées | Des sorcières, des loups et des vœux | /discover/g/fairy_tales\nNouvelles | À lire d’une traite | /discover/g/short_stories"},
  "es": {"heading": "Lecturas cortas para clase", "links": "Fábulas | Historias cortas, a menudo con animales | /discover/g/fables\nCuentos de hadas | Brujas, lobos y deseos | /discover/g/fairy_tales\nCuentos | Para leer de una sentada | /discover/g/short_stories"},
  "it": {"heading": "Letture brevi per la classe", "links": "Favole | Piccole storie, spesso con animali | /discover/g/fables\nFiabe | Streghe, lupi e desideri | /discover/g/fairy_tales\nRacconti | Da leggere tutti d’un fiato | /discover/g/short_stories"},
  "pt": {"heading": "Leituras curtas para a aula", "links": "Fábulas | Pequenas histórias, muitas vezes com animais | /discover/g/fables\nContos de fadas | Bruxas, lobos e desejos | /discover/g/fairy_tales\nContos | Para ler de uma só vez | /discover/g/short_stories"}
}$json$;
  live_page_id uuid;
  page_content jsonb;
  place integer;
  content_problems text[];
begin
  -- Step 1: the page as visitors read it now.
  select pages.id, live.content into live_page_id, page_content
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'teachers';
  if page_content is null or strpos(page_content::text, '/discover/g/fables') > 0 then
    return;
  end if;

  -- Step 2: the box goes under the four weeks; without them, above the page's last band.
  select (blocks.position - 1)::integer into place
  from jsonb_array_elements(page_content -> 'blocks') with ordinality as blocks (block, position)
  where blocks.block ->> 'kind' = 'timeline'
  limit 1;
  page_content := case
    when place is null then jsonb_insert(page_content,
      array['blocks', (jsonb_array_length(page_content -> 'blocks') - 1)::text], reading_box)
    else jsonb_insert(page_content, array['blocks', place::text], reading_box, true)
  end;

  -- Step 3: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('information', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The page for teachers has problems: %', content_problems
      using errcode = 'check_violation';
  end if;

  -- Step 4: a new version from today; the one before it stays in the history.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (live_page_id, page_content, 'published', public.romania_today(), clock_timestamp());
end;
$migration$;
