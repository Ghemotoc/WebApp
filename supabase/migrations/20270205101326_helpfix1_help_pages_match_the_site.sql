/*
 * Migration: the Help pages say what the site does today (HELP-FIX-1; the Help check by MEMBER
 * CARE of 22 Dec 2026: 17 of 22 pages and one question described an older version of the site).
 *
 * Why: some texts promised something untrue. Pictures were said to be checked before anyone sees
 * them (the check is off and moderators act on reports: PICTURES-LIVE, Robert, 18 Dec 2026),
 * any chapter was said to open without an account (visitors read the first 40 words of a
 * member's chapter: TRIAL-WALL, Robert, 23 Nov 2026), and publishing times were said to be
 * Romania time (the form uses the time on the writer's device). Other texts named buttons that
 * are gone or have a new name.
 * What it changes, in English and Romanian: 17 Help pages (listed below, one block a page) and
 * the question "Can I read without an account?". "Reporting and safety" is marked as legal text:
 * Robert approved its two lines on a card (22 Dec 2026, 23:42 UTC) and nothing else on it changes.
 * It also adds one page: "Join as a teenager" (/help/join-as-a-teenager).
 * How: each corrected page gets one new version, published from today, with only the listed passages
 * replaced; its title, section and legal mark are copied. Staff edits win: a live version written
 * by staff (user_id not null) is left alone, and running the migration twice changes nothing.
 *
 * Who runs it: Supabase's GitHub integration when main changes. What it calls:
 * public.cms_live_versions(). Who reads the result: Help and the home page questions, through
 * public.website_content(). Guarded by supabase/tests/database/591-help-fix-1.test.sql.
 */

/**
 * pg_temp.correct_live_text: publishes, from today, one new version of a live website entry with
 * several exact passages of one text field replaced. A temporary function.
 * Inputs: the content kind ('help_page' or 'question'), the entry key, the language, the field
 * ('body' or 'answer') and the passages, as pairs of the words now live and the new words.
 * It does nothing when the entry isn't live, when staff wrote the live version, or when none of
 * the old words are there. A passage that is no longer there is skipped.
 * Errors: none of its own; the cms_versions checks refuse content that breaks an entry's limits.
 */
create function pg_temp.correct_live_text(wanted_kind text, wanted_key text, wanted_language text,
  field_name text, passages text[])
returns void
language plpgsql
as $$
declare
  live_version public.cms_versions;
  corrected_text text;
  place integer;
begin
  -- Step 1: the live version, only when it is a seeded one nobody on staff has edited.
  select live.* into live_version
  from public.cms_live_versions(wanted_kind) as live
  where live.entry_key = wanted_key
    and live.language_code = wanted_language
    and live.market_code is null
    and live.user_id is null;
  if live_version.id is null then
    return;
  end if;
  -- Step 2: replace each passage in turn (column 1 holds the old words, column 2 the new ones).
  corrected_text := live_version.content ->> field_name;
  for place in 1 .. array_length(passages, 1) loop
    -- Some new words keep the old ones and add to them, so a passage already corrected is skipped.
    if position(passages[place][2] in corrected_text) = 0 then
      corrected_text := replace(corrected_text, passages[place][1], passages[place][2]);
    end if;
  end loop;
  -- Step 3: nothing to publish when no old words were found (a second run).
  if corrected_text = live_version.content ->> field_name then
    return;
  end if;
  -- Step 4: one published version from today; every other field is copied from the live one.
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  values (live_version.content_kind, live_version.entry_key, live_version.market_code,
    live_version.language_code,
    jsonb_set(live_version.content, array[field_name], to_jsonb(corrected_text)),
    'published', public.romania_today(), clock_timestamp());
end;
$$;

