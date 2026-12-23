/*
 * Migration: Contact and company details 1.1, Privacy notice 1.2 and two answers on the Help page
 * "Writers' rights" (stories S1-E14-11, S1-E14-14 and S1-E14-15).
 *
 * Why, Contact 1.1: authorities may also write in Swedish, because the founder runs the site from
 * Sweden (DSA art. 11(3)). Members are still answered in Romanian and English.
 * Why, Privacy 1.2: the notice names a use before it starts (GDPR art. 13): the IP addresses kept
 * 12 months for the police when staff confirm a suspected sexual image of a child (S1-E10-23), the
 * time zone for quiet hours and reminders (S1-E7-04), proof of age when a member's date of birth is
 * wrong (S1-E2-28), the email before an account without an age check is deleted (S1-E2-31), and
 * published works, chapters and comments counted as totals (S1-E15-07). The English uses American
 * spelling. Robert approved the police and totals lines and Swedish on cards (23 Dec 2026, 06:41 to
 * 06:42 UTC) and leaves the other legal texts to the LEGAL thread (06:52 UTC).
 * Neither is an important change (is_material = false), so nobody accepts again.
 * Order: it goes live after the warning email (migration 20270205101342), because the notice
 * promises that email.
 * Why, Help: "Can I delete everything?" left out that forum posts stay under "Deleted account"
 * (S1-E14-14), and "What does publishing here let you do?" now says that nobody trains AI with the
 * work (S1-E14-15; Terms, section 4).
 *
 * How: steps 1 and 2 are the output of scripts/build-legal-migration.ts, from content/legal/ and
 * content/legal/ro/; brand values are {{tokens}} the Legal centre fills in from src/config/brand.ts.
 * Do not edit them by hand. Step 3 publishes one new version of the Help page in each language;
 * a version written by staff is left alone.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre and Help. Guarded by supabase/tests/database/615-legal-contact-1-1-privacy-1-2.test.sql.
 */

/* ---------- Step 1: Contact and company details 1.1, English and Romanian ---------- */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'en', $legal_text$Contact and company details$legal_text$,
  $legal_text$## In short

- Users: {{contactEmail}} or Contact us in Settings.
- Authorities: one contact point by email or through the report form.
- Terrorist content removal orders: through the report form; we act within one hour.
- Your data: {{privacyEmail}}.
- Anyone can report illegal content, with or without an account.

## 1. For users

**In short**

- Email {{contactEmail}} with a question, problem or complaint. A person answers within one month.
- Signed in? You can also use Contact us in Settings, Help or the footer.
- Languages: Romanian and English.

**Full text**

Everyone who uses {{productName}} can contact us here.

Questions, problems or complaints: email {{contactEmail}}. You don’t need an account.

Signed in? Use Contact us in Settings, Help or the footer. We email you to confirm we got the message, and give it a reference number. Keep the number in case you write again about the same thing.

A person answers. Our team reads and answers messages, not only an automatic system. We reply within one month, usually much sooner.

Reporting content? Use the Report button or the public report form, because these reach our moderators right away.

Languages: Romanian and English.

## 2. For authorities

**In short**

- Contact point for national authorities, the European Commission and the European Board for Digital Services: {{authoritiesEmail}}.
- Languages: Romanian, English and Swedish.

**Full text**

This is our single point of contact for authorities under the Digital Services Act (Regulation (EU) 2022/2065, article 11). It is for the authorities of EU countries (Member States), the European Commission and the European Board for Digital Services.

Email: {{authoritiesEmail}}. You can also use our report form and choose “I’m a competent authority”.

You can send two kinds of orders to the same address:

- orders to act against illegal content (article 9);
- orders to provide information (article 10).

We confirm receipt and tell you what we did and when.

Languages: Romanian, English and Swedish.

Who runs {{productName}}, and our postal address, are under “Who runs {{productName}}” on this page.

## 3. Terrorist content removal orders

**In short**

- Send removal orders through our report form. Choose “Removal order from an authority”.
- We act on a removal order within one hour of receiving it.
- Languages: Romanian, English and Swedish.

**Full text**

This is our contact point for removal orders under Regulation (EU) 2021/784, article 15. That Regulation is about addressing the dissemination of terrorist content online.

How to send an order: use our report form and choose “Removal order from an authority”. No account is needed. The form confirms receipt right away, with the time we received it. If the form is unavailable, email {{authoritiesEmail}}.

Within one hour. We remove the content within one hour of receiving a removal order, or we disable access to it in every EU country. Someone from our team is on call at all times to do this.

After removal, we keep the removed content and related data for six months, as the Regulation requires. We tell the person who posted it, unless you tell us not to.

Languages: Romanian, English and Swedish.

## 4. Your personal data

**In short**

- Anything about your data: {{privacyEmail}}.

**Full text**

Email {{privacyEmail}} about anything to do with your personal data. You can ask to see, download, correct or delete it.

You can also do most of this yourself in Settings, or use Contact us. We answer within one month.

At our size we don’t have to appoint a data protection officer. Questions about your data go to {{privacyEmail}}.

More in our Privacy notice.

## 5. Report illegal content

**In short**

- Anyone can report content through the public report form. You don’t need an account.

**Full text**

Use the public report form if you think content is illegal or breaks our rules. You don’t need an account. Signed in? Use the Report button next to the content.

For a report about illegal content, the form asks for:

- the exact link;
- why you think it’s illegal;
- your name and email;
- a statement that you’re reporting in good faith, which means you honestly believe the report is true.

You don’t need to give your name for reports about child sexual abuse.

We confirm we got your report. A person reads it and we tell you what we decided.

If someone is in danger right now, call your local emergency number first (112 in Romania and across the EU). The report form shows the emergency and helpline numbers for your country.

Sections 7, 8 and 9 of the Terms explain how we handle reports.

## 6. Who runs {{productName}}

**In short**

- {{operatorName}}, founder, as a private person.

**Full text**

- Run by: {{operatorName}}, founder, as a private person.
- Address: {{operatorAddress}}.
- Email: {{contactEmail}}, or Contact us.

No company runs {{productName}} today. If one takes over later, we will tell you before it does. Its name, registration number, address and VAT number will then be here.
$legal_text$,
  false, false, '2026-12-23T09:50:00Z'
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'ro', $legal_text$Contact și datele companiei$legal_text$,
  $legal_text$## Pe scurt

- Utilizatori: {{contactEmail}} sau Scrie-ne, din Setări.
- Autorități: un singur punct de contact, prin email sau prin formularul de raportare.
- Ordine de eliminare a conținutului terorist: prin formularul de raportare; acționăm în cel mult o oră.
- Datele tale: {{privacyEmail}}.
- Oricine poate raporta conținut ilegal, cu sau fără cont.

## 1. Pentru utilizatori

**Pe scurt**

- Scrie la {{contactEmail}} dacă ai o întrebare, o problemă sau o reclamație. Îți răspunde un om în cel mult o lună.
- Ești conectat? Poți folosi și Contactează-ne din Setări, din Ajutor sau din subsolul paginii.
- Limbi: română și engleză.

**Text complet**

Oricine folosește {{productName}} ne poate contacta aici.

Întrebări, probleme sau reclamații: scrie la {{contactEmail}}. Nu ai nevoie de cont.

Ești conectat? Folosește Contactează-ne din Setări, din Ajutor sau din subsolul paginii. Îți trimitem un email care confirmă că am primit mesajul și îi dăm un număr de referință. Păstrează numărul în caz că ne scrii din nou despre același lucru.

Răspunde un om. Echipa noastră citește mesajele și răspunde la ele, nu doar un sistem automat. Răspundem în cel mult o lună, de obicei mult mai repede.

Raportezi conținut? Folosește butonul Raportează sau formularul public de raportare, pentru că acestea ajung imediat la moderatorii noștri.

Limbi: română și engleză.

## 2. Pentru autorități

**Pe scurt**

- Punct de contact pentru autoritățile naționale, Comisia Europeană și Comitetul european pentru servicii digitale: {{authoritiesEmail}}.
- Limbi: română, engleză și suedeză.

**Text complet**

Acesta este punctul nostru unic de contact pentru autorități, conform Regulamentului privind serviciile digitale (Regulamentul (UE) 2022/2065, articolul 11). Este pentru autoritățile statelor membre ale UE, Comisia Europeană și Comitetul european pentru servicii digitale.

Email: {{authoritiesEmail}}. Poți folosi și formularul nostru de raportare, alegând „Sunt o autoritate competentă”.

La aceeași adresă puteți trimite două feluri de ordine:

- ordine de a acționa împotriva conținutului ilegal (articolul 9);
- ordine de a furniza informații (articolul 10).

Confirmăm primirea și vă spunem ce am făcut și când.

Limbi: română, engleză și suedeză.

Cine administrează {{productName}} și adresa noastră poștală sunt la „Cine administrează {{productName}}”, pe această pagină.

## 3. Ordine de eliminare a conținutului terorist

**Pe scurt**

- Trimiteți ordinele de eliminare prin formularul nostru de raportare. Alegeți „Ordin de eliminare de la o autoritate”.
- Acționăm în cel mult o oră de la primirea unui ordin de eliminare.
- Limbi: română, engleză și suedeză.

**Text complet**

Acesta este punctul nostru de contact pentru ordinele de eliminare conform Regulamentului (UE) 2021/784, articolul 15. Acel Regulament privește combaterea diseminării conținutului online cu caracter terorist.

Cum trimiteți un ordin: folosiți formularul nostru de raportare și alegeți „Ordin de eliminare de la o autoritate”. Nu aveți nevoie de cont. Formularul confirmă imediat primirea, cu ora la care l-am primit. Dacă formularul nu este disponibil, scrieți la {{authoritiesEmail}}.

În cel mult o oră. Eliminăm conținutul în cel mult o oră de la primirea unui ordin de eliminare sau blocăm accesul la el în toate țările UE. Cineva din echipa noastră este de serviciu în permanență ca să poată face asta.

După eliminare, păstrăm conținutul eliminat și datele legate de el timp de șase luni, cum cere Regulamentul. O anunțăm pe persoana care l-a publicat, cu excepția cazului în care ne cereți să nu o facem.

Limbi: română, engleză și suedeză.

## 4. Datele tale personale

**Pe scurt**

- Orice ține de datele tale: {{privacyEmail}}.

**Text complet**

Scrie la {{privacyEmail}} despre orice ține de datele tale personale. Poți cere să le vezi, să le descarci, să le corectezi sau să le ștergi.

Poți face și singur cele mai multe dintre acestea în Setări sau poți folosi Contactează-ne. Răspundem în cel mult o lună.

La mărimea noastră nu suntem obligați să numim un responsabil cu protecția datelor. Întrebările despre datele tale merg la {{privacyEmail}}.

Mai multe în Nota noastră de confidențialitate.

## 5. Raportează conținut ilegal

**Pe scurt**

- Oricine poate raporta conținut prin formularul public de raportare. Nu ai nevoie de cont.

**Text complet**

Folosește formularul public de raportare dacă crezi că un conținut este ilegal sau încalcă regulile noastre. Nu ai nevoie de cont. Ești conectat? Folosește butonul Raportează de lângă conținut.

Pentru un raport despre conținut ilegal, formularul cere:

- linkul exact;
- de ce crezi că este ilegal;
- numele și emailul tău;
- o declarație că raportezi cu bună-credință, adică tu chiar crezi că raportul este adevărat.

Nu trebuie să îți dai numele pentru rapoarte despre abuz sexual asupra copiilor.

Confirmăm că am primit raportul. Îl citește un om și îți spunem ce am decis.

Dacă cineva este în pericol chiar acum, sună mai întâi la numărul local de urgență (112 în România și în toată UE). Formularul de raportare arată numerele de urgență și liniile de sprijin pentru țara ta.

Secțiunile 7, 8 și 9 din Termeni explică cum tratăm rapoartele.

## 6. Cine administrează {{productName}}

**Pe scurt**

- {{operatorName}}, fondator, ca persoană fizică.

**Text complet**

- Administrat de: {{operatorName}}, fondator, ca persoană fizică.
- Adresa: {{operatorAddress}}.
- Email: {{contactEmail}} sau Contactează-ne.

