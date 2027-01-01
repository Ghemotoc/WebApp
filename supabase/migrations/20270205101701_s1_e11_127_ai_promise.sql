/*
 * Migration: the site's promise about AI, in three friendlier texts (S1-E11-127; epic S1-E11).
 *
 * Why: people look for a writing site that doesn't use AI to write or train on their stories (Robert,
 * 31 Dec 2026, 18:25 UTC: "maybe most pages somehow should bring this back"). Robert chose these words on
 * 1 Jan 2027, 09:54 UTC. English by Arthur (COPY) with LEGAL's yes, nine languages by Robin (LANGUAGES).
 * What it does, in ten languages:
 *   1. the answer to "Are stories used to train AI?" (Home and Help) is new and keeps its link to the
 *      Terms. Its question, its place and its legal mark stay;
 *   2. /c/write gets "Is my writing used to train AI?" as its last question;
 *   3. /c/where-to-post-your-writing has that question already and gets the same answer.
 * The first of the three texts, the line in the footer, is interface text (common.json, footer.aiPromise).
 * What stays: every other word on these pages. The version before stays in the history. Running the file
 *   twice adds nothing.
 * What reads the result: website_content() and landing_page().
 * Errors: raises check_violation when a page would not pass the checks that Publish runs.
 * Undo: publish the version before it again in Staff > Website.
 * Tested in: supabase/tests/database/758-ai-promise.test.sql.
 */

