/*
 * Migration: Help pages and About us say the same in fewer words (COPY-HALF-8; Robert, 14 Dec 2026,
 * 09:09 to 09:12 UTC: "tighten half, if possible, of all the words ... no fluff ... leading with
 * the benefit", accessibility text kept clear, legal pages left out).
 *
 * Why: the last part of the copy halving. Website page text lives only in the CMS (CLAUDE.md
 * rule 4), so it changes here and not in the locale files. Help pages were already short,
 * step-by-step text, so this is a light tighten: lead sentences, repeats and "you can" go; every
 * button name in bold stays exactly as the interface says it. Pages with legal or safety weight
 * (Writers' rights, Reporting and safety, Ratings and labels, the rules walkthrough) and the FAQ
 * answers (already halved in LANDING-FIX-1a) are left as they are.
 * About us also drops a stale fact: "more than 1,000 classics in 13 languages" (thousands are
 * live now, in dozens of languages) and the possessive "your country's".
 * How: each change publishes (help pages) or rewrites (About us, as signup2 and faqlegal1 did) only
 * a seeded version that still holds the old words. Staff edits win: a version written by staff
 * (user_id not null) is left alone, and running the migration twice changes nothing.
 * Who reads the result: Help through website_content('help_page', ...), /about through the
 * landing page reads. Guarded by supabase/tests/database/538-copy-half-8-help-and-about.test.sql.
 */

/**
 * pg_temp.replace_live_words: publishes, from today, a new version of one live help page with one
 * exact passage of its body replaced (the same steps as in agefree1_no_fixed_age_no_card).
 * A temporary function, gone when the migration's session ends.
 * Inputs: the entry key, the language, the exact old words and the new words.
 * It publishes only when the live version is a seeded one (user_id null) and its body still holds
 * the old words; otherwise it does nothing. The new version keeps the live version's market.
 * Errors: none of its own; the cms_versions checks refuse content that breaks an entry's limits.
 */
create or replace function pg_temp.replace_live_words(wanted_key text, wanted_language text,
  old_words text, new_words text)
returns void
language sql
as $$
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  select live.content_kind, live.entry_key, live.market_code, live.language_code,
    -- Step 1: copy the live content and swap only the one passage in the body.
    jsonb_set(live.content, array['body'],
      to_jsonb(replace(live.content ->> 'body', old_words, new_words))),
    'published', public.romania_today(), clock_timestamp()
  from public.cms_live_versions('help_page') as live
  where live.entry_key = wanted_key
    and live.language_code = wanted_language
    -- Step 2: staff edits win; only a seeded version nobody has edited changes.
    and live.user_id is null
    -- Step 3: only while the old words are still there (running it twice changes nothing).
    and strpos(live.content ->> 'body', old_words) > 0;
$$;

/**
 * pg_temp.swap_about_words: replaces one exact piece of text in the seeded About us versions
 * (the same steps as in signup2_about_us_who_can_join and faqlegal1_faq_answers).
 * Inputs: the words as they are now and the new words; neither holds a quote mark or a backslash,
 * so the text form of the JSON holds them unchanged.
 * Errors: none of its own; a version with no match is left alone.
 */
create or replace function pg_temp.swap_about_words(seeded_words text, new_words text)
returns void
language sql
as $$
  update public.landing_page_versions about_version
  set content = replace(about_version.content::text, seeded_words, new_words)::jsonb,
      updated_at = now()
  from public.landing_pages about_page
  where about_page.id = about_version.page_id
    and about_page.slug = 'about'
    and about_version.user_id is null
    and strpos(about_version.content::text, seeded_words) > 0;
$$;


/* ---------- Help: getting-started ---------- */

select pg_temp.replace_live_words('getting-started', 'en',
  $w$Join with your email address and choose a username. You can add a pen name later if you'd rather not use your username on your stories.$w$,
  $w$Join with an email address and pick a username. Add a pen name later to show on stories instead.$w$);
select pg_temp.replace_live_words('getting-started', 'ro',
  $w$Înscrie-te cu adresa de email și alege un nume de utilizator. Poți adăuga mai târziu un pseudonim, dacă nu vrei să apară numele de utilizator pe poveștile tale.$w$,
  $w$Înscrie-te cu o adresă de email și alege un nume de utilizator. Mai târziu poți adăuga un pseudonim care să apară pe povești.$w$);