Astăzi, {{productName}} nu este administrat de o companie. Dacă o companie îl preia mai târziu, îți spunem înainte. Numele, numărul de înregistrare, adresa și codul ei de TVA vor fi atunci aici.
$legal_text$,
  false, false, '2026-12-23T09:50:00Z'
from public.legal_documents where legal_documents.slug = 'contact';

/* ---------- Step 2: Privacy notice 1.2, English and Romanian ---------- */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'en', $legal_text$Privacy notice$legal_text$,
  $legal_text$## In short

- We collect as little as we can: your email, username, date of birth and what you choose to post.
- We use it to run your account, keep people safe and follow the law. We never use it to choose ads and we don’t track you.
- Below your country’s age for consent (16 in Romania), a parent or guardian also has to agree.
- A few companies help us, mostly in the EU. Each one is named here.
- You can see, download, correct and delete your data. You can also complain to IMY, the Swedish data protection authority, or the one where you live.

## 1. Who looks after your data

**In short**

- {{operatorName}}, the founder who runs {{productName}}, is responsible for your data.
- Questions about your data: {{privacyEmail}}.

**Full text**

{{productName}} is run by its founder, {{operatorName}}, as a private person. If a company takes over later, we will tell you before it does. Our postal address is on the Contact and company details page. We are the “controller” of your personal data. That means we decide how and why it is used, and we are responsible for looking after it.

How to reach us about your data: {{privacyEmail}}, or Contact us in Settings. You can write in Romanian or English.

At our size we don’t have to appoint a data protection officer. Questions about your data go to {{privacyEmail}}.

Class spaces. In a class space, the school is responsible for the information the teacher provides, such as class materials, grades and feedback. Students own their work, and we are responsible for everything else on {{productName}}.

This notice may change. If we make an important change, we tell you on {{productName}} before it applies. We keep every earlier version with its date. If you want to read one, ask us.

## 2. What we collect

**In short**

- Your email, password, date of birth, username and pen name, if you add one. We store your password in a form nobody can read.
- What you write, comment and send in messages, and the pictures you upload.
- In the UK, Australia and Brazil, the result of your Didit age check: passed or not. Never the photo.
- Your country, which we take from your connection when you create your account. If you joined up to 12 December 2026, you may have chosen it yourself, with your province or state. Section 3 says what we use it for.
- In Canada and the United States only: your province or state, if it has age rules of its own. We take it from your connection when you create your account.

**Full text**

We collect as little as we can. Here is everything.

What you give us:

- Your account: your email address, your password and your date of birth. We store the password in a scrambled form nobody can read, not even us. We never ask for your legal name.
- Pro, if you have it free: why you got it and the date it ends. The reason is either an invitation link or joining by 31 January 2027. Nobody else on {{productName}} sees it.
- Your profile: your username, and your pen name and bio if you add them. We keep the drawn avatar you build as a list of the choices you made. It is never a photo, and nothing is uploaded.
- Your settings: the interface language and how the site looks to you (theme, light or night, seasonal themes on or off). We also keep the categories and tags you like, and your county or region if you pick one.
- Your birthday month, if you add one: the month only, never the day or the year. Only you see it, and we use it only to wish you a happy birthday month. You can remove it in Settings at any time.
- What you make: stories, chapters, drafts, comments, forum posts, private messages, pictures and drawings. Also the ratings and labels you give your stories.
- What you do: likes, follows, your library and where you are in a story, and private downvotes (only our staff can see these). Reads are counted per day as totals, not as a list of who read what. There is one exception. In a class that uses points, we note which classmates’ chapters you opened, because you can give points only to a chapter you opened. Your teacher and classmates can’t see that note.
- When you contact us: support messages, reports you make, appeals and data requests.
- Teacher badge, if you ask for one: your school email address or the proof you send. We delete the proof once we’ve checked it.
- Proof of age, only if we ask you for it: a document such as a passport, ID card or birth certificate. A person on our team uses it to check your age and for nothing else. We delete it as soon as we decide, within 30 days at the latest. If you have no document, a parent or guardian can help. We then have their email address, their ID and your birth certificate.

What we get from others:

- Didit: the result of your age check, which is “13 or over”, “18 or over” or failed. We also get the date and how the check was done (selfie estimate or a check by a person). Didit never sends us the photo. Our server reads the estimated age once, to compare it with your date of birth, and never keeps it.
- Your parent or guardian, if you’re under your country’s age for consent: their email address and their answer. We also keep the date and the version of this notice they saw.
- Google, Microsoft or Discord, if you sign in with them: your email address. If you allow it, we also get your name (from Discord, your username). They don’t tell us your age.
- Your country: when you sign up, we read it from your internet connection and keep only the country code. In Canada and the United States we also read your province or state. We keep its code only if that place has age rules of its own.
- Your time zone, such as Europe/Stockholm: we read it from your device when you use {{productName}}. We keep only the latest one. No other member can see it, and our staff pages don’t show it.
- Your IP address (the number that identifies your internet connection): when you create an account, we keep the address in a scrambled form, for 30 days, for security. Supabase, which runs our sign-in, also keeps the full address of each sign-in until you sign out on that device. We don’t use the full address and we don’t show it to anyone, with one exception. If our staff confirm a suspected sexual image of a child, we keep the IP addresses we have for that account, for the police. If a banned account used the same scrambled address in the last 30 days, a moderator looks at the new account. We block nobody because of it, since schools and families share connections.
- How the app works for you: we keep a note each time the app asks our servers for something. It says what kind of request it was, whether it worked, its error code and how long it took. It also says which page you were on, the app version and, if you’re signed in, your account’s ID. It never says what you sent or what you saw. Only the owner and administrators can look, and we log each look at one person’s requests. We delete the notes after 30 days.
- Other people: reports about you or your content, and, in a class space, what your teacher adds.
- Authorities: orders and requests they send us.
- Our staff: short notes they leave on your account for each other. Examples are what you asked support or what a moderator checked. Notes hold facts and are never public. You can ask to see them.

Your user ID. Every account gets a random, permanent ID that links everything you make on {{productName}}. No other member ever sees it. Our staff can see it, so that they can find the right account. You’ll find it in your own data downloads.

What we never collect:

- your legal name;
- your exact location;
- your contacts;
- any selfie.

Certificates show your pen name or username. A teacher can print class certificates with real names. The teacher types those names in when printing, and we don’t keep them.

The only identity documents we ever hold are proof of age, sent to us for a check by a person. We delete them as soon as we decide (see “Proof of age” below).

What you must give us. To create an account we need your email address, a password or sign-in link and your date of birth. If you’re under your country’s age for consent, we also need your parent’s or guardian’s agreement. Without these we can’t open an account for you. Everything else is up to you.

Age check in the UK, Australia and Brazil. If you join from one of these countries, you also need a Didit age check.

## 3. Why we use it

**In short**

- To run your account and show your work to readers.
- To keep people safe, through age checks, parental consent and moderation, which can include checking pictures.
- We use your data to give you the service you signed up for, because the law requires it, or to keep {{productName}} safe. A few optional extras need your consent. Each use and its reason is listed below.

**Full text**

The law says we need a valid reason, called a “legal basis”, for each way we use your data. These are the reasons we use:

- Contract: we need the data to give you what you signed up for.
- Legal duty: a law tells us to use the data.
- Consent: you, or your parent or guardian, said yes.
- Legitimate interest: we have a good reason to use the data, and your rights don’t outweigh it. You can object.
- Vital interests: we need to protect someone’s life or safety.

Here is each use and its reason.

Running your account and showing your work. This covers:

- creating your account, and giving you free Pro if you have it;
- showing your stories, comments and posts to the readers your settings allow;
- messages, notifications, your library and your settings.

Legal basis: the contract between us. These are the things you signed up for when you accepted the Terms (GDPR art. 6(1)(b)). If you’re under your country’s age for consent, your parent or guardian must agree as well.

Your date of birth. We use it to apply the age rules on the right day. These rules decide which stories you can see and when the protections for under-18s apply. Where your country needs it, they also decide whether a parent or guardian has to agree. We ask for the whole date because a year alone can’t tell us the exact day you reach 13, 16 or 18.

Legal basis: the contract with you (GDPR art. 6(1)(b)) and our legal duties to protect minors (GDPR art. 6(1)(c); DSA art. 28).

Checking your age. The law requires a real age check in the UK, Australia and Brazil. If you join from one of these countries, Didit checks your age. We keep the result, how it was done and when. In other countries there is no selfie. We use the date of birth you give. If we have good reason to think it is false, we ask you for proof of age (Terms, section 2).

Legal basis: our legal duty in those countries. For the selfie estimate, it is your explicit consent on Didit’s screen (GDPR art. 9(2)(a)).

Proof of age. Sometimes we need to check your age by hand. For example, an age check may not match the date of birth you gave. Or we may have good reason to think a date of birth is false. We then open a support ticket and ask you for proof of age. Until we decide, you can only read.

We also ask for proof of age if you tell us that your date of birth is wrong, the date on your account says you are under 18 and the right date makes you older. While we check that, you can use your account as before.

You can send a passport, ID card or birth certificate. Any official document that shows your date of birth will do, because not everyone your age has an ID card. Send the whole document, with no parts covered or cut off, so we can tell it is real.

If you have no document, a parent or guardian can help. You give us their email address and we send them a private link. They send their own ID and your birth certificate. We use both only to confirm your age and that they are your parent or guardian. The deletion rules below apply to their files too.

A person on our team checks it. We look only at your date of birth and whether the document is genuine. We copy nothing else from it, and we use it only to confirm your age. We delete the file as soon as we decide, within 30 days at the latest. We keep only the result, the date and who decided.

If we correct your date of birth, we save the new date on your account. Our staff log keeps the old and the new date for 3 years.

Legal basis: our legal duty to protect minors (GDPR art. 6(1)(c); DSA art. 28) and the contract with you (GDPR art. 6(1)(b)).

Members who joined before 12 December 2026. The next time you sign in, we ask for your full date of birth. We also ask you to confirm your email address if you haven’t. We keep the year and the month next to the full date, because some of our age rules read only those.

Parent or guardian consent below your country’s age for consent. Asking for it, recording it and checking a parent’s request against it. Legal basis: the law requires us to get it and to be able to show we got it.

Suggesting writers to other readers. We show your username or pen name, avatar and published stories in lists such as New and rising writers and Writers to follow. We do this only while “Suggest me and my stories to other people” is on in Settings › Privacy. It starts on for adults and off for anyone under 18.

If you’re under your country’s age for consent, your parent or guardian must also say yes. This is separate from the consent for the account, and they can take it back at any time.

Legal basis: your consent and, below your country’s age for consent, your parent’s or guardian’s.

Keeping people safe. We read reports, moderate, warn, suspend, send statements of reasons and handle appeals. We also check pictures when they’re uploaded, while that check is on. Legal basis: our legal duties under EU platform law. It is also our legitimate interest in keeping {{productName}} safe, especially for young people.

Protecting someone in danger. If someone’s life or safety is at risk, we may share what’s needed with the police or emergency services. Legal basis: our legal duty to report threats to life or safety, and protecting someone’s vital interests.

IP addresses for the police. If our staff confirm a suspected sexual image of a child, we keep the IP addresses we have for that account, so that the police can find who used them. Legal basis: our legitimate interest in protecting children.

Accounts closed by a ban. We hide the account and everything in it from everyone except our staff. We keep it as evidence while the ban stands, even if you ask us to delete it. We also keep a scrambled form of the email address, so that it can’t be used to join again. If we lift the ban, we delete the scrambled address and you can delete the account. Legal basis: our legitimate interest in keeping banned people out and in showing why we closed the account.

Orders from authorities. Acting on removal orders and other orders, and keeping removed content as the law requires. Legal basis: legal obligation.

Security and stopping spam. Scrambled IP addresses, the IP address of each sign-in, sign-in limits and spam limits. Legal basis: our legitimate interest in keeping accounts and {{productName}} secure.

Keeping the app working. The record of the app’s requests (above), to find and fix faults and to trace a problem you tell us about. Legal basis: our legitimate interest in an app that works.

Your country. We don’t ask for it. We read it from your connection when you create your account, and we never read your exact location. It sets the ages that apply to you: the age to join, and the age below which a parent or guardian has to agree. We also use it to hide stories that aren’t available where you are. And we count reads, likes, comments and members by country, as totals.