-- The words, one row for each language.
create temporary table ai_promise_words (
  language_code text primary key,
  home_answer text not null,
  write_question text not null,
  write_answer text not null
);
insert into ai_promise_words (language_code, home_answer, write_question, write_answer)
values
  ('en',
   $t$No, never. We don't use your stories to train AI, and we never sell them or give them to anybody for that. We also tell AI crawlers, the programs that collect text from websites, to stay out of your chapters. The front page of a story stays open, with its title, blurb and tags, because that's how readers find it.$t$,
   $t$Is my writing used to train AI?$t$,
   $t$No, we never use your stories to train AI. The editor has no AI that writes for you either, because we'd love to see what your own imagination comes up with. But we know AI is a tool, and it helps different people in different ways. So if it helped you with a story, say so when you post it, and readers see it on the label.$t$),
  ('ro',
   $t$Nu, niciodată. Nu folosim poveștile tale ca să antrenăm AI și nu le vindem și nu le dăm niciodată nimănui pentru asta. Le spunem și crawlerelor AI, programele care adună texte de pe site-uri, să nu intre în capitolele tale. Pagina de prezentare a unei povești rămâne deschisă, cu titlul, descrierea și etichetele, pentru că așa o găsesc cititorii.$t$,
   $t$Textele mele sunt folosite ca să antreneze AI?$t$,
   $t$Nu, nu folosim niciodată poveștile tale ca să antrenăm AI. Nici editorul nu are vreun AI care să scrie în locul tău, pentru că ne-ar plăcea să vedem ce iese din imaginația ta. Dar știm că AI e un instrument și că îi ajută pe oameni în feluri diferite. Așa că, dacă te-a ajutat la o poveste, spune asta când o publici, iar cititorii văd pe etichetă.$t$),
  ('sv',
   $t$Nej, aldrig. Vi använder inte dina berättelser för att träna AI, och vi säljer dem aldrig och ger dem aldrig till någon för det. Vi säger också till AI-robotar, programmen som samlar in text från webbplatser, att hålla sig borta från dina kapitel. En berättelses förstasida är öppen, med titel, baksidestext och taggar, för det är så läsarna hittar den.$t$,
   $t$Används mina texter för att träna AI?$t$,
   $t$Nej, vi använder aldrig dina berättelser för att träna AI. Redigeraren har inte heller någon AI som skriver åt dig, för vi vill gärna se vad din egen fantasi hittar på. Men vi vet att AI är ett verktyg som hjälper olika människor på olika sätt. Så om AI har hjälpt dig med en berättelse säger du det när du publicerar den, och läsarna ser det i märkningen.$t$),
  ('nb',
   $t$Nei, aldri. Vi bruker ikke fortellingene dine til å trene KI, og vi selger dem aldri og gir dem aldri til noen for det. Vi ber også KI-roboter, programmene som samler inn tekst fra nettsteder, om å holde seg unna kapitlene dine. Forsiden til en fortelling er åpen, med tittel, baksidetekst og emneord, for det er slik leserne finner den.$t$,
   $t$Blir tekstene mine brukt til å trene KI?$t$,
   $t$Nei, vi bruker aldri fortellingene dine til å trene KI. Redigeringen har heller ingen KI som skriver for deg, for vi vil gjerne se hva din egen fantasi finner på. Men vi vet at KI er et verktøy som hjelper ulike mennesker på ulike måter. Så hvis KI har hjulpet deg med en fortelling, sier du fra når du publiserer den, og leserne ser det på merkingen.$t$),
  ('da',
   $t$Nej, aldrig. Vi bruger ikke dine fortællinger til at træne AI, og vi sælger dem aldrig og giver dem aldrig til nogen for det. Vi siger også til AI-robotter, de programmer, der samler tekst fra hjemmesider, at de skal holde sig væk fra dine kapitler. En fortællings forside er åben, med titel, bagsidetekst og emneord, for det er sådan, læserne finder den.$t$,
   $t$Bliver mine tekster brugt til at træne AI?$t$,
   $t$Nej, vi bruger aldrig dine fortællinger til at træne AI. Editoren har heller ingen AI, der skriver for dig, for vi vil gerne se, hvad din egen fantasi finder på. Men vi ved, at AI er et værktøj, som hjælper forskellige mennesker på forskellige måder. Så hvis AI har hjulpet dig med en fortælling, siger du det, når du publicerer den, og læserne ser det på mærkningen.$t$),
  ('de',
   $t$Nein, nie. Wir nutzen deine Geschichten nicht, um KI zu trainieren, und wir verkaufen sie nie und geben sie nie jemandem dafür. Außerdem sagen wir KI-Crawlern, also den Programmen, die Texte von Websites sammeln, dass sie sich von deinen Kapiteln fernhalten sollen. Die Startseite einer Geschichte bleibt offen, mit Titel, Klappentext und Schlagwörtern, denn so wird sie gefunden und gelesen.$t$,
   $t$Wird mit meinen Texten KI trainiert?$t$,
   $t$Nein, wir nutzen deine Geschichten nie, um KI zu trainieren. Auch im Editor gibt es keine KI, die für dich schreibt, denn wir möchten sehen, was deine eigene Fantasie sich ausdenkt. Aber wir wissen, dass KI ein Werkzeug ist und Menschen auf ganz unterschiedliche Weise hilft. Wenn sie dir also bei einer Geschichte geholfen hat, sag es beim Veröffentlichen, dann steht es in der Kennzeichnung und alle sehen es beim Lesen.$t$),
  ('fr',
   $t$Non, jamais. Nous n’utilisons pas tes histoires pour entraîner une IA, nous ne les vendons jamais et nous ne les donnons jamais à personne pour cela. Nous disons aussi aux robots d’IA, les programmes qui collectent du texte sur les sites, de ne pas entrer dans tes chapitres. La page de présentation d’une histoire reste ouverte, avec son titre, son résumé et ses tags, parce que c’est comme ça que le public la trouve.$t$,
   $t$Mes textes servent-ils à entraîner une IA ?$t$,
   $t$Non, nous n’utilisons jamais tes histoires pour entraîner une IA. L’éditeur n’a pas non plus d’IA qui écrit à ta place, parce que nous avons très envie de voir ce que ta propre imagination va inventer. Mais nous savons que l’IA est un outil, et qu’elle aide chaque personne à sa façon. Alors si tu as eu son aide pour une histoire, dis-le en la publiant, et la mention le montre à la lecture.$t$),
  ('es',
   $t$No, nunca. No usamos tus historias para entrenar IA, y nunca las vendemos ni se las damos a nadie para eso. También les decimos a los rastreadores de IA, los programas que recogen texto de los sitios web, que no entren en tus capítulos. La portada de una historia sigue abierta, con su título, su sinopsis y sus etiquetas, porque así la encuentran los lectores.$t$,
   $t$¿Se usan mis textos para entrenar IA?$t$,
   $t$No, nunca usamos tus historias para entrenar IA. El editor tampoco tiene ninguna IA que escriba por ti, porque nos encantaría ver lo que se le ocurre a tu propia imaginación. Pero sabemos que la IA es una herramienta y que ayuda a cada persona de una manera distinta. Así que, si te ayudó con una historia, dilo al publicarla y los lectores lo ven en la etiqueta.$t$),
  ('it',
   $t$No, mai. Non usiamo le tue storie per addestrare l’IA, e non le vendiamo mai e non le diamo mai a nessuno per farlo. Diciamo anche ai crawler dell’IA, i programmi che raccolgono testi dai siti web, di stare fuori dai tuoi capitoli. La pagina di presentazione di una storia resta aperta, con titolo, trama e tag, perché è così che i lettori la trovano.$t$,
   $t$I miei testi servono ad addestrare l’IA?$t$,
   $t$No, non usiamo mai le tue storie per addestrare l’IA. Nemmeno l’editor ha un’IA che scrive al posto tuo, perché ci piacerebbe vedere che cosa inventa la tua immaginazione. Ma sappiamo che l’IA è uno strumento e che aiuta ogni persona in modo diverso. Quindi, se ti ha dato una mano con una storia, dillo quando la pubblichi e i lettori lo vedono sull’etichetta.$t$),
  ('pt',
   $t$Não, nunca. Não usamos suas histórias para treinar IA, e nunca as vendemos nem as damos a ninguém para isso. Também dizemos aos robôs de IA, os programas que coletam textos de sites, que fiquem fora dos seus capítulos. A página de apresentação de uma história continua aberta, com título, sinopse e tags, porque é assim que os leitores a encontram.$t$,
   $t$Meus textos servem para treinar IA?$t$,
   $t$Não, nunca usamos suas histórias para treinar IA. O editor também não tem nenhuma IA que escreva por você, porque adoraríamos ver o que a sua própria imaginação inventa. Mas sabemos que a IA é uma ferramenta e que ajuda cada pessoa de um jeito. Então, se ela ajudou você em uma história, diga isso ao publicar, e os leitores veem na etiqueta.$t$);


/* ---------- 1. Home and Help: the answer, with the link to the Terms it has today ---------- */

-- A new version with the same first day, for the text visitors read now and for any text that waits for
-- its day. The link is the last thing in the old answer, "[Terms of use](/legal/terms)".
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, show_until, published_at)
select shown.content_kind, shown.entry_key, shown.market_code, shown.language_code,
  jsonb_set(shown.content, '{answer}', to_jsonb(concat_ws(' ', words.home_answer,
    substring(shown.content ->> 'answer' from '\[[^]]+\]\(/legal/terms\)')))),
  'published', shown.show_from, shown.show_until, clock_timestamp()