select pg_temp.replace_live_words('getting-started', 'en',
  $w$3. Write chapter one. Your draft saves as you type, and nobody sees it until you publish.$w$,
  $w$3. Write chapter one. The draft saves as you type and stays private until published.$w$);
select pg_temp.replace_live_words('getting-started', 'ro',
  $w$3. Scrie primul capitol. Ciorna se salvează pe măsură ce scrii și nimeni nu o vede până nu o publici.$w$,
  $w$3. Scrie primul capitol. Ciorna se salvează pe măsură ce scrii și rămâne privată până o publici.$w$);
select pg_temp.replace_live_words('getting-started', 'en',
  $w$Open [Discover](/discover) to find stories by category, by what's popular or by what's new. Follow a writer to hear when they publish a new chapter.$w$,
  $w$Find stories by category, popularity or date in [Discover](/discover). Follow a writer to hear about new chapters.$w$);
select pg_temp.replace_live_words('getting-started', 'ro',
  $w$Deschide [Descoperă](/discover) ca să găsești povești după categorie, după ce e popular sau după ce e nou. Urmărește un scriitor ca să afli când publică un capitol nou.$w$,
  $w$În [Descoperă](/discover) găsești povești după categorie, popularitate sau dată. Urmărește un scriitor ca să afli de capitolele noi.$w$);

/* ---------- Help: how-to-block-someone ---------- */

select pg_temp.replace_live_words('how-to-block-someone', 'en',
  $w$If someone is breaking the rules, [report them](/help/how-to-report-something) too, so a moderator can act.$w$,
  $w$Someone breaking the rules? [Report them](/help/how-to-report-something) too, so a moderator can act.$w$);
select pg_temp.replace_live_words('how-to-block-someone', 'ro',
  $w$Dacă cineva încalcă regulile, [raportează-l](/help/how-to-report-something) și pe el, ca un moderator să poată interveni.$w$,
  $w$Cineva încalcă regulile? [Raportează-l](/help/how-to-report-something) și pe el, ca un moderator să intervină.$w$);

/* ---------- Help: how-to-class-space ---------- */

select pg_temp.replace_live_words('how-to-class-space', 'en',
  $w$A class space is a private space for one school class. Nothing in it shows on the public site, and it never has ads or sponsors.$w$,
  $w$A private space for one school class. Nothing in it is public, and it has no ads or sponsors.$w$);
select pg_temp.replace_live_words('how-to-class-space', 'ro',
  $w$Un spațiu de clasă e un spațiu privat pentru o singură clasă. Nimic din el nu apare pe site-ul public și nu are niciodată reclame sau sponsori.$w$,
  $w$Un spațiu privat pentru o singură clasă. Nimic din el nu e public și nu are reclame sau sponsori.$w$);
select pg_temp.replace_live_words('how-to-class-space', 'en',
  $w$New here? The class code is also an invitation: make an account with it and you join the class as soon as the account is made.$w$,
  $w$New here? The class code is also an invitation: join with it and the class opens as soon as the account exists.$w$);
select pg_temp.replace_live_words('how-to-class-space', 'ro',
  $w$Ești nou aici? Codul clasei e și o invitație: fă-ți cont cu el și intri în clasă imediat ce e gata contul.$w$,
  $w$Ești nou aici? Codul clasei e și o invitație: înscrie-te cu el și intri în clasă imediat ce e gata contul.$w$);
select pg_temp.replace_live_words('how-to-class-space', 'en',
  $w$The teacher moderates the class space. The class can share stories, run a writing contest and get certificates.$w$,
  $w$The teacher moderates. The class shares stories, runs writing contests and gets certificates.$w$);
select pg_temp.replace_live_words('how-to-class-space', 'ro',
  $w$Profesorul moderează spațiul de clasă. Clasa poate împărtăși povești, poate organiza un concurs de scris și poate primi diplome.$w$,
  $w$Profesorul moderează. Clasa împărtășește povești, organizează concursuri de scris și primește diplome.$w$);

/* ---------- Help: how-to-comments-and-reactions ---------- */

select pg_temp.replace_live_words('how-to-comments-and-reactions', 'en',
  $w$To talk about one paragraph, choose **Comment on this paragraph** beside it. To answer someone, press **Reply** under their comment.$w$,
  $w$For one paragraph, use **Comment on this paragraph** beside it. To answer someone, press **Reply** under the comment.$w$);