Legal basis: our legal duty to apply the age rules where you live. For the other uses, it is our legitimate interest in respecting copyright and showing what is popular in each country.

Your province or state, in Canada and the United States only. Some provinces and states have age rules of their own (see “Ages by country”). When you create your account there, we read your province or state from your connection, so that the right ages apply. We never read your exact location. We keep it only if that place has its own age rules, and we use it for nothing else.

Sometimes we can’t tell which province or state you’re in. The strictest ages in that country then apply:

- in Canada, a parent or guardian has to agree if you’re under 14;
- in the United States, you can’t join if you’re under 14. A parent or guardian has to agree if you’re under 18.

If we got it wrong, write to us and we’ll correct it. Legal basis: our legitimate interest in following the age laws of the place where you live and protecting minors.

Answering you. We answer support requests and data requests. Legal basis for support: the contract between us (GDPR art. 6(1)(b)). Legal basis for data requests: our legal duty to answer requests about your data.

Teacher badges and certificates. Checking that you teach, and printing certificates with your pen name or username. Legal basis: your consent for the Teacher badge; the contract with you for certificates (GDPR art. 6(1)(b)).

Keeping forum posts after an account is deleted. So that conversations still make sense, posts stay under “Deleted account”. Legal basis: our legitimate interest in keeping discussions readable. You can ask us to remove personal information in them.

Keeping records in case of a dispute. Keeping reports and decisions for a limited time after they close. Legal basis: our legitimate interest in being able to show what happened if a decision is challenged.

Counting what works. We count these things as totals, without cookies and without tracking anyone:

- published works, chapters and comments;
- reads and finished chapters;
- sign-ups, active members and returning readers;
- minutes spent in the app and reading.

For this we keep one date per member: the last day you used the app. Each new day replaces the old one, so we never have a list of days or pages. We delete the date 35 days after your last visit.

We also count how many members each country has. We may show that total on our pages, only for countries with five members or more. The total includes members of every age and never shows anyone’s name or age.

Legal basis: our legitimate interest in knowing how {{productName}} is doing and showing it.

Deleting accounts nobody uses. We keep the last day you logged in or used the app, and each new day replaces the old one. While nobody uses an account, this is what happens:

- we email a reminder once a year, and every 3 months in the fifth year;
- after 5 years, we email you that the account closes in 30 days;
- on the day it closes, we email a link for downloading a copy of your data. The link works for 14 days after you log in;
- then we delete the account and everything in it, in the same way as when you delete it yourself.

To keep the account, log in and use the site at any time before then. Downloading the copy alone does not keep it. Legal basis: we keep personal data only as long as it is needed (GDPR art. 5(1)(e)).

The story archive. When we delete an unused account, we keep its stories, chapters and Story Atlas (not pictures) in a private archive for 5 more years. We do this so the writer can get them back. Nobody reads the archive, our team included. Nothing is archived when you delete your account yourself.

With the stories we keep what lets us recognize the writer: the year of birth, the pen name and the username. We also keep a scrambled form of the email address (a hash), never the address itself.

To get the stories back, open a new account with the same email address and confirm it. Then give the year of birth, plus the pen name, the username or a story’s title. Three wrong tries lock the form for a day.

We delete the archive after 5 years. We delete it earlier if the stories are brought back, if you ask us to, or if {{productName}} closes. Legal basis for the archive: our legitimate interest, and the writer’s, in not losing their work (GDPR art. 6(1)(f)). You can object at any time.

Suggestions from reading. When you finish a story, it can count toward “Stories like this”. This list shows stories that at least 5 of the same readers finished. It uses totals with no names. Discover also shows “Because you read”, based on the stories you finished. This is on for adults and off for anyone under 18. You can turn it off or on in Settings › Privacy. Legal basis: our legitimate interest. For members under 18, it is their own choice to turn it on.

Your time zone and your reading days. We use your time zone for quiet hours, reminders, the times in your emails and your reading chart. We use it for nothing else. If we don’t know it, we use the main time zone of your country. If you ask us to count your reading days, with or without a streak, we also keep the minutes you read each day, your daily goal and the time of your reminder. No other member can see them. Legal basis: the contract with you. For the quiet hours that protect members under 18, it is our legitimate interest in letting them rest at night.

Writing right now. Your avatar can appear in the “writing right now” row on the home page if:

- you’re 18 or over;
- your profile is open to everyone;
- you saved or published a chapter in the last 7 days.

Each face links to a profile. The row never shows what anyone is writing, and the number beside it is a total. When nobody has written, the row doesn’t show. People you’ve blocked never see you there. We never show anyone under 18.

It is on for adults. You can turn it off at any time in Settings › Privacy (“Show me in Writing right now”). We store nothing new for it apart from that choice. Legal basis: our legitimate interest in showing that real people write here. You can object by turning it off.

Passkeys. A passkey lets you sign in with your fingerprint, face or screen lock instead of a password. If you add one, we keep only its public key and a name for it. The public key is a code that lets us check it is you, and it can’t be used to sign in. The name lets you tell your passkeys apart. Your fingerprint, face or screen lock never leaves your device.

Sign-in links and codes. If you sign in with a link or a code, we email it to your account’s address through Brevo. It works once and expires after an hour.

Where we rely on legitimate interest, you can object, as explained in “Your rights”.

Withdrawing consent. We rely on your consent only for optional extras. You can withdraw it at any time by writing to {{privacyEmail}} or through Contact us. What we did before you withdrew stays lawful. To stop us using your data to run your account, delete your account.

Below your country’s age for consent. Where you live sets the age from which you can agree to your own data use. It is 16 in Romania. “Ages by country” lists the other countries. Below that age, a parent or guardian must agree too. We email them a link. Until they agree, you can only read. A parent or guardian can withdraw their consent at any time. You can then only read, and we tell you both what happens next.

Protections for under-18s. If you’re under 18, your settings start at the most private choices. Adults can never message anyone under 16. If you’re 16 or 17, messages from adults are off unless you turn them on, and only you can do that. Nothing on {{productName}} tells an adult how old you are. You get no marketing emails, and quiet hours apply to notifications.

Automatic decisions. We never let a computer alone make a decision about you that has legal or similarly serious effects. Some things are partly automatic, and a person is always available:

- The age check. Didit’s selfie estimate decides which age group you’re in. If the result is wrong, you can ask one of our staff to check your age. They may ask you for proof of age.

What we never do. We don’t sell your data. We don’t use it to choose ads, for anyone. We don’t build a profile of you to decide what you see.

## 4. Who else sees it

**In short**

- Didit, for the age check.
- The companies that host {{productName}} and send our emails, each under a contract with us. Most are in the EU.
- We don’t use your data to choose ads.

**Full text**

Other people on {{productName}}. The readers your settings and ratings allow see what you publish, under your pen name or username. The people you message see your messages. Space and class members see what you post in that space, and your teacher sees what you share with the class. If you’re an adult and haven’t turned it off, visitors can see that you’re writing right now (section 3). They never see what you write there.

Writers see their readers only as totals. Below five readers they see “fewer than 5”. Nobody else sees your email address, your age, your date of birth or your age check result.

Search engines and AI tools. Search engines and AI tools, such as AI search, can open two things, so that people can find them:

- the front pages of published stories (title, pen name, blurb and tags);
- the profiles of members 18 and over.

Those companies keep and use what they read under their own rules. They can’t open the text of your chapters, the profiles of members under 18, your messages or your reading lists. We never give your writing to anyone to train AI. Legal basis: our legitimate interest in helping readers find stories and writers (GDPR art. 6(1)(f)).

Our staff. Only staff who need your data for their job can see it. We log it when they open something sensitive, such as your full email address, a reported message, a held picture or your proof of age. They read private messages only when the messages are part of a report or the law requires it. When a person checks your age, that staff member sees your date of birth and any proof of age you send. Nobody else on our team does.

Companies that work for us. These companies handle data only on our instructions, under a contract that protects it (a data processing agreement):

- Didit (age check). Our contract is with Didit Identity, Inc., a company in the United States. The check itself runs in the EU (Ireland) and is stored there. Didit processes the selfie to check your age and keeps only what our contract with it allows. Didit also uses some data from the checks to prevent fraud, in a form that hides who you are. For that use, Didit is responsible, not us.
- Supabase (our database, sign-in and file storage), in the EU (Ireland).
- Cloudflare (hosting for the website, through Cloudflare Pages), a US company covered by the EU–US Data Privacy Framework.
- Brevo (sending our emails), in the EU.
- Google Workspace (our email inbox). Google gets the emails you send us. It is covered by the EU–US Data Privacy Framework.

- Cloudflare Workers AI (smart search). When you search, Cloudflare turns your search words into numbers. It does the same with the public titles, blurbs and tags of stories. This lets us find stories that mean the same thing, even when the words differ or are misspelt. Cloudflare does this only for us, keeps nothing and never trains on it. We never send chapter text, private messages or anything about you. Cloudflare is covered by the EU–US Data Privacy Framework.

Services you choose to use. When you sign in with Google, Microsoft or Discord, that company gets data under its own privacy rules. Nothing loads from them until you press their button.

Schools. If you’re in a class space, the school receives the information the teacher handles for the class, such as grades and feedback.

Your parent or guardian. If you’re under your country’s age for consent, they receive the consent request and can ask for your data on your behalf.

Authorities. We share data with authorities only when the law requires it, or when someone’s life or safety is at risk. They can be the police, prosecutors, courts, Post- och telestyrelsen (PTS), IMY or others.

Advisers. Our lawyers and accountants, when they need it to advise us, under a duty of confidentiality.

Data outside the EU. Most of your data stays in the EU. Cloudflare is covered by the EU–US Data Privacy Framework, a set of data protection rules US companies sign up to. We send data outside the EU only in two cases:

- the European Commission has decided the country protects data properly;
- the company has signed the Commission’s standard contract clauses, which are fixed rules for protecting data.

You can ask us for a copy of these safeguards at {{privacyEmail}}.

Age checks outside the EU. Didit is a company in the United States, but it runs the age check in the EU (Ireland). A few of Didit’s own suppliers, for example for email and error reports, are in the United States. Where they handle personal data, Didit uses the EU–US Data Privacy Framework or the Commission’s standard contract clauses.

Ads. We don’t use your data to choose ads, for anyone.

## 5. How long we keep it

**In short**

- Each kind of data has its own time limit, listed below. Reports are kept for 3 years after they close.
- When you delete your account, we delete your data and your stories, apart from what the law says we must keep. Your forum posts stay, shown as “Deleted account”.
- If nobody uses an account for 5 years, we email you and close it 30 days later. We delete it the same way 14 days after that. Its stories stay in a private archive for 5 more years.

**Full text**

We keep data only as long as we need it. Then our systems delete it automatically.

Your account

- Account and profile data: for as long as you have an account. When you delete your account, we switch it off right away and delete it for good after 14 days, unless you change your mind.
- An account closed by a ban, and the scrambled email address: while the ban stands.
- The record that you accepted the Terms and this notice, with the version and the date: we keep it after your account is deleted, as proof. We delete it once nobody can bring a legal claim about it.
- Your user ID is never given to anyone else, even after your account is deleted.
- Sign-ups that never finish: if you don’t confirm your email, we remind you after 7 days. After 30 days we delete the account and everything in it.
- In a country where the law asks for the age check, we delete the account and everything in it if no check passes within 14 days and you haven’t sent proof of age. If you have written something on {{productName}}, we email you first and wait at least 7 days after that email. In other countries, if we ask for proof of age because we think your date of birth is false, you can only read until we decide. We also delete the account and everything in it if a parent or guardian doesn’t agree within 14 days. If a parent or guardian says no, we delete it right away.
- The 14 days for the age check start when you join. They start again if you move to a country where the law asks for the check, or when we ask you for proof of age. If a parent or guardian is sending the proof, we wait until their link runs out.
- If you’re below the age to join in your country, we don’t keep anything you typed.

Age check

- Your result, its method and its date: for as long as you have an account.
- The temporary link between your account and your Didit session: deleted as soon as the result arrives.
- At Didit: we delete the check, with its photo, as soon as we have the result. Didit deletes anything left after 30 days at the latest.

