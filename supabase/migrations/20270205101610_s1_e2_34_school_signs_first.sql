/*
 * Migration: a school signs an agreement before a teacher gets the Teacher badge, in Help, on the
 * public pages and in the ready answers (story S1-E2-34; epic S1-E2).
 *
 * Why: Robert, 28 Dec 2026, 08:42 UTC, chose "No, contract first": nobody new gets the badge until
 * the school has signed, and schools can't sign yet. Settings shows no form from the same release,
 * so these texts change on the same day.
 * What it does, in the ten languages of the site:
 *   1. a new version of the Help page how-to-class-space (the list under "Run one as a teacher");
 *   2. a new version of the questions what-is-the-site and class-space (one sentence each);
 *   3. a new version of the page for teachers (the first step, a first question "How does a school
 *      start?", the button, the price, the countries and the last box, so that nothing promises a
 *      class today; Laura, LEGAL) and of About us (the text under the title);
 *   4. a ready answer "Teacher badge" for support, in English and Romanian.
 * Words: Anna (pages), Mia (Help and the ready answer), Laura (the sentence "We can’t sign
 * agreements with schools yet"), Robin (languages), 28 Dec 2026.
 * What stays: only a text that is word for word the old one changes, so words that staff changed
 *   stay. The versions before stay in the history. Running the file twice adds nothing.
 * When schools can sign: change these texts again, together with openTeacherCheckWays.ts.
 * What reads the result: published_help_pages(), the published questions and landing_page() on the
 *   website and in the apps; support staff insert the ready answer into a ticket.
 * Tested in: supabase/tests/database/714-school-signs-first.test.sql.
 */

/* ---------- 1. Help and the questions: the old words and the new ones ---------- */

-- One row is one part of one text in one language; content_field says where the text stands.
create temporary table text_changes (
  content_kind text not null,
  entry_key text not null,
  language_code text not null,
  content_field text not null,
  old_words text not null,
  new_words text not null
);

