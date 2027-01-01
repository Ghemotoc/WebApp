/*
 * Migration: the partners page with its new title "Team up with us" (story S1-E20-16; Anna's drawing,
 * approved by Robert, 31 Dec 2026: "Yes, Team up with us").
 *
 * Why: the old title, "Work with us", sounded like a job offer, and its heading "Who we work with"
 * sounded like a list of partners.
 * What it does:
 *   1. landing_block_extra_problems() knows a hero with a ball of fluff beside its words ("fluff").
 *   2. landing_icon_card_problems() knows four more icons: cap, library, pen and megaphone.
 *   3. One new version of /c/partners in ten languages. The address stays.
 * Who reads the version: landing_page(), which anyone may call.
 * Errors: raises check_violation when the version would not pass the checks that Publish runs.
 * Undo: publish the version before it again in Staff > Website.
 * Tested in: supabase/tests/database/745-team-up-with-us-page.test.sql.
 */

/* ---------- 1. The hero with a ball of fluff ---------- */

/*
 * landing_block_extra_problems: a block's problems beyond its text fields. The same body as before;
 * S1-E20-16 adds the hero whose picture is decoration.
 */
create or replace function public.landing_block_extra_problems(block jsonb, block_path text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := public.landing_block_extra_problems_before_hero(block, block_path)
                     || public.landing_plan_problems(block, block_path)
                     || public.landing_signature_problems(block, block_path)
                     || public.landing_about_problems(block, block_path)
                     || public.landing_tool_problems(block, block_path);
  hero_link text := btrim(coalesce(block ->> 'link', ''));
  showcase_kind text := btrim(coalesce(block ->> 'showcase', ''));
  has_button boolean;
  language_code text;
begin
  if block ->> 'kind' <> 'hero' then
    return problems;
  end if;
  -- Step 1 (LANDING-CTA): a product picture is one we draw, and says what it shows in both
  -- languages, because a screen reader reads that description instead of the drawing. ABOUT-3:
  -- the About us wall of covers is one of them; its description names the wall.
  -- S1-E11-92: a product page's hero ("tool") draws the page's own try box, which is read as text
  -- and has its own words, so there is no picture to describe.
  -- S1-E20-14: the Plans page's hero ("words_card") is only text too: a white card with a few words
  -- (showcase_text). A page without those words has no card, so both main languages may leave them
  -- out, but not one of the two alone.
  if showcase_kind = 'words_card' then
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_text'], '')) = ''
        and btrim(coalesce(block #>> '{ro,showcase_text}', '') || coalesce(block #>> '{en,showcase_text}', '')) <> '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_text:empty');
      end if;
    end loop;
  end if;
  -- S1-E20-16: the ball of fluff beside the words is decoration, so it has nothing to describe.
  if showcase_kind not in ('', 'tool', 'words_card', 'fluff') then
    if showcase_kind not in ('editor', 'reader', 'forum', 'class_space', 'cover_wall', 'who_can_read') then
      problems := problems || (block_path || '.showcase:unknown');
    end if;
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_alt'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_alt:empty');
      end if;
    end loop;
  end if;
  -- S1-E20-22: the card with a writer's choice has its own words: a title, one to three choices, one
  -- a line, and what the first one means.
  if showcase_kind = 'who_can_read' then
    problems := problems || public.landing_about_lines_problems(block, block_path, 'showcase_lines', 1, 3,
      '^[^|]*[^| ][^|]*$');
    foreach language_code in array array['ro', 'en'] loop
      if btrim(coalesce(block #>> array[language_code, 'showcase_title'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_title:empty');
      end if;
      if btrim(coalesce(block #>> array[language_code, 'showcase_text'], '')) = '' then
        problems := problems || (block_path || '.' || language_code || '.showcase_text:empty');
      end if;
    end loop;
  end if;
  -- ABOUT-3: the cover wall's button jumps to the journey on the same page, so it has no link.
  if showcase_kind = 'cover_wall' then
    return problems;
  end if;
  -- Step 2: a hero needs a link only when either language shows a button.
  has_button := btrim(coalesce(block #>> '{ro,button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{en,button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{ro,member_button_label}', '')) <> ''
    or btrim(coalesce(block #>> '{en,member_button_label}', '')) <> '';
  if not has_button then
    return problems;
  end if;
  -- Step 3: the same rule as a call to action: one of our pages or an https address, never "//".
  if hero_link = '' then
    problems := problems || (block_path || '.link:empty');
  elsif hero_link !~ '^(/([a-z0-9_-][a-z0-9/_-]*)?|https://[^\s]+)$' then
    problems := problems || (block_path || '.link:bad_link');
  end if;
  return problems;
end;
$$;

comment on function public.landing_block_extra_problems(jsonb, text) is
  'Internal: a landing page block''s problems beyond its text fields, a hero''s button link, product picture or card of words and the plan, signature, About us and product page blocks'' lines included (S1-E11-14, BOOKS-A10, LANDING-CTA, PLANS-1, LANDING-FIX-1b, ABOUT-3, S1-E11-92, S1-E20-14, S1-E20-16).';
revoke all on function public.landing_block_extra_problems(jsonb, text) from public;

/* ---------- 2. Four more icons for the cards ---------- */

/*
 * landing_icon_card_problems: the lines of the icon cards block. The same format as before; S1-E20-16
 * adds four icons, the same list as iconCardIcons in src/features/landing-pages/lib/iconCardLines.ts.
 */
create or replace function public.landing_icon_card_problems(block jsonb, block_path text)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select case when block ->> 'kind' = 'icon_cards' then
    public.landing_about_lines_problems(block, block_path, 'icon_lines', 2, 4,
      '^[^|]*[^| ][^|]*\|[^|]*[^| ][^|]*\| *(key|eye|chat|tag|text_lines|members|cap|library|pen|megaphone) *'
      || '(\| *(lilac|sky|yellow|pink|green)? *'
      || '(\| *[^|;>]*[^|;> ][^|;>]*> */[a-z0-9_-][a-z0-9/_-]* *'
      || '(; *[^|;>]*[^|;> ][^|;>]*> */[a-z0-9_-][a-z0-9/_-]* *)*)?)?$')
  else '{}'::text[] end;
$$;

comment on function public.landing_icon_card_problems(jsonb, text) is
  'Internal: the line format of the landing page block with icon cards, icon_cards (S1-E20-22, S1-E20-16).';
revoke all on function public.landing_icon_card_problems(jsonb, text) from public;

/* ---------- 3. The new version of the page ---------- */

do $$
declare
  partners_page public.landing_pages;
  page_languages constant text[] := array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
  new_content constant jsonb := $json$
{
 "theme": "plum",
 "search": {
  "hidden": false,
  "en": {
   "title": "Partner with {{productName}}: libraries, festivals and publishers",
   "description": "Run a writing month, a contest or a book club with {{productName}}, a free website to read and write stories. Libraries, festivals and publishers, tell us your idea."
  },
  "ro": {
   "title": "Parteneriate cu {{productName}}: biblioteci, festivaluri și edituri",
   "description": "O lună a scrisului, un concurs sau un club de carte cu {{productName}}, un site gratuit de citit și scris povești. Biblioteci, festivaluri, edituri: spuneți-ne ideea voastră."
  },
  "sv": {
   "title": "Samarbeta med {{productName}}: bibliotek, festivaler och förlag",
   "description": "Skrivmånad, tävling eller bokcirkel med {{productName}}, en gratis webbplats för att läsa och skriva berättelser. Bibliotek, festivaler och förlag: berätta om er idé."
  },
  "nb": {
   "title": "Samarbeid med {{productName}}: biblioteker, festivaler og forlag",
   "description": "Skrivemåned, konkurranse eller bokklubb med {{productName}}, et gratis nettsted for å lese og skrive fortellinger. Biblioteker, festivaler, forlag: Fortell om ideen deres."
  },
  "da": {
   "title": "Samarbejd med {{productName}}: biblioteker, festivaler og forlag",
   "description": "Skrivemåned, konkurrence eller bogklub med {{productName}}, et gratis websted til at læse og skrive fortællinger. Biblioteker, festivaler, forlag: Fortæl om jeres idé."
  },
  "de": {
   "title": "Partner von {{productName}}: Bibliotheken, Festivals, Verlage",
   "description": "Schreibmonat, Wettbewerb oder Buchclub mit {{productName}}, der kostenlosen Website für Geschichten. Bibliotheken, Festivals und Verlage: Erzählt uns von eurer Idee."
  },
  "fr": {
   "title": "Partenaires de {{productName}} : bibliothèques, festivals, éditeurs",
   "description": "Mois d’écriture, concours ou club de lecture avec {{productName}}, un site gratuit pour lire et écrire des histoires. Bibliothèques, festivals, éditeurs : parlez-nous de votre idée."
  },
  "es": {
   "title": "Alianzas con {{productName}}: bibliotecas, festivales y editoriales",
   "description": "Un mes de escritura, un concurso o un club de lectura con {{productName}}, un sitio gratuito para leer y escribir historias. Bibliotecas, festivales, editoriales: cuéntennos su idea."
  },
  "it": {
   "title": "Partner di {{productName}}: biblioteche, festival, case editrici",
   "description": "Un mese della scrittura, un concorso o un gruppo di lettura con {{productName}}, un sito gratuito per leggere e scrivere storie. Biblioteche, festival, editori: raccontateci la vostra idea."
  },
  "pt": {
   "title": "Parcerias com o {{productName}}: bibliotecas, festivais e editoras",
   "description": "Façam um mês de escrita, um concurso ou um clube de leitura com o {{productName}}, um site gratuito para ler e escrever histórias. Bibliotecas, festivais e editoras, contem a sua ideia."
  }
 },
 "blocks": [
  {
   "id": "partners-hero",
   "kind": "hero",
   "showcase": "fluff",
   "tint": "yellow",
   "link": "/contact",
   "button_direct": true,
   "en": {
    "title": "Team up with us",
    "intro": "{{productName}} is a free website where people read and write stories. What could we do together?",
    "button_label": "Contact us",
    "member_button_label": "Contact us"
   },
   "ro": {
    "title": "Hai să facem ceva împreună",
    "intro": "{{productName}} e un site gratuit unde oamenii citesc și scriu povești. Ce am putea face împreună?",
    "button_label": "Contactează-ne",
    "member_button_label": "Contactează-ne"
   },
   "sv": {
    "title": "Gör något ihop med oss",
    "intro": "{{productName}} är en gratis webbplats där människor läser och skriver berättelser. Vad skulle vi kunna göra tillsammans?",
    "button_label": "Kontakta oss",
    "member_button_label": "Kontakta oss"
   },
   "nb": {
    "title": "Gjør noe sammen med oss",
    "intro": "{{productName}} er et gratis nettsted der folk leser og skriver fortellinger. Hva kunne vi gjort sammen?",
    "button_label": "Kontakt oss",
    "member_button_label": "Kontakt oss"
   },
   "da": {
    "title": "Lav noget sammen med os",
    "intro": "{{productName}} er et gratis websted, hvor folk læser og skriver fortællinger. Hvad kunne vi lave sammen?",
    "button_label": "Kontakt os",
    "member_button_label": "Kontakt os"
   },
   "de": {
    "title": "Lasst uns etwas gemeinsam machen",
    "intro": "{{productName}} ist eine kostenlose Website, auf der Menschen Geschichten lesen und schreiben. Was könnten wir zusammen machen?",
    "button_label": "Kontakt",
    "member_button_label": "Kontakt"
   },
   "fr": {
    "title": "Faisons quelque chose ensemble",
    "intro": "{{productName}} est un site gratuit où l’on lit et écrit des histoires. Que pourrions-nous faire ensemble ?",
    "button_label": "Nous contacter",
    "member_button_label": "Nous contacter"
   },
   "es": {
    "title": "Hagamos algo en equipo",
    "intro": "{{productName}} es un sitio web gratuito donde la gente lee y escribe historias. ¿Qué podríamos hacer juntos?",
    "button_label": "Contáctanos",
    "member_button_label": "Contáctanos"
   },
   "it": {
    "title": "Facciamo qualcosa insieme",
    "intro": "{{productName}} è un sito gratuito dove le persone leggono e scrivono storie. Che cosa potremmo fare insieme?",
    "button_label": "Contattaci",
    "member_button_label": "Contattaci"
   },
   "pt": {
    "title": "Vamos fazer algo em parceria",
    "intro": "O {{productName}} é um site gratuito onde as pessoas leem e escrevem histórias. O que poderíamos fazer em parceria?",
    "button_label": "Fale conosco",
    "member_button_label": "Fale conosco"
   }
  },
  {
   "id": "partners-cards",
   "kind": "icon_cards",
   "heading_hidden": true,
   "cards_open": true,
   "en": {
    "heading": "Schools, libraries, publishers and sponsors",
    "icon_lines": "Schools | Each class gets its own space, closed to other members. We can’t sign with schools yet, but tell us what a class would need. | cap | sky | For teachers > /c/teachers\nLibraries and festivals | Let’s run a writing month, a contest or a book club together. | library | pink | For book clubs > /c/book-clubs\nPublishers | Looking for stories? Send us the call, and if it suits our members, we’ll add it to the Writers’ hub. | pen | green\nSponsors | There are no ads on {{productName}} now. If we add them one day, they’ll match the page and never sit inside a story. | megaphone | lilac"
   },
   "ro": {
    "heading": "Școli, biblioteci, edituri și sponsori",
    "icon_lines": "Școli | Fiecare clasă are spațiul ei, închis pentru ceilalți membri. Încă nu putem semna contracte cu școli, dar spuneți-ne de ce ar avea nevoie o clasă. | cap | sky | Pentru profesori > /c/teachers\nBiblioteci și festivaluri | Hai să organizăm împreună o lună a scrisului, un concurs sau un club de carte. | library | pink | Pentru cluburi de carte > /c/book-clubs\nEdituri | Căutați povești? Trimiteți-ne apelul, iar dacă li se potrivește membrilor noștri, îl adăugăm în Spațiul scriitorilor. | pen | green\nSponsori | Acum nu sunt reclame pe {{productName}}. Dacă le adăugăm într-o zi, se vor potrivi cu pagina și nu vor apărea niciodată în interiorul unei povești. | megaphone | lilac"
   },
   "sv": {
    "heading": "Skolor, bibliotek, förlag och sponsorer",
    "icon_lines": "Skolor | Varje klass får ett eget rum, stängt för andra medlemmar. Vi kan inte skriva avtal med skolor än, men berätta vad en klass skulle behöva. | cap | sky | För lärare > /c/teachers\nBibliotek och festivaler | Vi ordnar en skrivmånad, en tävling eller en bokcirkel tillsammans. | library | pink | För bokcirklar > /c/book-clubs\nFörlag | Söker ni berättelser? Skicka oss utlysningen, och om den passar våra medlemmar lägger vi in den i Skribenthubben. | pen | green\nSponsorer | Det finns inga annonser på {{productName}} nu. Om vi lägger till dem en dag kommer de att passa till sidan och aldrig ligga inne i en berättelse. | megaphone | lilac"
   },
   "nb": {
    "heading": "Skoler, biblioteker, forlag og sponsorer",
    "icon_lines": "Skoler | Hver klasse får sitt eget rom, stengt for andre medlemmer. Vi kan ikke inngå avtaler med skoler ennå, men fortell oss hva en klasse ville trenge. | cap | sky | For lærere > /c/teachers\nBiblioteker og festivaler | La oss lage en skrivemåned, en konkurranse eller en bokklubb sammen. | library | pink | For bokklubber > /c/book-clubs\nForlag | Ser dere etter fortellinger? Send oss utlysningen, og hvis den passer for medlemmene våre, legger vi den inn i Skribenthuben. | pen | green\nSponsorer | Det er ingen annonser på {{productName}} nå. Hvis vi legger dem til en dag, vil de passe til siden og aldri ligge inne i en fortelling. | megaphone | lilac"
   },
   "da": {
    "heading": "Skoler, biblioteker, forlag og sponsorer",
    "icon_lines": "Skoler | Hver klasse får sit eget rum, som er lukket for andre medlemmer. Vi kan ikke indgå aftaler med skoler endnu, men fortæl os, hvad en klasse ville have brug for. | cap | sky | For lærere > /c/teachers\nBiblioteker og festivaler | Lad os holde en skrivemåned, en konkurrence eller en bogklub sammen. | library | pink | For bogklubber > /c/book-clubs\nForlag | Leder I efter fortællinger? Send os opslaget, og hvis det passer til vores medlemmer, lægger vi det i Skribenthubben. | pen | green\nSponsorer | Der er ingen annoncer på {{productName}} nu. Hvis vi tilføjer dem en dag, vil de passe til siden og aldrig ligge inde i en fortælling. | megaphone | lilac"
   },
   "de": {
    "heading": "Schulen, Bibliotheken, Verlage und Sponsoren",
    "icon_lines": "Schulen | Jede Klasse bekommt ihren eigenen Raum, geschlossen für andere Mitglieder. Verträge mit Schulen können wir noch nicht schließen, aber erzählt uns, was eine Klasse bräuchte. | cap | sky | Für Lehrkräfte > /c/teachers\nBibliotheken und Festivals | Machen wir zusammen einen Schreibmonat, einen Wettbewerb oder einen Buchclub. | library | pink | Für Buchclubs > /c/book-clubs\nVerlage | Ihr sucht Geschichten? Schickt uns die Ausschreibung, und wenn sie zu unseren Mitgliedern passt, nehmen wir sie in den Schreib-Hub auf. | pen | green\nSponsoren | Auf {{productName}} gibt es im Moment keine Anzeigen. Falls wir eines Tages welche einführen, werden sie zur Seite passen und nie in einer Geschichte stehen. | megaphone | lilac"
   },
   "fr": {
    "heading": "Écoles, bibliothèques, maisons d’édition et sponsors",
    "icon_lines": "Écoles | Chaque classe a son propre espace, fermé aux autres membres. Nous ne pouvons pas encore signer avec des écoles, mais dites-nous ce dont une classe aurait besoin. | cap | sky | Pour les enseignants > /c/teachers\nBibliothèques et festivals | Organisons ensemble un mois d’écriture, un concours ou un club de lecture. | library | pink | Pour les clubs de lecture > /c/book-clubs\nMaisons d’édition | Vous cherchez des histoires ? Envoyez-nous l’appel à textes, et s’il convient à nos membres, nous l’ajouterons au Coin écriture. | pen | green\nSponsors | Il n’y a pas de publicité sur {{productName}} en ce moment. Si nous en ajoutons un jour, elle ira avec la page et ne sera jamais à l’intérieur d’une histoire. | megaphone | lilac"
   },
   "es": {
    "heading": "Escuelas, bibliotecas, editoriales y patrocinadores",
    "icon_lines": "Escuelas | Cada clase tiene su propio espacio, cerrado a los demás miembros. Todavía no podemos firmar con escuelas, pero cuéntennos qué necesitaría una clase. | cap | sky | Para docentes > /c/teachers\nBibliotecas y festivales | Organicemos juntos un mes de escritura, un concurso o un club de lectura. | library | pink | Para clubes de lectura > /c/book-clubs\nEditoriales | ¿Buscan historias? Envíennos la convocatoria y, si encaja con nuestros miembros, la agregaremos al Rincón de escritura. | pen | green\nPatrocinadores | Ahora no hay publicidad en {{productName}}. Si algún día la agregamos, irá con el tema de la página y nunca estará dentro de una historia. | megaphone | lilac"
   },
   "it": {
    "heading": "Scuole, biblioteche, case editrici e sponsor",
    "icon_lines": "Scuole | Ogni classe ha il suo spazio, chiuso agli altri membri. Non possiamo ancora firmare accordi con le scuole, ma diteci di che cosa avrebbe bisogno una classe. | cap | sky | Per i docenti > /c/teachers\nBiblioteche e festival | Organizziamo insieme un mese della scrittura, un concorso o un gruppo di lettura. | library | pink | Per i gruppi di lettura > /c/book-clubs\nCase editrici | Cercate storie? Mandateci il bando e, se è adatto ai nostri membri, lo aggiungeremo all’Angolo della scrittura. | pen | green\nSponsor | Adesso non c’è pubblicità su {{productName}}. Se un giorno la aggiungiamo, sarà adatta alla pagina e non starà mai dentro una storia. | megaphone | lilac"
   },
   "pt": {
    "heading": "Escolas, bibliotecas, editoras e patrocinadores",
    "icon_lines": "Escolas | Cada turma tem o seu próprio espaço, fechado para os outros membros. Ainda não podemos assinar com escolas, mas contem para a gente do que uma turma precisaria. | cap | sky | Para docentes > /c/teachers\nBibliotecas e festivais | Vamos organizar um mês de escrita, um concurso ou um clube de leitura em parceria. | library | pink | Para clubes de leitura > /c/book-clubs\nEditoras | Procuram histórias? Enviem a chamada e, se ela combinar com os nossos membros, vamos incluí-la no Cantinho da escrita. | pen | green\nPatrocinadores | Não há anúncios no {{productName}} agora. Se um dia adicionarmos anúncios, eles vão combinar com a página e nunca vão ficar dentro de uma história. | megaphone | lilac"
   }
  },
  {
   "id": "partners-contact",
   "kind": "closing",
   "tint": "sky",
   "link": "/contact",
   "picture_hidden": true,
   "main_button_hidden": true,
   "en": {
    "heading": "Tell us your idea",
    "body": "A person reads every message.",
    "second_label": "Contact us"
   },
   "ro": {
    "heading": "Spuneți-ne ideea voastră",
    "body": "Un om citește fiecare mesaj.",
    "second_label": "Contactează-ne"
   },
   "sv": {
    "heading": "Berätta om er idé",
    "body": "En människa läser varje meddelande.",
    "second_label": "Kontakta oss"
   },
   "nb": {
    "heading": "Fortell oss om ideen deres",
    "body": "Et menneske leser hver melding.",
    "second_label": "Kontakt oss"
   },
   "da": {
    "heading": "Fortæl os om jeres idé",
    "body": "Et menneske læser hver besked.",
    "second_label": "Kontakt os"
   },
   "de": {
    "heading": "Erzählt uns von eurer Idee",
    "body": "Ein Mensch liest jede Nachricht.",
    "second_label": "Kontakt"
   },
   "fr": {
    "heading": "Parlez-nous de votre idée",
    "body": "Une personne lit chaque message.",
    "second_label": "Nous contacter"
   },
   "es": {
    "heading": "Cuéntennos su idea",
    "body": "Una persona lee cada mensaje.",
    "second_label": "Contáctanos"
   },
   "it": {
    "heading": "Raccontateci la vostra idea",
    "body": "Una persona legge ogni messaggio.",
    "second_label": "Contattaci"
   },
   "pt": {
    "heading": "Contem a sua ideia",
    "body": "Uma pessoa lê cada mensagem.",
    "second_label": "Fale conosco"
   }
  }
 ]
}
$json$::jsonb;
  content_problems text[];
begin
  select pages.* into strict partners_page from public.landing_pages as pages where pages.slug = 'partners';

  -- Step 1: the same checks as Publish; a problem stops the release.
  content_problems := public.landing_page_problems(partners_page.page_type, new_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The partners page has problems: %', content_problems using errcode = 'check_violation';
  end if;

  -- Step 2: publish it from today. The older version stays in the list, so staff can bring it back.
  insert into public.landing_page_versions
    (page_id, content, status, show_from, published_at, languages)
  values
    (partners_page.id, new_content, 'published', public.romania_today(), clock_timestamp(), page_languages);
end;
$$;
