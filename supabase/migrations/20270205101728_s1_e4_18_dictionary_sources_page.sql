-- Migration: the Help page "Where word meanings come from" (story S1-E4-18).
-- What it does:
--   1. publishes the help page /help/dictionary-sources in the ten site languages. Open English WordNet is licensed
--      CC BY 4.0, which asks for the source, the license and what was changed (Laura, 1 Jan 2027:
--      a line under each definition, and once more on one page with every source);
--   2. puts it in the group "Read", after "Comments, likes and reactions".
-- Every language at once, because every Help page is complete in every open language (S1-E18).
-- A new source (a new language) is added to this page when it opens, never before.
-- Tested in: supabase/tests/database/782-dictionary-sources-help-page.test.sql.

/* ---------- 1. The page ---------- */

/*
 * publish_dictionary_sources_page: a temporary function, gone at the end of this file.
 * Publishes the page once in one language, with the checks that Publish in the editor runs. A page
 * that already exists at this address in that language is left alone.
 * Inputs: the language, the section, the title and the text.
 * Errors: raises check_violation when the page would not pass Publish.
 */
create function pg_temp.publish_dictionary_sources_page(page_language text, page_section text,
  page_title text, page_body text)
returns void
language plpgsql
as $$
declare
  page public.cms_versions;
  content_problems text[];
begin
  -- Step 1: run only once, and never over a page staff wrote.
  if exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = 'help_page' and versions.entry_key = 'dictionary-sources'
      and versions.language_code = page_language
  ) then
    return;
  end if;
  page.content_kind := 'help_page';
  page.entry_key := 'dictionary-sources';
  page.language_code := page_language;
  page.content := jsonb_build_object(
    'title', page_title, 'section', page_section, 'isLegal', false, 'body', page_body);
  -- Step 2: the same checks as Publish in the editor.
  content_problems := public.cms_content_problems(page);
  if cardinality(content_problems) > 0 then
    raise exception 'The dictionary sources page in % has problems: %', page_language, content_problems
      using errcode = 'check_violation';
  end if;
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  values (page.content_kind, page.entry_key, null, page.language_code, page.content,
    'published', public.romania_today(), clock_timestamp());
end;
$$;