insert into text_changes
  (content_kind, entry_key, language_code, content_field, old_words, new_words) values
  ('help_page', 'how-to-class-space', 'en', 'body', $t$1. Open [Settings](/settings) and find **Teacher badge**. Confirm a school email address or upload proof that you teach. We check proof in about two working days.
2. Create the class space and make a class code.
3. Share the code or print the invite sheet for the class.$t$, $t$1. The school signs an agreement with us first. We can’t sign agreements with schools yet. [Write to us](/contact) and we’ll tell you when we can.
2. After the school has signed, we check that you teach there and give you the **Teacher badge**.
3. Create the class space and make a class code.
4. Share the code or print the invite sheet for the class.

Already have the badge? You keep it, and you can go straight to step 3.$t$),
  ('question', 'what-is-the-site', 'en', 'answer', $t$Teachers can open a private space for a class.$t$, $t$Schools can write to us about a private space for a class.$t$),
  ('question', 'class-space', 'en', 'answer', $t$Class spaces never show ads.$t$, $t$Class spaces never show ads. The school signs an agreement with us first, so write to us.$t$),
  ('help_page', 'how-to-class-space', 'ro', 'body', $t$1. Deschide [Setări](/settings) și găsește **Insigna de Profesor**. Confirmă o adresă de email de la școală sau încarcă o dovadă că predai. Verificăm dovada în circa două zile lucrătoare.
2. Creează spațiul de clasă și fă un cod al clasei.
3. Trimite codul sau tipărește foaia de invitație pentru clasă.$t$, $t$1. Mai întâi școala semnează un acord cu noi. Încă nu putem semna acorduri cu școlile. [Scrie-ne](/contact) și te anunțăm când se poate.
2. După ce școala a semnat, verificăm că predai acolo și îți dăm **Insigna de Profesor**.
3. Creează spațiul de clasă și fă un cod al clasei.
4. Trimite codul sau tipărește foaia de invitație pentru clasă.

Ai deja insigna? O păstrezi și poți trece direct la pasul 3.$t$),
  ('question', 'what-is-the-site', 'ro', 'answer', $t$Profesorii pot deschide un spațiu privat pentru clasă.$t$, $t$Școlile ne pot scrie ca să aibă un spațiu privat pentru o clasă.$t$),
  ('question', 'class-space', 'ro', 'answer', $t$Spațiile de clasă nu au niciodată reclame.$t$, $t$Spațiile de clasă nu au niciodată reclame. Mai întâi școala semnează un acord cu noi, așa că scrie-ne.$t$),
  ('help_page', 'how-to-class-space', 'sv', 'body', $t$1. Öppna [Inställningar](/settings) och gå till **Lärarmärke**. Bekräfta en e-postadress från skolan eller ladda upp ett bevis på att du undervisar. Vi kontrollerar beviset inom ungefär två arbetsdagar.
2. Skapa klassrummet och en klasskod.
3. Dela koden eller skriv ut inbjudan till klassen.$t$, $t$1. Först skriver skolan under ett avtal med oss. Vi kan inte skriva avtal med skolor än. [Skriv till oss](/contact), så hör vi av oss när det går.
2. När skolan har skrivit under kontrollerar vi att du undervisar där och ger dig **Lärarmärket**.
3. Skapa klassrummet och en klasskod.
4. Dela koden eller skriv ut inbjudan till klassen.

Har du redan märket? Då behåller du det och kan gå direkt till steg 3.$t$),
  ('question', 'what-is-the-site', 'sv', 'answer', $t$Lärare kan öppna ett privat rum för en klass.$t$, $t$Skolor kan skriva till oss om ett privat rum för en klass.$t$),
  ('question', 'class-space', 'sv', 'answer', $t$Klassrum visar aldrig annonser.$t$, $t$Klassrum visar aldrig annonser. Först skriver skolan under ett avtal med oss, så skriv till oss.$t$),
  ('help_page', 'how-to-class-space', 'nb', 'body', $t$1. Åpne [Innstillinger](/settings) og finn **Lærermerke**. Bekreft en e-postadresse fra skolen, eller last opp et bevis på at du underviser. Vi kontrollerer beviset i løpet av omtrent to virkedager.
2. Lag klasserommet og en klassekode.
3. Del koden, eller skriv ut invitasjonsarket til klassen.$t$, $t$1. Først signerer skolen en avtale med oss. Vi kan ikke inngå avtaler med skoler ennå. [Skriv til oss](/contact), så sier vi fra når det går.
2. Når skolen har signert, kontrollerer vi at du underviser der, og gir deg **Lærermerket**.
3. Lag klasserommet og en klassekode.
4. Del koden, eller skriv ut invitasjonsarket til klassen.

Har du allerede merket? Da beholder du det og kan gå rett til trinn 3.$t$),
  ('question', 'what-is-the-site', 'nb', 'answer', $t$Lærere kan åpne et privat rom for en klasse.$t$, $t$Skoler kan skrive til oss om et privat rom for en klasse.$t$),
  ('question', 'class-space', 'nb', 'answer', $t$Klasserom viser aldri annonser.$t$, $t$Klasserom viser aldri annonser. Først signerer skolen en avtale med oss, så skriv til oss.$t$),
  ('help_page', 'how-to-class-space', 'da', 'body', $t$1. Åbn [Indstillinger](/settings), og find **Lærermærke**. Bekræft en e-mailadresse fra skolen, eller upload et bevis på, at du underviser. Vi kontrollerer beviset på cirka to arbejdsdage.
2. Opret klasserummet, og lav en klassekode.
3. Del koden, eller udskriv arket med invitationen til klassen.$t$, $t$1. Først underskriver skolen en aftale med os. Vi kan ikke indgå aftaler med skoler endnu. [Skriv til os](/contact), så siger vi til, når det kan lade sig gøre.
2. Når skolen har skrevet under, kontrollerer vi, at du underviser der, og giver dig **Lærermærket**.
3. Opret klasserummet, og lav en klassekode.
4. Del koden, eller udskriv arket med invitationen til klassen.

Har du allerede mærket? Så beholder du det og kan gå direkte til trin 3.$t$),
  ('question', 'what-is-the-site', 'da', 'answer', $t$Lærere kan åbne et privat rum til en klasse.$t$, $t$Skoler kan skrive til os om et privat rum til en klasse.$t$),
  ('question', 'class-space', 'da', 'answer', $t$Klasserum viser aldrig annoncer.$t$, $t$Klasserum viser aldrig annoncer. Først underskriver skolen en aftale med os, så skriv til os.$t$),
  ('help_page', 'how-to-class-space', 'de', 'body', $t$1. Öffne die [Einstellungen](/settings) und suche **Lehrkraft-Abzeichen**. Bestätige eine Schul-E-Mail-Adresse oder lade einen Nachweis hoch, dass du unterrichtest. Nachweise prüfen wir in etwa zwei Arbeitstagen.
2. Eröffne den Klassenraum und erstelle einen Klassencode.
3. Teile den Code oder drucke das Einladungsblatt für die Klasse.$t$, $t$1. Zuerst unterschreibt die Schule eine Vereinbarung mit uns. Wir können noch keine Vereinbarungen mit Schulen unterschreiben. [Schreib uns](/contact), dann sagen wir Bescheid, sobald es geht.
2. Sobald die Schule unterschrieben hat, prüfen wir, ob du dort unterrichtest, und geben dir das **Lehrkraft-Abzeichen**.
3. Eröffne den Klassenraum und erstelle einen Klassencode.
4. Teile den Code oder drucke das Einladungsblatt für die Klasse.

Hast du das Abzeichen schon? Dann behältst du es und kannst gleich mit Schritt 3 anfangen.$t$),
  ('question', 'what-is-the-site', 'de', 'answer', $t$Lehrkräfte können einen privaten Raum für eine Klasse eröffnen.$t$, $t$Schulen können uns wegen eines privaten Raums für eine Klasse schreiben.$t$),
  ('question', 'class-space', 'de', 'answer', $t$In Klassenräumen gibt es nie Werbung.$t$, $t$In Klassenräumen gibt es nie Werbung. Zuerst unterschreibt die Schule eine Vereinbarung mit uns. Schreib uns also einfach.$t$),
  ('help_page', 'how-to-class-space', 'fr', 'body', $t$1. Ouvre les [Paramètres](/settings) et trouve **Badge Enseignement**. Confirme une adresse e-mail scolaire ou importe une preuve que tu enseignes. Nous vérifions la preuve en deux jours ouvrés environ.
2. Crée l’espace de classe et un code de classe.
3. Partage le code ou imprime la feuille d’invitation pour la classe.$t$, $t$1. L’école signe d’abord un accord avec nous. Nous ne pouvons pas encore signer d’accords avec les écoles. [Écris-nous](/contact) et nous te préviendrons dès que ce sera possible.
2. Une fois que l’école a signé, nous vérifions que tu y enseignes et nous te donnons le **badge Enseignement**.
3. Crée l’espace de classe et un code de classe.
4. Partage le code ou imprime la feuille d’invitation pour la classe.

Tu as déjà le badge ? Tu le gardes, et tu peux passer directement à l’étape 3.$t$),
  ('question', 'what-is-the-site', 'fr', 'answer', $t$Les enseignants peuvent ouvrir un espace privé pour une classe.$t$, $t$Les écoles peuvent nous écrire pour avoir un espace privé pour une classe.$t$),
  ('question', 'class-space', 'fr', 'answer', $t$Un espace de classe ne montre jamais de publicité.$t$, $t$Un espace de classe ne montre jamais de publicité. L’école signe d’abord un accord avec nous, alors écris-nous.$t$),
  ('help_page', 'how-to-class-space', 'es', 'body', $t$1. Abre [Configuración](/settings) y busca **Distintivo Docente**. Confirma un correo electrónico de la escuela o sube una prueba de que das clases. Revisamos la prueba en unos dos días hábiles.
2. Crea el espacio de clase y genera un código de clase.
3. Comparte el código o imprime la hoja de invitación para la clase.$t$, $t$1. Primero la escuela firma un acuerdo con nosotros. Todavía no podemos firmar acuerdos con escuelas. [Escríbenos](/contact) y te avisaremos cuando sea posible.
2. Cuando la escuela haya firmado, comprobamos que das clases allí y te damos el **distintivo Docente**.
3. Crea el espacio de clase y genera un código de clase.
4. Comparte el código o imprime la hoja de invitación para la clase.

¿Ya tienes el distintivo? Lo conservas y puedes ir directamente al paso 3.$t$),
  ('question', 'what-is-the-site', 'es', 'answer', $t$Los docentes pueden abrir un espacio privado para una clase.$t$, $t$Las escuelas pueden escribirnos para tener un espacio privado para una clase.$t$),
  ('question', 'class-space', 'es', 'answer', $t$Los espacios de clase nunca muestran publicidad.$t$, $t$Los espacios de clase nunca muestran publicidad. Primero la escuela firma un acuerdo con nosotros, así que escríbenos.$t$),
  ('help_page', 'how-to-class-space', 'it', 'body', $t$1. Apri le [Impostazioni](/settings) e trova **Badge Docente**. Conferma un indirizzo email della scuola o carica una prova che insegni. Controlliamo le prove in circa due giorni lavorativi.
2. Crea lo spazio classe e un codice della classe.
3. Condividi il codice o stampa il foglio di invito per la classe.$t$, $t$1. Prima la scuola firma un accordo con noi. Per ora non possiamo firmare accordi con le scuole. [Scrivici](/contact) e ti avvisiamo appena si può.
2. Quando la scuola ha firmato, controlliamo che insegni lì e ti diamo il **badge Docente**.
3. Crea lo spazio classe e un codice della classe.
4. Condividi il codice o stampa il foglio di invito per la classe.

Hai già il badge? Resta tuo, e puoi andare direttamente al punto 3.$t$),
  ('question', 'what-is-the-site', 'it', 'answer', $t$I docenti possono aprire uno spazio privato per una classe.$t$, $t$Le scuole possono scriverci per avere uno spazio privato per una classe.$t$),
  ('question', 'class-space', 'it', 'answer', $t$Gli spazi classe non mostrano mai pubblicità.$t$, $t$Gli spazi classe non mostrano mai pubblicità. Prima la scuola firma un accordo con noi, quindi scrivici.$t$),
  ('help_page', 'how-to-class-space', 'pt', 'body', $t$1. Abra as [Configurações](/settings) e encontre **Selo Docente**. Confirme um e-mail da escola ou envie uma prova de que você dá aulas. Verificamos a prova em cerca de dois dias úteis.
2. Crie o espaço de turma e gere um código da turma.
3. Compartilhe o código ou imprima a folha de convite para a turma.$t$, $t$1. Primeiro a escola assina um acordo conosco. Ainda não podemos assinar acordos com escolas. [Escreva para nós](/contact) e avisaremos quando for possível.
2. Depois que a escola assinar, verificamos se você dá aulas lá e damos a você o **selo Docente**.
3. Crie o espaço de turma e gere um código da turma.
4. Compartilhe o código ou imprima a folha de convite para a turma.

Já tem o selo? Ele continua seu, e você pode ir direto para o passo 3.$t$),
  ('question', 'what-is-the-site', 'pt', 'answer', $t$Docentes podem abrir um espaço privado para uma turma.$t$, $t$As escolas podem escrever para nós para ter um espaço privado para uma turma.$t$),
  ('question', 'class-space', 'pt', 'answer', $t$Os espaços de turma nunca mostram anúncios.$t$, $t$Os espaços de turma nunca mostram anúncios. Primeiro a escola assina um acordo conosco, então escreva para nós.$t$);