Parent or guardian consent

- The consent record: for as long as the account exists. It says who agreed, when, which email it went to and which version of this notice they saw.

What you make

- Stories, chapters, comments and pictures: until you delete them, or until your account is deleted. Deleted items are removed from our systems within 30 days.
- Forum posts: they stay after your account is deleted, shown under “Deleted account”, until a moderator or the space removes them.
- Points in a class, and the note of which chapters you opened there: deleted 30 days after the class is archived, or when you leave the class.
- Private messages: deleted once both people have deleted the conversation.
- Copies in backups: overwritten within 30 days.

Safety

- Reports, including the name and email of the person who reported: 3 years after the report is closed, then deleted.
- Moderation decisions, statements of reasons and appeals: 3 years after the case closes, then deleted.
- Reported private messages, with up to 20 messages before each one: 3 years after we decide, then deleted.
- Content removed after an order to remove terrorist content: kept for 6 months, as the law requires, unless an authority asks for longer.
- Content under an open legal case: kept until the case ends.
- Evidence kept for the police in a child safety case: as long as the police or a court need it for the case. We then delete it.
- Notes our staff leave on your account: 3 years from when each note was written. We keep the record of what our staff did for the same time.
- A suspected sexual image of a child: we delete the image itself at once and never keep it. We keep the evidence for 5 years. The evidence is the case, the account, and when the image was uploaded and found. It also includes the file’s fingerprint (a SHA-256 hash, a code worked out from the file) and a moderator’s short description for the police. We keep it longer only if the police ask for it within that time. IP addresses have their own limit, under “Security” below.

Security

- The record of the app’s requests: 30 days.
- The full IP address Supabase keeps for a sign-in: until you sign out on that device. A suspected sexual image of a child is the exception (below).
- Scrambled IP addresses: deleted after 30 days. A suspected sexual image of a child is the exception (below).
- IP addresses kept for the police, when our staff confirm a suspected sexual image of a child: we keep these IP addresses, full and scrambled, for 12 months. We keep them longer only if the police ask for them within that time. Only staff who handle child safety can see them.
- The list of devices you’re signed in on: a device stays on it until you sign out there or sign out everywhere. The list goes when you delete your account.

Requests and support

- Your data download files: deleted 7 days after they’re ready.
- Records of data requests: 3 years after the request closes. They say what was asked, when, how we checked who asked, and what we sent. They don’t include the files.
- Support requests: 2 years after the request closes.

Optional extras

- Teacher badge proof: deleted as soon as we’ve checked it. We keep only how you asked, our decision, the date and who decided.
- Proof of age: deleted as soon as we’ve decided, within 30 days at the latest. We keep only the result, the date and who decided. If a parent or guardian helped, we delete their email address and the link within 30 days after the link is used or runs out.
- Your time zone: only the latest one, until your account is deleted.
- Your reading days: the minutes of each day are deleted after 14 days. If you turn the count off, we delete the minutes, the goal and the reminder time right away.
- Certificates: deleted when your account is deleted. The certificate’s code then shows “no longer available”.

Records the law makes us keep

- Invoices and accounting records, if sponsors or schools pay us: 7 years after the end of the year they belong to. Swedish bookkeeping law requires this.

## 6. Your rights

**In short**

- See your data and download a full copy from Settings. You can open it in other apps. You also get your stories as Word files.
- Correct it, delete it or object to how we use it.
- Complain to IMY, the Swedish data protection authority, or the one where you live.

**Full text**

You have these rights over your data. Using them is free.

- See your data and get a copy. In Settings you can download everything you’ve put on {{productName}}, plus your account data and your user ID. Other apps can read the file. You can also download your stories as Word files, one per story or all at once.
- Take your data elsewhere. The same download gives you your data in a form you can move to another service.
- Correct it. You can change most things yourself in Settings. For anything else, ask us.
- Delete it. You can delete your account and its data from Settings, on any device or on the website. You can also delete single stories, comments and posts at any time.
- Limit how we use it, for example while we check a complaint you’ve made.
- Object to how we use it, where we rely on our legitimate interest. We’ll stop, unless we have strong reasons the law accepts.
- Withdraw your consent at any time. See “Why we use it”.
- Ask for a person to look again at any decision made with an automatic tool.

How to ask. Use Settings, Contact us or {{privacyEmail}}. We answer within one month. If a request is complicated, we may need up to two more months. We’ll tell you within the first month.

If you ask from outside your account, we first check that you are who you say you are. We send a link to your account’s email address or ask you to sign in. We never send your data to any other address.

If you’re under your country’s age for consent. You can download your own data from your own account. A parent or guardian can also ask on your behalf; we check them against the consent record first.

Complaints. If you think we’ve got something wrong, tell us first if you can. You can always complain to Integritetsskyddsmyndigheten (IMY), the Swedish data protection authority (imy.se). You can also complain to the authority where you live or work, for example ANSPDCP in Romania (dataprotection.ro).

## 7. Cookies and storage

**In short**

- No tracking cookies.
- We store only what the app needs to work on your device, such as keeping you logged in. That’s why there’s no cookie banner.

**Full text**

We don’t use tracking cookies, and we don’t let anyone else track you through {{productName}}.

What we store on your device. Only what {{productName}} needs to work, because you asked to use it. None of it is a cookie. Your sign-in and the answers you give before opening some stories go to our servers with each request, so that we know what to show you. The rest stays on your device until you send it, or until we save it to your account:

- auth-session: keeps you signed in. Until you sign out.
- interface-language: the language you chose. Until you change it.
- theme-preference, theme-look-choice and theme-shown-look: light or night mode and the look you picked, so the page opens in it. Until you change them.
- high-contrast and less-motion: your display choices. Until you change them.
- tmc-reading-settings: your reading settings, such as text size and font. Until you change them.
- story-reading-language: the language edition you chose for a story. Until you clear your browser’s storage.
- remembered-… (one item for each kind of place): where you were in a story or its Story Atlas, so it opens there again. We keep at most 200 places of each kind. Until you clear your browser’s storage.
- recent-searches: your last searches, shown only to you. Until you clear them.
- story-list-sort: how you sorted a list of stories. Deleted when you close the tab.
- path-after-sign-up: the page to bring you back to after you sign up. Deleted once you’re back.
- visitor-said-adult: that you said you’re 18 or over before opening an 18+ story while signed out. Until you clear your browser’s storage.
- forum-thread-draft:… and writing-drafts: a forum thread or chapter you haven’t finished sending. Nothing is lost if the connection drops. Deleted once it reaches us.
- tmc-atlas-visits, atlas-storyline-view and atlas-tree-swipe-seen: which Story Atlas hints you’ve seen and the view you chose. Until you clear your browser’s storage.
- website-content:…: the last copy of a website page you opened, shown if the page can’t load. Until a newer copy replaces it.
- reader-counted-chapters, forum-counted-threads and tmc-atlas-visit-counted: that this visit already counted a chapter, a thread or a Story Atlas visit. This way we count nothing twice. Deleted when you close the tab.
- closed-notices: the notices you closed at the top of the page. Deleted when you close the tab.
- offer-banner-hidden: the offer you closed at the top of the page. Until you clear your browser’s storage.
- joinPrompt.visit and joinPrompt.notNow: whether we already asked you to join, and that you said “Not now”. This way we don’t ask you too often. The first is deleted when you close the tab. The second stays until you clear your browser’s storage.
- kept-sketch: what you wrote in the small editor on the home page, so it becomes a draft in your new account. Deleted when you sign up. We don’t use it after 30 days.
- reading-place-before-sign-in: where you were in a story before you signed in, so it lands in your library. Deleted once you sign in. We don’t use it after a day.
- social-sign-up-answers: your sign-up answers, including your date of birth, while you’re at Google, Microsoft or Discord. Deleted when you come back or close the tab.
- visitor-said-mature and visitor-said-historical: that you agreed to open a story with mature content or a historical document while signed out. Deleted when you close the tab.
- finish-account-shown-…: that we showed you the Finish account page in this visit. Deleted when you close the tab.
- recipe-ticks:… and cook-view:…: the ingredients you checked off in a recipe and the step you’re on. The check marks stay until you clear them. We forget the step after 12 hours.
- canva-trip: which story you’re designing a cover for, while you’re at Canva. Deleted when you close the tab.
- staleBuildReloadAt: when the page last reloaded to get a newer version of {{productName}}. Deleted when you close the tab.
- staff-…: how our staff arranged their own pages. Only staff have these.

What we don’t store. No advertising cookies, no analytics cookies and nothing that follows you across other websites. Our visitor counts are made without cookies.

Because everything we store is needed for {{productName}} to work, the law doesn’t require us to ask first. That’s why there’s no cookie banner.

Every new script or stored item is checked before it goes live, so this list stays true.
$legal_text$,
  false, false, '2026-12-23T09:50:00Z'
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'ro', $legal_text$Notă de confidențialitate$legal_text$,
  $legal_text$## Pe scurt

- Colectăm cât de puțin putem: emailul, numele de utilizator, data nașterii și ce alegi să publici.
- Le folosim ca să-ți administrăm contul, să-i ținem pe oameni în siguranță și să respectăm legea. Nu le folosim niciodată ca să alegem reclame și nu te urmărim.
- Sub vârsta de acord din țara ta (16 ani în România), e nevoie și de acordul unui părinte sau tutore.
- Câteva companii ne ajută, cele mai multe în UE. Fiecare este numită aici.
- Îți poți vedea, descărca, corecta și șterge datele. Poți face și o plângere la IMY, autoritatea suedeză pentru protecția datelor, sau la cea din țara ta.

## 1. Cine are grijă de datele tale

**Pe scurt**

- {{operatorName}}, fondatorul care administrează {{productName}}, răspunde pentru datele tale.
- Întrebări despre datele tale: {{privacyEmail}}.

**Text complet**

{{productName}} este administrat de fondatorul lui, {{operatorName}}, ca persoană fizică. Dacă o companie îl preia mai târziu, îți spunem înainte. Adresa noastră poștală este pe pagina Contact și datele companiei. Noi suntem „operatorul” datelor tale personale. Asta înseamnă că noi decidem cum și de ce sunt folosite și că răspundem de grija lor.

Cum ne contactezi despre datele tale: {{privacyEmail}} sau Contactează-ne din Setări. Poți scrie în română sau engleză.

La mărimea noastră nu suntem obligați să numim un responsabil cu protecția datelor. Întrebările despre datele tale merg la {{privacyEmail}}.

Spații de clasă. Într-un spațiu de clasă, școala răspunde pentru informațiile pe care le dă profesorul, cum ar fi materialele clasei, notele și observațiile. Elevii își dețin lucrările, iar noi răspundem pentru tot restul de pe {{productName}}.

Această notă se poate schimba. Dacă facem o schimbare importantă, îți spunem pe {{productName}} înainte să se aplice. Păstrăm fiecare versiune mai veche cu data ei. Dacă vrei să citești una, cere-ne-o.

## 2. Ce colectăm

**Pe scurt**

- Emailul, parola, data nașterii, numele de utilizator și pseudonimul, dacă adaugi unul. Îți păstrăm parola într-o formă pe care nu o poate citi nimeni.
- Ce scrii, comentezi și trimiți în mesaje și imaginile pe care le încarci.
- În Regatul Unit, Australia și Brazilia, rezultatul verificării vârstei la Didit: a trecut sau nu. Niciodată fotografia.
- Țara ta, pe care o luăm din conexiunea ta când îți creezi contul. Dacă te-ai înscris până la 12 decembrie 2026, e posibil să o fi ales chiar tu, împreună cu provincia sau statul. Secțiunea 3 spune la ce o folosim.
- Doar în Canada și Statele Unite: provincia sau statul tău, dacă are reguli de vârstă proprii. Luăm informația din conexiunea ta când îți creezi contul.

**Text complet**

Colectăm cât de puțin putem. Iată tot.

Ce ne dai tu:

