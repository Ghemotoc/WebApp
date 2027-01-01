-- S1-E20-28: an icon for every forum and space, and shorter lines under the forums (S1-E20-03).
--
-- What: one new field, icon, on forums and on spaces, holding one of the 62 Phosphor names staff and
-- members may pick (Robert, 1 Jan 2027, 14:59 to 15:07 UTC; handoff 2027-01-01_forum-icons). The 11
-- forums get their icons; every other forum and every space starts with chats-circle. The line under
-- each of the 11 forums gets Robin's short words, only where it still holds the text we shipped.
-- Who calls it: forum_index() and space_json() hand the icon to Together and the Spaces pages;
-- admin_save_forum(), create_space() and update_space() take it from the forms.

-- Step 1: the one list of names the database accepts. The website's list is the same
-- (src/lib/forumIcons.ts), and a test compares them.
create function public.is_forum_icon(icon text)
returns boolean language sql immutable set search_path = '' as $$
  select icon = any (array[
    'pen-nib', 'book-open', 'notebook', 'feather', 'mask-happy', 'quotes',
    'arrows-left-right', 'translate', 'envelope-open', 'text-aa', 'scissors', 'target',
    'sword', 'rocket-launch', 'heart', 'detective', 'ghost', 'hourglass',
    'mountains', 'map-trifold', 'castle-turret', 'scroll', 'fingerprint', 'smiley',
    'books', 'chats-circle', 'graduation-cap', 'hand-waving', 'users-three', 'lightbulb',
    'trophy', 'microphone-stage', 'calendar-blank', 'coffee', 'megaphone', 'lifebuoy',
    'music-notes', 'film-slate', 'game-controller', 'palette', 'camera', 'cooking-pot',
    'soccer-ball', 'globe-hemisphere-west', 'desktop', 'flask', 't-shirt', 'puzzle-piece',
    'paw-print', 'cat', 'bird', 'tree', 'flower', 'waves',
    'moon', 'plant', 'sun', 'leaf', 'snowflake', 'fire',
    'buildings', 'house-line'
  ]);
$$;
comment on function public.is_forum_icon(text) is 'Whether a name is one of the 62 icons a forum or space may show (S1-E20-28).';
-- Staff and members never write the tables: the definer functions below check the name.
revoke execute on function public.is_forum_icon(text) from public, anon, authenticated;

-- Step 2: the field. A forum or space made before today, and a new one nobody picked for, shows
-- chats-circle.
alter table public.forums add column icon text not null default 'chats-circle'
  constraint forums_icon_offered check (public.is_forum_icon(icon));
comment on column public.forums.icon is 'The Phosphor icon shown beside the name (S1-E20-28).';
alter table public.spaces add column icon text not null default 'chats-circle'
  constraint spaces_icon_offered check (public.is_forum_icon(icon));
comment on column public.spaces.icon is 'The Phosphor icon shown beside the name (S1-E20-28).';

-- Step 3: the 11 forums of the start, as the story lists them.
update public.forums set icon = 'book-open' where slug = 'first-chapters' and space_id is null;
update public.forums set icon = 'map-trifold' where slug = 'worldbuilding' and space_id is null;
update public.forums set icon = 'translate' where slug = 'language-help' and space_id is null;
update public.forums set icon = 'arrows-left-right' where slug = 'feedback-swap' and space_id is null;
update public.forums set icon = 'graduation-cap' where slug = 'school-reading-list' and space_id is null;
update public.forums set icon = 'notebook' where slug = 'true-stories-and-memoir' and space_id is null;
update public.forums set icon = 'pen-nib' where slug = 'essays-and-opinion' and space_id is null;
update public.forums set icon = 'hand-waving' where slug = 'introductions' and space_id is null;
update public.forums set icon = 'lightbulb' where slug = 'help-and-ideas' and space_id is null;
update public.forums set icon = 'trophy' where slug = 'contests' and space_id is null;

