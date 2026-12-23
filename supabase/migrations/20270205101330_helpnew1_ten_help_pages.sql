/*
 * Migration: ten new Help pages in English and Romanian (HELP-NEW-1; MEMBER CARE's list of missing
 * topics, 22 Dec 2026).
 *
 * Why: members asked Help about these and found nothing: logging in and getting back into an
 * account, who reads a story and how to finish or delete it, the Library, the Inbox with its
 * emails, the username, pen name and avatar, the plans, the poem, play and translation layouts,
 * class competitions with points and certificates, night mode, and what happens after a warning.
 * What it adds: one published version per page and language, live from today, for every country.
 * Only "Warnings, limits and appeals" is marked as legal text, because it repeats rules of the
 * Terms and the Community guidelines (checked by the LEGAL thread, 22 Dec 2026). Staff edit the
 * pages in Staff › Website › Help pages.
 * Where it goes in the order: after the rule that keeps bookshelves private for members under 18,
 * because the Library page says so. Running it twice adds nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: Help
 * (/help/<key>) through public.website_content(), and the Resources page, which lists every page
 * whose key starts "how-to-". Guarded by supabase/tests/database/596-help-new-1.test.sql.
 */

/**
 * pg_temp.add_help_page: publishes, from today, a Help page that doesn't exist yet. A temporary
 * function.
 * Inputs: the page key (its address, /help/<key>), the language, the title, the section it is
 * listed under, whether it is legal wording (staff are reminded to check with a lawyer) and the
 * text in Markdown.
 * It does nothing when the page already exists in that language, so staff's own page stays.
 * Errors: none of its own; the cms_versions checks refuse content that breaks an entry's limits.
 */
create function pg_temp.add_help_page(page_key text, page_language text, page_title text,
  page_section text, page_is_legal boolean, page_body text)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select 'help_page', page_key, null, page_language,
    jsonb_build_object('title', page_title, 'section', page_section, 'isLegal', page_is_legal,
      'body', page_body),
    'published', public.romania_today(), clock_timestamp()
  where not exists (
    select 1 from public.cms_versions as versions
    where versions.content_kind = 'help_page' and versions.entry_key = page_key
      and versions.language_code = page_language
  );
$$;

/* ---------- Log in and get back into an account ---------- */

