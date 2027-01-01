/*
 * Migration: the last lines that called something "private" (S1-E11-133; epic S1-E11).
 *
 * Why: the moderation team can open a story, a plan or an archive when a report or a safety case needs it,
 * so "private" and "only you" promise too much. S1-E11-128 changed the lines about drafts; these are the
 * lines that were left. LEGAL said yes to each English line on 1 Jan 2027; the nine other languages are
 * by the LANGUAGES thread.
 * What it does:
 *   1. /c/write, /c/story-atlas and /c/cookbooks: a new version of each page from today. On the Story
 *      Atlas page the description that search engines show changes too;
 *   2. two Help pages (how-to-story-atlas, how-to-choose-who-reads): new versions.
 * What stays: only a line that is word for word the old one changes, so words that staff changed stay. The
 *   version before stays in the history. Running the file twice adds nothing.
 * What reads the result: landing_page() and website_content(). The same words in the interface are in
 *   src/locales/.
 * Tested in: supabase/tests/database/754-last-private-lines.test.sql.
 */

-- One row is one phrase in one place, in one language. block_id is the block of a landing page, or
-- "search" for the words that search engines show; a Help page has one text, its body.
create temporary table private_lines (
  page_kind text not null,
  page_key text not null,
  block_id text not null,
  field_name text not null,
  language_code text not null,
  old_words text not null,
  new_words text not null
);

insert into private_lines
  (page_kind, page_key, block_id, field_name, language_code, old_words, new_words)