-- Step 4: the shorter lines. Each change only touches a line that still says what we shipped, so a
-- line staff rewrote stays as it is.
update public.forum_names set description = 'The first 1,000 words'
where language_code = 'en' and description = 'Openings and the first 1,000 words of a story'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'Primele 1.000 de cuvinte'
where language_code = 'ro' and description = 'Începuturi și primele 1.000 de cuvinte ale unei povești'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'De första 1 000 orden'
where language_code = 'sv' and description = 'Inledningar och de första 1 000 orden i en berättelse'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'De første 1000 ordene'
where language_code = 'nb' and description = 'Åpninger og de første 1000 ordene i en historie'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'De første 1.000 ord'
where language_code = 'da' and description = 'Åbninger og de første 1.000 ord af en historie'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'Die ersten 1.000 Wörter'
where language_code = 'de' and description = 'Anfänge und die ersten 1.000 Wörter einer Geschichte'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'Les 1 000 premiers mots'
where language_code = 'fr' and description = 'Des débuts et les 1 000 premiers mots d’une histoire'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'Las primeras 1000 palabras'
where language_code = 'es' and description = 'Comienzos y las primeras 1000 palabras de una historia'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'Le prime 1.000 parole'
where language_code = 'it' and description = 'Inizi e prime 1.000 parole di una storia'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'As primeiras 1.000 palavras'
where language_code = 'pt' and description = 'Começos e as primeiras 1.000 palavras de uma história'
  and forum_id = (select id from public.forums where slug = 'first-chapters' and space_id is null);
update public.forum_names set description = 'Maps, magic and invented places'
where language_code = 'en' and description = 'Maps, magic systems and invented places'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Hărți, magie și locuri inventate'
where language_code = 'ro' and description = 'Hărți, sisteme de magie și locuri inventate'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Kartor, magi och påhittade platser'
where language_code = 'sv' and description = 'Kartor, magisystem och påhittade platser'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Kart, magi og oppdiktede steder'
where language_code = 'nb' and description = 'Kart, magisystemer og oppdiktede steder'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Kort, magi og opdigtede steder'
where language_code = 'da' and description = 'Kort, magisystemer og opdigtede steder'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Karten, Magie und erfundene Orte'
where language_code = 'de' and description = 'Karten, Magiesysteme und erfundene Orte'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Cartes, magie et lieux inventés'
where language_code = 'fr' and description = 'Cartes, systèmes de magie et lieux inventés'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Mapas, magia y lugares inventados'
where language_code = 'es' and description = 'Mapas, sistemas de magia y lugares inventados'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Mappe, magia e luoghi inventati'
where language_code = 'it' and description = 'Mappe, sistemi di magia e luoghi inventati'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Mapas, magia e lugares inventados'
where language_code = 'pt' and description = 'Mapas, sistemas de magia e lugares inventados'
  and forum_id = (select id from public.forums where slug = 'worldbuilding' and space_id is null);
update public.forum_names set description = 'Grammar, spelling and finding the right word, in any language'
where language_code = 'en' and description = 'Grammar, diacritics and writing in Romanian or English'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Gramatică, ortografie și cuvântul potrivit, în orice limbă'
where language_code = 'ro' and description = 'Gramatică, diacritice și scrisul în română sau în engleză'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Grammatik, stavning och jakten på rätt ord, på vilket språk som helst'
where language_code = 'sv' and description = 'Grammatik, diakritiska tecken och att skriva på rumänska eller engelska'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Grammatikk, rettskriving og jakten på det rette ordet, på alle språk'
where language_code = 'nb' and description = 'Grammatikk, diakritiske tegn og skriving på rumensk eller engelsk'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Grammatik, stavning og jagten på det rigtige ord, på alle sprog'
where language_code = 'da' and description = 'Grammatik, diakritiske tegn og at skrive på rumænsk eller engelsk'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Grammatik, Rechtschreibung und die Suche nach dem richtigen Wort, in jeder Sprache'
where language_code = 'de' and description = 'Grammatik, Sonderzeichen und Schreiben auf Rumänisch oder Englisch'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Grammaire, orthographe et recherche du mot juste, dans toutes les langues'
where language_code = 'fr' and description = 'Grammaire, accents et écriture en roumain ou en anglais'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Gramática, ortografía y la palabra justa, en cualquier idioma'
where language_code = 'es' and description = 'Gramática, tildes y otros signos, y escritura en rumano o inglés'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Grammatica, ortografia e la parola giusta, in qualsiasi lingua'
where language_code = 'it' and description = 'Grammatica, segni diacritici e scrittura in rumeno o in inglese'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Gramática, ortografia e a palavra certa, em qualquer idioma'
where language_code = 'pt' and description = 'Gramática, acentos e outros sinais, e escrita em romeno ou inglês'
  and forum_id = (select id from public.forums where slug = 'language-help' and space_id is null);
