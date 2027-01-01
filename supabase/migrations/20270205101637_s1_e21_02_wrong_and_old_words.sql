/*
 * Migration: lines in Help, on the Together page and in the home page's stored text that were
 * wrong or old (S1-E21-02; epic S1-E21).
 *
 * Why: Bella's review of the links between the pages (1 Jan 2027) compared the pages with what the
 * site does.
 * What it does, each as a new version from today, in ten languages:
 *   1. Help, Change the username or avatar: no "mention", because nobody can mention a member, and
 *      the avatar button has the name it has on the page;
 *   2. Help, Covers and pictures: no Canva while its switch (canva_covers) is off. The release that
 *      switches it on brings the line back;
 *   3. Help, Story Atlas: a part can be shared with readers, so "Only you see it" says until when;
 *   4. Together, "Who moderates?": "No machine takes down what people write." (Laura and Nora);
 *   5. the home page: the parts that no page draws since the new look (NEWLOOK-3b) leave the
 *      stored text, because the site still sent them along and some of them are no longer true.
 * What stays: only words that are exactly the old ones change, so words that staff changed stay.
 *   The versions before stay in the history. Running the file twice adds nothing.
 * Words: Arthur (English) and Robin (nine languages).
 * What reads the result: published_help_pages(), landing_page() and website_content().
 * Tested in: supabase/tests/database/735-wrong-and-old-words.test.sql.
 */

/* ---------- 1. The three Help pages ---------- */

-- One row is one phrase in the text of one Help page, in one language. No new words = taken out.
create temporary table help_changes (
  entry_key text not null,
  language_code text not null,
  old_words text not null,
  new_words text not null
);