/* ---------- Help: how-to-covers-and-pictures ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-covers-and-pictures', 'en', 'body', array[
  [$w$Every picture is checked before anyone else sees it.$w$,
   $w$A picture shows as soon as it is uploaded.$w$],
  [$w$
- **Canva**: in **Story settings**, connect a Canva account and design there. Press Return in Canva to bring the cover back.$w$,
   $w$$w$],
  [$w$Change the cover any time in **Story settings**.$w$,
   $w$Change the cover any time in **Story settings**.

## Change how the title looks

Under **Look**, pick **Label**, **Big title**, **Initial**, **Picture** or **Custom**. **Custom** shows the uploaded picture with no title on it. Press **Use the automatic cover** to go back.$w$],
  [$w$## The picture check

Every picture is checked automatically when it's uploaded. A moderator also looks at every picture in an All ages or 13+ story, and at every picture a writer under 16 uploads, before anyone else sees it. Until then readers see "Picture being checked".$w$,
   $w$## When a picture breaks the rules

Press **Report** and a moderator looks at the picture the same day. A picture that breaks the rules is hidden or removed, and the person who uploaded it is told why.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-covers-and-pictures', 'ro', 'body', array[
  [$w$Fiecare imagine e verificată înainte s-o vadă altcineva.$w$,
   $w$O imagine apare imediat ce e încărcată.$w$],
  [$w$
- **Canva**: din **Setările poveștii**, conectează un cont Canva și fă coperta acolo. Apasă Return în Canva ca s-o aduci înapoi.$w$,
   $w$$w$],
  [$w$Schimbă coperta oricând din **Setările poveștii**.$w$,
   $w$Schimbă coperta oricând din **Setările poveștii**.

## Schimbă aspectul titlului

La **Aspect**, alege **Etichetă**, **Titlu mare**, **Inițială**, **Imagine** sau **Personalizată**. **Personalizată** arată imaginea încărcată, fără titlu pe ea. Apasă **Folosește coperta automată** ca să revii.$w$],
  [$w$## Verificarea imaginilor

Fiecare imagine e verificată automat la încărcare. Un moderator se uită și la fiecare imagine dintr-o poveste Toate vârstele sau 13+ și la fiecare imagine încărcată de un scriitor sub 16 ani, înainte s-o vadă altcineva. Până atunci, cititorii văd „Imaginea se verifică”.$w$,
   $w$## Când o imagine încalcă regulile

Apasă **Raportează** și un moderator se uită la imagine în aceeași zi. O imagine care încalcă regulile e ascunsă sau eliminată, iar persoana care a încărcat-o află de ce.$w$]
]);

/* ---------- Help: how-to-schedule-chapters ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-schedule-chapters', 'en', 'body', array[
  [$w$2. Under **Publish**, choose **Schedule for later**.$w$,
   $w$2. Press **Publish chapter**. Under **When to publish**, choose **Later**.$w$],
  [$w$Times are Romania time, and the chapter goes live within 5 minutes of it.$w$,
   $w$The time is the one on this device, and the chapter goes live within 5 minutes of it.$w$],
  [$w$drag a chapter by its handle or use the up and down arrows. Chapter numbers follow the order.$w$,
   $w$drag a chapter by its handle or press **Earlier** or **Later**. Chapter numbers follow the order. Moving a published chapter asks first, because readers see the new numbers at once.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-schedule-chapters', 'ro', 'body', array[
  [$w$2. La **Publicare**, alege **Programează pentru mai târziu**.$w$,
   $w$2. Apasă **Publică capitolul**. La **Când publici**, alege **Mai târziu**.$w$],
  [$w$Orele sunt ora României, iar capitolul apare în cel mult 5 minute după ora aleasă.$w$,
   $w$Ora e cea de pe acest dispozitiv, iar capitolul apare în cel mult 5 minute după ea.$w$],
  [$w$trage capitolul de mâner sau folosește săgețile în sus și în jos. Numerele capitolelor urmează ordinea.$w$,
   $w$trage capitolul de mâner sau apasă **Mai devreme** sau **Mai târziu**. Numerele capitolelor urmează ordinea. Mutarea unui capitol publicat cere întâi confirmare, pentru că cititorii văd imediat numerele noi.$w$]
]);

/* ---------- Help: how-to-messages ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-messages', 'en', 'body', array[
  [$w$1. Open **Messages** and choose **Start a new chat**, or press **Message** on someone's profile.
2. Type their username: the name after @ on the profile.
3. Press **Open chat**, write and press **Send**.$w$,
   $w$1. Open **Inbox** and press **New chat**.
2. Pick someone from the list. It shows the people you follow who can get messages.
3. For anyone else, open their profile and press **Message**.$w$],
  [$w$**Delete request** removes it quietly; **No thanks** sends a short, kind reply.$w$,
   $w$**Delete request** removes it quietly. **No thanks** sends a short, kind reply, and that person can’t ask again for 30 days.$w$],
  [$w$Choose it under **Who can message you** in [Settings](/settings#messages).$w$,
   $w$Choose it under **Who can message you** in [Settings](/settings#messages). Adults start on **Everyone** and members under 18 start on **People you follow**.$w$],
  [$w$Press **Report** on a message, or **Block** to stop the chat. See$w$,
   $w$Open **More** in the chat to block or report. See$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-messages', 'ro', 'body', array[
  [$w$1. Deschide **Mesaje** și alege **Începe o conversație nouă**, sau apasă **Mesaj** pe profilul cuiva.
2. Scrie numele de utilizator: numele de după @ de pe profil.
3. Apasă **Deschide conversația**, scrie și apasă **Trimite**.$w$,
   $w$1. Deschide **Inbox** și apasă **Chat nou**.
2. Alege pe cineva din listă. Lista arată oamenii pe care îi urmărești și care pot primi mesaje.
3. Pentru altcineva, deschide-i profilul și apasă **Mesaj**.$w$],
  [$w$**Șterge cererea** o elimină discret; **Nu, mulțumesc** trimite un răspuns scurt și politicos.$w$,
   $w$**Șterge cererea** o elimină discret. **Nu, mulțumesc** trimite un răspuns scurt și amabil, iar persoana nu mai poate întreba 30 de zile.$w$],
  [$w$Alegi asta la **Cine îți poate scrie**, în [Setări](/settings#messages).$w$,
   $w$Alegi asta la **Cine îți poate trimite mesaje**, în [Setări](/settings#messages). Adulții pornesc cu **Oricine**, iar membrii sub 18 ani cu **Oamenii pe care îi urmărești**.$w$],
  [$w$Apasă **Raportează** la un mesaj sau **Blochează** ca să oprești conversația. Vezi$w$,
   $w$Deschide **Mai multe** în conversație ca să blochezi sau să raportezi. Vezi$w$]
]);

/* ---------- Help: how-to-delete-account ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-delete-account', 'en', 'body', array[
  [$w$Delete the account any time, in the app or on the website.$w$,
   $w$Delete the account any time, on the website.$w$],
  [$w$4. Press **Delete account** once more.$w$,
   $w$4. Type the username to confirm.
5. Press **Delete in 14 days**.$w$],
  [$w$Log in within those 14 days and cancel.$w$,
   $w$Log in within those 14 days and choose **Keep the account**.$w$],
  [$w$Forum posts stay under "Deleted user" so$w$,
   $w$Forum posts stay under “Deleted account” so$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-delete-account', 'ro', 'body', array[
  [$w$Șterge contul oricând, din aplicație sau de pe site.$w$,
   $w$Șterge contul oricând, de pe site.$w$],
  [$w$4. Apasă încă o dată **Șterge contul**.$w$,
   $w$4. Scrie numele de utilizator ca să confirmi.
5. Apasă **Șterge în 14 zile**.$w$],
  [$w$Conectează-te în cele 14 zile și anulează.$w$,
   $w$Conectează-te în cele 14 zile și alege **Păstrez contul**.$w$],
  [$w$sub „Utilizator șters”$w$,
   $w$sub „Cont șters”$w$]
]);

/* ---------- Help: how-to-class-space ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-class-space', 'en', 'body', array[
  [$w$or open **Forums** and choose **Join a class** in the Spaces card.$w$,
   $w$or open **Together** in the top bar and choose **Join a class**.$w$],
  [$w$1. Get the Teacher badge when you set up the account, with a school email address or proof that you teach.$w$,
   $w$1. Open [Settings](/settings) and find **Teacher badge**. Confirm a school email address or upload proof that you teach. We check proof in about two working days.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-class-space', 'ro', 'body', array[
  [$w$sau deschide **Forumuri** și alege **Intră într-o clasă** din cardul Spații.$w$,
   $w$sau deschide **Împreună** din bara de sus și alege **Intră într-o clasă**.$w$],
  [$w$1. Primește insigna Profesor când îți faci contul, cu o adresă de email de la școală sau cu o dovadă că predai.$w$,
   $w$1. Deschide [Setări](/settings) și găsește **Insigna de Profesor**. Confirmă o adresă de email de la școală sau încarcă o dovadă că predai. Verificăm dovada în circa două zile lucrătoare.$w$]
]);

/* ---------- Help: how-to-story-atlas ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-story-atlas', 'en', 'body', array[
  [$w$2. Press **Plan** on the story's card.$w$,
   $w$2. Press **Story Atlas** at the top, then choose the story.$w$],
  [$w$- **Connections**: how characters are related. Add a connection on one character and it shows on both.$w$,
   $w$- **Relationships**: how characters are related, as a list, a map or a family tree. Add one on a character and it shows on both.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-story-atlas', 'ro', 'body', array[
  [$w$2. Apasă **Plănuiește** pe cardul poveștii.$w$,
   $w$2. Apasă **Story Atlas** în partea de sus, apoi alege povestea.$w$],
  [$w$- **Legături**: cum sunt legate personajele. Adaugi o legătură la un personaj și apare la amândouă.$w$,
   $w$- **Relații**: cum sunt legate personajele, ca listă, hartă sau arbore al familiei. Adaugi una la un personaj și apare la amândouă.$w$]
]);

/* ---------- Help: how-to-reading-settings ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-reading-settings', 'en', 'body', array[
  [$w$- **Font**: Inter, Serif, Dyslexia-friendly or Atkinson Hyperlegible.$w$,
   $w$- **Typeface**: Literata, Inter, OpenDyslexic or Atkinson.$w$],
  [$w$- **Theme**: Light, Sepia or Night, or **Night by the clock** between two times you pick.$w$,
   $w$- **Paper**: White, Sepia, Grey or Black. **Night by the clock** switches to night between two times you pick.
- **Time left**: show the minutes left in the chapter, in the bar or on the page.$w$],
  [$w$changes the rest of the app.$w$,
   $w$changes the rest of the site.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-reading-settings', 'ro', 'body', array[
  [$w$- **Font**: Inter, Serif, Pentru dislexie sau Atkinson Hyperlegible.$w$,
   $w$- **Font**: Literata, Inter, OpenDyslexic sau Atkinson.$w$],
  [$w$- **Temă**: Luminos, Sepia sau Noapte, ori **Noapte după ceas**, între două ore alese de tine.$w$,
   $w$- **Hârtie**: Albă, Sepia, Gri sau Neagră. **Noapte după ceas** trece la noapte între două ore alese de tine.
- **Timp rămas**: arată minutele rămase din capitol, în bară sau pe pagină.$w$],
  [$w$schimbă restul aplicației.$w$,
   $w$schimbă restul site-ului.$w$]
]);

/* ---------- Help: getting-started ---------- */