update public.forum_names set description = 'Read a chapter, get a chapter read'
where language_code = 'en' and description = 'Swap chapters and give each other honest feedback'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Citești un capitol, ți se citește un capitol'
where language_code = 'ro' and description = 'Faceți schimb de capitole și spuneți-vă sincer părerea'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Läs ett kapitel, få ett kapitel läst'
where language_code = 'sv' and description = 'Byt kapitel och ge varandra ärlig feedback'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Les et kapittel, få et kapittel lest'
where language_code = 'nb' and description = 'Bytt kapitler og gi hverandre ærlige tilbakemeldinger'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Læs et kapitel, få et kapitel læst'
where language_code = 'da' and description = 'Byt kapitler, og giv hinanden ærlig feedback'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Lies ein Kapitel, dann liest jemand deins'
where language_code = 'de' and description = 'Tauscht Kapitel und gebt euch ehrliches Feedback'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Lis un chapitre, fais lire le tien'
where language_code = 'fr' and description = 'Échangez vos chapitres et donnez-vous des avis sincères'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Lee un capítulo y te leen otro'
where language_code = 'es' and description = 'Intercambien capítulos y dense opiniones sinceras'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Leggi un capitolo e fai leggere il tuo'
where language_code = 'it' and description = 'Scambiatevi i capitoli e datevi pareri sinceri'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'Leia um capítulo e tenha o seu lido'
where language_code = 'pt' and description = 'Troquem capítulos e deem opiniões sinceras'
  and forum_id = (select id from public.forums where slug = 'feedback-swap' and space_id is null);
update public.forum_names set description = 'What we’re reading'
where language_code = 'en' and description = 'What you’re reading and what you think of it'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Ce citim'
where language_code = 'ro' and description = 'Ce citești și ce crezi despre ce citești'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Vad vi läser'
where language_code = 'sv' and description = 'Vad du läser och vad du tycker om det'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Hva vi leser'
where language_code = 'nb' and description = 'Hva du leser, og hva du synes om det'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Hvad vi læser'
where language_code = 'da' and description = 'Hvad du læser, og hvad du synes om det'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Was wir gerade lesen'
where language_code = 'de' and description = 'Was du gerade liest und wie du es findest'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Ce qu’on lit'
where language_code = 'fr' and description = 'Ce que tu lis et ce que tu en penses'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Lo que estamos leyendo'
where language_code = 'es' and description = 'Qué lees y qué te parece'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'Che cosa stiamo leggendo'
where language_code = 'it' and description = 'Che cosa leggi e che cosa ne pensi'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'O que estamos lendo'
where language_code = 'pt' and description = 'O que anda lendo e o que acha do livro'
  and forum_id = (select id from public.forums where slug = 'book-talk' and space_id is null);
update public.forum_names set description = 'The books set for school'
where language_code = 'en' and description = 'Talk about the books you have to read for school'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Cărțile de citit pentru școală'
where language_code = 'ro' and description = 'Despre cărțile pe care trebuie să le citești pentru școală'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Böckerna vi läser i skolan'
where language_code = 'sv' and description = 'Prata om böckerna ni läser i skolan'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Bøkene vi leser på skolen'
where language_code = 'nb' and description = 'Snakk om bøkene dere leser på skolen'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Bøgerne, vi læser i skolen'
where language_code = 'da' and description = 'Snak om de bøger, I læser i skolen'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Die Bücher für die Schule'
where language_code = 'de' and description = 'Sprecht über die Bücher, die ihr für die Schule lesen müsst'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Les livres à lire pour l’école'
where language_code = 'fr' and description = 'Parlez des livres à lire pour l’école'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Los libros que pide la escuela'
where language_code = 'es' and description = 'Para hablar de los libros que hay que leer en clase'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'I libri da leggere per la scuola'
where language_code = 'it' and description = 'Per parlare dei libri da leggere per la scuola'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Os livros que a escola pede'
where language_code = 'pt' and description = 'Para falar dos livros que a escola pede'
  and forum_id = (select id from public.forums where slug = 'school-reading-list' and space_id is null);
update public.forum_names set description = 'Stories from real life'
where language_code = 'en' and description = 'Writing about your own life, your family and the places you know'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Povești din viața reală'
where language_code = 'ro' and description = 'Despre viața ta, familia ta și locurile pe care le cunoști'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Berättelser ur verkligheten'
where language_code = 'sv' and description = 'Att skriva om sitt eget liv, sin familj och platserna man känner'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Fortellinger fra virkeligheten'
where language_code = 'nb' and description = 'Å skrive om sitt eget liv, familien sin og stedene man kjenner'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Fortællinger fra virkeligheden'
where language_code = 'da' and description = 'At skrive om sit eget liv, sin familie og de steder, man kender'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Aus dem echten Leben'
where language_code = 'de' and description = 'Schreiben über das eigene Leben, die Familie und vertraute Orte'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Des histoires vécues'
where language_code = 'fr' and description = 'Écrire sur sa vie, sa famille et les lieux qu’on connaît'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Historias de la vida real'
where language_code = 'es' and description = 'Escribir sobre la propia vida, la familia y los lugares que conoces'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Storie di vita vera'
where language_code = 'it' and description = 'Scrivere della propria vita, della famiglia e dei luoghi che si conoscono'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Histórias da vida real'
where language_code = 'pt' and description = 'Escrever sobre a própria vida, a família e os lugares que se conhece'
  and forum_id = (select id from public.forums where slug = 'true-stories-and-memoir' and space_id is null);