-- A new version, from today, of each text that still holds the old words. A text that already holds
-- the new words is left alone: the new sentence of class-space stands after the old one.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, array[changes.content_field], to_jsonb(
    replace(live.content ->> changes.content_field, changes.old_words, changes.new_words))),
  'published', public.romania_today(), clock_timestamp()
from text_changes as changes
cross join lateral public.cms_live_versions(changes.content_kind) as live
where live.entry_key = changes.entry_key
  and live.language_code = changes.language_code
  and strpos(live.content ->> changes.content_field, changes.old_words) > 0
  and strpos(live.content ->> changes.content_field, changes.new_words) = 0;

drop table text_changes;

/* ---------- 2. The page for teachers and About us ---------- */

-- One row is one text of one block; text_path says where it stands inside the language's texts.
create temporary table page_text_changes (
  page_slug text not null,
  block_id text not null,
  text_path text[] not null,
  language_code text not null,
  old_text text not null,
  new_text text not null
);

insert into page_text_changes
  (page_slug, block_id, text_path, language_code, old_text, new_text) values
  ('teachers', 'teachers-term', '{entries,0,body}', 'en', $t$Open a class space and hand out the code. Students join with it.$t$, $t$Once the school has signed, open a class space and hand out the code.$t$),
  ('about', 'about-hero', '{intro}', 'en', $t${{productName}} is a free home for stories, poems, plays and non-fiction. Writers post chapter by chapter, readers follow along and talk about it, and teachers open a private space for a class. Here's who makes it, why it exists and where it's heading.$t$, $t${{productName}} is a free home for stories, poems, plays and non-fiction. Writers post chapter by chapter, readers follow along and talk about it, and a school class can have a private space of its own. Here's who makes it, why it exists and where it's heading.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'en', $t$Start a class space$t$, $t$Ask about class spaces$t$),
  ('teachers', 'teachers-end', '{heading}', 'en', $t$Start a class space$t$, $t$Ask about class spaces$t$),
  ('teachers', 'teachers-end', '{body}', 'en', $t$Tell us the school and the number of classes.$t$, $t$The school signs an agreement with us first. We can’t sign agreements with schools yet. Write to us with the school and the number of classes.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'en', $t$Per school. Write to us for a quote.$t$, $t$Per school. We’ll share prices when we can sign agreements.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'en', $t$Open to schools worldwide.$t$, $t$Schools in any country can write to us.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'ro', $t$Deschizi un spațiu de clasă și dai codul. Elevii intră cu el.$t$, $t$După ce școala a semnat, deschizi un spațiu de clasă și împarți codul.$t$),
  ('about', 'about-hero', '{intro}', 'ro', $t${{productName}} este o casă gratuită pentru povești, poezii, piese de teatru și non-ficțiune. Scriitorii publică pe capitole, cititorii îi urmăresc și discută, iar profesorii deschid un spațiu privat pentru clasă. Aici afli cine îl face, de ce există și încotro merge.$t$, $t${{productName}} este o casă gratuită pentru povești, poezii, piese de teatru și non-ficțiune. Scriitorii publică pe capitole, cititorii îi urmăresc și discută, iar o clasă de la școală poate avea propriul spațiu privat. Aici afli cine îl face, de ce există și încotro merge.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'ro', $t$Deschide un spațiu de clasă$t$, $t$Întreabă despre spațiile de clasă$t$),
  ('teachers', 'teachers-end', '{heading}', 'ro', $t$Deschide un spațiu de clasă$t$, $t$Întreabă despre spațiile de clasă$t$),
  ('teachers', 'teachers-end', '{body}', 'ro', $t$Spune-ne școala și numărul de clase.$t$, $t$Mai întâi școala semnează un acord cu noi. Încă nu putem semna acorduri cu școlile. Scrie-ne numele școlii și numărul de clase.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'ro', $t$Se plătește pe școală. Scrie-ne pentru o ofertă.$t$, $t$Prețul e pe școală. Îți spunem cât costă când vom putea semna acorduri.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'ro', $t$Pentru școli din toată lumea.$t$, $t$Școlile din orice țară ne pot scrie.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'sv', $t$Öppna ett klassrum och dela ut koden. Eleverna går med genom den.$t$, $t$När skolan har skrivit under öppnar du ett klassrum och delar ut koden.$t$),
  ('about', 'about-hero', '{intro}', 'sv', $t${{productName}} är en gratis plats för berättelser, dikter, pjäser och facklitteratur. Skribenter publicerar kapitel för kapitel, läsare följer med och pratar om det de läser, och lärare öppnar ett privat rum för sin klass. Här får du veta vem som gör sajten, varför den finns och vart den är på väg.$t$, $t${{productName}} är en gratis plats för berättelser, dikter, pjäser och facklitteratur. Skribenter publicerar kapitel för kapitel, läsare följer med och pratar om det de läser, och en skolklass kan få ett eget privat rum. Här får du veta vem som gör sajten, varför den finns och vart den är på väg.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'sv', $t$Starta ett klassrum$t$, $t$Fråga om klassrum$t$),
  ('teachers', 'teachers-end', '{heading}', 'sv', $t$Starta ett klassrum$t$, $t$Fråga om klassrum$t$),
  ('teachers', 'teachers-end', '{body}', 'sv', $t$Berätta vilken skola det gäller och hur många klasser.$t$, $t$Först skriver skolan under ett avtal med oss. Vi kan inte skriva avtal med skolor än. Skriv till oss och berätta vilken skola det gäller och hur många klasser.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'sv', $t$Per skola. Skriv till oss och be om en offert.$t$, $t$Per skola. Vi berättar vad det kostar när vi kan skriva avtal.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'sv', $t$Öppet för skolor i hela världen.$t$, $t$Skolor i alla länder kan skriva till oss.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'nb', $t$Åpne et klasserom og del ut koden. Elevene blir med ved hjelp av den.$t$, $t$Når skolen har signert, åpner du et klasserom og deler ut koden.$t$),
  ('about', 'about-hero', '{intro}', 'nb', $t${{productName}} er et gratis sted for fortellinger, dikt, skuespill og sakprosa. Skribenter publiserer kapittel for kapittel, leserne følger med og snakker om det de leser, og lærere åpner et privat rom for klassen. Her får du vite hvem som lager det, hvorfor det finnes, og hvor det er på vei.$t$, $t${{productName}} er et gratis sted for fortellinger, dikt, skuespill og sakprosa. Skribenter publiserer kapittel for kapittel, leserne følger med og snakker om det de leser, og en skoleklasse kan få sitt eget private rom. Her får du vite hvem som lager det, hvorfor det finnes, og hvor det er på vei.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'nb', $t$Åpne et klasserom$t$, $t$Spør om klasserom$t$),
  ('teachers', 'teachers-end', '{heading}', 'nb', $t$Åpne et klasserom$t$, $t$Spør om klasserom$t$),
  ('teachers', 'teachers-end', '{body}', 'nb', $t$Fortell oss hvilken skole det gjelder, og hvor mange klasser.$t$, $t$Først signerer skolen en avtale med oss. Vi kan ikke inngå avtaler med skoler ennå. Skriv til oss og fortell hvilken skole det gjelder, og hvor mange klasser.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'nb', $t$Per skole. Skriv til oss og be om et tilbud.$t$, $t$Per skole. Vi forteller hva det koster, når vi kan inngå avtaler.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'nb', $t$Åpent for skoler i hele verden.$t$, $t$Skoler i alle land kan skrive til oss.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'da', $t$Åbn et klasserum, og del koden ud. Eleverne bruger den til at komme med.$t$, $t$Når skolen har skrevet under, åbner du et klasserum og deler koden ud.$t$),
  ('about', 'about-hero', '{intro}', 'da', $t${{productName}} er et gratis sted til fortællinger, digte, skuespil og faglitteratur. Skribenter publicerer kapitel for kapitel, læserne følger med og snakker om det, de læser, og lærere åbner et privat rum til klassen. Her ser du, hvem der laver det, hvorfor det findes, og hvor det er på vej hen.$t$, $t${{productName}} er et gratis sted til fortællinger, digte, skuespil og faglitteratur. Skribenter publicerer kapitel for kapitel, læserne følger med og snakker om det, og en skoleklasse kan få sit eget private rum. Her ser du, hvem der laver det, hvorfor det findes, og hvor det er på vej hen.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'da', $t$Åbn et klasserum$t$, $t$Spørg om klasserum$t$),
  ('teachers', 'teachers-end', '{heading}', 'da', $t$Åbn et klasserum$t$, $t$Spørg om klasserum$t$),
  ('teachers', 'teachers-end', '{body}', 'da', $t$Fortæl os, hvilken skole det drejer sig om, og hvor mange klasser.$t$, $t$Først underskriver skolen en aftale med os. Vi kan ikke indgå aftaler med skoler endnu. Skriv til os, og fortæl, hvilken skole det drejer sig om, og hvor mange klasser.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'da', $t$Pr. skole. Skriv til os, og bed om et tilbud.$t$, $t$Pr. skole. Vi fortæller, hvad det koster, når vi kan indgå aftaler.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'da', $t$Åbent for skoler i hele verden.$t$, $t$Skoler i alle lande kan skrive til os.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'de', $t$Eröffne einen Klassenraum und gib den Code weiter. Damit tritt die Klasse bei.$t$, $t$Sobald die Schule unterschrieben hat, eröffnest du einen Klassenraum und gibst den Code weiter.$t$),
  ('about', 'about-hero', '{intro}', 'de', $t${{productName}} ist ein kostenloser Ort für Geschichten, Gedichte, Theaterstücke und Sachtexte. Schreibende veröffentlichen Kapitel für Kapitel, Lesende reden darüber, und Lehrkräfte öffnen einen privaten Raum für ihre Klasse. Hier steht, wer dahintersteckt, warum es das gibt und wohin es geht.$t$, $t${{productName}} ist ein kostenloser Ort für Geschichten, Gedichte, Theaterstücke und Sachtexte. Schreibende veröffentlichen Kapitel für Kapitel, Lesende reden darüber, und eine Schulklasse kann einen eigenen privaten Raum bekommen. Hier steht, wer dahintersteckt, warum es das gibt und wohin es geht.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'de', $t$Einen Klassenraum eröffnen$t$, $t$Nach Klassenräumen fragen$t$),
  ('teachers', 'teachers-end', '{heading}', 'de', $t$Einen Klassenraum eröffnen$t$, $t$Fragt nach Klassenräumen$t$),
  ('teachers', 'teachers-end', '{body}', 'de', $t$Nennt uns die Schule und die Anzahl der Klassen.$t$, $t$Zuerst unterschreibt die Schule eine Vereinbarung mit uns. Wir können noch keine Vereinbarungen mit Schulen unterschreiben. Schreibt uns und nennt die Schule und die Anzahl der Klassen.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'de', $t$Pro Schule. Schreibt uns, und ihr bekommt ein Angebot.$t$, $t$Pro Schule. Die Preise nennen wir, sobald wir Vereinbarungen unterschreiben können.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'de', $t$Offen für Schulen weltweit.$t$, $t$Schulen aus jedem Land können uns schreiben.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'fr', $t$Créez un espace de classe et partagez le code. Les élèves entrent avec ce code.$t$, $t$Une fois que l’école a signé, créez un espace de classe et partagez le code.$t$),
  ('about', 'about-hero', '{intro}', 'fr', $t${{productName}} est une maison gratuite pour les histoires, les poèmes, les pièces et la non-fiction. On y publie chapitre par chapitre, on y lit et on en parle, et on peut y ouvrir un espace privé pour une classe. Voici qui le fait, pourquoi il existe et où il va.$t$, $t${{productName}} est une maison gratuite pour les histoires, les poèmes, les pièces et la non-fiction. On y publie chapitre par chapitre, on y lit et on en parle, et une classe peut y avoir son propre espace privé. Voici qui le fait, pourquoi il existe et où il va.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'fr', $t$Créer un espace de classe$t$, $t$Se renseigner sur les espaces de classe$t$),
  ('teachers', 'teachers-end', '{heading}', 'fr', $t$Créez un espace de classe$t$, $t$Une question sur les espaces de classe ?$t$),
  ('teachers', 'teachers-end', '{body}', 'fr', $t$Indiquez l’école et le nombre de classes.$t$, $t$L’école signe d’abord un accord avec nous. Nous ne pouvons pas encore signer d’accords avec les écoles. Écrivez-nous en indiquant l’école et le nombre de classes.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'fr', $t$Par école. Écrivez-nous pour recevoir un devis.$t$, $t$Par école. Nous donnerons les prix quand nous pourrons signer des accords.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'fr', $t$Ouvert aux écoles du monde entier.$t$, $t$Les écoles de tous les pays peuvent nous écrire.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'es', $t$Abre un espacio de clase y reparte el código. Los estudiantes entran con él.$t$, $t$Cuando la escuela haya firmado, abre un espacio de clase y reparte el código.$t$),
  ('about', 'about-hero', '{intro}', 'es', $t${{productName}} es una casa gratis para historias, poemas, obras de teatro y no ficción. Aquí se publica capítulo a capítulo, los lectores siguen cada historia y hablan de ella, y los docentes abren un espacio privado para su clase. Te contamos quién lo hace, por qué existe y hacia dónde va.$t$, $t${{productName}} es una casa gratis para historias, poemas, obras de teatro y no ficción. Aquí se publica capítulo a capítulo, los lectores siguen cada historia y hablan de ella, y una clase de la escuela puede tener su propio espacio privado. Te contamos quién lo hace, por qué existe y adónde va.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'es', $t$Crear un espacio de clase$t$, $t$Preguntar por los espacios de clase$t$),
  ('teachers', 'teachers-end', '{heading}', 'es', $t$Crea un espacio de clase$t$, $t$Pregunta por los espacios de clase$t$),
  ('teachers', 'teachers-end', '{body}', 'es', $t$Dinos cuál es la escuela y cuántas clases son.$t$, $t$Primero la escuela firma un acuerdo con nosotros. Todavía no podemos firmar acuerdos con escuelas. Escríbenos y dinos cuál es la escuela y cuántas clases son.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'es', $t$Por escuela. Escríbenos para pedir un presupuesto.$t$, $t$Por escuela. Daremos los precios cuando podamos firmar acuerdos.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'es', $t$Abierto a escuelas de todo el mundo.$t$, $t$Pueden escribirnos escuelas de cualquier país.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'it', $t$Apri uno spazio classe e distribuisci il codice. Gli studenti entrano con quello.$t$, $t$Quando la scuola ha firmato, apri uno spazio classe e distribuisci il codice.$t$),
  ('about', 'about-hero', '{intro}', 'it', $t${{productName}} è una casa gratuita per storie, poesie, testi teatrali e saggistica. Chi scrive pubblica un capitolo alla volta, i lettori seguono e ne parlano, e i docenti aprono uno spazio privato per la classe. Ecco chi lo fa, perché esiste e dove va.$t$, $t${{productName}} è una casa gratuita per storie, poesie, testi teatrali e saggistica. Chi scrive pubblica un capitolo alla volta, i lettori seguono e ne parlano, e una classe di scuola può avere uno spazio privato tutto suo. Ecco chi lo fa, perché esiste e dove va.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'it', $t$Crea uno spazio classe$t$, $t$Chiedi degli spazi classe$t$),
  ('teachers', 'teachers-end', '{heading}', 'it', $t$Crea uno spazio classe$t$, $t$Chiedi degli spazi classe$t$),
  ('teachers', 'teachers-end', '{body}', 'it', $t$Dicci qual è la scuola e quante sono le classi.$t$, $t$Prima la scuola firma un accordo con noi. Per ora non possiamo firmare accordi con le scuole. Scrivici qual è la scuola e quante sono le classi.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'it', $t$Per scuola. Scrivici per un preventivo.$t$, $t$Per scuola. Comunicheremo i prezzi quando potremo firmare accordi.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'it', $t$Aperto alle scuole di tutto il mondo.$t$, $t$Possono scriverci scuole di qualsiasi paese.$t$),
  ('teachers', 'teachers-term', '{entries,0,body}', 'pt', $t$Abra um espaço de turma e distribua o código. Os estudantes entram com ele.$t$, $t$Depois que a escola assinar, abra um espaço de turma e distribua o código.$t$),
  ('about', 'about-hero', '{intro}', 'pt', $t$O {{productName}} é uma casa gratuita para histórias, poemas, peças e não ficção. Quem escreve publica capítulo por capítulo, quem lê acompanha e conversa, e docentes abrem um espaço privado para a turma. Veja quem faz, por que existe e para onde vai.$t$, $t$O {{productName}} é uma casa gratuita para histórias, poemas, peças e não ficção. Quem escreve publica capítulo por capítulo, quem lê acompanha e conversa, e uma turma da escola pode ter um espaço privado só dela. Veja quem faz, por que existe e para onde vai.$t$),
  ('teachers', 'teachers-hero', '{button_label}', 'pt', $t$Criar um espaço de turma$t$, $t$Perguntar sobre espaços de turma$t$),
  ('teachers', 'teachers-end', '{heading}', 'pt', $t$Crie um espaço de turma$t$, $t$Pergunte sobre os espaços de turma$t$),
  ('teachers', 'teachers-end', '{body}', 'pt', $t$Diga qual é a escola e quantas são as turmas.$t$, $t$Primeiro a escola assina um acordo conosco. Ainda não podemos assinar acordos com escolas. Escreva para nós e diga qual é a escola e quantas são as turmas.$t$),
  ('teachers', 'teachers-facts', '{entries,0,body}', 'pt', $t$Por escola. Escreva para nós e peça um orçamento.$t$, $t$Por escola. Vamos informar os preços quando pudermos assinar acordos.$t$),
  ('teachers', 'teachers-facts', '{entries,4,body}', 'pt', $t$Aberto a escolas do mundo todo.$t$, $t$Escolas de qualquer país podem escrever para nós.$t$);

