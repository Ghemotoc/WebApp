/*
 * Migration: twelve weekly writing prompts and the page of the first one (S1-E11-101; epic S1-E11).
 *
 * What it does:
 * - adds a prompt for each Monday from 4 January to 22 March 2027 to writing_prompts. The Writers'
 *   hub shows each one by itself from its start day, for 7 days (writers_hub_prompts(), GAPS-12c);
 * - publishes the page /c/retell-the-wizard-of-oz, which shows from 4 January 2027. Its words are
 *   there in every language of the site (S1-E18-21). A language that is still closed shows to nobody;
 * - switches prompt_picks off, so the hub does not promise that three stories are chosen while nobody
 *   chooses them (BUILD ORDER thread, 23 Dec 2026, 21:40 UTC).
 * The words come from the community plan of 23 Dec 2026, the page's other languages from the LANGUAGES
 * thread (24 Dec 2026). No table or rule changes.
 * Running it again adds nothing: a start day that already has a prompt, and a page that already has
 * a version, stay as staff left them.
 * Who reads the result: src/features/hub/ (the prompt card) and src/features/landing-pages/.
 */

/*
 * Step 1: the prompts. A day that has any prompt, a deleted one included, is left alone, so a prompt
 * staff wrote, changed or took away is never replaced or brought back.
 */
insert into public.writing_prompts (starts_on, prompt_en, prompt_ro)
select weekly.starts_on, weekly.prompt_en, weekly.prompt_ro
from (values
  (date '2027-01-04',
   'Reimagine The Wizard of Oz in a world of your own. What if the yellow brick road became a river, and the Tin Man took the shape of a ship? Write a story, a poem or an essay. Around 1,000 words is plenty.',
   'Reimaginează Vrăjitorul din Oz într-o lume inventată de tine. Ce-ar fi dacă drumul de cărămidă galbenă ar deveni un râu, iar Omul de Tinichea ar lua forma unei corăbii? Scrie o poveste, o poezie sau un eseu. În jur de 1.000 de cuvinte ajung.'),
  (date '2027-01-11',
   'What if a storyteller stayed safe only while the tale had no ending? Perhaps the listener is a king, as in The Arabian Nights. Perhaps it is a machine, or the sea. Write a story, a poem or an essay. A few lines are enough.',
   'Ce-ar fi dacă un povestitor ar fi în siguranță doar cât timp povestea nu are sfârșit? Poate că îl ascultă un rege, ca în O mie și una de nopți. Poate că îl ascultă o mașină sau marea. Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-01-18',
   'Imagine someone looking for a castle east of the sun and west of the moon, a place on no map. In the old Norse tale, the winds know the way. What if they asked for something in return? Write a story, a poem or an essay. A few lines are enough.',
   'Imaginează-ți pe cineva care caută un castel la est de soare și la vest de lună, un loc care nu e pe nicio hartă. În vechea poveste nordică, vânturile știu drumul. Ce-ar fi dacă ar cere ceva în schimb? Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-01-25',
   'Imagine a traveler who wakes up in a country where everything is the wrong size, as in Gulliver’s Travels. Perhaps a chair is as tall as a tower, or a whole city fits in two hands. Write a story, a poem or an essay. A few lines are enough.',
   'Imaginează-ți un călător care se trezește într-o țară unde totul are altă mărime, ca în Călătoriile lui Gulliver. Poate că un scaun e înalt cât un turn sau un oraș întreg încape în două palme. Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-02-01',
   'What if the moon came to the window and told one thing it saw tonight? In What the Moon Saw, it visits a poor painter. Perhaps this time it visits somebody else. Write a story, a poem or an essay. A few lines are enough.',
   'Ce-ar fi dacă luna ar veni la fereastră și ar povesti un singur lucru văzut în noaptea asta? În Ce a văzut luna, ea vizitează un pictor sărac. Poate că de data asta vizitează pe altcineva. Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-02-08',
   'Picture a fisher who spends a few days in a palace under the sea and comes home three hundred years later, as in a tale from The Japanese Fairy Book. What is still the same? Write a story, a poem or an essay. A few lines are enough.',
   'Imaginează-ți un pescar care stă câteva zile într-un palat de sub mare și se întoarce acasă după trei sute de ani, ca într-un basm japonez. Ce a rămas la fel? Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-02-15',
   'Imagine a machine that can visit one afternoon in the far future, as in The Time Machine. What if the traveler found one small thing from today still in use? Write a story, a poem or an essay. A few lines are enough.',
   'Imaginează-ți o mașină care poate vizita o singură după-amiază din viitorul îndepărtat, ca în Mașina timpului. Ce-ar fi dacă acolo s-ar mai folosi un lucru mic din zilele noastre? Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-02-22',
   'Picture a valley that no map shows, where something the world forgot is still alive. Perhaps the first visitor has to decide whether to tell anyone. Write a story, a poem or an essay. A few lines are enough.',
   'Imaginează-ți o vale care nu apare pe nicio hartă, unde mai trăiește ceva uitat de lume. Poate că primul vizitator trebuie să hotărască dacă spune cuiva. Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-03-01',
   'Reimagine the last scene of a classic. What if one small thing went differently, and a letter arrived in time or a door stayed closed? Write a story, a poem or an essay. A few lines are enough.',
   'Reimaginează ultima scenă dintr-o carte clasică. Ce-ar fi dacă un singur lucru mic s-ar întâmpla altfel, iar o scrisoare ar ajunge la timp sau o ușă ar rămâne închisă? Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-03-08',
   'Picture two friends by a river, one careful and one with a reckless new idea, like Toad in The Wind in the Willows. What if the careful one said yes this time? Write a story, a poem or an essay. A few lines are enough.',
   'Imaginează-ți doi prieteni pe malul unui râu, unul prudent și unul cu o idee nesăbuită, ca Broscoiul din Vântul prin sălcii. Ce-ar fi dacă de data asta cel prudent ar spune da? Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.'),
  (date '2027-03-15',
   'What if something in an old poem could answer back? Perhaps the moon, the road or the sea has waited a hundred years to speak. Write a poem, a story or an essay. A few lines are enough.',
   'Ce-ar fi dacă ceva dintr-o poezie veche ar putea răspunde? Poate că luna, drumul sau marea așteaptă de o sută de ani să vorbească. Scrie o poezie, o poveste sau un eseu. Câteva rânduri ajung.'),
  (date '2027-03-22',
   'Imagine an old map with one mark and a note beside it that says “not here.” Treasure Island began with a map, and perhaps a new story can too. Write a story, a poem or an essay. A few lines are enough.',
   'Imaginează-ți o hartă veche cu un singur semn și o notă alături: „nu aici”. Comoara din insulă a început cu o hartă și poate că și o poveste nouă poate începe așa. Scrie o poveste, o poezie sau un eseu. Câteva rânduri ajung.')
) as weekly (starts_on, prompt_en, prompt_ro)
where not exists (
  select 1 from public.writing_prompts where writing_prompts.starts_on = weekly.starts_on);