select pg_temp.replace_live_words('how-to-comments-and-reactions', 'ro',
  $w$Ca să vorbești despre un singur paragraf, alege **Comentează acest paragraf** lângă el. Ca să-i răspunzi cuiva, apasă **Răspunde** sub comentariul lui.$w$,
  $w$Pentru un singur paragraf, alege **Comentează acest paragraf** lângă el. Ca să răspunzi cuiva, apasă **Răspunde** sub comentariu.$w$);

/* ---------- Help: how-to-covers-and-pictures ---------- */

select pg_temp.replace_live_words('how-to-covers-and-pictures', 'en',
  $w$- **Automatic cover**: made for you from the title. Nothing to do.$w$,
  $w$- **Automatic cover**: made from the title. Nothing to do.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'ro',
  $w$- **Coperta automată**: e făcută din titlu. Nu ai nimic de făcut.$w$,
  $w$- **Coperta automată**: făcută din titlu. Nimic de făcut.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'en',
  $w$A drawn cover needs no picture rights and shows straight away.$w$,
  $w$It needs no picture rights and shows at once.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'ro',
  $w$O copertă desenată nu are nevoie de drepturi pentru imagini și apare imediat.$w$,
  $w$Nu cere drepturi pentru imagini și apare imediat.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'en',
  $w$- **Canva**: in **Story settings**, connect your own Canva account and design a cover there. It comes back here when you press Return in Canva.$w$,
  $w$- **Canva**: in **Story settings**, connect a Canva account and design there. Press Return in Canva to bring the cover back.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'ro',
  $w$- **Canva**: din **Setările poveștii**, conectează-ți contul Canva și fă coperta acolo. Se întoarce aici când apeși Return în Canva.$w$,
  $w$- **Canva**: din **Setările poveștii**, conectează un cont Canva și fă coperta acolo. Apasă Return în Canva ca s-o aduci înapoi.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'en',
  $w$You can change the cover at any time in **Story settings**.$w$,
  $w$Change the cover any time in **Story settings**.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'ro',
  $w$Poți schimba coperta oricând din **Setările poveștii**.$w$,
  $w$Schimbă coperta oricând din **Setările poveștii**.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'en',
  $w$3. Write its alt text: a short description for readers who can't see it. Alt text is required.$w$,
  $w$3. Write the alt text (required): a short description for readers who can't see it.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'ro',
  $w$3. Scrie-i textul alternativ: o descriere scurtă pentru cititorii care nu o pot vedea. Textul alternativ e obligatoriu.$w$,
  $w$3. Scrie textul alternativ (obligatoriu): o descriere scurtă pentru cititorii care nu o pot vedea.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'en',
  $w$- Pictures of places and things, drawings and designs are fine.$w$,
  $w$- Places, things, drawings and designs.$w$);
select pg_temp.replace_live_words('how-to-covers-and-pictures', 'ro',
  $w$- Imagini cu locuri și lucruri, desene și grafică.$w$,
  $w$- Locuri, lucruri, desene și grafică.$w$);

/* ---------- Help: how-to-delete-account ---------- */

select pg_temp.replace_live_words('how-to-delete-account', 'en',
  $w$You can delete the account in the app or on the website, at any time.$w$,
  $w$Delete the account any time, in the app or on the website.$w$);
select pg_temp.replace_live_words('how-to-delete-account', 'ro',
  $w$Poți șterge contul din aplicație sau de pe site, oricând.$w$,
  $w$Șterge contul oricând, din aplicație sau de pe site.$w$);
select pg_temp.replace_live_words('how-to-delete-account', 'en',
  $w$[Download data and stories](/help/how-to-download-data) first if you want to keep them.$w$,
  $w$To keep them, [download data and stories](/help/how-to-download-data) first.$w$);
select pg_temp.replace_live_words('how-to-delete-account', 'ro',
  $w$[Descarcă datele și poveștile](/help/how-to-download-data) mai întâi, dacă vrei să le păstrezi.$w$,
  $w$Ca să le păstrezi, [descarcă datele și poveștile](/help/how-to-download-data) mai întâi.$w$);
select pg_temp.replace_live_words('how-to-delete-account', 'en',
  $w$3. **Log in again to confirm**, so nobody else can do it on a device you left signed in.$w$,
  $w$3. **Log in again to confirm**, so nobody else can do it on a device left signed in.$w$);