select pg_temp.correct_live_text('help_page', 'getting-started', 'en', 'body', array[
  [$w$Join with an email address and pick a username. Add a pen name later to show on stories instead.$w$,
   $w$Join with an email address, Google, Microsoft or Discord. Give the full date of birth and pick a username. A pen name can be added later.$w$],
  [$w$2. Give it a title, a category, a language and a rating.$w$,
   $w$2. Give it a title, a blurb, a category, a language and a rating.$w$]
]);

select pg_temp.correct_live_text('help_page', 'getting-started', 'ro', 'body', array[
  [$w$Înscrie-te cu o adresă de email și alege un nume de utilizator. Mai târziu poți adăuga un pseudonim care să apară pe povești.$w$,
   $w$Înscrie-te cu o adresă de email, Google, Microsoft sau Discord. Scrie data completă a nașterii și alege un nume de utilizator. Pseudonimul se poate adăuga mai târziu.$w$],
  [$w$2. Dă-i un titlu, o categorie, o limbă și o clasificare.$w$,
   $w$2. Dă-i un titlu, o descriere scurtă, o categorie, o limbă și o clasificare.$w$]
]);

/* ---------- Help: how-to-start-a-story ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-start-a-story', 'en', 'body', array[
  [$w$choose **+ New story**.$w$,
   $w$choose **New story**. The form has short steps, and **Next** opens the next one.$w$],
  [$w$2. Give it a title and, if you like, a blurb: a few lines$w$,
   $w$2. Give it a title and a blurb: a few lines$w$],
  [$w$6. Press **Create and write chapter one**.$w$,
   $w$6. Choose who can read it: **Public**, **Unlisted** (only people with the link) or **Private**.
7. Press **Create and write chapter one**.$w$],
  [$w$2. Under **Publish**, keep **Publish now** and press **Publish chapter**.
3. The story is now public, and followers get a notification.$w$,
   $w$2. Press **Publish chapter**, keep **Now** and confirm.
3. A public story now shows to readers. Followers get a notification when **Tell followers** is on.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-start-a-story', 'ro', 'body', array[
  [$w$alege **+ Poveste nouă**.$w$,
   $w$alege **Poveste nouă**. Formularul are pași scurți, iar **Mai departe** îl deschide pe următorul.$w$],
  [$w$2. Dă-i un titlu și, dacă vrei, o descriere scurtă:$w$,
   $w$2. Dă-i un titlu și o descriere scurtă:$w$],
  [$w$6. Apasă **Creează și scrie primul capitol**.$w$,
   $w$6. Alege cine o poate citi: **Publică**, **Nelistată** (doar cei cu linkul) sau **Privată**.
7. Apasă **Creează și scrie primul capitol**.$w$],
  [$w$2. La **Publicare**, lasă **Publică acum** și apasă **Publică capitolul**.
3. Povestea e acum publică, iar cei care te urmăresc primesc o notificare.$w$,
   $w$2. Apasă **Publică capitolul**, lasă **Acum** și confirmă.
3. O poveste publică apare acum cititorilor. Urmăritorii primesc o notificare dacă **Anunță urmăritorii** e pornit.$w$]
]);

/* ---------- Help: how-to-ratings-and-labels ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-ratings-and-labels', 'en', 'body', array[
  [$w$3. For 13+ and above, tick$w$,
   $w$3. For 16+ and 18+, tick$w$],
  [$w$- **Deals with abuse or coercion**, so readers can choose.$w$,
   $w$- **Deals with abuse or coercion**: needs a 16+ or 18+ rating and a content note.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-ratings-and-labels', 'ro', 'body', array[
  [$w$3. De la 13+ în sus, bifează$w$,
   $w$3. Pentru 16+ și 18+, bifează$w$],
  [$w$- **Vorbește despre abuz sau constrângere**, ca cititorii să poată alege.$w$,
   $w$- **Vorbește despre abuz sau constrângere**: cere clasificarea 16+ sau 18+ și o notă de conținut.$w$]
]);

/* ---------- Help: how-to-comments-and-reactions ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-comments-and-reactions', 'en', 'body', array[
  [$w$Writers can turn comments off for a story in **Story settings**.$w$,
   $w$In **Story settings**, **Who can comment** has three choices: **Everyone**, **Followers only** or **Nobody**. **Pause new comments** stops new ones for a while.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-comments-and-reactions', 'ro', 'body', array[
  [$w$Scriitorii pot opri comentariile la o poveste din **Setările poveștii**.$w$,
   $w$În **Setările poveștii**, **Cine poate comenta** are trei variante: **Toată lumea**, **Doar urmăritorii** sau **Nimeni**. **Oprește comentariile noi** le oprește pentru o vreme.$w$]
]);

/* ---------- Help: how-to-block-someone ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-block-someone', 'en', 'body', array[
  [$w$In **Messages**, open the chat and press **Block**.$w$,
   $w$In **Inbox**, open the chat, open **More** and press **Block**.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-block-someone', 'ro', 'body', array[
  [$w$La **Ceva nu e în regulă aici?**, apasă **Blochează** cu numele ei.$w$,
   $w$La **Ceva nu e în regulă?**, apasă **Blochează** cu numele persoanei.$w$],
  [$w$În **Mesaje**, deschide conversația și apasă **Blochează**.$w$,
   $w$În **Inbox**, deschide conversația, deschide **Mai multe** și apasă **Blochează**.$w$]
]);

/* ---------- Help: how-to-forums-and-spaces ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-forums-and-spaces', 'en', 'body', array[
  [$w$1. Open **Forums** in the top bar and choose a forum.$w$,
   $w$1. Open **Together** in the top bar, then **Forums**, and choose a forum.$w$],
  [$w$1. Open **Forums**, then **Spaces** in the side column, and choose **Create a space**.$w$,
   $w$1. Open **Together**, then **Spaces**, and choose **Create a space**.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-forums-and-spaces', 'ro', 'body', array[
  [$w$1. Deschide **Forumuri** din bara de sus și alege un forum.$w$,
   $w$1. Deschide **Împreună** din bara de sus, apoi **Forumuri**, și alege un forum.$w$],
  [$w$1. Deschide **Forumuri**, apoi **Spații** din coloana laterală, și alege **Creează un spațiu**.$w$,
   $w$1. Deschide **Împreună**, apoi **Spații**, și alege **Creează un spațiu**.$w$]
]);

/* ---------- Help: how-to-follow-writers ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-follow-writers', 'en', 'body', array[
  [$w$New chapters show under the bell in the top bar.$w$,
   $w$New chapters show in the **Inbox**.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-follow-writers', 'ro', 'body', array[
  [$w$Capitolele noi apar la clopoțelul din bara de sus.$w$,
   $w$Capitolele noi apar în **Inbox**.$w$]
]);

/* ---------- Help: how-to-download-data ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-download-data', 'en', 'body', array[
  [$w$2. Press **Request data**. We tell you when the file is ready.$w$,
   $w$2. Press **Request data** and keep the tab open. A notification says when the file is ready.$w$],
  [$w$choose a story and press **Download Word file**, or pick another format.$w$,
   $w$choose a story, then **Word**, **PDF** or **Both**, and press **Get files**. Finished stories can also become an EPUB for e-readers.$w$],
  [$w$The download link works only while logged in and expires after a few days. Make a new copy any time.$w$,
   $w$The download link works for seven days, only while logged in. Make a new copy any time.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-download-data', 'ro', 'body', array[
  [$w$2. Apasă **Cere datele**. Îți spunem când e gata fișierul.$w$,
   $w$2. Apasă **Cere datele** și ține fila deschisă. O notificare îți spune când e gata fișierul.$w$],
  [$w$alege povestea și apasă **Descarcă fișierul Word** sau alege alt format.$w$,
   $w$alege povestea, apoi **Word**, **PDF** sau **Amândouă**, și apasă **Primește fișierele**. Poveștile încheiate pot deveni și EPUB pentru e-reader.$w$],
  [$w$Linkul de descărcare merge doar cât ești în cont și expiră după câteva zile. Fă oricând o copie nouă.$w$,
   $w$Linkul de descărcare merge șapte zile, doar cu contul conectat. Fă oricând o copie nouă.$w$]
]);

/* ---------- Help: how-to-report-something ---------- */