- Contul tău: adresa de email, parola și data nașterii. Păstrăm parola într-o formă amestecată pe care nu o poate citi nimeni, nici măcar noi. Nu îți cerem niciodată numele legal.
- Pro, dacă îl ai gratuit: de ce l-ai primit și data la care se termină. Motivul este fie un link de invitație, fie înscrierea până pe 31 ianuarie 2027. Nimeni altcineva de pe {{productName}} nu îl vede.
- Profilul tău: numele de utilizator, plus pseudonimul și descrierea, dacă le adaugi. Păstrăm avatarul desenat pe care îl construiești ca listă a alegerilor tale. Nu este niciodată o fotografie și nu se încarcă nimic.
- Setările tale: limba interfeței și cum arată site-ul pentru tine (tema, luminos sau noapte, temele de sezon pornite sau oprite). Păstrăm și categoriile și etichetele care îți plac, plus județul sau regiunea, dacă alegi una.
- Luna ta de naștere, dacă o adaugi: doar luna, niciodată ziua sau anul. Doar tu o vezi și o folosim doar ca să-ți urăm „La mulți ani” în luna ta. O poți șterge oricând din Setări.
- Ce creezi: povești, capitole, ciorne, comentarii, postări pe forum, mesaje private, imagini și desene. Și clasificările și etichetele pe care le dai poveștilor tale.
- Ce faci: aprecieri, urmăriri, biblioteca ta și unde ai ajuns într-o poveste, plus voturile negative private (doar echipa noastră le poate vedea). Citirile sunt numărate pe zi, ca totaluri, nu ca o listă cu cine ce a citit. Există o singură excepție. Într-o clasă care folosește puncte, notăm ce capitole ale colegilor ai deschis, pentru că poți da puncte doar unui capitol pe care l-ai deschis. Profesorul și colegii nu văd această notă.
- Când ne contactezi: mesajele către suport, raportările pe care le faci, contestațiile și cererile despre date.
- Insigna de Profesor, dacă o ceri: adresa de email a școlii sau dovada pe care o trimiți. Ștergem dovada după ce am verificat-o.
- Dovada vârstei, doar dacă ți-o cerem: un document precum pașaportul, cartea de identitate sau certificatul de naștere. Un om din echipa noastră îl folosește ca să-ți verifice vârsta și pentru nimic altceva. Îl ștergem imediat ce decidem, în cel mult 30 de zile. Dacă nu ai niciun document, te poate ajuta un părinte sau tutore. Atunci avem adresa lui de email, actul lui de identitate și certificatul tău de naștere.

Ce primim de la alții:

- Didit: rezultatul verificării vârstei, adică „13 ani sau peste”, „18 ani sau peste” sau nereușită. Primim și data și felul în care s-a făcut verificarea (estimare din selfie sau verificare făcută de un om). Didit nu ne trimite niciodată fotografia. Serverul nostru citește vârsta estimată o singură dată, ca să o compare cu data nașterii, și nu o păstrează niciodată.
- Părintele sau tutorele tău, dacă ai sub vârsta de acord din țara ta: adresa lui de email și răspunsul lui. Păstrăm și data și versiunea acestei note pe care a văzut-o.
- Google, Microsoft sau Discord, dacă te conectezi cu ele: adresa ta de email. Dacă permiți, primim și numele tău (de la Discord, numele de utilizator). Ele nu ne spun vârsta ta.
- Țara ta: când te înscrii, o citim din conexiunea ta la internet și păstrăm doar codul țării. În Canada și Statele Unite citim și provincia sau statul. Îi păstrăm codul doar dacă locul acela are reguli de vârstă proprii.
- Fusul tău orar, de exemplu Europe/Stockholm: îl citim de pe dispozitivul tău când folosești {{productName}}. Îl păstrăm doar pe cel mai recent. Niciun alt membru nu îl poate vedea, iar paginile echipei noastre nu îl arată.
- Adresa ta IP (numărul care îți identifică conexiunea la internet): când îți creezi un cont, păstrăm adresa într-o formă amestecată, timp de 30 de zile, pentru siguranță. Supabase, care se ocupă de conectare, păstrează și adresa completă a fiecărei conectări, până te deconectezi de pe acel dispozitiv. Nu folosim adresa completă și nu o arătăm nimănui, cu o singură excepție. Dacă echipa noastră confirmă o imagine sexuală suspectă cu un copil, păstrăm pentru poliție adresele IP pe care le avem pentru acel cont. Dacă un cont interzis a folosit aceeași adresă amestecată în ultimele 30 de zile, un moderator se uită la contul nou. Nu blocăm pe nimeni din cauza asta, pentru că școlile și familiile folosesc aceeași conexiune.
- Cum funcționează aplicația pentru tine: păstrăm o notă de fiecare dată când aplicația cere ceva serverelor noastre. Ea spune ce fel de cerere a fost, dacă a mers, codul erorii și cât a durat. Spune și pe ce pagină erai, versiunea aplicației și, dacă ești conectat, ID-ul contului tău. Nu spune niciodată ce ai trimis sau ce ai văzut. Doar proprietarul și administratorii se pot uita, iar noi notăm fiecare privire la cererile unei persoane. Ștergem notele după 30 de zile.
- Alți oameni: raportări despre tine sau conținutul tău și, într-un spațiu de clasă, ce adaugă profesorul tău.
- Autorități: ordinele și cererile pe care ni le trimit.
- Echipa noastră: notițe scurte pe care membrii echipei le lasă unii altora pe contul tău. De exemplu, ce ai întrebat la asistență sau ce a verificat un moderator. Notițele conțin fapte și nu sunt niciodată publice. Poți cere să le vezi.

ID-ul tău de utilizator. Fiecare cont primește un ID aleatoriu și permanent care leagă tot ce creezi pe {{productName}}. Niciun alt membru nu îl vede vreodată. Echipa noastră îl poate vedea, ca să găsească contul potrivit. Îl găsești în propriile descărcări ale datelor tale.

Ce nu colectăm niciodată:

- numele tău legal;
- locul exact în care te afli;
- contactele tale;
- vreun selfie.

Certificatele arată pseudonimul sau numele tău de utilizator. Un profesor poate tipări certificate pentru clasă cu numele reale. Profesorul scrie acele nume în momentul tipăririi, iar noi nu le păstrăm.

Singurele acte de identitate pe care le păstrăm vreodată sunt dovezile vârstei, trimise pentru o verificare făcută de un om. Le ștergem imediat ce decidem (vezi „Dovada vârstei” mai jos).

Ce trebuie să ne dai. Ca să creăm un cont avem nevoie de adresa ta de email, o parolă sau un link de conectare și data nașterii. Dacă ai sub vârsta de acord din țara ta, avem nevoie și de acordul părintelui sau tutorelui tău. Fără acestea nu îți putem deschide un cont. Restul depinde de tine.

Verificarea vârstei în Regatul Unit, Australia și Brazilia. Dacă te înscrii din una dintre aceste țări, ai nevoie și de o verificare a vârstei cu Didit.

## 3. De ce le folosim

**Pe scurt**

- Ca să-ți administrăm contul și să-ți arătăm textele cititorilor.
- Ca să-i ținem pe oameni în siguranță, prin verificarea vârstei, acordul părinților și moderare, care poate include verificarea imaginilor.
- Îți folosim datele ca să-ți oferim serviciul pentru care te-ai înscris, pentru că legea o cere sau ca să ținem {{productName}} în siguranță. Câteva extra opționale au nevoie de acordul tău. Fiecare folosire și motivul ei sunt enumerate mai jos.

**Text complet**

Legea spune că avem nevoie de un motiv valabil, numit „temei legal”, pentru fiecare fel în care îți folosim datele. Acestea sunt motivele pe care le folosim:

- Contract: avem nevoie de date ca să-ți dăm lucrurile pentru care te-ai înscris.
- Obligație legală: o lege ne cere să folosim datele.
- Consimțământ: tu, sau părintele ori tutorele tău, ai spus da.
- Interes legitim: avem un motiv bun să folosim datele, iar drepturile tale nu cântăresc mai mult. Te poți opune.
- Interese vitale: trebuie să protejăm viața sau siguranța cuiva.

Iată fiecare folosire și motivul ei.

Administrarea contului și afișarea textelor tale. Asta înseamnă:

- crearea contului și Pro-ul gratuit, dacă îl ai;
- afișarea poveștilor, comentariilor și postărilor tale cititorilor pe care îi permit setările tale;
- mesajele, notificările, biblioteca și setările tale.

Temei legal: contractul dintre noi. Acestea sunt lucrurile pentru care te-ai înscris când ai acceptat Termenii (art. 6 alin. (1) lit. (b) din GDPR). Dacă ai sub vârsta de acord din țara ta, trebuie să fie de acord și părintele sau tutorele tău.

Data nașterii. O folosim ca să aplicăm regulile de vârstă în ziua potrivită. Aceste reguli hotărăsc ce povești poți vedea și când se aplică protecțiile pentru cei sub 18 ani. Acolo unde țara ta o cere, hotărăsc și dacă trebuie să fie de acord un părinte sau tutore. Îți cerem data completă pentru că doar anul nu ne poate spune ziua exactă în care împlinești 13, 16 sau 18 ani.

Temei legal: contractul cu tine (art. 6 alin. (1) lit. (b) din GDPR) și obligațiile noastre legale de a-i proteja pe minori (art. 6 alin. (1) lit. (c) din GDPR; art. 28 din DSA).

Verificarea vârstei. Legea cere o verificare reală a vârstei în Regatul Unit, Australia și Brazilia. Dacă te înscrii din una dintre aceste țări, Didit îți verifică vârsta. Noi păstrăm rezultatul, cum s-a făcut și când. În alte țări nu există selfie. Folosim data nașterii pe care o dai. Dacă avem motive serioase să credem că e falsă, îți cerem o dovadă a vârstei (Termenii, secțiunea 2).

Temei legal: obligația noastră legală în acele țări. Pentru estimarea din selfie, este acordul tău explicit pe ecranul Didit (art. 9 alin. (2) lit. (a) din GDPR).

Dovada vârstei. Uneori trebuie să-ți verificăm vârsta de mână. De exemplu, o verificare a vârstei poate să nu se potrivească cu data nașterii pe care ai dat-o. Sau putem avea motive serioase să credem că o dată a nașterii e falsă. Atunci deschidem un tichet de asistență și îți cerem o dovadă a vârstei. Până decidem, poți doar să citești.

Îți cerem o dovadă a vârstei și dacă ne spui că data nașterii e greșită, data din cont arată că ai sub 18 ani și data corectă te face mai mare. Cât timp verificăm asta, îți poți folosi contul ca înainte.

Poți trimite pașaportul, cartea de identitate sau certificatul de naștere. Merge orice document oficial care arată data nașterii, pentru că nu toată lumea de vârsta ta are carte de identitate. Trimite documentul întreg, fără părți acoperite sau tăiate, ca să putem vedea că e autentic.

Dacă nu ai niciun document, te poate ajuta un părinte sau tutore. Ne dai adresa lui de email și îi trimitem un link privat. El trimite actul lui de identitate și certificatul tău de naștere. Le folosim doar ca să-ți confirmăm vârsta și că e părintele sau tutorele tău. Regulile de ștergere de mai jos se aplică și fișierelor lui.

Un om din echipa noastră îl verifică. Ne uităm doar la data nașterii și la autenticitatea documentului. Nu copiem nimic altceva din el și îl folosim doar ca să-ți confirmăm vârsta. Ștergem fișierul imediat ce decidem, în cel mult 30 de zile. Păstrăm doar rezultatul, data și cine a decis.

Dacă îți corectăm data nașterii, salvăm data nouă în contul tău. Evidența echipei noastre păstrează data veche și data nouă timp de 3 ani.

Temei legal: obligația noastră legală de a-i proteja pe minori (art. 6 alin. (1) lit. (c) din GDPR; art. 28 din DSA) și contractul cu tine (art. 6 alin. (1) lit. (b) din GDPR).

Membrii înscriși înainte de 12 decembrie 2026. Data viitoare când te conectezi, îți cerem data completă a nașterii. Îți cerem și să-ți confirmi adresa de email, dacă nu ai făcut-o. Păstrăm anul și luna alături de data completă, pentru că unele dintre regulile noastre de vârstă le citesc doar pe acestea.

Acordul părintelui sau tutorelui sub vârsta de acord din țara ta. Cererea lui, înregistrarea lui și verificarea cererii unui părinte față de el. Temei legal: legea ne obligă să-l obținem și să putem arăta că l-am obținut.