update public.forum_names set description = 'Take a side, or think out loud'
where language_code = 'en' and description = 'Personal essays, opinion pieces and how to make an argument'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Ia poziție sau gândește cu voce tare'
where language_code = 'ro' and description = 'Eseuri personale, articole de opinie și cum construiești un argument'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Ta ställning eller tänk högt'
where language_code = 'sv' and description = 'Personliga essäer, åsiktstexter och hur man bygger ett argument'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Ta stilling, eller tenk høyt'
where language_code = 'nb' and description = 'Personlige essay, meningstekster og hvordan man bygger opp et argument'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Tag stilling, eller tænk højt'
where language_code = 'da' and description = 'Personlige essays, debattekster og hvordan man bygger et argument op'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Beziehe Stellung oder denk laut nach'
where language_code = 'de' and description = 'Persönliche Essays, Meinungstexte und wie man ein Argument aufbaut'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Prends parti ou pense à voix haute'
where language_code = 'fr' and description = 'Essais personnels, textes d’opinion et comment construire un argument'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Toma partido o piensa en voz alta'
where language_code = 'es' and description = 'Ensayos personales, textos de opinión y cómo construir un argumento'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Prendi posizione o pensa ad alta voce'
where language_code = 'it' and description = 'Saggi personali, testi di opinione e come costruire un’argomentazione'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Tome partido ou pense em voz alta'
where language_code = 'pt' and description = 'Ensaios pessoais, textos de opinião e como construir um argumento'
  and forum_id = (select id from public.forums where slug = 'essays-and-opinion' and space_id is null);
update public.forum_names set description = 'Say hello'
where language_code = 'en' and description = 'Say hello and tell us what you write'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Salută'
where language_code = 'ro' and description = 'Salută și spune-ne ce scrii'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Säg hej'
where language_code = 'sv' and description = 'Säg hej och berätta vad du skriver'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Si hei'
where language_code = 'nb' and description = 'Si hei og fortell hva du skriver'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Sig hej'
where language_code = 'da' and description = 'Sig hej, og fortæl, hvad du skriver'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Sag Hallo'
where language_code = 'de' and description = 'Sag Hallo und erzähl, was du schreibst'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Dis bonjour'
where language_code = 'fr' and description = 'Dis bonjour et raconte ce que tu écris'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Saluda'
where language_code = 'es' and description = 'Saluda y cuenta qué escribes'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Saluta'
where language_code = 'it' and description = 'Saluta e racconta che cosa scrivi'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Diga oi'
where language_code = 'pt' and description = 'Diga oi e conte o que escreve'
  and forum_id = (select id from public.forums where slug = 'introductions' and space_id is null);
update public.forum_names set description = 'Questions, bugs and ideas'
where language_code = 'en' and description = 'Questions about the app, bug reports and ideas for new features'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Întrebări, erori și idei'
where language_code = 'ro' and description = 'Întrebări despre aplicație, erori găsite și idei pentru funcții noi'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Frågor, fel och idéer'
where language_code = 'sv' and description = 'Frågor om appen, felrapporter och idéer till nya funktioner'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Spørsmål, feil og ideer'
where language_code = 'nb' and description = 'Spørsmål om appen, feilmeldinger og ideer til nye funksjoner'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Spørgsmål, fejl og idéer'
where language_code = 'da' and description = 'Spørgsmål om appen, fejlmeldinger og idéer til nye funktioner'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Fragen, Fehler und Ideen'
where language_code = 'de' and description = 'Fragen zur App, Fehlermeldungen und Ideen für neue Funktionen'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Questions, bugs et idées'
where language_code = 'fr' and description = 'Questions sur l’application, bugs à signaler et idées de nouvelles fonctions'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Preguntas, errores e ideas'
where language_code = 'es' and description = 'Preguntas sobre la aplicación, avisos de errores e ideas para nuevas funciones'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Domande, errori e idee'
where language_code = 'it' and description = 'Domande sull’app, segnalazioni di errori e idee per nuove funzioni'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Perguntas, erros e ideias'
where language_code = 'pt' and description = 'Perguntas sobre o aplicativo, avisos de erros e ideias para novas funções'
  and forum_id = (select id from public.forums where slug = 'help-and-ideas' and space_id is null);
