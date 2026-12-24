-- Database tests for the ten corrected Help lines (story S1-E11-102; migration
-- 20270205101517_s1_e11_102_help_lines).
-- What it proves:
-- - each corrected page shows its new words, in every language the line changed in;
-- - no live Help page still shows an old line;
-- - nothing else on those pages changed: beside its version before, a page differs only in the
--   planned lines;
-- - every page still has as many lines as before, so no numbered list is broken;
-- - the version before is still in the page's history, so staff can restore it.
-- Who runs it: CI's database job. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- The new words of each changed line, with the word before and after them.
create temporary table new_words (entry_key text, language_code text, words text) on commit drop;
insert into new_words (entry_key, language_code, words) values
  ('how-to-messages', 'en',
   $h$quietly. **Decline**, in the list of requests, does the same. **No$h$),
  ('how-to-messages', 'ro',
   $h$discret. **Refuză**, din lista de cereri, face același lucru. **Nu,$h$),
  ('how-to-messages', 'sv',
   $h$det. **Avböj**, i listan med förfrågningar, gör samma sak. **Nej$h$),
  ('how-to-messages', 'nb',
   $h$det. **Avslå**, i listen over forespørsler, gjør det samme. **Nei$h$),
  ('how-to-messages', 'da',
   $h$stilhed. **Afvis**, i listen med anmodninger, gør det samme. **Nej$h$),
  ('how-to-messages', 'de',
   $h$erfährt. **Ablehnen** in der Liste der Anfragen bewirkt dasselbe. **Nein$h$),
  ('how-to-messages', 'fr',
   $h$dire. **Refuser**, dans la liste des demandes, fait la même chose. **Non$h$),
  ('how-to-messages', 'es',
   $h$avisar. **Rechazar**, en la lista de solicitudes, hace lo mismo. **No,$h$),
  ('how-to-messages', 'it',
   $h$niente. **Rifiuta**, nell’elenco delle richieste, fa la stessa cosa. **No,$h$),
  ('how-to-messages', 'pt',
   $h$avisar. **Recusar**, na lista de pedidos, faz o mesmo. **Prefiro$h$),
  ('how-to-ratings-and-labels', 'en',
   $h$is too low, they can raise it and tell you why. They never lower it. They$h$),
  ('how-to-ratings-and-labels', 'en',
   $h$for. Members never see a$h$),
  ('how-to-ratings-and-labels', 'ro',
   $h$clasificare e prea mică, o poate ridica și îți spune de ce. Nu o coboară niciodată. Nu$h$),
  ('how-to-ratings-and-labels', 'ro',
   $h$povestea. Membrii nu văd niciodată o poveste clasificată pentru o vârstă mai mare decât a lor.$h$),
  ('how-to-ratings-and-labels', 'sv',
   $h$är för låg kan moderatorn höja den och berätta varför. Moderatorn sänker den aldrig. Moderatorn$h$),
  ('how-to-ratings-and-labels', 'sv',
   $h$för. Medlemmar ser aldrig en$h$),
  ('how-to-ratings-and-labels', 'nb',
   $h$er for lav, kan de heve den og fortelle deg hvorfor. De senker den aldri. De$h$),
  ('how-to-ratings-and-labels', 'nb',
   $h$for. Medlemmer ser aldri en$h$),
  ('how-to-ratings-and-labels', 'da',
   $h$er for lav, kan moderatoren hæve den og fortælle dig hvorfor. Moderatorerne sænker den aldrig. De ændrer$h$),
  ('how-to-ratings-and-labels', 'da',
   $h$for. Medlemmer ser aldrig en$h$),
  ('how-to-ratings-and-labels', 'de',
   $h$für zu niedrig hält, kann es sie heraufsetzen und sagt dir, warum. Es setzt sie nie herab. Die$h$),
  ('how-to-ratings-and-labels', 'de',
   $h$ist. Mitglieder sehen nie eine Geschichte mit einer Altersfreigabe über ihrem eigenen$h$),
  ('how-to-ratings-and-labels', 'fr',
   $h$est trop basse, elle peut la relever et te dit pourquoi. Elle ne la baisse jamais. Elle$h$),
  ('how-to-ratings-and-labels', 'fr',
   $h$histoire. Les membres ne voient jamais une histoire classée au-dessus de leur âge.$h$),
  ('how-to-ratings-and-labels', 'es',
   $h$clasificación es demasiado baja, puede subirla y te dice por qué. Nunca la baja. Nunca$h$),
  ('how-to-ratings-and-labels', 'es',
   $h$historia. Los miembros nunca ven una$h$),
  ('how-to-ratings-and-labels', 'it',
   $h$sia troppo bassa, può alzarla e ti dice perché. Non la abbassa mai. Non$h$),
  ('how-to-ratings-and-labels', 'it',
   $h$storia. Gli iscritti non vedono mai una storia classificata per un’età superiore alla loro.$h$),
  ('how-to-ratings-and-labels', 'pt',
   $h$está baixa demais, ele pode aumentá-la e dizer o motivo a você. Ele nunca a diminui. Ele$h$),
  ('how-to-ratings-and-labels', 'pt',
   $h$história. Os membros nunca veem uma$h$),
  ('how-to-run-class-competitions', 'ro',
   $h$la **Diplome**. Fiecare$h$),
  ('how-to-start-a-story', 'en',
   $h$leave. Already have the text? Paste it from Word or Google Docs. Headings, bold, italic, quotes, lists, scene breaks and links stay.$h$),
  ('how-to-start-a-story', 'ro',
   $h$pleci. Ai deja textul? Lipește-l din Word sau Google Docs. Titlurile, aldinul, cursivul, citatele, listele, pauzele de scenă și linkurile rămân.$h$),
  ('how-to-start-a-story', 'sv',
   $h$sidan. Har du redan texten? Klistra in den från Word eller Google Dokument. Rubriker, fetstil, kursiv, citat, listor, scenbyten och länkar följer med.$h$),
  ('how-to-start-a-story', 'nb',
   $h$går. Har du teksten allerede? Lim den inn fra Word eller Google Dokumenter. Overskrifter, fet skrift, kursiv, sitater, lister, sceneskift og lenker blir med.$h$),
  ('how-to-start-a-story', 'da',
   $h$går. Har du allerede teksten? Sæt den ind fra Word eller Google Docs. Overskrifter, fed skrift, kursiv, citater, lister, sceneskift og links følger med.$h$),
  ('how-to-start-a-story', 'de',
   $h$verlässt. Du hast den Text schon? Füge ihn aus Word oder Google Docs ein. Überschriften, Fettschrift, Kursivschrift, Zitate, Listen, Szenenwechsel und Links bleiben erhalten.$h$),
  ('how-to-start-a-story', 'fr',
   $h$partir. Le texte existe déjà ? Colle-le depuis Word ou Google Docs. Les intertitres, le gras, l’italique, les citations, les listes, les changements de scène et les liens restent.$h$),
  ('how-to-start-a-story', 'es',
   $h$salir. ¿Ya tienes el texto? Pégalo desde Word o Google Docs. Se conservan los títulos, la negrita, la cursiva, las citas, las listas, los cambios de escena y los enlaces.$h$),
  ('how-to-start-a-story', 'it',
   $h$uscire. Hai già il testo? Incollalo da Word o Google Docs. Titoli, grassetto, corsivo, citazioni, elenchi, stacchi di scena e link restano.$h$),
  ('how-to-start-a-story', 'pt',
   $h$“Salvo”. Já tem o texto? Cole do Word ou do Google Docs. Títulos, negrito, itálico, citações, listas, quebras de cena e links continuam lá.$h$),
  ('how-to-use-the-library', 'en',
   $h$private. **Public** shows$h$),
  ('how-to-use-the-library', 'ro',
   $h$privat. **Public** arată$h$),
  ('how-to-use-the-library', 'sv',
   $h$privat. **Offentlig** visar$h$),
  ('how-to-use-the-library', 'nb',
   $h$privat. **Offentlig** viser$h$),
  ('how-to-use-the-library', 'da',
   $h$privat. **Offentlig** viser$h$),
  ('how-to-use-the-library', 'de',
   $h$Bei **Öffentlich** sind$h$),
  ('how-to-use-the-library', 'fr',
   $h$privée. **Publique** montre$h$),
  ('how-to-use-the-library', 'es',
   $h$privada. **Pública** muestra$h$),
  ('how-to-use-the-library', 'it',
   $h$privata. **Pubblica** mostra$h$),
  ('how-to-use-the-library', 'pt',
   $h$privada. **Pública** mostra$h$),
  ('how-to-write-poems-plays-and-translations', 'en',
   $h$cast at the start of the chapter.$h$),
  ('how-to-write-poems-plays-and-translations', 'ro',
   $h$distribuția la începutul capitolului.$h$),
  ('how-to-write-poems-plays-and-translations', 'sv',
   $h$rollistan i början av kapitlet.$h$),
  ('how-to-write-poems-plays-and-translations', 'nb',
   $h$personlisten i begynnelsen av kapittelet.$h$),
  ('how-to-write-poems-plays-and-translations', 'da',
   $h$rollelisten i begyndelsen af kapitlet.$h$),
  ('how-to-write-poems-plays-and-translations', 'de',
   $h$Besetzung am Anfang des Kapitels.$h$),
  ('how-to-write-poems-plays-and-translations', 'fr',
   $h$voit au début du chapitre.$h$),
  ('how-to-write-poems-plays-and-translations', 'es',
   $h$ven al principio del capítulo.$h$),
  ('how-to-write-poems-plays-and-translations', 'it',
   $h$personaggi all’inizio del capitolo.$h$),
  ('how-to-write-poems-plays-and-translations', 'pt',
   $h$elenco no início do capítulo.$h$),
  ('inbox-and-notifications', 'en',
   $h$to 07:00. Settings says which clock they follow.$h$),
  ('inbox-and-notifications', 'ro',
   $h$acoperă 22:00–07:00. În Setări scrie după ce oră merg.$h$),
  ('inbox-and-notifications', 'sv',
   $h$till 07.00. I inställningarna står det vilken klocka de följer.$h$),
  ('inbox-and-notifications', 'nb',
   $h$til 07.00. I innstillingene står det hvilken klokke de følger.$h$),
  ('inbox-and-notifications', 'da',
   $h$til 07.00. I indstillingerne står der, hvilket ur de følger.$h$),
  ('inbox-and-notifications', 'de',
   $h$07:00 Uhr. In den Einstellungen steht, nach welcher Uhr sie sich richten.$h$),
  ('inbox-and-notifications', 'fr',
   $h$h 00. Les paramètres indiquent quelle horloge elles suivent.$h$),
  ('inbox-and-notifications', 'es',
   $h$las 7:00. En **Configuración** se indica qué reloj siguen.$h$),
  ('inbox-and-notifications', 'it',
   $h$alle 07:00. Nelle impostazioni c’è scritto quale orologio seguono.$h$),
  ('inbox-and-notifications', 'pt',
   $h$às 07:00. As configurações dizem qual relógio elas seguem.$h$),
  ('rules-walkthrough-1-kindness', 'en',
   $h$There is a real person behind every story here. Say$h$),
  ('rules-walkthrough-1-kindness', 'ro',
   $h$În spatele fiecărei povești de aici e un$h$),
  ('rules-walkthrough-1-kindness', 'sv',
   $h$Bakom varje berättelse här finns en$h$),
  ('rules-walkthrough-1-kindness', 'nb',
   $h$Det står et virkelig menneske bak hver fortelling her. Si$h$),
  ('rules-walkthrough-1-kindness', 'da',
   $h$Der står et rigtigt menneske bag hver fortælling her. Fortæl,$h$),
  ('rules-walkthrough-1-kindness', 'de',
   $h$Hinter jeder Geschichte hier steht ein echter Mensch. Sag,$h$),
  ('rules-walkthrough-1-kindness', 'fr',
   $h$Derrière chaque histoire ici, il y a une$h$),
  ('rules-walkthrough-1-kindness', 'es',
   $h$Detrás de cada historia de aquí hay una$h$),
  ('rules-walkthrough-1-kindness', 'it',
   $h$Dietro ogni storia qui c’è una$h$),
  ('rules-walkthrough-1-kindness', 'pt',
   $h$Por trás de cada história aqui há uma$h$),
  ('writers-rights', 'en',
   $h$else. If we ever want to, we ask you first, separately and in writing. One exception: if a story is reported and our moderators can't read its language, a machine may translate it for them, only to decide on the report. We don't use it to train AI, and we don't let anyone else do it.$h$),
  ('writers-rights', 'ro',
   $h$altcuiva. Dacă vom vrea vreodată asta, te întrebăm înainte, separat și în scris. O singură excepție: dacă o poveste este raportată și moderatorii noștri nu îi cunosc limba, textul poate fi tradus automat pentru ei, doar ca să poată decide asupra raportării. Nu o folosim ca să antrenăm AI și nu lăsăm pe nimeni altcineva să o facă.$h$);

-- Each changed page as it is live, beside the version that was live before it.
create temporary table page_pairs on commit drop as
  select live.entry_key, live.language_code, live.content ->> 'body' as body_now,
    (select earlier.content ->> 'body' from public.cms_versions as earlier
     where earlier.content_kind = 'help_page' and earlier.entry_key = live.entry_key
       and earlier.language_code = live.language_code and earlier.market_code is null
       and earlier.status = 'published' and earlier.id <> live.id
     order by earlier.show_from desc, earlier.published_at desc limit 1) as body_before
  from (
    select distinct on (versions.entry_key, versions.language_code) versions.*
    from public.cms_versions as versions
    where versions.content_kind = 'help_page' and versions.status = 'published'
      and versions.market_code is null
    order by versions.entry_key, versions.language_code, versions.show_from desc,
      versions.published_at desc
  ) as live
  where exists (select 1 from new_words where new_words.entry_key = live.entry_key
    and new_words.language_code = live.language_code);

/* ---------- 1. The new words are there ---------- */

select is(
  (select string_agg(new_words.entry_key || ' ' || new_words.language_code, ', ')
   from new_words
   where not exists (select 1 from public.cms_live_versions('help_page') as live
     where live.entry_key = new_words.entry_key and live.language_code = new_words.language_code
       and live.market_code is null and strpos(live.content ->> 'body', new_words.words) > 0)),
  null, 'every corrected line is live in its language');
select is((select count(distinct new_words.language_code)::integer from new_words), 10,
  'in all ten languages');

/* ---------- 2. The old words are gone ---------- */

select is(
  (select string_agg(live.entry_key || ' ' || live.language_code, ', ')
   from public.cms_live_versions('help_page') as live
   where live.content ->> 'body' ~ (
     'Nobody sees a story rated|Nimeni nu vede o poveste clasificată|07:00, Romanian time|07:00, ora României|'
     || 'was written by a real person|Anyone with the link[*][*]|Oricine are linkul[*][*]|'
     || 'cast on the story page|distribuția pe pagina poveștii|la [*][*]Certificate[*][*]')),
  null, 'no live Help page holds one of the old lines');
select ok(
  (select bool_and(strpos(live.content ->> 'body', words.asks) < strpos(live.content ->> 'body', words.trains))
   from public.cms_live_versions('help_page') as live
   join (values ('en', 'If we ever want to, we ask you first', 'We don''t use it to train AI'),
                ('ro', 'Dacă vom vrea vreodată asta', 'Nu o folosim ca să antrenăm AI'))
     as words (language_code, asks, trains) on words.language_code = live.language_code
   where live.entry_key = 'writers-rights'),
  'Writers'' rights says "we ask you first" before the exception, so it is not about AI');

/* ---------- 3. Nothing else changed ---------- */

select is(
  (select string_agg(pairs.entry_key || ' ' || pairs.language_code, ', ')
   from page_pairs as pairs
   where (select count(*) from string_to_table(pairs.body_now, E'\n') with ordinality as now_lines (line, place)
          join string_to_table(pairs.body_before, E'\n') with ordinality as old_lines (line, place) using (place)
          where now_lines.line <> old_lines.line)
      <> (select count(*) from new_words where new_words.entry_key = pairs.entry_key
          and new_words.language_code = pairs.language_code)),
  null, 'only the planned lines differ from the version before');
select is(
  (select string_agg(pairs.entry_key || ' ' || pairs.language_code, ', ') from page_pairs as pairs
   where cardinality(string_to_array(pairs.body_now, E'\n'))
      <> cardinality(string_to_array(pairs.body_before, E'\n'))),
  null, 'each page keeps its number of lines');
select is((select count(*)::integer from page_pairs where body_before is null), 0,
  'the version before each page is still in its history');

select * from finish();
rollback;