/*
 * pg_temp.publish_prompt_page: publishes a campaign page once, from the day given.
 * A temporary function, gone at the end of this file.
 * Inputs: page_slug (the address after /c/), first_day (the day it starts to show) and page_content
 * (the theme, search words and blocks).
 * Errors: raises check_violation when the content would not pass Publish in the editor.
 */
create function pg_temp.publish_prompt_page(page_slug text, first_day date, page_content jsonb)
returns void
language plpgsql
as $$
declare
  found_page_id uuid;
  shown_blocks jsonb;
  content_problems text[];
begin
  -- Step 1: the page, made now when it is new. One that has a version already is staff's to change.
  insert into public.landing_pages (slug, page_type)
  values (page_slug, 'campaign')
  on conflict (slug) do nothing;
  select pages.id into found_page_id from public.landing_pages as pages where pages.slug = page_slug;
  if exists (select 1 from public.landing_page_versions as versions
             where versions.page_id = found_page_id) then
    return;
  end if;
  -- Step 2: a database without the classic (a new one, in development or CI) leaves its cover out,
  -- because a page can't be published with a story that isn't there.
  select jsonb_agg(blocks.block order by blocks.place) into shown_blocks
  from jsonb_array_elements(page_content -> 'blocks') with ordinality as blocks (block, place)
  where cardinality(public.landing_featured_problems(blocks.block, 'featured')) = 0;
  page_content := jsonb_set(page_content, '{blocks}', shown_blocks);
  -- Step 3: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems('campaign', page_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 4: one published version, which waits for its first day.
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (found_page_id, page_content, 'published', first_day, clock_timestamp());
end;
$$;

-- Step 2: the page of the first prompt.
select pg_temp.publish_prompt_page('retell-the-wizard-of-oz', date '2027-01-04', $page${"theme": "plum",
  "search": {"hidden": false,
   "en": {"title": "Retell The Wizard of Oz · Fantasy writing prompt", "description": "Retell The Wizard of Oz in a new world. This fantasy writing prompt has three story ideas, facts from the 1900 book and a free place to publish."},
   "ro": {"title": "Repovestește Vrăjitorul din Oz · Temă de scris", "description": "Repovestește Vrăjitorul din Oz într-o lume nouă. Tema de scris are trei idei de poveste, detalii din cartea din 1900 și un loc gratuit unde publici."},
   "sv": {"title": "Din egen Trollkarlen från Oz · Skrivövning i fantasy", "description": "Berätta Trollkarlen från Oz på nytt i en annan värld. Skrivövningen har tre idéer, fakta om boken från 1900 och en plats där du publicerar gratis."},
   "nb": {"title": "Trollmannen fra Oz på nytt · Skriveøvelse i fantasy", "description": "Fortell Trollmannen fra Oz på nytt i en annen verden. Skriveøvelsen har tre ideer, fakta om boken fra 1900 og et sted der du publiserer gratis."},
   "da": {"title": "Troldmanden fra Oz på ny · Skriveøvelse i fantasy", "description": "Genfortæl Troldmanden fra Oz i en anden verden. Skriveøvelsen har tre idéer, fakta om bogen fra 1900 og et sted, hvor du publicerer gratis."},
   "de": {"title": "Den Zauberer von Oz neu erzählen · Schreibimpuls", "description": "Erzähl den Zauberer von Oz in einer neuen Welt. Ein Fantasy-Schreibimpuls mit drei Ideen, Fakten zum Buch von 1900 und einem Ort zum Veröffentlichen."},
   "fr": {"title": "Réécrire Le Magicien d’Oz · Idée d’écriture", "description": "Raconte Le Magicien d’Oz dans un autre monde. Une idée d’écriture fantasy avec trois pistes, des faits sur le livre de 1900 et un endroit où publier."},
   "es": {"title": "Reescribe El mago de Oz · Idea para escribir fantasía", "description": "Cuenta El mago de Oz en un mundo nuevo. Una idea para escribir fantasía, con tres propuestas, datos del libro de 1900 y un lugar gratis para publicar."},
   "it": {"title": "Riscrivi Il mago di Oz · Spunto di scrittura fantasy", "description": "Racconta Il mago di Oz in un mondo nuovo. Uno spunto di scrittura fantasy con tre idee, notizie sul libro del 1900 e un posto gratis per pubblicare."},
   "pt": {"title": "Recontar O Mágico de Oz · Ideia para escrever fantasia", "description": "Reconte O Mágico de Oz em um mundo novo. Uma ideia para escrever fantasia, com três sugestões, fatos do livro de 1900 e um lugar grátis para publicar."}},
  "blocks": [
  {"id": "hero", "kind": "hero", "link": "/hub", "showcase": "editor",
   "en": {"title": "Retell The Wizard of Oz in your own world", "intro": "A fantasy writing prompt: a storm carries a girl to a strange country, and she wants to go home. What if it happened in a world you made up? Around 1,000 words is plenty.", "button_label": "Join free", "member_button_label": "Open the Writers’ hub", "showcase_title": "The river", "showcase_text": "The road to the city was water, and it was yellow all the way down. Dorothy had been on it for nine days when the ship first spoke to her.", "showcase_alt": "The editor with the first lines of a retelling"},
   "ro": {"title": "Repovestește Vrăjitorul din Oz în lumea ta", "intro": "O temă de scris fantasy: o furtună duce o fată într-o țară ciudată, iar ea vrea acasă. Ce-ar fi dacă totul s-ar întâmpla într-o lume inventată de tine? În jur de 1.000 de cuvinte ajung.", "button_label": "Înscrie-te gratuit", "member_button_label": "Deschide Spațiul scriitorilor", "showcase_title": "Râul", "showcase_text": "Drumul spre oraș era de apă și era galben de la un capăt la altul. Dorothy plutea pe el de nouă zile când corabia i-a vorbit prima dată.", "showcase_alt": "Editorul cu primele rânduri ale unei repovestiri"},
   "sv": {"title": "Berätta Trollkarlen från Oz i din egen värld", "intro": "En skrivövning i fantasy: en storm bär en flicka till ett främmande land, och hon vill hem. Tänk om det hände i en värld som du har hittat på? Omkring 1 000 ord räcker gott.", "button_label": "Gå med gratis", "member_button_label": "Öppna Skribenthubben", "showcase_title": "Floden", "showcase_text": "Vägen till staden var av vatten, och den var gul hela vägen ner. Dorothy hade färdats på den i nio dagar när skeppet talade till henne för första gången.", "showcase_alt": "Skrivläget med de första raderna av en ny version"},
   "nb": {"title": "Fortell Trollmannen fra Oz i din egen verden", "intro": "En skriveøvelse i fantasy: En storm bærer en jente til et fremmed land, og hun vil hjem. Hva om det skjedde i en verden du har funnet på? Rundt 1000 ord er mer enn nok.", "button_label": "Bli med gratis", "member_button_label": "Åpne Skribenthuben", "showcase_title": "Elven", "showcase_text": "Veien til byen var av vann, og den var gul helt ned til bunnen. Dorothy hadde reist på den i ni dager da skipet snakket til henne for første gang.", "showcase_alt": "Skrivevisningen med de første linjene av en ny versjon"},
   "da": {"title": "Genfortæl Troldmanden fra Oz i din egen verden", "intro": "En skriveøvelse i fantasy: En storm bærer en pige til et fremmed land, og hun vil hjem. Hvad nu, hvis det skete i en verden, du selv har fundet på? Omkring 1.000 ord er rigeligt.", "button_label": "Bliv medlem gratis", "member_button_label": "Åbn Skribenthubben", "showcase_title": "Floden", "showcase_text": "Vejen til byen var af vand, og den var gul helt ned til bunden. Dorothy havde rejst på den i ni dage, da skibet talte til hende for første gang.", "showcase_alt": "Skrivevisningen med de første linjer af en genfortælling"},
   "de": {"title": "Erzähl den Zauberer von Oz in deiner eigenen Welt", "intro": "Ein Schreibimpuls für Fantasy: Ein Sturm trägt ein Mädchen in ein fremdes Land, und es will nach Hause. Was wäre, wenn das in einer Welt passiert, die du erfunden hast? Etwa 1.000 Wörter genügen.", "button_label": "Kostenlos Mitglied werden", "member_button_label": "Schreib-Hub öffnen", "showcase_title": "Der Fluss", "showcase_text": "Die Straße zur Stadt war aus Wasser, und sie war gelb bis auf den Grund. Neun Tage war Dorothy schon darauf unterwegs, als das Schiff zum ersten Mal mit ihr sprach.", "showcase_alt": "Der Editor mit den ersten Zeilen einer Neuerzählung"},
   "fr": {"title": "Raconte Le Magicien d’Oz dans ton propre monde", "intro": "Une idée d’écriture fantasy : une tempête emporte une fille dans un pays inconnu, et elle veut rentrer chez elle. Et si cela arrivait dans un monde que tu as inventé ? Environ 1 000 mots suffisent.", "button_label": "S’inscrire gratuitement", "member_button_label": "Ouvrir le Coin écriture", "showcase_title": "Le fleuve", "showcase_text": "La route de la ville était faite d’eau, et elle était jaune jusqu’au fond. Dorothy y naviguait depuis neuf jours quand le bateau lui parla pour la première fois.", "showcase_alt": "L’éditeur avec les premières lignes d’une nouvelle version"},
   "es": {"title": "Cuenta El mago de Oz en tu propio mundo", "intro": "Una idea para escribir fantasía: una tormenta se lleva a una niña a un país extraño, y ella quiere volver a casa. ¿Y si pasara en un mundo inventado por ti? Con unas 1000 palabras basta.", "button_label": "Regístrate gratis", "member_button_label": "Abrir el Rincón de escritura", "showcase_title": "El río", "showcase_text": "El camino a la ciudad era de agua, y era amarillo hasta el fondo. Dorothy llevaba nueve días navegando cuando el barco le habló por primera vez.", "showcase_alt": "El editor con las primeras líneas de una versión nueva"},
   "it": {"title": "Racconta Il mago di Oz in un mondo tutto tuo", "intro": "Uno spunto di scrittura fantasy: una tempesta porta una bambina in un paese strano, e lei vuole tornare a casa. E se succedesse in un mondo inventato da te? Bastano circa 1.000 parole.", "button_label": "Iscriviti gratis", "member_button_label": "Apri l’Angolo della scrittura", "showcase_title": "Il fiume", "showcase_text": "La strada per la città era d’acqua, ed era gialla fino in fondo. Dorothy navigava da nove giorni quando la nave le parlò per la prima volta.", "showcase_alt": "L’editor con le prime righe di una nuova versione"},
   "pt": {"title": "Reconte O Mágico de Oz em um mundo só seu", "intro": "Uma ideia para escrever fantasia: uma tempestade leva uma menina a um país estranho, e ela quer voltar para casa. E se isso acontecesse em um mundo inventado por você? Umas 1.000 palavras já bastam.", "button_label": "Criar conta grátis", "member_button_label": "Abrir o Cantinho da escrita", "showcase_title": "O rio", "showcase_text": "O caminho até a cidade era de água, e era amarelo até o fundo. Dorothy navegava havia nove dias quando o navio falou com ela pela primeira vez.", "showcase_alt": "O editor com as primeiras linhas de uma nova versão"}},
  {"id": "ways", "kind": "cards",
   "en": {"heading": "Three story ideas for a Wizard of Oz retelling", "entries": [{"title": "The river", "body": "Reimagine the yellow brick road as a river, where the Tin Man takes the shape of a ship."}, {"title": "The rider", "body": "Imagine Dorothy as a dragon rider who crash-lands in a desert empire."}, {"title": "The false god", "body": "What if the Wizard were a machine, and a whole city prayed to it?"}]},
   "ro": {"heading": "Trei idei de povești pornind de la Vrăjitorul din Oz", "entries": [{"title": "Râul", "body": "Reimaginează drumul de cărămidă galbenă ca pe un râu pe care Omul de Tinichea ia forma unei corăbii."}, {"title": "Călăreața", "body": "Imaginează-ți-o pe Dorothy călare pe un dragon care se prăbușește într-un imperiu din deșert."}, {"title": "Falsul zeu", "body": "Ce-ar fi dacă Vrăjitorul ar fi o mașină la care se roagă un oraș întreg?"}]},
   "sv": {"heading": "Tre idéer till en ny Trollkarlen från Oz", "entries": [{"title": "Floden", "body": "Gör den gula tegelstensvägen till en flod, där Plåtmannen har formen av ett skepp."}, {"title": "Ryttaren", "body": "Låt Dorothy vara en drakryttare som kraschlandar i ett ökenrike."}, {"title": "Den falska guden", "body": "Tänk om Trollkarlen var en maskin, och en hel stad bad till den?"}]},
   "nb": {"heading": "Tre ideer til en ny Trollmannen fra Oz", "entries": [{"title": "Elven", "body": "Gjør den gule mursteinsveien til en elv, der Blikkmannen har form som et skip."}, {"title": "Rytteren", "body": "La Dorothy være en dragerytter som krasjlander i et ørkenrike."}, {"title": "Den falske guden", "body": "Hva om Trollmannen var en maskin, og en hel by ba til den?"}]},
   "da": {"heading": "Tre idéer til en ny Troldmanden fra Oz", "entries": [{"title": "Floden", "body": "Gør den gule murstensvej til en flod, hvor Blikmanden har form som et skib."}, {"title": "Rytteren", "body": "Lad Dorothy være en dragerytter, der styrter ned i et ørkenrige."}, {"title": "Den falske gud", "body": "Hvad nu, hvis Troldmanden var en maskine, og en hel by bad til den?"}]},
   "de": {"heading": "Drei Ideen für einen neuen Zauberer von Oz", "entries": [{"title": "Der Fluss", "body": "Mach aus der gelben Ziegelsteinstraße einen Fluss, auf dem der Blechmann die Gestalt eines Schiffs hat."}, {"title": "Die Reiterin", "body": "Stell dir Dorothy als Drachenreiterin vor, die in einem Wüstenreich abstürzt."}, {"title": "Der falsche Gott", "body": "Was wäre, wenn der Zauberer eine Maschine ist und eine ganze Stadt zu ihr betet?"}]},
   "fr": {"heading": "Trois pistes pour un nouveau Magicien d’Oz", "entries": [{"title": "Le fleuve", "body": "Change la route de briques jaunes en fleuve, avec l’Homme de fer-blanc sous la forme d’un bateau."}, {"title": "La cavalière", "body": "Imagine Dorothy à dos de dragon, qui s’écrase dans un empire du désert."}, {"title": "Le faux dieu", "body": "Et si le magicien était une machine à qui toute une ville adresse ses prières ?"}]},
   "es": {"heading": "Tres ideas para una versión nueva de El mago de Oz", "entries": [{"title": "El río", "body": "Convierte el camino de baldosas amarillas en un río, y al Hombre de Hojalata en un barco."}, {"title": "La jinete", "body": "Imagina a Dorothy montada en un dragón que se estrella en un imperio del desierto."}, {"title": "El dios falso", "body": "¿Y si el mago fuera una máquina a la que reza toda una ciudad?"}]},
   "it": {"heading": "Tre idee per una nuova versione del Mago di Oz", "entries": [{"title": "Il fiume", "body": "Trasforma la strada di mattoni gialli in un fiume, e l’Uomo di Latta in una nave."}, {"title": "In sella al drago", "body": "Immagina Dorothy in groppa a un drago che precipita in un impero del deserto."}, {"title": "Il falso dio", "body": "E se il mago fosse una macchina, e un’intera città la pregasse?"}]},
   "pt": {"heading": "Três ideias para uma nova versão de O Mágico de Oz", "entries": [{"title": "O rio", "body": "Transforme a estrada de tijolos amarelos em um rio, e o Homem de Lata em um navio."}, {"title": "No dorso do dragão", "body": "Imagine Dorothy montada em um dragão que cai em um império no deserto."}, {"title": "O falso deus", "body": "E se o mágico fosse uma máquina, e uma cidade inteira rezasse para ela?"}]}},
  {"id": "book", "kind": "text",
   "en": {"heading": "What is different in the book?", "body": "L. Frank Baum published The Wonderful Wizard of Oz in 1900. In the book, Dorothy’s shoes are silver, and the Tin Man is called the Tin Woodman. The red shoes come from the 1939 film, so a new version could keep them silver or give her something else.\n\nFor the first line, read [How to start a story](/guides/start/how-to-start-a-story)."},
   "ro": {"heading": "Ce e diferit în carte?", "body": "L. Frank Baum a publicat Vrăjitorul din Oz în 1900. În carte, pantofii lui Dorothy sunt de argint. Pantofii roșii vin din filmul din 1939, așa că o versiune nouă îi poate păstra de argint sau îi poate da altceva.\n\nPentru început, citește [Primul capitol în 5 pași](/guides/start/your-first-chapter)."},
   "sv": {"heading": "Vad är annorlunda i boken?", "body": "L. Frank Baum gav ut The Wonderful Wizard of Oz år 1900. I boken är Dorothys skor av silver, och Plåtmannen är en skogshuggare av plåt. De röda skorna kommer från filmen från 1939, så i en ny version kan de vara av silver eller bytas ut mot något helt annat.\n\nBehöver du hjälp med första raden? Läs [Så börjar du en berättelse](/guides/start/how-to-start-a-story)."},
   "nb": {"heading": "Hva er annerledes i boken?", "body": "L. Frank Baum ga ut The Wonderful Wizard of Oz i 1900. I boken er skoene til Dorothy av sølv, og Blikkmannen er en tømmerhogger av blikk. De røde skoene kommer fra filmen fra 1939, så i en ny versjon kan de være av sølv eller bli til noe helt annet.\n\nTrenger du hjelp med den første linjen? Les [Slik begynner du en fortelling](/guides/start/how-to-start-a-story)."},
   "da": {"heading": "Hvad er anderledes i bogen?", "body": "L. Frank Baum udgav The Wonderful Wizard of Oz i 1900. I bogen er Dorothys sko af sølv, og Blikmanden er en skovhugger af blik. De røde sko kommer fra filmen fra 1939, så i en ny version kan de være af sølv eller blive til noget helt andet.\n\nMangler du hjælp til den første linje? Læs [Sådan begynder du en fortælling](/guides/start/how-to-start-a-story)."},
   "de": {"heading": "Was ist im Buch anders?", "body": "L. Frank Baum veröffentlichte The Wonderful Wizard of Oz im Jahr 1900. Im Buch sind Dorothys Schuhe silbern, und der Blechmann ist ein Holzfäller aus Blech. Die roten Schuhe stammen aus dem Film von 1939. In einer neuen Fassung können sie also silbern bleiben oder etwas ganz anderes werden.\n\nHilfe für den ersten Satz findest du in [So beginnst du eine Geschichte](/guides/start/how-to-start-a-story)."},
   "fr": {"heading": "Qu’est-ce qui change dans le livre ?", "body": "L. Frank Baum a publié The Wonderful Wizard of Oz en 1900. Dans le livre, les souliers de Dorothy sont en argent, et l’Homme de fer-blanc est un bûcheron. Les souliers rouges viennent du film de 1939. Dans une nouvelle version, ils peuvent donc rester en argent ou devenir tout autre chose.\n\nPour la première phrase, lis [Comment commencer une histoire](/guides/start/how-to-start-a-story)."},
   "es": {"heading": "¿Qué cambia en el libro?", "body": "L. Frank Baum publicó The Wonderful Wizard of Oz en 1900. En el libro, los zapatos de Dorothy son de plata y el Hombre de Hojalata es un leñador. Los zapatos rojos son de la película de 1939, así que en una versión nueva pueden seguir siendo de plata o ser otra cosa.\n\nPara la primera línea, lee [Cómo empezar una historia](/guides/start/how-to-start-a-story)."},
   "it": {"heading": "Che cosa cambia nel libro?", "body": "L. Frank Baum pubblicò The Wonderful Wizard of Oz nel 1900. Nel libro le scarpette di Dorothy sono d’argento e l’Uomo di Latta è un boscaiolo. Le scarpette rosse vengono dal film del 1939, quindi in una nuova versione possono restare d’argento o diventare qualcos’altro.\n\nPer la prima riga, leggi [Come iniziare una storia](/guides/start/how-to-start-a-story)."},
   "pt": {"heading": "O que é diferente no livro?", "body": "L. Frank Baum publicou The Wonderful Wizard of Oz em 1900. No livro, os sapatos de Dorothy são de prata e o Homem de Lata é um lenhador. Os sapatos vermelhos são do filme de 1939, então em uma nova versão eles podem continuar de prata ou virar outra coisa.\n\nPara a primeira frase, leia [Como começar uma história](/guides/start/how-to-start-a-story)."}},
  {"id": "read", "kind": "featured", "mode": "hand", "story_slugs": ["the-wonderful-wizard-of-oz-iit1r3"],
   "en": {"heading": "Read the book on {{productName}}"},
   "ro": {"heading": "Citește cartea pe {{productName}}, în engleză"},
   "sv": {"heading": "Läs boken på {{productName}}"},
   "nb": {"heading": "Les boken på {{productName}}"},
   "da": {"heading": "Læs bogen på {{productName}}"},
   "de": {"heading": "Lies das Buch auf {{productName}}"},
   "fr": {"heading": "Lis le livre sur {{productName}}"},
   "es": {"heading": "Lee el libro en {{productName}}"},
   "it": {"heading": "Leggi il libro su {{productName}}"},
   "pt": {"heading": "Leia o livro no {{productName}}"}},
  {"id": "how", "kind": "steps",
   "en": {"heading": "How it works", "entries": [{"title": "Join free", "body": "With Google, Microsoft, Discord or an email address."}, {"title": "Open the Writers’ hub", "body": "Choose “Write from this prompt” or start a new story."}, {"title": "Publish when it is ready", "body": "Publishing is free, and one chapter is enough."}]},
   "ro": {"heading": "Cum funcționează", "entries": [{"title": "Înscrie-te gratuit", "body": "Cu Google, Microsoft, Discord sau o adresă de e-mail."}, {"title": "Deschide Spațiul scriitorilor", "body": "Alege „Scrie pornind de la temă” sau începe o poveste nouă."}, {"title": "Publică atunci când e gata", "body": "Publicarea e gratuită și un singur capitol ajunge."}]},
   "sv": {"heading": "Så går det till", "entries": [{"title": "Gå med gratis", "body": "Med Google, Microsoft, Discord eller en e-postadress."}, {"title": "Öppna Skribenthubben", "body": "Välj ”Skriv utifrån övningen” eller börja på en ny berättelse."}, {"title": "Publicera när den är klar", "body": "Det är gratis att publicera, och det räcker med ett kapitel."}]},
   "nb": {"heading": "Slik gjør du", "entries": [{"title": "Bli med gratis", "body": "Med Google, Microsoft, Discord eller en e-postadresse."}, {"title": "Åpne Skribenthuben", "body": "Velg «Skriv med denne øvelsen», eller begynn på en ny fortelling."}, {"title": "Publiser når den er klar", "body": "Det er gratis å publisere, og ett kapittel er nok."}]},
   "da": {"heading": "Sådan foregår det", "entries": [{"title": "Bliv medlem gratis", "body": "Med Google, Microsoft, Discord eller en e-mailadresse."}, {"title": "Åbn Skribenthubben", "body": "Vælg »Skriv ud fra denne idé«, eller begynd på en ny fortælling."}, {"title": "Publicer, når den er klar", "body": "Det er gratis at publicere, og ét kapitel er nok."}]},
   "de": {"heading": "So funktioniert es", "entries": [{"title": "Kostenlos Mitglied werden", "body": "Mit Google, Microsoft, Discord oder einer E-Mail-Adresse."}, {"title": "Den Schreib-Hub öffnen", "body": "Wähle „Zu diesem Impuls schreiben“ oder beginne eine neue Geschichte."}, {"title": "Veröffentlichen, wenn sie fertig ist", "body": "Veröffentlichen ist kostenlos, und ein Kapitel genügt."}]},
   "fr": {"heading": "Comment participer", "entries": [{"title": "S’inscrire gratuitement", "body": "Avec Google, Microsoft, Discord ou une adresse e-mail."}, {"title": "Ouvrir le Coin écriture", "body": "Choisis « Écrire à partir de cette idée », ou commence une nouvelle histoire."}, {"title": "Publier quand c’est prêt", "body": "Publier est gratuit, et un seul chapitre suffit."}]},
   "es": {"heading": "Cómo funciona", "entries": [{"title": "Regístrate gratis", "body": "Con Google, Microsoft, Discord o un correo electrónico."}, {"title": "Abre el Rincón de escritura", "body": "Elige “Escribir con esta idea” o empieza una historia nueva."}, {"title": "Publica cuando esté lista", "body": "Publicar es gratis, y con un capítulo basta."}]},
   "it": {"heading": "Come funziona", "entries": [{"title": "Iscriviti gratis", "body": "Con Google, Microsoft, Discord o un indirizzo email."}, {"title": "Apri l’Angolo della scrittura", "body": "Scegli “Scrivi partendo da questo spunto” o inizia una nuova storia."}, {"title": "Pubblica quando è pronta", "body": "Pubblicare è gratis, e basta un capitolo."}]},
   "pt": {"heading": "Como funciona", "entries": [{"title": "Criar conta grátis", "body": "Com Google, Microsoft, Discord ou um e-mail."}, {"title": "Abrir o Cantinho da escrita", "body": "Escolha “Escrever a partir desta ideia” ou comece uma história nova."}, {"title": "Publicar quando estiver pronta", "body": "Publicar é grátis, e um capítulo basta."}]}},
  {"id": "join", "kind": "closing",
   "en": {"heading": "Which part of Oz would you keep?", "body": "The ideas above are only starting points, and another one is just as welcome."},
   "ro": {"heading": "Ce parte din Oz ai păstra?", "body": "Ideile de mai sus sunt doar puncte de plecare, iar alta e la fel de binevenită."},
   "sv": {"heading": "Vilken del av Oz skulle du behålla?", "body": "Idéerna ovan är bara en början. Har du en egen är den precis lika välkommen."},
   "nb": {"heading": "Hvilken del av Oz ville du beholdt?", "body": "Ideene over er bare en begynnelse. Har du en egen, er den like velkommen."},
   "da": {"heading": "Hvilken del af Oz ville du beholde?", "body": "Idéerne ovenfor er kun en begyndelse. Har du din egen, er den lige så velkommen."},
   "de": {"heading": "Was von Oz würdest du behalten?", "body": "Die Ideen oben sind nur ein Anfang. Eine eigene ist genauso willkommen."},
   "fr": {"heading": "Que garderais-tu d’Oz ?", "body": "Les pistes ci-dessus sont un point de départ. La tienne est la bienvenue aussi."},
   "es": {"heading": "¿Qué parte de Oz conservarías?", "body": "Las ideas de arriba son solo un punto de partida. La tuya también es bienvenida."},
   "it": {"heading": "Quale parte di Oz terresti?", "body": "Le idee qui sopra sono solo un punto di partenza. Anche la tua è benvenuta."},
   "pt": {"heading": "Que parte de Oz você manteria?", "body": "As ideias acima são só um ponto de partida. A sua também é bem-vinda."}}]}$page$::jsonb);

drop function pg_temp.publish_prompt_page(text, date, jsonb);

/*
 * Step 3: Prompt picks goes off. While it is on, the line under this week's prompt says that the best
 * three go on Prompt picks. A switch that staff set themselves is in the audit log and stays as they
 * left it. Staff switch it on again on the Writers' hub page of the staff site.
 */
update public.feature_flags
set is_enabled = false, updated_at = now()
where key = 'prompt_picks'
  and not exists (
    select 1 from public.audit_log
    where audit_log.target_type = 'feature_flags' and audit_log.target_id = 'prompt_picks');