-- The new first question of the page for teachers, in each language.
create temporary table new_school_questions (
  language_code text not null,
  question text not null,
  answer text not null
);

insert into new_school_questions (language_code, question, answer) values
  ('en', $t$How does a school start?$t$, $t$The school signs an agreement with us first, then each teacher asks for a Teacher badge and opens the class spaces. We can’t sign agreements with schools yet. Write to us and we’ll tell you when we can.$t$),
  ('ro', $t$Cum poate începe o școală?$t$, $t$Mai întâi școala semnează un acord cu noi, apoi fiecare profesor cere insigna de Profesor și deschide spațiile de clasă. Încă nu putem semna acorduri cu școlile. Scrie-ne și te anunțăm când se poate.$t$),
  ('sv', $t$Hur kommer en skola igång?$t$, $t$Först skriver skolan under ett avtal med oss, sedan ansöker varje lärare om ett Lärarmärke och öppnar klassrummen. Vi kan inte skriva avtal med skolor än. Skriv till oss, så hör vi av oss när det går.$t$),
  ('nb', $t$Hvordan kommer en skole i gang?$t$, $t$Først signerer skolen en avtale med oss, så søker hver lærer om et Lærermerke og åpner klasserommene. Vi kan ikke inngå avtaler med skoler ennå. Skriv til oss, så sier vi fra når det går.$t$),
  ('da', $t$Hvordan kommer en skole i gang?$t$, $t$Først underskriver skolen en aftale med os, og så søger hver lærer om et Lærermærke og åbner klasserummene. Vi kan ikke indgå aftaler med skoler endnu. Skriv til os, så siger vi til, når det kan lade sig gøre.$t$),
  ('de', $t$Wie fängt eine Schule an?$t$, $t$Zuerst unterschreibt die Schule eine Vereinbarung mit uns, dann beantragt jede Lehrkraft ein Lehrkraft-Abzeichen und eröffnet die Klassenräume. Wir können noch keine Vereinbarungen mit Schulen unterschreiben. Schreibt uns, dann sagen wir Bescheid, sobald es geht.$t$),
  ('fr', $t$Comment une école peut-elle commencer ?$t$, $t$L’école signe d’abord un accord avec nous, puis chaque personne qui enseigne demande un badge Enseignement et crée ses espaces de classe. Nous ne pouvons pas encore signer d’accords avec les écoles. Écrivez-nous et nous vous préviendrons dès que ce sera possible.$t$),
  ('es', $t$¿Cómo empieza una escuela?$t$, $t$Primero la escuela firma un acuerdo con nosotros, y después cada docente pide el distintivo Docente y abre sus espacios de clase. Todavía no podemos firmar acuerdos con escuelas. Escríbenos y te avisaremos cuando sea posible.$t$),
  ('it', $t$Come inizia una scuola?$t$, $t$Prima la scuola firma un accordo con noi, poi ogni docente chiede il badge Docente e apre i suoi spazi classe. Per ora non possiamo firmare accordi con le scuole. Scrivici e ti avvisiamo appena si può.$t$),
  ('pt', $t$Como uma escola começa?$t$, $t$Primeiro a escola assina um acordo conosco, e depois cada docente pede o selo Docente e abre os espaços de turma. Ainda não podemos assinar acordos com escolas. Escreva para nós e avisaremos quando for possível.$t$);