values
  ('landing_page', 'write', 'write-atlas', 'body', 'en',
   $t$It stays private until a part is turned on for readers.$t$,
   $t$Other members can't see it until a part is turned on for readers.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'ro',
   $t$Rămâne privat până când arăți o parte cititorilor.$t$,
   $t$Ceilalți membri nu îl văd până când arăți o parte cititorilor.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'sv',
   $t$Allt är privat tills du visar en del för läsarna.$t$,
   $t$Andra medlemmar ser inget av det förrän du visar en del för läsarna.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'nb',
   $t$Alt er privat til du viser en del for leserne.$t$,
   $t$Andre medlemmer ser ikke noe av det før du viser en del for leserne.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'da',
   $t$Alt er privat, indtil du viser en del for læserne.$t$,
   $t$Andre medlemmer kan ikke se noget af det, før du viser en del for læserne.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'de',
   $t$Alles bleibt privat, bis du einen Bereich für Lesende freigibst.$t$,
   $t$Andere Mitglieder sehen nichts davon, bevor du einen Bereich für Lesende freigibst.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'fr',
   $t$Tout reste privé jusqu’à ce que tu ouvres une partie au public.$t$,
   $t$Les autres membres n’en voient rien avant que tu ouvres une partie au public.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'es',
   $t$Todo es privado hasta que abras una parte a los lectores.$t$,
   $t$Los demás miembros no ven nada de eso hasta que abras una parte a los lectores.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'it',
   $t$Tutto è privato finché non apri una parte ai lettori.$t$,
   $t$Gli altri membri non vedono niente finché non apri una parte ai lettori.$t$),
  ('landing_page', 'write', 'write-atlas', 'body', 'pt',
   $t$Tudo é privado até você abrir uma parte para os leitores.$t$,
   $t$Os outros membros não veem nada disso até você abrir uma parte para os leitores.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'en',
   $t$The plan stays private until an area is turned on for readers.$t$,
   $t$Other members can't see the plan until an area is turned on for readers.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'ro',
   $t$Planul rămâne privat până când arăți o parte cititorilor.$t$,
   $t$Ceilalți membri nu văd planul până când arăți o parte cititorilor.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'sv',
   $t$Planen är privat tills du visar en del för läsarna.$t$,
   $t$Andra medlemmar ser inte planen förrän du visar en del för läsarna.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'nb',
   $t$Planen er privat til du viser en del for leserne.$t$,
   $t$Andre medlemmer ser ikke planen før du viser en del for leserne.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'da',
   $t$Planen er privat, indtil du viser en del for læserne.$t$,
   $t$Andre medlemmer kan ikke se planen, før du viser en del for læserne.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'de',
   $t$Der Plan bleibt privat, bis du einen Bereich für Lesende freigibst.$t$,
   $t$Andere Mitglieder sehen den Plan nicht, bevor du einen Bereich für Lesende freigibst.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'fr',
   $t$Le plan reste privé jusqu’à ce que tu ouvres une partie au public.$t$,
   $t$Les autres membres ne voient pas le plan avant que tu ouvres une partie au public.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'es',
   $t$El plan es privado hasta que abras una parte a los lectores.$t$,
   $t$Los demás miembros no ven el plan hasta que abras una parte a los lectores.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'it',
   $t$Il piano è privato finché non apri una parte ai lettori.$t$,
   $t$Gli altri membri non vedono il piano finché non apri una parte ai lettori.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-share', 'body', 'pt',
   $t$O plano é privado até você abrir uma parte para os leitores.$t$,
   $t$Os outros membros não veem o plano até você abrir uma parte para os leitores.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'en',
   $t$The plan stays private until you turn an area on for readers.$t$,
   $t$Other members can't see the plan until an area is turned on for readers.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'ro',
   $t$Planul rămâne privat până activezi o zonă pentru cititori.$t$,
   $t$Ceilalți membri nu văd planul până activezi o zonă pentru cititori.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'sv',
   $t$Planen är privat tills du visar en del för läsarna.$t$,
   $t$Andra medlemmar ser inte planen förrän du visar en del för läsarna.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'nb',
   $t$Planen er privat til du viser en del for leserne.$t$,
   $t$Andre medlemmer ser ikke planen før du viser en del for leserne.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'da',
   $t$Planen er privat, indtil du viser en del for læserne.$t$,
   $t$Andre medlemmer kan ikke se planen, før du viser en del for læserne.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'de',
   $t$Der Plan bleibt privat, bis du einen Bereich für Lesende freigibst.$t$,
   $t$Andere Mitglieder sehen den Plan nicht, bevor du einen Bereich freigibst.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'fr',
   $t$Le plan reste privé jusqu’à ce que tu en ouvres une partie.$t$,
   $t$Les autres membres n’en voient rien avant que tu en ouvres une partie.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'es',
   $t$El plan es privado hasta que abras una parte a los lectores.$t$,
   $t$Los demás miembros no ven el plan hasta que abras una parte.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'it',
   $t$Il piano è privato finché non apri una parte ai lettori.$t$,
   $t$Gli altri membri non vedono il piano finché non apri una parte ai lettori.$t$),
  ('landing_page', 'story-atlas', 'search', 'description', 'pt',
   $t$O plano é privado até você abrir uma parte para os leitores.$t$,
   $t$Os outros membros não veem o plano até você abrir uma parte.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'en',
   $t$A single character or place can stay private.$t$,
   $t$A single character or place can stay hidden from readers.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'ro',
   $t$Un singur personaj sau loc poate rămâne privat.$t$,
   $t$Poți ascunde de cititori și un singur personaj sau loc.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'sv',
   $t$En enskild karaktär eller plats kan förbli privat.$t$,
   $t$En enskild karaktär eller plats kan förbli dold för läsarna.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'nb',
   $t$En enkelt karakter eller et enkelt sted kan forbli privat.$t$,
   $t$En enkelt karakter eller et enkelt sted kan forbli skjult for leserne.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'da',
   $t$En enkelt karakter eller et enkelt sted kan forblive privat.$t$,
   $t$En enkelt karakter eller et enkelt sted kan forblive skjult for læserne.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'de',
   $t$Eine einzelne Figur oder ein Ort kann privat bleiben.$t$,
   $t$Eine einzelne Figur oder ein Ort kann für Lesende verborgen bleiben.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'fr',
   $t$Un personnage ou un lieu peut rester privé.$t$,
   $t$Un personnage ou un lieu peut rester caché au public.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'es',
   $t$Un personaje o un lugar puede seguir siendo privado.$t$,
   $t$Un personaje o un lugar puede seguir oculto para los lectores.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'it',
   $t$Un singolo personaggio o luogo può restare privato.$t$,
   $t$Un singolo personaggio o luogo può restare nascosto ai lettori.$t$),
  ('landing_page', 'story-atlas', 'story-atlas-questions', 'items', 'pt',
   $t$Um personagem ou um lugar pode continuar privado.$t$,
   $t$Um personagem ou um lugar pode continuar oculto para os leitores.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'en',
   $t$Until then it stays private.$t$,
   $t$Until then, other members can't see it.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'ro',
   $t$Până atunci rămâne privată.$t$,
   $t$Până atunci, ceilalți membri nu o văd.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'sv',
   $t$Fram till dess är det privat.$t$,
   $t$Fram till dess kan andra medlemmar inte se det.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'nb',
   $t$Til da er den privat.$t$,
   $t$Til da kan andre medlemmer ikke se den.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'da',
   $t$Indtil da er den privat.$t$,
   $t$Indtil da kan andre medlemmer ikke se den.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'de',
   $t$Bis dahin bleibt es privat.$t$,
   $t$Bis dahin können andere Mitglieder es nicht sehen.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'fr',
   $t$En attendant, elle reste privée.$t$,
   $t$En attendant, les autres membres ne la voient pas.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'es',
   $t$Hasta entonces es privada.$t$,
   $t$Hasta entonces, los demás miembros no la ven.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'it',
   $t$Fino ad allora resta privata.$t$,
   $t$Fino ad allora gli altri membri non la vedono.$t$),
  ('landing_page', 'cookbooks', 'cookbooks-questions', 'items', 'pt',
   $t$Até lá, ela é privada.$t$,
   $t$Até lá, os outros membros não a veem.$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'en',
   $t$The plan stays private until an area is turned on under **Readers**$t$,
   $t$Other members can't see the plan until an area is turned on under **Readers**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'ro',
   $t$Planul rămâne privat până pornești o zonă la **Cititori**$t$,
   $t$Ceilalți membri nu văd planul până pornești o zonă la **Cititori**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'sv',
   $t$Planen är privat tills du slår på en del under **Läsare**$t$,
   $t$Andra medlemmar ser inte planen förrän du slår på en del under **Läsare**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'nb',
   $t$Planen er privat til du slår på en del under **Lesere**$t$,
   $t$Andre medlemmer ser ikke planen før du slår på en del under **Lesere**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'da',
   $t$Planen er privat, indtil et område er slået til under **Læsere**$t$,
   $t$Andre medlemmer kan ikke se planen, før et område er slået til under **Læsere**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'de',
   $t$Der Plan bleibt privat, bis du unter **Lesende** einen Bereich einschaltest$t$,
   $t$Andere Mitglieder sehen den Plan nicht, bevor du unter **Lesende** einen Bereich einschaltest$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'fr',
   $t$Le plan reste privé tant qu’aucune partie n’est activée sous **Public**$t$,
   $t$Les autres membres ne voient pas le plan tant qu’aucune partie n’est activée sous **Public**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'es',
   $t$El plan es privado hasta que se activa una parte en **Lectores**$t$,
   $t$Los demás miembros no ven el plan hasta que se activa una parte en **Lectores**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'it',
   $t$Il piano resta privato finché non attivi una sezione sotto **Lettori**$t$,
   $t$Gli altri membri non vedono il piano finché non attivi una sezione sotto **Lettori**$t$),
  ('help_page', 'how-to-story-atlas', 'help', 'body', 'pt',
   $t$O plano continua privado até você ativar uma área em **Leitores**$t$,
   $t$Os outros membros não veem o plano até você ativar uma área em **Leitores**$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'en',
   $t$only the writer can read it, even with chapters out.$t$,
   $t$other members can't read it, even with chapters out.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'ro',
   $t$o citește doar cine a scris-o, chiar cu capitole publicate.$t$,
   $t$ceilalți membri nu o pot citi, chiar cu capitole publicate.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'sv',
   $t$bara skribenten kan läsa, även om kapitel är ute.$t$,
   $t$andra medlemmar kan inte läsa den, inte ens när kapitel är ute.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'nb',
   $t$bare skribenten kan lese den, også når kapitler er publisert.$t$,
   $t$andre medlemmer kan ikke lese den, heller ikke når kapitler er publisert.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'da',
   $t$kun skribenten kan læse den, også selv om der er kapitler ude.$t$,
   $t$andre medlemmer kan ikke læse den, heller ikke når der er kapitler ude.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'de',
   $t$Nur du kannst sie lesen, auch wenn schon Kapitel veröffentlicht sind.$t$,
   $t$Andere Mitglieder können sie nicht lesen, auch wenn schon Kapitel veröffentlicht sind.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'fr',
   $t$personne d’autre que toi ne peut la lire, même avec des chapitres parus.$t$,
   $t$les autres membres ne peuvent pas la lire, même avec des chapitres parus.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'es',
   $t$solo puedes leerla tú, aunque tenga capítulos publicados.$t$,
   $t$los demás miembros no pueden leerla, aunque tenga capítulos publicados.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'it',
   $t$può leggerla solo chi l’ha scritta, anche se ci sono capitoli pubblicati.$t$,
   $t$gli altri membri non possono leggerla, anche se ci sono capitoli pubblicati.$t$),
  ('help_page', 'how-to-choose-who-reads', 'help', 'body', 'pt',
   $t$só quem escreveu pode ler, mesmo com capítulos publicados.$t$,
   $t$os outros membros não podem ler, mesmo com capítulos publicados.$t$);