select pg_temp.correct_live_text('help_page', 'how-to-report-something', 'en', 'body', array[
  [$w$2. Under **What's wrong?**, pick$w$,
   $w$2. Under **Why?**, pick$w$],
  [$w$[My reports and decisions](/my-reports)$w$,
   $w$[Reports and decisions](/my-reports)$w$],
  [$w$If you or someone else is in danger right now, call 112.$w$,
   $w$In danger right now? Call the local emergency number. In the EU it is 112.$w$]
]);

select pg_temp.correct_live_text('help_page', 'how-to-report-something', 'ro', 'body', array[
  [$w$2. La **Ce nu e în regulă?**, alege$w$,
   $w$2. La **De ce?**, alege$w$],
  [$w$[Raportările și deciziile mele](/my-reports)$w$,
   $w$[Raportări și decizii](/my-reports)$w$],
  [$w$Dacă tu sau altcineva sunteți în pericol chiar acum, sună la 112.$w$,
   $w$Ești în pericol chiar acum? Sună la numărul local de urgență. În UE este 112.$w$]
]);

/* ---------- Help: reporting-and-safety ---------- */

select pg_temp.correct_live_text('help_page', 'reporting-and-safety', 'en', 'body', array[
  [$w$You can follow your reports in [My reports and decisions](/my-reports).$w$,
   $w$You can follow your reports in [Reports and decisions](/my-reports).$w$],
  [$w$If you or someone else is in danger right now, call 112.$w$,
   $w$If you or someone else is in danger right now, call the local emergency number. In the EU it is 112.$w$]
]);