select pg_temp.replace_live_words('how-to-delete-account', 'ro',
  $w$3. **Conectează-te din nou ca să confirmi**, ca nimeni altcineva să nu poată face asta pe un dispozitiv pe care ai rămas conectat.$w$,
  $w$3. **Conectează-te din nou ca să confirmi**, ca nimeni altcineva să nu poată face asta pe un dispozitiv rămas conectat.$w$);
select pg_temp.replace_live_words('how-to-delete-account', 'en',
  $w$Forum posts stay so conversations still make sense, shown under "Deleted user". Delete any post you want gone before you delete the account.$w$,
  $w$Forum posts stay under "Deleted user" so conversations still make sense. Delete any post first if it should go too.$w$);
select pg_temp.replace_live_words('how-to-delete-account', 'ro',
  $w$Postările din forumuri rămân, ca discuțiile să aibă sens, sub „Utilizator șters”. Șterge orice postare pe care nu vrei s-o lași înainte să ștergi contul.$w$,
  $w$Postările din forumuri rămân sub „Utilizator șters”, ca discuțiile să aibă sens. Șterge întâi orice postare care trebuie să dispară.$w$);

/* ---------- Help: how-to-download-data ---------- */

select pg_temp.replace_live_words('how-to-download-data', 'en',
  $w$You can take everything with you at any time.$w$,
  $w$Take everything with you, any time.$w$);
select pg_temp.replace_live_words('how-to-download-data', 'ro',
  $w$Poți lua totul cu tine oricând.$w$,
  $w$Ia totul cu tine, oricând.$w$);
select pg_temp.replace_live_words('how-to-download-data', 'en',
  $w$The download link works only while you're logged in, and stops working after a few days. Make a new copy whenever you need one.$w$,
  $w$The download link works only while logged in and expires after a few days. Make a new copy any time.$w$);
select pg_temp.replace_live_words('how-to-download-data', 'ro',
  $w$Linkul de descărcare merge doar cât timp ești în cont și nu mai merge după câteva zile. Fă o copie nouă oricând ai nevoie.$w$,
  $w$Linkul de descărcare merge doar cât ești în cont și expiră după câteva zile. Fă oricând o copie nouă.$w$);

/* ---------- Help: how-to-follow-writers ---------- */

select pg_temp.replace_live_words('how-to-follow-writers', 'en',
  $w$Follow a writer or a story to hear when something new comes out.$w$,
  $w$Follow a writer or a story to hear about new chapters.$w$);
select pg_temp.replace_live_words('how-to-follow-writers', 'ro',
  $w$Urmărește un scriitor sau o poveste ca să afli când apare ceva nou.$w$,
  $w$Urmărește un scriitor sau o poveste ca să afli de capitolele noi.$w$);