-- English first: it is the page every other language was translated from.
select pg_temp.publish_dictionary_sources_page(pages.code, pages.section, pages.title, pages.body)
from (values
  ('en', $t$Read$t$, $t$Where word meanings come from$t$,
   $t$In a story written in English you can see what a word means. On a computer, select one word, for example with a double click. On a phone or tablet, press and hold the word. A small card shows up to three meanings, with the source under them.

## Open English WordNet

English meanings come from [Open English WordNet](https://en-word.net/), based on Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## What we changed

- We keep each word, its type (noun, verb, adjective or adverb), up to three definitions of each type and its irregular forms, such as "ran" for "run".
- The card shows at most three definitions in all.
- We leave out the example sentences, and some words and meanings.
- We do not rewrite the definitions.

The makers of Open English WordNet do not check or recommend this site.
$t$),
  ('ro', $t$Citește$t$, $t$De unde vin sensurile cuvintelor$t$,
   $t$Într-o povestire scrisă în engleză poți vedea ce înseamnă un cuvânt. Pe calculator, selectează un singur cuvânt, de exemplu cu dublu clic. Pe telefon sau tabletă, ține apăsat pe cuvânt. Un mic cartonaș arată cel mult trei sensuri, cu sursa dedesubt.

## Open English WordNet

Sensurile în engleză vin de la [Open English WordNet](https://en-word.net/), bazat pe Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Ce am schimbat

- Păstrăm fiecare cuvânt, partea de vorbire (substantiv, verb, adjectiv sau adverb), cel mult trei definiții pentru fiecare și formele neregulate, de exemplu „ran” pentru „run”.
- Cartonașul arată cel mult trei definiții în total.
- Nu preluăm propozițiile de exemplu și nici unele cuvinte și sensuri.
- Nu rescriem definițiile.

Autorii Open English WordNet nu verifică și nu recomandă acest site.
$t$),
  ('sv', $t$Läs$t$, $t$Var ordförklaringarna kommer ifrån$t$,
   $t$I en berättelse på engelska kan du se vad ett ord betyder. På en dator markerar du ett enda ord, till exempel med ett dubbelklick. På en telefon eller surfplatta håller du fingret på ordet. Ett litet kort visar högst tre betydelser, med källan under.

## Open English WordNet

De engelska betydelserna kommer från [Open English WordNet](https://en-word.net/), baserad på Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Det här har vi ändrat

- Vi behåller varje ord, dess ordklass (substantiv, verb, adjektiv eller adverb), högst tre definitioner per ordklass och oregelbundna former, till exempel ”ran” för ”run”.
- Kortet visar högst tre definitioner totalt.
- Vi tar inte med exempelmeningarna och inte heller vissa ord och betydelser.
- Vi skriver inte om definitionerna.

Skaparna av Open English WordNet granskar inte och rekommenderar inte den här webbplatsen.
$t$),
  ('nb', $t$Les$t$, $t$Hvor ordforklaringene kommer fra$t$,
   $t$I en fortelling på engelsk kan du se hva et ord betyr. På en datamaskin markerer du ett ord, for eksempel med et dobbeltklikk. På en telefon eller et nettbrett holder du fingeren på ordet. Et lite kort viser opptil tre betydninger, med kilden under.

## Open English WordNet

De engelske betydningene kommer fra [Open English WordNet](https://en-word.net/), basert på Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Dette har vi endret

- Vi beholder hvert ord, ordklassen (substantiv, verb, adjektiv eller adverb), opptil tre definisjoner for hver ordklasse og uregelmessige former, for eksempel «ran» for «run».
- Kortet viser høyst tre definisjoner til sammen.
- Vi tar ikke med eksempelsetningene, og heller ikke alle ord og betydninger.
- Vi skriver ikke om definisjonene.

Skaperne av Open English WordNet kontrollerer ikke og anbefaler ikke dette nettstedet.
$t$),
  ('da', $t$Læs$t$, $t$Hvor ordforklaringerne kommer fra$t$,
   $t$I en historie på engelsk kan du se, hvad et ord betyder. På en computer markerer du et enkelt ord, for eksempel med et dobbeltklik. På en telefon eller tablet holder du fingeren på ordet. Et lille kort viser op til tre betydninger med kilden under.

## Open English WordNet

De engelske betydninger kommer fra [Open English WordNet](https://en-word.net/), baseret på Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Det har vi ændret

- Vi beholder hvert ord, ordklassen (substantiv, verbum, adjektiv eller adverbium), op til tre definitioner for hver ordklasse og uregelmæssige former, for eksempel ”ran” for ”run”.
- Kortet viser højst tre definitioner i alt.
- Vi tager ikke eksempelsætningerne med, og heller ikke alle ord og betydninger.
- Vi omskriver ikke definitionerne.

Skaberne af Open English WordNet tjekker ikke og anbefaler ikke dette websted.
$t$),
  ('de', $t$Lesen$t$, $t$Woher die Wortbedeutungen kommen$t$,
   $t$In einer englischen Geschichte kannst du sehen, was ein Wort bedeutet. Am Computer markierst du ein einzelnes Wort, zum Beispiel mit einem Doppelklick. Auf dem Handy oder Tablet hältst du das Wort gedrückt. Eine kleine Karte zeigt bis zu drei Bedeutungen, darunter die Quelle.

## Open English WordNet

Die englischen Bedeutungen stammen aus [Open English WordNet](https://en-word.net/), basierend auf Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Was wir geändert haben

- Wir übernehmen jedes Wort, seine Wortart (Substantiv, Verb, Adjektiv oder Adverb), bis zu drei Definitionen je Wortart und unregelmäßige Formen, zum Beispiel „ran“ zu „run“.
- Die Karte zeigt insgesamt höchstens drei Definitionen.
- Die Beispielsätze sowie einige Wörter und Bedeutungen lassen wir weg.
- Die Definitionen schreiben wir nicht um.

Die Macher von Open English WordNet prüfen und empfehlen diese Website nicht.
$t$),
  ('fr', $t$Lire$t$, $t$D’où viennent les définitions des mots$t$,
   $t$Dans une histoire écrite en anglais, tu peux voir ce que veut dire un mot. Sur un ordinateur, sélectionne un seul mot, par exemple avec un double-clic. Sur un téléphone ou une tablette, appuie longuement sur le mot. Une petite fiche montre jusqu’à trois sens, avec la source en dessous.

## Open English WordNet

Les sens en anglais viennent d’[Open English WordNet](https://en-word.net/), basé sur Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Ce que nous avons changé

- Nous gardons chaque mot, sa nature (nom, verbe, adjectif ou adverbe), jusqu’à trois définitions pour chaque nature et ses formes irrégulières, par exemple « ran » pour « run ».
- La fiche montre au plus trois définitions en tout.
- Nous ne reprenons pas les phrases d’exemple, ni certains mots et sens.
- Nous ne réécrivons pas les définitions.

Les auteurs d’Open English WordNet ne vérifient pas et ne recommandent pas ce site.
$t$),
  ('es', $t$Leer$t$, $t$De dónde salen los significados de las palabras$t$,
   $t$En una historia escrita en inglés puedes ver qué significa una palabra. En un ordenador, selecciona una sola palabra, por ejemplo con doble clic. En un teléfono o una tableta, mantén pulsada la palabra. Una pequeña tarjeta muestra hasta tres significados, con la fuente debajo.

## Open English WordNet

Los significados en inglés vienen de [Open English WordNet](https://en-word.net/), basado en Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Lo que hemos cambiado

- Conservamos cada palabra, su categoría (sustantivo, verbo, adjetivo o adverbio), hasta tres definiciones de cada categoría y sus formas irregulares, como «ran» de «run».
- La tarjeta muestra como máximo tres definiciones en total.
- No incluimos las frases de ejemplo ni algunas palabras y significados.
- No reescribimos las definiciones.

Los autores de Open English WordNet no revisan ni recomiendan este sitio.
$t$),
  ('it', $t$Leggi$t$, $t$Da dove vengono i significati delle parole$t$,
   $t$In una storia scritta in inglese puoi vedere che cosa significa una parola. Al computer, seleziona una sola parola, per esempio con un doppio clic. Su telefono o tablet, tieni premuto sulla parola. Una piccola scheda mostra fino a tre significati, con la fonte sotto.

## Open English WordNet

I significati in inglese vengono da [Open English WordNet](https://en-word.net/), basato su Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Che cosa abbiamo cambiato

- Teniamo ogni parola, la sua categoria (sostantivo, verbo, aggettivo o avverbio), fino a tre definizioni per categoria e le forme irregolari, come «ran» di «run».
- La scheda mostra al massimo tre definizioni in tutto.
- Non riprendiamo le frasi di esempio, né alcune parole e alcuni significati.
- Non riscriviamo le definizioni.

Gli autori di Open English WordNet non controllano e non raccomandano questo sito.
$t$),
  ('pt', $t$Ler$t$, $t$De onde vêm os significados das palavras$t$,
   $t$Numa história escrita em inglês, você pode ver o que uma palavra significa. No computador, selecione uma única palavra, por exemplo com um clique duplo. No celular ou tablet, mantenha a palavra pressionada. Um pequeno cartão mostra até três significados, com a fonte embaixo.

## Open English WordNet

Os significados em inglês vêm do [Open English WordNet](https://en-word.net/), baseado no Princeton WordNet, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## O que mudamos

- Mantemos cada palavra, a classe gramatical (substantivo, verbo, adjetivo ou advérbio), até três definições de cada classe e as formas irregulares, como “ran” de “run”.
- O cartão mostra no máximo três definições no total.
- Não incluímos as frases de exemplo nem algumas palavras e significados.
- Não reescrevemos as definições.

Os autores do Open English WordNet não conferem nem recomendam este site.
$t$)
) as pages (code, section, title, body);

drop function pg_temp.publish_dictionary_sources_page(text, text, text, text);

/* ---------- 2. Its place on Help ---------- */

insert into public.help_page_places (entry_key, group_key, place)
values ('dictionary-sources', 'read', 6)
on conflict (entry_key) do nothing;