insert into help_changes (entry_key, language_code, old_words, new_words) values
  ('how-to-change-username-and-avatar', 'en', $t$People find and mention you by username.$t$,
   $t$People find you by username.$t$),
  ('how-to-change-username-and-avatar', 'en', $t$**Use initials instead**$t$,
   $t$**Use initials**$t$),
  ('how-to-story-atlas', 'en', $t$Only you see it.$t$,
   $t$Readers see nothing from it until you share a part with them.$t$),
  ('how-to-covers-and-pictures', 'en', $t$
- **Canva**: in **Story settings**, connect a Canva account and design there. Press Return in Canva to bring the cover back.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'ro', $t$După el te găsesc și te menționează ceilalți.$t$,
   $t$După el te găsesc ceilalți.$t$),
  ('how-to-story-atlas', 'ro', $t$Doar tu îl vezi.$t$,
   $t$Cititorii nu văd nimic de aici până nu le arăți o parte.$t$),
  ('how-to-covers-and-pictures', 'ro', $t$
- **Canva**: din **Setările poveștii**, conectează un cont Canva și fă coperta acolo. Apasă Return în Canva ca s-o aduci înapoi.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'sv', $t$Med användarnamnet hittar och nämner andra dig.$t$,
   $t$Med användarnamnet hittar andra dig.$t$),
  ('how-to-change-username-and-avatar', 'sv', $t$**Använd initialer i stället**$t$,
   $t$**Använd initialer**$t$),
  ('how-to-story-atlas', 'sv', $t$Bara du ser den.$t$,
   $t$Läsarna ser inget här förrän du visar dem en del.$t$),
  ('how-to-covers-and-pictures', 'sv', $t$
- **Canva**: anslut ett Canva-konto i **Berättelsens inställningar** och gör omslaget där. Tryck på Return i Canva för att få med dig omslaget tillbaka.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'nb', $t$Folk finner og nevner deg ved hjelp av brukernavnet.$t$,
   $t$Folk finner deg ved hjelp av brukernavnet.$t$),
  ('how-to-story-atlas', 'nb', $t$Bare du ser den.$t$,
   $t$Leserne ser ingenting her før du viser dem en del.$t$),
  ('how-to-covers-and-pictures', 'nb', $t$
- **Canva**: koble til en Canva-konto i **Innstillinger for fortellingen** og lag omslaget der. Trykk på Return i Canva for å hente omslaget tilbake.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'da', $t$Andre finder og nævner dig ved dit brugernavn.$t$,
   $t$Andre finder dig ved dit brugernavn.$t$),
  ('how-to-story-atlas', 'da', $t$Kun du ser den.$t$,
   $t$Læserne ser intet her, før du viser dem en del.$t$),
  ('how-to-covers-and-pictures', 'da', $t$
- **Canva**: Forbind en Canva-konto i **Indstillinger for fortællingen**, og design omslaget der. Tryk på Return i Canva for at hente det tilbage.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'de', $t$Über den Benutzernamen findet und erwähnt man dich.$t$,
   $t$Über den Benutzernamen findet man dich.$t$),
  ('how-to-change-username-and-avatar', 'de', $t$**Stattdessen Initialen verwenden**$t$,
   $t$**Initialen verwenden**$t$),
  ('how-to-story-atlas', 'de', $t$Nur du siehst ihn.$t$,
   $t$Lesende sehen hier nichts, bis du ihnen einen Teil zeigst.$t$),
  ('how-to-covers-and-pictures', 'de', $t$
- **Canva**: Verbinde in **Einstellungen der Geschichte** ein Canva-Konto und gestalte das Cover dort. Drücke in Canva auf „Zurück“, um es hierher zu holen.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'fr', $t$Le nom d’utilisateur sert à te trouver et à te mentionner.$t$,
   $t$Le nom d’utilisateur sert à te trouver.$t$),
  ('how-to-change-username-and-avatar', 'fr', $t$**Utiliser plutôt les initiales**$t$,
   $t$**Utiliser les initiales**$t$),
  ('how-to-story-atlas', 'fr', $t$Personne d’autre ne le voit.$t$,
   $t$Le public ne voit rien ici tant que tu n’en partages pas une partie.$t$),
  ('how-to-covers-and-pictures', 'fr', $t$
- **Canva** : dans **Paramètres de l’histoire**, associe un compte Canva et crée-la là-bas. Appuie sur Retourner dans Canva pour rapporter la couverture.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'es', $t$Con él te encuentran y te mencionan.$t$,
   $t$Con él te encuentran.$t$),
  ('how-to-story-atlas', 'es', $t$Solo lo ves tú.$t$,
   $t$Quienes leen no ven nada de esto hasta que compartas una parte.$t$),
  ('how-to-covers-and-pictures', 'es', $t$
- **Canva**: en **Configuración de la historia**, conecta una cuenta de Canva y diseña allí. Pulsa Volver en Canva para traer la portada.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'it', $t$Le persone ti trovano e ti menzionano con il nome utente.$t$,
   $t$Le persone ti trovano con il nome utente.$t$),
  ('how-to-story-atlas', 'it', $t$Lo vedi solo tu.$t$,
   $t$Chi legge non vede niente qui finché non condividi una parte.$t$),
  ('how-to-covers-and-pictures', 'it', $t$
- **Canva**: nelle **Impostazioni della storia**, collega un account Canva e crea lì la copertina. Premi il pulsante per tornare in Canva e la copertina arriva qui.$t$,
   $t$$t$),
  ('how-to-change-username-and-avatar', 'pt', $t$É pelo nome de usuário que as pessoas encontram e mencionam você.$t$,
   $t$É pelo nome de usuário que as pessoas encontram você.$t$),
  ('how-to-story-atlas', 'pt', $t$Só você vê.$t$,
   $t$Quem lê não vê nada aqui até você compartilhar uma parte.$t$),
  ('how-to-covers-and-pictures', 'pt', $t$
- **Canva**: nas **Configurações da história**, conecte uma conta do Canva e crie a capa lá. Para trazer a capa, pressione Voltar no Canva.$t$,
   $t$$t$);

do $migration$
declare
  page record;
  change record;
  new_body text;