select pg_temp.correct_live_text('help_page', 'reporting-and-safety', 'ro', 'body', array[
  [$w$Îți poți urmări raportările în [Raportările și deciziile mele](/my-reports).$w$,
   $w$Îți poți urmări raportările în [Raportări și decizii](/my-reports).$w$],
  [$w$Dacă tu sau altcineva sunteți în pericol chiar acum, sună la 112.$w$,
   $w$Dacă tu sau altcineva sunteți în pericol chiar acum, sunați la numărul local de urgență. În UE este 112.$w$]
]);

/* ---------- Question: Can I read without an account? ---------- */

select pg_temp.correct_live_text('question', 'read-without-account', 'en', 'answer', array[
  [$w$Yes. Any public chapter on {{productName}} opens without an account. A free account adds comments, follows and a library.$w$,
   $w$Yes, in part. Classics open in full. Other stories show the start of each chapter, and a free account opens the rest. It also adds comments, follows and a library.$w$]
]);

select pg_temp.correct_live_text('question', 'read-without-account', 'ro', 'answer', array[
  [$w$Da. Orice capitol public de pe {{productName}} se deschide fără cont. Un cont gratuit adaugă comentarii, urmăriri și o bibliotecă.$w$,
   $w$Da, în parte. Clasicii se deschid integral. Celelalte povești arată începutul fiecărui capitol, iar un cont gratuit deschide restul. Contul adaugă și comentarii, urmăriri și o bibliotecă.$w$]
]);