Recomandarea scriitorilor altor cititori. Îți arătăm numele de utilizator sau pseudonimul, avatarul și poveștile publicate în liste precum Scriitori noi în ascensiune și Scriitori de urmărit. Facem asta doar cât timp opțiunea „Recomandă-mă pe mine și poveștile mele altor oameni” e pornită în Setări › Confidențialitate. E pornită pentru adulți și oprită pentru cei sub 18 ani.

Dacă ai sub vârsta de acord din țara ta, trebuie să spună da și părintele sau tutorele tău. Acest acord e separat de cel pentru cont și poate fi retras oricând.

Temei legal: consimțământul tău și, sub vârsta de acord din țara ta, al părintelui sau tutorelui tău.

Siguranța oamenilor. Citim raportări, moderăm, avertizăm, suspendăm, trimitem expuneri ale motivelor și ne ocupăm de contestații. Verificăm și imaginile la încărcare, cât timp această verificare e pornită. Temei legal: obligațiile noastre legale din legislația UE privind platformele. Este și interesul nostru legitim de a ține {{productName}} în siguranță, mai ales pentru tineri.

Protejarea cuiva aflat în pericol. Dacă viața sau siguranța cuiva este în pericol, putem împărtăși ce este necesar cu poliția sau serviciile de urgență. Temei legal: obligația noastră legală de a raporta amenințările la adresa vieții sau siguranței și protejarea intereselor vitale ale cuiva.

Adrese IP pentru poliție. Dacă echipa noastră confirmă o imagine sexuală suspectă cu un copil, păstrăm adresele IP pe care le avem pentru acel cont, ca poliția să poată afla cine le-a folosit. Temei legal: interesul nostru legitim de a proteja copiii.

Conturi închise printr-o interdicție. Ascundem contul și tot ce conține de toată lumea, în afară de echipa noastră. Îl păstrăm ca dovadă cât timp interdicția este în vigoare, chiar dacă ne ceri să îl ștergem. Păstrăm și o formă amestecată a adresei de email, ca să nu poată fi folosită pentru o nouă înscriere. Dacă ridicăm interdicția, ștergem adresa amestecată și îți poți șterge contul. Temei legal: interesul nostru legitim de a nu lăsa persoanele interzise să revină și de a putea arăta de ce am închis contul.

Ordine ale autorităților. Respectarea ordinelor de eliminare și a altor ordine și păstrarea conținutului eliminat cum cere legea. Temei legal: obligație legală.

Securitate și oprirea spamului. Adrese IP amestecate, adresa IP a fiecărei conectări, limite la conectare și limite pentru spam. Temei legal: interesul nostru legitim de a ține conturile și {{productName}} în siguranță.

Ca aplicația să funcționeze. Evidența cererilor aplicației (mai sus), ca să găsim și să reparăm defecte și să urmărim o problemă despre care ne spui. Temei legal: interesul nostru legitim de a avea o aplicație care funcționează.

Țara ta. Nu ți-o cerem. O citim din conexiunea ta când îți creezi contul și nu citim niciodată locul tău exact. Ea stabilește vârstele care ți se aplică: vârsta de înscriere și vârsta sub care trebuie să fie de acord un părinte sau tutore. O folosim și ca să ascundem poveștile care nu sunt disponibile acolo unde ești. Numărăm și citirile, aprecierile, comentariile și membrii pe țări, ca totaluri.

Temei legal: obligația noastră legală de a aplica regulile de vârstă de acolo unde locuiești. Pentru celelalte folosiri, este interesul nostru legitim de a respecta drepturile de autor și de a arăta ce e popular în fiecare țară.

Provincia sau statul tău, doar în Canada și Statele Unite. Unele provincii și state au reguli de vârstă proprii (vezi „Vârste pe țări”). Când îți creezi contul acolo, citim provincia sau statul din conexiunea ta, ca să se aplice vârstele potrivite. Nu citim niciodată locul tău exact. Păstrăm informația doar dacă locul acela are reguli de vârstă proprii și nu o folosim la nimic altceva.

Uneori nu ne dăm seama în ce provincie sau stat ești. Se aplică atunci cele mai stricte vârste din țara respectivă:

- în Canada, un părinte sau tutore trebuie să fie de acord dacă ai sub 14 ani;
- în Statele Unite, nu te poți înscrie dacă ai sub 14 ani. Un părinte sau tutore trebuie să fie de acord dacă ai sub 18 ani.

Dacă am greșit, scrie-ne și corectăm. Temei legal: interesul nostru legitim de a respecta legile privind vârsta din locul în care trăiești și de a-i proteja pe minori.

Răspunsurile către tine. Răspundem la cererile de suport și la cererile despre date. Temei legal pentru suport: contractul dintre noi (art. 6 alin. (1) lit. (b) din GDPR). Temei legal pentru cererile despre date: obligația noastră legală de a răspunde cererilor despre datele tale.

Insigne de Profesor și certificate. Verificarea faptului că predai și tipărirea certificatelor cu pseudonimul sau numele tău de utilizator. Temei legal: acordul tău pentru insigna de Profesor; contractul cu tine pentru certificate (art. 6 alin. (1) lit. (b) din GDPR).

Păstrarea postărilor de pe forum după ștergerea unui cont. Ca discuțiile să aibă în continuare sens, postările rămân sub „Cont șters”. Temei legal: interesul nostru legitim de a păstra discuțiile ușor de citit. Ne poți cere să scoatem informațiile personale din ele.

Păstrarea evidențelor în caz de dispută. Păstrarea raportărilor și deciziilor un timp limitat după închiderea lor. Temei legal: interesul nostru legitim de a putea arăta ce s-a întâmplat dacă o decizie este contestată.

Numărarea a ce funcționează. Numărăm aceste lucruri ca totaluri, fără cookie-uri și fără să urmărim pe nimeni:

- operele și capitolele publicate și comentariile;
- citirile și capitolele terminate;
- înscrierile, membrii activi și cititorii care revin;
- minutele petrecute în aplicație și citind.

Pentru asta păstrăm o singură dată pentru fiecare membru: ultima zi în care ai folosit aplicația. Fiecare zi nouă o înlocuiește pe cea veche, așa că nu avem niciodată o listă a zilelor sau a paginilor. Ștergem data la 35 de zile după ultima ta vizită.

Numărăm și câți membri are fiecare țară. Putem arăta acest total pe paginile noastre, doar pentru țările cu cel puțin cinci membri. Totalul include membri de toate vârstele și nu arată niciodată numele sau vârsta cuiva.

Temei legal: interesul nostru legitim de a ști cum merge {{productName}} și de a arăta asta.

Ștergerea conturilor pe care nu le folosește nimeni. Păstrăm ultima zi în care te-ai conectat sau ai folosit aplicația, iar fiecare zi nouă o înlocuiește pe cea veche. Cât timp nimeni nu folosește un cont, se întâmplă asta:

- îți trimitem un email de reamintire o dată pe an și la fiecare 3 luni în al cincilea an;
- după 5 ani, îți scriem că se închide contul în 30 de zile;
- în ziua în care se închide, îți trimitem un link pentru descărcarea unei copii a datelor. Linkul funcționează 14 zile după ce te conectezi;
- apoi ștergem contul și tot ce e în el, la fel ca atunci când îl ștergi tu.

Ca să păstrezi contul, conectează-te și folosește site-ul oricând până atunci. Doar descărcarea copiei nu îl păstrează. Temei legal: păstrăm datele personale doar cât e nevoie de ele (art. 5 alin. (1) lit. (e) din GDPR).

Arhiva de povești. Când ștergem un cont nefolosit, îi păstrăm poveștile, capitolele și Story Atlas (fără imagini) într-o arhivă privată încă 5 ani. Facem asta ca autorul să le poată primi înapoi. Nimeni nu citește arhiva, nici echipa noastră. Nimic nu se arhivează când îți ștergi singur contul.

Împreună cu poveștile păstrăm ce ne ajută să recunoaștem autorul: anul nașterii, pseudonimul și numele de utilizator. Păstrăm și o formă amestecată a adresei de email (un hash), niciodată adresa însăși.

Ca să primești poveștile înapoi, deschide un cont nou cu aceeași adresă de email și confirm-o. Apoi spune anul nașterii, plus pseudonimul, numele de utilizator sau titlul unei povești. Trei încercări greșite blochează formularul o zi.

Ștergem arhiva după 5 ani. O ștergem mai devreme dacă poveștile sunt aduse înapoi, dacă ne ceri asta sau dacă {{productName}} se închide. Temei legal pentru arhivă: interesul nostru legitim, și al autorului, de a nu-i pierde munca (art. 6 alin. (1) lit. (f) din GDPR). Te poți opune oricând.

Sugestii din lectură. Când termini o poveste, ea poate conta pentru „Povești asemănătoare”. Lista arată povești pe care le-au terminat cel puțin 5 dintre aceiași cititori. Folosește totaluri fără nume. Descoperă arată și „Pentru că ai citit”, pornind de la poveștile pe care le-ai terminat. Opțiunea este pornită pentru adulți și oprită pentru cei sub 18 ani. O poți opri sau porni din Setări › Confidențialitate. Temei legal: interesul nostru legitim. Pentru membrii sub 18 ani, este alegerea lor de a o porni.

Fusul tău orar și zilele tale de citit. Folosim fusul tău orar pentru orele de liniște, memento-uri, orele din emailurile tale și graficul tău de citit. Nu îl folosim pentru nimic altceva. Dacă nu îl știm, folosim fusul orar principal al țării tale. Dacă ne ceri să-ți numărăm zilele de citit, cu sau fără serie, păstrăm și minutele în care citești în fiecare zi, ținta ta zilnică și ora pentru memento. Niciun alt membru nu le poate vedea. Temei legal: contractul cu tine. Pentru orele de liniște care îi protejează pe membrii sub 18 ani, este interesul nostru legitim de a-i lăsa să se odihnească noaptea.

Scriu acum. Avatarul tău poate apărea în rândul „scriu acum” de pe prima pagină dacă:

- ai 18 ani sau mai mult;
- profilul tău e deschis tuturor;
- ai salvat sau ai publicat un capitol în ultimele 7 zile.

Fiecare față duce la un profil. Rândul nu arată niciodată ce scrie cineva, iar numărul de lângă el e un total. Când nu a scris nimeni, rândul nu apare. Oamenii pe care i-ai blocat nu te văd niciodată acolo. Nu arătăm niciodată pe cineva sub 18 ani.

E pornit pentru adulți. Îl poți opri oricând din Setări › Confidențialitate („Arată-mă în Scriu acum”). Nu păstrăm nimic nou pentru asta, în afară de această alegere. Temei legal: interesul nostru legitim de a arăta că aici scriu oameni reali. Te poți opune oprindu-l.

Chei de acces (passkeys). O cheie de acces îți permite să te conectezi cu amprenta, fața sau blocarea ecranului, în loc de parolă. Dacă adaugi una, păstrăm doar cheia ei publică și un nume pentru ea. Cheia publică este un cod cu care verificăm că ești tu și cu care nu se poate conecta nimeni. Numele te ajută să-ți deosebești cheile. Amprenta, fața sau blocarea ecranului nu părăsesc niciodată dispozitivul tău.

Linkuri și coduri de conectare. Dacă te conectezi cu un link sau un cod, ți-l trimitem prin email, prin Brevo, la adresa contului. Merge o singură dată și expiră după o oră.

Acolo unde ne bazăm pe interesul legitim, te poți opune, cum explicăm în „Drepturile tale”.

Retragerea acordului. Ne bazăm pe acordul tău doar pentru extra opționale. Îl poți retrage oricând scriind la {{privacyEmail}} sau prin Contactează-ne. Ce am făcut înainte să-l retragi rămâne legal. Ca să nu-ți mai folosim datele pentru administrarea contului, șterge-ți contul.

Sub vârsta de acord din țara ta. Locul în care trăiești stabilește vârsta de la care poți fi de acord singur cu folosirea datelor tale. Este 16 ani în România. „Vârste pe țări” arată celelalte țări. Sub această vârstă trebuie să fie de acord și un părinte sau tutore. Îi trimitem un link pe email. Până când este de acord, poți doar să citești. Un părinte sau tutore își poate retrage oricând acordul. Atunci poți doar să citești, iar noi vă spunem amândurora ce urmează.