select pg_temp.replace_live_words('how-to-follow-writers', 'en',
  $w$1. Open the writer's profile, from their name on a story or a comment.$w$,
  $w$1. Open the writer's profile from their name on a story or comment.$w$);
select pg_temp.replace_live_words('how-to-follow-writers', 'ro',
  $w$1. Deschide profilul scriitorului, de la numele lui de pe o poveste sau un comentariu.$w$,
  $w$1. Deschide profilul scriitorului din numele lui de pe o poveste sau un comentariu.$w$);
select pg_temp.replace_live_words('how-to-follow-writers', 'en',
  $w$3. You get a notification when they publish a new chapter. Press **Following** again to stop.$w$,
  $w$3. New chapters now send a notification. Press **Following** again to stop.$w$);
select pg_temp.replace_live_words('how-to-follow-writers', 'ro',
  $w$3. Primești o notificare când publică un capitol nou. Apasă din nou **Urmărești** ca să te oprești.$w$,
  $w$3. Capitolele noi îți trimit acum o notificare. Apasă din nou **Urmărești** ca să te oprești.$w$);
select pg_temp.replace_live_words('how-to-follow-writers', 'en',
  $w$2. Press **Follow story**. You hear about new chapters of that story only.$w$,
  $w$2. Press **Follow story** to hear about that story's new chapters only.$w$);
select pg_temp.replace_live_words('how-to-follow-writers', 'ro',
  $w$2. Apasă **Urmărește povestea**. Afli doar despre capitolele noi ale acelei povești.$w$,
  $w$2. Apasă **Urmărește povestea** ca să afli doar de capitolele ei noi.$w$);

/* ---------- Help: how-to-forums-and-spaces ---------- */

select pg_temp.replace_live_words('how-to-forums-and-spaces', 'en',
  $w$Forums are for talking about writing and reading. Spaces are smaller groups that members start themselves.$w$,
  $w$Forums are for talking about writing and reading. Spaces are smaller groups members start.$w$);
select pg_temp.replace_live_words('how-to-forums-and-spaces', 'ro',
  $w$Forumurile sunt pentru discuții despre scris și citit. Spațiile sunt grupuri mai mici, pornite chiar de membri.$w$,
  $w$Forumurile sunt pentru discuții despre scris și citit. Spațiile sunt grupuri mai mici, pornite de membri.$w$);
select pg_temp.replace_live_words('how-to-forums-and-spaces', 'en',
  $w$Open a space and press **Join space**. Some spaces let you in straight away; in others the owner approves new members.$w$,
  $w$Open a space and press **Join space**. Some let people in at once; in others the owner approves.$w$);
select pg_temp.replace_live_words('how-to-forums-and-spaces', 'ro',
  $w$Deschide un spațiu și apasă **Intră în spațiu**. Unele spații te primesc imediat; în altele, proprietarul aprobă membrii noi.$w$,
  $w$Deschide un spațiu și apasă **Intră în spațiu**. Unele primesc imediat; în altele aprobă proprietarul.$w$);
select pg_temp.replace_live_words('how-to-forums-and-spaces', 'en',
  $w$3. Press **Create space**. You become its owner and can choose moderators to help.$w$,
  $w$3. Press **Create space**. As owner, pick moderators to help.$w$);
select pg_temp.replace_live_words('how-to-forums-and-spaces', 'ro',
  $w$3. Apasă **Creează spațiul**. Devii proprietarul lui și poți alege moderatori care să te ajute.$w$,
  $w$3. Apasă **Creează spațiul**. Ca proprietar, alegi moderatori care să te ajute.$w$);

/* ---------- Help: how-to-messages ---------- */

select pg_temp.replace_live_words('how-to-messages', 'en',
  $w$Private messages are between two people. Moderators read them only when one of you reports a message.$w$,
  $w$Private messages are between two people. Moderators read them only when one of the two reports a message.$w$);
select pg_temp.replace_live_words('how-to-messages', 'ro',
  $w$Mesajele private sunt între două persoane. Moderatorii le citesc doar când unul dintre voi raportează un mesaj.$w$,
  $w$Mesajele private sunt între două persoane. Moderatorii le citesc doar dacă una dintre ele raportează un mesaj.$w$);
select pg_temp.replace_live_words('how-to-messages', 'en',
  $w$**Delete request** removes it without telling them; **No thanks** sends a short, kind reply for you.$w$,
  $w$**Delete request** removes it quietly; **No thanks** sends a short, kind reply.$w$);
select pg_temp.replace_live_words('how-to-messages', 'ro',
  $w$**Șterge cererea** o elimină fără să afle; **Nu, mulțumesc** îi trimite în numele tău un răspuns scurt și politicos.$w$,
  $w$**Șterge cererea** o elimină discret; **Nu, mulțumesc** trimite un răspuns scurt și politicos.$w$);

/* ---------- Help: how-to-reading-settings ---------- */

select pg_temp.replace_live_words('how-to-reading-settings', 'en',
  $w$Make chapters easier on the eyes. The choices follow you to every chapter and every device you log in on.$w$,
  $w$Make chapters easier on the eyes. The choices apply to every chapter, on every device.$w$);
select pg_temp.replace_live_words('how-to-reading-settings', 'ro',
  $w$Fă capitolele mai ușor de citit. Alegerile te urmează la fiecare capitol și pe fiecare dispozitiv pe care intri în cont.$w$,
  $w$Fă capitolele mai ușor de citit. Alegerile se aplică la fiecare capitol, pe fiecare dispozitiv.$w$);
select pg_temp.replace_live_words('how-to-reading-settings', 'en',
  $w$3. Change what you like. The chapter changes as you go, and the choices save on their own.$w$,
  $w$3. Change anything. The chapter updates at once, and the choices save on their own.$w$);
select pg_temp.replace_live_words('how-to-reading-settings', 'ro',
  $w$3. Schimbă ce vrei. Capitolul se schimbă pe loc, iar alegerile se salvează singure.$w$,
  $w$3. Schimbă orice. Capitolul se actualizează pe loc, iar alegerile se salvează singure.$w$);

/* ---------- Help: how-to-report-something ---------- */

select pg_temp.replace_live_words('how-to-report-something', 'en',
  $w$If something breaks the rules or the law, report it. A person on our moderation team reads every report.$w$,
  $w$Report anything that breaks the rules or the law. A person on the moderation team reads every report.$w$);
select pg_temp.replace_live_words('how-to-report-something', 'ro',
  $w$Dacă ceva încalcă regulile sau legea, raportează. Un om din echipa de moderare citește fiecare raportare.$w$,
  $w$Raportează orice încalcă regulile sau legea. Un om din echipa de moderare citește fiecare raportare.$w$);
select pg_temp.replace_live_words('how-to-report-something', 'en',
  $w$A moderator decides what happens and tells you. Follow every report in [My reports and decisions](/my-reports).$w$,
  $w$A moderator decides and tells you. Follow every report in [My reports and decisions](/my-reports).$w$);
select pg_temp.replace_live_words('how-to-report-something', 'ro',
  $w$Un moderator decide ce se întâmplă și îți spune. Îți urmărești raportările în [Raportările și deciziile mele](/my-reports).$w$,
  $w$Un moderator decide și îți spune. Urmărește raportările în [Raportările și deciziile mele](/my-reports).$w$);

/* ---------- Help: how-to-schedule-chapters ---------- */

select pg_temp.replace_live_words('how-to-schedule-chapters', 'en',
  $w$Write ahead and let chapters go live on their own, on the day and at the time you pick.$w$,
  $w$Write ahead and let chapters go live on their own, at a chosen day and time.$w$);
select pg_temp.replace_live_words('how-to-schedule-chapters', 'ro',
  $w$Scrie din timp și lasă capitolele să apară singure, în ziua și la ora pe care le alegi.$w$,
  $w$Scrie din timp și lasă capitolele să apară singure, în ziua și la ora alese.$w$);
select pg_temp.replace_live_words('how-to-schedule-chapters', 'en',
  $w$The chapter shows as **Scheduled** in **Manage chapters**, with the time it goes live. You can schedule up to a year ahead.$w$,
  $w$**Manage chapters** shows it as **Scheduled**, with the time it goes live. Schedule up to a year ahead.$w$);
select pg_temp.replace_live_words('how-to-schedule-chapters', 'ro',
  $w$Capitolul apare ca **Programat** în **Gestionează capitolele**, cu ora la care se publică. Poți programa cu cel mult un an înainte.$w$,
  $w$În **Gestionează capitolele** apare ca **Programat**, cu ora publicării. Programează cu cel mult un an înainte.$w$);
select pg_temp.replace_live_words('how-to-schedule-chapters', 'en',
  $w$Open the chapter again. Pick a new time and schedule it again, or press **Cancel schedule** to keep it as a draft.$w$,
  $w$Open the chapter, pick a new time and schedule again, or press **Cancel schedule** to keep it as a draft.$w$);
select pg_temp.replace_live_words('how-to-schedule-chapters', 'ro',
  $w$Deschide din nou capitolul. Alege altă oră și programează-l din nou, sau apasă **Anulează programarea** ca să rămână ciornă.$w$,
  $w$Deschide capitolul, alege altă oră și programează-l din nou, sau apasă **Anulează programarea** ca să rămână ciornă.$w$);

/* ---------- Help: how-to-start-a-story ---------- */

select pg_temp.replace_live_words('how-to-start-a-story', 'en',
  $w$A story starts as a private draft. Nobody sees it until a chapter is published.$w$,
  $w$A story starts as a private draft, hidden until a chapter is published.$w$);
select pg_temp.replace_live_words('how-to-start-a-story', 'ro',
  $w$O poveste începe ca ciornă privată. Nimeni nu o vede până nu publici un capitol.$w$,
  $w$O poveste începe ca ciornă privată, ascunsă până publici un capitol.$w$);
select pg_temp.replace_live_words('how-to-start-a-story', 'en',
  $w$Open the story's **Manage chapters** from [Write](/write) and choose **New chapter**. To publish a chapter later instead, see [Schedule chapters](/help/how-to-schedule-chapters).$w$,
  $w$From [Write](/write), open the story's **Manage chapters** and choose **New chapter**. To publish later, see [Schedule chapters](/help/how-to-schedule-chapters).$w$);
select pg_temp.replace_live_words('how-to-start-a-story', 'ro',
  $w$Deschide **Gestionează capitolele** pentru poveste, din [Scrie](/write), și alege **Capitol nou**. Ca să publici un capitol mai târziu, citește [Programează capitole](/help/how-to-schedule-chapters).$w$,
  $w$Din [Scrie](/write), deschide **Gestionează capitolele** pentru poveste și alege **Capitol nou**. Pentru publicare mai târziu, vezi [Programează capitole](/help/how-to-schedule-chapters).$w$);

/* ---------- Help: how-to-story-atlas ---------- */

select pg_temp.replace_live_words('how-to-story-atlas', 'en',
  $w$Everything in the plan is private until you turn an area on under **Readers**; an area you turn on shows with the story once it's published.$w$,
  $w$The plan stays private until an area is turned on under **Readers**; that area then shows with the published story.$w$);
select pg_temp.replace_live_words('how-to-story-atlas', 'ro',
  $w$Tot planul e privat până pornești o zonă la **Cititori**; o zonă pornită apare lângă poveste după ce o publici.$w$,
  $w$Planul rămâne privat până pornești o zonă la **Cititori**; zona pornită apare apoi lângă povestea publicată.$w$);

/* ---------- About us ---------- */

select pg_temp.swap_about_words(
  $w${{productName}} is a free website for stories, poems, plays and non-fiction. Writers share work chapter by chapter, readers follow along and talk about it, and teachers can open a private space for a class.$w$,
  $w${{productName}} is a free home for stories, poems, plays and non-fiction. Writers post chapter by chapter, readers follow and talk about it, and teachers open private class spaces.$w$);
select pg_temp.swap_about_words(
  $w${{productName}} este un site gratuit pentru povești, poezii, piese de teatru și non-ficțiune. Scriitorii publică pe capitole, cititorii îi urmăresc și discută, iar profesorii pot deschide un spațiu privat pentru o clasă.$w$,
  $w${{productName}} este un loc gratuit pentru povești, poezii, piese de teatru și non-ficțiune. Scriitorii publică pe capitole, cititorii îi urmăresc și discută, iar profesorii deschid spații private pentru clase.$w$);
select pg_temp.swap_about_words(
  $w$More than 1,000 public-domain classics in 13 languages, free to read beside new writing.$w$,
  $w$Thousands of public-domain classics in dozens of languages, free beside new writing.$w$);
select pg_temp.swap_about_words(
  $w$Peste 1.000 de clasici din domeniul public, în 13 limbi, de citit gratuit alături de scrieri noi.$w$,
  $w$Mii de clasici din domeniul public, în zeci de limbi, gratuit, alături de scrieri noi.$w$);
select pg_temp.swap_about_words(
  $w${{productName}} was founded by Robert and is made by a small, independent team, shaped by the people who use it. Ideas and feedback from members go straight into what gets built next.$w$,
  $w$Founded by Robert and made by a small, independent team. Members' ideas and feedback shape what gets built next.$w$);
select pg_temp.swap_about_words(
  $w${{productName}} a fost fondat de Robert și e făcut de o echipă mică și independentă, modelată de oamenii care îl folosesc. Ideile și părerile membrilor ajung direct în ce construim mai departe.$w$,
  $w$Fondat de Robert și făcut de o echipă mică și independentă. Ideile și părerile membrilor decid ce construim mai departe.$w$);
select pg_temp.swap_about_words(
  $w$Anyone old enough for the country they live in, without an invitation. The minimum age depends on the country (Ages by country, in the Terms), and below your country's age for consent a parent or guardian has to agree first.$w$,
  $w$Anyone old enough in their country, no invitation needed. The minimum age depends on the country (Ages by country, in the Terms); below the age of consent, a parent or guardian agrees first.$w$);
select pg_temp.swap_about_words(
  $w$Oricine are vârsta potrivită pentru țara în care locuiește, fără invitație. Vârsta minimă depinde de țară („Vârste pe țări”, în Termeni), iar sub vârsta de acord din țara ta trebuie să fie de acord întâi un părinte sau tutore.$w$,
  $w$Oricine are vârsta potrivită în țara sa, fără invitație. Vârsta minimă depinde de țară („Vârste pe țări”, în Termeni); sub vârsta de acord, întâi e de acord un părinte sau tutore.$w$);

drop function pg_temp.replace_live_words(text, text, text, text);
drop function pg_temp.swap_about_words(text, text);