/* ---------- 1. The three landing pages ---------- */

do $migration$
declare
  page record;
  change record;
  new_content jsonb;
  text_path text[];
  content_problems text[];
begin
  for page in
    select pages.id, pages.slug, pages.page_type, live.content
    from public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.slug in ('write', 'story-atlas', 'cookbooks')
  loop
    new_content := page.content;

    -- Step 1: the new words stand where the old ones stood. A field is a text or a list of questions, so
    -- the change is made in its JSON; no phrase here holds a quote mark or a backslash.
    for change in
      select private_lines.*, (blocks.position - 1)::text as block_place
      from private_lines
      left join jsonb_array_elements(page.content -> 'blocks') with ordinality as blocks (block, position)
        on blocks.block ->> 'id' = private_lines.block_id
      where private_lines.page_kind = 'landing_page' and private_lines.page_key = page.slug
        and (private_lines.block_id = 'search' or blocks.position is not null)
    loop
      text_path := case when change.block_id = 'search'
        then array['search', change.language_code, change.field_name]
        else array['blocks', change.block_place, change.language_code, change.field_name] end;
      if strpos((new_content #> text_path)::text, change.old_words) > 0 then
        new_content := jsonb_set(new_content, text_path,
          replace((new_content #> text_path)::text, change.old_words, change.new_words)::jsonb);
      end if;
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


/* ---------- 2. Two Help pages ---------- */

-- A new version with the same first day, for the text visitors read now and for any text that waits for
-- its day. A text that staff changed or took down stays as it is (the same rule as S1-E11-128).
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, show_until, published_at)
select shown.content_kind, shown.entry_key, shown.market_code, shown.language_code,
  jsonb_set(shown.content, '{body}',
    to_jsonb(replace(shown.content ->> 'body', private_lines.old_words, private_lines.new_words))),
  'published', shown.show_from, shown.show_until, clock_timestamp()
from private_lines
cross join lateral (
  -- The newest text of each first day, from the one that shows today on.
  select distinct on (versions.show_from) versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'help_page' and versions.entry_key = private_lines.page_key
    and versions.language_code = private_lines.language_code and versions.market_code is null
    and versions.status = 'published'
    and versions.show_from >= coalesce((
      select max(started.show_from) from public.cms_versions as started
      where started.content_kind = 'help_page' and started.entry_key = private_lines.page_key
        and started.language_code = private_lines.language_code and started.market_code is null
        and started.status = 'published' and started.show_from <= public.romania_today()), '-infinity')
  order by versions.show_from, versions.published_at desc
) as shown
where private_lines.page_kind = 'help_page' and shown.user_id is null and not shown.is_removal
  and strpos(shown.content ->> 'body', private_lines.old_words) > 0;

drop table private_lines;
