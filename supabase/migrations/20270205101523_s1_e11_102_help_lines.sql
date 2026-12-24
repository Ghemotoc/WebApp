/*
 * Migration: nine Help lines say what the site really does, in every language (story S1-E11-102).
 *
 * Why: the Help check of 24 December 2026 found lines that were wrong or incomplete. A
 * moderator only ever raises a rating; a visitor can open an Adult classic after saying that they
 * are 18, so "nobody sees" was too much; quiet hours follow the clock that Settings names;
 * "Decline" works like "Delete request"; Help never said that a finished text can be pasted; a
 * story may be partly written with AI, with a label; a play's cast stands at the start of the chapter. The tenth line, about public
 * bookshelves, goes live with the button it names (S1-E4-15). In "Writers' rights" only
 * the order of the sentences changes, in English and Romanian. Laura (LEGAL) said yes to both
 * rating lines and to Writers' rights.
 * What it does: publishes a new version, from today, of each live Help page that holds one of the
 *   old lines. The version before it stays in the page's history, so staff can restore it.
 * What stays: only a line that is word for word the old one changes, so a line that staff changed
 *   keeps their words. Running the file twice adds nothing the second time.
 * What reads the result: published_help_pages() on the website and in the apps.
 * Tested in: supabase/tests/database/682-help-lines-true-today.test.sql.
 */

/* ---------- 1. The old lines and the new ones ---------- */

-- One row is one whole line of one page in one language.
create temporary table help_line_changes (
  entry_key text not null,
  language_code text not null,
  old_line text not null,
  new_line text not null
);