/* ---------- Question: Who can join? ---------- */
/* A parent's or guardian's yes never lets someone under the joining age in (Terms, section 2), so
 * the answer no longer sounds like it (LEGAL thread, 23 Dec 2026). */

select pg_temp.correct_live_text('question', 'who-can-join', 'en', 'answer', array[
  [$w$Below it, a parent or guardian agrees first.$w$,
   $w$Some younger members also need a parent or guardian to agree.$w$]
]);

select pg_temp.correct_live_text('question', 'who-can-join', 'ro', 'answer', array[
  [$w$Sub ea, un părinte sau tutore își dă acordul întâi.$w$,
   $w$Unii membri mai tineri au nevoie și de acordul unui părinte sau tutore.$w$]
]);

drop function pg_temp.correct_live_text(text, text, text, text, text[]);

/* ---------- New page: Join as a teenager ---------- */
/* Approved by Robert in both languages (22 Dec 2026, 23:45 UTC card "Yes, publish it"). The last
 * line needs the 18+ rule for Adult stories, which goes live in an earlier migration. The sentence
 * about a parent's own ID joins the page with version 1.1 of the Privacy notice. */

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

select pg_temp.add_help_page('join-as-a-teenager', 'en', $w$Join as a teenager$w$,
  $w$Start here$w$, true, $w$Members below their country’s age for consent need a parent or guardian to agree before they can post. The age is 16 in Romania. “Ages by country”, under the [Terms of use](/legal/terms), lists the others.

## Why the date of birth is asked

It decides which stories you see and which protections are on. No other member sees it. It must be true. If we doubt it, we ask for proof first. A false date closes the account.

## Ask a parent or guardian

1. Type their email address and press **Send the email**.
2. They open the link and answer.
3. After their yes, publishing, comments, posts and messages open.

Reading works while you wait. The account and its data are deleted if they say no or don’t answer within 14 days. A parent or guardian can take the yes back at any time, and the account then becomes read-only.

## The age check in the UK, Australia and Brazil

The law there asks for an age check. Didit estimates age from a selfie, and we never get the photo. Until the check passes, you can only read. Without a passed check or proof of age, the account is deleted after 14 days.

## When the check doesn’t match

We never close an account because of the selfie estimate alone. Press **Send proof** and send one document that shows the date of birth. Show the whole document, nothing covered. A person checks it, usually within 2 working days. The file is deleted after the decision, within 30 days at most.

## The date of birth is wrong

[Write to us](/contact). Members can’t change it themselves. We correct it once we’re satisfied the new date is right.

## Protections for under-18s

- Adults can never message anyone under 16.
- At 16 or 17, messages from adults stay off unless you turn them on.
- Stories rated above your age stay hidden.
- Only members of 18 and over can publish Adult stories.
$w$);