begin
  for page in
    select live.* from public.cms_live_versions('help_page') as live
    where live.entry_key in (select help_changes.entry_key from help_changes)
  loop
    -- Step 1: every phrase of this page that still holds the old words, and not yet the new ones.
    new_body := page.content ->> 'body';
    for change in
      select * from help_changes
      where help_changes.entry_key = page.entry_key
        and help_changes.language_code = page.language_code
    loop
      if change.new_words = '' or strpos(new_body, change.new_words) = 0 then
        new_body := replace(new_body, change.old_words, change.new_words);
      end if;
    end loop;

    -- Step 2: one new version for the whole page, from today.
    if new_body is distinct from page.content ->> 'body' then
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (page.content_kind, page.entry_key, page.market_code, page.language_code,
        jsonb_set(page.content, '{body}', to_jsonb(new_body)),
        'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$migration$;

drop table help_changes;

/* ---------- 2. Together, "Who moderates?" ---------- */

-- One row is the last sentence of that answer, in one language.
create temporary table moderation_lines (
  language_code text not null,
  old_words text not null,
  new_words text not null
);

insert into moderation_lines (language_code, old_words, new_words) values
  ('en', $t$No machine filters what people write.$t$, $t$No machine takes down what people write.$t$),
  ('ro', $t$Niciun program nu filtrează ce scriu oamenii.$t$, $t$Niciun program nu șterge ce scriu oamenii.$t$),
  ('sv', $t$Ingen maskin filtrerar det folk skriver.$t$, $t$Ingen maskin tar bort det folk skriver.$t$),
  ('nb', $t$Ingen maskin filtrerer det folk skriver.$t$, $t$Ingen maskin fjerner det folk skriver.$t$),
  ('da', $t$Ingen maskine filtrerer det, folk skriver.$t$, $t$Ingen maskine fjerner det, folk skriver.$t$),
  ('de', $t$Keine Maschine filtert, was Menschen schreiben.$t$, $t$Keine Maschine entfernt, was Menschen schreiben.$t$),
  ('fr', $t$Aucune machine ne filtre ce que les gens écrivent.$t$, $t$Aucune machine ne retire ce que les gens écrivent.$t$),
  ('es', $t$Ninguna máquina filtra lo que la gente escribe.$t$, $t$Ninguna máquina retira lo que la gente escribe.$t$),
  ('it', $t$Nessuna macchina filtra quello che le persone scrivono.$t$, $t$Nessuna macchina rimuove quello che le persone scrivono.$t$),
  ('pt', $t$Nenhuma máquina filtra o que as pessoas escrevem.$t$, $t$Nenhuma máquina remove o que as pessoas escrevem.$t$);

do $migration$
declare
  page record;
  answer record;
  page_content jsonb;
  content_problems text[];
begin
  for page in
    select pages.id, pages.slug, live.content
    from public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.slug = 'together' and live.content is not null
  loop
    -- Step 1: the new sentence stands where the old one stood, the rest of the answer stays.
    page_content := page.content;
    for answer in
      select array['blocks', (blocks.position - 1)::text, lines.language_code, 'items',
          (items.position - 1)::text, 'answer'] as text_path,
        replace(items.item ->> 'answer', lines.old_words, lines.new_words) as new_answer
      from jsonb_array_elements(page.content -> 'blocks') with ordinality as blocks (block, position)
      join moderation_lines as lines on blocks.block ? lines.language_code
      cross join lateral jsonb_array_elements(blocks.block -> lines.language_code -> 'items')
        with ordinality as items (item, position)
      where blocks.block ->> 'kind' = 'questions'
        and strpos(items.item ->> 'answer', lines.old_words) > 0
    loop
      page_content := jsonb_set(page_content, answer.text_path, to_jsonb(answer.new_answer));
    end loop;

    -- Step 2: a new version from today, after the same checks as Publish in the editor.
    if page_content is distinct from page.content then
      content_problems := public.landing_page_problems('information', page_content);
      if cardinality(content_problems) > 0 then
        raise exception 'The page % has problems: %', page.slug, content_problems
          using errcode = 'check_violation';
      end if;
      insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
      values (page.id, page_content, 'published', public.romania_today(), clock_timestamp());
    end if;
  end loop;
end;
$migration$;

drop table moderation_lines;

/* ---------- 3. The home page's stored text ---------- */

-- A new version, from today, without the parts that no page draws. The names are the same as the
-- retired parts in cms_is_fully_translated(), plus the footer note.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  live.content - retired.part_names,
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('home_page') as live
cross join (select array['points', 'rightsCard', 'whyHeading', 'whyCards', 'safetyHeading',
  'safetyLines', 'writeBand', 'communityBand', 'firstStoryBand', 'appsBand', 'underlinedWord',
  'footerNote'] as part_names) as retired
where live.content ?| retired.part_names;