do $migration$
declare
  page record;
  change record;
  page_content jsonb;
  full_path text[];
  questions_path text[];
  content_problems text[];
begin
  for page in
    select pages.id, pages.slug, live.content
    from public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.slug in ('teachers', 'about') and live.content is not null
  loop
    page_content := page.content;

    -- Step 1: each old text becomes the new one, only where it is still word for word the old one.
    for change in
      select changes.*, (blocks.position - 1)::text as block_place
      from page_text_changes as changes
      join jsonb_array_elements(page.content -> 'blocks') with ordinality as blocks (block, position)
        on blocks.block ->> 'id' = changes.block_id
      where changes.page_slug = page.slug
    loop
      full_path := array['blocks', change.block_place, change.language_code] || change.text_path;
      if page_content #>> full_path = change.old_text then
        page_content := jsonb_set(page_content, full_path, to_jsonb(change.new_text));
      end if;
    end loop;

    -- Step 2: the page for teachers gets the new question first, once in each language.
    for change in
      select questions.*, (blocks.position - 1)::text as block_place
      from new_school_questions as questions
      join jsonb_array_elements(page.content -> 'blocks') with ordinality as blocks (block, position)
        on blocks.block ->> 'id' = 'teachers-questions'
      where page.slug = 'teachers'
    loop
      questions_path := array['blocks', change.block_place, change.language_code, 'items'];
      if jsonb_typeof(page_content #> questions_path) = 'array'
        and strpos((page_content #> questions_path)::text, to_jsonb(change.question)::text) = 0
      then
        page_content := jsonb_insert(page_content, questions_path || '0'::text,
          jsonb_build_object('question', change.question, 'answer', change.answer));
      end if;
    end loop;

    -- Step 3: a new version from today, after the same checks as Publish in the editor.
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

drop table page_text_changes;
drop table new_school_questions;

/* ---------- 3. The ready answer for a teacher who writes ---------- */

-- A fixed id, so running this twice adds nothing.
insert into public.support_canned_replies (id, title, body_ro, body_en) values
  ('6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e0a', 'Teacher badge',
   E'Bună, {{name}},\n\nUn profesor primește insigna de Profesor după ce școala a semnat un acord cu noi. Încă nu putem semna acorduri cu școlile. Spune-ne numele școlii și te anunțăm când se poate.\n\nDacă ai deja insigna, o păstrezi, iar spațiile de clasă merg ca până acum.',
   E'Hi {{name}},\n\nA teacher gets the Teacher badge after the school has signed an agreement with us. We can’t sign agreements with schools yet. Tell us the name of the school and we’ll tell you when we can.\n\nIf you already have the badge, you keep it and your class spaces work as before.')
on conflict (id) do nothing;