select pg_temp.add_help_page('how-to-log-in', 'en', $w$Log in and get back into an account$w$,
  $w$How-to guides$w$, false, $w$There are several ways in, so a lost password never means a lost account.

## Log in without a password

1. Open [Log in](/sign-in) and type the email address the account uses.
2. Press **Email me a link** or **Email me a code**.
3. Open the link, or type the 6-digit code. Both last an hour.

Nothing there? Look in spam or promotions, then send it again.

## Reset the password

1. On the log-in page, press **Forgot the password?**
2. Type the email address and press **Send reset link**.
3. Open the link and choose a new password. The link works once, for an hour.

A new password logs out every other device.

## Log in with Google, Microsoft or Discord

Press the button with that name on the log-in page. To connect one to an account, open [Settings](/settings#ways-to-log-in) and find **Ways to log in**.

## Use a passkey

A passkey opens the account with a fingerprint, a face or the device’s PIN. Add one under **Ways to log in** with **Add a passkey**. Next time, press **Use a passkey**.

## Too many wrong tries

Logging in pauses for a few minutes. The page says when to try again. Resetting the password works straight away.

## Someone else is logged in

Open **Signed-in devices** in [Settings](/settings#account), log out the device you don’t know and change the password.

Still locked out? [Write to us](/contact).
$w$);

select pg_temp.add_help_page('how-to-log-in', 'ro', $w$Conectează-te și recapeți accesul la cont$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Poți intra în mai multe feluri, așa că o parolă pierdută nu înseamnă un cont pierdut.

## Conectează-te fără parolă

1. Deschide [Conectare](/sign-in) și scrie adresa de email a contului.
2. Apasă **Trimite-mi un link** sau **Trimite-mi un cod**.
3. Deschide linkul sau scrie codul din 6 cifre. Amândouă merg o oră.

Nu a ajuns nimic? Uită-te în spam sau în promoții, apoi trimite din nou.

## Resetează parola

1. Pe pagina de conectare, apasă **Ai uitat parola?**
2. Scrie adresa de email și apasă **Trimite linkul de resetare**.
3. Deschide linkul și alege o parolă nouă. Linkul merge o singură dată, timp de o oră.

O parolă nouă deconectează celelalte dispozitive.

## Conectează-te cu Google, Microsoft sau Discord

Apasă butonul cu acel nume pe pagina de conectare. Ca să legi unul de cont, deschide [Setări](/settings#ways-to-log-in) și găsește **Moduri de autentificare**.

## Folosește o cheie de acces

O cheie de acces deschide contul cu amprenta, cu fața sau cu PIN-ul dispozitivului. Adaugă una la **Moduri de autentificare**, cu **Adaugă o cheie de acces**. Data viitoare, apasă **Folosește o cheie de acces**.

## Prea multe încercări greșite

Conectarea se oprește câteva minute. Pagina îți spune când poți încerca din nou. Resetarea parolei merge imediat.

## Altcineva e conectat la cont

Deschide **Dispozitive conectate** în [Setări](/settings#account), deconectează dispozitivul pe care nu îl recunoști și schimbă parola.

Tot nu poți intra? [Scrie-ne](/contact).
$w$);

/* ---------- Choose who reads a story, finish it or take it down ---------- */

select pg_temp.add_help_page('how-to-choose-who-reads', 'en', $w$Choose who reads a story, finish it or take it down$w$,
  $w$How-to guides$w$, false, $w$The writer decides who reads a story and can change it any time.

## Choose who can read it

Open **Story settings** and find **Who can read it**.

- **Public**: found in Read, search, tags and on the profile.
- **Unlisted**: only people with the link can read it.
- **Private**: only the writer can read it, even with chapters out.

## Mark a story as completed

When you publish the final chapter, turn on **This is the last chapter**. The story then shows as **Completed**. To write more, set **Status** back to **Ongoing** in **Story settings**.

## Take a chapter down

In **Manage chapters**, open the chapter’s menu and press **Unpublish**. Readers can’t open it any more. Its comments are hidden, not deleted.

## Delete a chapter

In the same menu, press **Delete**. Readers lose it at once. It stays under **Recently deleted** for 30 days, and **Restore** brings it back. After that it is gone for good.

## Delete a story

1. In **Story settings**, find **Delete this story** and press **Delete story**.
2. Type the title to confirm.

The chapters, comments and notes go with it. **Undo** works for 30 days. To keep a copy, [download the story](/help/how-to-download-data) first.
$w$);

select pg_temp.add_help_page('how-to-choose-who-reads', 'ro', $w$Alege cine citește o poveste, încheie-o sau retrage-o$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Persoana care scrie hotărăște cine citește povestea și poate schimba asta oricând.

## Alege cine o poate citi

Deschide **Setările poveștii** și găsește **Cine o poate citi**.

- **Publică**: apare în Citește, în căutare, la etichete și pe profil.
- **Nelistată**: o citesc doar cei cu linkul.
- **Privată**: o citește doar cine a scris-o, chiar cu capitole publicate.

## Marchează povestea ca terminată

Când publici capitolul final, pornește **Acesta e ultimul capitol**. Povestea apare apoi ca **Terminată**. Ca să scrii mai departe, pune **Stare** înapoi pe **În curs**, în **Setările poveștii**.

## Retrage un capitol

În **Gestionează capitolele**, deschide meniul capitolului și apasă **Retrage**. Cititorii nu îl mai pot deschide. Comentariile lui sunt ascunse, nu șterse.

## Șterge un capitol

În același meniu, apasă **Șterge**. Cititorii nu îl mai văd imediat. Rămâne la **Șterse recent** 30 de zile, iar **Restaurează** îl aduce înapoi. După aceea dispare definitiv.

## Șterge o poveste

1. În **Setările poveștii**, găsește **Șterge această poveste** și apasă **Șterge povestea**.
2. Scrie titlul ca să confirmi.

Capitolele, comentariile și notele se șterg odată cu ea. O poți recupera timp de 30 de zile. Ca să păstrezi o copie, [descarcă povestea](/help/how-to-download-data) mai întâi.
$w$);

/* ---------- Keep stories in the Library ---------- */

select pg_temp.add_help_page('how-to-use-the-library', 'en', $w$Keep stories in the Library$w$,
  $w$How-to guides$w$, false, $w$The Library keeps the stories you read and the place where you stopped.

## Save a story

1. Open the story’s page and press **Add to library**.
2. Under **Library**, pick **Saved for later**.

The button now says **In library**.

## Find it again

Open **Library** in the top bar. It has four tabs:

- **Shelves**: the bookshelves you make.
- **Reading lists**: stories sorted into **Reading**, **Saved** and **Finished**.
- **Following**: the writers, stories, genres and tags you follow.
- **History**: the stories you started. Press **Continue** to go on from the same place.

A story you open goes to **Reading** by itself. One you read to the end goes to **Finished**.

## Make a bookshelf

A bookshelf groups stories that belong together.

1. On a story’s page, press **Add to library**, then **New bookshelf**.
2. Type a name and press **Create bookshelf**. The story goes on it.

To add another story, open its page, press the same button and pick the bookshelf.

## Choose who sees a bookshelf

A new bookshelf is private. Open it and find **Who sees it**. **Only you** keeps it private. **Anyone with the link** shows its name, its stories and your username, and lists it on your profile.

Bookshelves are private until 18. From 18 you choose which ones others see.

## Rename or delete a bookshelf

Open the bookshelf and press **Rename** or **Delete bookshelf**. Deleting it does not delete the stories.

## Set a reading goal

In **Shelves**, press **Set a goal** and choose how many stories to read each month. A story counts when it reaches **Finished**. Only you see the goal.
$w$);

select pg_temp.add_help_page('how-to-use-the-library', 'ro', $w$Păstrează poveștile în Bibliotecă$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Biblioteca păstrează poveștile pe care le citești și locul în care te-ai oprit.

## Salvează o poveste

1. Deschide pagina poveștii și apasă **Adaugă în bibliotecă**.
2. La **Bibliotecă**, alege **Păstrate pentru mai târziu**.

Butonul arată acum **În bibliotecă**.

## Găsește-o din nou

Deschide **Biblioteca** din bara de sus. Are patru file:

- **Rafturi**: rafturile pe care le faci tu.
- **Liste de lectură**: poveștile împărțite în **Citesc acum**, **Păstrate** și **Terminate**.
- **Urmărite**: scriitorii, poveștile, genurile și etichetele pe care le urmărești.
- **Istoric**: poveștile începute. Apasă **Continuă** ca să citești mai departe din același loc.

O poveste pe care o deschizi ajunge singură la **Citesc acum**. Una citită până la capăt ajunge la **Terminate**.

## Fă un raft

Un raft adună poveștile care merg împreună.

1. Pe pagina unei povești, apasă **Adaugă în bibliotecă**, apoi **Raft nou**.
2. Scrie un nume și apasă **Creează raftul**. Povestea ajunge pe el.

Ca să adaugi altă poveste, deschide pagina ei, apasă același buton și alege raftul.

## Alege cine vede un raft

Un raft nou este privat. Deschide-l și găsește **Cine îl vede**. **Doar tu** îl ține privat. **Oricine are linkul** arată numele raftului, poveștile și numele tău de utilizator și îl pune pe profilul tău.

Rafturile sunt private până la 18 ani. De la 18 ani alegi pe care le văd și alții.

## Redenumește sau șterge un raft

Deschide raftul și apasă **Redenumește** sau **Șterge raftul**. Poveștile nu se șterg odată cu el.

## Alege o țintă de citit

La **Rafturi**, apasă **Alege o țintă** și spune câte povești vrei să citești pe lună. O poveste contează când ajunge la **Terminate**. Doar tu vezi ținta.
$w$);

/* ---------- Use the Inbox and choose notifications ---------- */

select pg_temp.add_help_page('inbox-and-notifications', 'en', $w$Use the Inbox and choose notifications$w$,
  $w$How-to guides$w$, false, $w$The Inbox holds chats and notes in one place. A number beside **Inbox** in the top bar shows how many are new.

## Find what you need

- **Everything**: chats and notes together.
- **Messages**: private chats.
- **Notes**: replies, comments, new chapters, new followers and decisions from the moderation team.
- **Requests**: first messages from people you don’t follow.

In **Notes**, press **Mark everything as read** when you have seen them.

## Reply to a comment

Open the note, write under it and press **Reply**. The reply goes to the chapter, where other readers see it. It is not a private message.

## Answer a request

Press **Accept**, **Decline** or **Block**. A person you decline is not told.

## Choose which emails to get

Open [Settings](/settings#notifications) and find **Notifications**. For each kind, pick **Instant**, **Daily digest** or **Off**. The daily digest is one email each morning, only when something happened. Turning an email off does not turn off the note in the Inbox.

Emails about the account, safety and legal changes are always sent.

## Emails about messages

In [Settings](/settings#messages), open **Privacy and safety** and find **Emails about messages**. These emails say who wrote, never what they wrote.

Quiet hours hold them until morning. Under 18, quiet hours are always on and cover 22:00 to 07:00, Romanian time.
$w$);

select pg_temp.add_help_page('inbox-and-notifications', 'ro', $w$Folosește Inbox-ul și alege notificările$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Inbox-ul ține conversațiile și notele într-un singur loc. Un număr lângă **Inbox**, în bara de sus, arată câte sunt noi.

## Găsește ce cauți

- **Tot**: conversațiile și notele împreună.
- **Mesaje**: conversațiile private.
- **Note**: răspunsuri, comentarii, capitole noi, urmăritori noi și decizii de la echipa de moderare.
- **Cereri**: primele mesaje de la persoane pe care nu le urmărești.

La **Note**, apasă **Marchează tot ca citit** după ce le-ai văzut.

## Răspunde la un comentariu

Deschide nota, scrie sub ea și apasă **Răspunde**. Răspunsul ajunge la capitol, unde îl văd și alți cititori. Nu este un mesaj privat.

## Răspunde la o cerere

Apasă **Acceptă**, **Refuză** sau **Blochează**. Persoana refuzată nu află.

## Alege ce emailuri primești

Deschide [Setări](/settings#notifications) și găsește **Notificări**. Pentru fiecare tip, alege **Imediat**, **Rezumat zilnic** sau **Oprit**. Rezumatul zilnic este un singur email, dimineața, doar când s-a întâmplat ceva. Dacă oprești un email, nota apare în continuare în Inbox.

Emailurile despre cont, siguranță și schimbări legale se trimit mereu.

## Emailurile despre mesaje

În [Setări](/settings#messages), deschide **Confidențialitate și siguranță** și găsește **Emailuri despre mesaje**. Aceste emailuri spun cine a scris, niciodată ce a scris.

Orele de liniște le păstrează până dimineața. Sub 18 ani, orele de liniște sunt mereu pornite și acoperă 22:00–07:00, ora României.
$w$);

/* ---------- Change the username, pen name or avatar ---------- */

select pg_temp.add_help_page('how-to-change-username-and-avatar', 'en', $w$Change the username, pen name or avatar$w$,
  $w$How-to guides$w$, false, $w$These are in [Settings](/settings#profile), under **Profile**. Other people see them, so a real name is never needed.

## Username

People find and mention you by username. It has 3 to 30 characters and no spaces. Type a new one and press **Save**. It can change once every 30 days, and the page shows the next date.

## Pen name

A pen name is optional. It shows on stories instead of the username. If it is empty, the username shows. It also changes once every 30 days.

## If a name is refused

Names with swearwords and names that look like our team are blocked. If we got it wrong, press **Ask a moderator to check it**.

## Avatar

1. Find **Avatar** and pick the face, hair, glasses and colours, or press **Surprise me**.
2. Press **Save avatar**.

Avatars are drawn, so there is no photo to upload. To go back to initials, press **Use initials instead**. Pick the circle behind them under **Initials colour**.

## Headline and bio

The headline is one line under the name, up to 80 characters. The bio has up to 300. Both are public, so leave out the address, school and phone number.
$w$);

select pg_temp.add_help_page('how-to-change-username-and-avatar', 'ro', $w$Schimbă numele de utilizator, pseudonimul sau avatarul$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Le găsești în [Setări](/settings#profile), la **Profil**. Le văd și alții, așa că nu ai nevoie niciodată de numele real.

## Numele de utilizator

După el te găsesc și te menționează ceilalți. Are între 3 și 30 de caractere, fără spații. Scrie unul nou și apasă **Salvează**. Se poate schimba o dată la 30 de zile, iar pagina arată data următoare.

## Pseudonimul

Pseudonimul este opțional. Apare pe povești în locul numelui de utilizator. Dacă e gol, apare numele de utilizator. Se schimbă tot o dată la 30 de zile.

## Dacă un nume e refuzat

Blocăm numele cu înjurături și numele care seamănă cu ale echipei noastre. Dacă am greșit, apasă **Cere unui moderator să verifice**.

## Avatarul

1. Găsește **Avatar** și alege fața, părul, ochelarii și culorile sau apasă **Surprinde-mă**.
2. Apasă **Salvează avatarul**.

Avatarele sunt desenate, deci nu încarci nicio fotografie. Ca să revii la inițiale, apasă **Folosește inițialele**. Alege cercul din spatele lor la **Culoarea inițialelor**.

## Titlul și descrierea

Titlul este un rând sub nume, de cel mult 80 de caractere. Descrierea are cel mult 300. Amândouă sunt publice, așa că nu scrie adresa, școala sau numărul de telefon.
$w$);

/* ---------- Plans and free Pro ---------- */

select pg_temp.add_help_page('plans-and-free-pro', 'en', $w$Plans and free Pro$w$,
  $w$How-to guides$w$, false, $w$There are three plans: Free, Pro and Premium. Payments have not started, so every member uses the Premium features free.

## See the plan on an account

Open [Settings](/settings#plan) and find **Plan**. It names the plan, says why the account has it and shows the date it ends.

## Who gets Pro free

- People who join through an invitation get Pro free for 24 months.
- Everyone who joins by 31 January 2027 gets it free for 12 months.

Pro is added when the account is made, so there is no code to type.

## Compare the plans

The [Plans page](/c/plans) shows what each plan holds.

## What happens to finished work

Stories and plans written so far stay and can still be edited, even when they go over a limit of the Free plan.
$w$);

select pg_temp.add_help_page('plans-and-free-pro', 'ro', $w$Planurile și Pro gratuit$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Sunt trei planuri: Gratuit, Pro și Premium. Plățile nu au început, așa că toți membrii folosesc gratuit funcțiile Premium.

## Vezi planul unui cont

Deschide [Setări](/settings#plan) și găsește **Plan**. Acolo scrie ce plan are contul, de ce îl are și până când.

## Cine primește Pro gratuit

- Cine intră printr-o invitație primește Pro gratuit 24 de luni.
- Oricine se alătură până la 31 ianuarie 2027 îl primește gratuit 12 luni.

Pro se adaugă la crearea contului, deci nu ai de scris niciun cod.

## Compară planurile

[Pagina Planuri](/c/plans) arată ce conține fiecare plan.

## Ce se întâmplă cu ce ai scris

Poveștile și planurile de poveste scrise până acum rămân și se pot modifica, chiar dacă depășesc o limită a planului Gratuit.
$w$);

/* ---------- Write poems, plays and translations ---------- */

select pg_temp.add_help_page('how-to-write-poems-plays-and-translations', 'en', $w$Write poems, plays and translations$w$,
  $w$How-to guides$w$, false, $w$Each chapter has a layout. It sets how the text looks to readers.

## Choose the layout

Open a chapter in the editor. Under **Layout**, pick **Prose**, **Play** or **Poem**.

## Write a poem

- Press Enter for a new line and Enter twice for a new stanza.
- Press Tab to indent a line.
- Under **This poem**, choose left or centre and turn **Line numbers** on if readers need them.

Pick the category **Poetry** when you start a story, and it becomes a book of poems. A poem can have a higher rating than the book, never a lower one.

## Write a play

1. Type a character’s name and press Enter. The next line is what they say.
2. Press Enter again for the next name.
3. Start a line with ( for a stage direction.

Under **Cast**, press **Add to the cast** to list the characters. Readers see the cast on the story page.

## Translate a story

Only the writer can add a translation. Translating needs a tablet or a computer, because the original sits beside the translation.

1. Open the story’s settings and find **Languages and class**. Press **Manage languages**.
2. Under **Add a language**, choose the language, type the title and press **Add the language**.
3. Press **Translate** beside a chapter and write.
4. Press **Publish in** and the language. The original chapter must be out first.

Readers switch language from any chapter. Likes and reads from every language add up on one story. A chapter without a translation links to the original.
$w$);

select pg_temp.add_help_page('how-to-write-poems-plays-and-translations', 'ro', $w$Scrie poezii, piese de teatru și traduceri$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Fiecare capitol are o așezare. Ea hotărăște cum arată textul pentru cititori.

## Alege așezarea

Deschide un capitol în editor. La **Așezare**, alege **Proză**, **Teatru** sau **Poezie**.

## Scrie o poezie

- Apasă Enter pentru vers nou și de două ori Enter pentru strofă nouă.
- Apasă Tab ca să retragi un vers.
- La **Această poezie**, alege stânga sau centrat și pornește **Numerotarea versurilor** dacă îi ajută pe cititori.

Alege categoria **Poezie** când începi o poveste și ea devine o carte de poezii. O poezie poate avea o clasificare mai mare decât volumul, niciodată mai mică.

## Scrie o piesă de teatru

1. Scrie numele unui personaj și apasă Enter. Rândul următor este replica lui.
2. Apasă din nou Enter pentru numele următor.
3. Începe rândul cu ( pentru o indicație de scenă.

La **Distribuția**, apasă **Adaugă în distribuție** ca să treci personajele. Cititorii văd distribuția pe pagina poveștii.

## Tradu o poveste

Doar autorul poate adăuga o traducere. Ai nevoie de o tabletă sau de un calculator, pentru că originalul stă lângă traducere.

1. Deschide setările poveștii și găsește **Limbi și clasă**. Apasă **Gestionează limbile**.
2. La **Adaugă o limbă**, alege limba, scrie titlul și apasă **Adaugă limba**.
3. Apasă **Tradu** lângă un capitol și scrie.
4. Apasă **Publică în** și limba. Capitolul original trebuie să fie deja publicat.

Cititorii schimbă limba din orice capitol. Aprecierile și citirile din toate limbile se adună la o singură poveste. Un capitol fără traducere trimite la original.
$w$);

/* ---------- Class competitions, points and certificates ---------- */

select pg_temp.add_help_page('how-to-run-class-competitions', 'en', $w$Class competitions, points and certificates$w$,
  $w$How-to guides$w$, false, $w$These tools work inside a [class space](/help/how-to-class-space). Only the class’s teacher starts and runs them.

## Run a competition

1. In class settings, set the **School year**.
2. On the class page, press **Start a class competition**.
3. Give it a name, dates and 1 to 6 criteria, then press **Open the competition**.
4. When it ends, press **Assess the entries** and score each one.
5. Pick one Winner and any Finalists, then press **Publish results**. Results can’t change after that.

The teacher always chooses the winner. The app never does. Below grade 8 there is no Winner or Finalist, and every pupil who enters is a Contestant.

## Enter a competition as a pupil

Open the class page and press **Join the competition**. Joining is optional, and you can leave until it closes. The criteria are on the same card from the start.

## Give class points

Class points are off until the teacher turns them on. Each pupil then gets points every week to give to chapters by classmates.

1. Read to the end of a classmate’s chapter.
2. Pick the points, add a short note if you like and press **Give points**.

The writer sees the points and the note, never who gave them. Only the teacher sees the totals, and there is no ranking. Points not given by Sunday at 23:59, Romanian time, are lost.

## Sign certificates

After the results are published, press **Issue certificates**, check the list and press **Approve and sign**. The teacher’s name prints on each one.

Certificates print the pen name, or the username when there is no pen name. For paper copies with real names, use **Export with real names**. The names go only into the PDFs, and we never save them.

## Find or check a certificate

Pupils find theirs in [Settings](/settings), under **Certificates**. Every certificate shows a web address and a code. Anyone can open the address and type the code to see if the certificate is real.
$w$);

select pg_temp.add_help_page('how-to-run-class-competitions', 'ro', $w$Concursuri, puncte și diplome în clasă$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Aceste unelte funcționează într-un [spațiu de clasă](/help/how-to-class-space). Doar profesorul clasei le pornește și le conduce.

## Organizează un concurs

1. În setările clasei, alege **Anul școlar**.
2. Pe pagina clasei, apasă **Pornește un concurs al clasei**.
3. Dă-i un nume, date și între 1 și 6 criterii, apoi apasă **Deschide concursul**.
4. După ce se încheie, apasă **Evaluează lucrările** și punctează fiecare lucrare.
5. Alege un Câștigător și eventual Finaliști, apoi apasă **Publică rezultatele**. După aceea rezultatele nu se mai pot schimba.

Profesorul alege mereu câștigătorul, niciodată aplicația. Sub clasa a VIII-a nu există Câștigător sau Finalist, iar fiecare elev înscris este Concurent.

## Intră într-un concurs ca elev

Deschide pagina clasei și apasă **Intră în concurs**. Înscrierea e opțională și te poți retrage până la închidere. Criteriile sunt pe același card de la început.

## Dă puncte în clasă

Punctele sunt oprite până când le pornește profesorul. Apoi fiecare elev primește săptămânal puncte pe care le dă capitolelor scrise de colegi.

1. Citește până la capăt capitolul unui coleg.
2. Alege punctele, adaugă o notă scurtă dacă vrei și apasă **Dă puncte**.

Autorul vede punctele și nota, niciodată cine le-a dat. Doar profesorul vede totalurile și nu există clasament. Punctele nedate până duminică la 23:59, ora României, se pierd.

## Semnează diplome

După publicarea rezultatelor, apasă **Emite diplome**, verifică lista și apasă **Aprobă și semnează**. Numele profesorului apare pe fiecare diplomă.

Pe diplome apare pseudonimul sau, fără el, numele de utilizator. Pentru diplome tipărite cu nume reale, folosește **Exportă cu numele reale**. Numele ajung doar în PDF-uri și nu le salvăm niciodată.

## Găsește sau verifică o diplomă

Elevii își găsesc diplomele în [Setări](/settings), la **Certificate**. Fiecare diplomă arată o adresă web și un cod. Oricine poate deschide adresa și scrie codul ca să afle dacă diploma e reală.
$w$);

/* ---------- Night mode, high contrast and less motion ---------- */

select pg_temp.add_help_page('night-mode-and-contrast', 'en', $w$Night mode, high contrast and less motion$w$,
  $w$How-to guides$w$, false, $w$These choices change how the whole site looks. They are saved to the account, so they follow you to every device.

## Turn night mode on

Press **Night** in the footer. The same button says **Day** when you want to go back.

For more choices, open [Settings](/settings#reading), then **Reading and look**. Under **Mode**, pick **Light**, **Night** or **Match the device**.

## Make text easier to see

In the same place, turn **High contrast** on. Pages become plain white, or black at night, with darker text and edges by day.

## Stop animations

Turn **Less motion** on. Animations stop, and pages change at once.

## If a switch stays on

The phone or computer already asks for more contrast or less motion, and the site follows it. To change it, use the settings of the device.

To change the font and text size in chapters, see [Reading settings](/help/how-to-reading-settings).
$w$);

select pg_temp.add_help_page('night-mode-and-contrast', 'ro', $w$Modul de noapte, contrastul ridicat și mai puțină mișcare$w$,
  $w$Ghiduri pas cu pas$w$, false, $w$Aceste alegeri schimbă felul în care arată tot site-ul. Se salvează în cont, așa că le găsești pe orice dispozitiv.

## Pornește modul de noapte

Apasă **Noapte** în subsolul paginii. Același buton arată **Zi** când vrei să revii.

Pentru mai multe opțiuni, deschide [Setări](/settings#reading), apoi **Citire și aspect**. La **Mod**, alege **Luminos**, **Noapte** sau **Ca pe dispozitiv**.

## Fă textul mai ușor de văzut

În același loc, pornește **Contrast ridicat**. Paginile devin albe simple sau negre noaptea, iar ziua textul și marginile sunt mai închise.

## Oprește animațiile

Pornește **Mai puțină mișcare**. Animațiile se opresc, iar paginile se schimbă pe loc.

## Dacă un comutator rămâne pornit

Telefonul sau calculatorul cere deja mai mult contrast sau mai puțină mișcare, iar site-ul îl urmează. Schimbă opțiunea din setările dispozitivului.

Pentru fontul și mărimea textului din capitole, vezi [Setări de citire](/help/how-to-reading-settings).
$w$);

/* ---------- Warnings, limits and appeals ---------- */

select pg_temp.add_help_page('warnings-limits-and-appeals', 'en', $w$Warnings, limits and appeals$w$,
  $w$Safety$w$, true, $w$When something breaks the rules, a person on our team decides what happens. We tell you why, and you can appeal. We wait only when the law asks us to, for example during a police investigation.

## See a decision

Open [Reports and decisions](/my-reports). Each decision says what we did, why, which rule it is about and how we found it.

## What a strike does

For most rules we usually warn first. Each breach is a strike, and it stays on the account for 12 months.

1. **First strike**: a warning, and we explain what to change.
2. **Second strike**: a warning and a limit for 7 days, for example no comments or messages.
3. **Third strike**: a warning and a suspension for 30 days. You can still log in, read, appeal and download your data. You can’t post, comment or message.
4. After three strikes, the next breach closes the account. You may not open another one.

A serious breach can skip steps.

## When an account closes at once

Any breach can close an account without a warning. Breaking the law or the safety rules always does. Examples are harm to a child, real threats, a false date of birth and getting round an age check. The [Community guidelines](/legal/guidelines) have the full list.

## Appeal a decision

Appeals are free. You have six months from the decision.

1. Open [Reports and decisions](/my-reports) and find the decision.
2. Press **Appeal this decision**.
3. Write why the decision is wrong and press **Send the appeal**.

Where possible, a different moderator looks at it. We write to you with the result and the reasons. If we got it wrong, we undo the decision straight away.

If you can’t log in, [write to us](/contact).

If you reported something and disagree with our answer, you can appeal too. [Write to us](/contact) within six months.

## What we never do

Our team never edits your words and never writes a new title for you.
$w$);

select pg_temp.add_help_page('warnings-limits-and-appeals', 'ro', $w$Avertismente, limite și contestații$w$,
  $w$Siguranță$w$, true, $w$Când ceva încalcă regulile, o persoană din echipa noastră decide ce se întâmplă. Îți spunem de ce și poți contesta. Așteptăm doar când legea ne cere asta, de exemplu în timpul unei anchete a poliției.

## Vezi o decizie

Deschide [Raportări și decizii](/my-reports). Fiecare decizie spune ce am făcut, de ce, la ce regulă se referă și cum am aflat.

## Ce urmează după un avertisment

Pentru cele mai multe reguli, de obicei avertizăm întâi. Fiecare încălcare aduce un avertisment, care rămâne pe cont 12 luni.

1. **Primul avertisment**: îți explicăm ce să schimbi.
2. **Al doilea avertisment**: vine cu o limită de 7 zile, de exemplu fără comentarii sau mesaje.
3. **Al treilea avertisment**: vine cu o suspendare de 30 de zile. Poți în continuare să intri în cont, să citești, să contești și să descarci datele. Nu poți să publici, să comentezi sau să trimiți mesaje.
4. După trei avertismente, următoarea încălcare închide contul. Nu ai voie să deschizi alt cont.

O încălcare gravă poate sări peste pași.

## Când se închide un cont pe loc

Orice încălcare poate închide un cont fără avertisment. Încălcarea legii sau a regulilor de siguranță îl închide mereu. Exemple sunt răul făcut unui copil, amenințările reale, o dată a nașterii falsă și ocolirea unei verificări a vârstei. Lista întreagă e în [Regulile comunității](/legal/guidelines).

## Contestă o decizie

Contestația e gratuită. Ai șase luni de la decizie.

1. Deschide [Raportări și decizii](/my-reports) și găsește decizia.
2. Apasă **Contestă decizia**.
3. Scrie de ce decizia e greșită și apasă **Trimite contestația**.

Când se poate, o analizează alt moderator. Îți scriem rezultatul și motivele. Dacă am greșit, anulăm decizia imediat.

Dacă nu poți intra în cont, [scrie-ne](/contact).

Dacă ai raportat ceva și nu ești de acord cu răspunsul nostru, poți contesta și tu. [Scrie-ne](/contact) în cel mult șase luni.

## Ce nu facem niciodată

Echipa noastră nu îți schimbă niciodată cuvintele și nu scrie un titlu nou în locul tău.
$w$);

drop function pg_temp.add_help_page(text, text, text, text, boolean, text);