Protecții pentru cei sub 18 ani. Dacă ai sub 18 ani, setările tale pornesc de la cele mai private alegeri. Adulții nu pot trimite niciodată mesaje cuiva sub 16 ani. Dacă ai 16 sau 17 ani, mesajele de la adulți sunt oprite dacă nu le pornești tu și doar tu poți face asta. Nimic de pe {{productName}} nu îi spune unui adult câți ani ai. Nu primești emailuri de marketing, iar notificările au ore de liniște.

Decizii automate. Nu lăsăm niciodată doar un calculator să ia o decizie despre tine care are efecte juridice sau la fel de serioase. Unele lucruri sunt parțial automate și un om este mereu disponibil:

- Verificarea vârstei. Estimarea din selfie a Didit decide în ce grupă de vârstă ești. Dacă rezultatul e greșit, poți cere ca un om din echipa noastră să-ți verifice vârsta. Îți poate cere o dovadă a vârstei.

Ce nu facem niciodată. Nu îți vindem datele. Nu le folosim ca să alegem reclame, pentru nimeni. Nu îți facem un profil ca să decidem ce vezi.

## 4. Cine le mai vede

**Pe scurt**

- Didit, pentru verificarea vârstei.
- Companiile care găzduiesc {{productName}} și ne trimit emailurile, fiecare cu un contract cu noi. Cele mai multe sunt în UE.
- Nu îți folosim datele ca să alegem reclame.

**Text complet**

Alți oameni de pe {{productName}}. Cititorii pe care îi permit setările și clasificările tale văd ce publici, sub pseudonimul sau numele tău de utilizator. Oamenii cărora le trimiți mesaje îți văd mesajele. Membrii spațiilor și ai claselor văd ce postezi în acel spațiu, iar profesorul tău vede ce împarți cu clasa. Dacă ești adult și nu ai oprit opțiunea, vizitatorii pot vedea că scrii acum (secțiunea 3). Nu văd niciodată acolo ce scrii.

Scriitorii își văd cititorii doar ca totaluri. Sub cinci cititori văd „mai puțin de 5”. Nimeni altcineva nu îți vede adresa de email, vârsta, data nașterii sau rezultatul verificării vârstei.

Motoare de căutare și instrumente de IA. Motoarele de căutare și instrumentele de IA, cum ar fi căutarea cu IA, pot deschide două lucruri, ca oamenii să le poată găsi:

- paginile de prezentare ale poveștilor publicate (titlul, pseudonimul, descrierea și etichetele);
- profilurile membrilor de 18 ani sau peste.

Aceste companii păstrează și folosesc ce citesc după propriile reguli. Textul capitolelor tale, profilurile membrilor sub 18 ani, mesajele și listele tale de lectură le rămân închise. Nu dăm nimănui textele tale pentru a antrena IA. Temei legal: interesul nostru legitim de a-i ajuta pe cititori să găsească povești și scriitori (art. 6 alin. (1) lit. (f) din GDPR).

Echipa noastră. Îți văd datele doar cei din echipă care au nevoie de ele pentru munca lor. Notăm când deschid ceva sensibil, cum ar fi adresa ta completă de email, un mesaj raportat, o imagine reținută sau dovada vârstei. Citesc mesajele private doar când mesajele fac parte dintr-o raportare sau când legea o cere. Când un om îți verifică vârsta, acea persoană din echipă îți vede data nașterii și dovada vârstei pe care o trimiți. Nimeni altcineva din echipă nu o vede.

Companiile care lucrează pentru noi. Aceste companii folosesc datele doar după instrucțiunile noastre, cu un contract care le protejează (un acord de prelucrare a datelor):

- Didit (verificarea vârstei). Contractul nostru este cu Didit Identity, Inc., o companie din Statele Unite. Verificarea se face în UE (Irlanda) și se păstrează acolo. Didit prelucrează selfie-ul ca să-ți verifice vârsta și păstrează doar ce îi permite contractul cu noi. Didit folosește și unele date din verificări ca să prevină frauda, într-o formă care ascunde cine ești. Pentru această folosire răspunde Didit, nu noi.
- Supabase (baza noastră de date, conectarea și stocarea fișierelor), în UE (Irlanda).
- Cloudflare (găzduirea site-ului, prin Cloudflare Pages), o companie americană acoperită de Cadrul UE-SUA privind protecția datelor (Data Privacy Framework).
- Brevo (trimiterea emailurilor noastre), în UE.
- Google Workspace (căsuța noastră de email). Google primește emailurile pe care ni le trimiți. Este acoperit de Cadrul UE–SUA privind protecția datelor.

- Cloudflare Workers AI (căutarea inteligentă). Când cauți, Cloudflare transformă cuvintele căutate în numere. Face la fel cu titlurile, descrierile și etichetele publice ale poveștilor. Așa găsim povești care înseamnă același lucru, chiar și când cuvintele diferă sau sunt scrise greșit. Cloudflare face asta doar pentru noi, nu păstrează nimic și nu se antrenează niciodată pe ele. Nu trimitem niciodată textul capitolelor, mesaje private sau ceva despre tine. Cloudflare este acoperită de Cadrul UE–SUA privind protecția datelor.

Servicii pe care alegi să le folosești. Când te conectezi cu Google, Microsoft sau Discord, acea companie primește date după propriile ei reguli de confidențialitate. Nimic nu se încarcă de la ele până nu apeși butonul lor.

Școli. Dacă ești într-un spațiu de clasă, școala primește informațiile de care se ocupă profesorul pentru clasă, cum ar fi notele și observațiile.

Părintele sau tutorele tău. Dacă ai sub vârsta de acord din țara ta, primește cererea de acord și poate cere datele tale în numele tău.

Autorități. Împărtășim date cu autoritățile doar când legea o cere sau când viața ori siguranța cuiva este în pericol. Ele pot fi poliția, procurorii, instanțele, Post- och telestyrelsen (PTS), IMY sau altele.

Consilieri. Avocații și contabilii noștri, când au nevoie ca să ne sfătuiască, cu obligația de a păstra confidențialitatea.

Date în afara UE. Cele mai multe date ale tale rămân în UE. Cloudflare este acoperită de Cadrul UE–SUA privind protecția datelor, un set de reguli la care aderă companiile americane. Trimitem date în afara UE doar în două cazuri:

- Comisia Europeană a decis că țara protejează datele cum trebuie;
- compania a semnat clauzele contractuale standard ale Comisiei, adică reguli fixe pentru protecția datelor.

Ne poți cere o copie a acestor garanții la {{privacyEmail}}.

Verificarea vârstei în afara UE. Didit este o companie din Statele Unite, dar face verificarea vârstei în UE (Irlanda). Câțiva dintre furnizorii lui Didit, de exemplu pentru email și rapoarte de erori, sunt în Statele Unite. Acolo unde aceștia prelucrează date personale, Didit folosește Cadrul UE–SUA privind protecția datelor sau clauzele contractuale standard ale Comisiei.

Reclame. Nu îți folosim datele ca să alegem reclame, pentru nimeni.

## 5. Cât timp le păstrăm

**Pe scurt**

- Fiecare fel de date are propria limită de timp, enumerată mai jos. Raportările sunt păstrate 3 ani după ce se închid.
- Când îți ștergi contul, îți ștergem datele și poveștile, în afară de ce legea spune că trebuie să păstrăm. Postările tale de pe forum rămân și apar ca „Cont șters”.
- Dacă nimeni nu folosește un cont timp de 5 ani, îți scriem și îl închidem după 30 de zile. Îl ștergem la fel după încă 14 zile. Poveștile lui rămân într-o arhivă privată încă 5 ani.

**Text complet**

Păstrăm datele doar cât timp avem nevoie de ele. Apoi sistemele noastre le șterg automat.

Contul tău

- Datele contului și ale profilului: cât timp ai un cont. Când îți ștergi contul, îl oprim imediat și îl ștergem definitiv după 14 zile, dacă nu te răzgândești.
- Un cont închis printr-o interdicție și adresa de email amestecată: cât timp interdicția este în vigoare.
- Dovada că ai acceptat Termenii și această notă, cu versiunea și data: o păstrăm după ștergerea contului, ca dovadă. O ștergem când nimeni nu mai poate face o cerere în justiție despre ea.
- ID-ul tău de utilizator nu este dat niciodată altcuiva, nici după ce contul tău este șters.
- Înscrieri care nu se termină: dacă nu îți confirmi emailul, îți amintim după 7 zile. După 30 de zile ștergem contul și tot ce conține.
- Într-o țară unde legea cere verificarea vârstei, ștergem contul și tot ce conține dacă nicio verificare nu trece în 14 zile și nu ai trimis o dovadă a vârstei. Dacă ai scris ceva pe {{productName}}, îți trimitem întâi un email și așteptăm cel puțin 7 zile după el. În alte țări, dacă îți cerem o dovadă a vârstei pentru că credem că data nașterii e falsă, poți doar să citești până luăm o decizie. Ștergem contul și tot ce conține și dacă un părinte ori tutore nu este de acord în 14 zile. Dacă un părinte sau tutore spune nu, îl ștergem imediat.
- Cele 14 zile pentru verificarea vârstei încep când te înscrii. Încep din nou dacă te muți într-o țară unde legea cere verificarea sau când îți cerem o dovadă a vârstei. Dacă un părinte sau tutore trimite dovada, așteptăm până expiră linkul lui.
- Dacă ești sub vârsta de înscriere din țara ta, nu păstrăm nimic din ce ai scris.

Verificarea vârstei

- Rezultatul, metoda și data: cât timp ai un cont.
- Legătura temporară dintre contul tău și sesiunea ta Didit: ștearsă imediat ce sosește rezultatul.
- La Didit: ștergem verificarea, cu fotografia, imediat ce primim rezultatul. Didit șterge orice a rămas după cel mult 30 de zile.

Acordul părintelui sau tutorelui

- Înregistrarea acordului: cât timp există contul. Ea spune cine a fost de acord, când, la ce email a fost trimis și ce versiune a acestei note a văzut.

Ce creezi

- Povești, capitole, comentarii și imagini: până le ștergi sau până îți este șters contul. Elementele șterse dispar din sistemele noastre în 30 de zile.
- Postări pe forum: rămân după ștergerea contului tău, sub „Cont șters”, până le scoate un moderator sau spațiul.
- Punctele dintr-o clasă și nota cu ce capitole ai deschis acolo: șterse la 30 de zile după arhivarea clasei sau când pleci din clasă.
- Mesaje private: șterse după ce ambele persoane au șters conversația.
- Copii în copiile de siguranță: suprascrise în 30 de zile.

Siguranță

- Raportările, inclusiv numele și emailul persoanei care a raportat: 3 ani după închiderea raportării, apoi șterse.
- Deciziile de moderare, motivările și contestațiile: 3 ani după închiderea cazului, apoi se șterg.
- Mesajele private raportate, cu cel mult 20 de mesaje dinaintea fiecăruia: 3 ani după ce luăm decizia, apoi se șterg.
- Conținutul eliminat după un ordin de eliminare a conținutului terorist: păstrat 6 luni, cum cere legea, dacă o autoritate nu cere mai mult.
- Conținutul dintr-un proces în desfășurare: păstrat până se termină procesul.
- Dovezile păstrate pentru poliție într-un caz de siguranță a unui copil: cât timp au nevoie de ele poliția sau o instanță pentru caz. Apoi le ștergem.
- Notițele echipei noastre pe contul tău: 3 ani de la scrierea fiecărei notițe. La fel de mult păstrăm și evidența a ceea ce a făcut echipa.
- O imagine sexuală suspectă cu un copil: ștergem imediat imaginea în sine și nu o păstrăm niciodată. Păstrăm dovezile 5 ani. Dovezile sunt cazul, contul și momentul în care imaginea a fost încărcată și găsită. Ele includ și amprenta fișierului (un hash SHA-256, adică un cod calculat din fișier) și o scurtă descriere a unui moderator pentru poliție. Le păstrăm mai mult doar dacă poliția ni le cere în acest timp. Adresele IP au propria limită, la „Securitate”, mai jos.

Securitate