update public.forum_names set description = 'Prompts and challenges'
where language_code = 'en' and description = 'Writing contests, prompts and challenges'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Teme și provocări'
where language_code = 'ro' and description = 'Concursuri de scris, teme și provocări'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Skrivövningar och utmaningar'
where language_code = 'sv' and description = 'Skrivtävlingar, skrividéer och utmaningar'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Skriveøvelser og utfordringer'
where language_code = 'nb' and description = 'Skrivekonkurranser, skriveideer og utfordringer'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Skriveidéer og udfordringer'
where language_code = 'da' and description = 'Skrivekonkurrencer, skriveidéer og udfordringer'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Schreibimpulse und Aufgaben'
where language_code = 'de' and description = 'Schreibwettbewerbe, Schreibideen und Herausforderungen'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Idées d’écriture et défis'
where language_code = 'fr' and description = 'Concours d’écriture, idées d’écriture et défis'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Ideas para escribir y retos'
where language_code = 'es' and description = 'Concursos de escritura, ideas para escribir y retos'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Spunti e sfide'
where language_code = 'it' and description = 'Concorsi di scrittura, spunti e sfide'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);
update public.forum_names set description = 'Ideias para escrever e desafios'
where language_code = 'pt' and description = 'Concursos de escrita, ideias para escrever e desafios'
  and forum_id = (select id from public.forums where slug = 'contests' and space_id is null);