insert into help_line_changes (entry_key, language_code, old_line, new_line) values
  -- how-to-messages
  ('how-to-messages', 'en',
   $h$A first message from someone you don't follow arrives under **Requests**. They can't send more until you press **Accept request**. **Delete request** removes it quietly. **No thanks** sends a short, kind reply, and that person can’t ask again for 30 days.$h$,
   $h$A first message from someone you don't follow arrives under **Requests**. They can't send more until you press **Accept request**. **Delete request** removes it quietly. **Decline**, in the list of requests, does the same. **No thanks** sends a short, kind reply, and that person can’t ask again for 30 days.$h$),
  ('how-to-messages', 'ro',
   $h$Primul mesaj de la cineva pe care nu-l urmărești ajunge la **Cereri**. Nu-ți poate trimite altele până nu apeși **Acceptă cererea**. **Șterge cererea** o elimină discret. **Nu, mulțumesc** trimite un răspuns scurt și amabil, iar persoana nu mai poate întreba 30 de zile.$h$,
   $h$Primul mesaj de la cineva pe care nu-l urmărești ajunge la **Cereri**. Nu-ți poate trimite altele până nu apeși **Acceptă cererea**. **Șterge cererea** o elimină discret. **Refuză**, din lista de cereri, face același lucru. **Nu, mulțumesc** trimite un răspuns scurt și amabil, iar persoana nu mai poate întreba 30 de zile.$h$),
  ('how-to-messages', 'sv',
   $h$Det första meddelandet från någon du inte följer hamnar under **Förfrågningar**. Personen kan inte skicka fler förrän du trycker på **Godkänn förfrågan**. **Radera förfrågan** tar bort den utan att personen får veta det. **Nej tack** skickar ett kort och vänligt svar, och personen kan inte fråga igen på 30 dagar.$h$,
   $h$Det första meddelandet från någon du inte följer hamnar under **Förfrågningar**. Personen kan inte skicka fler förrän du trycker på **Godkänn förfrågan**. **Radera förfrågan** tar bort den utan att personen får veta det. **Avböj**, i listan med förfrågningar, gör samma sak. **Nej tack** skickar ett kort och vänligt svar, och personen kan inte fråga igen på 30 dagar.$h$),
  ('how-to-messages', 'nb',
   $h$Den første meldingen fra noen du ikke følger, havner under **Forespørsler**. Personen kan ikke sende mer før du trykker på **Godta forespørselen**. **Slett forespørselen** fjerner den uten at personen får vite det. **Nei takk** sender et kort, vennlig svar, og personen kan ikke spørre igjen på 30 dager.$h$,
   $h$Den første meldingen fra noen du ikke følger, havner under **Forespørsler**. Personen kan ikke sende mer før du trykker på **Godta forespørselen**. **Slett forespørselen** fjerner den uten at personen får vite det. **Avslå**, i listen over forespørsler, gjør det samme. **Nei takk** sender et kort, vennlig svar, og personen kan ikke spørre igjen på 30 dager.$h$),
  ('how-to-messages', 'da',
   $h$Den første besked fra en, du ikke følger, lander under **Anmodninger**. Personen kan ikke sende mere, før du trykker på **Godkend anmodningen**. **Slet anmodningen** fjerner den i stilhed. **Nej tak** sender et kort, venligt svar, og personen kan ikke spørge igen i 30 dage.$h$,
   $h$Den første besked fra en, du ikke følger, lander under **Anmodninger**. Personen kan ikke sende mere, før du trykker på **Godkend anmodningen**. **Slet anmodningen** fjerner den i stilhed. **Afvis**, i listen med anmodninger, gør det samme. **Nej tak** sender et kort, venligt svar, og personen kan ikke spørge igen i 30 dage.$h$),
  ('how-to-messages', 'de',
   $h$Die erste Nachricht von jemandem, dem du nicht folgst, landet unter **Anfragen**. Mehr kann die Person erst senden, wenn du auf **Anfrage annehmen** drückst. **Anfrage löschen** entfernt sie, ohne dass die Person es erfährt. **Nein danke** sendet eine kurze, freundliche Antwort, und die Person kann 30 Tage lang nicht wieder anfragen.$h$,
   $h$Die erste Nachricht von jemandem, dem du nicht folgst, landet unter **Anfragen**. Mehr kann die Person erst senden, wenn du auf **Anfrage annehmen** drückst. **Anfrage löschen** entfernt sie, ohne dass die Person es erfährt. **Ablehnen** in der Liste der Anfragen bewirkt dasselbe. **Nein danke** sendet eine kurze, freundliche Antwort, und die Person kann 30 Tage lang nicht wieder anfragen.$h$),
  ('how-to-messages', 'fr',
   $h$Le premier message d’une personne que tu ne suis pas arrive sous **Demandes**. Elle ne peut pas en envoyer d’autre tant que tu n’appuies pas sur **Accepter la demande**. **Supprimer la demande** la retire sans rien dire. **Non merci** envoie une réponse courte et gentille, et cette personne ne peut plus demander pendant 30 jours.$h$,
   $h$Le premier message d’une personne que tu ne suis pas arrive sous **Demandes**. Elle ne peut pas en envoyer d’autre tant que tu n’appuies pas sur **Accepter la demande**. **Supprimer la demande** la retire sans rien dire. **Refuser**, dans la liste des demandes, fait la même chose. **Non merci** envoie une réponse courte et gentille, et cette personne ne peut plus demander pendant 30 jours.$h$),
  ('how-to-messages', 'es',
   $h$El primer mensaje de alguien a quien no sigues llega a **Solicitudes**. Esa persona no puede enviar más hasta que pulses **Aceptar la solicitud**. **Eliminar la solicitud** la quita sin avisar. **No, gracias** envía una respuesta corta y amable, y esa persona no puede volver a pedirlo durante 30 días.$h$,
   $h$El primer mensaje de alguien a quien no sigues llega a **Solicitudes**. Esa persona no puede enviar más hasta que pulses **Aceptar la solicitud**. **Eliminar la solicitud** la quita sin avisar. **Rechazar**, en la lista de solicitudes, hace lo mismo. **No, gracias** envía una respuesta corta y amable, y esa persona no puede volver a pedirlo durante 30 días.$h$),
  ('how-to-messages', 'it',
   $h$Il primo messaggio di qualcuno che non segui arriva sotto **Richieste**. Quella persona non può mandarne altri finché non premi **Accetta la richiesta**. **Elimina la richiesta** la toglie senza dire niente. **No, grazie** manda una risposta breve e gentile, e quella persona non può chiedere di nuovo per 30 giorni.$h$,
   $h$Il primo messaggio di qualcuno che non segui arriva sotto **Richieste**. Quella persona non può mandarne altri finché non premi **Accetta la richiesta**. **Elimina la richiesta** la toglie senza dire niente. **Rifiuta**, nell’elenco delle richieste, fa la stessa cosa. **No, grazie** manda una risposta breve e gentile, e quella persona non può chiedere di nuovo per 30 giorni.$h$),
  ('how-to-messages', 'pt',
   $h$A primeira mensagem de alguém que você não segue chega em **Pedidos**. A pessoa não pode mandar mais até você pressionar **Aceitar pedido**. **Excluir pedido** tira o pedido sem avisar. **Prefiro não** envia uma resposta curta e gentil, e essa pessoa não pode pedir de novo por 30 dias.$h$,
   $h$A primeira mensagem de alguém que você não segue chega em **Pedidos**. A pessoa não pode mandar mais até você pressionar **Aceitar pedido**. **Excluir pedido** tira o pedido sem avisar. **Recusar**, na lista de pedidos, faz o mesmo. **Prefiro não** envia uma resposta curta e gentil, e essa pessoa não pode pedir de novo por 30 dias.$h$),
  -- how-to-ratings-and-labels
  ('how-to-ratings-and-labels', 'en',
   $h$If a moderator thinks a rating is wrong, they can change it and tell you why. They never change the words of the story.$h$,
   $h$If a moderator thinks a rating is too low, they can raise it and tell you why. They never lower it. They never change the words of the story.$h$),
  ('how-to-ratings-and-labels', 'en',
   $h$The rating says who a story is for. Nobody sees a story rated above their age.$h$,
   $h$The rating says who a story is for. Members never see a story rated above their age.$h$),
  ('how-to-ratings-and-labels', 'ro',
   $h$Dacă un moderator crede că o clasificare nu e potrivită, o poate schimba și îți spune de ce. Nu schimbă niciodată cuvintele poveștii.$h$,
   $h$Dacă un moderator crede că o clasificare e prea mică, o poate ridica și îți spune de ce. Nu o coboară niciodată. Nu schimbă niciodată cuvintele poveștii.$h$),
  ('how-to-ratings-and-labels', 'ro',
   $h$Clasificarea spune cui i se adresează povestea. Nimeni nu vede o poveste clasificată pentru o vârstă mai mare decât a lui.$h$,
   $h$Clasificarea spune cui i se adresează povestea. Membrii nu văd niciodată o poveste clasificată pentru o vârstă mai mare decât a lor.$h$),
  ('how-to-ratings-and-labels', 'sv',
   $h$Om en moderator tycker att en åldersgräns är fel kan moderatorn ändra den och berätta varför. Moderatorn ändrar aldrig orden i berättelsen.$h$,
   $h$Om en moderator tycker att en åldersgräns är för låg kan moderatorn höja den och berätta varför. Moderatorn sänker den aldrig. Moderatorn ändrar aldrig orden i berättelsen.$h$),
  ('how-to-ratings-and-labels', 'sv',
   $h$Åldersgränsen säger vem en berättelse är till för. Ingen ser en berättelse med högre åldersgräns än sin egen ålder.$h$,
   $h$Åldersgränsen säger vem en berättelse är till för. Medlemmar ser aldrig en berättelse med högre åldersgräns än sin egen ålder.$h$),
  ('how-to-ratings-and-labels', 'nb',
   $h$Hvis en moderator mener at en aldersgrense er feil, kan de endre den og fortelle deg hvorfor. De endrer aldri ordene i fortellingen.$h$,
   $h$Hvis en moderator mener at en aldersgrense er for lav, kan de heve den og fortelle deg hvorfor. De senker den aldri. De endrer aldri ordene i fortellingen.$h$),
  ('how-to-ratings-and-labels', 'nb',
   $h$Aldersgrensen sier hvem en fortelling er for. Ingen ser en fortelling med høyere aldersgrense enn sin egen alder.$h$,
   $h$Aldersgrensen sier hvem en fortelling er for. Medlemmer ser aldri en fortelling med høyere aldersgrense enn sin egen alder.$h$),
  ('how-to-ratings-and-labels', 'da',
   $h$Hvis en moderator mener, at en aldersgrænse er forkert, kan moderatoren ændre den og fortælle dig hvorfor. Moderatorerne ændrer aldrig ordene i fortællingen.$h$,
   $h$Hvis en moderator mener, at en aldersgrænse er for lav, kan moderatoren hæve den og fortælle dig hvorfor. Moderatorerne sænker den aldrig. De ændrer aldrig ordene i fortællingen.$h$),
  ('how-to-ratings-and-labels', 'da',
   $h$Aldersgrænsen siger, hvem en fortælling er for. Ingen ser en fortælling med en aldersgrænse over deres egen alder.$h$,
   $h$Aldersgrænsen siger, hvem en fortælling er for. Medlemmer ser aldrig en fortælling med en aldersgrænse over deres egen alder.$h$),
  ('how-to-ratings-and-labels', 'de',
   $h$Wenn das Moderationsteam eine Altersfreigabe für falsch hält, kann es sie ändern und sagt dir, warum. Die Worte der Geschichte ändert es nie.$h$,
   $h$Wenn das Moderationsteam eine Altersfreigabe für zu niedrig hält, kann es sie heraufsetzen und sagt dir, warum. Es setzt sie nie herab. Die Worte der Geschichte ändert es nie.$h$),
  ('how-to-ratings-and-labels', 'de',
   $h$Die Altersfreigabe sagt, für wen eine Geschichte ist. Niemand sieht eine Geschichte mit einer Altersfreigabe über dem eigenen Alter.$h$,
   $h$Die Altersfreigabe sagt, für wen eine Geschichte ist. Mitglieder sehen nie eine Geschichte mit einer Altersfreigabe über ihrem eigenen Alter.$h$),
  ('how-to-ratings-and-labels', 'fr',
   $h$Si la modération pense qu’une classification est fausse, elle peut la changer et te dit pourquoi. Elle ne change jamais les mots de l’histoire.$h$,
   $h$Si la modération pense qu’une classification est trop basse, elle peut la relever et te dit pourquoi. Elle ne la baisse jamais. Elle ne change jamais les mots de l’histoire.$h$),
  ('how-to-ratings-and-labels', 'fr',
   $h$La classification dit à qui s’adresse une histoire. Personne ne voit une histoire classée au-dessus de son âge.$h$,
   $h$La classification dit à qui s’adresse une histoire. Les membres ne voient jamais une histoire classée au-dessus de leur âge.$h$),
  ('how-to-ratings-and-labels', 'es',
   $h$Si alguien del equipo de moderación cree que una clasificación no es correcta, puede cambiarla y te dice por qué. Nunca cambia las palabras de la historia.$h$,
   $h$Si alguien del equipo de moderación cree que una clasificación es demasiado baja, puede subirla y te dice por qué. Nunca la baja. Nunca cambia las palabras de la historia.$h$),
  ('how-to-ratings-and-labels', 'es',
   $h$La clasificación dice para quién es una historia. Nadie ve una historia clasificada por encima de su edad.$h$,
   $h$La clasificación dice para quién es una historia. Los miembros nunca ven una historia clasificada por encima de su edad.$h$),
  ('how-to-ratings-and-labels', 'it',
   $h$Se un moderatore pensa che una classificazione sia sbagliata, può cambiarla e ti dice perché. Non cambia mai le parole della storia.$h$,
   $h$Se un moderatore pensa che una classificazione sia troppo bassa, può alzarla e ti dice perché. Non la abbassa mai. Non cambia mai le parole della storia.$h$),
  ('how-to-ratings-and-labels', 'it',
   $h$La classificazione dice per chi è una storia. Nessuno vede una storia classificata per un’età superiore alla sua.$h$,
   $h$La classificazione dice per chi è una storia. Gli iscritti non vedono mai una storia classificata per un’età superiore alla loro.$h$),
  ('how-to-ratings-and-labels', 'pt',
   $h$Se um moderador achar que uma classificação está errada, ele pode mudá-la e dizer o motivo a você. Ele nunca muda as palavras da história.$h$,
   $h$Se um moderador achar que uma classificação está baixa demais, ele pode aumentá-la e dizer o motivo a você. Ele nunca a diminui. Ele nunca muda as palavras da história.$h$),
  ('how-to-ratings-and-labels', 'pt',
   $h$A classificação diz para quem é uma história. Ninguém vê uma história com classificação acima da sua idade.$h$,
   $h$A classificação diz para quem é uma história. Os membros nunca veem uma história com classificação acima da sua idade.$h$),
  -- how-to-run-class-competitions
  ('how-to-run-class-competitions', 'ro',
   $h$Elevii își găsesc diplomele în [Setări](/settings), la **Certificate**. Fiecare diplomă arată o adresă web și un cod. Oricine poate deschide adresa și scrie codul ca să afle dacă diploma e reală.$h$,
   $h$Elevii își găsesc diplomele în [Setări](/settings), la **Diplome**. Fiecare diplomă arată o adresă web și un cod. Oricine poate deschide adresa și scrie codul ca să afle dacă diploma e reală.$h$),
  -- how-to-start-a-story
  ('how-to-start-a-story', 'en',
   $h$1. Write the chapter. The draft saves as you type; wait for "Saved" before you leave.$h$,
   $h$1. Write the chapter. The draft saves as you type; wait for "Saved" before you leave. Already have the text? Paste it from Word or Google Docs. Headings, bold, italic, quotes, lists, scene breaks and links stay.$h$),
  ('how-to-start-a-story', 'ro',
   $h$1. Scrie capitolul. Ciorna se salvează pe măsură ce scrii; așteaptă „Salvat” înainte să pleci.$h$,
   $h$1. Scrie capitolul. Ciorna se salvează pe măsură ce scrii; așteaptă „Salvat” înainte să pleci. Ai deja textul? Lipește-l din Word sau Google Docs. Titlurile, aldinul, cursivul, citatele, listele, pauzele de scenă și linkurile rămân.$h$),
  ('how-to-start-a-story', 'sv',
   $h$1. Skriv kapitlet. Utkastet sparas medan du skriver. Vänta tills det står ”Sparat” innan du lämnar sidan.$h$,
   $h$1. Skriv kapitlet. Utkastet sparas medan du skriver. Vänta tills det står ”Sparat” innan du lämnar sidan. Har du redan texten? Klistra in den från Word eller Google Dokument. Rubriker, fetstil, kursiv, citat, listor, scenbyten och länkar följer med.$h$),
  ('how-to-start-a-story', 'nb',
   $h$1. Skriv kapittelet. Utkastet lagres mens du skriver. Vent til det står «Lagret» før du går.$h$,
   $h$1. Skriv kapittelet. Utkastet lagres mens du skriver. Vent til det står «Lagret» før du går. Har du teksten allerede? Lim den inn fra Word eller Google Dokumenter. Overskrifter, fet skrift, kursiv, sitater, lister, sceneskift og lenker blir med.$h$),
  ('how-to-start-a-story', 'da',
   $h$1. Skriv kapitlet. Kladden bliver gemt, mens du skriver. Vent på »Gemt«, før du går.$h$,
   $h$1. Skriv kapitlet. Kladden bliver gemt, mens du skriver. Vent på »Gemt«, før du går. Har du allerede teksten? Sæt den ind fra Word eller Google Docs. Overskrifter, fed skrift, kursiv, citater, lister, sceneskift og links følger med.$h$),
  ('how-to-start-a-story', 'de',
   $h$1. Schreib das Kapitel. Der Entwurf wird beim Tippen gespeichert; warte auf „Gespeichert“, bevor du die Seite verlässt.$h$,
   $h$1. Schreib das Kapitel. Der Entwurf wird beim Tippen gespeichert; warte auf „Gespeichert“, bevor du die Seite verlässt. Du hast den Text schon? Füge ihn aus Word oder Google Docs ein. Überschriften, Fettschrift, Kursivschrift, Zitate, Listen, Szenenwechsel und Links bleiben erhalten.$h$),
  ('how-to-start-a-story', 'fr',
   $h$1. Écris le chapitre. Le brouillon s’enregistre pendant que tu écris ; attends « Enregistré » avant de partir.$h$,
   $h$1. Écris le chapitre. Le brouillon s’enregistre pendant que tu écris ; attends « Enregistré » avant de partir. Le texte existe déjà ? Colle-le depuis Word ou Google Docs. Les intertitres, le gras, l’italique, les citations, les listes, les changements de scène et les liens restent.$h$),
  ('how-to-start-a-story', 'es',
   $h$1. Escribe el capítulo. El borrador se guarda mientras escribes; espera a ver “Guardado” antes de salir.$h$,
   $h$1. Escribe el capítulo. El borrador se guarda mientras escribes; espera a ver “Guardado” antes de salir. ¿Ya tienes el texto? Pégalo desde Word o Google Docs. Se conservan los títulos, la negrita, la cursiva, las citas, las listas, los cambios de escena y los enlaces.$h$),
  ('how-to-start-a-story', 'it',
   $h$1. Scrivi il capitolo. La bozza si salva mentre scrivi; aspetta di vedere “Salvato” prima di uscire.$h$,
   $h$1. Scrivi il capitolo. La bozza si salva mentre scrivi; aspetta di vedere “Salvato” prima di uscire. Hai già il testo? Incollalo da Word o Google Docs. Titoli, grassetto, corsivo, citazioni, elenchi, stacchi di scena e link restano.$h$),
  ('how-to-start-a-story', 'pt',
   $h$1. Escreva o capítulo. O rascunho é salvo enquanto você digita; antes de sair, espere aparecer “Salvo”.$h$,
   $h$1. Escreva o capítulo. O rascunho é salvo enquanto você digita; antes de sair, espere aparecer “Salvo”. Já tem o texto? Cole do Word ou do Google Docs. Títulos, negrito, itálico, citações, listas, quebras de cena e links continuam lá.$h$),
  -- how-to-write-poems-plays-and-translations
  ('how-to-write-poems-plays-and-translations', 'en',
   $h$Under **Cast**, press **Add to the cast** to list the characters. Readers see the cast on the story page.$h$,
   $h$Under **Cast**, press **Add to the cast** to list the characters. Readers see the cast at the start of the chapter.$h$),
  ('how-to-write-poems-plays-and-translations', 'ro',
   $h$La **Distribuția**, apasă **Adaugă în distribuție** ca să treci personajele. Cititorii văd distribuția pe pagina poveștii.$h$,
   $h$La **Distribuția**, apasă **Adaugă în distribuție** ca să treci personajele. Cititorii văd distribuția la începutul capitolului.$h$),
  ('how-to-write-poems-plays-and-translations', 'sv',
   $h$Under **Rollista** trycker du på **Lägg till i rollistan** för att lista karaktärerna. Läsarna ser rollistan på berättelsens sida.$h$,
   $h$Under **Rollista** trycker du på **Lägg till i rollistan** för att lista karaktärerna. Läsarna ser rollistan i början av kapitlet.$h$),
  ('how-to-write-poems-plays-and-translations', 'nb',
   $h$Under **Personer** trykker du på **Legg til en person** for å føre opp rollefigurene. Leserne ser personlisten på siden til fortellingen.$h$,
   $h$Under **Personer** trykker du på **Legg til en person** for å føre opp rollefigurene. Leserne ser personlisten i begynnelsen av kapittelet.$h$),
  ('how-to-write-poems-plays-and-translations', 'da',
   $h$Under **Rolleliste** trykker du på **Føj til rollelisten** for at skrive karaktererne op. Læserne ser rollelisten på fortællingens side.$h$,
   $h$Under **Rolleliste** trykker du på **Føj til rollelisten** for at skrive karaktererne op. Læserne ser rollelisten i begyndelsen af kapitlet.$h$),
  ('how-to-write-poems-plays-and-translations', 'de',
   $h$Drücke unter **Besetzung** auf **Zur Besetzung hinzufügen**, um die Figuren aufzulisten. Lesende sehen die Besetzung auf der Seite der Geschichte.$h$,
   $h$Drücke unter **Besetzung** auf **Zur Besetzung hinzufügen**, um die Figuren aufzulisten. Lesende sehen die Besetzung am Anfang des Kapitels.$h$),
  ('how-to-write-poems-plays-and-translations', 'fr',
   $h$Sous **Personnages**, appuie sur **Ajouter un personnage** pour dresser la liste. Le public la voit sur la page de l’histoire.$h$,
   $h$Sous **Personnages**, appuie sur **Ajouter un personnage** pour dresser la liste. Le public la voit au début du chapitre.$h$),
  ('how-to-write-poems-plays-and-translations', 'es',
   $h$En **Personajes**, pulsa **Agregar a los personajes** para hacer la lista. Los lectores la ven en la página de la historia.$h$,
   $h$En **Personajes**, pulsa **Agregar a los personajes** para hacer la lista. Los lectores la ven al principio del capítulo.$h$),
  ('how-to-write-poems-plays-and-translations', 'it',
   $h$Sotto **Personaggi**, premi **Aggiungi ai personaggi** per fare l’elenco. I lettori vedono i personaggi nella pagina della storia.$h$,
   $h$Sotto **Personaggi**, premi **Aggiungi ai personaggi** per fare l’elenco. I lettori vedono i personaggi all’inizio del capitolo.$h$),
  ('how-to-write-poems-plays-and-translations', 'pt',
   $h$Em **Elenco**, pressione **Adicionar ao elenco** para listar os personagens. Os leitores veem o elenco na página da história.$h$,
   $h$Em **Elenco**, pressione **Adicionar ao elenco** para listar os personagens. Os leitores veem o elenco no início do capítulo.$h$),
  -- inbox-and-notifications
  ('inbox-and-notifications', 'en',
   $h$Quiet hours hold them until morning. Under 18, quiet hours are always on and cover 22:00 to 07:00, Romanian time.$h$,
   $h$Quiet hours hold them until morning. Under 18, quiet hours are always on and cover 22:00 to 07:00. Settings says which clock they follow.$h$),
  ('inbox-and-notifications', 'ro',
   $h$Orele de liniște le păstrează până dimineața. Sub 18 ani, orele de liniște sunt mereu pornite și acoperă 22:00–07:00, ora României.$h$,
   $h$Orele de liniște le păstrează până dimineața. Sub 18 ani, orele de liniște sunt mereu pornite și acoperă 22:00–07:00. În Setări scrie după ce oră merg.$h$),
  ('inbox-and-notifications', 'sv',
   $h$Under tysta timmar väntar mejlen till morgonen. För dig som är under 18 är tysta timmar alltid på, från 22.00 till 07.00 rumänsk tid (21.00 till 06.00 svensk tid).$h$,
   $h$Under tysta timmar väntar mejlen till morgonen. För dig som är under 18 är tysta timmar alltid på, från 22.00 till 07.00. I inställningarna står det vilken klocka de följer.$h$),
  ('inbox-and-notifications', 'nb',
   $h$I stille timer venter de til morgenen. For deg under 18 er stille timer alltid på, fra kl. 22.00 til 07.00, rumensk tid.$h$,
   $h$I stille timer venter de til morgenen. For deg under 18 er stille timer alltid på, fra kl. 22.00 til 07.00. I innstillingene står det hvilken klokke de følger.$h$),
  ('inbox-and-notifications', 'da',
   $h$I de stille timer venter de til om morgenen. Når du er under 18, er de stille timer altid slået til og gælder fra kl. 22.00 til 07.00 rumænsk tid.$h$,
   $h$I de stille timer venter de til om morgenen. Når du er under 18, er de stille timer altid slået til og gælder fra kl. 22.00 til 07.00. I indstillingerne står der, hvilket ur de følger.$h$),
  ('inbox-and-notifications', 'de',
   $h$Während der Ruhezeiten warten sie bis zum Morgen. Unter 18 sind die Ruhezeiten immer an und gelten von 22:00 bis 07:00 Uhr rumänischer Zeit.$h$,
   $h$Während der Ruhezeiten warten sie bis zum Morgen. Unter 18 sind die Ruhezeiten immer an und gelten von 22:00 bis 07:00 Uhr. In den Einstellungen steht, nach welcher Uhr sie sich richten.$h$),
  ('inbox-and-notifications', 'fr',
   $h$Les heures calmes les retiennent jusqu’au matin. Avant 18 ans, les heures calmes sont toujours activées et vont de 22 h 00 à 7 h 00, heure de Roumanie.$h$,
   $h$Les heures calmes les retiennent jusqu’au matin. Avant 18 ans, les heures calmes sont toujours activées et vont de 22 h 00 à 7 h 00. Les paramètres indiquent quelle horloge elles suivent.$h$),
  ('inbox-and-notifications', 'es',
   $h$Las horas de silencio los retienen hasta la mañana. Para los menores de 18 años, las horas de silencio están siempre activadas y van de las 22:00 a las 7:00, hora de Rumania.$h$,
   $h$Las horas de silencio los retienen hasta la mañana. Para los menores de 18 años, las horas de silencio están siempre activadas y van de las 22:00 a las 7:00. En **Configuración** se indica qué reloj siguen.$h$),
  ('inbox-and-notifications', 'it',
   $h$Le ore di silenzio le trattengono fino al mattino. Sotto i 18 anni le ore di silenzio sono sempre attive e vanno dalle 22:00 alle 07:00, ora della Romania.$h$,
   $h$Le ore di silenzio le trattengono fino al mattino. Sotto i 18 anni le ore di silenzio sono sempre attive e vanno dalle 22:00 alle 07:00. Nelle impostazioni c’è scritto quale orologio seguono.$h$),
  ('inbox-and-notifications', 'pt',
   $h$As horas de silêncio os seguram até a manhã. Com menos de 18 anos, as horas de silêncio estão sempre ativas e vão das 22:00 às 07:00, no horário da Romênia.$h$,
   $h$As horas de silêncio os seguram até a manhã. Com menos de 18 anos, as horas de silêncio estão sempre ativas e vão das 22:00 às 07:00. As configurações dizem qual relógio elas seguem.$h$),
  -- rules-walkthrough-1-kindness
  ('rules-walkthrough-1-kindness', 'en',
   $h$Every story here was written by a real person. Say what worked for you and what didn’t, about the writing, never about the writer.$h$,
   $h$There is a real person behind every story here. Say what worked for you and what didn’t, about the writing, never about the writer.$h$),
  ('rules-walkthrough-1-kindness', 'ro',
   $h$Fiecare poveste de aici e scrisă de un om real. Spune ce ți-a plăcut și ce nu, despre text, niciodată despre autor.$h$,
   $h$În spatele fiecărei povești de aici e un om real. Spune ce ți-a plăcut și ce nu, despre text, niciodată despre autor.$h$),
  ('rules-walkthrough-1-kindness', 'sv',
   $h$Varje berättelse här är skriven av en verklig person. Säg vad du tyckte fungerade och vad som inte gjorde det. Prata om texten, aldrig om den som skrev den.$h$,
   $h$Bakom varje berättelse här finns en verklig person. Säg vad du tyckte fungerade och vad som inte gjorde det. Prata om texten, aldrig om den som skrev den.$h$),
  ('rules-walkthrough-1-kindness', 'nb',
   $h$Hver fortelling her er skrevet av et virkelig menneske. Si hva som fungerte for deg, og hva som ikke gjorde det. Snakk om teksten, aldri om skribenten.$h$,
   $h$Det står et virkelig menneske bak hver fortelling her. Si hva som fungerte for deg, og hva som ikke gjorde det. Snakk om teksten, aldri om skribenten.$h$),
  ('rules-walkthrough-1-kindness', 'da',
   $h$Alle fortællinger her er skrevet af rigtige mennesker. Fortæl, hvad der virkede for dig, og hvad der ikke gjorde, om teksten, aldrig om skribenten.$h$,
   $h$Der står et rigtigt menneske bag hver fortælling her. Fortæl, hvad der virkede for dig, og hvad der ikke gjorde, om teksten, aldrig om skribenten.$h$),
  ('rules-walkthrough-1-kindness', 'de',
   $h$Jede Geschichte hier hat ein echter Mensch geschrieben. Sag, was dir gefallen hat und was nicht, und sprich dabei über den Text, nie über die Person.$h$,
   $h$Hinter jeder Geschichte hier steht ein echter Mensch. Sag, was dir gefallen hat und was nicht, und sprich dabei über den Text, nie über die Person.$h$),
  ('rules-walkthrough-1-kindness', 'fr',
   $h$Chaque histoire ici est écrite par une vraie personne. Dis ce qui t’a plu et ce qui n’a pas marché pour toi, en parlant du texte, jamais de la personne qui l’a écrit.$h$,
   $h$Derrière chaque histoire ici, il y a une vraie personne. Dis ce qui t’a plu et ce qui n’a pas marché pour toi, en parlant du texte, jamais de la personne qui l’a écrit.$h$),
  ('rules-walkthrough-1-kindness', 'es',
   $h$Cada historia de aquí la escribió una persona real. Di qué te funcionó y qué no, sobre el texto, nunca sobre quien lo escribió.$h$,
   $h$Detrás de cada historia de aquí hay una persona real. Di qué te funcionó y qué no, sobre el texto, nunca sobre quien lo escribió.$h$),
  ('rules-walkthrough-1-kindness', 'it',
   $h$Ogni storia qui è stata scritta da una persona vera. Di’ che cosa ti è piaciuto e che cosa no, parlando del testo, mai di chi l’ha scritto.$h$,
   $h$Dietro ogni storia qui c’è una persona vera. Di’ che cosa ti è piaciuto e che cosa no, parlando del testo, mai di chi l’ha scritto.$h$),
  ('rules-walkthrough-1-kindness', 'pt',
   $h$Cada história aqui foi escrita por uma pessoa real. Diga o que funcionou para você e o que não funcionou, sobre a escrita, nunca sobre quem escreveu.$h$,
   $h$Por trás de cada história aqui há uma pessoa real. Diga o que funcionou para você e o que não funcionou, sobre a escrita, nunca sobre quem escreveu.$h$),
  -- writers-rights
  ('writers-rights', 'en',
   $h$Only show the work to readers, where you choose. We can't sell it, print it, translate it, use it in our advertising outside the app or give it to anyone else. One exception: if a story is reported and our moderators can't read its language, a machine may translate it for them, only to decide on the report. We don't use it to train AI, and we don't let anyone else do it. If we ever want to, we ask you first, separately and in writing.$h$,
   $h$Only show the work to readers, where you choose. We can't sell it, print it, translate it, use it in our advertising outside the app or give it to anyone else. If we ever want to, we ask you first, separately and in writing. One exception: if a story is reported and our moderators can't read its language, a machine may translate it for them, only to decide on the report. We don't use it to train AI, and we don't let anyone else do it.$h$),
  ('writers-rights', 'ro',
   $h$Doar să arătăm opera cititorilor, acolo unde alegi. Nu o putem vinde, tipări, traduce, folosi în reclamele noastre în afara aplicației și nici da altcuiva. O singură excepție: dacă o poveste este raportată și moderatorii noștri nu îi cunosc limba, textul poate fi tradus automat pentru ei, doar ca să poată decide asupra raportării. Nu o folosim ca să antrenăm AI și nu lăsăm pe nimeni altcineva să o facă. Dacă vom vrea vreodată asta, te întrebăm înainte, separat și în scris.$h$,
   $h$Doar să arătăm opera cititorilor, acolo unde alegi. Nu o putem vinde, tipări, traduce, folosi în reclamele noastre în afara aplicației și nici da altcuiva. Dacă vom vrea vreodată asta, te întrebăm înainte, separat și în scris. O singură excepție: dacă o poveste este raportată și moderatorii noștri nu îi cunosc limba, textul poate fi tradus automat pentru ei, doar ca să poată decide asupra raportării. Nu o folosim ca să antrenăm AI și nu lăsăm pe nimeni altcineva să o facă.$h$);

/* ---------- 2. A new version of each page whose lines change ---------- */

insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  jsonb_set(live.content, '{body}', to_jsonb(new_page.body)),
  'published', public.romania_today(), clock_timestamp()
from public.cms_live_versions('help_page') as live
cross join lateral (
  -- The page line by line, in order: the new line where the old one stood, the same line elsewhere.
  select string_agg(coalesce(changes.new_line, page_lines.line), E'\n' order by page_lines.place) as body
  from string_to_table(live.content ->> 'body', E'\n') with ordinality as page_lines (line, place)
  left join help_line_changes as changes
    on changes.entry_key = live.entry_key
    and changes.language_code = live.language_code
    and changes.old_line = page_lines.line
) as new_page
where new_page.body <> live.content ->> 'body';

drop table help_line_changes;