- Evidența cererilor aplicației: 30 de zile.
- Adresa IP completă pe care Supabase o păstrează pentru o conectare: până te deconectezi de pe acel dispozitiv. Excepția este o imagine sexuală suspectă cu un copil (mai jos).
- Adresele IP amestecate: șterse după 30 de zile. Excepția este o imagine sexuală suspectă cu un copil (mai jos).
- Adresele IP păstrate pentru poliție, când echipa noastră confirmă o imagine sexuală suspectă cu un copil: păstrăm aceste adrese IP, complete și amestecate, timp de 12 luni. Le păstrăm mai mult doar dacă poliția ni le cere în acest timp. Le pot vedea doar cei din echipă care se ocupă de siguranța copiilor.
- Lista dispozitivelor pe care ești conectat: un dispozitiv rămâne pe ea până te deconectezi de pe el sau de peste tot. Lista dispare când îți ștergi contul.

Cereri și suport

- Fișierele cu descărcarea datelor tale: șterse la 7 zile după ce sunt gata.
- Evidența cererilor despre date: 3 ani după închiderea cererii. Ea spune ce s-a cerut, când, cum am verificat cine a cerut și ce am trimis. Nu include fișierele.
- Cererile de suport: 2 ani după închiderea cererii.

Extra, dacă vrei

- Dovada pentru insigna de Profesor: ștearsă imediat ce am verificat-o. Păstrăm doar cum ai cerut, decizia noastră, data și cine a decis.
- Dovada vârstei: ștearsă imediat ce am decis, în cel mult 30 de zile. Păstrăm doar rezultatul, data și cine a decis. Dacă te-a ajutat un părinte sau tutore, îi ștergem adresa de email și linkul în cel mult 30 de zile după ce linkul e folosit sau expiră.
- Fusul tău orar: doar cel mai recent, până când îți este șters contul.
- Zilele tale de citit: minutele fiecărei zile sunt șterse după 14 zile. Dacă oprești numărătoarea, ștergem imediat minutele, ținta și ora pentru memento.
- Certificatele: șterse când îți este șters contul. Codul certificatului arată atunci „nu mai este disponibil”.

Evidențe pe care legea ne obligă să le păstrăm

- Facturile și evidențele contabile, dacă ne plătesc sponsori sau școli: 7 ani de la sfârșitul anului de care țin. Legea suedeză a contabilității cere asta.

## 6. Drepturile tale

**Pe scurt**

- Îți vezi datele și descarci o copie completă din Setări. O poți deschide în alte aplicații. Primești și poveștile tale ca fișiere Word.
- Le corectezi, le ștergi sau te opui felului în care le folosim.
- Faci o plângere la IMY, autoritatea suedeză pentru protecția datelor, sau la cea din țara ta.

**Text complet**

Ai aceste drepturi asupra datelor tale. Folosirea lor este gratuită.

- Să-ți vezi datele și să primești o copie. În Setări poți descărca tot ce ai pus pe {{productName}}, plus datele contului și ID-ul tău de utilizator. Alte aplicații pot citi fișierul. Îți poți descărca și poveștile ca fișiere Word, câte una sau toate deodată.
- Să-ți iei datele în altă parte. Aceeași descărcare îți dă datele într-o formă pe care o poți muta la alt serviciu.
- Să le corectezi. Cele mai multe lucruri le poți schimba singur în Setări. Pentru orice altceva, întreabă-ne.
- Să le ștergi. Îți poți șterge contul și datele lui din Setări, de pe orice dispozitiv sau de pe site. Poți șterge oricând și povești, comentarii și postări una câte una.
- Să limitezi cum le folosim, de exemplu cât timp verificăm o plângere făcută de tine.
- Să te opui felului în care le folosim, acolo unde ne bazăm pe interesul nostru legitim. Ne oprim, dacă nu avem motive puternice pe care legea le acceptă.
- Să-ți retragi acordul oricând. Vezi „De ce le folosim”.
- Să ceri ca un om să se uite din nou la orice decizie luată cu un instrument automat.

Cum ceri. Folosește Setări, Contactează-ne sau {{privacyEmail}}. Răspundem în cel mult o lună. Dacă o cerere este complicată, s-ar putea să avem nevoie de încă până la două luni. Îți spunem în prima lună.

Dacă nu ceri din contul tău, verificăm mai întâi că ești cine spui că ești. Trimitem un link la adresa de email a contului tău sau îți cerem să te conectezi. Nu îți trimitem niciodată datele la altă adresă.

Dacă ai sub vârsta de acord din țara ta. Îți poți descărca singur datele din propriul cont. Un părinte sau tutore le poate cere și el în numele tău; îl verificăm mai întâi față de înregistrarea acordului.

Plângeri. Dacă crezi că am greșit ceva, spune-ne mai întâi nouă, dacă poți. Poți face oricând o plângere la Integritetsskyddsmyndigheten (IMY), autoritatea suedeză pentru protecția datelor (imy.se). Poți face o plângere și la autoritatea din țara în care locuiești ori lucrezi, de exemplu ANSPDCP în România (dataprotection.ro).

## 7. Cookie-uri și stocare

**Pe scurt**

- Fără cookie-uri de urmărire.
- Păstrăm pe dispozitivul tău doar ce îi trebuie aplicației ca să funcționeze, de exemplu ca să rămâi conectat. De aceea nu există un banner pentru cookie-uri.

**Text complet**

Nu folosim cookie-uri de urmărire și nu lăsăm pe nimeni altcineva să te urmărească prin {{productName}}.

Ce păstrăm pe dispozitivul tău. Doar ce îi trebuie {{productName}} ca să funcționeze, pentru că ai cerut să-l folosești. Nimic din acestea nu este un cookie. Conectarea ta și răspunsurile pe care le dai înainte să deschizi unele povești ajung la serverele noastre cu fiecare cerere, ca să știm ce să îți arătăm. Restul rămâne pe dispozitivul tău până ni-l trimiți sau până îl salvăm în contul tău:

- auth-session: te ține conectat. Până te deconectezi.
- interface-language: limba pe care ai ales-o. Până o schimbi.
- theme-preference, theme-look-choice și theme-shown-look: modul de zi sau de noapte și aspectul ales, ca pagina să se deschidă așa. Până le schimbi.
- high-contrast și less-motion: alegerile tale de afișare. Până le schimbi.
- tmc-reading-settings: setările tale de citire, cum ar fi mărimea și fontul textului. Până le schimbi.
- story-reading-language: ediția în altă limbă pe care ai ales-o pentru o poveste. Până golești memoria browserului.
- remembered-… (câte unul pentru fiecare fel de loc): unde ai rămas într-o poveste sau în Story Atlas, ca să se deschidă tot acolo. Păstrăm cel mult 200 de locuri de fiecare fel. Până golești memoria browserului.
- recent-searches: ultimele tale căutări, arătate doar ție. Până le ștergi.
- story-list-sort: cum ai ordonat o listă de povești. Se șterge când închizi fila.
- path-after-sign-up: pagina la care te aducem înapoi după ce te înscrii. Se șterge după ce te-ai întors.
- visitor-said-adult: faptul că ai spus că ai 18 ani sau peste înainte să deschizi o poveste 18+ fără să fii conectat. Până golești memoria browserului.
- forum-thread-draft:… și writing-drafts: o discuție de pe forum sau un capitol pe care nu ai terminat să le trimiți. Nu se pierde nimic dacă pică legătura. Se șterg după ce ajung la noi.
- tmc-atlas-visits, atlas-storyline-view și atlas-tree-swipe-seen: ce indicii din Story Atlas ai văzut și ce vedere ai ales. Până golești memoria browserului.
- website-content:…: ultima copie a unei pagini a site-ului pe care ai deschis-o, arătată dacă pagina nu se poate încărca. Până o înlocuiește o copie mai nouă.
- reader-counted-chapters, forum-counted-threads și tmc-atlas-visit-counted: faptul că vizita asta a numărat deja un capitol, o discuție sau o vizită în Story Atlas. Așa nu numărăm nimic de două ori. Se șterg când închizi fila.
- closed-notices: anunțurile pe care le-ai închis în partea de sus a paginii. Se șterge când închizi fila.
- offer-banner-hidden: oferta pe care ai închis-o în partea de sus a paginii. Până golești memoria browserului.
- joinPrompt.visit și joinPrompt.notNow: dacă te-am întrebat deja dacă vrei să te înscrii și faptul că ai spus „Nu acum”. Așa nu te întrebăm prea des. Primul se șterge când închizi fila. Al doilea rămâne până golești memoria browserului.
- kept-sketch: ce ai scris în editorul mic de pe pagina principală, ca să devină o ciornă în contul tău nou. Se șterge când te înscrii. Nu îl folosim după 30 de zile.
- reading-place-before-sign-in: unde erai într-o poveste înainte să te conectezi, ca să ajungă în biblioteca ta. Se șterge după ce te conectezi. Nu îl folosim după o zi.
- social-sign-up-answers: răspunsurile tale de la înscriere, inclusiv data nașterii, cât timp ești la Google, Microsoft sau Discord. Se șterg când te întorci sau când închizi fila.
- visitor-said-mature și visitor-said-historical: faptul că ai fost de acord să deschizi o poveste cu conținut matur sau un document istoric fără să fii conectat. Se șterg când închizi fila.
- finish-account-shown-…: faptul că ți-am arătat pagina de finalizare a contului în această vizită. Se șterge când închizi fila.
- recipe-ticks:… și cook-view:…: ingredientele pe care le-ai bifat într-o rețetă și pasul la care ai ajuns. Bifele rămân până le scoți. Uităm pasul după 12 ore.
- canva-trip: pentru ce poveste faci o copertă, cât timp ești la Canva. Se șterge când închizi fila.
- staleBuildReloadAt: când s-a reîncărcat ultima dată pagina ca să ia o versiune mai nouă a {{productName}}. Se șterge când închizi fila.
- staff-…: cum și-a aranjat echipa noastră propriile pagini. Doar echipa le are.

Ce nu păstrăm. Fără cookie-uri de publicitate, fără cookie-uri de statistică și nimic care să te urmărească pe alte site-uri. Numărăm vizitatorii fără cookie-uri.

Pentru că tot ce păstrăm este necesar ca {{productName}} să funcționeze, legea nu ne cere să te întrebăm mai întâi. De aceea nu există un banner pentru cookie-uri.

Fiecare script nou sau element păstrat nou este verificat înainte să apară, ca această listă să rămână adevărată.
$legal_text$,
  false, false, '2026-12-23T09:50:00Z'
from public.legal_documents where legal_documents.slug = 'privacy';

/* ---------- Step 3: Help, "Writers' rights" ---------- */

/**
 * pg_temp.correct_live_text: publishes, from today, one new version of a live website entry with
 * several exact passages of one text field replaced. A temporary function.
 * Inputs: the content kind ('help_page'), the entry key, the language, the field
 * ('body') and the passages, as pairs of the words now live and the new words.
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

select pg_temp.correct_live_text('help_page', 'writers-rights', 'en', 'body', array[
  [$w$We can't sell it, print it, translate it, use it in our advertising outside the app or give it to anyone else. If we ever want to$w$,
   $w$We can't sell it, print it, translate it, use it in our advertising outside the app or give it to anyone else. We don't use it to train AI, and we don't let anyone else do it. If we ever want to$w$],
  [$w$[Delete the account](/help/how-to-delete-account) and the stories go with it.$w$,
   $w$[Delete the account](/help/how-to-delete-account) and the stories go with it. Forum posts stay under “Deleted account”, so delete those first if they should go too.$w$]
]);

select pg_temp.correct_live_text('help_page', 'writers-rights', 'ro', 'body', array[
  [$w$nici da altcuiva. Dacă vom vrea vreodată asta$w$,
   $w$nici da altcuiva. Nu o folosim ca să antrenăm AI și nu lăsăm pe nimeni altcineva să o facă. Dacă vom vrea vreodată asta$w$],
  [$w$[Șterge contul](/help/how-to-delete-account) și poveștile pleacă odată cu el.$w$,
   $w$[Șterge contul](/help/how-to-delete-account) și poveștile pleacă odată cu el. Postările din forum rămân sub numele „Cont șters”, așa că șterge-le mai întâi dacă vrei să dispară și ele.$w$]
]);