-- Step 5: forum_index() gains the icon column, so it is dropped and made again (its grants with it).
drop function public.forum_index(text);
CREATE OR REPLACE FUNCTION public.forum_index(language_code text)
 RETURNS TABLE(id uuid, parent_id uuid, level smallint, slug text, "position" integer, is_pinned boolean, accent public.forum_accent, name text, description text, thread_count bigint, post_count bigint, latest_activity_at timestamp with time zone, latest_post jsonb, has_unread boolean, icon text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select forums.id, forums.parent_id, forums.level, forums.slug, forums.position, forums.is_pinned,
    forums.accent, names.name, names.description,
    numbers.thread_count, numbers.post_count, latest.posted_at,
    case when latest.post_id is not null then jsonb_build_object(
      'thread_title', latest.thread_title,
      'thread_address', '/forums/' || forums.slug || '/' || latest.thread_number || '?post=' || latest.post_number,
      'writer_handle', latest.writer ->> 'handle',
      'writer_name', latest.writer ->> 'display_name',
      'is_staff', coalesce((latest.writer ->> 'is_staff')::boolean, false),
      'posted_at', latest.posted_at) end,
    public.forum_has_unread(forums.id),
    forums.icon
  from public.forums
  cross join lateral public.forum_name_in(forums.id, forum_index.language_code) as names
  cross join lateral (
    select count(distinct live_threads.id) as thread_count, count(live_posts.id) as post_count
    from public.forum_threads as live_threads
    left join public.forum_posts as live_posts
      on live_posts.thread_id = live_threads.id and live_posts.deleted_at is null
    where live_threads.forum_id = forums.id and live_threads.deleted_at is null
  ) as numbers
  left join lateral (
    select newest.id as post_id, newest.post_number, newest.created_at as posted_at,
      thread.title as thread_title, thread.thread_number, public.forum_person_json(newest.user_id) as writer
    from public.forum_threads as thread
    join public.forum_posts as newest on newest.thread_id = thread.id
    where thread.forum_id = forums.id and public.forum_thread_is_shown(thread)
      and public.forum_post_state_for_caller(newest) = 'live'
    order by newest.created_at desc
    limit 1
  ) as latest on true
  where forums.deleted_at is null and forums.space_id is null;
$function$;
comment on function public.forum_index(text) is 'The forum index in one language: every live forum with its icon, numbers, latest post and whether it has new posts for the caller (S1-E8-01, S1-E8-02, S1-E8-04, S1-E20-28).';
revoke all on function public.forum_index(text) from public;
grant execute on function public.forum_index(text) to anon, authenticated;

-- Step 6: a space's screens get its icon.
CREATE OR REPLACE FUNCTION public.space_json(target public.spaces)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object(
    'id', target.id,
    'slug', target.slug,
    'forum_slug', 'space-' || target.slug,
    'name', target.name,
    'kind', target.kind,
    'locks_at', target.locks_at,
    'is_locked', public.space_is_locked(target),
    -- CLASSES-d: an archived class is locked for good; the school's name prints on certificates.
    'is_archived', target.archived_at is not null,
    'school_name', target.school_name,
    'description', target.description,
    'rules', target.rules,
    'age_group', case when target.kind = 'open'
                        and (target.age_group = public.space_age_group_of_caller()
                             or public.space_is_member(target.id) or public.staff_may('moderation', 'view'))
                      then target.age_group end,
    'readers', target.readers,
    'posting', target.posting,
    'joining', target.joining,
    'banner', target.banner,
    'icon', target.icon,
    'banner_picture', (select public.picture_state_json(picture_checks) from public.picture_checks
                       where picture_checks.id = target.banner_picture_id
                         and picture_checks.deleted_at is null),
    -- G8b: the space's logo, once uploaded; null when it has none (the boards then show no picture).
    'logo_picture', (select public.picture_state_json(picture_checks) from public.picture_checks
                     where picture_checks.id = target.logo_picture_id
                       and picture_checks.deleted_at is null),
    'owner', public.forum_person_json(target.user_id),
    'member_count', (select count(*)::integer from public.space_members
                     where space_members.space_id = target.id and space_members.status = 'active'),
    'thread_count', (select count(*)::integer from public.forum_threads
                     where forum_threads.forum_id = public.space_forum_id(target.id) and forum_threads.deleted_at is null),
    'latest_activity_at', public.space_latest_activity(target),
    'created_at', target.created_at,
    'viewer', public.space_viewer_json(target));
$function$;

-- Step 7: the staff list and form carry the icon.
drop function public.admin_list_forums();
CREATE OR REPLACE FUNCTION public.admin_list_forums()
 RETURNS TABLE(id uuid, parent_id uuid, level smallint, slug text, "position" integer, is_pinned boolean, accent public.forum_accent, names jsonb, missing_languages text[], icon text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  -- Only forum staff may see the list.
  perform public.require_forum_staff();
  -- Every live public forum, with its names per language and the interface languages it lacks.
  return query
  select forums.id, forums.parent_id, forums.level, forums.slug, forums.position, forums.is_pinned,
    forums.accent,
    coalesce((select jsonb_object_agg(forum_names.language_code,
        jsonb_build_object('name', forum_names.name, 'description', forum_names.description,
          'posting_hint', forum_names.posting_hint))
      from public.forum_names where forum_names.forum_id = forums.id), '{}'::jsonb),
    array(select languages.code from public.languages
      where languages.is_interface and languages.status = 'open' and not exists (
        select 1 from public.forum_names
        where forum_names.forum_id = forums.id and forum_names.language_code = languages.code)
      order by languages.code),
    forums.icon
  from public.forums
  where forums.deleted_at is null and forums.space_id is null
  order by forums.level, forums.position, forums.slug;
end;
$function$;
comment on function public.admin_list_forums() is 'Every live forum with its names and icon, for staff (FORUMS-1a, S1-E20-28).';
revoke all on function public.admin_list_forums() from public, anon;
grant execute on function public.admin_list_forums() to authenticated;
drop function public.admin_save_forum(uuid, uuid, text, integer, boolean, public.forum_accent, jsonb);
CREATE OR REPLACE FUNCTION public.admin_save_forum(forum_id uuid, parent_id uuid, slug text, sort_position integer, is_pinned boolean, accent public.forum_accent, names jsonb, icon text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  problems text[];
  before_forum jsonb;
  saved_id uuid;
begin
  perform public.require_forum_staff();
  -- Step 1: the names, the address and the pin, before anything is written.
  problems := public.forum_name_problems(names);
  if admin_save_forum.slug is null or admin_save_forum.slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$'
     or char_length(admin_save_forum.slug) not between 2 and 60 then
    problems := array_append(problems, 'slug:format');
  end if;
  -- An address stays taken by a removed forum too, so an old link never leads somewhere new.
  if exists (select 1 from public.forums where forums.slug = admin_save_forum.slug
             and forums.id is distinct from admin_save_forum.forum_id) then
    problems := array_append(problems, 'slug:taken');
  end if;
  if coalesce(admin_save_forum.is_pinned, false) and admin_save_forum.parent_id is not null then
    problems := array_append(problems, 'pin:not_category');
  end if;
  -- A missing icon keeps what the forum has; any other name outside the 62 is refused.
  if admin_save_forum.icon is not null and not public.is_forum_icon(admin_save_forum.icon) then
    problems := array_append(problems, 'icon:unknown');
  end if;
  if cardinality(problems) > 0 then
    raise exception 'Fix the forum before saving.' using errcode = 'check_violation', hint = array_to_string(problems, ',');
  end if;
  -- Step 2: add it, or change the one staff opened (the level trigger checks the parent).
  if admin_save_forum.forum_id is null then
    insert into public.forums (parent_id, slug, position, is_pinned, accent, icon)
    values (admin_save_forum.parent_id, admin_save_forum.slug, greatest(coalesce(sort_position, 0), 0),
      coalesce(admin_save_forum.is_pinned, false), coalesce(admin_save_forum.accent, 'plum'),
      coalesce(admin_save_forum.icon, 'chats-circle'))
    returning forums.id into saved_id;
  else
    before_forum := public.forum_as_json(admin_save_forum.forum_id);
    update public.forums
    set parent_id = admin_save_forum.parent_id, slug = admin_save_forum.slug,
      position = greatest(coalesce(sort_position, 0), 0),
      is_pinned = coalesce(admin_save_forum.is_pinned, false),
      accent = coalesce(admin_save_forum.accent, 'plum'),
      icon = coalesce(admin_save_forum.icon, forums.icon)
    where forums.id = admin_save_forum.forum_id and forums.deleted_at is null
    returning forums.id into saved_id;
    if saved_id is null then
      raise exception 'There is no forum with that id.' using errcode = 'no_data_found';
    end if;
  end if;
  -- Step 3: the names, then the audit log in the same transaction.
  perform public.write_forum_names(saved_id, names);
  perform public.log_staff_action(
    case when before_forum is null then 'forum.created' else 'forum.changed' end,
    'forums', saved_id::text, null, null, before_forum, public.forum_as_json(saved_id));
  return saved_id;
end;
$function$;
comment on function public.admin_save_forum(uuid, uuid, text, integer, boolean, public.forum_accent, jsonb, text) is 'Adds or changes a forum category, forum or subforum; owner and admin; logged (S1-E8-01, S1-E20-28).';
revoke all on function public.admin_save_forum(uuid, uuid, text, integer, boolean, public.forum_accent, jsonb, text) from public, anon;
grant execute on function public.admin_save_forum(uuid, uuid, text, integer, boolean, public.forum_accent, jsonb, text) to authenticated;

-- Step 8: members pick the icon when they start or change a space.
drop function public.create_space(text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner);
CREATE OR REPLACE FUNCTION public.create_space(name text, description text, rules text DEFAULT ''::text, posting public.space_posting DEFAULT 'members'::public.space_posting, joining public.space_joining DEFAULT 'approve'::public.space_joining, readers public.space_readers DEFAULT 'members'::public.space_readers, banner public.space_banner DEFAULT 'plum'::public.space_banner, icon text DEFAULT 'chats-circle'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller_id uuid := public.require_space_starter();
  age_group public.space_age_group := public.space_age_group_of_caller();
  clean_name text := public.check_space_text(name, 'name');
  new_space public.spaces;
begin
  -- Step 1: the spam limit, then the name only once.
  perform public.take_rate_limit('space_create');
  if exists (select 1 from public.spaces
             where spaces.name_key = public.space_name_key(clean_name) and spaces.deleted_at is null) then
    raise exception 'Another space has this name.' using errcode = 'check_violation', hint = 'name:taken';
  end if;
  -- The icon must be one of the 62.
  if create_space.icon is not null and not public.is_forum_icon(create_space.icon) then
    raise exception 'That icon isn''t offered.' using errcode = 'check_violation', hint = 'icon:unknown';
  end if;
  -- Step 2: the space, read by everybody unless it is an under-16 space its owner keeps to members.
  insert into public.spaces (user_id, slug, name, name_key, description, rules, age_group, readers,
                             posting, joining, banner, icon)
  values (caller_id, public.space_slug_for(clean_name), clean_name, public.space_name_key(clean_name),
          public.check_space_text(description, 'description'), public.check_space_text(rules, 'rules'),
          age_group,
          case when age_group = 'under_16' then coalesce(create_space.readers, 'members') else 'everybody' end,
          coalesce(create_space.posting, 'members'), coalesce(create_space.joining, 'approve'),
          coalesce(create_space.banner, 'plum'),
          coalesce(create_space.icon, 'chats-circle'))
  returning * into new_space;
  -- Step 3: its hidden forum, named after it, and the owner as its first member.
  insert into public.forums (slug, space_id) values ('space-' || new_space.slug, new_space.id);
  perform public.write_space_forum_names(new_space.id, new_space.name);
  insert into public.space_members (user_id, space_id, role, status, joined_at)
  values (caller_id, new_space.id, 'owner', 'active', now());
  return jsonb_build_object('slug', new_space.slug);
end;
$function$;
comment on function public.create_space(text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner, text) is 'Starts a space with its owner, age group, icon and hidden forum; the spam limit only (S1-E8-06, S1-E20-28).';
revoke all on function public.create_space(text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner, text) from public, anon;
grant execute on function public.create_space(text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner, text) to authenticated;
drop function public.update_space(text, text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner);
CREATE OR REPLACE FUNCTION public.update_space(slug text, name text, description text, rules text DEFAULT ''::text, posting public.space_posting DEFAULT NULL::public.space_posting, joining public.space_joining DEFAULT NULL::public.space_joining, readers public.space_readers DEFAULT NULL::public.space_readers, banner public.space_banner DEFAULT NULL::public.space_banner, icon text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  space public.spaces := public.space_for_power(update_space.slug, 'settings');
  before_change public.spaces := space;
  clean_name text := public.check_space_text(name, 'name');
begin
  -- Step 1: a new name is still only once.
  if exists (select 1 from public.spaces
             where spaces.name_key = public.space_name_key(clean_name) and spaces.deleted_at is null
               and spaces.id <> space.id) then
    raise exception 'Another space has this name.' using errcode = 'check_violation', hint = 'name:taken';
  end if;
  -- The icon must be one of the 62; a missing one keeps what the space has.
  if update_space.icon is not null and not public.is_forum_icon(update_space.icon) then
    raise exception 'That icon isn''t offered.' using errcode = 'check_violation', hint = 'icon:unknown';
  end if;
  -- Step 2: the change; a 16+ space stays read by everybody (S1-E8-06 criterion 5).
  update public.spaces set
    name = clean_name,
    name_key = public.space_name_key(clean_name),
    description = public.check_space_text(update_space.description, 'description'),
    rules = public.check_space_text(update_space.rules, 'rules'),
    posting = coalesce(update_space.posting, spaces.posting),
    joining = coalesce(update_space.joining, spaces.joining),
    readers = case when spaces.age_group = 'under_16' then coalesce(update_space.readers, spaces.readers) else 'everybody' end,
    banner = coalesce(update_space.banner, spaces.banner),
    icon = coalesce(update_space.icon, spaces.icon)
  where spaces.id = space.id
  returning * into space;
  perform public.write_space_forum_names(space.id, space.name);
  -- Step 3: the log, with what changed.
  perform public.log_space_action(space, 'settings_changed', null, null, null, jsonb_build_object(
    'before', jsonb_build_object('name', before_change.name, 'posting', before_change.posting,
                                 'joining', before_change.joining, 'readers', before_change.readers,
                                 'banner', before_change.banner, 'icon', before_change.icon),
    'after', jsonb_build_object('name', space.name, 'posting', space.posting, 'joining', space.joining,
                                'readers', space.readers, 'banner', space.banner, 'icon', space.icon)));
  return public.space_json(space);
end;
$function$;
comment on function public.update_space(text, text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner, text) is 'Changes a space''s name, description, rules, icon and settings, for the owner and moderators with the settings power; logged (S1-E8-06, S1-E8-07, S1-E20-28).';
revoke all on function public.update_space(text, text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner, text) from public, anon;
grant execute on function public.update_space(text, text, text, text, public.space_posting, public.space_joining, public.space_readers, public.space_banner, text) to authenticated;

-- Step 9: the newest threads of every forum, for Together while the community is small
-- (S1-E20-03). What a person may see is decided by forum_thread_is_shown(), as everywhere else:
-- removed threads, blocks and the rules for under-18s apply. Spaces have their own pages.
create function public.forum_newest_threads(language_code text, how_many integer default 5)
returns table (forum_slug text, forum_name text, thread_number bigint, title text,
               writer_name text, created_at timestamptz, reply_count integer)
language sql stable security definer set search_path = '' as $$
  select forums.slug, names.name, threads.thread_number, threads.title,
    public.forum_person_json(threads.user_id) ->> 'display_name', threads.created_at,
    greatest(public.forum_live_post_count(threads.id) - 1, 0)::integer
  from public.forum_threads as threads
  join public.forums on forums.id = threads.forum_id
  cross join lateral public.forum_name_in(forums.id, forum_newest_threads.language_code) as names
  where forums.deleted_at is null and forums.space_id is null
    and public.forum_thread_is_shown(threads)
  order by threads.created_at desc, threads.thread_number desc
  limit least(greatest(coalesce(how_many, 5), 1), 10);
$$;

comment on function public.forum_newest_threads(text, integer) is 'The newest threads of every forum the caller may open, for Together (S1-E20-03).';
revoke all on function public.forum_newest_threads(text, integer) from public;
grant execute on function public.forum_newest_threads(text, integer) to anon, authenticated;