from ai_promise_words as words
cross join lateral (
  -- The newest text of each first day, from the one that shows today on.
  select distinct on (versions.show_from) versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'question' and versions.entry_key = 'ai-training'
    and versions.language_code = words.language_code and versions.market_code is null
    and versions.status = 'published'
    and versions.show_from >= coalesce((
      select max(started.show_from) from public.cms_versions as started
      where started.content_kind = 'question' and started.entry_key = 'ai-training'
        and started.language_code = words.language_code and started.market_code is null
        and started.status = 'published' and started.show_from <= public.romania_today()), '-infinity')
  order by versions.show_from, versions.published_at desc
) as shown
where not shown.is_removal and strpos(shown.content ->> 'answer', words.home_answer) = 0;


/* ---------- 2 and 3. The question on /c/write and on /c/where-to-post-your-writing ---------- */

do $migration$
declare
  page record;
  words record;
  new_content jsonb;
  items_path text[];
  items jsonb;
  content_problems text[];
begin
  for page in
    select pages.id, pages.slug, pages.page_type, live.content,
      (select (blocks.position - 1)::text
       from jsonb_array_elements(live.content -> 'blocks') with ordinality as blocks (block, position)
       where blocks.block ->> 'id' in ('write-questions', 'where-questions')) as block_place
    from public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.slug in ('write', 'where-to-post-your-writing') and pages.archived_at is null
  loop
    new_content := page.content;

    -- Step 1: each language's answer. A question that is there gets the new answer in its own place; a
    -- page without it gets it at the end.
    for words in select * from ai_promise_words
    loop
      items_path := array['blocks', page.block_place, words.language_code, 'items'];
      items := new_content #> items_path;
      continue when items is null;
      if not items @> jsonb_build_array(jsonb_build_object('question', words.write_question)) then
        items := items || jsonb_build_object('question', words.write_question, 'answer', '');
      end if;
      select jsonb_agg(
        case when entries.entry ->> 'question' = words.write_question
          then entries.entry || jsonb_build_object('answer', words.write_answer)
          else entries.entry end order by entries.position)
      into items
      from jsonb_array_elements(items) with ordinality as entries (entry, position);
      new_content := jsonb_set(new_content, items_path, items);
    end loop;

    -- Step 2: a new version from today, after the same checks as Publish in the editor.
    if new_content is distinct from page.content then
      content_problems := public.landing_page_problems(page.page_type, new_content);
      if cardinality(content_problems) > 0 then
        raise exception 'The page % has problems: %', page.slug, content_problems
          using errcode = 'check_violation';
      end if;
      insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
      values (page.id, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$migration$;

drop table ai_promise_words;