select pg_temp.add_help_page('join-as-a-teenager', 'ro', $w$Înscrie-te ca adolescent$w$,
  $w$Începe de aici$w$, true, $w$Membrii sub vârsta de consimțământ din țara lor au nevoie de acordul unui părinte sau tutore înainte să poată posta. În România vârsta este 16 ani. Lista „Vârste pe țări”, de sub [Termenii de utilizare](/legal/terms), le arată pe celelalte.

## De ce se cere data nașterii

Ea hotărăște ce povești vezi și ce protecții sunt pornite. Nu o vede niciun alt membru. Trebuie să fie adevărată. Dacă avem îndoieli, cerem întâi o dovadă. O dată falsă închide contul.

## Cere acordul unui părinte sau tutore

1. Scrie adresa lui de email și apasă **Trimite emailul**.
2. Părintele sau tutorele deschide linkul și răspunde.
3. După acordul lui, se deschid publicarea, comentariile, postările și mesajele.

Între timp poți citi. Contul și datele lui se șterg dacă răspunsul e nu sau dacă nu vine în 14 zile. Părintele sau tutorele își poate retrage acordul oricând, iar contul rămâne atunci doar pentru citit.

## Verificarea vârstei în Regatul Unit, Australia și Brazilia

Legea de acolo cere o verificare a vârstei. Didit estimează vârsta dintr-un selfie, iar noi nu primim niciodată fotografia. Până trece verificarea, poți doar să citești. Fără o verificare trecută sau o dovadă a vârstei, contul se șterge după 14 zile.

## Când verificarea nu se potrivește

Nu închidem niciodată un cont doar din cauza estimării după selfie. Apasă **Trimite dovada** și trimite un document care arată data nașterii. Arată tot documentul, fără nimic acoperit. O persoană îl verifică, de obicei în 2 zile lucrătoare. Fișierul se șterge după decizie, în cel mult 30 de zile.

## Data nașterii e greșită

[Scrie-ne](/contact). Membrii nu o pot schimba singuri. O corectăm după ce ne convingem că data nouă e cea reală.

## Protecții sub 18 ani

- Adulții nu pot trimite niciodată mesaje cuiva sub 16 ani.
- La 16 sau 17 ani, mesajele de la adulți rămân oprite până le pornești.
- Poveștile clasificate peste vârsta ta rămân ascunse.
- Doar membrii de la 18 ani în sus pot publica povești pentru adulți.
$w$);

drop function pg_temp.add_help_page(text, text, text, text, boolean, text);
