/*
 * Migration: Privacy notice 1.5.1, in ten languages (story S1-E11-10).
 *
 * Why (LEGAL, 1 Jan 2027): a notice that a person closes at the top of the page now stays closed on
 * that device, so the line about "closed-notices" says "Until you clear your browser’s storage."
 * instead of "Deleted when you close the tab." It goes live only together with the website fix.
 * PRIVACY said yes to keeping it in the browser's storage.
 *
 * LEGAL decided that the change is not important (is_material = false), so nobody accepts anything
 * again. The eight other languages of the line about what changed were read by the LANGUAGES thread.
 *
 * How: the output of scripts/build-legal-migration.ts, from content/legal/ and its language folders;
 * brand values are {{tokens}} the Legal centre fills in from src/config/brand.ts. Do not edit the
 * texts by hand. Two things differ from the output: a version counts from the start of 4 January
 * 2027, or from an hour ago on a database that runs this earlier, and the last step adds the line
 * about what changed. Another release day means another date here and in the ten drafts.
 * Who runs it: Supabase's GitHub integration when main changes, after 101731 and 101732. Who reads
 * the result: the Legal centre. Guarded by supabase/tests/database/761-legal-privacy-1-5-1.test.sql.
 */
insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'en', $legal_text$Privacy notice$legal_text$,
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

{{productName}} is run by its founder, {{operatorName}}, as a private person. If a company takes over later, we will tell you before it does. Our postal address is on the Contact page. We are the “controller” of your personal data. That means we decide how and why it is used, and we are responsible for looking after it.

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
- Your settings: the interface language and how the site looks to you (theme, light or night). We also keep the categories and tags you like, and your county or region if you pick one.
- Your birthday month, if you add one: the month only, never the day or the year. Only you see it, and we use it only to wish you a happy birthday month. You can remove it in Settings at any time.
- What you make: stories, chapters, drafts, comments, forum posts, private messages, pictures and drawings. Also the ratings and labels you give your stories.
- What you do: likes, follows, your library and where you are in a story, and private downvotes (only our staff can see these). Reads are counted per day as totals, not as a list of who read what. There is one exception. In a class that uses points, we note which classmates’ chapters you opened, because you can give points only to a chapter you opened. Your teacher and classmates can’t see that note.
- Your writing days: how many words you add to your chapters each day. We keep only the number, never the words themselves. No other member can see it.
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

Legal basis: for adults, our legitimate interest in helping readers find writers. You can turn it off at any time. For members under 18, your consent, because you turn it on yourself. Below your country’s age for consent, your parent’s or guardian’s consent too.

Keeping people safe. We read reports, moderate, warn, suspend, send statements of reasons and handle appeals. When someone reports something, or we open a case about it in another way, we save a copy of its text as it was at that moment. If the text is changed or deleted later, our staff can still see what was reported. For a story, we save the title, the blurb and the settings, not the chapters. We also check pictures when they’re uploaded, while that check is on. Legal basis: our legal duties under EU platform law. It is also our legitimate interest in keeping {{productName}} safe, especially for young people.

Protecting someone in danger. If someone’s life or safety is at risk, we may share what’s needed with the police or emergency services. Legal basis: our legal duty to report threats to life or safety, and protecting someone’s vital interests.

IP addresses for the police. If our staff confirm a suspected sexual image of a child, we keep the IP addresses we have for that account, so that the police can find who used them. Legal basis: our legitimate interest in protecting children.

Accounts closed by a ban. We hide the account and everything in it from everyone except our staff. We keep it as evidence for 12 months, so that we can answer an appeal. We also keep a scrambled form of the email address, so that it can’t be used to join again while the ban lasts.

When we close your account, we email you a link to a copy of your data, with your stories in it. You don’t have to ask. From what you made, we leave out only what is illegal to share. We tell you what we left out and why. The copy also leaves out details about other people, our internal notes and some security and safety data. Every data download leaves these out. If the law or a police case makes us wait, we send the copy later. If you never confirmed your email address, write to us from that address and we send you the link. The link works for up to 7 days. If it no longer works, ask us for a new one. Legal basis for the copy: our contract with you, the Terms.

We delete your stories, comments, forum posts, messages and profile 12 months after the ban. We email you 30 days before. Section 5 names two cases where we delete them after 30 days. If you ask us to delete them sooner, we send you the copy first and delete them within one month of your request. After we delete them, we can’t bring them back, even if you win an appeal. We keep the ban, the case about it and the scrambled email address for longer. We also keep the records that section 5 lists with their own time limit. If the law makes us keep something longer, we keep only that.

If we lift the ban, we delete the scrambled address and you can delete the account. You can object to what we keep. A person then looks at your reasons and answers you. Legal basis for what we keep: our legitimate interest in keeping banned people out and in showing why we closed the account.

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
- writers who add words to their chapters, and how many words they add together;
- minutes spent in the app and reading.

To count active members, we keep one date per member: the last day you used the app. Each new day replaces the old one, so this date never becomes a list of days or pages. We delete the date 35 days after your last visit.

To count writers and words, we use the writing days of every member. We keep only the totals, and the totals never show who wrote. We may show the totals of a month on our pages, but only when at least five members wrote that month.

We also count how many members each country has. We may show that total on our pages, only for countries with five members or more. The total includes members of every age and never shows anyone’s name or age.

Legal basis: our legitimate interest in knowing how {{productName}} is doing and showing it.

Deleting accounts nobody uses. For this we keep a second date, apart from the one above: the last day you logged in or used the app. Each new day replaces the old one. We keep this date for as long as you have an account. While nobody uses an account, this is what happens:

- we email a reminder once a year, and every 3 months in the fifth year;
- after 5 years, we email you that the account closes in 30 days;
- on the day it closes, we email a link for downloading a copy of your data. The link works for 14 days from that day, and you must log in to use it;
- then we delete the account and everything in it, in the same way as when you delete it yourself.

To keep the account, log in and use the site at any time before then. Downloading the copy alone does not keep it. Legal basis: we keep personal data only as long as it is needed (GDPR art. 5(1)(e)).

The story archive. When we delete an unused account, we keep its stories, chapters and Story Atlas (not pictures) in a private archive for 5 more years. We do this so the writer can get them back. Nobody reads the archive, our team included. Nothing is archived when you delete your account yourself.

With the stories we keep what lets us recognize the writer: the year of birth, the pen name and the username. We also keep a scrambled form of the email address (a hash), never the address itself.

To get the stories back, open a new account with the same email address and confirm it. Then give the year of birth, plus the pen name, the username or a story’s title. Three wrong tries lock the form for a day.

We delete the archive after 5 years. We delete it earlier if the stories are brought back, if you ask us to, or if {{productName}} closes. Legal basis for the archive: our legitimate interest, and the writer’s, in not losing their work (GDPR art. 6(1)(f)). You can object at any time.

Suggestions from reading. When you finish a story, it can count toward “Stories like this”. This list shows stories that at least 5 of the same readers finished. It uses totals with no names. The Read page also shows “Because you read”, based on the stories you finished. This is on for adults and off for anyone under 18. You can turn it off or on in Settings › Privacy. Legal basis: our legitimate interest. For members under 18, it is their own choice to turn it on.

Your time zone and your reading days. We use your time zone for quiet hours, reminders, the times in your emails and your reading chart. We use it for nothing else. If we don’t know it, we use the main time zone of your country. If you ask us to count your reading days, with or without a streak, we also keep the minutes you read each day, your daily goal and the time of your reminder. No other member can see them. Legal basis: the contract with you. For the quiet hours that protect members under 18, it is our legitimate interest in letting them rest at night.

Your writing days. We show you the days on which you wrote, and how far you are in your writing month. Legal basis: the contract with you.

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

What we never do. We don’t sell your data. We don’t use it to choose ads, for anyone. Only “Because you read” makes suggestions for you from the stories you finished. “Stories like this” uses only totals without names. One switch stops both from using the stories you finish (see “Suggestions from reading”).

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

Companies that work for us. These companies handle data on our instructions, under a contract that protects it (a data processing agreement). Only Didit also uses some data for a purpose of its own, and its line below says which:

- Didit (age check). Our contract is with Didit Identity, Inc., a company in the United States. The check itself runs in the EU (Ireland) and is stored there. Didit processes the selfie to check your age and keeps only what our contract with it allows. Didit also uses some data from the checks to prevent fraud, in a form that hides who you are. For that use, Didit is responsible, not us.
- Supabase (our database, sign-in and file storage), in the EU (Ireland).
- Cloudflare (hosting for the website, through Cloudflare Pages), a US company covered by the EU–US Data Privacy Framework.
- Brevo (sending our emails), in the EU.
- Google Workspace (our email inbox). Google gets the emails you send us. It is covered by the EU–US Data Privacy Framework.

- Cloudflare Workers AI (smart search). When you search, Cloudflare turns your search words into numbers. It does the same with the public titles, blurbs and tags of stories. This lets us find stories that mean the same thing, even when the words differ or are misspelt. Cloudflare does this only for us, keeps nothing and never trains on it. For the search, we never send chapter text, private messages or anything about you. Cloudflare is covered by the EU–US Data Privacy Framework.
- Cloudflare Workers AI (translating reports). When our moderators can’t read the language of a report, they can have the text translated by a machine. Cloudflare gets the reported text, the notes of the people who reported it and any appeal. If a private message is reported, it also gets up to five messages before it. We don’t add usernames, but the text can contain names that people wrote. Cloudflare does this only for us and never trains on it. It doesn’t keep the text, unless the law or its own terms require it. A person always makes the decision. Cloudflare is covered by the EU–US Data Privacy Framework.

Services you choose to use. When you sign in with Google, Microsoft or Discord, that company gets data under its own privacy rules. Nothing loads from them until you press their button.

Schools. If you’re in a class space, the school receives the information the teacher handles for the class, such as grades and feedback.

Your parent or guardian. If you’re under your country’s age for consent, they receive the consent request and can ask for your data on your behalf.

Authorities. We share data with authorities only when the law requires it, or when someone’s life or safety is at risk. They can be the police, prosecutors, courts, PTS (called Digitaliseringsmyndigheten from 1 January 2027), IMY or others.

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
- When you delete your account, we delete your data and your stories, apart from what the law says we must keep and the safety records listed below. Your forum posts stay, shown as “Deleted account”.
- If nobody uses an account for 5 years, we email you and close it 30 days later. We delete it the same way 14 days after that. Its stories stay in a private archive for 5 more years.

**Full text**

We keep data only as long as we need it. Then our systems delete it automatically.

Your account

- Account and profile data: for as long as you have an account. When you delete your account, we switch it off right away and delete it for good after 14 days, unless you change your mind.
- The content and the profile of an account closed by a ban: 12 months after the ban (30 days in the two cases below), or within one month if you ask us to delete them. While an appeal, a case or an authority’s order is open, we wait with the items it is about. If the ban is older than this version of the notice, the 12 months start on the day this version goes live.
- The ban, the case about it and the scrambled email address: 3 years after the ban, or after we decide your appeal if that is later. If we confirmed a sexual image of a child, 5 years. If we closed the account only because you didn’t send proof of age, 12 months. Then we delete them.
- The record that you accepted the Terms and this notice, with the version and the date: we keep it after your account is deleted, as proof. We delete it once nobody can bring a legal claim about it.
- Your user ID is never given to anyone else, even after your account is deleted.
- Sign-ups that never finish: if you don’t confirm your email, we remind you after 7 days. After 30 days we delete the account and everything in it.
- In a country where the law asks for the age check, we delete the account and everything in it if no check passes within 14 days and you haven’t sent proof of age. If you have written something on {{productName}}, we email you first and wait at least 7 days after that email. In other countries, if we ask for proof of age because we think your date of birth is false and you don’t send it within 14 days, we close the account. We delete it, the ban and the scrambled email address after 12 months. We also delete the account and everything in it if a parent or guardian doesn’t agree within 14 days. Here too, if you have written something, we email you first and wait at least 7 days after that email. If a parent or guardian says no, we delete it right away.
- For an account that we closed, we delete the content and the profile after 30 days in two cases. This is not about new accounts that wait for a parent’s or guardian’s answer: for them, the 14 days above apply. Either we have good reason to think that you’re below the age to join in your country, or a parent or guardian must agree and hasn’t. We send you the copy first.
- The 14 days for the age check start when you join. They start again if you move to a country where the law asks for the check, or when we ask you for proof of age. If a parent or guardian is sending the proof, we wait until their link runs out.
- If you’re below the age to join in your country, we don’t keep anything you typed.

Age check

- Your result, its method and its date: for as long as you have an account.
- The temporary link between your account and your Didit session: deleted as soon as the result arrives.
- At Didit: we delete the check, with its photo, as soon as we have the result. Didit deletes anything left after 30 days at the latest.

Parent or guardian consent

- The consent record: for as long as the account exists. It says who agreed, when, which email it went to and which version of this notice they saw.

What you make

- Stories, chapters, comments and pictures: until you delete them, or until your account is deleted. Deleted items are removed from our systems within 30 days. The copy of a reported text can stay longer (see Safety below).
- Forum posts: they stay after your account is deleted, shown under “Deleted account”, until a moderator or the space removes them.
- Points in a class, and the note of which chapters you opened there: deleted 30 days after the class is archived, or when you leave the class.
- Private messages: deleted once both people have deleted the conversation.
- Copies in backups: overwritten within 30 days.

Safety

- Reports, including the name and email of the person who reported: 3 years after the report is closed, then deleted.
- Moderation decisions, statements of reasons and appeals: 3 years after the case closes, then deleted.
- The copy of a reported text, as it was when someone reported it or when the case opened: if we took action, 3 years after the case closes. If we took no action, 6 months after the case closes, or until we decide an appeal if that is later. Then we delete it. We keep the copy even if you change or delete the text or your account. Reported private messages, bans, child safety cases and terrorist content have their own time limits in this list.
- Reported private messages, with up to 20 messages before each one: 3 years after we decide, then deleted.
- Content removed after an order to remove terrorist content: kept for 6 months, as the law requires, unless an authority asks for longer.
- Content under an open legal case: kept until the case ends.
- Evidence kept for the police in a child safety case: as long as the police or a court need it for the case. We then delete it.
- Notes our staff leave on your account: 3 years from when each note was written. We keep the record of what our staff did for the same time.
- A suspected sexual image of a child: we delete the image itself at once and never keep it. We keep the evidence for 5 years. The evidence is the case, the account, and when the image was uploaded and found. It also includes the file’s fingerprint (a SHA-256 hash, a code worked out from the file) and a moderator’s short description for the police. We keep it longer only if the police ask for it within that time. IP addresses have their own limit, under “Security” below. If we later find that the image did not show this, we delete the evidence at once, with the IP addresses. We keep it only if the police have asked for it. If we have already told the police, we also tell them that our decision was wrong.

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
- Your writing days: 400 days. If your account is deleted before that, we delete them with it.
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
- closed-notices: the notices you closed at the top of the page. Until you clear your browser’s storage.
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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'ro', $legal_text$Notă de confidențialitate$legal_text$,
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

{{productName}} este administrat de fondatorul lui, {{operatorName}}, ca persoană fizică. Dacă o companie îl preia mai târziu, îți spunem înainte. Adresa noastră poștală este pe pagina Contact. Noi suntem „operatorul” datelor tale personale. Asta înseamnă că noi decidem cum și de ce sunt folosite și că răspundem de grija lor.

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
- Setările tale: limba interfeței și cum arată site-ul pentru tine (tema, luminos sau noapte). Păstrăm și categoriile și etichetele care îți plac, plus județul sau regiunea, dacă alegi una.
- Luna ta de naștere, dacă o adaugi: doar luna, niciodată ziua sau anul. Doar tu o vezi și o folosim doar ca să-ți urăm „La mulți ani” în luna ta. O poți șterge oricând din Setări.
- Ce creezi: povești, capitole, ciorne, comentarii, postări pe forum, mesaje private, imagini și desene. Și clasificările și etichetele pe care le dai poveștilor tale.
- Ce faci: aprecieri, urmăriri, biblioteca ta și unde ai ajuns într-o poveste, plus voturile negative private (doar echipa noastră le poate vedea). Citirile sunt numărate pe zi, ca totaluri, nu ca o listă cu cine ce a citit. Există o singură excepție. Într-o clasă care folosește puncte, notăm ce capitole ale colegilor ai deschis, pentru că poți da puncte doar unui capitol pe care l-ai deschis. Profesorul și colegii nu văd această notă.
- Zilele tale de scris: câte cuvinte adaugi în capitolele tale în fiecare zi. Păstrăm doar numărul, niciodată cuvintele. Niciun alt membru nu îl poate vedea.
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

Temei legal: pentru adulți, interesul nostru legitim de a-i ajuta pe cititori să găsească scriitori. Poți opri opțiunea oricând. Pentru membrii sub 18 ani, consimțământul tău, pentru că o pornești chiar tu. Sub vârsta de acord din țara ta, și consimțământul părintelui sau tutorelui tău.

Siguranța oamenilor. Citim raportări, moderăm, avertizăm, suspendăm, trimitem expuneri ale motivelor și ne ocupăm de contestații. Când cineva raportează ceva sau când deschidem un caz în alt mod, salvăm o copie a textului așa cum era în acel moment. Dacă textul este schimbat sau șters mai târziu, echipa noastră poate vedea în continuare ce s-a raportat. La o poveste salvăm titlul, descrierea și setările, nu capitolele. Verificăm și imaginile la încărcare, cât timp această verificare e pornită. Temei legal: obligațiile noastre legale din legislația UE privind platformele. Este și interesul nostru legitim de a ține {{productName}} în siguranță, mai ales pentru tineri.

Protejarea cuiva aflat în pericol. Dacă viața sau siguranța cuiva este în pericol, putem împărtăși ce este necesar cu poliția sau serviciile de urgență. Temei legal: obligația noastră legală de a raporta amenințările la adresa vieții sau siguranței și protejarea intereselor vitale ale cuiva.

Adrese IP pentru poliție. Dacă echipa noastră confirmă o imagine sexuală suspectă cu un copil, păstrăm adresele IP pe care le avem pentru acel cont, ca poliția să poată afla cine le-a folosit. Temei legal: interesul nostru legitim de a proteja copiii.

Conturi închise printr-o interdicție. Ascundem contul și tot ce conține de toată lumea, în afară de echipa noastră. Îl păstrăm ca dovadă 12 luni, ca să putem răspunde la o contestație. Păstrăm și o formă amestecată a adresei de email, ca să nu poată fi folosită pentru o nouă înscriere cât timp durează interdicția.

Când îți închidem contul, îți trimitem pe email un link către o copie a datelor tale, cu poveștile tale în ea. Nu trebuie să o ceri. Din ce ai creat tu, lăsăm deoparte doar ce este ilegal de distribuit. Îți spunem ce am lăsat deoparte și de ce. Copia nu conține nici detalii despre alte persoane, nici notele noastre interne, nici unele date de securitate și siguranță. Ele lipsesc din orice descărcare de date. Dacă legea sau un caz al poliției ne obligă să așteptăm, trimitem copia mai târziu. Dacă nu ți-ai confirmat niciodată adresa de email, scrie-ne de la acea adresă și îți trimitem linkul. Linkul funcționează cel mult 7 zile. Dacă nu mai funcționează, cere-ne unul nou. Temei legal pentru copie: contractul nostru cu tine, adică Termenii.

Îți ștergem poveștile, comentariile, postările de pe forum, mesajele și profilul la 12 luni după interdicție. Îți trimitem un email cu 30 de zile înainte. Secțiunea 5 numește două cazuri în care le ștergem după 30 de zile. Dacă ne ceri să le ștergem mai devreme, îți trimitem mai întâi copia și le ștergem în cel mult o lună de la cererea ta. După ce le ștergem, nu le mai putem aduce înapoi, nici dacă îți câștigi contestația. Păstrăm mai mult timp interdicția, cazul despre ea și adresa de email amestecată. Păstrăm și evidențele pe care secțiunea 5 le enumeră cu propriul termen. Dacă legea ne obligă să păstrăm ceva mai mult timp, păstrăm doar acel lucru.

Dacă ridicăm interdicția, ștergem adresa amestecată și îți poți șterge contul. Te poți opune la ce păstrăm. Un om se uită atunci la motivele tale și îți răspunde. Temei legal pentru ce păstrăm: interesul nostru legitim de a nu lăsa persoanele interzise să revină și de a putea arăta de ce am închis contul.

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
- scriitorii care adaugă cuvinte în capitolele lor și câte cuvinte adaugă împreună;
- minutele petrecute în aplicație și citind.

Ca să numărăm membrii activi, păstrăm o singură dată pentru fiecare membru: ultima zi în care ai folosit aplicația. Fiecare zi nouă o înlocuiește pe cea veche, așa că data nu devine niciodată o listă a zilelor sau a paginilor. Ștergem data la 35 de zile după ultima ta vizită.

Ca să numărăm scriitorii și cuvintele, folosim zilele de scris ale tuturor membrilor. Păstrăm doar totalurile, iar totalurile nu arată niciodată cine a scris. Putem arăta totalurile unei luni pe paginile noastre, dar numai dacă în luna aceea au scris cel puțin cinci membri.

Numărăm și câți membri are fiecare țară. Putem arăta acest total pe paginile noastre, doar pentru țările cu cel puțin cinci membri. Totalul include membri de toate vârstele și nu arată niciodată numele sau vârsta cuiva.

Temei legal: interesul nostru legitim de a ști cum merge {{productName}} și de a arăta asta.

Ștergerea conturilor pe care nu le folosește nimeni. Pentru asta păstrăm o a doua dată, separat de cea de mai sus: ultima zi în care te-ai conectat sau ai folosit aplicația. Fiecare zi nouă o înlocuiește pe cea veche. Păstrăm data asta cât timp ai cont. Cât timp nimeni nu folosește un cont, se întâmplă asta:

- îți trimitem un email de reamintire o dată pe an și la fiecare 3 luni în al cincilea an;
- după 5 ani, îți scriem că se închide contul în 30 de zile;
- în ziua în care se închide, îți trimitem un link pentru descărcarea unei copii a datelor. Linkul funcționează 14 zile din acea zi și trebuie să te conectezi ca să îl folosești;
- apoi ștergem contul și tot ce e în el, la fel ca atunci când îl ștergi tu.

Ca să păstrezi contul, conectează-te și folosește site-ul oricând până atunci. Doar descărcarea copiei nu îl păstrează. Temei legal: păstrăm datele personale doar cât e nevoie de ele (art. 5 alin. (1) lit. (e) din GDPR).

Arhiva de povești. Când ștergem un cont nefolosit, îi păstrăm poveștile, capitolele și Story Atlas (fără imagini) într-o arhivă privată încă 5 ani. Facem asta ca autorul să le poată primi înapoi. Nimeni nu citește arhiva, nici echipa noastră. Nimic nu se arhivează când îți ștergi singur contul.

Împreună cu poveștile păstrăm ce ne ajută să recunoaștem autorul: anul nașterii, pseudonimul și numele de utilizator. Păstrăm și o formă amestecată a adresei de email (un hash), niciodată adresa însăși.

Ca să primești poveștile înapoi, deschide un cont nou cu aceeași adresă de email și confirm-o. Apoi spune anul nașterii, plus pseudonimul, numele de utilizator sau titlul unei povești. Trei încercări greșite blochează formularul o zi.

Ștergem arhiva după 5 ani. O ștergem mai devreme dacă poveștile sunt aduse înapoi, dacă ne ceri asta sau dacă {{productName}} se închide. Temei legal pentru arhivă: interesul nostru legitim, și al autorului, de a nu-i pierde munca (art. 6 alin. (1) lit. (f) din GDPR). Te poți opune oricând.

Sugestii din lectură. Când termini o poveste, ea poate conta pentru „Povești asemănătoare”. Lista arată povești pe care le-au terminat cel puțin 5 dintre aceiași cititori. Folosește totaluri fără nume. Pagina Citește arată și „Pentru că ai citit”, pornind de la poveștile pe care le-ai terminat. Opțiunea este pornită pentru adulți și oprită pentru cei sub 18 ani. O poți opri sau porni din Setări › Confidențialitate. Temei legal: interesul nostru legitim. Pentru membrii sub 18 ani, este alegerea lor de a o porni.

Fusul tău orar și zilele tale de citit. Folosim fusul tău orar pentru orele de liniște, memento-uri, orele din emailurile tale și graficul tău de citit. Nu îl folosim pentru nimic altceva. Dacă nu îl știm, folosim fusul orar principal al țării tale. Dacă ne ceri să-ți numărăm zilele de citit, cu sau fără serie, păstrăm și minutele în care citești în fiecare zi, ținta ta zilnică și ora pentru memento. Niciun alt membru nu le poate vedea. Temei legal: contractul cu tine. Pentru orele de liniște care îi protejează pe membrii sub 18 ani, este interesul nostru legitim de a-i lăsa să se odihnească noaptea.

Zilele tale de scris. Îți arătăm zilele în care ai scris și cât ai înaintat în luna ta de scris. Temei legal: contractul cu tine.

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

Ce nu facem niciodată. Nu îți vindem datele. Nu le folosim ca să alegem reclame, pentru nimeni. Doar „Pentru că ai citit” îți face sugestii pornind de la poveștile pe care le-ai terminat. „Povești asemănătoare” folosește doar totaluri fără nume. Un singur comutator le oprește pe amândouă să folosească poveștile pe care le termini (vezi „Sugestii din lectură”).

## 4. Cine le mai vede

**Pe scurt**

- Didit, pentru verificarea vârstei.
- Companiile care găzduiesc {{productName}} și ne trimit emailurile, fiecare cu un contract cu noi. Cele mai multe sunt în UE.
- Nu îți folosim datele ca să alegem reclame.

**Text complet**

Alți oameni de pe {{productName}}. Cititorii pe care îi permit setările și clasificările tale văd ce publici, sub pseudonimul sau numele tău de utilizator. Oamenii cărora le trimiți mesaje îți văd mesajele. Membrii spațiilor și ai claselor văd ce postezi în acel spațiu, iar profesorul tău vede ce împarți cu clasa. Dacă ești adult și nu ai oprit opțiunea, vizitatorii pot vedea că scrii acum (secțiunea 3). Nu văd niciodată acolo ce scrii.

Scriitorii își văd cititorii doar ca totaluri. Sub cinci cititori văd „mai puțin de 5”. Nimeni altcineva nu îți vede adresa de email, vârsta, data nașterii sau rezultatul verificării vârstei.

Motoare de căutare și instrumente de AI. Motoarele de căutare și instrumentele de AI, cum ar fi căutarea cu AI, pot deschide două lucruri, ca oamenii să le poată găsi:

- paginile de prezentare ale poveștilor publicate (titlul, pseudonimul, descrierea și etichetele);
- profilurile membrilor de 18 ani sau peste.

Aceste companii păstrează și folosesc ce citesc după propriile reguli. Textul capitolelor tale, profilurile membrilor sub 18 ani, mesajele și listele tale de lectură le rămân închise. Nu dăm nimănui textele tale pentru a antrena AI. Temei legal: interesul nostru legitim de a-i ajuta pe cititori să găsească povești și scriitori (art. 6 alin. (1) lit. (f) din GDPR).

Echipa noastră. Îți văd datele doar cei din echipă care au nevoie de ele pentru munca lor. Notăm când deschid ceva sensibil, cum ar fi adresa ta completă de email, un mesaj raportat, o imagine reținută sau dovada vârstei. Citesc mesajele private doar când mesajele fac parte dintr-o raportare sau când legea o cere. Când un om îți verifică vârsta, acea persoană din echipă îți vede data nașterii și dovada vârstei pe care o trimiți. Nimeni altcineva din echipă nu o vede.

Companiile care lucrează pentru noi. Aceste companii folosesc datele după instrucțiunile noastre, cu un contract care le protejează (un acord de prelucrare a datelor). Doar Didit folosește unele date și pentru un scop al ei, iar rândul ei de mai jos spune care:

- Didit (verificarea vârstei). Contractul nostru este cu Didit Identity, Inc., o companie din Statele Unite. Verificarea se face în UE (Irlanda) și se păstrează acolo. Didit prelucrează selfie-ul ca să-ți verifice vârsta și păstrează doar ce îi permite contractul cu noi. Didit folosește și unele date din verificări ca să prevină frauda, într-o formă care ascunde cine ești. Pentru această folosire răspunde Didit, nu noi.
- Supabase (baza noastră de date, conectarea și stocarea fișierelor), în UE (Irlanda).
- Cloudflare (găzduirea site-ului, prin Cloudflare Pages), o companie americană acoperită de Cadrul UE-SUA privind protecția datelor (Data Privacy Framework).
- Brevo (trimiterea emailurilor noastre), în UE.
- Google Workspace (căsuța noastră de email). Google primește emailurile pe care ni le trimiți. Este acoperit de Cadrul UE–SUA privind protecția datelor.

- Cloudflare Workers AI (căutarea inteligentă). Când cauți, Cloudflare transformă cuvintele căutate în numere. Face la fel cu titlurile, descrierile și etichetele publice ale poveștilor. Așa găsim povești care înseamnă același lucru, chiar și când cuvintele diferă sau sunt scrise greșit. Cloudflare face asta doar pentru noi, nu păstrează nimic și nu se antrenează niciodată pe ele. Pentru căutare, nu trimitem niciodată textul capitolelor, mesaje private sau ceva despre tine. Cloudflare este acoperită de Cadrul UE–SUA privind protecția datelor.
- Cloudflare Workers AI (traducerea raportărilor). Când moderatorii noștri nu cunosc limba unei raportări, pot cere ca textul să fie tradus automat. Cloudflare primește textul raportat, notele celor care l-au raportat și contestația, dacă există. Dacă este raportat un mesaj privat, primește și cel mult cinci mesaje dinaintea lui. Nu adăugăm nume de utilizator, dar textul poate conține nume scrise de oameni. Cloudflare face asta doar pentru noi și nu antrenează niciodată modele cu el. Nu păstrează textul, decât dacă legea sau propriii termeni o cer. Decizia o ia întotdeauna o persoană. Cloudflare este acoperită de Cadrul UE–SUA privind protecția datelor.

Servicii pe care alegi să le folosești. Când te conectezi cu Google, Microsoft sau Discord, acea companie primește date după propriile ei reguli de confidențialitate. Nimic nu se încarcă de la ele până nu apeși butonul lor.

Școli. Dacă ești într-un spațiu de clasă, școala primește informațiile de care se ocupă profesorul pentru clasă, cum ar fi notele și observațiile.

Părintele sau tutorele tău. Dacă ai sub vârsta de acord din țara ta, primește cererea de acord și poate cere datele tale în numele tău.

Autorități. Împărtășim date cu autoritățile doar când legea o cere sau când viața ori siguranța cuiva este în pericol. Ele pot fi poliția, procurorii, instanțele, PTS (numită Digitaliseringsmyndigheten de la 1 ianuarie 2027), IMY sau altele.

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
- Când îți ștergi contul, îți ștergem datele și poveștile, în afară de ce ne obligă legea să păstrăm și de evidențele de siguranță enumerate mai jos. Postările tale de pe forum rămân și apar ca „Cont șters”.
- Dacă nimeni nu folosește un cont timp de 5 ani, îți scriem și îl închidem după 30 de zile. Îl ștergem la fel după încă 14 zile. Poveștile lui rămân într-o arhivă privată încă 5 ani.

**Text complet**

Păstrăm datele doar cât timp avem nevoie de ele. Apoi sistemele noastre le șterg automat.

Contul tău

- Datele contului și ale profilului: cât timp ai un cont. Când îți ștergi contul, îl oprim imediat și îl ștergem definitiv după 14 zile, dacă nu te răzgândești.
- Conținutul și profilul unui cont închis printr-o interdicție: 12 luni după interdicție (30 de zile în cele două cazuri de mai jos) sau cel mult o lună dacă ne ceri să le ștergem. Cât timp o contestație, un caz sau un ordin al unei autorități este deschis, așteptăm cu lucrurile la care se referă. Dacă interdicția este mai veche decât această versiune a notei, cele 12 luni încep în ziua în care versiunea intră în vigoare.
- Interdicția, cazul despre ea și adresa de email amestecată: 3 ani după interdicție sau după ce decidem contestația ta, dacă asta se întâmplă mai târziu. Dacă am confirmat o imagine sexuală cu un copil, 5 ani. Dacă am închis contul doar pentru că nu ai trimis dovada vârstei, 12 luni. Apoi le ștergem.
- Dovada că ai acceptat Termenii și această notă, cu versiunea și data: o păstrăm după ștergerea contului, ca dovadă. O ștergem când nimeni nu mai poate face o cerere în justiție despre ea.
- ID-ul tău de utilizator nu este dat niciodată altcuiva, nici după ce contul tău este șters.
- Înscrieri care nu se termină: dacă nu îți confirmi emailul, îți amintim după 7 zile. După 30 de zile ștergem contul și tot ce conține.
- Într-o țară unde legea cere verificarea vârstei, ștergem contul și tot ce conține dacă nicio verificare nu trece în 14 zile și nu ai trimis o dovadă a vârstei. Dacă ai scris ceva pe {{productName}}, îți trimitem întâi un email și așteptăm cel puțin 7 zile după el. În alte țări, dacă îți cerem o dovadă a vârstei pentru că credem că data nașterii e falsă și nu o trimiți în 14 zile, închidem contul. Îl ștergem după 12 luni, împreună cu interdicția și adresa de email amestecată. Ștergem contul și tot ce conține și dacă un părinte ori tutore nu este de acord în 14 zile. Și aici, dacă ai scris ceva, îți trimitem întâi un email și așteptăm cel puțin 7 zile după el. Dacă un părinte sau tutore spune nu, îl ștergem imediat.
- Pentru un cont pe care l-am închis noi, ștergem conținutul și profilul după 30 de zile în două cazuri. Nu este vorba despre conturile noi care așteaptă răspunsul unui părinte sau tutore: pentru ele se aplică cele 14 zile de mai sus. Fie avem motive serioase să credem că ești sub vârsta de înscriere din țara ta, fie un părinte sau tutore trebuie să fie de acord și nu a fost. Îți trimitem mai întâi copia.
- Cele 14 zile pentru verificarea vârstei încep când te înscrii. Încep din nou dacă te muți într-o țară unde legea cere verificarea sau când îți cerem o dovadă a vârstei. Dacă un părinte sau tutore trimite dovada, așteptăm până expiră linkul lui.
- Dacă ești sub vârsta de înscriere din țara ta, nu păstrăm nimic din ce ai scris.

Verificarea vârstei

- Rezultatul, metoda și data: cât timp ai un cont.
- Legătura temporară dintre contul tău și sesiunea ta Didit: ștearsă imediat ce sosește rezultatul.
- La Didit: ștergem verificarea, cu fotografia, imediat ce primim rezultatul. Didit șterge orice a rămas după cel mult 30 de zile.

Acordul părintelui sau tutorelui

- Înregistrarea acordului: cât timp există contul. Ea spune cine a fost de acord, când, la ce email a fost trimis și ce versiune a acestei note a văzut.

Ce creezi

- Povești, capitole, comentarii și imagini: până le ștergi sau până îți este șters contul. Elementele șterse dispar din sistemele noastre în 30 de zile. Copia unui text raportat poate rămâne mai mult (vezi Siguranță, mai jos).
- Postări pe forum: rămân după ștergerea contului tău, sub „Cont șters”, până le scoate un moderator sau spațiul.
- Punctele dintr-o clasă și nota cu ce capitole ai deschis acolo: șterse la 30 de zile după arhivarea clasei sau când pleci din clasă.
- Mesaje private: șterse după ce ambele persoane au șters conversația.
- Copii în copiile de siguranță: suprascrise în 30 de zile.

Siguranță

- Raportările, inclusiv numele și emailul persoanei care a raportat: 3 ani după închiderea raportării, apoi șterse.
- Deciziile de moderare, motivările și contestațiile: 3 ani după închiderea cazului, apoi se șterg.
- Copia unui text raportat, așa cum era când l-a raportat cineva sau când s-a deschis cazul: dacă am luat o măsură, 3 ani după închiderea cazului. Dacă nu am luat nicio măsură, 6 luni după închiderea cazului sau până când decidem o contestație, dacă asta se întâmplă mai târziu. Apoi o ștergem. Păstrăm copia chiar dacă schimbi sau ștergi textul ori contul. Mesajele private raportate, interdicțiile, cazurile de siguranță a copiilor și conținutul terorist au propriile limite de timp în această listă.
- Mesajele private raportate, cu cel mult 20 de mesaje dinaintea fiecăruia: 3 ani după ce luăm decizia, apoi se șterg.
- Conținutul eliminat după un ordin de eliminare a conținutului terorist: păstrat 6 luni, cum cere legea, dacă o autoritate nu cere mai mult.
- Conținutul dintr-un proces în desfășurare: păstrat până se termină procesul.
- Dovezile păstrate pentru poliție într-un caz de siguranță a unui copil: cât timp au nevoie de ele poliția sau o instanță pentru caz. Apoi le ștergem.
- Notițele echipei noastre pe contul tău: 3 ani de la scrierea fiecărei notițe. La fel de mult păstrăm și evidența a ceea ce a făcut echipa.
- O imagine sexuală suspectă cu un copil: ștergem imediat imaginea în sine și nu o păstrăm niciodată. Păstrăm dovezile 5 ani. Dovezile sunt cazul, contul și momentul în care imaginea a fost încărcată și găsită. Ele includ și amprenta fișierului (un hash SHA-256, adică un cod calculat din fișier) și o scurtă descriere a unui moderator pentru poliție. Le păstrăm mai mult doar dacă poliția ni le cere în acest timp. Adresele IP au propria limită, la „Securitate”, mai jos. Dacă aflăm mai târziu că imaginea nu arăta așa ceva, ștergem imediat dovezile, împreună cu adresele IP. Le păstrăm doar dacă poliția ni le-a cerut. Dacă am anunțat deja poliția, îi spunem și că decizia noastră a fost greșită.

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
- Zilele tale de scris: 400 de zile. Dacă îți este șters contul înainte, le ștergem odată cu el.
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
- closed-notices: anunțurile pe care le-ai închis în partea de sus a paginii. Până golești memoria browserului.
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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'sv', $legal_text$Integritetspolicy$legal_text$,
  $legal_text$## I korthet

- Vi samlar in så lite vi kan: din e-postadress, ditt användarnamn, ditt födelsedatum och det du väljer att publicera.
- Vi använder uppgifterna för att sköta ditt konto, hålla människor trygga och följa lagen. Vi använder dem aldrig för att välja annonser och vi spårar dig inte.
- Om du enligt lagen i ditt land är för ung för att själv samtycka till hur dina uppgifter används (16 år i Rumänien) måste en förälder eller vårdnadshavare också säga ja.
- Några företag hjälper oss, de flesta i EU. Alla nämns här med namn.
- Du kan se, ladda ner, rätta och radera dina uppgifter. Du kan också klaga hos IMY, den svenska dataskyddsmyndigheten, eller hos myndigheten där du bor.

## 1. Vem ansvarar för dina uppgifter

**I korthet**

- {{operatorName}}, grundaren som driver {{productName}}, ansvarar för dina uppgifter.
- Frågor om dina uppgifter: {{privacyEmail}}.

**Hela texten**

{{productName}} drivs av sin grundare, {{operatorName}}, som privatperson. Om ett företag tar över längre fram berättar vi det för dig innan det sker. Vår postadress finns på kontaktsidan. Vi är ”personuppgiftsansvariga” för dina personuppgifter. Det betyder att vi bestämmer hur och varför de används, och att vi ansvarar för att ta hand om dem.

Så når du oss om dina uppgifter: {{privacyEmail}}, eller Kontakta oss i Inställningar. Du kan skriva på rumänska eller engelska.

Med vår storlek behöver vi inte utse något dataskyddsombud. Frågor om dina uppgifter skickas till {{privacyEmail}}.

Klassrum. I ett klassrum ansvarar skolan för de uppgifter som läraren lägger in, till exempel material, betyg och synpunkter. Eleverna äger sina arbeten, och vi ansvarar för allt annat på {{productName}}.

Den här policyn kan ändras. Om vi gör en viktig ändring berättar vi det på {{productName}} innan den börjar gälla. Vi sparar alla tidigare versioner med datum. Om du vill läsa en av dem, fråga oss.

## 2. Vad vi samlar in

**I korthet**

- Din e-postadress, ditt lösenord, ditt födelsedatum, ditt användarnamn och din pseudonym, om du lägger till en. Vi lagrar lösenordet i en form som ingen kan läsa.
- Det du skriver, kommenterar och skickar i meddelanden, och bilderna du laddar upp.
- I Storbritannien, Australien och Brasilien: resultatet av din ålderskontroll hos Didit, godkänd eller inte. Aldrig fotot.
- Ditt land, som vi hämtar från din anslutning när du skapar ditt konto. Om du gick med senast den 12 december 2026 kan du ha valt det själv, med din provins eller delstat. Avsnitt 3 säger vad vi använder det till.
- Bara i Kanada och USA: din provins eller delstat, om den har egna åldersregler. Vi hämtar den från din anslutning när du skapar ditt konto.

**Hela texten**

Vi samlar in så lite vi kan. Här är allt.

Det du ger oss:

- Ditt konto: din e-postadress, ditt lösenord och ditt födelsedatum. Vi lagrar lösenordet i en omkodad form som ingen kan läsa, inte ens vi. Vi frågar aldrig efter ditt juridiska namn.
- Pro, om du har det gratis: varför du fick det och vilket datum det tar slut. Skälet är antingen en inbjudningslänk eller att du gick med senast den 31 januari 2027. Ingen annan på {{productName}} ser det.
- Din profil: ditt användarnamn, och din pseudonym och din presentation om du lägger till dem. Den ritade avataren du bygger sparar vi som en lista över valen du gjorde. Den är aldrig ett foto, och inget laddas upp.
- Dina inställningar: språket på webbplatsen och hur den ser ut för dig (tema, ljust eller natt). Vi sparar också kategorierna och taggarna du gillar, och ditt län eller din region om du väljer ett.
- Din födelsedagsmånad, om du lägger till en: bara månaden, aldrig dagen eller året. Bara du ser den, och vi använder den bara för att gratulera dig den månaden. Du kan när som helst ta bort den i Inställningar.
- Det du gör: berättelser, kapitel, utkast, kommentarer, foruminlägg, privata meddelanden, bilder och teckningar. Också åldersgränserna och märkningarna du ger dina berättelser.
- Hur du använder {{productName}}: gilla-markeringar, vem du följer, ditt bibliotek och var du är i en berättelse, och privata nedröster (bara vårt team kan se dem). Läsningar räknas per dag som summor, inte som en lista över vem som läste vad. Det finns ett undantag. I en klass som använder poäng antecknar vi vilka klasskamraters kapitel du har öppnat, eftersom du bara kan ge poäng till ett kapitel som du har öppnat. Din lärare och dina klasskamrater kan inte se den anteckningen.
- Dina skrivdagar: hur många ord du lägger till i dina kapitel varje dag. Vi sparar bara antalet, aldrig själva orden. Ingen annan medlem kan se det.
- När du kontaktar oss: supportmeddelanden, anmälningar du gör, överklaganden och begäranden om uppgifter.
- Lärarmärke, om du ber om ett: din e-postadress på skolan eller beviset du skickar. Vi raderar beviset när vi har kontrollerat det.
- Åldersbevis, bara om vi ber dig om det: ett dokument som pass, id-kort eller födelsebevis. En person i vårt team använder det för att kontrollera din ålder och inte till något annat. Vi raderar det så fort vi har beslutat, senast inom 30 dagar. Om du inte har något dokument kan en förälder eller vårdnadshavare hjälpa till. Då har vi deras e-postadress, deras id-handling och ditt födelsebevis.

Det vi får från andra:

- Didit: resultatet av din ålderskontroll, som är ”13 år eller äldre”, ”18 år eller äldre” eller inte godkänd. Vi får också datumet och hur kontrollen gjordes (uppskattning från en selfie eller kontroll av en människa). Didit skickar aldrig fotot till oss. Vår server läser den uppskattade åldern en gång, för att jämföra den med ditt födelsedatum, och sparar den aldrig.
- Din förälder eller vårdnadshavare, om du är för ung för att själv samtycka i ditt land: deras e-postadress och deras svar. Vi sparar också datumet och vilken version av den här policyn de såg.
- Google, Microsoft eller Discord, om du loggar in med dem: din e-postadress. Om du tillåter det får vi också ditt namn (från Discord ditt användarnamn). De berättar inte hur gammal du är.
- Ditt land: när du skapar ett konto läser vi av det från din internetanslutning och sparar bara landskoden. I Kanada och USA läser vi också av din provins eller delstat. Vi sparar koden bara om platsen har egna åldersregler.
- Din tidszon, till exempel Europe/Stockholm: vi läser av den från din enhet när du använder {{productName}}. Vi sparar bara den senaste. Ingen annan medlem kan se den, och teamets sidor visar den inte.
- Din ip-adress (numret som identifierar din internetanslutning): när du skapar ett konto sparar vi adressen i omkodad form, i 30 dagar, för säkerhetens skull. Supabase, som sköter vår inloggning, sparar också hela adressen för varje inloggning tills du loggar ut på den enheten. Vi använder inte hela adressen och visar den inte för någon, med ett undantag. Om vårt team bekräftar en misstänkt sexuell bild av ett barn sparar vi ip-adresserna vi har för kontot, till polisen. Om ett konto med en spärr har använt samma omkodade adress de senaste 30 dagarna tittar en moderator på det nya kontot. Vi blockerar ingen på grund av den, eftersom skolor och familjer delar anslutning.
- Hur appen fungerar för dig: vi sparar en anteckning varje gång appen begär något från våra servrar. Den säger vilket slags begäran det var, om den fungerade, felkoden och hur lång tid den tog. Den säger också vilken sida du var på, appens version och, om du är inloggad, ditt kontos id. Den säger aldrig vad du skickade eller vad du såg. Bara ägaren och administratörerna kan titta, och vi loggar varje gång någon tittar på en enskild persons begäranden. Vi raderar anteckningarna efter 30 dagar.
- Andra människor: anmälningar om dig eller ditt innehåll och, i ett klassrum, det som din lärare lägger till.
- Myndigheter: förelägganden och begäranden som de skickar till oss.
- Vårt team: korta anteckningar som de lämnar till varandra om ditt konto. Exempel är vad du frågade supporten eller vad en moderator kontrollerade. Anteckningarna innehåller fakta och är aldrig offentliga. Du kan be om att få se dem.

Ditt användar-id. Varje konto får ett slumpmässigt, permanent id som kopplar ihop allt du gör på {{productName}}. Ingen annan medlem ser det någonsin. Vårt team kan se det, så att de kan hitta rätt konto. Du hittar det när du laddar ner dina egna uppgifter.

Det här samlar vi aldrig in:

- ditt juridiska namn;
- exakt var du är;
- dina kontakter;
- någon selfie.

Diplom visar din pseudonym eller ditt användarnamn. En lärare kan skriva ut klassens diplom med riktiga namn. Läraren skriver in namnen vid utskriften, och vi sparar dem inte.

De enda id-handlingar vi någonsin har är åldersbevis som skickas till oss för att en människa ska kontrollera dem. Vi raderar dem så fort vi har beslutat (se ”Åldersbevis” nedan).

Det du måste ge oss. För att skapa ett konto behöver vi din e-postadress, ett lösenord eller en inloggningslänk och ditt födelsedatum. Om du är för ung för att själv samtycka i ditt land behöver vi också att din förälder eller vårdnadshavare säger ja. Utan det kan vi inte öppna något konto åt dig. Allt annat bestämmer du själv.

Ålderskontroll i Storbritannien, Australien och Brasilien. Om du går med från något av de här länderna behöver du också göra en ålderskontroll hos Didit.

## 3. Varför vi använder dem

**I korthet**

- För att sköta ditt konto och visa dina verk för läsare.
- För att hålla människor trygga, genom ålderskontroller, föräldrars samtycke och moderering, där kontroll av bilder kan ingå.
- Vi använder dina uppgifter för att ge dig tjänsten du har skaffat, för att lagen kräver det eller för att hålla {{productName}} tryggt. Några frivilliga extrafunktioner kräver ditt samtycke. Varje användning och skälet till den står här nedanför.

**Hela texten**

Lagen säger att vi behöver ett giltigt skäl, en ”rättslig grund”, för varje sätt vi använder dina uppgifter på. Det här är skälen vi använder:

- Avtal: vi behöver uppgifterna för att ge dig det du har skaffat.
- Rättslig förpliktelse: en lag säger att vi ska använda uppgifterna.
- Samtycke: du, eller din förälder eller vårdnadshavare, har sagt ja.
- Berättigat intresse: vi har ett bra skäl att använda uppgifterna, och dina rättigheter väger inte tyngre. Du kan invända.
- Grundläggande intressen: vi behöver skydda någons liv eller säkerhet.

Här är varje användning och skälet till den.

Sköta ditt konto och visa dina verk. Det omfattar:

- att skapa ditt konto, och ge dig gratis Pro om du har det;
- att visa dina berättelser, kommentarer och inlägg för de läsare som dina inställningar tillåter;
- meddelanden, notiser, ditt bibliotek och dina inställningar.

Rättslig grund: avtalet mellan oss. Det här är det du skaffade när du godkände villkoren (GDPR artikel 6.1 b). Om du är för ung för att själv samtycka i ditt land måste din förälder eller vårdnadshavare också säga ja.

Ditt födelsedatum. Vi använder det för att åldersreglerna ska gälla från rätt dag. Reglerna avgör vilka berättelser du kan se och när skydden för den som är under 18 år gäller. Där ditt land kräver det avgör de också om en förälder eller vårdnadshavare måste säga ja. Vi frågar efter hela datumet eftersom ett årtal inte räcker för att veta exakt vilken dag du fyller 13, 16 eller 18.

Rättslig grund: avtalet med dig (GDPR artikel 6.1 b) och våra rättsliga förpliktelser att skydda minderåriga (GDPR artikel 6.1 c; förordningen om digitala tjänster, artikel 28).

Kontrollera din ålder. Lagen kräver en riktig ålderskontroll i Storbritannien, Australien och Brasilien. Om du går med från något av de här länderna kontrollerar Didit din ålder. Vi sparar resultatet, hur kontrollen gjordes och när. I andra länder tas ingen selfie. Vi använder födelsedatumet du anger. Om vi har goda skäl att tro att det är falskt ber vi dig om ett åldersbevis (villkoren, avsnitt 2).

Rättslig grund: vår rättsliga förpliktelse i de länderna. För uppskattningen från en selfie är det ditt uttryckliga samtycke på Didits skärm (GDPR artikel 9.2 a).

Åldersbevis. Ibland behöver vi kontrollera din ålder för hand. En ålderskontroll kanske inte stämmer med födelsedatumet du angav. Eller så har vi goda skäl att tro att ett födelsedatum är falskt. Då öppnar vi ett supportärende och ber dig om ett åldersbevis. Tills vi har beslutat kan du bara läsa.

Vi ber också om ett åldersbevis om du berättar för oss att ditt födelsedatum är fel, datumet på ditt konto säger att du är under 18 år och det rätta datumet gör dig äldre. Medan vi kontrollerar det kan du använda ditt konto som förut.

Du kan skicka ett pass, ett id-kort eller ett födelsebevis. Alla officiella dokument som visar ditt födelsedatum går bra, eftersom inte alla i din ålder har ett id-kort. Skicka hela dokumentet, utan att täcka över eller skära bort något, så att vi kan se att det är äkta.

Om du inte har något dokument kan en förälder eller vårdnadshavare hjälpa till. Du ger oss deras e-postadress och vi skickar dem en privat länk. De skickar sin egen id-handling och ditt födelsebevis. Vi använder båda bara för att bekräfta din ålder och att de är din förälder eller vårdnadshavare. Reglerna om radering här nedanför gäller också deras filer.

En person i vårt team kontrollerar det. Vi tittar bara på ditt födelsedatum och på om dokumentet är äkta. Vi kopierar inget annat från det, och vi använder det bara för att bekräfta din ålder. Vi raderar filen så fort vi har beslutat, senast inom 30 dagar. Vi sparar bara resultatet, datumet och vem som beslutade.

Om vi rättar ditt födelsedatum sparar vi det nya datumet på ditt konto. Teamets logg har kvar det gamla och det nya datumet i 3 år.

Rättslig grund: vår rättsliga förpliktelse att skydda minderåriga (GDPR artikel 6.1 c; förordningen om digitala tjänster, artikel 28) och avtalet med dig (GDPR artikel 6.1 b).

Medlemmar som gick med före den 12 december 2026. Nästa gång du loggar in frågar vi efter hela ditt födelsedatum. Vi ber dig också att bekräfta din e-postadress om du inte har gjort det. Vi sparar året och månaden bredvid det fullständiga datumet, eftersom några av våra åldersregler bara läser dem.

En förälders eller vårdnadshavares samtycke för den som är för ung för att själv samtycka i sitt land. Vi ber om det, dokumenterar det och jämför en förälders begäran med det. Rättslig grund: lagen kräver att vi har det och att vi kan visa att vi har fått det.

Föreslå skribenter för andra läsare. Vi visar ditt användarnamn eller din pseudonym, din avatar och dina publicerade berättelser i listor som Nya skribenter på väg upp och Skribenter att följa. Vi gör det bara när ”Föreslå mig och mina berättelser för andra” är på i Inställningar › Integritet. Det är på från början för vuxna och av för den som är under 18 år.

Om du är för ung för att själv samtycka i ditt land måste din förälder eller vårdnadshavare också säga ja. Det är skilt från samtycket till kontot, och de kan ta tillbaka det när som helst.

Rättslig grund: för vuxna vårt berättigade intresse av att hjälpa läsare att hitta skribenter. Du kan stänga av det när som helst. För medlemmar under 18 år ditt samtycke, eftersom du själv slår på det. Om du är för ung för att själv samtycka i ditt land krävs också din förälders eller vårdnadshavares samtycke.

Hålla människor trygga. Vi läser anmälningar, modererar, varnar, stänger av tillfälligt, skickar motiveringar och hanterar överklaganden. När någon anmäler något, eller när vi öppnar ett ärende om det på något annat sätt, sparar vi en kopia av texten så som den var i det ögonblicket. Om texten ändras eller raderas senare kan vårt team fortfarande se vad som anmäldes. För en berättelse sparar vi titeln, baksidestexten och inställningarna, inte kapitlen. Vi kontrollerar också bilder när de laddas upp, när den kontrollen är på. Rättslig grund: våra rättsliga förpliktelser enligt EU:s regler för plattformar. Det är också vårt berättigade intresse av att hålla {{productName}} tryggt, särskilt för unga.

Skydda någon som är i fara. Om någons liv eller säkerhet är i fara kan vi dela det som behövs med polisen eller räddningstjänsten. Rättslig grund: vår rättsliga förpliktelse att anmäla hot mot liv eller säkerhet, och att skydda någons grundläggande intressen.

Ip-adresser till polisen. Om vårt team bekräftar en misstänkt sexuell bild av ett barn sparar vi ip-adresserna vi har för det kontot, så att polisen kan ta reda på vem som använde dem. Rättslig grund: vårt berättigade intresse av att skydda barn.

Konton som vi har stängt med en spärr. Vi döljer kontot och allt i det för alla utom vårt team. Vi sparar det som bevis i 12 månader, så att vi kan svara på ett överklagande. Vi sparar också e-postadressen i omkodad form, så att den inte kan användas för att gå med igen medan spärren gäller.

När vi stänger ditt konto mejlar vi dig en länk till en kopia av dina uppgifter, med dina berättelser i. Du behöver inte be om den. Av det du har skapat utelämnar vi bara det som är olagligt att dela. Vi berättar vad vi har utelämnat och varför. Kopian innehåller inte heller uppgifter om andra personer, våra interna anteckningar eller vissa uppgifter om säkerhet och trygghet. De saknas i alla nedladdningar av uppgifter. Om lagen eller ett polisärende gör att vi måste vänta skickar vi kopian senare. Om du aldrig bekräftade din e-postadress kan du skriva till oss från den adressen, så skickar vi dig länken. Länken fungerar i upp till 7 dagar. Om den inte fungerar längre, be oss om en ny. Rättslig grund för kopian: vårt avtal med dig, villkoren.

Vi raderar dina berättelser, kommentarer, foruminlägg och meddelanden och din profil 12 månader efter att spärren började. Vi mejlar dig 30 dagar innan. Avsnitt 5 nämner två fall där vi raderar dem efter 30 dagar. Om du ber oss att radera dem tidigare skickar vi dig kopian först och raderar dem inom en månad från att du bad om det. När vi har raderat dem kan vi inte ta tillbaka dem, inte ens om du får rätt i ett överklagande. Vi sparar spärren, ärendet om den och den omkodade e-postadressen längre. Vi sparar också de uppgifter som avsnitt 5 räknar upp med en egen tidsgräns. Om lagen kräver att vi sparar något längre sparar vi bara det.

Om vi häver spärren raderar vi den omkodade adressen och du kan radera kontot. Du kan invända mot det vi sparar. Då tittar en människa på dina skäl och svarar dig. Rättslig grund för det vi sparar: vårt berättigade intresse av att hålla personer med en spärr ute och av att kunna visa varför vi stängde kontot.

Förelägganden från myndigheter. Vi agerar på avlägsnandeordrar och andra förelägganden, och sparar borttaget innehåll så som lagen kräver. Rättslig grund: rättslig förpliktelse.

Säkerhet och att stoppa spam. Omkodade ip-adresser, ip-adressen för varje inloggning, gränser för inloggning och gränser mot spam. Rättslig grund: vårt berättigade intresse av att hålla konton och {{productName}} säkra.

Se till att appen fungerar. Anteckningarna om appens begäranden (ovan), för att hitta och rätta fel och för att spåra ett problem du berättar om. Rättslig grund: vårt berättigade intresse av en app som fungerar.

Ditt land. Vi frågar inte efter det. Vi läser av det från din anslutning när du skapar ditt konto, och vi läser aldrig av exakt var du är. Det avgör vilka åldrar som gäller för dig: åldern för att gå med, och åldern då en förälder eller vårdnadshavare måste säga ja för den som är yngre. Vi använder det också för att dölja berättelser som inte är tillgängliga där du är. Och vi räknar läsningar, gilla-markeringar, kommentarer och medlemmar per land, som summor.

Rättslig grund: vår rättsliga förpliktelse att följa åldersreglerna där du bor. För de andra användningarna är det vårt berättigade intresse av att respektera upphovsrätten och visa vad som är populärt i varje land.

Din provins eller delstat, bara i Kanada och USA. Vissa provinser och delstater har egna åldersregler (se ”Åldersgränser per land”). När du skapar ditt konto där läser vi av din provins eller delstat från din anslutning, så att rätt åldrar gäller. Vi läser aldrig av exakt var du är. Vi sparar den bara om platsen har egna åldersregler, och vi använder den inte till något annat.

Ibland kan vi inte avgöra vilken provins eller delstat du är i. Då gäller de strängaste åldrarna i det landet:

- i Kanada måste en förälder eller vårdnadshavare säga ja om du är under 14 år;
- i USA kan du inte gå med om du är under 14 år. En förälder eller vårdnadshavare måste säga ja om du är under 18 år.

Om vi har fått fel, skriv till oss så rättar vi det. Rättslig grund: vårt berättigade intresse av att följa ålderslagarna på platsen där du bor och skydda minderåriga.

Svara dig. Vi svarar på supportfrågor och begäranden om uppgifter. Rättslig grund för support: avtalet mellan oss (GDPR artikel 6.1 b). Rättslig grund för begäranden om uppgifter: vår rättsliga förpliktelse att svara på begäranden om dina uppgifter.

Lärarmärken och diplom. Vi kontrollerar att du undervisar, och skriver ut diplom med din pseudonym eller ditt användarnamn. Rättslig grund: ditt samtycke för Lärarmärket; avtalet med dig för diplom (GDPR artikel 6.1 b).

Behålla foruminlägg efter att ett konto har raderats. För att konversationerna fortfarande ska gå att förstå finns inläggen kvar under ”Raderat konto”. Rättslig grund: vårt berättigade intresse av att diskussioner går att läsa. Du kan be oss att ta bort personliga uppgifter i dem.

Spara uppgifter om det blir en tvist. Vi sparar anmälningar och beslut en begränsad tid efter att de har avslutats. Rättslig grund: vårt berättigade intresse av att kunna visa vad som hände om ett beslut ifrågasätts.

Räkna vad som fungerar. Vi räknar det här som summor, utan cookies och utan att spåra någon:

- publicerade verk, kapitel och kommentarer;
- läsningar och utlästa kapitel;
- nya konton, aktiva medlemmar och läsare som kommer tillbaka;
- skribenter som lägger till ord i sina kapitel, och hur många ord de lägger till tillsammans;
- minuter i appen och minuter av läsning.

För att räkna aktiva medlemmar sparar vi ett datum per medlem: den senaste dagen du använde appen. Varje ny dag ersätter den gamla, så datumet blir aldrig en lista över dagar eller sidor. Vi raderar datumet 35 dagar efter ditt senaste besök.

För att räkna skribenter och ord använder vi alla medlemmars skrivdagar. Vi sparar bara summorna, och summorna visar aldrig vem som skrev. Vi kan visa en månads summor på våra sidor, men bara när minst fem medlemmar skrev den månaden.

Vi räknar också hur många medlemmar varje land har. Vi kan visa den summan på våra sidor, bara för länder med fem medlemmar eller fler. I summan ingår medlemmar i alla åldrar, och den visar aldrig någons namn eller ålder.

Rättslig grund: vårt berättigade intresse av att veta hur det går för {{productName}} och visa det.

Radera konton som ingen använder. För det sparar vi ett andra datum, skilt från det ovan: den senaste dagen du loggade in eller använde appen. Varje ny dag ersätter den gamla. Vi sparar datumet så länge du har ett konto. Så länge ingen använder ett konto händer det här:

- vi mejlar en påminnelse en gång om året, och var 3:e månad under det femte året;
- efter 5 år mejlar vi dig att kontot stängs om 30 dagar;
- den dag det stängs mejlar vi en länk för att ladda ner en kopia av dina uppgifter. Länken fungerar i 14 dagar från den dagen, och du måste logga in för att använda den;
- sedan raderar vi kontot och allt i det, på samma sätt som när du raderar det själv.

För att behålla kontot loggar du in och använder webbplatsen när som helst innan dess. Det räcker inte att bara ladda ner kopian. Rättslig grund: vi sparar personuppgifter bara så länge de behövs (GDPR artikel 5.1 e).

Berättelsearkivet. När vi raderar ett oanvänt konto sparar vi dess berättelser, kapitel och Story Atlas (inte bilder) i ett privat arkiv i 5 år till. Vi gör det för att skribenten ska kunna få tillbaka dem. Ingen läser arkivet, inte heller vårt team. Inget arkiveras när du raderar ditt konto själv.

Tillsammans med berättelserna sparar vi det som gör att vi kan känna igen skribenten: födelseåret, pseudonymen och användarnamnet. Vi sparar också e-postadressen i omkodad form (ett hashvärde), aldrig själva adressen.

För att få tillbaka berättelserna öppnar du ett nytt konto med samma e-postadress och bekräftar den. Sedan anger du födelseåret och dessutom pseudonymen, användarnamnet eller titeln på en berättelse. Efter tre felaktiga försök låses formuläret i en dag.

Vi raderar arkivet efter 5 år. Vi raderar det tidigare om berättelserna hämtas tillbaka, om du ber oss om det eller om {{productName}} stängs. Rättslig grund för arkivet: vårt och skribentens berättigade intresse av att verken inte går förlorade (GDPR artikel 6.1 f). Du kan invända när som helst.

Förslag utifrån läsning. När du läser ut en berättelse kan den räknas in i ”Liknande berättelser”. Listan visar berättelser som minst 5 av samma läsare har läst ut. Den använder summor utan namn. Sidan Läs visar också ”För att du har läst”, utifrån berättelserna du har läst ut. Det är på för vuxna och av för den som är under 18 år. Du kan stänga av det eller slå på det i Inställningar › Integritet. Rättslig grund: vårt berättigade intresse. Medlemmar under 18 år väljer själva om de vill slå på det.

Din tidszon och dina läsdagar. Vi använder din tidszon för tysta timmar, påminnelser, tiderna i dina mejl och ditt läsdiagram. Vi använder den inte till något annat. Om vi inte känner till den använder vi den huvudsakliga tidszonen i ditt land. Om du ber oss att räkna dina läsdagar, med eller utan svit, sparar vi också hur många minuter du läser varje dag, ditt dagliga mål och tiden för din påminnelse. Ingen annan medlem kan se det. Rättslig grund: avtalet med dig. För de tysta timmarna som skyddar medlemmar under 18 år är det vårt berättigade intresse av att de får vila på natten.

Dina skrivdagar. Vi visar dig vilka dagar du skrev och hur långt du har kommit i din skrivmånad. Rättslig grund: avtalet med dig.

Skriver just nu. Din avatar kan synas i raden ”skriver just nu” på startsidan om:

- du är 18 år eller äldre;
- din profil är öppen för alla;
- du har sparat eller publicerat ett kapitel de senaste 7 dagarna.

Varje ansikte leder till en profil. Raden visar aldrig vad någon skriver, och siffran bredvid är en summa. När ingen har skrivit visas inte raden. De du har blockerat ser dig aldrig där. Vi visar aldrig någon under 18 år.

Det är på för vuxna. Du kan stänga av det när som helst i Inställningar › Integritet (”Visa mig i Skriver just nu”). Vi lagrar inget nytt för det utöver det valet. Rättslig grund: vårt berättigade intresse av att visa att verkliga människor skriver här. Du kan invända genom att stänga av det.

Lösennycklar. Med en lösennyckel loggar du in med ditt fingeravtryck, ditt ansikte eller ditt skärmlås i stället för ett lösenord. Om du lägger till en sparar vi bara dess offentliga nyckel och ett namn på den. Den offentliga nyckeln är en kod som gör att vi kan kontrollera att det är du, och den kan inte användas för att logga in. Namnet gör att du kan skilja dina lösennycklar åt. Ditt fingeravtryck, ansikte eller skärmlås lämnar aldrig din enhet.

Inloggningslänkar och koder. Om du loggar in med en länk eller en kod mejlar vi den till ditt kontos adress via Brevo. Den fungerar en gång och slutar gälla efter en timme.

Där vi utgår från ett berättigat intresse kan du invända, så som vi förklarar i ”Dina rättigheter”.

Ta tillbaka samtycke. Vi utgår från ditt samtycke bara för frivilliga extrafunktioner. Du kan ta tillbaka det när som helst genom att skriva till {{privacyEmail}} eller via Kontakta oss. Det vi gjorde innan du tog tillbaka det är fortfarande lagligt. Om du vill att vi slutar använda dina uppgifter för att sköta ditt konto raderar du kontot.

För ung för att själv samtycka i ditt land. Var du bor avgör från vilken ålder du själv kan samtycka till hur dina uppgifter används. Den är 16 år i Rumänien. ”Åldersgränser per land” räknar upp de andra länderna. Om du är yngre måste en förälder eller vårdnadshavare också säga ja. Vi mejlar dem en länk. Tills de säger ja kan du bara läsa. En förälder eller vårdnadshavare kan ta tillbaka sitt samtycke när som helst. Då kan du bara läsa, och vi berättar för er båda vad som händer sedan.

Skydd för den som är under 18 år. Om du är under 18 år har dina inställningar från början de mest privata valen. Vuxna kan aldrig skicka meddelanden till någon under 16 år. Om du är 16 eller 17 år är meddelanden från vuxna avstängda om du inte slår på dem, och bara du kan göra det. Inget på {{productName}} berättar för en vuxen hur gammal du är. Du får inga reklammejl, och tysta timmar gäller för notiser.

Automatiska beslut. Vi låter aldrig en dator ensam fatta ett beslut om dig som har rättsliga eller liknande allvarliga följder. Vissa saker är delvis automatiska, och det finns alltid en människa att vända sig till:

- Ålderskontrollen. Didits uppskattning från en selfie avgör vilken åldersgrupp du hör till. Om resultatet är fel kan du be någon i vårt team att kontrollera din ålder. De kan be dig om ett åldersbevis.

Det här gör vi aldrig. Vi säljer inte dina uppgifter. Vi använder dem inte för att välja annonser, inte för någon. Bara ”För att du har läst” ger dig förslag utifrån berättelserna du har läst ut. ”Liknande berättelser” använder bara summor utan namn. Ett och samma reglage stoppar båda från att använda berättelserna du läser ut (se ”Förslag utifrån läsning”).

## 4. Vem mer ser dem

**I korthet**

- Didit, för ålderskontrollen.
- Företagen som lagrar {{productName}} och skickar våra mejl, vart och ett med ett avtal med oss. De flesta finns i EU.
- Vi använder inte dina uppgifter för att välja annonser.

**Hela texten**

Andra människor på {{productName}}. De läsare som dina inställningar och åldersgränser tillåter ser det du publicerar, under din pseudonym eller ditt användarnamn. De du skriver till ser dina meddelanden. Medlemmar i ett rum eller en klass ser det du publicerar där, och din lärare ser det du delar med klassen. Om du är vuxen och inte har stängt av det kan besökare se att du skriver just nu (avsnitt 3). De ser aldrig vad du skriver där.

Skribenter ser sina läsare bara som summor. Under fem läsare ser de ”färre än 5”. Ingen annan ser din e-postadress, din ålder, ditt födelsedatum eller resultatet av din ålderskontroll.

Sökmotorer och AI-verktyg. Sökmotorer och AI-verktyg, till exempel AI-sök, kan öppna två saker, så att människor kan hitta dem:

- förstasidorna för publicerade berättelser (titel, pseudonym, baksidestext och taggar);
- profilerna för medlemmar som är 18 år eller äldre.

De företagen sparar och använder det de läser enligt sina egna regler. De kan inte öppna texten i dina kapitel, profiler för medlemmar under 18 år, dina meddelanden eller dina läslistor. Vi ger aldrig dina texter till någon för att träna AI. Rättslig grund: vårt berättigade intresse av att hjälpa läsare att hitta berättelser och skribenter (GDPR artikel 6.1 f).

Vårt team. Bara de i teamet som behöver dina uppgifter för sitt arbete kan se dem. Vi loggar när de öppnar något känsligt, till exempel din fullständiga e-postadress, ett anmält meddelande, en bild som hålls tillbaka eller ditt åldersbevis. De läser privata meddelanden bara när meddelandena är en del av en anmälan eller när lagen kräver det. När en människa kontrollerar din ålder ser den personen i teamet ditt födelsedatum och de åldersbevis du skickar. Ingen annan i teamet gör det.

Företag som arbetar åt oss. De här företagen hanterar uppgifter enligt våra instruktioner, med ett avtal som skyddar dem (ett personuppgiftsbiträdesavtal). Bara Didit använder också vissa uppgifter för ett eget syfte, och deras rad här nedanför säger vilka:

- Didit (ålderskontroll). Vårt avtal är med Didit Identity, Inc., ett företag i USA. Själva kontrollen görs i EU (Irland) och lagras där. Didit behandlar selfien för att kontrollera din ålder och sparar bara det som vårt avtal med dem tillåter. Didit använder också vissa uppgifter från kontrollerna för att förhindra bedrägerier, i en form som döljer vem du är. För den användningen ansvarar Didit, inte vi.
- Supabase (vår databas, inloggning och fillagring), i EU (Irland).
- Cloudflare (lagring av webbplatsen, genom Cloudflare Pages), ett amerikanskt företag som omfattas av EU–US Data Privacy Framework.
- Brevo (skickar våra mejl), i EU.
- Google Workspace (vår e-postlåda). Google får mejlen du skickar till oss. Företaget omfattas av EU–US Data Privacy Framework.

- Cloudflare Workers AI (smart sökning). När du söker gör Cloudflare om dina sökord till siffror. Det gör samma sak med berättelsernas offentliga titlar, baksidestexter och taggar. Då kan vi hitta berättelser som betyder samma sak, även när orden är andra eller felstavade. Cloudflare gör det bara åt oss, sparar ingenting och tränar aldrig på det. För sökningen skickar vi aldrig kapiteltext, privata meddelanden eller något om dig. Cloudflare omfattas av EU–US Data Privacy Framework.
- Cloudflare Workers AI (översättning av anmälningar). När våra moderatorer inte kan läsa språket i en anmälan kan de låta en maskin översätta texten. Cloudflare får den anmälda texten, anteckningarna från dem som anmälde den och en eventuell överklagan. Om ett privat meddelande blir anmält får Cloudflare också upp till fem meddelanden före det. Vi lägger inte till användarnamn, men texten kan innehålla namn som människor har skrivit. Cloudflare gör det bara åt oss och tränar aldrig på texten. Cloudflare sparar inte texten, om inte lagen eller företagets egna villkor kräver det. Det är alltid en människa som fattar beslutet. Cloudflare omfattas av EU–US Data Privacy Framework.

Tjänster du väljer att använda. När du loggar in med Google, Microsoft eller Discord får det företaget uppgifter enligt sina egna integritetsregler. Inget laddas från dem förrän du trycker på deras knapp.

Skolor. Om du är med i ett klassrum får skolan de uppgifter som läraren hanterar för klassen, till exempel betyg och synpunkter.

Din förälder eller vårdnadshavare. Om du är för ung för att själv samtycka i ditt land får de begäran om samtycke och kan be om dina uppgifter åt dig.

Myndigheter. Vi delar uppgifter med myndigheter bara när lagen kräver det, eller när någons liv eller säkerhet är i fara. Det kan vara polisen, åklagare, domstolar, PTS (heter Digitaliseringsmyndigheten från och med den 1 januari 2027), IMY eller andra.

Rådgivare. Våra jurister och revisorer, när de behöver uppgifterna för att ge oss råd, med tystnadsplikt.

Uppgifter utanför EU. De flesta av dina uppgifter stannar i EU. Cloudflare omfattas av EU–US Data Privacy Framework, en uppsättning dataskyddsregler som amerikanska företag ansluter sig till. Vi skickar uppgifter utanför EU bara i två fall:

- Europeiska kommissionen har beslutat att landet skyddar uppgifter ordentligt;
- företaget har skrivit under kommissionens standardavtalsklausuler, som är fasta regler för att skydda uppgifter.

Du kan be oss om en kopia av de här skyddsåtgärderna på {{privacyEmail}}.

Ålderskontroller utanför EU. Didit är ett företag i USA, men det gör ålderskontrollen i EU (Irland). Några av Didits egna leverantörer, till exempel för e-post och felrapporter, finns i USA. När de hanterar personuppgifter använder Didit EU–US Data Privacy Framework eller kommissionens standardavtalsklausuler.

Annonser. Vi använder inte dina uppgifter för att välja annonser, inte för någon.

## 5. Hur länge vi sparar dem

**I korthet**

- Varje slags uppgift har sin egen tidsgräns, som står här nedanför. Anmälningar sparas i 3 år efter att de har avslutats.
- När du raderar ditt konto raderar vi dina uppgifter och dina berättelser, utom det som lagen säger att vi måste spara och de uppgifter om människors trygghet som står i listan nedan. Dina foruminlägg finns kvar och visas som ”Raderat konto”.
- Om ingen använder ett konto på 5 år mejlar vi dig och stänger det 30 dagar senare. Vi raderar det på samma sätt 14 dagar efter det. Berättelserna ligger kvar i ett privat arkiv i 5 år till.

**Hela texten**

Vi sparar uppgifter bara så länge vi behöver dem. Sedan raderar våra system dem automatiskt.

Ditt konto

- Uppgifter om konto och profil: så länge du har ett konto. När du raderar ditt konto stänger vi det direkt och raderar det för gott efter 14 dagar, om du inte ändrar dig.
- Innehållet och profilen i ett konto som är avstängt med en spärr: 12 månader efter att spärren började (30 dagar i de två fallen nedan), eller inom en månad om du ber oss att radera dem. Medan ett överklagande, ett ärende eller ett föreläggande från en myndighet är öppet väntar vi med det som det gäller. Om spärren är äldre än den här versionen av policyn börjar de 12 månaderna den dag då versionen publiceras.
- Spärren, ärendet om den och den omkodade e-postadressen: 3 år efter att spärren började, eller efter att vi har beslutat om ditt överklagande om det är senare. Om vi har bekräftat en sexuell bild av ett barn: 5 år. Om vi stängde kontot bara för att du inte skickade ett åldersbevis: 12 månader. Sedan raderar vi dem.
- Uppgiften om att du godkände villkoren och den här policyn, med version och datum: vi sparar den som bevis även efter att ditt konto har raderats. Vi raderar den när ingen längre kan ställa rättsliga krav som gäller den.
- Ditt användar-id ges aldrig till någon annan, inte ens efter att ditt konto har raderats.
- Konton som aldrig blir klara: om du inte bekräftar din e-postadress påminner vi dig efter 7 dagar. Efter 30 dagar raderar vi kontot och allt i det.
- I ett land där lagen kräver ålderskontrollen raderar vi kontot och allt i det om ingen kontroll har godkänts inom 14 dagar och du inte har skickat ett åldersbevis. Om du har skrivit något på {{productName}} mejlar vi dig först och väntar minst 7 dagar efter det mejlet. I andra länder stänger vi kontot om vi ber om ett åldersbevis för att vi tror att ditt födelsedatum är falskt och du inte skickar det inom 14 dagar. Vi raderar det, spärren och den omkodade e-postadressen efter 12 månader. Vi raderar också kontot och allt i det om en förälder eller vårdnadshavare inte säger ja inom 14 dagar. Även här gäller att vi mejlar dig först och väntar minst 7 dagar efter det mejlet om du har skrivit något. Om en förälder eller vårdnadshavare säger nej raderar vi det direkt.
- För ett konto som vi har stängt raderar vi innehållet och profilen efter 30 dagar i två fall. Antingen har vi goda skäl att tro att du inte är gammal nog att gå med i ditt land, eller så måste en förälder eller vårdnadshavare säga ja och har inte gjort det. Vi skickar dig kopian först. Det här gäller inte nya konton som väntar på svar från en förälder eller vårdnadshavare: för dem gäller de 14 dagarna ovan.
- De 14 dagarna för ålderskontrollen börjar när du går med. De börjar om ifall du flyttar till ett land där lagen kräver kontrollen, eller när vi ber dig om ett åldersbevis. Om en förälder eller vårdnadshavare ska skicka beviset väntar vi tills deras länk har gått ut.
- Om du inte är gammal nog att gå med i ditt land sparar vi inget av det du skrev in.

Ålderskontroll

- Ditt resultat, hur kontrollen gjordes och datumet: så länge du har ett konto.
- Den tillfälliga kopplingen mellan ditt konto och din session hos Didit: raderas så fort resultatet kommer.
- Hos Didit: vi raderar kontrollen, med fotot, så fort vi har resultatet. Didit raderar allt som är kvar senast efter 30 dagar.

En förälders eller vårdnadshavares samtycke

- Uppgiften om samtycket: så länge kontot finns. Den säger vem som sa ja, när, vilken e-postadress det skickades till och vilken version av den här policyn de såg.

Det du skapar

- Berättelser, kapitel, kommentarer och bilder: tills du raderar dem, eller tills ditt konto raderas. Det som har raderats tas bort från våra system inom 30 dagar. Kopian av en anmäld text kan sparas längre (se ”Trygghet” nedan).
- Foruminlägg: de finns kvar efter att ditt konto har raderats, under ”Raderat konto”, tills en moderator eller rummet tar bort dem.
- Poäng i en klass, och anteckningen om vilka kapitel du öppnade där: raderas 30 dagar efter att klassen har arkiverats, eller när du lämnar klassen.
- Privata meddelanden: raderas när båda har raderat konversationen.
- Kopior i säkerhetskopior: skrivs över inom 30 dagar.

Trygghet

- Anmälningar, med namn och e-postadress till den som anmälde: 3 år efter att anmälan har avslutats, sedan raderas de.
- Modereringsbeslut, motiveringar och överklaganden: 3 år efter att ärendet har avslutats, sedan raderas de.
- Kopian av en anmäld text, så som den var när någon anmälde den eller när ärendet öppnades: om vi vidtog en åtgärd, 3 år efter att ärendet har avslutats. Om vi inte vidtog någon åtgärd, 6 månader efter att ärendet har avslutats, eller tills vi har beslutat om ett överklagande om det är senare. Sedan raderar vi den. Vi sparar kopian även om du ändrar eller raderar texten eller ditt konto. Anmälda privata meddelanden, spärrar, ärenden om barns säkerhet och terrorisminnehåll har egna tidsgränser i den här listan.
- Anmälda privata meddelanden, med upp till 20 meddelanden före varje: 3 år efter att vi har beslutat, sedan raderas de.
- Innehåll som har tagits bort efter en avlägsnandeorder om terrorisminnehåll: sparas i 6 månader, så som lagen kräver, om inte en myndighet ber om längre tid.
- Innehåll som ingår i ett öppet rättsfall: sparas tills fallet är avslutat.
- Bevis som sparas till polisen i ett ärende om ett barns säkerhet: så länge polisen eller en domstol behöver dem för ärendet. Sedan raderar vi dem.
- Anteckningar som vårt team lämnar om ditt konto: 3 år från att varje anteckning skrevs. Vi sparar uppgifterna om vad teamet har gjort lika länge.
- En misstänkt sexuell bild av ett barn: vi raderar själva bilden direkt och sparar den aldrig. Vi sparar bevisen i 5 år. Bevisen är ärendet, kontot och när bilden laddades upp och hittades. Där ingår också filens fingeravtryck (ett SHA-256-hashvärde, en kod som räknas ut från filen) och en moderators korta beskrivning till polisen. Vi sparar dem längre bara om polisen ber om dem inom den tiden. Ip-adresser har en egen gräns, under ”Säkerhet” nedan. Om vi senare kommer fram till att bilden inte visade detta raderar vi bevisen direkt, med ip-adresserna. Vi sparar dem bara om polisen har bett om dem. Om vi redan har berättat det för polisen berättar vi också för dem att vårt beslut var fel.

Säkerhet

- Anteckningarna om appens begäranden: 30 dagar.
- Den fullständiga ip-adressen som Supabase sparar för en inloggning: tills du loggar ut på den enheten. En misstänkt sexuell bild av ett barn är undantaget (nedan).
- Omkodade ip-adresser: raderas efter 30 dagar. En misstänkt sexuell bild av ett barn är undantaget (nedan).
- Ip-adresser som sparas till polisen, när vårt team bekräftar en misstänkt sexuell bild av ett barn: vi sparar de ip-adresserna, fullständiga och omkodade, i 12 månader. Vi sparar dem längre bara om polisen ber om dem inom den tiden. Bara de i teamet som arbetar med barns säkerhet kan se dem.
- Listan över enheter där du är inloggad: en enhet finns kvar på listan tills du loggar ut där eller loggar ut överallt. Listan försvinner när du raderar ditt konto.

Begäranden och support

- Filerna när du laddar ner dina uppgifter: raderas 7 dagar efter att de är klara.
- Dokumentation av begäranden om uppgifter: 3 år efter att begäran har avslutats. Den säger vad som begärdes, när, hur vi kontrollerade vem som frågade och vad vi skickade. Den innehåller inte filerna.
- Supportfrågor: 2 år efter att frågan har avslutats.

Frivilliga extrafunktioner

- Bevis för Lärarmärket: raderas så fort vi har kontrollerat det. Vi sparar bara hur du ansökte, vårt beslut, datumet och vem som beslutade.
- Åldersbevis: raderas så fort vi har beslutat, senast inom 30 dagar. Vi sparar bara resultatet, datumet och vem som beslutade. Om en förälder eller vårdnadshavare hjälpte till raderar vi deras e-postadress och länken inom 30 dagar efter att länken har använts eller gått ut.
- Din tidszon: bara den senaste, tills ditt konto raderas.
- Dina läsdagar: minuterna för varje dag raderas efter 14 dagar. Om du stänger av räkningen raderar vi minuterna, målet och tiden för påminnelsen direkt.
- Dina skrivdagar: 400 dagar. Om ditt konto raderas före det raderar vi dem samtidigt.
- Diplom: raderas när ditt konto raderas. Diplomets kod visar då ”inte längre tillgängligt”.

Uppgifter som lagen kräver att vi sparar

- Fakturor och räkenskaper, om sponsorer eller skolor betalar oss: 7 år efter slutet av det år de hör till. Den svenska bokföringslagen kräver det.

## 6. Dina rättigheter

**I korthet**

- Se dina uppgifter och ladda ner en fullständig kopia från Inställningar. Du kan öppna den i andra appar. Du får också dina berättelser som Word-filer.
- Rätta dem, radera dem eller invänd mot hur vi använder dem.
- Klaga hos IMY, den svenska dataskyddsmyndigheten, eller hos myndigheten där du bor.

**Hela texten**

Du har de här rättigheterna när det gäller dina uppgifter. Det är gratis att använda dem.

- Se dina uppgifter och få en kopia. I Inställningar kan du ladda ner allt du har lagt in på {{productName}}, och dessutom dina kontouppgifter och ditt användar-id. Andra appar kan läsa filen. Du kan också ladda ner dina berättelser som Word-filer, en per berättelse eller alla på en gång.
- Ta med dina uppgifter någon annanstans. Samma nedladdning ger dig dina uppgifter i en form som du kan flytta till en annan tjänst.
- Rätta dem. Det mesta kan du ändra själv i Inställningar. Fråga oss om allt annat.
- Radera dem. Du kan radera ditt konto och dess uppgifter från Inställningar, på vilken enhet som helst eller på webbplatsen. Du kan också radera enskilda berättelser, kommentarer och inlägg när som helst.
- Begränsa hur vi använder dem, till exempel medan vi kontrollerar ett klagomål från dig.
- Invända mot hur vi använder dem, där vi utgår från vårt berättigade intresse. Då slutar vi, om vi inte har starka skäl som lagen godtar.
- Ta tillbaka ditt samtycke när som helst. Se ”Varför vi använder dem”.
- Be att en människa tittar igen på alla beslut som har fattats med ett automatiskt verktyg.

Så frågar du. Använd Inställningar, Kontakta oss eller {{privacyEmail}}. Vi svarar inom en månad. Om en begäran är komplicerad kan vi behöva upp till två månader till. I så fall berättar vi det under den första månaden.

Om du frågar på annat sätt än från ditt konto kontrollerar vi först att du är den du säger att du är. Vi skickar en länk till ditt kontos e-postadress eller ber dig att logga in. Vi skickar aldrig dina uppgifter till någon annan adress.

Om du är för ung för att själv samtycka i ditt land. Du kan ladda ner dina egna uppgifter från ditt eget konto. En förälder eller vårdnadshavare kan också fråga åt dig; vi jämför dem med uppgiften om samtycket först.

Klagomål. Om du tycker att vi har gjort något fel, berätta det för oss först om du kan. Du kan alltid klaga hos Integritetsskyddsmyndigheten (IMY), den svenska dataskyddsmyndigheten (imy.se). Du kan också klaga hos myndigheten där du bor eller arbetar, till exempel ANSPDCP i Rumänien (dataprotection.ro).

## 7. Cookies och lagring

**I korthet**

- Inga spårningscookies.
- Vi lagrar bara det som appen behöver för att fungera på din enhet, till exempel för att hålla dig inloggad. Därför finns det ingen cookieruta.

**Hela texten**

Vi använder inga spårningscookies, och vi låter ingen annan spåra dig genom {{productName}}.

Det vi lagrar på din enhet. Bara det som {{productName}} behöver för att fungera, för att du har bett om att få använda det. Inget av det är en cookie. Din inloggning och svaren du ger innan du öppnar vissa berättelser skickas till våra servrar med varje begäran, så att vi vet vad vi ska visa dig. Resten finns kvar på din enhet tills du skickar det, eller tills vi sparar det på ditt konto:

- auth-session: håller dig inloggad. Tills du loggar ut.
- interface-language: språket du har valt. Tills du ändrar det.
- theme-preference, theme-look-choice och theme-shown-look: ljust läge eller nattläge och utseendet du har valt, så att sidan öppnas med det. Tills du ändrar dem.
- high-contrast och less-motion: dina val för visningen. Tills du ändrar dem.
- tmc-reading-settings: dina läsinställningar, till exempel textstorlek och typsnitt. Tills du ändrar dem.
- story-reading-language: språkversionen du har valt för en berättelse. Tills du rensar webbläsarens lagring.
- remembered-… (en post för varje slags plats): var du var i en berättelse eller dess Story Atlas, så att den öppnas där igen. Vi sparar högst 200 platser av varje slag. Tills du rensar webbläsarens lagring.
- recent-searches: dina senaste sökningar, som bara visas för dig. Tills du rensar dem.
- story-list-sort: hur du har sorterat en lista med berättelser. Raderas när du stänger fliken.
- path-after-sign-up: sidan du ska komma tillbaka till när du har skapat ett konto. Raderas när du är tillbaka.
- visitor-said-adult: att du har sagt att du är 18 år eller äldre innan du öppnade en berättelse med 18+ utan att vara inloggad. Tills du rensar webbläsarens lagring.
- forum-thread-draft:… och writing-drafts: en forumtråd eller ett kapitel som du inte har skickat klart. Inget går förlorat om anslutningen bryts. Raderas när det har nått oss.
- tmc-atlas-visits, atlas-storyline-view och atlas-tree-swipe-seen: vilka tips i Story Atlas du har sett och vilken vy du har valt. Tills du rensar webbläsarens lagring.
- website-content:…: den senaste kopian av en webbsida du öppnade, som visas om sidan inte går att ladda. Tills en nyare kopia ersätter den.
- reader-counted-chapters, forum-counted-threads och tmc-atlas-visit-counted: att det här besöket redan har räknat ett kapitel, en tråd eller ett besök i Story Atlas. Då räknar vi inget två gånger. Raderas när du stänger fliken.
- closed-notices: meddelandena du har stängt högst upp på sidan. Tills du rensar webbläsarens lagring.
- offer-banner-hidden: erbjudandet du har stängt högst upp på sidan. Tills du rensar webbläsarens lagring.
- joinPrompt.visit och joinPrompt.notNow: om vi redan har frågat om du vill gå med, och att du svarade ”Inte nu”. Då frågar vi dig inte för ofta. Den första raderas när du stänger fliken. Den andra finns kvar tills du rensar webbläsarens lagring.
- kept-sketch: det du skrev i den lilla editorn på startsidan, så att det blir ett utkast i ditt nya konto. Raderas när du skapar ett konto. Vi använder det inte efter 30 dagar.
- reading-place-before-sign-in: var du var i en berättelse innan du loggade in, så att den hamnar i ditt bibliotek. Raderas när du har loggat in. Vi använder det inte efter en dag.
- social-sign-up-answers: dina svar när du skapar ett konto, även ditt födelsedatum, medan du är hos Google, Microsoft eller Discord. Raderas när du kommer tillbaka eller stänger fliken.
- visitor-said-mature och visitor-said-historical: att du har gått med på att öppna en berättelse med innehåll för vuxna eller ett historiskt dokument utan att vara inloggad. Raderas när du stänger fliken.
- finish-account-shown-…: att vi har visat dig sidan ”Gör klart kontot” under det här besöket. Raderas när du stänger fliken.
- recipe-ticks:… och cook-view:…: ingredienserna du har bockat av i ett recept och vilket steg du är på. Bockarna finns kvar tills du rensar dem. Vi glömmer steget efter 12 timmar.
- canva-trip: vilken berättelse du gör ett omslag till, medan du är hos Canva. Raderas när du stänger fliken.
- staleBuildReloadAt: när sidan senast laddades om för att få en nyare version av {{productName}}. Raderas när du stänger fliken.
- staff-…: hur vårt team har ordnat sina egna sidor. Bara teamet har de här.

Det vi inte lagrar. Inga annonscookies, inga analyscookies och inget som följer dig på andra webbplatser. Vi räknar besökare utan cookies.

Eftersom allt vi lagrar behövs för att {{productName}} ska fungera kräver lagen inte att vi frågar först. Därför finns det ingen cookieruta.

Varje nytt skript och allt nytt som lagras kontrolleras innan det publiceras, så att listan fortsätter att stämma.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'nb', $legal_text$Personvernerklæring$legal_text$,
  $legal_text$## Kort sagt

- Vi samler inn så lite vi kan: e-postadressen din, brukernavnet, fødselsdatoen og det du velger å legge ut.
- Vi bruker det til å drive kontoen din, holde folk trygge og følge loven. Vi bruker det aldri til å velge annonser, og vi sporer deg ikke.
- Hvis du er for ung til å samtykke selv i landet ditt (under 16 år i Romania), må også en forelder eller foresatt samtykke.
- Noen få selskaper hjelper oss, de fleste i EU. Alle er nevnt her.
- Du kan se, laste ned, rette og slette opplysningene dine. Du kan også klage til IMY, den svenske datatilsynsmyndigheten, eller til den der du bor.

## 1. Hvem som passer på opplysningene dine

**Kort sagt**

- {{operatorName}}, grunnleggeren som driver {{productName}}, er ansvarlig for opplysningene dine.
- Spørsmål om opplysningene dine: {{privacyEmail}}.

**Hele teksten**

{{productName}} drives av grunnleggeren, {{operatorName}}, som privatperson. Hvis et selskap overtar senere, sier vi fra til deg før det skjer. Postadressen vår står på kontaktsiden. Vi er «behandlingsansvarlig» for personopplysningene dine. Det betyr at vi bestemmer hvordan og hvorfor de brukes, og at vi er ansvarlige for å passe på dem.

Slik når du oss om opplysningene dine: {{privacyEmail}}, eller Kontakt oss i Innstillinger. Du kan skrive på rumensk eller engelsk.

Med størrelsen vår trenger vi ikke å utnevne et personvernombud. Spørsmål om opplysningene dine går til {{privacyEmail}}.

Klasserom. I et klasserom er skolen ansvarlig for opplysningene læreren legger inn, for eksempel undervisningsmateriell, karakterer og tilbakemeldinger. Elevene eier arbeidet sitt, og vi er ansvarlige for alt annet på {{productName}}.

Denne erklæringen kan endres. Hvis vi gjør en viktig endring, forteller vi deg det på {{productName}} før den gjelder. Vi beholder alle tidligere versjoner med dato. Spør oss hvis du vil lese en av dem.

## 2. Hva vi samler inn

**Kort sagt**

- E-postadressen, passordet, fødselsdatoen, brukernavnet og pseudonymet ditt, hvis du legger til et. Vi lagrer passordet i en form som ingen kan lese.
- Det du skriver, kommenterer og sender i meldinger, og bildene du laster opp.
- I Storbritannia, Australia og Brasil: resultatet av alderskontrollen hos Didit, godkjent eller ikke. Aldri bildet.
- Landet ditt, som vi leser av tilkoblingen din når du oppretter kontoen. Hvis du ble med senest 12. desember 2026, kan du ha valgt det selv, sammen med provinsen eller delstaten din. Punkt 3 sier hva vi bruker det til.
- Bare i Canada og USA: provinsen eller delstaten din, hvis den har egne aldersregler. Vi leser den av tilkoblingen din når du oppretter kontoen.

**Hele teksten**

Vi samler inn så lite vi kan. Her er alt.

Det du gir oss:

- Kontoen din: e-postadressen, passordet og fødselsdatoen. Vi lagrer passordet i en omkodet form som ingen kan lese, ikke engang vi. Vi spør aldri om det juridiske navnet ditt.
- Pro, hvis du har det gratis: hvorfor du fikk det, og datoen det er slutt. Grunnen er enten en invitasjonslenke eller at du ble med senest 31. januar 2027. Ingen andre på {{productName}} ser det.
- Profilen din: brukernavnet, og pseudonymet og biografien hvis du legger dem til. Vi lagrer det tegnede profilbildet du lager, som en liste over valgene du gjorde. Det er aldri et foto, og ingenting lastes opp.
- Innstillingene dine: språket på nettstedet og hvordan det ser ut for deg (tema, lyst eller natt). Vi lagrer også kategoriene og emneordene du liker, og fylket eller regionen din hvis du velger en.
- Bursdagsmåneden din, hvis du legger den til: bare måneden, aldri dagen eller året. Bare du ser den, og vi bruker den bare til å gratulere deg i bursdagsmåneden. Du kan fjerne den i Innstillinger når som helst.
- Det du lager: fortellinger, kapitler, utkast, kommentarer, foruminnlegg, private meldinger, bilder og tegninger. Også aldersgrensene og merkingen du setter på fortellingene dine.
- Det du gjør: likerklikk, hvem du følger, biblioteket ditt og hvor du er i en fortelling, og private nedstemmer (bare teamet vårt kan se dem). Lesninger telles per dag som summer, ikke som en liste over hvem som har lest hva. Det finnes ett unntak. I en klasse som bruker poeng, noterer vi hvilke av klassekameratenes kapitler du har åpnet, fordi du bare kan gi poeng til et kapittel du har åpnet. Læreren og klassekameratene kan ikke se den noteringen.
- Skrivedagene dine: hvor mange ord du legger til i kapitlene dine hver dag. Vi lagrer bare antallet, aldri selve ordene. Ingen andre medlemmer kan se det.
- Når du kontakter oss: meldinger til brukerstøtten, rapporter du sender, klager og forespørsler om personopplysninger.
- Lærermerke, hvis du ber om et: e-postadressen din på skolen eller beviset du sender. Vi sletter beviset når vi har kontrollert det.
- Aldersbevis, bare hvis vi ber deg om det: et dokument som et pass, et ID-kort eller en fødselsattest. Et menneske i teamet vårt bruker det til å kontrollere alderen din, og ikke til noe annet. Vi sletter det så snart vi har tatt en avgjørelse, senest innen 30 dager. Hvis du ikke har noe dokument, kan en forelder eller foresatt hjelpe deg. Da har vi e-postadressen deres, legitimasjonen deres og fødselsattesten din.

Det vi får fra andre:

- Didit: resultatet av alderskontrollen din, som er «13 år eller eldre», «18 år eller eldre» eller ikke godkjent. Vi får også datoen og hvordan kontrollen ble gjort (anslag fra en selfie eller kontroll av et menneske). Didit sender oss aldri bildet. Serveren vår leser den anslåtte alderen én gang, for å sammenligne den med fødselsdatoen din, og lagrer den aldri.
- Forelderen eller den foresatte, hvis du er for ung til å samtykke selv i landet ditt: e-postadressen deres og svaret deres. Vi lagrer også datoen og hvilken versjon av denne erklæringen de så.
- Google, Microsoft eller Discord, hvis du logger inn med dem: e-postadressen din. Hvis du tillater det, får vi også navnet ditt (fra Discord: brukernavnet ditt). De forteller oss ikke alderen din.
- Landet ditt: Når du oppretter en konto, leser vi det av internettilkoblingen din og lagrer bare landkoden. I Canada og USA leser vi også provinsen eller delstaten din. Vi lagrer koden bare hvis stedet har egne aldersregler.
- Tidssonen din, for eksempel Europe/Stockholm: Vi leser den av enheten din når du bruker {{productName}}. Vi lagrer bare den siste. Ingen andre medlemmer kan se den, og sidene til teamet vårt viser den ikke.
- IP-adressen din (nummeret som identifiserer internettilkoblingen din): Når du oppretter en konto, lagrer vi adressen i omkodet form i 30 dager, for sikkerhetens skyld. Supabase, som drifter innloggingen vår, lagrer også hele adressen fra hver innlogging til du logger ut på den enheten. Vi bruker ikke hele adressen, og vi viser den ikke til noen, med ett unntak. Hvis teamet vårt bekrefter et mistenkt seksuelt bilde av et barn, beholder vi IP-adressene vi har for den kontoen, til politiet. Hvis en utestengt konto har brukt den samme omkodede adressen de siste 30 dagene, ser en moderator på den nye kontoen. Vi blokkerer ingen på grunn av dette, fordi skoler og familier deler tilkoblinger.
- Hvordan appen fungerer for deg: Vi lagrer en notis hver gang appen ber serverne våre om noe. Den sier hva slags forespørsel det var, om den lyktes, feilkoden og hvor lang tid den tok. Den sier også hvilken side du var på, versjonen av appen og, hvis du er logget inn, ID-en til kontoen din. Den sier aldri hva du sendte, eller hva du så. Bare eieren og administratorene kan se notisene, og vi loggfører hver gang noen ser på forespørslene til én person. Vi sletter notisene etter 30 dager.
- Andre folk: rapporter om deg eller innholdet ditt og, i et klasserom, det læreren din legger til.
- Myndigheter: pålegg og forespørsler de sender oss.
- Teamet vårt: korte notater de legger på kontoen din til hverandre. Eksempler er hva du spurte brukerstøtten om, eller hva en moderator kontrollerte. Notatene inneholder fakta og er aldri offentlige. Du kan be om å få se dem.

Bruker-ID-en din. Hver konto får en tilfeldig, permanent ID som knytter sammen alt du lager på {{productName}}. Ingen andre medlemmer ser den noen gang. Teamet vårt kan se den, slik at de finner riktig konto. Du finner den når du laster ned opplysningene dine.

Dette samler vi aldri inn:

- det juridiske navnet ditt;
- den nøyaktige posisjonen din;
- kontaktene dine;
- noen selfie.

Diplomer viser pseudonymet eller brukernavnet ditt. En lærer kan skrive ut klassens diplomer med ekte navn. Læreren skriver inn navnene ved utskriften, og vi lagrer dem ikke.

De eneste identitetsdokumentene vi noen gang har, er aldersbevis som er sendt til oss for at et menneske skal kontrollere dem. Vi sletter dem så snart vi har tatt en avgjørelse (se «Aldersbevis» nedenfor).

Hva du må gi oss. For å opprette en konto trenger vi e-postadressen din, et passord eller en innloggingslenke og fødselsdatoen din. Hvis du er for ung til å samtykke selv i landet ditt, trenger vi også samtykke fra en forelder eller foresatt. Uten dette kan vi ikke åpne en konto for deg. Alt annet bestemmer du selv.

Alderskontroll i Storbritannia, Australia og Brasil. Hvis du blir med fra et av disse landene, trenger du også en alderskontroll hos Didit.

## 3. Hvorfor vi bruker det

**Kort sagt**

- For å drive kontoen din og vise lesere det du skriver.
- For å holde folk trygge, gjennom alderskontroller, samtykke fra foreldre og moderering, som kan omfatte kontroll av bilder.
- Vi bruker opplysningene dine for å gi deg tjenesten du har meldt deg på, fordi loven krever det, eller for å holde {{productName}} trygt. Noen få valgfrie tillegg krever samtykket ditt. Hver bruk og grunnen til den står nedenfor.

**Hele teksten**

Loven sier at vi trenger en gyldig grunn, kalt et «rettslig grunnlag», for hver måte vi bruker opplysningene dine på. Dette er grunnlagene vi bruker:

- Avtale: Vi trenger opplysningene for å gi deg det du har meldt deg på.
- Rettslig forpliktelse: En lov pålegger oss å bruke opplysningene.
- Samtykke: Du, eller en forelder eller foresatt, har sagt ja.
- Berettiget interesse: Vi har en god grunn til å bruke opplysningene, og rettighetene dine veier ikke tyngre. Du kan protestere.
- Vitale interesser: Vi må beskytte livet eller sikkerheten til noen.

Her er hver bruk og grunnen til den.

Å drive kontoen din og vise det du skriver. Det omfatter:

- å opprette kontoen din og gi deg gratis Pro hvis du har det;
- å vise fortellingene, kommentarene og innleggene dine til leserne som innstillingene dine tillater;
- meldinger, varsler, biblioteket ditt og innstillingene dine.

Rettslig grunnlag: avtalen mellom oss. Dette er det du meldte deg på da du godtok vilkårene (GDPR artikkel 6 nr. 1 bokstav b). Hvis du er for ung til å samtykke selv i landet ditt, må også en forelder eller foresatt samtykke.

Fødselsdatoen din. Vi bruker den for å følge aldersreglene på riktig dag. Reglene avgjør hvilke fortellinger du kan se, og når beskyttelsen for dem som er under 18 år, gjelder. Der landet ditt krever det, avgjør de også om en forelder eller foresatt må samtykke. Vi spør om hele datoen fordi et år alene ikke kan fortelle oss nøyaktig hvilken dag du fyller 13, 16 eller 18 år.

Rettslig grunnlag: avtalen med deg (GDPR artikkel 6 nr. 1 bokstav b) og de rettslige forpliktelsene våre til å beskytte mindreårige (GDPR artikkel 6 nr. 1 bokstav c; DSA artikkel 28).

Å kontrollere alderen din. Loven krever en ordentlig alderskontroll i Storbritannia, Australia og Brasil. Hvis du blir med fra et av disse landene, kontrollerer Didit alderen din. Vi lagrer resultatet, hvordan kontrollen ble gjort, og når. I andre land er det ingen selfie. Vi bruker fødselsdatoen du oppgir. Hvis vi har god grunn til å tro at den er falsk, ber vi deg om et aldersbevis (vilkårene, punkt 2).

Rettslig grunnlag: den rettslige forpliktelsen vår i de landene. For anslaget fra selfien er det det uttrykkelige samtykket ditt på skjermen til Didit (GDPR artikkel 9 nr. 2 bokstav a).

Aldersbevis. Noen ganger må vi kontrollere alderen din manuelt. For eksempel kan en alderskontroll ikke stemme med fødselsdatoen du oppga. Eller vi kan ha god grunn til å tro at en fødselsdato er falsk. Da oppretter vi en sak hos brukerstøtten og ber deg om et aldersbevis. Du kan bare lese til vi har tatt en avgjørelse.

Vi ber også om et aldersbevis hvis du forteller oss at fødselsdatoen din er feil, datoen på kontoen sier at du er under 18 år, og den riktige datoen gjør deg eldre. Mens vi kontrollerer det, kan du bruke kontoen som før.

Du kan sende et pass, et ID-kort eller en fødselsattest. Alle offisielle dokumenter som viser fødselsdatoen din, er gode nok, for ikke alle på din alder har et ID-kort. Send hele dokumentet, uten tildekkede eller avkuttede deler, slik at vi kan se at det er ekte.

Hvis du ikke har noe dokument, kan en forelder eller foresatt hjelpe deg. Du gir oss e-postadressen deres, og vi sender dem en privat lenke. De sender sin egen legitimasjon og fødselsattesten din. Vi bruker begge deler bare til å bekrefte alderen din og at de er forelderen eller den foresatte. Slettereglene nedenfor gjelder også for filene deres.

Et menneske i teamet vårt kontrollerer det. Vi ser bare på fødselsdatoen din og om dokumentet er ekte. Vi kopierer ingenting annet fra det, og vi bruker det bare til å bekrefte alderen din. Vi sletter filen så snart vi har tatt en avgjørelse, senest innen 30 dager. Vi lagrer bare resultatet, datoen og hvem som tok avgjørelsen.

Hvis vi retter fødselsdatoen din, lagrer vi den nye datoen på kontoen din. Loggen til teamet vårt beholder den gamle og den nye datoen i 3 år.

Rettslig grunnlag: den rettslige forpliktelsen vår til å beskytte mindreårige (GDPR artikkel 6 nr. 1 bokstav c; DSA artikkel 28) og avtalen med deg (GDPR artikkel 6 nr. 1 bokstav b).

Medlemmer som ble med før 12. desember 2026. Neste gang du logger inn, spør vi om hele fødselsdatoen din. Vi ber deg også om å bekrefte e-postadressen hvis du ikke har gjort det. Vi lagrer året og måneden ved siden av hele datoen, fordi noen av aldersreglene våre bare leser dem.

Samtykke fra en forelder eller foresatt når du er for ung til å samtykke selv i landet ditt. Å be om det, registrere det og kontrollere en forespørsel fra en forelder mot det. Rettslig grunnlag: Loven krever at vi innhenter det, og at vi kan vise at vi har fått det.

Å foreslå skribenter for andre lesere. Vi viser brukernavnet eller pseudonymet ditt, profilbildet og de publiserte fortellingene dine i lister som Nye skribenter på vei opp og Skribenter å følge. Vi gjør det bare når «Foreslå meg og fortellingene mine for andre» er på i Innstillinger › Personvern. Det er på fra starten for voksne og av for alle under 18 år.

Hvis du er for ung til å samtykke selv i landet ditt, må også en forelder eller foresatt si ja. Dette er atskilt fra samtykket til kontoen, og de kan trekke det tilbake når som helst.

Rettslig grunnlag: For voksne er det den berettigede interessen vår i å hjelpe lesere med å finne skribenter. Du kan slå det av når som helst. For medlemmer under 18 år er det samtykket ditt, fordi du slår det på selv. Hvis du er for ung til å samtykke selv i landet ditt, trengs også samtykke fra en forelder eller foresatt.

Å holde folk trygge. Vi leser rapporter, modererer, gir advarsler, stenger kontoer midlertidig, sender begrunnelser og behandler klager. Når noen rapporterer noe, eller når vi åpner en sak om det på en annen måte, lagrer vi en kopi av teksten slik den var i det øyeblikket. Hvis teksten blir endret eller slettet senere, kan teamet vårt fortsatt se hva som ble rapportert. For en fortelling lagrer vi tittelen, baksideteksten og innstillingene, ikke kapitlene. Vi kontrollerer også bilder når de lastes opp, så lenge den kontrollen er på. Rettslig grunnlag: de rettslige forpliktelsene våre etter EU-reglene for plattformer. Det er også den berettigede interessen vår i å holde {{productName}} trygt, særlig for unge.

Å beskytte noen som er i fare. Hvis livet eller sikkerheten til noen er i fare, kan vi dele det som trengs, med politiet eller nødetatene. Rettslig grunnlag: den rettslige forpliktelsen vår til å melde fra om trusler mot liv eller sikkerhet, og å beskytte de vitale interessene til noen.

IP-adresser til politiet. Hvis teamet vårt bekrefter et mistenkt seksuelt bilde av et barn, beholder vi IP-adressene vi har for den kontoen, slik at politiet kan finne hvem som brukte dem. Rettslig grunnlag: den berettigede interessen vår i å beskytte barn.

Kontoer som er stengt med en utestengelse. Vi skjuler kontoen og alt i den for alle unntatt teamet vårt. Vi beholder den som bevis i 12 måneder, slik at vi kan svare på en klage. Vi beholder også e-postadressen i omkodet form, slik at den ikke kan brukes til å bli med igjen så lenge utestengelsen varer.

Når vi stenger kontoen din, sender vi deg en e-post med en lenke til en kopi av opplysningene dine, med fortellingene dine i. Du trenger ikke å be om den. Av det du har laget, utelater vi bare det som er ulovlig å dele. Vi forteller deg hva vi har utelatt, og hvorfor. Kopien inneholder heller ikke opplysninger om andre personer, våre interne notater eller enkelte opplysninger om sikkerhet og trygghet. De mangler i alle nedlastinger av opplysninger. Hvis loven eller en politisak gjør at vi må vente, sender vi kopien senere. Hvis du aldri bekreftet e-postadressen din, kan du skrive til oss fra den adressen, så sender vi deg lenken. Lenken virker i opptil 7 dager. Hvis den ikke virker lenger, kan du be oss om en ny. Rettslig grunnlag for kopien: avtalen vår med deg, vilkårene.

Vi sletter fortellingene, kommentarene, foruminnleggene, meldingene og profilen din 12 måneder etter at utestengelsen begynte. Vi sender deg en e-post 30 dager før. Punkt 5 nevner to tilfeller der vi sletter dem etter 30 dager. Hvis du ber oss om å slette dem tidligere, sender vi deg kopien først og sletter dem innen én måned etter at du ba om det. Når vi har slettet dem, kan vi ikke få dem tilbake, selv om du vinner en klage. Vi beholder utestengelsen, saken om den og den omkodede e-postadressen lenger. Vi beholder også opplysningene som punkt 5 gir en egen tidsgrense. Hvis loven pålegger oss å beholde noe lenger, beholder vi bare det.

Hvis vi opphever utestengelsen, sletter vi den omkodede adressen, og du kan slette kontoen. Du kan protestere mot det vi beholder. Da ser et menneske på grunnene dine og svarer deg. Rettslig grunnlag for det vi beholder: den berettigede interessen vår i å holde utestengte ute og i å kunne vise hvorfor vi stengte kontoen.

Pålegg fra myndigheter. Å følge pålegg om å fjerne innhold og andre pålegg, og å beholde fjernet innhold slik loven krever. Rettslig grunnlag: rettslig forpliktelse.

Sikkerhet og å stoppe spam. Omkodede IP-adresser, IP-adressen fra hver innlogging, grenser for innlogging og grenser mot spam. Rettslig grunnlag: den berettigede interessen vår i å holde kontoer og {{productName}} sikre.

Å holde appen i drift. Oversikten over forespørslene fra appen (over), for å finne og rette feil og for å spore et problem du forteller oss om. Rettslig grunnlag: den berettigede interessen vår i en app som fungerer.

Landet ditt. Vi spør ikke om det. Vi leser det av tilkoblingen din når du oppretter kontoen, og vi leser aldri den nøyaktige posisjonen din. Det bestemmer hvilke aldersgrenser som gjelder for deg: alderen for å bli med, og alderen der en forelder eller foresatt må samtykke hvis du er yngre. Vi bruker det også til å skjule fortellinger som ikke er tilgjengelige der du er. Og vi teller lesninger, likerklikk, kommentarer og medlemmer per land, som summer.

Rettslig grunnlag: den rettslige forpliktelsen vår til å følge aldersreglene der du bor. For den andre bruken er det den berettigede interessen vår i å respektere opphavsretten og vise hva som er populært i hvert land.

Provinsen eller delstaten din, bare i Canada og USA. Noen provinser og delstater har egne aldersregler (se «Aldersgrenser i hvert land»). Når du oppretter kontoen der, leser vi provinsen eller delstaten av tilkoblingen din, slik at de riktige aldersgrensene gjelder. Vi leser aldri den nøyaktige posisjonen din. Vi lagrer den bare hvis stedet har egne aldersregler, og vi bruker den ikke til noe annet.

Noen ganger kan vi ikke se hvilken provins eller delstat du er i. Da gjelder de strengeste aldersgrensene i det landet:

- i Canada må en forelder eller foresatt samtykke hvis du er under 14 år;
- i USA kan du ikke bli med hvis du er under 14 år. En forelder eller foresatt må samtykke hvis du er under 18 år.

Hvis vi tok feil, kan du skrive til oss, så retter vi det. Rettslig grunnlag: den berettigede interessen vår i å følge alderslovene på stedet der du bor, og i å beskytte mindreårige.

Å svare deg. Vi svarer på henvendelser til brukerstøtten og forespørsler om personopplysninger. Rettslig grunnlag for brukerstøtte: avtalen mellom oss (GDPR artikkel 6 nr. 1 bokstav b). Rettslig grunnlag for forespørsler om personopplysninger: den rettslige forpliktelsen vår til å svare på forespørsler om opplysningene dine.

Lærermerker og diplomer. Å kontrollere at du underviser, og å skrive ut diplomer med pseudonymet eller brukernavnet ditt. Rettslig grunnlag: samtykket ditt for lærermerket; avtalen med deg for diplomer (GDPR artikkel 6 nr. 1 bokstav b).

Å beholde foruminnlegg etter at en konto er slettet. For at samtalene fortsatt skal gi mening, blir innleggene igjen under «Slettet konto». Rettslig grunnlag: den berettigede interessen vår i å holde diskusjoner leselige. Du kan be oss om å fjerne personopplysninger i dem.

Å beholde dokumentasjon i tilfelle en tvist. Å beholde rapporter og avgjørelser en begrenset tid etter at de er lukket. Rettslig grunnlag: den berettigede interessen vår i å kunne vise hva som skjedde hvis noen bestrider en avgjørelse.

Å telle hva som fungerer. Vi teller dette som summer, uten informasjonskapsler og uten å spore noen:

- publiserte verk, kapitler og kommentarer;
- lesninger og ferdigleste kapitler;
- nye kontoer, aktive medlemmer og lesere som kommer tilbake;
- skribenter som legger til ord i kapitlene sine, og hvor mange ord de legger til til sammen;
- minutter brukt i appen og på lesing.

For å telle aktive medlemmer lagrer vi én dato per medlem: den siste dagen du brukte appen. Hver ny dag erstatter den gamle, så datoen blir aldri en liste over dager eller sider. Vi sletter datoen 35 dager etter det siste besøket ditt.

For å telle skribenter og ord bruker vi skrivedagene til alle medlemmer. Vi lagrer bare summene, og summene viser aldri hvem som skrev. Vi kan vise summene for en måned på sidene våre, men bare når minst fem medlemmer skrev den måneden.

Vi teller også hvor mange medlemmer hvert land har. Vi kan vise den summen på sidene våre, bare for land med fem medlemmer eller flere. Summen omfatter medlemmer i alle aldre og viser aldri navnet eller alderen til noen.

Rettslig grunnlag: den berettigede interessen vår i å vite hvordan det går med {{productName}}, og i å vise det.

Å slette kontoer som ingen bruker. Til dette lagrer vi en dato til, atskilt fra den over: den siste dagen du logget inn eller brukte appen. Hver ny dag erstatter den gamle. Vi beholder denne datoen så lenge du har en konto. Så lenge ingen bruker en konto, skjer dette:

- vi sender en påminnelse på e-post en gang i året, og hver 3. måned i det femte året;
- etter 5 år sender vi deg en e-post om at kontoen blir avsluttet om 30 dager;
- den dagen den blir avsluttet, sender vi en lenke på e-post for å laste ned en kopi av opplysningene dine. Lenken virker i 14 dager fra den dagen, og du må logge inn for å bruke den;
- deretter sletter vi kontoen og alt i den, på samme måte som når du sletter den selv.

For å beholde kontoen må du logge inn og bruke nettstedet når som helst før det. Det er ikke nok bare å laste ned kopien. Rettslig grunnlag: Vi beholder personopplysninger bare så lenge de trengs (GDPR artikkel 5 nr. 1 bokstav e).

Fortellingsarkivet. Når vi sletter en konto som ikke er i bruk, beholder vi fortellingene, kapitlene og Story Atlas fra den (ikke bilder) i et privat arkiv i 5 år til. Vi gjør det for at skribenten skal kunne få dem tilbake. Ingen leser arkivet, heller ikke teamet vårt. Ingenting arkiveres når du sletter kontoen din selv.

Sammen med fortellingene beholder vi det som gjør at vi kan kjenne igjen skribenten: fødselsåret, pseudonymet og brukernavnet. Vi beholder også e-postadressen i omkodet form (en hashverdi), aldri selve adressen.

For å få fortellingene tilbake åpner du en ny konto med den samme e-postadressen og bekrefter den. Deretter oppgir du fødselsåret og i tillegg pseudonymet, brukernavnet eller tittelen på en fortelling. Tre feil forsøk låser skjemaet i en dag.

Vi sletter arkivet etter 5 år. Vi sletter det tidligere hvis fortellingene blir hentet tilbake, hvis du ber oss om det, eller hvis {{productName}} legges ned. Rettslig grunnlag for arkivet: den berettigede interessen vi og skribenten har i at verkene ikke går tapt (GDPR artikkel 6 nr. 1 bokstav f). Du kan protestere når som helst.

Forslag ut fra det du leser. Når du leser ferdig en fortelling, kan den telle med i «Lignende fortellinger». Listen viser fortellinger som minst 5 av de samme leserne har lest ferdig. Den bruker summer uten navn. Siden Les viser også «Fordi du leste», ut fra fortellingene du har lest ferdig. Dette er på for voksne og av for alle under 18 år. Du kan slå det av eller på i Innstillinger › Personvern. Rettslig grunnlag: den berettigede interessen vår. Medlemmer under 18 år velger selv om de vil slå det på.

Tidssonen og lesedagene dine. Vi bruker tidssonen din til stilletiden, påminnelser, klokkeslettene i e-postene og lesediagrammet ditt. Vi bruker den ikke til noe annet. Hvis vi ikke kjenner den, bruker vi hovedtidssonen i landet ditt. Hvis du ber oss om å telle lesedagene dine, med eller uten dager på rad, lagrer vi også minuttene du leser hver dag, dagsmålet ditt og klokkeslettet for påminnelsen. Ingen andre medlemmer kan se det. Rettslig grunnlag: avtalen med deg. For stilletiden som beskytter medlemmer under 18 år, er det den berettigede interessen vår i å la dem hvile om natten.

Skrivedagene dine. Vi viser deg hvilke dager du skrev, og hvor langt du har kommet i skrivemåneden din. Rettslig grunnlag: avtalen med deg.

Skriver akkurat nå. Profilbildet ditt kan vises i raden «Skriver akkurat nå» på forsiden hvis:

- du er 18 år eller eldre;
- profilen din er åpen for alle;
- du har lagret eller publisert et kapittel de siste 7 dagene.

Hvert ansikt lenker til en profil. Raden viser aldri hva noen skriver, og tallet ved siden av er en sum. Når ingen har skrevet, vises ikke raden. Folk du har blokkert, ser deg aldri der. Vi viser aldri noen under 18 år.

Det er på for voksne. Du kan slå det av når som helst i Innstillinger › Personvern («Vis meg i ‘Skriver akkurat nå’»). Vi lagrer ingenting nytt til dette utenom det valget. Rettslig grunnlag: den berettigede interessen vår i å vise at virkelige mennesker skriver her. Du kan protestere ved å slå det av.

Passnøkler. Med en passnøkkel logger du inn med fingeravtrykk, ansikt eller skjermlås i stedet for et passord. Hvis du legger til en, lagrer vi bare den offentlige nøkkelen og et navn på den. Den offentlige nøkkelen er en kode som lar oss kontrollere at det er deg, og den kan ikke brukes til å logge inn. Navnet gjør at du kan skille passnøklene dine fra hverandre. Fingeravtrykket, ansiktet eller skjermlåsen din forlater aldri enheten din.

Innloggingslenker og koder. Hvis du logger inn med en lenke eller en kode, sender vi den til e-postadressen på kontoen din via Brevo. Den virker én gang og utløper etter en time.

Der vi bygger på en berettiget interesse, kan du protestere, slik vi forklarer i «Rettighetene dine».

Å trekke samtykket tilbake. Vi bygger på samtykket ditt bare for valgfrie tillegg. Du kan trekke det tilbake når som helst ved å skrive til {{privacyEmail}} eller via Kontakt oss. Det vi gjorde før du trakk det tilbake, er fortsatt lovlig. Hvis du vil at vi skal slutte å bruke opplysningene dine til å drive kontoen din, kan du slette kontoen.

Når du er for ung til å samtykke selv i landet ditt. Stedet der du bor, bestemmer hvor gammel du må være for selv å samtykke til at opplysningene dine brukes. Det er 16 år i Romania. «Aldersgrenser i hvert land» viser de andre landene. Hvis du er yngre, må også en forelder eller foresatt samtykke. Vi sender dem en lenke på e-post. Du kan bare lese til de har samtykket. En forelder eller foresatt kan trekke samtykket sitt tilbake når som helst. Da kan du bare lese, og vi forteller dere begge hva som skjer videre.

Beskyttelse for alle under 18 år. Hvis du er under 18 år, starter innstillingene dine på de mest private valgene. Voksne kan aldri sende meldinger til noen under 16 år. Hvis du er 16 eller 17 år, er meldinger fra voksne av hvis du ikke slår dem på, og bare du kan gjøre det. Ingenting på {{productName}} forteller en voksen hvor gammel du er. Du får ingen reklame på e-post, og stilletiden gjelder for varsler.

Automatiske avgjørelser. Vi lar aldri en datamaskin alene ta en avgjørelse om deg som har rettslige eller tilsvarende alvorlige virkninger. Noe er delvis automatisk, og et menneske er alltid tilgjengelig:

- Alderskontrollen. Anslaget til Didit fra en selfie avgjør hvilken aldersgruppe du er i. Hvis resultatet er feil, kan du be noen i teamet vårt om å kontrollere alderen din. De kan be deg om et aldersbevis.

Dette gjør vi aldri. Vi selger ikke opplysningene dine. Vi bruker dem ikke til å velge annonser, ikke for noen. Bare «Fordi du leste» gir deg forslag ut fra fortellingene du har lest ferdig. «Lignende fortellinger» bruker bare summer uten navn. Én bryter stopper begge fra å bruke fortellingene du leser ferdig (se «Forslag ut fra det du leser»).

## 4. Hvem andre som ser det

**Kort sagt**

- Didit, for alderskontrollen.
- Selskapene som drifter {{productName}} og sender e-postene våre, alle med en avtale med oss. De fleste er i EU.
- Vi bruker ikke opplysningene dine til å velge annonser.

**Hele teksten**

Andre folk på {{productName}}. Leserne som innstillingene og aldersgrensene dine tillater, ser det du publiserer, under pseudonymet eller brukernavnet ditt. Folk du sender meldinger til, ser meldingene dine. Medlemmer i rom og klasser ser det du legger ut i det rommet, og læreren din ser det du deler med klassen. Hvis du er voksen og ikke har slått det av, kan besøkende se at du skriver akkurat nå (punkt 3). De ser aldri hva du skriver der.

Skribenter ser leserne sine bare som summer. Når det er færre enn fem lesere, ser de «færre enn 5». Ingen andre ser e-postadressen din, alderen din, fødselsdatoen din eller resultatet av alderskontrollen din.

Søkemotorer og KI-verktøy. Søkemotorer og KI-verktøy, for eksempel KI-søk, kan åpne to ting, slik at folk kan finne dem:

- forsidene til publiserte fortellinger (tittel, pseudonym, baksidetekst og emneord);
- profilene til medlemmer som er 18 år eller eldre.

De selskapene lagrer og bruker det de leser, etter sine egne regler. De kan ikke åpne teksten i kapitlene dine, profilene til medlemmer under 18 år, meldingene dine eller leselistene dine. Vi gir aldri det du skriver, til noen for at de skal trene KI. Rettslig grunnlag: den berettigede interessen vår i å hjelpe lesere med å finne fortellinger og skribenter (GDPR artikkel 6 nr. 1 bokstav f).

Teamet vårt. Bare de i teamet som trenger opplysningene dine i arbeidet sitt, kan se dem. Vi loggfører det når de åpner noe sensitivt, for eksempel hele e-postadressen din, en rapportert melding, et bilde som er holdt tilbake, eller aldersbeviset ditt. De leser private meldinger bare når meldingene er en del av en rapport, eller når loven krever det. Når et menneske kontrollerer alderen din, ser den personen fødselsdatoen din og aldersbeviset du sender. Ingen andre i teamet vårt gjør det.

Selskaper som arbeider for oss. Disse selskapene håndterer opplysninger etter instruksjonene våre, med en avtale som beskytter dem (en databehandleravtale). Bare Didit bruker også noen opplysninger til et eget formål, og linjen deres nedenfor sier hvilke:

- Didit (alderskontroll). Avtalen vår er med Didit Identity, Inc., et selskap i USA. Selve kontrollen skjer i EU (Irland) og lagres der. Didit behandler selfien for å kontrollere alderen din og lagrer bare det som avtalen vår med dem tillater. Didit bruker også noen opplysninger fra kontrollene til å forhindre svindel, i en form som skjuler hvem du er. For den bruken er det Didit som er ansvarlig, ikke vi.
- Supabase (databasen, innloggingen og fillagringen vår), i EU (Irland).
- Cloudflare (drift av nettstedet, gjennom Cloudflare Pages), et amerikansk selskap som er omfattet av EU–US Data Privacy Framework.
- Brevo (sender e-postene våre), i EU.
- Google Workspace (e-postinnboksen vår). Google får e-postene du sender oss. Google er omfattet av EU–US Data Privacy Framework.

- Cloudflare Workers AI (smart søk). Når du søker, gjør Cloudflare søkeordene dine om til tall. Det gjør det samme med de offentlige titlene, baksidetekstene og emneordene til fortellinger. Slik kan vi finne fortellinger som betyr det samme, også når ordene er forskjellige eller feilstavet. Cloudflare gjør dette bare for oss, lagrer ingenting og trener aldri på det. Til søket sender vi aldri kapitteltekst, private meldinger eller noe om deg. Cloudflare er omfattet av EU–US Data Privacy Framework.
- Cloudflare Workers AI (oversettelse av rapporter). Når moderatorene våre ikke kan lese språket i en rapport, kan de få teksten oversatt av en maskin. Cloudflare får den rapporterte teksten, merknadene fra dem som rapporterte den, og en eventuell klage. Hvis en privat melding blir rapportert, får Cloudflare også opptil fem meldinger før den. Vi legger ikke til brukernavn, men teksten kan inneholde navn som folk har skrevet. Cloudflare gjør dette bare for oss og trener aldri på teksten. Cloudflare lagrer ikke teksten, med mindre loven eller selskapets egne vilkår krever det. Det er alltid et menneske som tar avgjørelsen. Cloudflare er omfattet av EU–US Data Privacy Framework.

Tjenester du velger å bruke. Når du logger inn med Google, Microsoft eller Discord, får det selskapet opplysninger etter sine egne personvernregler. Ingenting lastes fra dem før du trykker på knappen deres.

Skoler. Hvis du er med i et klasserom, får skolen opplysningene som læreren håndterer for klassen, for eksempel karakterer og tilbakemeldinger.

Forelderen eller den foresatte. Hvis du er for ung til å samtykke selv i landet ditt, får de forespørselen om samtykke og kan be om opplysningene dine på vegne av deg.

Myndigheter. Vi deler opplysninger med myndigheter bare når loven krever det, eller når livet eller sikkerheten til noen er i fare. Det kan være politiet, påtalemyndigheten, domstoler, PTS (heter Digitaliseringsmyndigheten fra 1. januar 2027), IMY eller andre.

Rådgivere. Advokatene og regnskapsførerne våre, når de trenger det for å gi oss råd, med taushetsplikt.

Opplysninger utenfor EU. De fleste av opplysningene dine blir i EU. Cloudflare er omfattet av EU–US Data Privacy Framework, et sett med personvernregler som amerikanske selskaper slutter seg til. Vi sender opplysninger ut av EU bare i to tilfeller:

- EU-kommisjonen har besluttet at landet beskytter personopplysninger på en ordentlig måte;
- selskapet har signert EU-kommisjonens standardkontrakt, som er faste regler for å beskytte personopplysninger.

Du kan be oss om en kopi av disse garantiene på {{privacyEmail}}.

Alderskontroller utenfor EU. Didit er et selskap i USA, men gjør alderskontrollen i EU (Irland). Noen få av Didits egne leverandører, for eksempel for e-post og feilrapporter, er i USA. Når de håndterer personopplysninger, bruker Didit EU–US Data Privacy Framework eller EU-kommisjonens standardkontrakt.

Annonser. Vi bruker ikke opplysningene dine til å velge annonser, ikke for noen.

## 5. Hvor lenge vi beholder det

**Kort sagt**

- Hver type opplysninger har sin egen tidsgrense, og de står nedenfor. Rapporter beholdes i 3 år etter at de er lukket.
- Når du sletter kontoen din, sletter vi opplysningene og fortellingene dine, bortsett fra det loven sier at vi må beholde, og opplysningene om folks trygghet som står i listen nedenfor. Foruminnleggene dine blir igjen, vist som «Slettet konto».
- Hvis ingen bruker en konto på 5 år, sender vi deg en e-post og avslutter den 30 dager senere. Vi sletter den på samme måte 14 dager etter det. Fortellingene fra den blir liggende i et privat arkiv i 5 år til.

**Hele teksten**

Vi beholder opplysninger bare så lenge vi trenger dem. Deretter sletter systemene våre dem automatisk.

Kontoen din

- Konto- og profilopplysninger: så lenge du har en konto. Når du sletter kontoen din, slår vi den av med en gang og sletter den for godt etter 14 dager, med mindre du ombestemmer deg.
- Innholdet i og profilen til en konto som er stengt med en utestengelse: 12 måneder etter at utestengelsen begynte (30 dager i de to tilfellene nedenfor), eller innen én måned hvis du ber oss om å slette dem. Så lenge en klage, en sak eller et pålegg fra en myndighet er åpent, venter vi med det som saken gjelder. Hvis utestengelsen er eldre enn denne versjonen av erklæringen, begynner de 12 månedene den dagen denne versjonen publiseres.
- Utestengelsen, saken om den og den omkodede e-postadressen: 3 år etter at utestengelsen begynte, eller etter at vi avgjorde klagen din hvis det er senere. Hvis vi bekreftet et seksuelt bilde av et barn: 5 år. Hvis vi stengte kontoen bare fordi du ikke sendte et aldersbevis: 12 måneder. Deretter sletter vi dem.
- Registreringen av at du godtok vilkårene og denne erklæringen, med versjonen og datoen: Vi beholder den etter at kontoen din er slettet, som bevis. Vi sletter den når ingen lenger kan fremme et rettslig krav om den.
- Bruker-ID-en din blir aldri gitt til noen andre, heller ikke etter at kontoen din er slettet.
- Registreringer som aldri blir fullført: Hvis du ikke bekrefter e-postadressen din, minner vi deg på det etter 7 dager. Etter 30 dager sletter vi kontoen og alt i den.
- I et land der loven krever alderskontroll, sletter vi kontoen og alt i den hvis ingen kontroll er godkjent innen 14 dager og du ikke har sendt et aldersbevis. Hvis du har skrevet noe på {{productName}}, sender vi deg en e-post først og venter minst 7 dager etter den. I andre land stenger vi kontoen hvis vi ber om et aldersbevis fordi vi tror at fødselsdatoen din er falsk, og du ikke sender det innen 14 dager. Vi sletter kontoen, utestengelsen og den omkodede e-postadressen etter 12 måneder. Vi sletter også kontoen og alt i den hvis en forelder eller foresatt ikke samtykker innen 14 dager. Også her sender vi deg en e-post først og venter minst 7 dager etter den hvis du har skrevet noe. Hvis en forelder eller foresatt sier nei, sletter vi den med en gang.
- For en konto som vi har stengt, sletter vi innholdet og profilen etter 30 dager i to tilfeller. Enten har vi god grunn til å tro at du ikke er gammel nok til å bli med i landet ditt, eller så må en forelder eller foresatt samtykke og har ikke gjort det. Vi sender deg kopien først. Dette gjelder ikke nye kontoer som venter på svar fra en forelder eller foresatt: For dem gjelder de 14 dagene over.
- De 14 dagene for alderskontrollen begynner når du blir med. De begynner på nytt hvis du flytter til et land der loven krever kontrollen, eller når vi ber deg om et aldersbevis. Hvis det er en forelder eller foresatt som skal sende beviset, venter vi til lenken deres utløper.
- Hvis du ikke er gammel nok til å bli med i landet ditt, lagrer vi ingenting av det du skrev inn.

Alderskontroll

- Resultatet ditt, metoden og datoen: så lenge du har en konto.
- Den midlertidige koblingen mellom kontoen din og økten din hos Didit: slettes så snart resultatet kommer.
- Hos Didit: Vi sletter kontrollen, med bildet, så snart vi har resultatet. Didit sletter alt som er igjen, senest etter 30 dager.

Samtykke fra en forelder eller foresatt

- Registreringen av samtykket: så lenge kontoen finnes. Den sier hvem som samtykket, når, hvilken e-postadresse forespørselen gikk til, og hvilken versjon av denne erklæringen de så.

Det du lager

- Fortellinger, kapitler, kommentarer og bilder: til du sletter dem, eller til kontoen din blir slettet. Det du sletter, blir fjernet fra systemene våre innen 30 dager. Kopien av en rapportert tekst kan bli liggende lenger (se «Trygghet» nedenfor).
- Foruminnlegg: De blir igjen etter at kontoen din er slettet, vist under «Slettet konto», til en moderator eller rommet fjerner dem.
- Poeng i en klasse, og noteringen av hvilke kapitler du har åpnet der: slettes 30 dager etter at klassen er arkivert, eller når du forlater klassen.
- Private meldinger: slettes når begge har slettet samtalen.
- Kopier i sikkerhetskopier: overskrives innen 30 dager.

Trygghet

- Rapporter, også navnet og e-postadressen til den som rapporterte: 3 år etter at rapporten er lukket, og så slettes de.
- Avgjørelser fra moderatorene, begrunnelser og klager: 3 år etter at saken er lukket, og så slettes de.
- Kopien av en rapportert tekst, slik den var da noen rapporterte den, eller da saken ble åpnet: Hvis vi satte i verk et tiltak, 3 år etter at saken er lukket. Hvis vi ikke satte i verk noe tiltak, 6 måneder etter at saken er lukket, eller til vi har avgjort en klage hvis det er senere. Deretter sletter vi den. Vi beholder kopien selv om du endrer eller sletter teksten eller kontoen din. Rapporterte private meldinger, utestengelser, saker om sikkerheten til barn og terrorinnhold har egne tidsgrenser i denne listen.
- Rapporterte private meldinger, med opptil 20 meldinger før hver av dem: 3 år etter at vi har tatt en avgjørelse, og så slettes de.
- Innhold som er fjernet etter et pålegg om å fjerne terrorinnhold: beholdes i 6 måneder, slik loven krever, med mindre en myndighet ber om lengre tid.
- Innhold i en åpen rettssak: beholdes til saken er slutt.
- Bevis som beholdes til politiet i en sak om sikkerheten til barn: så lenge politiet eller en domstol trenger dem i saken. Deretter sletter vi dem.
- Notater som teamet vårt legger på kontoen din: 3 år fra hvert notat ble skrevet. Vi beholder loggen over hva teamet vårt har gjort, like lenge.
- Et mistenkt seksuelt bilde av et barn: Vi sletter selve bildet med en gang og beholder det aldri. Vi beholder bevisene i 5 år. Bevisene er saken, kontoen og når bildet ble lastet opp og funnet. De omfatter også fingeravtrykket til filen (en SHA-256-hashverdi, en kode som regnes ut fra filen) og en kort beskrivelse fra en moderator til politiet. Vi beholder dem lenger bare hvis politiet ber om dem innen den tiden. IP-adresser har sin egen grense, under «Sikkerhet» nedenfor. Hvis vi senere finner ut at bildet ikke viste dette, sletter vi bevisene med en gang, sammen med IP-adressene. Vi beholder dem bare hvis politiet har bedt om dem. Hvis vi allerede har sagt fra til politiet, forteller vi dem også at avgjørelsen vår var feil.

Sikkerhet

- Oversikten over forespørslene fra appen: 30 dager.
- Hele IP-adressen som Supabase lagrer for en innlogging: til du logger ut på den enheten. Et mistenkt seksuelt bilde av et barn er unntaket (nedenfor).
- Omkodede IP-adresser: slettes etter 30 dager. Et mistenkt seksuelt bilde av et barn er unntaket (nedenfor).
- IP-adresser som beholdes til politiet, når teamet vårt bekrefter et mistenkt seksuelt bilde av et barn: Vi beholder disse IP-adressene, hele og omkodede, i 12 måneder. Vi beholder dem lenger bare hvis politiet ber om dem innen den tiden. Bare de i teamet som arbeider med sikkerheten til barn, kan se dem.
- Listen over enheter du er logget inn på: En enhet står på listen til du logger ut der eller logger ut overalt. Listen forsvinner når du sletter kontoen din.

Forespørsler og brukerstøtte

- Filene med nedlastede opplysninger: slettes 7 dager etter at de er klare.
- Dokumentasjon av forespørsler om personopplysninger: 3 år etter at forespørselen er lukket. Den sier hva det ble spurt om, når, hvordan vi kontrollerte hvem som spurte, og hva vi sendte. Den inneholder ikke filene.
- Henvendelser til brukerstøtten: 2 år etter at henvendelsen er lukket.

Valgfrie tillegg

- Bevis for lærermerket: slettes så snart vi har kontrollert det. Vi beholder bare hvordan du søkte, avgjørelsen vår, datoen og hvem som tok den.
- Aldersbevis: slettes så snart vi har tatt en avgjørelse, senest innen 30 dager. Vi beholder bare resultatet, datoen og hvem som tok avgjørelsen. Hvis en forelder eller foresatt hjalp til, sletter vi e-postadressen deres og lenken innen 30 dager etter at lenken er brukt eller utløpt.
- Tidssonen din: bare den siste, til kontoen din blir slettet.
- Lesedagene dine: Minuttene for hver dag slettes etter 14 dager. Hvis du slår av tellingen, sletter vi minuttene, målet og klokkeslettet for påminnelsen med en gang.
- Skrivedagene dine: 400 dager. Hvis kontoen din slettes før det, sletter vi dem samtidig.
- Diplomer: slettes når kontoen din blir slettet. Koden på diplomet viser da «ikke lenger tilgjengelig».

Dokumentasjon som loven pålegger oss å beholde

- Fakturaer og regnskapsmateriale, hvis sponsorer eller skoler betaler oss: 7 år etter slutten av året de hører til. Den svenske bokføringsloven krever dette.

## 6. Rettighetene dine

**Kort sagt**

- Se opplysningene dine, og last ned en fullstendig kopi fra Innstillinger. Du kan åpne den i andre apper. Du får også fortellingene dine som Word-filer.
- Rett dem, slett dem eller protester mot hvordan vi bruker dem.
- Klag til IMY, den svenske datatilsynsmyndigheten, eller til den der du bor.

**Hele teksten**

Du har disse rettighetene til opplysningene dine. Det er gratis å bruke dem.

- Se opplysningene dine og få en kopi. I Innstillinger kan du laste ned alt du har lagt inn på {{productName}}, i tillegg til kontoopplysningene og bruker-ID-en din. Andre apper kan lese filen. Du kan også laste ned fortellingene dine som Word-filer, én per fortelling eller alle på én gang.
- Ta opplysningene dine med til et annet sted. Den samme nedlastingen gir deg opplysningene i en form som du kan flytte til en annen tjeneste.
- Rett dem. Du kan endre det meste selv i Innstillinger. Spør oss om alt annet.
- Slett dem. Du kan slette kontoen din og opplysningene i den fra Innstillinger, på hvilken som helst enhet eller på nettstedet. Du kan også slette enkelte fortellinger, kommentarer og innlegg når som helst.
- Begrens hvordan vi bruker dem, for eksempel mens vi undersøker noe du har klaget på.
- Protester mot hvordan vi bruker dem, der vi bygger på den berettigede interessen vår. Da slutter vi, med mindre vi har sterke grunner som loven godtar.
- Trekk samtykket ditt tilbake når som helst. Se «Hvorfor vi bruker det».
- Be om at et menneske ser på nytt på en avgjørelse som er tatt med et automatisk verktøy.

Slik spør du. Bruk Innstillinger, Kontakt oss eller {{privacyEmail}}. Vi svarer innen én måned. Hvis en forespørsel er komplisert, kan vi trenge opptil to måneder til. Det forteller vi deg innen den første måneden.

Hvis du spør fra et annet sted enn kontoen din, kontrollerer vi først at du er den du sier du er. Vi sender en lenke til e-postadressen på kontoen din eller ber deg logge inn. Vi sender aldri opplysningene dine til noen annen adresse.

Hvis du er for ung til å samtykke selv i landet ditt. Du kan laste ned dine egne opplysninger fra din egen konto. En forelder eller foresatt kan også be om dem på vegne av deg; vi kontrollerer dem først mot registreringen av samtykket.

Klager. Hvis du mener at vi har gjort noe feil, kan du si fra til oss først hvis du kan. Du kan alltid klage til Integritetsskyddsmyndigheten (IMY), den svenske datatilsynsmyndigheten (imy.se). Du kan også klage til myndigheten der du bor eller arbeider, for eksempel ANSPDCP i Romania (dataprotection.ro).

## 7. Informasjonskapsler og lagring

**Kort sagt**

- Ingen informasjonskapsler som sporer deg.
- Vi lagrer bare det appen trenger for å fungere på enheten din, for eksempel for å holde deg innlogget. Derfor er det ikke noe banner om informasjonskapsler.

**Hele teksten**

Vi bruker ikke informasjonskapsler som sporer deg, og vi lar ikke noen andre spore deg gjennom {{productName}}.

Hva vi lagrer på enheten din. Bare det {{productName}} trenger for å fungere, fordi du ba om å bruke det. Ingenting av det er en informasjonskapsel. Innloggingen din og svarene du gir før du åpner enkelte fortellinger, går til serverne våre med hver forespørsel, slik at vi vet hva vi skal vise deg. Resten blir på enheten din til du sender det, eller til vi lagrer det på kontoen din:

- auth-session: holder deg innlogget. Til du logger ut.
- interface-language: språket du har valgt. Til du endrer det.
- theme-preference, theme-look-choice og theme-shown-look: lys modus eller nattmodus og utseendet du har valgt, slik at siden åpnes med det. Til du endrer dem.
- high-contrast og less-motion: visningsvalgene dine. Til du endrer dem.
- tmc-reading-settings: leseinnstillingene dine, for eksempel tekststørrelse og skrifttype. Til du endrer dem.
- story-reading-language: språkutgaven du har valgt for en fortelling. Til du tømmer lagringen i nettleseren.
- remembered-… (ett element for hver type sted): hvor du var i en fortelling eller i Story Atlas for den, slik at den åpnes der igjen. Vi beholder høyst 200 steder av hver type. Til du tømmer lagringen i nettleseren.
- recent-searches: de siste søkene dine, som bare du ser. Til du tømmer dem.
- story-list-sort: hvordan du sorterte en liste med fortellinger. Slettes når du lukker fanen.
- path-after-sign-up: siden du skal tilbake til etter at du har registrert deg. Slettes når du er tilbake.
- visitor-said-adult: at du sa at du er 18 år eller eldre før du åpnet en 18+-fortelling mens du var logget ut. Til du tømmer lagringen i nettleseren.
- forum-thread-draft:… og writing-drafts: en forumtråd eller et kapittel du ikke er ferdig med å sende. Ingenting går tapt hvis forbindelsen blir brutt. Slettes når det har nådd oss.
- tmc-atlas-visits, atlas-storyline-view og atlas-tree-swipe-seen: hvilke tips i Story Atlas du har sett, og visningen du har valgt. Til du tømmer lagringen i nettleseren.
- website-content:…: den siste kopien av en side på nettstedet som du åpnet, og som vises hvis siden ikke kan lastes. Til en nyere kopi erstatter den.
- reader-counted-chapters, forum-counted-threads og tmc-atlas-visit-counted: at dette besøket allerede har telt et kapittel, en tråd eller et besøk i Story Atlas. Slik teller vi ingenting to ganger. Slettes når du lukker fanen.
- closed-notices: meldingene du har lukket øverst på siden. Til du tømmer lagringen i nettleseren.
- offer-banner-hidden: tilbudet du har lukket øverst på siden. Til du tømmer lagringen i nettleseren.
- joinPrompt.visit og joinPrompt.notNow: om vi allerede har spurt om du vil bli med, og at du svarte «Ikke nå». Slik spør vi deg ikke for ofte. Den første slettes når du lukker fanen. Den andre blir værende til du tømmer lagringen i nettleseren.
- kept-sketch: det du skrev i det lille skrivefeltet på forsiden, slik at det blir et utkast i den nye kontoen din. Slettes når du registrerer deg. Vi bruker det ikke etter 30 dager.
- reading-place-before-sign-in: hvor du var i en fortelling før du logget inn, slik at den havner i biblioteket ditt. Slettes når du logger inn. Vi bruker det ikke etter en dag.
- social-sign-up-answers: svarene dine fra registreringen, også fødselsdatoen din, mens du er hos Google, Microsoft eller Discord. Slettes når du kommer tilbake eller lukker fanen.
- visitor-said-mature og visitor-said-historical: at du godtok å åpne en fortelling med innhold for voksne eller et historisk dokument mens du var logget ut. Slettes når du lukker fanen.
- finish-account-shown-…: at vi har vist deg siden «Gjør ferdig kontoen» under dette besøket. Slettes når du lukker fanen.
- recipe-ticks:… og cook-view:…: ingrediensene du har krysset av i en oppskrift, og steget du er på. Avkryssingene blir værende til du fjerner dem. Vi glemmer steget etter 12 timer.
- canva-trip: hvilken fortelling du lager et omslag til, mens du er hos Canva. Slettes når du lukker fanen.
- staleBuildReloadAt: når siden sist ble lastet på nytt for å hente en nyere versjon av {{productName}}. Slettes når du lukker fanen.
- staff-…: hvordan teamet vårt har ordnet sine egne sider. Bare teamet har disse.

Hva vi ikke lagrer. Ingen informasjonskapsler for reklame, ingen for analyse og ingenting som følger deg på andre nettsteder. Vi teller besøk uten informasjonskapsler.

Fordi alt vi lagrer, trengs for at {{productName}} skal fungere, krever ikke loven at vi spør først. Derfor er det ikke noe banner om informasjonskapsler.

Hvert nytt skript eller element som lagres, blir kontrollert før det tas i bruk, slik at denne listen alltid stemmer.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'da', $legal_text$Privatlivspolitik$legal_text$,
  $legal_text$## Kort fortalt

- Vi indsamler så lidt, vi kan: din e-mail, dit brugernavn, din fødselsdato og det, du vælger at lægge op.
- Vi bruger det til at drive din konto, holde folk sikre og følge loven. Vi bruger det aldrig til at vælge annoncer, og vi sporer dig ikke.
- Hvis du er for ung til selv at give samtykke i dit land (under 16 i Rumænien), skal en forælder eller værge også give samtykke.
- Nogle få virksomheder hjælper os, de fleste i EU. Hver af dem er nævnt her.
- Du kan se, downloade, rette og slette dine data. Du kan også klage til IMY, den svenske databeskyttelsesmyndighed, eller til myndigheden, hvor du bor.

## 1. Hvem der passer på dine data

**Kort fortalt**

- {{operatorName}}, grundlæggeren, der driver {{productName}}, er ansvarlig for dine data.
- Spørgsmål om dine data: {{privacyEmail}}.

**Hele teksten**

{{productName}} drives af sin grundlægger, {{operatorName}}, som privatperson. Hvis et selskab overtager senere, fortæller vi dig det, før det sker. Vores postadresse står på siden Kontakt. Vi er »dataansvarlig« for dine personoplysninger. Det betyder, at vi bestemmer, hvordan og hvorfor de bliver brugt, og at vi har ansvaret for at passe på dem.

Sådan kontakter du os om dine data: {{privacyEmail}} eller Kontakt os under Indstillinger. Du kan skrive på rumænsk eller engelsk.

Med vores størrelse behøver vi ikke at udpege en databeskyttelsesrådgiver. Spørgsmål om dine data sendes til {{privacyEmail}}.

Klasserum. I et klasserum er skolen ansvarlig for de oplysninger, læreren giver, for eksempel undervisningsmateriale, karakterer og feedback. Eleverne ejer deres arbejde, og vi er ansvarlige for alt andet på {{productName}}.

Denne politik kan ændre sig. Hvis vi laver en vigtig ændring, fortæller vi dig det på {{productName}}, før den gælder. Vi gemmer alle tidligere versioner med dato. Hvis du vil læse en af dem, så spørg os.

## 2. Hvad vi indsamler

**Kort fortalt**

- Din e-mail, din adgangskode, din fødselsdato, dit brugernavn og dit pseudonym, hvis du tilføjer et. Vi gemmer din adgangskode i en form, som ingen kan læse.
- Det, du skriver, kommenterer og sender i beskeder, og de billeder, du uploader.
- I Storbritannien, Australien og Brasilien resultatet af din alderskontrol hos Didit: bestået eller ikke. Aldrig billedet.
- Dit land, som vi aflæser af din forbindelse, når du opretter din konto. Hvis du blev medlem til og med 12. december 2026, kan du selv have valgt det sammen med din provins eller delstat. Afsnit 3 siger, hvad vi bruger det til.
- Kun i Canada og USA: din provins eller delstat, hvis den har sine egne aldersregler. Vi aflæser den af din forbindelse, når du opretter din konto.

**Hele teksten**

Vi indsamler så lidt, vi kan. Her er det hele.

Det, du giver os:

- Din konto: din e-mailadresse, din adgangskode og din fødselsdato. Vi gemmer adgangskoden i en omkodet form, som ingen kan læse, heller ikke vi. Vi beder aldrig om dit juridiske navn.
- Pro, hvis du har det gratis: hvorfor du fik det, og hvilken dato det slutter. Grunden er enten et invitationslink, eller at du blev medlem senest 31. januar 2027. Ingen andre på {{productName}} kan se det.
- Din profil: dit brugernavn og dit pseudonym og din bio, hvis du tilføjer dem. Vi gemmer den tegnede avatar, du bygger, som en liste over dine valg. Den er aldrig et foto, og intet bliver uploadet.
- Dine indstillinger: sproget på webstedet, og hvordan det ser ud for dig (tema, lyst eller nat). Vi gemmer også de kategorier og emneord, du kan lide, og din region, hvis du vælger en.
- Din fødselsdagsmåned, hvis du tilføjer en: kun måneden, aldrig dagen eller året. Kun du kan se den, og vi bruger den kun til at ønske dig en god fødselsdagsmåned. Du kan fjerne den under Indstillinger når som helst.
- Det, du laver: fortællinger, kapitler, kladder, kommentarer, forumindlæg, private beskeder, billeder og tegninger. Også de aldersgrænser og den mærkning, du giver dine fortællinger.
- Det, du gør: likes, hvem du følger, dit bibliotek, og hvor du er i en fortælling, og private nedstemmer (kun vores medarbejdere kan se dem). Læsninger tælles pr. dag som samlede tal, ikke som en liste over, hvem der læste hvad. Der er én undtagelse. I en klasse, der bruger point, noterer vi, hvilke klassekammeraters kapitler du har åbnet, for du kan kun give point til et kapitel, du har åbnet. Din lærer og dine klassekammerater kan ikke se den note.
- Dine skrivedage: hvor mange ord du føjer til dine kapitler hver dag. Vi gemmer kun antallet, aldrig selve ordene. Ingen andre medlemmer kan se det.
- Når du kontakter os: supportbeskeder, rapporter, du laver, klager og anmodninger om data.
- Lærermærke, hvis du beder om et: din skole-e-mail eller det bevis, du sender. Vi sletter beviset, når vi har kontrolleret det.
- Aldersbevis, kun hvis vi beder dig om det: et dokument som et pas, et id-kort eller en fødselsattest. Et menneske på vores team bruger det til at kontrollere din alder og til intet andet. Vi sletter det, så snart vi har afgjort sagen, senest inden for 30 dage. Hvis du ikke har noget dokument, kan en forælder eller værge hjælpe. Så har vi deres e-mailadresse, deres legitimation og din fødselsattest.

Det, vi får fra andre:

- Didit: resultatet af din alderskontrol, som er »13 år eller derover«, »18 år eller derover« eller ikke bestået. Vi får også datoen, og hvordan kontrollen blev lavet (skøn ud fra en selfie eller kontrol ved et menneske). Didit sender os aldrig billedet. Vores server læser den skønnede alder én gang for at sammenligne den med din fødselsdato og gemmer den aldrig.
- Din forælder eller værge, hvis du er for ung til selv at give samtykke i dit land: deres e-mailadresse og deres svar. Vi gemmer også datoen og den version af denne politik, de så.
- Google, Microsoft eller Discord, hvis du logger ind med dem: din e-mailadresse. Hvis du tillader det, får vi også dit navn (fra Discord dit brugernavn). De fortæller os ikke din alder.
- Dit land: Når du opretter en konto, aflæser vi det af din internetforbindelse og gemmer kun landekoden. I Canada og USA aflæser vi også din provins eller delstat. Vi gemmer kun koden for den, hvis stedet har sine egne aldersregler.
- Din tidszone, for eksempel Europe/Stockholm: Vi læser den fra din enhed, når du bruger {{productName}}. Vi gemmer kun den seneste. Intet andet medlem kan se den, og vores medarbejdersider viser den ikke.
- Din IP-adresse (det nummer, der identificerer din internetforbindelse): Når du opretter en konto, gemmer vi adressen i en omkodet form i 30 dage af hensyn til sikkerheden. Supabase, der står for vores log-in, gemmer også den fulde adresse for hvert log-in, indtil du logger ud på den enhed. Vi bruger ikke den fulde adresse, og vi viser den ikke til nogen, med én undtagelse. Hvis vores medarbejdere bekræfter et formodet seksuelt billede af et barn, gemmer vi de IP-adresser, vi har for den konto, til politiet. Hvis en udelukket konto har brugt den samme omkodede adresse inden for de seneste 30 dage, ser en moderator på den nye konto. Vi blokerer ingen på grund af det, for skoler og familier deler forbindelser.
- Hvordan appen virker for dig: Vi gemmer en note, hver gang appen beder vores servere om noget. Den siger, hvilken slags anmodning det var, om den lykkedes, dens fejlkode, og hvor lang tid den tog. Den siger også, hvilken side du var på, appens version og, hvis du er logget ind, din kontos id. Den siger aldrig, hvad du sendte, eller hvad du så. Kun ejeren og administratorer kan se noterne, og vi logger hver gang, nogen ser på én persons anmodninger. Vi sletter noterne efter 30 dage.
- Andre mennesker: rapporter om dig eller dit indhold og, i et klasserum, det, din lærer tilføjer.
- Myndigheder: påbud og anmodninger, de sender os.
- Vores medarbejdere: korte noter, de skriver til hinanden på din konto. Det er for eksempel, hvad du spurgte supporten om, eller hvad en moderator har kontrolleret. Noterne indeholder fakta og er aldrig offentlige. Du kan bede om at se dem.

Dit bruger-id. Hver konto får et tilfældigt, permanent id, der forbinder alt, hvad du laver på {{productName}}. Intet andet medlem ser det nogensinde. Vores medarbejdere kan se det, så de kan finde den rigtige konto. Du finder det i dine egne datadownloads.

Det, vi aldrig indsamler:

- dit juridiske navn;
- din præcise placering;
- dine kontakter;
- nogen selfie.

Diplomer viser dit pseudonym eller brugernavn. En lærer kan udskrive klassens diplomer med rigtige navne. Læreren skriver navnene ind ved udskrivningen, og vi gemmer dem ikke.

De eneste identitetsdokumenter, vi nogensinde har, er aldersbeviser, der er sendt til os til kontrol ved et menneske. Vi sletter dem, så snart vi har afgjort sagen (se »Aldersbevis« nedenfor).

Det, du skal give os. For at oprette en konto har vi brug for din e-mailadresse, en adgangskode eller et link til at logge ind og din fødselsdato. Hvis du er for ung til selv at give samtykke i dit land, har vi også brug for din forælders eller værges samtykke. Uden det kan vi ikke åbne en konto til dig. Alt andet bestemmer du selv.

Alderskontrol i Storbritannien, Australien og Brasilien. Hvis du bliver medlem fra et af disse lande, skal du også igennem en alderskontrol hos Didit.

## 3. Hvorfor vi bruger det

**Kort fortalt**

- For at drive din konto og vise dit arbejde til læserne.
- For at holde folk sikre med alderskontrol, samtykke fra forældre og moderering, som kan omfatte kontrol af billeder.
- Vi bruger dine data for at give dig den tjeneste, du har tilmeldt dig, fordi loven kræver det, eller for at holde {{productName}} sikkert. Nogle få valgfrie ekstra funktioner kræver dit samtykke. Hver brug og grunden til den står nedenfor.

**Hele teksten**

Loven siger, at vi skal have en gyldig grund, et »retsgrundlag«, til hver måde, vi bruger dine data på. Det er disse grunde, vi bruger:

- Kontrakt: Vi har brug for dataene for at give dig det, du har tilmeldt dig.
- Retlig forpligtelse: En lov siger, at vi skal bruge dataene.
- Samtykke: Du, eller din forælder eller værge, har sagt ja.
- Legitim interesse: Vi har en god grund til at bruge dataene, og dine rettigheder vejer ikke tungere. Du kan gøre indsigelse.
- Vitale interesser: Vi skal beskytte nogens liv eller sikkerhed.

Her er hver brug og grunden til den.

Drive din konto og vise dit arbejde. Det omfatter:

- at oprette din konto og give dig gratis Pro, hvis du har det;
- at vise dine fortællinger, kommentarer og indlæg til de læsere, dine indstillinger tillader;
- beskeder, notifikationer, dit bibliotek og dine indstillinger.

Retsgrundlag: kontrakten mellem os. Det er de ting, du tilmeldte dig, da du accepterede vilkårene (GDPR art. 6, stk. 1, litra b). Hvis du er for ung til selv at give samtykke i dit land, skal din forælder eller værge også sige ja.

Din fødselsdato. Vi bruger den til at anvende aldersreglerne på den rigtige dag. Reglerne afgør, hvilke fortællinger du kan se, og hvornår beskyttelsen af personer under 18 gælder. Hvor dit land kræver det, afgør de også, om en forælder eller værge skal sige ja. Vi beder om hele datoen, fordi et årstal alene ikke kan fortælle os den præcise dag, du fylder 13, 16 eller 18.

Retsgrundlag: kontrakten med dig (GDPR art. 6, stk. 1, litra b) og vores retlige forpligtelser til at beskytte mindreårige (GDPR art. 6, stk. 1, litra c; DSA art. 28).

Kontrol af din alder. Loven kræver en egentlig alderskontrol i Storbritannien, Australien og Brasilien. Hvis du bliver medlem fra et af disse lande, kontrollerer Didit din alder. Vi gemmer resultatet, hvordan kontrollen blev lavet og hvornår. I andre lande er der ingen selfie. Vi bruger den fødselsdato, du angiver. Hvis vi har god grund til at tro, at den er falsk, beder vi dig om et aldersbevis (vilkårene, afsnit 2).

Retsgrundlag: vores retlige forpligtelse i de lande. For skønnet ud fra en selfie er det dit udtrykkelige samtykke på Didits skærm (GDPR art. 9, stk. 2, litra a).

Aldersbevis. Nogle gange er vi nødt til at kontrollere din alder manuelt. Det kan for eksempel være, at en alderskontrol ikke passer med den fødselsdato, du har angivet. Eller vi kan have god grund til at tro, at en fødselsdato er falsk. Så åbner vi en supportsag og beder dig om et aldersbevis. Indtil vi har afgjort sagen, kan du kun læse.

Vi beder også om et aldersbevis, hvis du fortæller os, at din fødselsdato er forkert, datoen på din konto siger, at du er under 18, og den rigtige dato gør dig ældre. Mens vi kontrollerer det, kan du bruge din konto som før.

Du kan sende et pas, et id-kort eller en fødselsattest. Ethvert officielt dokument, der viser din fødselsdato, er godt nok, for ikke alle på din alder har et id-kort. Send hele dokumentet, uden at noget er tildækket eller skåret af, så vi kan se, at det er ægte.

Hvis du ikke har noget dokument, kan en forælder eller værge hjælpe. Du giver os deres e-mailadresse, og vi sender dem et privat link. De sender deres egen legitimation og din fødselsattest. Vi bruger kun begge dele til at bekræfte din alder, og at de er din forælder eller værge. Reglerne om sletning nedenfor gælder også for deres filer.

Et menneske på vores team kontrollerer det. Vi ser kun på din fødselsdato, og om dokumentet er ægte. Vi kopierer intet andet fra det, og vi bruger det kun til at bekræfte din alder. Vi sletter filen, så snart vi har afgjort sagen, senest inden for 30 dage. Vi gemmer kun resultatet, datoen, og hvem der afgjorde det.

Hvis vi retter din fødselsdato, gemmer vi den nye dato på din konto. Vores medarbejderlog gemmer den gamle og den nye dato i 3 år.

Retsgrundlag: vores retlige forpligtelse til at beskytte mindreårige (GDPR art. 6, stk. 1, litra c; DSA art. 28) og kontrakten med dig (GDPR art. 6, stk. 1, litra b).

Medlemmer, der kom til før 12. december 2026. Næste gang du logger ind, beder vi om din fulde fødselsdato. Vi beder dig også bekræfte din e-mailadresse, hvis du ikke har gjort det. Vi gemmer året og måneden ved siden af den fulde dato, fordi nogle af vores aldersregler kun læser dem.

Samtykke fra en forælder eller værge, når du er for ung til selv at give samtykke i dit land. Vi beder om det, registrerer det og kontrollerer en forælders anmodning op mod det. Retsgrundlag: Loven kræver, at vi får det, og at vi kan vise, at vi har fået det.

Foreslå skribenter til andre læsere. Vi viser dit brugernavn eller pseudonym, din avatar og dine publicerede fortællinger i lister som Nye skribenter på vej frem og Skribenter at følge. Det gør vi kun, mens »Foreslå mig og mine fortællinger til andre« er slået til under Indstillinger › Privatliv. Det er slået til fra starten for voksne og slået fra for alle under 18.

Hvis du er for ung til selv at give samtykke i dit land, skal din forælder eller værge også sige ja. Det er adskilt fra samtykket til kontoen, og de kan trække det tilbage når som helst.

Retsgrundlag: for voksne vores legitime interesse i at hjælpe læsere med at finde skribenter. Du kan slå det fra når som helst. For medlemmer under 18 dit samtykke, fordi du selv slår det til. Hvis du er for ung til selv at give samtykke i dit land, også din forælders eller værges samtykke.

Holde folk sikre. Vi læser rapporter, modererer, giver advarsler, lukker konti midlertidigt, sender begrundelser og behandler klager. Når nogen rapporterer noget, eller når vi åbner en sag om det på en anden måde, gemmer vi en kopi af teksten, som den var i det øjeblik. Hvis teksten bliver ændret eller slettet senere, kan vores medarbejdere stadig se, hvad der blev rapporteret. For en fortælling gemmer vi titlen, bagsideteksten og indstillingerne, ikke kapitlerne. Vi kontrollerer også billeder, når de bliver uploadet, mens den kontrol er slået til. Retsgrundlag: vores retlige forpligtelser efter EU's regler for platforme. Det er også vores legitime interesse i at holde {{productName}} sikkert, især for unge.

Beskytte nogen, der er i fare. Hvis nogens liv eller sikkerhed er i fare, kan vi dele det, der er nødvendigt, med politiet eller alarmberedskabet. Retsgrundlag: vores retlige forpligtelse til at anmelde trusler mod liv eller sikkerhed og beskyttelse af nogens vitale interesser.

IP-adresser til politiet. Hvis vores medarbejdere bekræfter et formodet seksuelt billede af et barn, gemmer vi de IP-adresser, vi har for den konto, så politiet kan finde den, der brugte dem. Retsgrundlag: vores legitime interesse i at beskytte børn.

Konti, der er lukket ved en udelukkelse. Vi skjuler kontoen og alt i den for alle undtagen vores medarbejdere. Vi beholder den som bevis i 12 måneder, så vi kan besvare en klage. Vi beholder også en omkodet form af e-mailadressen, så den ikke kan bruges til at blive medlem igen, så længe udelukkelsen varer.

Når vi lukker din konto, sender vi dig en e-mail med et link til en kopi af dine data, med dine fortællinger i. Du behøver ikke at bede om det. Af det, du har lavet, udelader vi kun det, der er ulovligt at dele. Vi fortæller dig, hvad vi har udeladt og hvorfor. Kopien indeholder heller ikke oplysninger om andre personer, vores interne noter eller visse data om sikkerhed og tryghed. De mangler i alle downloads af data. Hvis loven eller en politisag tvinger os til at vente, sender vi kopien senere. Hvis du aldrig har bekræftet din e-mailadresse, så skriv til os fra den adresse, og vi sender dig linket. Linket virker i op til 7 dage. Hvis det ikke længere virker, så bed os om et nyt. Retsgrundlag for kopien: vores kontrakt med dig, vilkårene.

Vi sletter dine fortællinger, kommentarer, forumindlæg, beskeder og din profil 12 måneder efter at udelukkelsen begyndte. Vi sender dig en e-mail 30 dage før. Afsnit 5 nævner to tilfælde, hvor vi sletter det efter 30 dage. Hvis du beder os slette det før, sender vi dig kopien først og sletter det inden for en måned efter din anmodning. Når vi har slettet det, kan vi ikke hente det tilbage, heller ikke hvis du får medhold i en klage. Vi beholder udelukkelsen, sagen om den og den omkodede e-mailadresse i længere tid. Vi beholder også de optegnelser, som afsnit 5 nævner med deres egen frist. Hvis loven tvinger os til at beholde noget længere, beholder vi kun det.

Hvis vi ophæver udelukkelsen, sletter vi den omkodede adresse, og du kan slette kontoen. Du kan gøre indsigelse mod det, vi beholder. Så ser et menneske på dine grunde og svarer dig. Retsgrundlag for det, vi beholder: vores legitime interesse i at holde udelukkede personer ude og i at kunne vise, hvorfor vi lukkede kontoen.

Påbud fra myndigheder. Vi efterkommer påbud om fjernelse og andre påbud og beholder fjernet indhold, sådan som loven kræver. Retsgrundlag: retlig forpligtelse.

Sikkerhed og beskyttelse mod spam. Omkodede IP-adresser, IP-adressen for hvert log-in, grænser for log-in og grænser mod spam. Retsgrundlag: vores legitime interesse i at holde konti og {{productName}} sikre.

Holde appen kørende. Registreringen af appens anmodninger (ovenfor), så vi kan finde og rette fejl og spore et problem, du fortæller os om. Retsgrundlag: vores legitime interesse i en app, der virker.

Dit land. Vi spørger ikke om det. Vi aflæser det af din forbindelse, når du opretter din konto, og vi aflæser aldrig din præcise placering. Det bestemmer de aldersgrænser, der gælder for dig: alderen for at blive medlem og den alder, under hvilken en forælder eller værge skal sige ja. Vi bruger det også til at skjule fortællinger, der ikke er tilgængelige, hvor du er. Og vi tæller læsninger, likes, kommentarer og medlemmer pr. land som samlede tal.

Retsgrundlag: vores retlige forpligtelse til at anvende aldersreglerne, hvor du bor. For de andre formål er det vores legitime interesse i at respektere ophavsretten og vise, hvad der er populært i hvert land.

Din provins eller delstat, kun i Canada og USA. Nogle provinser og delstater har deres egne aldersregler (se »Aldersgrænser i hvert land«). Når du opretter din konto der, aflæser vi din provins eller delstat af din forbindelse, så de rigtige aldersgrænser gælder. Vi aflæser aldrig din præcise placering. Vi gemmer den kun, hvis stedet har sine egne aldersregler, og vi bruger den ikke til andet.

Nogle gange kan vi ikke se, hvilken provins eller delstat du er i. Så gælder de strengeste aldersgrænser i det land:

- i Canada skal en forælder eller værge sige ja, hvis du er under 14;
- i USA kan du ikke blive medlem, hvis du er under 14. En forælder eller værge skal sige ja, hvis du er under 18.

Hvis vi tog fejl, så skriv til os, og vi retter det. Retsgrundlag: vores legitime interesse i at følge alderslovene på det sted, hvor du bor, og i at beskytte mindreårige.

Svare dig. Vi svarer på supporthenvendelser og anmodninger om data. Retsgrundlag for support: kontrakten mellem os (GDPR art. 6, stk. 1, litra b). Retsgrundlag for anmodninger om data: vores retlige forpligtelse til at svare på anmodninger om dine data.

Lærermærker og diplomer. Vi kontrollerer, at du underviser, og udskriver diplomer med dit pseudonym eller brugernavn. Retsgrundlag: dit samtykke for Lærermærket; kontrakten med dig for diplomer (GDPR art. 6, stk. 1, litra b).

Beholde forumindlæg, efter at en konto er slettet. For at samtalerne stadig giver mening, bliver indlæg stående under »Slettet konto«. Retsgrundlag: vores legitime interesse i, at diskussioner kan læses. Du kan bede os fjerne personoplysninger i dem.

Beholde optegnelser i tilfælde af en tvist. Vi beholder rapporter og afgørelser i en begrænset periode, efter at de er afsluttet. Retsgrundlag: vores legitime interesse i at kunne vise, hvad der skete, hvis en afgørelse bliver anfægtet.

Tælle, hvad der virker. Vi tæller disse ting som samlede tal, uden cookies og uden at spore nogen:

- publicerede værker, kapitler og kommentarer;
- læsninger og færdiglæste kapitler;
- nye konti, aktive medlemmer og læsere, der kommer igen;
- skribenter, der føjer ord til deres kapitler, og hvor mange ord de tilføjer tilsammen;
- minutter i appen og minutter med læsning.

For at tælle aktive medlemmer gemmer vi én dato pr. medlem: den seneste dag, du brugte appen. Hver ny dag erstatter den gamle, så datoen bliver aldrig til en liste over dage eller sider. Vi sletter datoen 35 dage efter dit seneste besøg.

For at tælle skribenter og ord bruger vi alle medlemmers skrivedage. Vi gemmer kun de samlede tal, og de viser aldrig, hvem der skrev. Vi kan vise en måneds samlede tal på vores sider, men kun når mindst fem medlemmer skrev den måned.

Vi tæller også, hvor mange medlemmer hvert land har. Vi kan vise det samlede tal på vores sider, kun for lande med fem medlemmer eller flere. Tallet omfatter medlemmer i alle aldre og viser aldrig nogens navn eller alder.

Retsgrundlag: vores legitime interesse i at vide, hvordan det går {{productName}}, og i at vise det.

Slette konti, som ingen bruger. Til det gemmer vi en anden dato, adskilt fra den ovenfor: den seneste dag, du loggede ind eller brugte appen. Hver ny dag erstatter den gamle. Vi beholder denne dato, så længe du har en konto. Så længe ingen bruger en konto, sker dette:

- vi sender en påmindelse på e-mail én gang om året og hver 3. måned i det femte år;
- efter 5 år skriver vi til dig på e-mail, at kontoen bliver nedlagt om 30 dage;
- den dag, den bliver nedlagt, sender vi en e-mail med et link til at downloade en kopi af dine data. Linket virker i 14 dage fra den dag, og du skal logge ind for at bruge det;
- derefter sletter vi kontoen og alt i den på samme måde, som når du selv sletter den.

Hvis du vil beholde kontoen, så log ind og brug webstedet når som helst inden da. Det er ikke nok kun at downloade kopien. Retsgrundlag: Vi opbevarer kun personoplysninger, så længe der er brug for dem (GDPR art. 5, stk. 1, litra e).

Fortællingsarkivet. Når vi sletter en konto, der ikke bliver brugt, beholder vi dens fortællinger, kapitler og Story Atlas (ikke billeder) i et privat arkiv i 5 år mere. Det gør vi, så skribenten kan få dem tilbage. Ingen læser arkivet, heller ikke vores team. Intet bliver arkiveret, når du selv sletter din konto.

Sammen med de fortællinger, vi beholder, gemmer vi det, der lader os genkende skribenten: fødselsåret, pseudonymet og brugernavnet. Vi gemmer også en omkodet form af e-mailadressen (en hash), aldrig selve adressen.

For at få fortællingerne tilbage åbner du en ny konto med den samme e-mailadresse og bekræfter den. Derefter angiver du fødselsåret og enten pseudonymet, brugernavnet eller titlen på en fortælling. Tre forkerte forsøg låser formularen i et døgn.

Vi sletter arkivet efter 5 år. Vi sletter det før, hvis fortællingerne bliver hentet tilbage, hvis du beder os om det, eller hvis {{productName}} lukker. Retsgrundlag for arkivet: vores og skribentens legitime interesse i ikke at miste deres arbejde (GDPR art. 6, stk. 1, litra f). Du kan gøre indsigelse når som helst.

Forslag ud fra det, du læser. Når du læser en fortælling færdig, kan den tælle med i »Fortællinger, der ligner«. Den liste viser fortællinger, som mindst 5 af de samme læsere har læst færdig. Den bruger samlede tal uden navne. Siden Læs viser også »Fordi du har læst« ud fra de fortællinger, du har læst færdig. Det er slået til for voksne og slået fra for alle under 18. Du kan slå det fra eller til under Indstillinger › Privatliv. Retsgrundlag: vores legitime interesse. For medlemmer under 18 er det deres eget valg at slå det til.

Din tidszone og dine læsedage. Vi bruger din tidszone til stille timer, påmindelser, tidspunkterne i dine e-mails og dit læsediagram. Vi bruger den ikke til andet. Hvis vi ikke kender den, bruger vi dit lands vigtigste tidszone. Hvis du beder os tælle dine læsedage, med eller uden dage i træk, gemmer vi også de minutter, du læser hver dag, dit daglige mål og tidspunktet for din påmindelse. Intet andet medlem kan se dem. Retsgrundlag: kontrakten med dig. For de stille timer, der beskytter medlemmer under 18, er det vores legitime interesse i at lade dem hvile om natten.

Dine skrivedage. Vi viser dig, hvilke dage du skrev, og hvor langt du er nået i din skrivemåned. Retsgrundlag: aftalen med dig.

Skriver lige nu. Din avatar kan blive vist i rækken »skriver lige nu« på forsiden, hvis:

- du er 18 år eller derover;
- din profil er åben for alle;
- du har gemt eller publiceret et kapitel inden for de seneste 7 dage.

Hvert ansigt linker til en profil. Rækken viser aldrig, hvad nogen skriver, og tallet ved siden af er et samlet tal. Når ingen har skrevet, bliver rækken ikke vist. Personer, du har blokeret, ser dig aldrig der. Vi viser aldrig nogen under 18.

Det er slået til for voksne. Du kan slå det fra når som helst under Indstillinger › Privatliv (»Vis mig i Skriver lige nu«). Vi gemmer intet nyt til det ud over det valg. Retsgrundlag: vores legitime interesse i at vise, at virkelige mennesker skriver her. Du kan gøre indsigelse ved at slå det fra.

Adgangsnøgler. En adgangsnøgle lader dig logge ind med dit fingeraftryk, dit ansigt eller din skærmlås i stedet for en adgangskode. Hvis du tilføjer en, gemmer vi kun dens offentlige nøgle og et navn til den. Den offentlige nøgle er en kode, der lader os kontrollere, at det er dig, og den kan ikke bruges til at logge ind. Navnet gør, at du kan kende dine adgangsnøgler fra hinanden. Dit fingeraftryk, dit ansigt eller din skærmlås forlader aldrig din enhed.

Links og koder til at logge ind. Hvis du logger ind med et link eller en kode, sender vi det til din kontos e-mailadresse gennem Brevo. Det virker én gang og udløber efter en time.

Hvor vi bygger på en legitim interesse, kan du gøre indsigelse, som forklaret under »Dine rettigheder«.

Trække samtykket tilbage. Vi bygger kun på dit samtykke ved valgfrie ekstra funktioner. Du kan trække det tilbage når som helst ved at skrive til {{privacyEmail}} eller via Kontakt os. Det, vi gjorde, før du trak det tilbage, er stadig lovligt. Hvis du vil have os til at holde op med at bruge dine data til at drive din konto, så slet din konto.

Når du er for ung til selv at give samtykke i dit land. Det sted, hvor du bor, bestemmer, fra hvilken alder du selv kan give samtykke til brugen af dine data. Den er 16 i Rumænien. »Aldersgrænser i hvert land« viser de andre lande. Er du yngre end det, skal en forælder eller værge også sige ja. Vi sender dem et link på e-mail. Indtil de siger ja, kan du kun læse. En forælder eller værge kan trække sit samtykke tilbage når som helst. Så kan du kun læse, og vi fortæller jer begge, hvad der sker derefter.

Beskyttelse af personer under 18. Hvis du er under 18, begynder dine indstillinger med de mest private valg. Voksne kan aldrig skrive til nogen under 16. Hvis du er 16 eller 17, er beskeder fra voksne slået fra, medmindre du slår dem til, og det kan kun du gøre. Intet på {{productName}} fortæller en voksen, hvor gammel du er. Du får ingen e-mails med markedsføring, og der er stille timer for notifikationer.

Automatiske afgørelser. Vi lader aldrig en computer alene træffe en afgørelse om dig, der har retsvirkning eller på lignende måde påvirker dig alvorligt. Nogle ting er delvist automatiske, og der er altid et menneske at få fat i:

- Alderskontrollen. Didits skøn ud fra en selfie afgør, hvilken aldersgruppe du er i. Hvis resultatet er forkert, kan du bede en af vores medarbejdere kontrollere din alder. De kan bede dig om et aldersbevis.

Det, vi aldrig gør. Vi sælger ikke dine data. Vi bruger dem ikke til at vælge annoncer, for nogen. Kun »Fordi du har læst« laver forslag til dig ud fra de fortællinger, du har læst færdig. »Fortællinger, der ligner« bruger kun samlede tal uden navne. Én indstilling stopper begge fra at bruge de fortællinger, du læser færdig (se »Forslag ud fra det, du læser«).

## 4. Hvem ellers ser dem

**Kort fortalt**

- Didit, til alderskontrollen.
- De virksomheder, der hoster {{productName}} og sender vores e-mails, hver med en kontrakt med os. De fleste er i EU.
- Vi bruger ikke dine data til at vælge annoncer.

**Hele teksten**

Andre på {{productName}}. De læsere, som dine indstillinger og aldersgrænser tillader, ser det, du publicerer, under dit pseudonym eller brugernavn. De personer, du skriver til, ser dine beskeder. Medlemmer af et rum eller en klasse ser det, du skriver i det rum, og din lærer ser det, du deler med klassen. Hvis du er voksen og ikke har slået det fra, kan besøgende se, at du skriver lige nu (afsnit 3). De ser aldrig, hvad du skriver der.

Skribenter ser kun deres læsere som samlede tal. Under fem læsere ser de »færre end 5«. Ingen andre ser din e-mailadresse, din alder, din fødselsdato eller resultatet af din alderskontrol.

Søgemaskiner og AI-værktøjer. Søgemaskiner og AI-værktøjer, for eksempel AI-søgning, kan åbne to ting, så folk kan finde dem:

- forsiderne til publicerede fortællinger (titel, pseudonym, bagsidetekst og emneord);
- profiler for medlemmer på 18 år og derover.

De virksomheder gemmer og bruger det, de læser, efter deres egne regler. De kan ikke åbne teksten i dine kapitler, profiler for medlemmer under 18, dine beskeder eller dine læselister. Vi giver aldrig det, du skriver, til nogen, så de kan træne AI. Retsgrundlag: vores legitime interesse i at hjælpe læsere med at finde fortællinger og skribenter (GDPR art. 6, stk. 1, litra f).

Vores medarbejdere. Kun medarbejdere, der har brug for dine data i deres arbejde, kan se dem. Vi logger det, når de åbner noget følsomt, for eksempel din fulde e-mailadresse, en rapporteret besked, et tilbageholdt billede eller dit aldersbevis. De læser kun private beskeder, når beskederne er en del af en rapport, eller loven kræver det. Når et menneske kontrollerer din alder, ser den medarbejder din fødselsdato og det aldersbevis, du sender. Det gør ingen andre på vores team.

Virksomheder, der arbejder for os. Disse virksomheder behandler data efter vores instrukser under en kontrakt, der beskytter dem (en databehandleraftale). Kun Didit bruger også nogle data til sit eget formål, og linjen om Didit nedenfor siger hvilket:

- Didit (alderskontrol). Vores kontrakt er med Didit Identity, Inc., en virksomhed i USA. Selve kontrollen foregår i EU (Irland) og bliver gemt der. Didit behandler selfien for at kontrollere din alder og beholder kun det, vores kontrakt med dem tillader. Didit bruger også nogle data fra kontrollerne til at forebygge svindel, i en form, der skjuler, hvem du er. Den brug er Didit ansvarlig for, ikke vi.
- Supabase (vores database, log-in og lagring af filer), i EU (Irland).
- Cloudflare (hosting af webstedet gennem Cloudflare Pages), en amerikansk virksomhed, der er omfattet af EU–U.S. Data Privacy Framework.
- Brevo (sender vores e-mails), i EU.
- Google Workspace (vores e-mailindbakke). Google får de e-mails, du sender os. Google er omfattet af EU–U.S. Data Privacy Framework.

- Cloudflare Workers AI (smart søgning). Når du søger, laver Cloudflare dine søgeord om til tal. Det samme sker med fortællingernes offentlige titler, bagsidetekster og emneord. Så kan vi finde fortællinger, der betyder det samme, også når ordene er forskellige eller stavet forkert. Cloudflare gør det kun for os, gemmer intet og træner aldrig på det. Til søgningen sender vi aldrig kapiteltekst, private beskeder eller noget om dig. Cloudflare er omfattet af EU–U.S. Data Privacy Framework.
- Cloudflare Workers AI (oversættelse af rapporter). Når vores moderatorer ikke kan læse sproget i en rapport, kan de få teksten oversat af en maskine. Cloudflare får den rapporterede tekst, bemærkningerne fra dem, der rapporterede den, og en eventuel klage. Hvis en privat besked bliver rapporteret, får Cloudflare også op til fem beskeder før den. Vi tilføjer ikke brugernavne, men teksten kan indeholde navne, som folk har skrevet. Cloudflare gør det kun for os og træner aldrig på teksten. Cloudflare gemmer ikke teksten, medmindre loven eller virksomhedens egne vilkår kræver det. Det er altid et menneske, der træffer afgørelsen. Cloudflare er omfattet af EU–U.S. Data Privacy Framework.

Tjenester, du vælger at bruge. Når du logger ind med Google, Microsoft eller Discord, får den virksomhed data efter sine egne privatlivsregler. Intet bliver hentet fra dem, før du trykker på deres knap.

Skoler. Hvis du er i et klasserum, får skolen de oplysninger, læreren behandler for klassen, for eksempel karakterer og feedback.

Din forælder eller værge. Hvis du er for ung til selv at give samtykke i dit land, får de anmodningen om samtykke og kan bede om dine data på dine vegne.

Myndigheder. Vi deler kun data med myndigheder, når loven kræver det, eller når nogens liv eller sikkerhed er i fare. Det kan være politiet, anklagere, domstole, PTS (hedder Digitaliseringsmyndigheten fra 1. januar 2027), IMY eller andre.

Rådgivere. Vores advokater og revisorer, når de har brug for det for at rådgive os, med tavshedspligt.

Data uden for EU. De fleste af dine data bliver i EU. Cloudflare er omfattet af EU–U.S. Data Privacy Framework, et sæt regler for databeskyttelse, som amerikanske virksomheder tilslutter sig. Vi sender kun data ud af EU i to tilfælde:

- Europa-Kommissionen har besluttet, at landet beskytter data ordentligt;
- virksomheden har underskrevet Kommissionens standardkontraktbestemmelser, som er faste regler for beskyttelse af data.

Du kan bede os om en kopi af disse garantier på {{privacyEmail}}.

Alderskontrol uden for EU. Didit er en virksomhed i USA, men den kører alderskontrollen i EU (Irland). Nogle få af Didits egne leverandører, for eksempel til e-mail og fejlrapporter, er i USA. Hvor de behandler personoplysninger, bruger Didit EU–U.S. Data Privacy Framework eller Kommissionens standardkontraktbestemmelser.

Annoncer. Vi bruger ikke dine data til at vælge annoncer, for nogen.

## 5. Hvor længe vi gemmer dem

**Kort fortalt**

- Hver slags data har sin egen frist, som står nedenfor. Rapporter bliver gemt i 3 år, efter at de er afsluttet.
- Når du sletter din konto, sletter vi dine data og dine fortællinger, bortset fra det, loven siger, vi skal beholde, og de oplysninger om menneskers sikkerhed, der står i listen nedenfor. Dine forumindlæg bliver stående, vist som »Slettet konto«.
- Hvis ingen bruger en konto i 5 år, sender vi dig en e-mail og nedlægger den 30 dage senere. Vi sletter den på samme måde 14 dage efter det. Dens fortællinger bliver i et privat arkiv i 5 år mere.

**Hele teksten**

Vi gemmer kun data, så længe vi har brug for dem. Derefter sletter vores systemer dem automatisk.

Din konto

- Konto- og profildata: så længe du har en konto. Når du sletter din konto, slår vi den fra med det samme og sletter den for altid efter 14 dage, medmindre du fortryder.
- Indholdet og profilen på en konto, der er lukket ved en udelukkelse: 12 måneder efter at udelukkelsen begyndte (30 dage i de to tilfælde nedenfor) eller inden for en måned, hvis du beder os slette dem. Så længe en klage, en sag eller et påbud fra en myndighed er åben, venter vi med det, som den handler om. Hvis udelukkelsen er ældre end denne version af politikken, begynder de 12 måneder den dag, denne version bliver offentliggjort.
- Udelukkelsen, sagen om den og den omkodede e-mailadresse: 3 år efter at udelukkelsen begyndte, eller efter at vi har afgjort din klage, hvis det er senere. Hvis vi har bekræftet et seksuelt billede af et barn, 5 år. Hvis vi kun lukkede kontoen, fordi du ikke sendte et aldersbevis, 12 måneder. Derefter sletter vi dem.
- Registreringen af, at du accepterede vilkårene og denne politik, med version og dato: Vi beholder den som bevis, efter at din konto er slettet. Vi sletter den, når ingen længere kan rejse et retskrav om den.
- Dit bruger-id bliver aldrig givet til nogen anden, heller ikke efter at din konto er slettet.
- Tilmeldinger, der aldrig bliver færdige: Hvis du ikke bekræfter din e-mail, minder vi dig om det efter 7 dage. Efter 30 dage sletter vi kontoen og alt i den.
- I et land, hvor loven kræver alderskontrollen, sletter vi kontoen og alt i den, hvis ingen kontrol er bestået inden for 14 dage, og du ikke har sendt et aldersbevis. Hvis du har skrevet noget på {{productName}}, sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail. I andre lande: Hvis vi beder om et aldersbevis, fordi vi tror, at din fødselsdato er falsk, og du ikke sender det inden for 14 dage, lukker vi kontoen. Vi sletter den, udelukkelsen og den omkodede e-mailadresse efter 12 måneder. Vi sletter også kontoen og alt i den, hvis en forælder eller værge ikke giver samtykke inden for 14 dage. Også her sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail, hvis du har skrevet noget. Hvis en forælder eller værge siger nej, sletter vi den med det samme.
- For en konto, vi har lukket, sletter vi indholdet og profilen efter 30 dage i to tilfælde. Enten har vi god grund til at tro, at du er under minimumsalderen for at blive medlem i dit land, eller også skal en forælder eller værge sige ja og har ikke gjort det. Vi sender dig kopien først. Det handler ikke om nye konti, der venter på en forælders eller værges svar: For dem gælder de 14 dage ovenfor.
- De 14 dage til alderskontrollen begynder, når du bliver medlem. De begynder forfra, hvis du flytter til et land, hvor loven kræver kontrollen, eller når vi beder dig om et aldersbevis. Hvis en forælder eller værge sender beviset, venter vi, til deres link udløber.
- Hvis du er under minimumsalderen for at blive medlem i dit land, gemmer vi intet af det, du har skrevet.

Alderskontrol

- Dit resultat, metoden og datoen: så længe du har en konto.
- Det midlertidige link mellem din konto og din session hos Didit: slettes, så snart resultatet kommer.
- Hos Didit: Vi sletter kontrollen med dens billede, så snart vi har resultatet. Didit sletter det, der er tilbage, senest efter 30 dage.

Samtykke fra en forælder eller værge

- Registreringen af samtykket: så længe kontoen findes. Den siger, hvem der gav samtykke, hvornår, hvilken e-mail det gik til, og hvilken version af denne politik de så.

Det, du laver

- Fortællinger, kapitler, kommentarer og billeder: indtil du sletter dem, eller indtil din konto bliver slettet. Det, du sletter, bliver fjernet fra vores systemer inden for 30 dage. Kopien af en rapporteret tekst kan blive gemt længere (se »Sikkerhed for mennesker« nedenfor).
- Forumindlæg: De bliver stående, efter at din konto er slettet, vist under »Slettet konto«, indtil en moderator eller rummet fjerner dem.
- Point i en klasse og noten om, hvilke kapitler du åbnede der: slettes 30 dage efter, at klassen er arkiveret, eller når du forlader klassen.
- Private beskeder: slettes, når begge personer har slettet samtalen.
- Kopier i sikkerhedskopier: overskrives inden for 30 dage.

Sikkerhed for mennesker

- Rapporter, også navn og e-mail på den, der rapporterede: 3 år efter at rapporten er afsluttet, derefter slettes de.
- Modereringsafgørelser, begrundelser og klager: 3 år efter at sagen er afsluttet, derefter slettes de.
- Kopien af en rapporteret tekst, som den var, da nogen rapporterede den, eller da sagen blev åbnet: Hvis vi traf en foranstaltning, 3 år efter at sagen er afsluttet. Hvis vi ikke traf nogen foranstaltning, 6 måneder efter at sagen er afsluttet, eller indtil vi har afgjort en klage, hvis det er senere. Derefter sletter vi den. Vi beholder kopien, også selvom du ændrer eller sletter teksten eller din konto. Rapporterede private beskeder, udelukkelser, sager om børns sikkerhed og terrorindhold har deres egne frister i denne liste.
- Rapporterede private beskeder med op til 20 beskeder før hver af dem: 3 år efter vores afgørelse, derefter slettes de.
- Indhold, der er fjernet efter et påbud om at fjerne terrorindhold: beholdes i 6 måneder, som loven kræver, medmindre en myndighed beder om længere tid.
- Indhold i en åben retssag: beholdes, indtil sagen slutter.
- Beviser, der er gemt til politiet i en sag om børns sikkerhed: så længe politiet eller en domstol har brug for dem til sagen. Derefter sletter vi dem.
- Noter, vores medarbejdere skriver på din konto: 3 år fra, at hver note blev skrevet. Vi beholder registreringen af, hvad vores medarbejdere gjorde, i lige så lang tid.
- Et formodet seksuelt billede af et barn: Vi sletter selve billedet med det samme og beholder det aldrig. Vi beholder beviserne i 5 år. Beviserne er sagen, kontoen, og hvornår billedet blev uploadet og fundet. De omfatter også filens fingeraftryk (en SHA-256-hash, en kode, der er regnet ud fra filen) og en moderators korte beskrivelse til politiet. Vi beholder dem kun længere, hvis politiet beder om dem inden for den tid. IP-adresser har deres egen frist, under »Teknisk sikkerhed« nedenfor. Hvis vi senere finder ud af, at billedet ikke viste dette, sletter vi beviserne med det samme sammen med IP-adresserne. Vi beholder dem kun, hvis politiet har bedt om dem. Hvis vi allerede har fortalt det til politiet, fortæller vi dem også, at vores afgørelse var forkert.

Teknisk sikkerhed

- Registreringen af appens anmodninger: 30 dage.
- Den fulde IP-adresse, som Supabase gemmer for et log-in: indtil du logger ud på den enhed. Et formodet seksuelt billede af et barn er undtagelsen (nedenfor).
- Omkodede IP-adresser: slettes efter 30 dage. Et formodet seksuelt billede af et barn er undtagelsen (nedenfor).
- IP-adresser, der er gemt til politiet, når vores medarbejdere bekræfter et formodet seksuelt billede af et barn: Vi beholder disse IP-adresser, fulde og omkodede, i 12 måneder. Vi beholder dem kun længere, hvis politiet beder om dem inden for den tid. Kun medarbejdere, der arbejder med børns sikkerhed, kan se dem.
- Listen over enheder, du er logget ind på: En enhed bliver på den, indtil du logger ud der eller logger ud overalt. Listen forsvinder, når du sletter din konto.

Anmodninger og support

- Dine filer med datadownload: slettes 7 dage efter, at de er klar.
- Registreringer af anmodninger om data: 3 år efter at anmodningen er afsluttet. De siger, hvad der blev bedt om, hvornår, hvordan vi kontrollerede, hvem der bad om det, og hvad vi sendte. De indeholder ikke filerne.
- Supporthenvendelser: 2 år efter at henvendelsen er afsluttet.

Valgfrie ekstra funktioner

- Bevis til Lærermærke: slettes, så snart vi har kontrolleret det. Vi gemmer kun, hvordan du bad om mærket, vores afgørelse, datoen, og hvem der afgjorde det.
- Aldersbevis: slettes, så snart vi har afgjort sagen, senest inden for 30 dage. Vi gemmer kun resultatet, datoen, og hvem der afgjorde det. Hvis en forælder eller værge hjalp, sletter vi deres e-mailadresse og linket inden for 30 dage, efter at linket er brugt eller udløbet.
- Din tidszone: kun den seneste, indtil din konto bliver slettet.
- Dine læsedage: Minutterne for hver dag bliver slettet efter 14 dage. Hvis du slår tællingen fra, sletter vi minutterne, målet og tidspunktet for påmindelsen med det samme.
- Dine skrivedage: 400 dage. Hvis din konto bliver slettet før det, sletter vi dem samtidig.
- Diplomer: slettes, når din konto bliver slettet. Diplomets kode viser så »ikke længere tilgængeligt«.

Optegnelser, loven kræver, at vi beholder

- Fakturaer og regnskabsmateriale, hvis sponsorer eller skoler betaler os: 7 år efter udgangen af det år, de hører til. Det kræver den svenske bogføringslov.

## 6. Dine rettigheder

**Kort fortalt**

- Se dine data, og download en fuld kopi under Indstillinger. Du kan åbne den i andre apps. Du får også dine fortællinger som Word-filer.
- Ret dem, slet dem, eller gør indsigelse mod, hvordan vi bruger dem.
- Klag til IMY, den svenske databeskyttelsesmyndighed, eller til myndigheden, hvor du bor.

**Hele teksten**

Du har disse rettigheder over dine data. Det er gratis at bruge dem.

- Se dine data, og få en kopi. Under Indstillinger kan du downloade alt, du har lagt på {{productName}}, plus dine kontodata og dit bruger-id. Andre apps kan læse filen. Du kan også downloade dine fortællinger som Word-filer, én pr. fortælling eller alle på én gang.
- Tag dine data med et andet sted hen. Den samme download giver dig dine data i en form, du kan flytte til en anden tjeneste.
- Ret dem. Du kan selv ændre det meste under Indstillinger. Spørg os om resten.
- Slet dem. Du kan slette din konto og dens data under Indstillinger, på enhver enhed eller på webstedet. Du kan også slette enkelte fortællinger, kommentarer og indlæg når som helst.
- Begræns, hvordan vi bruger dem, for eksempel mens vi undersøger en klage fra dig.
- Gør indsigelse mod, hvordan vi bruger dem, hvor vi bygger på vores legitime interesse. Så holder vi op, medmindre vi har stærke grunde, som loven anerkender.
- Træk dit samtykke tilbage når som helst. Se »Hvorfor vi bruger det«.
- Bed om, at et menneske ser igen på enhver afgørelse, der er truffet med et automatisk værktøj.

Sådan spørger du. Brug Indstillinger, Kontakt os eller {{privacyEmail}}. Vi svarer inden for en måned. Hvis en anmodning er kompliceret, kan vi have brug for op til to måneder mere. Det fortæller vi dig inden for den første måned.

Hvis du spørger uden for din konto, kontrollerer vi først, at du er den, du siger, du er. Vi sender et link til din kontos e-mailadresse eller beder dig logge ind. Vi sender aldrig dine data til nogen anden adresse.

Hvis du er for ung til selv at give samtykke i dit land. Du kan downloade dine egne data fra din egen konto. En forælder eller værge kan også spørge på dine vegne. Vi kontrollerer dem først op mod registreringen af samtykket.

Klager. Hvis du mener, at vi har gjort noget forkert, så fortæl os det først, hvis du kan. Du kan altid klage til Integritetsskyddsmyndigheten (IMY), den svenske databeskyttelsesmyndighed (imy.se). Du kan også klage til myndigheden, hvor du bor eller arbejder, for eksempel ANSPDCP i Rumænien (dataprotection.ro).

## 7. Cookies og lagring

**Kort fortalt**

- Ingen sporingscookies.
- Vi gemmer kun det, appen har brug for for at virke på din enhed, for eksempel for at holde dig logget ind. Derfor er der ikke noget cookiebanner.

**Hele teksten**

Vi bruger ikke sporingscookies, og vi lader ikke andre spore dig gennem {{productName}}.

Det, vi gemmer på din enhed. Kun det, {{productName}} har brug for for at virke, fordi du har bedt om at bruge det. Intet af det er en cookie. Dit log-in og de svar, du giver, før du åbner visse fortællinger, går til vores servere med hver anmodning, så vi ved, hvad vi skal vise dig. Resten bliver på din enhed, indtil du sender det, eller indtil vi gemmer det på din konto:

- auth-session: holder dig logget ind. Indtil du logger ud.
- interface-language: det sprog, du har valgt. Indtil du ændrer det.
- theme-preference, theme-look-choice og theme-shown-look: lys tilstand eller nattilstand og det udseende, du har valgt, så siden åbner med det. Indtil du ændrer dem.
- high-contrast og less-motion: dine valg om visning. Indtil du ændrer dem.
- tmc-reading-settings: dine læseindstillinger, for eksempel tekststørrelse og skrifttype. Indtil du ændrer dem.
- story-reading-language: den sprogudgave, du har valgt til en fortælling. Indtil du rydder din browsers lager.
- remembered-… (ét element for hver slags sted): hvor du var i en fortælling eller dens Story Atlas, så den åbner der igen. Vi gemmer højst 200 steder af hver slags. Indtil du rydder din browsers lager.
- recent-searches: dine seneste søgninger, som kun bliver vist til dig. Indtil du rydder dem.
- story-list-sort: hvordan du har sorteret en liste med fortællinger. Slettes, når du lukker fanen.
- path-after-sign-up: den side, du skal tilbage til, når du har oprettet en konto. Slettes, når du er tilbage.
- visitor-said-adult: at du har sagt, at du er 18 år eller derover, før du åbnede en 18+-fortælling uden at være logget ind. Indtil du rydder din browsers lager.
- forum-thread-draft:… og writing-drafts: en forumtråd eller et kapitel, du ikke er færdig med at sende. Intet går tabt, hvis forbindelsen ryger. Slettes, når det når frem til os.
- tmc-atlas-visits, atlas-storyline-view og atlas-tree-swipe-seen: hvilke tip til Story Atlas du har set, og den visning, du har valgt. Indtil du rydder din browsers lager.
- website-content:…: den seneste kopi af en side på webstedet, du har åbnet, som bliver vist, hvis siden ikke kan hentes. Indtil en nyere kopi erstatter den.
- reader-counted-chapters, forum-counted-threads og tmc-atlas-visit-counted: at dette besøg allerede har talt et kapitel, en tråd eller et besøg i Story Atlas. Så tæller vi intet to gange. Slettes, når du lukker fanen.
- closed-notices: de meddelelser, du har lukket øverst på siden. Indtil du rydder din browsers lager.
- offer-banner-hidden: det tilbud, du har lukket øverst på siden. Indtil du rydder din browsers lager.
- joinPrompt.visit og joinPrompt.notNow: om vi allerede har spurgt, om du vil være medlem, og at du sagde »Ikke nu«. Så spørger vi dig ikke for ofte. Den første slettes, når du lukker fanen. Den anden bliver, indtil du rydder din browsers lager.
- kept-sketch: det, du skrev i den lille editor på forsiden, så det bliver til en kladde på din nye konto. Slettes, når du opretter en konto. Vi bruger det ikke efter 30 dage.
- reading-place-before-sign-in: hvor du var i en fortælling, før du loggede ind, så den kommer i dit bibliotek. Slettes, når du logger ind. Vi bruger det ikke efter en dag.
- social-sign-up-answers: dine svar ved tilmeldingen, også din fødselsdato, mens du er hos Google, Microsoft eller Discord. Slettes, når du kommer tilbage eller lukker fanen.
- visitor-said-mature og visitor-said-historical: at du har sagt ja til at åbne en fortælling med indhold for voksne eller et historisk dokument uden at være logget ind. Slettes, når du lukker fanen.
- finish-account-shown-…: at vi har vist dig siden Gør kontoen færdig under dette besøg. Slettes, når du lukker fanen.
- recipe-ticks:… og cook-view:…: de ingredienser, du har krydset af i en opskrift, og det trin, du er på. Afkrydsningerne bliver, indtil du rydder dem. Vi glemmer trinnet efter 12 timer.
- canva-trip: hvilken fortælling du designer et omslag til, mens du er hos Canva. Slettes, når du lukker fanen.
- staleBuildReloadAt: hvornår siden sidst blev genindlæst for at hente en nyere version af {{productName}}. Slettes, når du lukker fanen.
- staff-…: hvordan vores medarbejdere har indrettet deres egne sider. Kun medarbejdere har dem.

Det, vi ikke gemmer. Ingen reklamecookies, ingen analysecookies og intet, der følger dig på tværs af andre websteder. Vores besøgstal bliver talt uden cookies.

Fordi alt, hvad vi gemmer, er nødvendigt for, at {{productName}} virker, kræver loven ikke, at vi spørger først. Derfor er der ikke noget cookiebanner.

Hvert nyt script eller gemt element bliver kontrolleret, før det tages i brug, så denne liste altid passer.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'de', $legal_text$Datenschutzerklärung$legal_text$,
  $legal_text$## Kurz gesagt

- Wir erheben so wenig wie möglich: deine E-Mail-Adresse, deinen Benutzernamen, dein Geburtsdatum und was du selbst posten möchtest.
- Wir nutzen das, um dein Konto zu führen, Menschen zu schützen und das Gesetz einzuhalten. Wir wählen damit nie Anzeigen aus, und wir verfolgen dich nicht.
- Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst (16 in Rumänien), muss auch ein Elternteil oder eine sorgeberechtigte Person zustimmen.
- Einige wenige Unternehmen helfen uns, die meisten in der EU. Jedes davon ist hier genannt.
- Du kannst deine Daten sehen, herunterladen, berichtigen und löschen. Du kannst dich auch bei IMY beschweren, der schwedischen Datenschutzbehörde, oder bei der Behörde, wo du lebst.

## 1. Wer sich um deine Daten kümmert

**Kurz gesagt**

- {{operatorName}}, der Gründer, der {{productName}} betreibt, ist für deine Daten verantwortlich.
- Fragen zu deinen Daten: {{privacyEmail}}.

**Vollständiger Text**

{{productName}} wird von seinem Gründer, {{operatorName}}, als Privatperson betrieben. Wenn später ein Unternehmen übernimmt, sagen wir es dir vorher. Unsere Postanschrift steht auf der Seite Kontakt. Wir sind der „Verantwortliche“ für deine personenbezogenen Daten. Das heißt, wir entscheiden, wie und warum sie genutzt werden, und wir sind dafür verantwortlich, sie zu schützen.

So erreichst du uns zu deinen Daten: {{privacyEmail}} oder Kontakt in den Einstellungen. Du kannst auf Rumänisch oder Englisch schreiben.

Bei unserer Größe müssen wir keine Datenschutzbeauftragte und keinen Datenschutzbeauftragten benennen. Fragen zu deinen Daten gehen an {{privacyEmail}}.

Klassenräume. In einem Klassenraum ist die Schule für die Angaben verantwortlich, die von der Lehrkraft kommen, zum Beispiel Unterrichtsmaterial, Noten und Rückmeldungen. Den Lernenden gehört, was sie schreiben, und für alles andere auf {{productName}} sind wir verantwortlich.

Diese Erklärung kann sich ändern. Bei einer wichtigen Änderung sagen wir es dir auf {{productName}}, bevor sie gilt. Wir bewahren jede frühere Fassung mit ihrem Datum auf. Wenn du eine lesen möchtest, frag uns.

## 2. Was wir erheben

**Kurz gesagt**

- Deine E-Mail-Adresse, dein Passwort, dein Geburtsdatum, deinen Benutzernamen und dein Pseudonym, falls du eins hinzufügst. Dein Passwort speichern wir in einer Form, die niemand lesen kann.
- Was du schreibst, kommentierst und in Nachrichten sendest, und die Bilder, die du hochlädst.
- Im Vereinigten Königreich, in Australien und Brasilien das Ergebnis deiner Altersprüfung bei Didit: bestanden oder nicht. Nie das Foto.
- Dein Land, das wir deiner Verbindung entnehmen, wenn du dein Konto erstellst. Wenn du bis zum 12. Dezember 2026 Mitglied geworden bist, hast du es vielleicht selbst ausgewählt, zusammen mit deiner Provinz oder deinem Bundesstaat. Abschnitt 3 sagt, wofür wir es nutzen.
- Nur in Kanada und den Vereinigten Staaten: deine Provinz oder deinen Bundesstaat, wenn dort eigene Altersregeln gelten. Wir entnehmen das deiner Verbindung, wenn du dein Konto erstellst.

**Vollständiger Text**

Wir erheben so wenig wie möglich. Hier steht alles.

Was du uns gibst:

- Dein Konto: deine E-Mail-Adresse, dein Passwort und dein Geburtsdatum. Das Passwort speichern wir in umgewandelter Form, die niemand lesen kann, auch wir nicht. Nach deinem amtlichen Namen fragen wir nie.
- Pro, wenn du es kostenlos hast: warum du es bekommen hast und wann es endet. Der Grund ist entweder ein Einladungslink oder dass du bis zum 31. Januar 2027 Mitglied geworden bist. Niemand sonst auf {{productName}} sieht das.
- Dein Profil: dein Benutzername, dazu dein Pseudonym und deine Biografie, falls du sie hinzufügst. Den gezeichneten Avatar, den du zusammenstellst, speichern wir als Liste der Dinge, die du ausgewählt hast. Er ist nie ein Foto, und es wird nichts hochgeladen.
- Deine Einstellungen: die Sprache der Oberfläche und wie die Website für dich aussieht (Design, hell oder Nacht). Wir speichern auch die Kategorien und Schlagwörter, die du magst, und deine Region, falls du eine auswählst.
- Deinen Geburtstagsmonat, falls du einen hinzufügst: nur den Monat, nie den Tag oder das Jahr. Nur du siehst ihn, und wir nutzen ihn nur, um dir einen schönen Geburtstagsmonat zu wünschen. Du kannst ihn jederzeit in den Einstellungen entfernen.
- Was du machst: Geschichten, Kapitel, Entwürfe, Kommentare, Beiträge in Foren, private Nachrichten, Bilder und Zeichnungen. Außerdem die Altersfreigaben und Kennzeichnungen, die du deinen Geschichten gibst.
- Was du tust: Likes, wem du folgst, deine Bibliothek und wo du in einer Geschichte bist, und private Stimmen dagegen (nur unser Team kann diese sehen). Aufrufe zählen wir pro Tag als Summen, nicht als Liste, wer was gelesen hat. Es gibt eine Ausnahme. In einer Klasse, die Punkte nutzt, halten wir fest, welche Kapitel deiner Mitschülerinnen und Mitschüler du geöffnet hast, weil du nur einem Kapitel Punkte geben kannst, das du geöffnet hast. Deine Lehrkraft und die Klasse können diesen Vermerk nicht sehen.
- Deine Schreibtage: wie viele Wörter du deinen Kapiteln an jedem Tag hinzufügst. Wir speichern nur die Anzahl, nie die Wörter selbst. Kein anderes Mitglied kann sie sehen.
- Wenn du uns kontaktierst: Nachrichten an den Support, Meldungen, die du machst, Beschwerden und Datenanfragen.
- Lehrkraft-Abzeichen, falls du eins beantragst: die E-Mail-Adresse deiner Schule oder den Nachweis, den du sendest. Den Nachweis löschen wir, sobald wir ihn geprüft haben.
- Altersnachweis, nur wenn wir dich darum bitten: ein Dokument wie ein Reisepass, ein Personalausweis oder eine Geburtsurkunde. Ein Mensch aus unserem Team nutzt es, um dein Alter zu prüfen, und für nichts anderes. Wir löschen es, sobald wir entscheiden, spätestens innerhalb von 30 Tagen. Wenn du kein Dokument hast, kann ein Elternteil oder eine sorgeberechtigte Person helfen. Dann haben wir die E-Mail-Adresse und den Ausweis dieser Person und deine Geburtsurkunde.

Was wir von anderen bekommen:

- Didit: das Ergebnis deiner Altersprüfung, also „13 oder älter“, „18 oder älter“ oder nicht bestanden. Wir bekommen auch das Datum und die Art der Prüfung (Schätzung anhand eines Selfies oder Prüfung durch einen Menschen). Didit sendet uns nie das Foto. Unser Server liest das geschätzte Alter einmal, um es mit deinem Geburtsdatum zu vergleichen, und speichert es nie.
- Dein Elternteil oder die sorgeberechtigte Person, wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst: die E-Mail-Adresse und die Antwort dieser Person. Wir speichern auch das Datum und die Fassung dieser Erklärung, die sie gesehen hat.
- Google, Microsoft oder Discord, wenn du dich damit einloggst: deine E-Mail-Adresse. Wenn du es erlaubst, bekommen wir auch deinen Namen (von Discord deinen Benutzernamen). Dein Alter sagen sie uns nicht.
- Dein Land: Bei der Registrierung lesen wir es aus deiner Internetverbindung ab und speichern nur den Ländercode. In Kanada und den Vereinigten Staaten lesen wir auch deine Provinz oder deinen Bundesstaat ab. Diesen Code speichern wir nur, wenn dort eigene Altersregeln gelten.
- Deine Zeitzone, zum Beispiel Europe/Stockholm: Wir lesen sie von deinem Gerät ab, wenn du {{productName}} nutzt. Wir speichern nur die letzte. Kein anderes Mitglied kann sie sehen, und die Seiten unseres Teams zeigen sie nicht.
- Deine IP-Adresse (die Nummer, die deine Internetverbindung kennzeichnet): Wenn du ein Konto erstellst, speichern wir die Adresse in umgewandelter Form (als Hash) für 30 Tage, zur Sicherheit. Supabase, das unser Einloggen betreibt, speichert außerdem die vollständige Adresse bei jedem Einloggen, bis du dich auf diesem Gerät ausloggst. Wir nutzen die vollständige Adresse nicht und zeigen sie niemandem, mit einer Ausnahme. Wenn unser Team den Verdacht auf ein sexuelles Bild eines Kindes bestätigt, bewahren wir die IP-Adressen, die wir zu diesem Konto haben, für die Polizei auf. Wenn ein Konto mit einem Ausschluss in den letzten 30 Tagen dieselbe umgewandelte Adresse genutzt hat, sieht sich jemand aus dem Moderationsteam das neue Konto an. Wir sperren deswegen niemanden, weil Schulen und Familien sich Verbindungen teilen.
- Wie die App bei dir funktioniert: Jedes Mal, wenn die App etwas von unseren Servern anfragt, speichern wir einen Vermerk. Er sagt, was für eine Anfrage es war, ob sie funktioniert hat, ihren Fehlercode und wie lange sie gedauert hat. Er sagt auch, auf welcher Seite du warst, die Version der App und, wenn du eingeloggt bist, die ID deines Kontos. Er sagt nie, was du gesendet oder gesehen hast. Nur der Inhaber und die Administration können das einsehen, und wir protokollieren jeden Blick auf die Anfragen einer Person. Wir löschen die Vermerke nach 30 Tagen.
- Andere Menschen: Meldungen über dich oder deine Inhalte und, in einem Klassenraum, was deine Lehrkraft hinzufügt.
- Behörden: Anordnungen und Anfragen, die sie uns senden.
- Unser Team: kurze Notizen, die Teammitglieder füreinander bei deinem Konto hinterlassen. Beispiele sind, was du den Support gefragt hast oder was jemand aus dem Moderationsteam geprüft hat. Notizen enthalten Tatsachen und sind nie öffentlich. Du kannst verlangen, sie zu sehen.

Deine Benutzer-ID. Jedes Konto bekommt eine zufällige, dauerhafte ID, die alles verbindet, was du auf {{productName}} machst. Kein anderes Mitglied sieht sie je. Unser Team kann sie sehen, um das richtige Konto zu finden. Du findest sie in deinen eigenen heruntergeladenen Daten.

Was wir nie erheben:

- deinen amtlichen Namen;
- deinen genauen Standort;
- deine Kontakte;
- irgendein Selfie.

Urkunden zeigen dein Pseudonym oder deinen Benutzernamen. Eine Lehrkraft kann Urkunden der Klasse mit echten Namen drucken. Die Lehrkraft tippt diese Namen beim Drucken ein, und wir speichern sie nicht.

Die einzigen Ausweisdokumente, die wir je haben, sind Altersnachweise, die uns für eine Prüfung durch einen Menschen gesendet werden. Wir löschen sie, sobald wir entscheiden (siehe „Altersnachweis“ weiter unten).

Was du uns geben musst. Um ein Konto zu erstellen, brauchen wir deine E-Mail-Adresse, ein Passwort oder einen Login-Link und dein Geburtsdatum. Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, brauchen wir auch die Zustimmung eines Elternteils oder einer sorgeberechtigten Person. Ohne diese Angaben können wir kein Konto für dich eröffnen. Alles andere entscheidest du.

Altersprüfung im Vereinigten Königreich, Australien und Brasilien. Wenn du aus einem dieser Länder Mitglied wirst, brauchst du auch eine Altersprüfung bei Didit.

## 3. Warum wir sie nutzen

**Kurz gesagt**

- Um dein Konto zu führen und Lesenden zu zeigen, was du machst.
- Um Menschen zu schützen, durch Altersprüfungen, elterliche Einwilligung und Moderation, zu der auch die Prüfung von Bildern gehören kann.
- Wir nutzen deine Daten, um dir den Dienst zu geben, für den du dich registriert hast, weil das Gesetz es verlangt oder um {{productName}} zu schützen. Für einige wenige optionale Extras brauchen wir deine Einwilligung. Jede Nutzung und ihr Grund stehen unten.

**Vollständiger Text**

Das Gesetz sagt, dass wir für jede Art, deine Daten zu nutzen, einen gültigen Grund brauchen, eine „Rechtsgrundlage“. Diese Gründe nutzen wir:

- Vertrag: Wir brauchen die Daten, um dir zu geben, wofür du dich registriert hast.
- Rechtliche Verpflichtung: Ein Gesetz verlangt, dass wir die Daten nutzen.
- Einwilligung: Du, dein Elternteil oder die sorgeberechtigte Person hat Ja gesagt.
- Berechtigtes Interesse: Wir haben einen guten Grund, die Daten zu nutzen, und deine Rechte wiegen nicht schwerer. Du kannst widersprechen.
- Lebenswichtige Interessen: Wir müssen das Leben oder die Sicherheit eines Menschen schützen.

Hier stehen jede Nutzung und ihr Grund.

Dein Konto führen und zeigen, was du machst. Dazu gehört:

- dein Konto zu erstellen und dir kostenloses Pro zu geben, falls du es hast;
- deine Geschichten, Kommentare und Beiträge den Lesenden zu zeigen, die deine Einstellungen zulassen;
- Nachrichten, Benachrichtigungen, deine Bibliothek und deine Einstellungen.

Rechtsgrundlage: der Vertrag zwischen uns. Das sind die Dinge, für die du dich registriert hast, als du die Nutzungsbedingungen angenommen hast (DSGVO Art. 6 Abs. 1 Buchst. b). Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, muss auch ein Elternteil oder eine sorgeberechtigte Person zustimmen.

Dein Geburtsdatum. Wir nutzen es, um die Altersregeln am richtigen Tag anzuwenden. Diese Regeln entscheiden, welche Geschichten du sehen kannst und wann der Schutz für Mitglieder unter 18 gilt. Wo dein Land es verlangt, entscheiden sie auch, ob ein Elternteil oder eine sorgeberechtigte Person zustimmen muss. Wir fragen nach dem ganzen Datum, weil ein Jahr allein uns nicht den genauen Tag sagt, an dem du 13, 16 oder 18 wirst.

Rechtsgrundlage: der Vertrag mit dir (DSGVO Art. 6 Abs. 1 Buchst. b) und unsere rechtlichen Verpflichtungen, Minderjährige zu schützen (DSGVO Art. 6 Abs. 1 Buchst. c; Gesetz über digitale Dienste Art. 28).

Dein Alter prüfen. Das Gesetz verlangt im Vereinigten Königreich, Australien und Brasilien eine richtige Altersprüfung. Wenn du aus einem dieser Länder Mitglied wirst, prüft Didit dein Alter. Wir speichern das Ergebnis, wie die Prüfung gemacht wurde und wann. In anderen Ländern gibt es kein Selfie. Wir nutzen das Geburtsdatum, das du angibst. Wenn wir gute Gründe haben anzunehmen, dass es falsch ist, bitten wir dich um einen Altersnachweis (Nutzungsbedingungen, Abschnitt 2).

Rechtsgrundlage: unsere rechtliche Verpflichtung in diesen Ländern. Für die Schätzung anhand des Selfies ist es deine ausdrückliche Einwilligung auf dem Bildschirm von Didit (DSGVO Art. 9 Abs. 2 Buchst. a).

Altersnachweis. Manchmal müssen wir dein Alter von Hand prüfen. Zum Beispiel passt eine Altersprüfung vielleicht nicht zu dem Geburtsdatum, das du angegeben hast. Oder wir haben gute Gründe anzunehmen, dass ein Geburtsdatum falsch ist. Dann öffnen wir eine Supportanfrage und bitten dich um einen Altersnachweis. Bis wir entscheiden, kannst du nur lesen.

Wir bitten auch um einen Altersnachweis, wenn du uns sagst, dass dein Geburtsdatum falsch ist, du nach dem Datum in deinem Konto unter 18 bist und das richtige Datum dich älter macht. Während wir das prüfen, kannst du dein Konto wie bisher nutzen.

Du kannst einen Reisepass, einen Personalausweis oder eine Geburtsurkunde senden. Jedes amtliche Dokument, das dein Geburtsdatum zeigt, ist in Ordnung, denn nicht alle in deinem Alter haben einen Ausweis. Sende das ganze Dokument, ohne abgedeckte oder abgeschnittene Teile, damit wir erkennen können, dass es echt ist.

Wenn du kein Dokument hast, kann ein Elternteil oder eine sorgeberechtigte Person helfen. Du gibst uns die E-Mail-Adresse dieser Person, und wir senden ihr einen privaten Link. Sie sendet ihren eigenen Ausweis und deine Geburtsurkunde. Wir nutzen beides nur, um dein Alter zu bestätigen und dass sie dein Elternteil ist oder für dich sorgeberechtigt ist. Die Löschregeln unten gelten auch für ihre Dateien.

Ein Mensch aus unserem Team prüft es. Wir sehen uns nur dein Geburtsdatum an und ob das Dokument echt ist. Wir übernehmen nichts anderes daraus und nutzen es nur, um dein Alter zu bestätigen. Wir löschen die Datei, sobald wir entscheiden, spätestens innerhalb von 30 Tagen. Wir behalten nur das Ergebnis, das Datum und wer entschieden hat.

Wenn wir dein Geburtsdatum korrigieren, speichern wir das neue Datum in deinem Konto. Das Protokoll unseres Teams bewahrt das alte und das neue Datum 3 Jahre auf.

Rechtsgrundlage: unsere rechtliche Verpflichtung, Minderjährige zu schützen (DSGVO Art. 6 Abs. 1 Buchst. c; Gesetz über digitale Dienste Art. 28), und der Vertrag mit dir (DSGVO Art. 6 Abs. 1 Buchst. b).

Wer vor dem 12. Dezember 2026 Mitglied geworden ist. Wenn du dich das nächste Mal einloggst, fragen wir nach deinem vollständigen Geburtsdatum. Wir bitten dich auch, deine E-Mail-Adresse zu bestätigen, falls du das noch nicht getan hast. Neben dem vollständigen Datum speichern wir das Jahr und den Monat, weil einige unserer Altersregeln nur diese lesen.

Einwilligung eines Elternteils oder einer sorgeberechtigten Person, wenn du in deinem Land noch nicht selbst einwilligen kannst. Wir bitten darum, halten sie fest und gleichen die Anfrage eines Elternteils damit ab. Rechtsgrundlage: Das Gesetz verlangt, dass wir sie einholen und nachweisen können, dass wir sie haben.

Schreibende anderen Lesenden vorschlagen. Wir zeigen deinen Benutzernamen oder dein Pseudonym, deinen Avatar und deine veröffentlichten Geschichten in Listen wie „Neu und im Kommen“ und „Zum Folgen“. Das tun wir nur, solange „Mich und meine Geschichten anderen vorschlagen“ unter Einstellungen › Privatsphäre an ist. Es ist am Anfang für Erwachsene an und für alle unter 18 aus.

Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, muss auch ein Elternteil oder eine sorgeberechtigte Person Ja sagen. Das ist getrennt von der Einwilligung für das Konto, und diese Person kann es jederzeit zurücknehmen.

Rechtsgrundlage: bei Erwachsenen unser berechtigtes Interesse daran, dass Lesende neue Schreibende finden. Du kannst es jederzeit ausschalten. Bei Mitgliedern unter 18 deine Einwilligung, weil du es selbst einschaltest. Wenn du in deinem Land noch nicht selbst einwilligen kannst, auch die Einwilligung deines Elternteils oder der sorgeberechtigten Person.

Menschen schützen. Wir lesen Meldungen, moderieren, warnen, sperren Konten vorübergehend, senden Begründungen und bearbeiten Beschwerden. Wenn jemand etwas meldet oder wir auf anderem Weg einen Fall dazu eröffnen, speichern wir eine Kopie des Textes, wie er in diesem Moment war. Auch wenn der Text später geändert oder gelöscht wird, kann unser Team noch sehen, was gemeldet wurde. Bei einer Geschichte speichern wir den Titel, den Klappentext und die Einstellungen, nicht die Kapitel. Wir prüfen auch Bilder beim Hochladen, solange diese Prüfung an ist. Rechtsgrundlage: unsere rechtlichen Verpflichtungen nach dem EU-Recht für Plattformen. Es ist auch unser berechtigtes Interesse, {{productName}} zu schützen, vor allem für junge Menschen.

Jemanden in Gefahr schützen. Wenn das Leben oder die Sicherheit eines Menschen in Gefahr ist, können wir das Nötige an die Polizei oder die Rettungsdienste weitergeben. Rechtsgrundlage: unsere rechtliche Verpflichtung, Gefahren für Leben oder Sicherheit zu melden, und der Schutz lebenswichtiger Interessen eines Menschen.

IP-Adressen für die Polizei. Wenn unser Team den Verdacht auf ein sexuelles Bild eines Kindes bestätigt, bewahren wir die IP-Adressen auf, die wir zu diesem Konto haben, damit die Polizei herausfinden kann, wer sie genutzt hat. Rechtsgrundlage: unser berechtigtes Interesse daran, Kinder zu schützen.

Konten, die durch einen Ausschluss geschlossen wurden. Wir blenden das Konto und alles darin für alle außer unserem Team aus. Wir bewahren es 12 Monate als Beweis auf, damit wir auf eine Beschwerde antworten können. Wir behalten auch die E-Mail-Adresse in umgewandelter Form (als Hash), damit sie nicht für eine neue Mitgliedschaft genutzt werden kann, solange der Ausschluss dauert.

Wenn wir dein Konto schließen, senden wir dir per E-Mail einen Link zu einer Kopie deiner Daten, mit deinen Geschichten darin. Du musst nicht darum bitten. Von dem, was du erstellt hast, lassen wir nur weg, was rechtswidrig wäre weiterzugeben. Wir sagen dir, was wir weggelassen haben und warum. In der Kopie fehlen auch Angaben über andere Personen, unsere internen Notizen und einige Daten zu Sicherheit und Schutz. Sie fehlen in jedem Datendownload. Wenn das Gesetz oder eine polizeiliche Ermittlung uns warten lässt, senden wir die Kopie später. Wenn du deine E-Mail-Adresse nie bestätigt hast, schreib uns von dieser Adresse, und wir senden dir den Link. Der Link funktioniert bis zu 7 Tage. Wenn er nicht mehr funktioniert, bitte uns um einen neuen. Rechtsgrundlage für die Kopie: unser Vertrag mit dir, die Nutzungsbedingungen.

Wir löschen deine Geschichten, Kommentare, Beiträge in Foren, Nachrichten und dein Profil 12 Monate nach Beginn des Ausschlusses. 30 Tage vorher senden wir dir eine E-Mail. Abschnitt 5 nennt zwei Fälle, in denen wir sie nach 30 Tagen löschen. Wenn du uns bittest, sie früher zu löschen, senden wir dir zuerst die Kopie und löschen sie innerhalb eines Monats nach deiner Bitte. Nach dem Löschen können wir sie nicht zurückholen, auch wenn deine Beschwerde Erfolg hat. Den Ausschluss, den Fall dazu und die umgewandelte E-Mail-Adresse behalten wir länger. Wir behalten auch die Aufzeichnungen, die Abschnitt 5 mit einer eigenen Frist aufführt. Wenn das Gesetz verlangt, dass wir etwas länger behalten, behalten wir nur das.

Wenn wir den Ausschluss aufheben, löschen wir die umgewandelte Adresse, und du kannst das Konto löschen. Du kannst dem widersprechen, was wir behalten. Dann sieht sich ein Mensch deine Gründe an und antwortet dir. Rechtsgrundlage für das, was wir behalten: unser berechtigtes Interesse daran, ausgeschlossene Personen fernzuhalten und zu zeigen, warum wir das Konto geschlossen haben.

Anordnungen von Behörden. Wir führen Entfernungsanordnungen und andere Anordnungen aus und bewahren entfernte Inhalte auf, wie das Gesetz es verlangt. Rechtsgrundlage: rechtliche Verpflichtung.

Sicherheit und Schutz vor Spam. Umgewandelte IP-Adressen, die IP-Adresse bei jedem Einloggen, Grenzen für Login-Versuche und Grenzen gegen Spam. Rechtsgrundlage: unser berechtigtes Interesse daran, Konten und {{productName}} sicher zu halten.

Dafür sorgen, dass die App funktioniert. Die Aufzeichnung der Anfragen der App (oben), um Fehler zu finden und zu beheben und einem Problem nachzugehen, von dem du uns erzählst. Rechtsgrundlage: unser berechtigtes Interesse an einer App, die funktioniert.

Dein Land. Wir fragen nicht danach. Wir lesen es aus deiner Verbindung ab, wenn du dein Konto erstellst, und wir lesen nie deinen genauen Standort. Es bestimmt, welche Altersgrenzen für dich gelten: das Mindestalter und das Alter, unter dem ein Elternteil oder eine sorgeberechtigte Person zustimmen muss. Wir nutzen es auch, um Geschichten auszublenden, die dort, wo du bist, nicht verfügbar sind. Und wir zählen Aufrufe, Likes, Kommentare und Mitglieder nach Land, als Summen.

Rechtsgrundlage: unsere rechtliche Verpflichtung, die Altersregeln anzuwenden, die dort gelten, wo du lebst. Für die anderen Nutzungen ist es unser berechtigtes Interesse daran, das Urheberrecht zu achten und zu zeigen, was in jedem Land beliebt ist.

Deine Provinz oder dein Bundesstaat, nur in Kanada und den Vereinigten Staaten. Einige Provinzen und Bundesstaaten haben eigene Altersregeln (siehe „Altersgrenzen nach Land“). Wenn du dort dein Konto erstellst, lesen wir deine Provinz oder deinen Bundesstaat aus deiner Verbindung ab, damit die richtigen Altersgrenzen gelten. Wir lesen nie deinen genauen Standort. Wir speichern die Angabe nur, wenn dort eigene Altersregeln gelten, und nutzen sie für nichts anderes.

Manchmal können wir nicht erkennen, in welcher Provinz oder welchem Bundesstaat du bist. Dann gelten die strengsten Altersgrenzen in diesem Land:

- in Kanada muss ein Elternteil oder eine sorgeberechtigte Person zustimmen, wenn du unter 14 bist;
- in den Vereinigten Staaten kannst du nicht Mitglied werden, wenn du unter 14 bist. Ein Elternteil oder eine sorgeberechtigte Person muss zustimmen, wenn du unter 18 bist.

Wenn wir es falsch erkannt haben, schreib uns, und wir korrigieren es. Rechtsgrundlage: unser berechtigtes Interesse daran, die Altersgesetze des Ortes einzuhalten, an dem du lebst, und Minderjährige zu schützen.

Dir antworten. Wir beantworten Supportanfragen und Datenanfragen. Rechtsgrundlage für den Support: der Vertrag zwischen uns (DSGVO Art. 6 Abs. 1 Buchst. b). Rechtsgrundlage für Datenanfragen: unsere rechtliche Verpflichtung, Anfragen zu deinen Daten zu beantworten.

Lehrkraft-Abzeichen und Urkunden. Wir prüfen, dass du unterrichtest, und drucken Urkunden mit deinem Pseudonym oder Benutzernamen. Rechtsgrundlage: deine Einwilligung für das Lehrkraft-Abzeichen; der Vertrag mit dir für Urkunden (DSGVO Art. 6 Abs. 1 Buchst. b).

Beiträge in Foren behalten, nachdem ein Konto gelöscht ist. Damit Gespräche verständlich bleiben, bleiben Beiträge unter „Gelöschtes Konto“ stehen. Rechtsgrundlage: unser berechtigtes Interesse daran, dass Diskussionen lesbar bleiben. Du kannst uns bitten, persönliche Angaben darin zu entfernen.

Aufzeichnungen für den Fall eines Streits behalten. Wir behalten Meldungen und Entscheidungen für eine begrenzte Zeit, nachdem sie abgeschlossen sind. Rechtsgrundlage: unser berechtigtes Interesse daran, zeigen zu können, was passiert ist, wenn eine Entscheidung angefochten wird.

Zählen, was funktioniert. Wir zählen diese Dinge als Summen, ohne Cookies und ohne jemanden zu verfolgen:

- veröffentlichte Werke, Kapitel und Kommentare;
- Aufrufe und beendete Kapitel;
- Registrierungen, aktive Mitglieder und wiederkehrende Lesende;
- Schreibende, die ihren Kapiteln Wörter hinzufügen, und wie viele Wörter sie zusammen hinzufügen;
- Minuten, die in der App und beim Lesen verbracht werden.

Um aktive Mitglieder zu zählen, speichern wir ein Datum pro Mitglied: den letzten Tag, an dem du die App genutzt hast. Jeder neue Tag ersetzt den alten, deshalb wird aus diesem Datum nie eine Liste von Tagen oder Seiten. Wir löschen das Datum 35 Tage nach deinem letzten Besuch.

Um Schreibende und Wörter zu zählen, nutzen wir die Schreibtage aller Mitglieder. Wir speichern nur die Summen, und die Summen zeigen nie, wer geschrieben hat. Wir können die Summen eines Monats auf unseren Seiten zeigen, aber nur, wenn in diesem Monat mindestens fünf Mitglieder geschrieben haben.

Wir zählen auch, wie viele Mitglieder jedes Land hat. Diese Summe können wir auf unseren Seiten zeigen, nur für Länder mit fünf oder mehr Mitgliedern. Die Summe umfasst Mitglieder jeden Alters und zeigt nie den Namen oder das Alter einer Person.

Rechtsgrundlage: unser berechtigtes Interesse daran, zu wissen und zu zeigen, wie es {{productName}} geht.

Konten löschen, die niemand nutzt. Dafür speichern wir ein zweites Datum, getrennt von dem oben: den letzten Tag, an dem du dich eingeloggt oder die App genutzt hast. Jeder neue Tag ersetzt den alten. Dieses Datum speichern wir, solange du ein Konto hast. Während niemand ein Konto nutzt, passiert Folgendes:

- wir senden einmal im Jahr eine Erinnerung per E-Mail und im fünften Jahr alle 3 Monate;
- nach 5 Jahren schreiben wir dir per E-Mail, dass das Konto in 30 Tagen geschlossen wird;
- an dem Tag, an dem es geschlossen wird, senden wir dir per E-Mail einen Link, um eine Kopie deiner Daten herunterzuladen. Der Link funktioniert 14 Tage ab diesem Tag, und du musst dich einloggen, um ihn zu nutzen;
- dann löschen wir das Konto und alles darin, genauso, wie wenn du es selbst löschst.

Um das Konto zu behalten, logge dich irgendwann vorher ein und nutze die Website. Nur die Kopie herunterzuladen reicht dafür nicht. Rechtsgrundlage: Wir speichern personenbezogene Daten nur so lange, wie sie nötig sind (DSGVO Art. 5 Abs. 1 Buchst. e).

Das Archiv der Geschichten. Wenn wir ein ungenutztes Konto löschen, bewahren wir seine Geschichten, Kapitel und den Story Atlas (keine Bilder) 5 weitere Jahre in einem privaten Archiv auf. Das tun wir, damit die Person, die sie geschrieben hat, sie zurückbekommen kann. Niemand liest das Archiv, auch unser Team nicht. Wenn du dein Konto selbst löschst, wird nichts archiviert.

Zusammen mit den Geschichten speichern wir, woran wir die Person erkennen, die sie geschrieben hat: das Geburtsjahr, das Pseudonym und den Benutzernamen. Wir speichern auch die E-Mail-Adresse in umgewandelter Form (als Hash), nie die Adresse selbst.

Um die Geschichten zurückzubekommen, eröffne ein neues Konto mit derselben E-Mail-Adresse und bestätige sie. Gib dann das Geburtsjahr an, dazu das Pseudonym, den Benutzernamen oder den Titel einer Geschichte. Nach drei falschen Versuchen ist das Formular für einen Tag gesperrt.

Wir löschen das Archiv nach 5 Jahren. Wir löschen es früher, wenn die Geschichten zurückgeholt werden, wenn du uns darum bittest oder wenn {{productName}} schließt. Rechtsgrundlage für das Archiv: unser berechtigtes Interesse und das der Person, die die Geschichten geschrieben hat, dass ihr Werk nicht verloren geht (DSGVO Art. 6 Abs. 1 Buchst. f). Du kannst jederzeit widersprechen.

Vorschläge aus dem Gelesenen. Wenn du eine Geschichte beendest, kann das für „Ähnliche Geschichten“ zählen. Diese Liste zeigt Geschichten, die mindestens 5 derselben Lesenden beendet haben. Sie nutzt Summen ohne Namen. Die Seite Lesen zeigt außerdem „Weil du gelesen hast“, auf Grundlage der Geschichten, die du beendet hast. Das ist für Erwachsene an und für alle unter 18 aus. Du kannst es unter Einstellungen › Privatsphäre aus- oder einschalten. Rechtsgrundlage: unser berechtigtes Interesse. Bei Mitgliedern unter 18 ist es ihre eigene Entscheidung, es einzuschalten.

Deine Zeitzone und deine Lesetage. Wir nutzen deine Zeitzone für Ruhezeiten, Erinnerungen, die Uhrzeiten in deinen E-Mails und deine Leseübersicht. Für nichts anderes. Wenn wir sie nicht kennen, nutzen wir die Hauptzeitzone deines Landes. Wenn du uns bittest, deine Lesetage zu zählen, mit oder ohne Tage in Folge, speichern wir auch die Minuten, die du an jedem Tag liest, dein Tagesziel und die Uhrzeit deiner Erinnerung. Kein anderes Mitglied kann das sehen. Rechtsgrundlage: der Vertrag mit dir. Für die Ruhezeiten, die Mitglieder unter 18 schützen, ist es unser berechtigtes Interesse daran, dass sie nachts zur Ruhe kommen.

Deine Schreibtage. Wir zeigen dir, an welchen Tagen du geschrieben hast und wie weit du in deinem Schreibmonat bist. Rechtsgrundlage: der Vertrag mit dir.

Schreibt gerade. Dein Avatar kann in der Reihe „Schreibt gerade“ auf der Startseite erscheinen, wenn:

- du 18 oder älter bist;
- dein Profil für alle offen ist;
- du in den letzten 7 Tagen ein Kapitel gespeichert oder veröffentlicht hast.

Jedes Gesicht führt zu einem Profil. Die Reihe zeigt nie, was jemand schreibt, und die Zahl daneben ist eine Summe. Wenn niemand geschrieben hat, erscheint die Reihe nicht. Menschen, die du blockiert hast, sehen dich dort nie. Wir zeigen nie jemanden unter 18.

Für Erwachsene ist das an. Du kannst es jederzeit unter Einstellungen › Privatsphäre ausschalten („Mich unter ‚Schreibt gerade‘ zeigen“). Außer dieser Auswahl speichern wir dafür nichts Neues. Rechtsgrundlage: unser berechtigtes Interesse daran, zu zeigen, dass hier echte Menschen schreiben. Du kannst widersprechen, indem du es ausschaltest.

Passkeys. Mit einem Passkey loggst du dich mit Fingerabdruck, Gesicht oder Bildschirmsperre statt mit einem Passwort ein. Wenn du einen hinzufügst, speichern wir nur seinen öffentlichen Schlüssel und einen Namen dafür. Der öffentliche Schlüssel ist ein Code, mit dem wir prüfen können, dass du es bist, und mit dem sich niemand einloggen kann. Am Namen kannst du deine Passkeys unterscheiden. Dein Fingerabdruck, dein Gesicht oder deine Bildschirmsperre verlassen nie dein Gerät.

Links und Codes zum Einloggen. Wenn du dich mit einem Link oder einem Code einloggst, senden wir ihn über Brevo an die E-Mail-Adresse deines Kontos. Er funktioniert einmal und läuft nach einer Stunde ab.

Wo wir uns auf ein berechtigtes Interesse stützen, kannst du widersprechen, wie unter „Deine Rechte“ erklärt.

Einwilligung widerrufen. Auf deine Einwilligung stützen wir uns nur bei optionalen Extras. Du kannst sie jederzeit widerrufen, indem du an {{privacyEmail}} oder über Kontakt schreibst. Was wir vor deinem Widerruf getan haben, bleibt rechtmäßig. Damit wir deine Daten nicht mehr nutzen, um dein Konto zu führen, lösche dein Konto.

Wenn du in deinem Land noch nicht selbst einwilligen kannst. Wo du lebst, bestimmt, ab welchem Alter du der Nutzung deiner eigenen Daten zustimmen kannst. In Rumänien ist es 16. „Altersgrenzen nach Land“ führt die anderen Länder auf. Unter diesem Alter muss auch ein Elternteil oder eine sorgeberechtigte Person zustimmen. Wir senden dieser Person einen Link per E-Mail. Bis sie zustimmt, kannst du nur lesen. Ein Elternteil oder eine sorgeberechtigte Person kann die Einwilligung jederzeit widerrufen. Dann kannst du nur noch lesen, und wir sagen euch beiden, wie es weitergeht.

Schutz für Mitglieder unter 18. Wenn du unter 18 bist, beginnen deine Einstellungen mit der privatesten Auswahl. Erwachsene können nie jemandem unter 16 Nachrichten senden. Wenn du 16 oder 17 bist, sind Nachrichten von Erwachsenen aus, außer du schaltest sie ein, und nur du kannst das tun. Nichts auf {{productName}} verrät Erwachsenen, wie alt du bist. Du bekommst keine Werbe-E-Mails, und für Benachrichtigungen gelten Ruhezeiten.

Automatische Entscheidungen. Wir lassen nie einen Computer allein eine Entscheidung über dich treffen, die rechtliche oder ähnlich schwere Folgen hat. Manches läuft teilweise automatisch, und ein Mensch ist immer erreichbar:

- Die Altersprüfung. Die Schätzung von Didit anhand des Selfies entscheidet, in welcher Altersgruppe du bist. Wenn das Ergebnis falsch ist, kannst du jemanden aus unserem Team bitten, dein Alter zu prüfen. Es kann sein, dass wir dich dann um einen Altersnachweis bitten.

Was wir nie tun. Wir verkaufen deine Daten nicht. Wir wählen damit keine Anzeigen aus, für niemanden. Nur „Weil du gelesen hast“ macht dir Vorschläge aus den Geschichten, die du beendet hast. „Ähnliche Geschichten“ nutzt nur Summen ohne Namen. Ein Schalter sorgt dafür, dass beide die Geschichten, die du beendest, nicht mehr nutzen (siehe „Vorschläge aus dem Gelesenen“).

## 4. Wer sie sonst noch sieht

**Kurz gesagt**

- Didit, für die Altersprüfung.
- Die Unternehmen, die {{productName}} hosten und unsere E-Mails senden, jedes mit einem Vertrag mit uns. Die meisten sind in der EU.
- Wir nutzen deine Daten nicht, um Anzeigen auszuwählen.

**Vollständiger Text**

Andere Menschen auf {{productName}}. Die Lesenden, die deine Einstellungen und Altersfreigaben zulassen, sehen, was du veröffentlichst, unter deinem Pseudonym oder Benutzernamen. Die Menschen, denen du schreibst, sehen deine Nachrichten. Mitglieder von Räumen und Klassen sehen, was du in diesem Raum postest, und deine Lehrkraft sieht, was du mit der Klasse teilst. Wenn du erwachsen bist und es nicht ausgeschaltet hast, können Besucherinnen und Besucher sehen, dass du gerade schreibst (Abschnitt 3). Was du dort schreibst, sehen sie nie.

Schreibende sehen ihre Lesenden nur als Summen. Unter fünf Lesenden sehen sie „weniger als 5“. Niemand sonst sieht deine E-Mail-Adresse, dein Alter, dein Geburtsdatum oder das Ergebnis deiner Altersprüfung.

Suchmaschinen und KI-Tools. Suchmaschinen und KI-Tools, zum Beispiel KI-Suchdienste, können zwei Dinge öffnen, damit man sie finden kann:

- die Titelseiten veröffentlichter Geschichten (Titel, Pseudonym, Klappentext und Schlagwörter);
- die Profile von Mitgliedern ab 18.

Diese Unternehmen speichern und nutzen nach ihren eigenen Regeln, was sie lesen. Sie können den Text deiner Kapitel, die Profile von Mitgliedern unter 18, deine Nachrichten und deine Leselisten nicht öffnen. Wir geben deine Texte nie jemandem, um eine KI zu trainieren. Rechtsgrundlage: unser berechtigtes Interesse daran, dass Lesende Geschichten und Schreibende finden (DSGVO Art. 6 Abs. 1 Buchst. f).

Unser Team. Nur Teammitglieder, die deine Daten für ihre Aufgabe brauchen, können sie sehen. Wir protokollieren es, wenn sie etwas Sensibles öffnen, zum Beispiel deine vollständige E-Mail-Adresse, eine gemeldete Nachricht, ein zurückgehaltenes Bild oder deinen Altersnachweis. Private Nachrichten lesen sie nur, wenn die Nachrichten Teil einer Meldung sind oder das Gesetz es verlangt. Wenn ein Mensch dein Alter prüft, sieht dieses Teammitglied dein Geburtsdatum und jeden Altersnachweis, den du sendest. Niemand sonst in unserem Team sieht das.

Unternehmen, die für uns arbeiten. Diese Unternehmen verarbeiten Daten nach unseren Weisungen, mit einem Vertrag, der die Daten schützt (ein Vertrag zur Auftragsverarbeitung). Nur Didit nutzt einige Daten auch für einen eigenen Zweck, und die Zeile zu Didit unten sagt, für welchen:

- Didit (Altersprüfung). Unser Vertrag besteht mit Didit Identity, Inc., einem Unternehmen in den Vereinigten Staaten. Die Prüfung selbst läuft in der EU (Irland) und wird dort gespeichert. Didit verarbeitet das Selfie, um dein Alter zu prüfen, und speichert nur, was unser Vertrag mit Didit erlaubt. Didit nutzt außerdem einige Daten aus den Prüfungen, um Betrug zu verhindern, in einer Form, die verbirgt, wer du bist. Für diese Nutzung ist Didit verantwortlich, nicht wir.
- Supabase (unsere Datenbank, das Einloggen und die Speicherung von Dateien), in der EU (Irland).
- Cloudflare (Hosting der Website über Cloudflare Pages), ein US-Unternehmen, für das der Datenschutzrahmen EU-USA gilt.
- Brevo (Versand unserer E-Mails), in der EU.
- Google Workspace (unser E-Mail-Postfach). Google bekommt die E-Mails, die du uns sendest. Für Google gilt der Datenschutzrahmen EU-USA.

- Cloudflare Workers AI (intelligente Suche). Wenn du suchst, wandelt Cloudflare deine Suchwörter in Zahlen um. Dasselbe passiert mit den öffentlichen Titeln, Klappentexten und Schlagwörtern von Geschichten. So finden wir Geschichten, die dasselbe meinen, auch wenn es andere Wörter sind oder sie falsch geschrieben sind. Cloudflare tut das nur für uns, speichert nichts und trainiert nie damit. Für die Suche senden wir nie Kapiteltexte, private Nachrichten oder irgendetwas über dich. Für Cloudflare gilt der Datenschutzrahmen EU-USA.
- Cloudflare Workers AI (Übersetzung von Meldungen). Wenn unser Moderationsteam die Sprache einer Meldung nicht lesen kann, kann es den Text von einer Maschine übersetzen lassen. Cloudflare erhält den gemeldeten Text, die Anmerkungen der Personen, die ihn gemeldet haben, und gegebenenfalls eine Beschwerde. Wird eine private Nachricht gemeldet, erhält Cloudflare auch bis zu fünf Nachrichten davor. Wir fügen keine Benutzernamen hinzu, aber der Text kann Namen enthalten, die Menschen geschrieben haben. Cloudflare tut das nur für uns und trainiert nie damit. Cloudflare speichert den Text nicht, es sei denn, das Gesetz oder die eigenen Bedingungen von Cloudflare verlangen es. Die Entscheidung trifft immer ein Mensch. Für Cloudflare gilt der Datenschutzrahmen EU-USA.

Dienste, die du selbst wählst. Wenn du dich mit Google, Microsoft oder Discord einloggst, bekommt dieses Unternehmen Daten nach seinen eigenen Datenschutzregeln. Bevor du auf den jeweiligen Button drückst, wird nichts von dort geladen.

Schulen. Wenn du in einem Klassenraum bist, bekommt die Schule die Angaben, mit denen die Lehrkraft für die Klasse arbeitet, zum Beispiel Noten und Rückmeldungen.

Dein Elternteil oder die sorgeberechtigte Person. Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst, bekommt diese Person die Bitte um Einwilligung und kann in deinem Namen nach deinen Daten fragen.

Behörden. Wir geben Daten nur dann an Behörden weiter, wenn das Gesetz es verlangt oder das Leben oder die Sicherheit eines Menschen in Gefahr ist. Das können die Polizei, Staatsanwaltschaften, Gerichte, PTS (ab dem 1. Januar 2027 Digitaliseringsmyndigheten), IMY oder andere sein.

Beratung. Unsere Rechtsberatung und Buchhaltung, wenn sie die Daten brauchen, um uns zu beraten, mit einer Pflicht zur Verschwiegenheit.

Daten außerhalb der EU. Die meisten deiner Daten bleiben in der EU. Für Cloudflare gilt der Datenschutzrahmen EU-USA, ein Regelwerk zum Datenschutz, zu dem sich US-Unternehmen verpflichten. Nur in zwei Fällen senden wir Daten aus der EU hinaus:

- die Europäische Kommission hat entschieden, dass das Land Daten angemessen schützt;
- das Unternehmen hat die Standardvertragsklauseln der Kommission unterschrieben, das sind feste Regeln zum Schutz von Daten.

Du kannst uns unter {{privacyEmail}} um eine Kopie dieser Garantien bitten.

Altersprüfungen außerhalb der EU. Didit ist ein Unternehmen in den Vereinigten Staaten, führt die Altersprüfung aber in der EU (Irland) durch. Einige eigene Dienstleister von Didit, zum Beispiel für E-Mails und Fehlerberichte, sind in den Vereinigten Staaten. Wo sie personenbezogene Daten verarbeiten, nutzt Didit den Datenschutzrahmen EU-USA oder die Standardvertragsklauseln der Kommission.

Anzeigen. Wir nutzen deine Daten nicht, um Anzeigen auszuwählen, für niemanden.

## 5. Wie lange wir sie speichern

**Kurz gesagt**

- Jede Art von Daten hat eine eigene Frist, die unten steht. Meldungen speichern wir 3 Jahre, nachdem sie abgeschlossen sind.
- Wenn du dein Konto löschst, löschen wir deine Daten und deine Geschichten, außer dem, was wir nach dem Gesetz behalten müssen, und den Aufzeichnungen zur Sicherheit von Menschen, die unten aufgeführt sind. Deine Beiträge in Foren bleiben und stehen unter „Gelöschtes Konto“.
- Wenn niemand ein Konto 5 Jahre lang nutzt, schreiben wir dir eine E-Mail und lösen es 30 Tage später auf. 14 Tage danach löschen wir es auf dieselbe Weise. Seine Geschichten bleiben 5 weitere Jahre in einem privaten Archiv.

**Vollständiger Text**

Wir speichern Daten nur so lange, wie wir sie brauchen. Danach löschen unsere Systeme sie automatisch.

Dein Konto

- Konto- und Profildaten: solange du ein Konto hast. Wenn du dein Konto löschst, schalten wir es sofort ab und löschen es nach 14 Tagen endgültig, außer du überlegst es dir anders.
- Die Inhalte und das Profil eines Kontos, das durch einen Ausschluss geschlossen wurde: 12 Monate nach Beginn des Ausschlusses (30 Tage in den zwei Fällen unten) oder innerhalb eines Monats, wenn du uns bittest, sie zu löschen. Solange eine Beschwerde, ein Fall oder die Anordnung einer Behörde offen ist, warten wir mit den Inhalten, um die es dabei geht. Wenn der Ausschluss älter ist als diese Fassung der Erklärung, beginnen die 12 Monate an dem Tag, an dem diese Fassung veröffentlicht wird.
- Der Ausschluss, der Fall dazu und die umgewandelte E-Mail-Adresse: 3 Jahre nach Beginn des Ausschlusses oder nachdem wir über deine Beschwerde entschieden haben, falls das später ist. Wenn wir ein sexuelles Bild eines Kindes bestätigt haben, 5 Jahre. Wenn wir das Konto nur geschlossen haben, weil du keinen Altersnachweis gesendet hast, 12 Monate. Danach löschen wir sie.
- Die Aufzeichnung, dass du die Nutzungsbedingungen und diese Erklärung angenommen hast, mit Fassung und Datum: Wir behalten sie als Nachweis, nachdem dein Konto gelöscht ist. Wir löschen sie, sobald niemand mehr einen Rechtsanspruch darauf stützen kann.
- Deine Benutzer-ID bekommt nie jemand anderes, auch nicht, nachdem dein Konto gelöscht ist.
- Registrierungen, die nie abgeschlossen werden: Wenn du deine E-Mail-Adresse nicht bestätigst, erinnern wir dich nach 7 Tagen. Nach 30 Tagen löschen wir das Konto und alles darin.
- In einem Land, dessen Gesetz die Altersprüfung verlangt, löschen wir das Konto und alles darin, wenn innerhalb von 14 Tagen keine Prüfung bestanden wird und du keinen Altersnachweis gesendet hast. Wenn du auf {{productName}} etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. In anderen Ländern gilt: Wenn wir dich um einen Altersnachweis bitten, weil wir dein Geburtsdatum für falsch halten, und du ihn nicht innerhalb von 14 Tagen sendest, schließen wir das Konto. Wir löschen es, den Ausschluss und die umgewandelte E-Mail-Adresse nach 12 Monaten. Wir löschen das Konto und alles darin auch, wenn ein Elternteil oder eine sorgeberechtigte Person nicht innerhalb von 14 Tagen zustimmt. Auch hier gilt: Wenn du etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. Wenn ein Elternteil oder eine sorgeberechtigte Person Nein sagt, löschen wir es sofort.
- Bei einem Konto, das wir geschlossen haben, löschen wir die Inhalte und das Profil in zwei Fällen nach 30 Tagen. Es geht dabei nicht um neue Konten, die auf die Antwort eines Elternteils oder einer sorgeberechtigten Person warten: Für sie gelten die 14 Tage oben. Entweder haben wir gute Gründe anzunehmen, dass du unter dem Mindestalter deines Landes bist, oder ein Elternteil oder eine sorgeberechtigte Person muss zustimmen und hat es nicht getan. Wir senden dir die Kopie vorher.
- Die 14 Tage für die Altersprüfung beginnen, wenn du Mitglied wirst. Sie beginnen neu, wenn du in ein Land ziehst, dessen Gesetz die Prüfung verlangt, oder wenn wir dich um einen Altersnachweis bitten. Wenn ein Elternteil oder eine sorgeberechtigte Person den Nachweis sendet, warten wir, bis der Link für diese Person abläuft.
- Wenn du unter dem Mindestalter deines Landes bist, speichern wir nichts von dem, was du eingegeben hast.

Altersprüfung

- Dein Ergebnis, die Art der Prüfung und ihr Datum: solange du ein Konto hast.
- Die vorübergehende Verbindung zwischen deinem Konto und deiner Sitzung bei Didit: gelöscht, sobald das Ergebnis ankommt.
- Bei Didit: Wir löschen die Prüfung mit ihrem Foto, sobald wir das Ergebnis haben. Didit löscht alles, was noch übrig ist, spätestens nach 30 Tagen.

Einwilligung eines Elternteils oder einer sorgeberechtigten Person

- Die Aufzeichnung der Einwilligung: solange das Konto besteht. Sie sagt, wer zugestimmt hat, wann, an welche E-Mail-Adresse die Bitte ging und welche Fassung dieser Erklärung die Person gesehen hat.

Was du machst

- Geschichten, Kapitel, Kommentare und Bilder: bis du sie löschst oder bis dein Konto gelöscht wird. Gelöschtes wird innerhalb von 30 Tagen aus unseren Systemen entfernt. Die Kopie eines gemeldeten Textes kann länger bleiben (siehe „Sicherheit von Menschen“ weiter unten).
- Beiträge in Foren: Sie bleiben, nachdem dein Konto gelöscht ist, unter „Gelöschtes Konto“, bis das Moderationsteam oder der Raum sie entfernt.
- Punkte in einer Klasse und der Vermerk, welche Kapitel du dort geöffnet hast: gelöscht 30 Tage, nachdem die Klasse archiviert wurde, oder wenn du die Klasse verlässt.
- Private Nachrichten: gelöscht, sobald beide Personen die Unterhaltung gelöscht haben.
- Kopien in Sicherungskopien: innerhalb von 30 Tagen überschrieben.

Sicherheit von Menschen

- Meldungen, mit dem Namen und der E-Mail-Adresse der Person, die gemeldet hat: 3 Jahre, nachdem die Meldung abgeschlossen ist, dann gelöscht.
- Entscheidungen der Moderation, Begründungen und Beschwerden: 3 Jahre, nachdem der Fall abgeschlossen ist, dann gelöscht.
- Die Kopie eines gemeldeten Textes, wie er war, als jemand ihn gemeldet hat oder als der Fall eröffnet wurde: Wenn wir eine Maßnahme ergriffen haben, 3 Jahre, nachdem der Fall abgeschlossen ist. Wenn wir keine Maßnahme ergriffen haben, 6 Monate, nachdem der Fall abgeschlossen ist, oder bis wir über eine Beschwerde entschieden haben, falls das später ist. Dann löschen wir sie. Wir behalten die Kopie auch dann, wenn du den Text oder dein Konto änderst oder löschst. Für gemeldete private Nachrichten, Ausschlüsse, Fälle zur Sicherheit von Kindern und terroristische Inhalte gelten eigene Fristen in dieser Liste.
- Gemeldete private Nachrichten, mit bis zu 20 Nachrichten vor jeder: 3 Jahre, nachdem wir entschieden haben, dann gelöscht.
- Inhalte, die nach einer Anordnung zur Entfernung terroristischer Inhalte entfernt wurden: 6 Monate aufbewahrt, wie das Gesetz es verlangt, außer eine Behörde verlangt länger.
- Inhalte in einem offenen rechtlichen Fall: aufbewahrt, bis der Fall abgeschlossen ist.
- Beweise, die in einem Fall zur Sicherheit von Kindern für die Polizei aufbewahrt werden: solange die Polizei oder ein Gericht sie für den Fall braucht. Danach löschen wir sie.
- Notizen, die unser Team bei deinem Konto hinterlässt: 3 Jahre ab dem Tag, an dem die jeweilige Notiz geschrieben wurde. Ebenso lange speichern wir die Aufzeichnung darüber, was unser Team getan hat.
- Ein mutmaßlich sexuelles Bild eines Kindes: Das Bild selbst löschen wir sofort und behalten es nie. Die Beweise bewahren wir 5 Jahre auf. Die Beweise sind der Fall, das Konto und wann das Bild hochgeladen und gefunden wurde. Dazu gehören auch der Fingerabdruck der Datei (ein SHA-256-Hash, ein aus der Datei berechneter Code) und eine kurze Beschreibung aus dem Moderationsteam für die Polizei. Wir bewahren sie nur länger auf, wenn die Polizei innerhalb dieser Zeit danach fragt. IP-Adressen haben eine eigene Frist, unter „Technische Sicherheit“ weiter unten. Wenn wir später feststellen, dass das Bild so etwas nicht gezeigt hat, löschen wir die Beweise sofort, zusammen mit den IP-Adressen. Wir behalten sie nur, wenn die Polizei danach gefragt hat. Wenn wir die Polizei schon informiert haben, sagen wir ihr auch, dass unsere Entscheidung falsch war.

Technische Sicherheit

- Die Aufzeichnung der Anfragen der App: 30 Tage.
- Die vollständige IP-Adresse, die Supabase für ein Einloggen speichert: bis du dich auf diesem Gerät ausloggst. Ein mutmaßlich sexuelles Bild eines Kindes ist die Ausnahme (unten).
- Umgewandelte IP-Adressen: nach 30 Tagen gelöscht. Ein mutmaßlich sexuelles Bild eines Kindes ist die Ausnahme (unten).
- IP-Adressen, die für die Polizei aufbewahrt werden, wenn unser Team den Verdacht auf ein sexuelles Bild eines Kindes bestätigt: Diese IP-Adressen, vollständig und umgewandelt, bewahren wir 12 Monate auf. Länger bewahren wir sie nur auf, wenn die Polizei innerhalb dieser Zeit danach fragt. Nur Teammitglieder, die sich um die Sicherheit von Kindern kümmern, können sie sehen.
- Die Liste der Geräte, auf denen du eingeloggt bist: Ein Gerät bleibt darauf, bis du dich dort oder überall ausloggst. Die Liste verschwindet, wenn du dein Konto löschst.

Anfragen und Support

- Die Dateien mit deinen heruntergeladenen Daten: gelöscht 7 Tage, nachdem sie fertig sind.
- Aufzeichnungen über Datenanfragen: 3 Jahre, nachdem die Anfrage abgeschlossen ist. Sie sagen, worum gebeten wurde, wann, wie wir geprüft haben, wer fragt, und was wir gesendet haben. Die Dateien selbst enthalten sie nicht.
- Supportanfragen: 2 Jahre, nachdem die Anfrage abgeschlossen ist.

Optionale Extras

- Nachweis für das Lehrkraft-Abzeichen: gelöscht, sobald wir ihn geprüft haben. Wir behalten nur, wie du den Antrag gestellt hast, unsere Entscheidung, das Datum und wer entschieden hat.
- Altersnachweis: gelöscht, sobald wir entschieden haben, spätestens innerhalb von 30 Tagen. Wir behalten nur das Ergebnis, das Datum und wer entschieden hat. Wenn ein Elternteil oder eine sorgeberechtigte Person geholfen hat, löschen wir die E-Mail-Adresse dieser Person und den Link innerhalb von 30 Tagen, nachdem der Link genutzt wurde oder abgelaufen ist.
- Deine Zeitzone: nur die letzte, bis dein Konto gelöscht wird.
- Deine Lesetage: Die Minuten jedes Tages werden nach 14 Tagen gelöscht. Wenn du das Zählen ausschaltest, löschen wir die Minuten, das Ziel und die Uhrzeit der Erinnerung sofort.
- Deine Schreibtage: 400 Tage. Wird dein Konto vorher gelöscht, löschen wir sie mit ihm.
- Urkunden: gelöscht, wenn dein Konto gelöscht wird. Der Code der Urkunde zeigt dann „nicht mehr verfügbar“.

Unterlagen, die wir nach dem Gesetz aufbewahren müssen

- Rechnungen und Buchhaltungsunterlagen, falls Sponsoren oder Schulen uns bezahlen: 7 Jahre nach dem Ende des Jahres, zu dem sie gehören. Das schwedische Buchführungsgesetz verlangt das.

## 6. Deine Rechte

**Kurz gesagt**

- Sieh deine Daten und lade in den Einstellungen eine vollständige Kopie herunter. Du kannst sie in anderen Apps öffnen. Deine Geschichten bekommst du außerdem als Word-Dateien.
- Berichtige sie, lösche sie oder widersprich der Art, wie wir sie nutzen.
- Beschwere dich bei IMY, der schwedischen Datenschutzbehörde, oder bei der Behörde, wo du lebst.

**Vollständiger Text**

Du hast diese Rechte an deinen Daten. Sie zu nutzen ist kostenlos.

- Deine Daten sehen und eine Kopie bekommen. In den Einstellungen kannst du alles herunterladen, was du auf {{productName}} gestellt hast, dazu deine Kontodaten und deine Benutzer-ID. Andere Apps können die Datei lesen. Du kannst deine Geschichten auch als Word-Dateien herunterladen, eine pro Geschichte oder alle auf einmal.
- Deine Daten mitnehmen. Derselbe Download gibt dir deine Daten in einer Form, mit der du zu einem anderen Dienst wechseln kannst.
- Sie berichtigen. Das meiste kannst du selbst in den Einstellungen ändern. Bei allem anderen bitte uns darum.
- Sie löschen. Du kannst dein Konto und seine Daten in den Einstellungen löschen, auf jedem Gerät oder auf der Website. Du kannst auch jederzeit einzelne Geschichten, Kommentare und Beiträge löschen.
- Einschränken, wie wir sie nutzen, zum Beispiel während wir einem Problem nachgehen, das du uns genannt hast.
- Der Art widersprechen, wie wir sie nutzen, wo wir uns auf unser berechtigtes Interesse stützen. Dann hören wir damit auf, außer wir haben starke Gründe, die das Gesetz anerkennt.
- Deine Einwilligung jederzeit widerrufen. Siehe „Warum wir sie nutzen“.
- Verlangen, dass sich ein Mensch jede Entscheidung noch einmal ansieht, die mit einem automatischen Werkzeug getroffen wurde.

So fragst du an. Nutze die Einstellungen, Kontakt oder {{privacyEmail}}. Wir antworten innerhalb eines Monats. Wenn eine Anfrage kompliziert ist, brauchen wir vielleicht bis zu zwei weitere Monate. Das sagen wir dir innerhalb des ersten Monats.

Wenn du von außerhalb deines Kontos anfragst, prüfen wir zuerst, ob du wirklich die Person bist, für die du dich ausgibst. Wir senden einen Link an die E-Mail-Adresse deines Kontos oder bitten dich, dich einzuloggen. Wir senden deine Daten nie an eine andere Adresse.

Wenn du in deinem Land noch nicht selbst einwilligen kannst. Du kannst deine eigenen Daten aus deinem eigenen Konto herunterladen. Ein Elternteil oder eine sorgeberechtigte Person kann auch in deinem Namen anfragen; wir gleichen das zuerst mit der Aufzeichnung der Einwilligung ab.

Beschwerden bei der Behörde. Wenn du glaubst, dass wir etwas falsch gemacht haben, sag es wenn möglich zuerst uns. Du kannst dich immer bei Integritetsskyddsmyndigheten (IMY) beschweren, der schwedischen Datenschutzbehörde (imy.se). Du kannst dich auch bei der Behörde beschweren, wo du lebst oder arbeitest, zum Beispiel bei ANSPDCP in Rumänien (dataprotection.ro).

## 7. Cookies und Speicherung

**Kurz gesagt**

- Keine Cookies, die dich verfolgen.
- Wir speichern nur, was die App zum Funktionieren auf deinem Gerät braucht, zum Beispiel damit du eingeloggt bleibst. Deshalb gibt es kein Cookie-Banner.

**Vollständiger Text**

Wir nutzen keine Cookies, die dich verfolgen, und wir lassen dich über {{productName}} auch von niemand anderem verfolgen.

Was wir auf deinem Gerät speichern. Nur, was {{productName}} zum Funktionieren braucht, weil du es nutzen möchtest. Nichts davon ist ein Cookie. Dein Login und die Antworten, die du vor dem Öffnen mancher Geschichten gibst, gehen mit jeder Anfrage an unsere Server, damit wir wissen, was wir dir zeigen sollen. Der Rest bleibt auf deinem Gerät, bis du ihn sendest oder bis wir ihn in deinem Konto speichern:

- auth-session: hält dich eingeloggt. Bis du dich ausloggst.
- interface-language: die Sprache, die du gewählt hast. Bis du sie änderst.
- theme-preference, theme-look-choice und theme-shown-look: heller Modus oder Nachtmodus und das Design, das du gewählt hast, damit die Seite darin öffnet. Bis du sie änderst.
- high-contrast und less-motion: deine Auswahl für die Anzeige. Bis du sie änderst.
- tmc-reading-settings: deine Leseeinstellungen, zum Beispiel Textgröße und Schrift. Bis du sie änderst.
- story-reading-language: die Sprachfassung, die du für eine Geschichte gewählt hast. Bis du den Speicher deines Browsers leerst.
- remembered-… (ein Eintrag für jede Art von Stelle): wo du in einer Geschichte oder ihrem Story Atlas warst, damit sie dort wieder öffnet. Wir speichern höchstens 200 Stellen jeder Art. Bis du den Speicher deines Browsers leerst.
- recent-searches: deine letzten Suchen, nur für dich sichtbar. Bis du sie löschst.
- story-list-sort: wie du eine Liste von Geschichten sortiert hast. Gelöscht, wenn du den Tab schließt.
- path-after-sign-up: die Seite, zu der wir dich nach der Registrierung zurückbringen. Gelöscht, sobald du zurück bist.
- visitor-said-adult: dass du gesagt hast, dass du 18 oder älter bist, bevor du ausgeloggt eine Geschichte ab 18 geöffnet hast. Bis du den Speicher deines Browsers leerst.
- forum-thread-draft:… und writing-drafts: ein Thread im Forum oder ein Kapitel, das du noch nicht fertig gesendet hast. So geht nichts verloren, wenn die Verbindung abbricht. Gelöscht, sobald es bei uns ankommt.
- tmc-atlas-visits, atlas-storyline-view und atlas-tree-swipe-seen: welche Hinweise im Story Atlas du gesehen hast und welche Ansicht du gewählt hast. Bis du den Speicher deines Browsers leerst.
- website-content:…: die letzte Kopie einer Seite der Website, die du geöffnet hast. Sie erscheint, wenn die Seite nicht geladen werden kann. Bis eine neuere Kopie sie ersetzt.
- reader-counted-chapters, forum-counted-threads und tmc-atlas-visit-counted: dass dieser Besuch ein Kapitel, einen Thread oder einen Besuch im Story Atlas schon gezählt hat. So zählen wir nichts doppelt. Gelöscht, wenn du den Tab schließt.
- closed-notices: die Hinweise oben auf der Seite, die du geschlossen hast. Bis du den Speicher deines Browsers leerst.
- offer-banner-hidden: das Angebot oben auf der Seite, das du geschlossen hast. Bis du den Speicher deines Browsers leerst.
- joinPrompt.visit und joinPrompt.notNow: ob wir dich schon gefragt haben, ob du Mitglied werden möchtest, und dass du „Nicht jetzt“ gesagt hast. So fragen wir dich nicht zu oft. Der erste Eintrag wird gelöscht, wenn du den Tab schließt. Der zweite bleibt, bis du den Speicher deines Browsers leerst.
- kept-sketch: was du im kleinen Editor auf der Startseite geschrieben hast, damit daraus ein Entwurf in deinem neuen Konto wird. Gelöscht, wenn du dich registrierst. Nach 30 Tagen nutzen wir es nicht mehr.
- reading-place-before-sign-in: wo du in einer Geschichte warst, bevor du dich eingeloggt hast, damit sie in deiner Bibliothek landet. Gelöscht, sobald du dich einloggst. Nach einem Tag nutzen wir es nicht mehr.
- social-sign-up-answers: deine Antworten bei der Registrierung, auch dein Geburtsdatum, während du bei Google, Microsoft oder Discord bist. Gelöscht, wenn du zurückkommst oder den Tab schließt.
- visitor-said-mature und visitor-said-historical: dass du ausgeloggt zugestimmt hast, eine Geschichte mit Inhalten für Erwachsene oder ein historisches Dokument zu öffnen. Gelöscht, wenn du den Tab schließt.
- finish-account-shown-…: dass wir dir bei diesem Besuch die Seite „Konto fertigstellen“ gezeigt haben. Gelöscht, wenn du den Tab schließt.
- recipe-ticks:… und cook-view:…: die Zutaten, die du in einem Rezept abgehakt hast, und der Schritt, bei dem du bist. Die Häkchen bleiben, bis du sie entfernst. Den Schritt vergessen wir nach 12 Stunden.
- canva-trip: für welche Geschichte du ein Cover gestaltest, während du bei Canva bist. Gelöscht, wenn du den Tab schließt.
- staleBuildReloadAt: wann die Seite zuletzt neu geladen wurde, um eine neuere Version von {{productName}} zu holen. Gelöscht, wenn du den Tab schließt.
- staff-…: wie unser Team seine eigenen Seiten eingerichtet hat. Nur Teammitglieder haben diese Einträge.

Was wir nicht speichern. Keine Werbe-Cookies, keine Analyse-Cookies und nichts, das dir über andere Websites folgt. Unsere Besuchszahlen entstehen ohne Cookies.

Weil alles, was wir speichern, nötig ist, damit {{productName}} funktioniert, verlangt das Gesetz nicht, dass wir vorher fragen. Deshalb gibt es kein Cookie-Banner.

Jedes neue Skript und jeder neue gespeicherte Eintrag wird geprüft, bevor er live geht, damit diese Liste richtig bleibt.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'fr', $legal_text$Politique de confidentialité$legal_text$,
  $legal_text$## En bref

- Nous recueillons le moins de données possible : ton e-mail, ton nom d’utilisateur, ta date de naissance et ce que tu choisis de publier.
- Nous nous en servons pour faire marcher ton compte, protéger les gens et respecter la loi. Nous ne nous en servons jamais pour choisir des publicités et nous ne te pistons pas.
- En dessous de l’âge du consentement numérique de ton pays (16 ans en Roumanie), un parent ou responsable légal doit aussi donner son accord.
- Quelques entreprises nous aident, la plupart dans l’UE. Chacune est nommée ici.
- Tu peux voir, télécharger, corriger et supprimer tes données. Tu peux aussi introduire une réclamation auprès d’IMY, l’autorité suédoise de protection des données, ou auprès de celle du pays où tu habites.

## 1. Qui s’occupe de tes données

**En bref**

- {{operatorName}}, le fondateur, qui exploite {{productName}}, est responsable de tes données.
- Des questions sur tes données : {{privacyEmail}}.

**Texte complet**

{{productName}} est exploité par son fondateur, {{operatorName}}, en tant que personne privée. Si une société le reprend plus tard, nous te le dirons avant. Notre adresse postale est sur la page Contact. Nous sommes le « responsable du traitement » de tes données personnelles. Cela veut dire que nous décidons comment et pourquoi elles sont utilisées, et que nous avons la responsabilité d’en prendre soin.

Comment nous joindre au sujet de tes données : {{privacyEmail}}, ou Nous contacter dans les Paramètres. Tu peux écrire en roumain ou en anglais.

Vu notre taille, nous n’avons pas à désigner de délégué à la protection des données. Les questions sur tes données vont à {{privacyEmail}}.

Espaces de classe. Dans un espace de classe, l’école est responsable des informations que fournit la personne qui enseigne, comme les documents de cours, les notes et les retours. Les élèves sont propriétaires de leur travail, et nous sommes responsables de tout le reste sur {{productName}}.

Cette politique peut changer. Si nous faisons un changement important, nous te le disons sur {{productName}} avant qu’il s’applique. Nous gardons chaque version précédente avec sa date. Si tu veux en lire une, demande-la-nous.

## 2. Ce que nous recueillons

**En bref**

- Ton e-mail, ton mot de passe, ta date de naissance, ton nom d’utilisateur et ton nom de plume, si tu en ajoutes un. Nous conservons ton mot de passe sous une forme que personne ne peut lire.
- Ce que tu écris, commentes et envoies dans des messages, et les images que tu téléverses.
- Au Royaume-Uni, en Australie et au Brésil, le résultat de ta vérification de l’âge par Didit : réussie ou non. Jamais la photo.
- Ton pays, que nous lisons à partir de ta connexion quand tu crées ton compte. Si ton inscription date du 12 décembre 2026 au plus tard, tu l’as peut-être choisi toi-même, avec ta province ou ton État. La section 3 dit à quoi il nous sert.
- Au Canada et aux États-Unis seulement : ta province ou ton État, s’il a ses propres règles d’âge. Nous le lisons à partir de ta connexion quand tu crées ton compte.

**Texte complet**

Nous recueillons le moins de données possible. Voici tout.

Ce que tu nous donnes :

- Ton compte : ton adresse e-mail, ton mot de passe et ta date de naissance. Nous conservons le mot de passe sous une forme illisible que personne ne peut lire, pas même nous. Nous ne te demandons jamais ton nom légal.
- Pro, si tu l’as gratuitement : la raison pour laquelle tu l’as et la date où il se termine. La raison est soit un lien d’invitation, soit une inscription au plus tard le 31 janvier 2027. Personne d’autre ne la voit sur {{productName}}.
- Ton profil : ton nom d’utilisateur, et ton nom de plume et ta bio si tu les ajoutes. Nous gardons l’avatar dessiné que tu composes comme une liste des choix que tu as faits. Ce n’est jamais une photo, et rien n’est téléversé.
- Tes paramètres : la langue de l’interface et l’apparence du site pour toi (thème, clair ou nuit). Nous gardons aussi les catégories et les tags que tu aimes, et ton département ou ta région si tu en choisis un.
- Ton mois d’anniversaire, si tu en ajoutes un : le mois seulement, jamais le jour ni l’année. Personne d’autre ne le voit, et il nous sert seulement à te souhaiter un bon mois d’anniversaire. Tu peux le retirer dans les Paramètres à tout moment.
- Ce que tu crées : histoires, chapitres, brouillons, commentaires, messages de forum, messages privés, images et dessins. Aussi les classifications et les mentions que tu donnes à tes histoires.
- Ce que tu fais : les J’aime, les abonnements, ta bibliothèque et l’endroit où tu en es dans une histoire, et les votes contre, qui sont privés (seule notre équipe peut les voir). Les lectures sont comptées par jour, en totaux, et non comme une liste de qui a lu quoi. Il y a une exception. Dans une classe qui utilise des points, nous notons quels chapitres de tes camarades tu as ouverts, parce que tu peux donner des points seulement à un chapitre que tu as ouvert. La personne qui enseigne et tes camarades ne peuvent pas voir cette note.
- Tes jours d’écriture : combien de mots tu ajoutes à tes chapitres chaque jour. Nous gardons seulement le nombre, jamais les mots eux-mêmes. Aucun autre membre ne peut le voir.
- Quand tu nous contactes : tes messages à l’assistance, les signalements que tu fais, tes réclamations et tes demandes sur les données.
- Badge Enseignement, si tu en demandes un : ton adresse e-mail d’école ou la preuve que tu envoies. Nous supprimons la preuve une fois que nous l’avons vérifiée.
- Justificatif d’âge, seulement si nous te le demandons : un document comme un passeport, une carte d’identité ou un acte de naissance. Une personne de notre équipe s’en sert pour vérifier ton âge et pour rien d’autre. Nous le supprimons dès que nous avons décidé, dans les 30 jours au plus tard. Si tu n’as aucun document, un parent ou responsable légal peut t’aider. Nous avons alors son adresse e-mail, sa pièce d’identité et ton acte de naissance.

Ce que nous recevons d’autres personnes ou services :

- Didit : le résultat de ta vérification de l’âge, qui est « 13 ans ou plus », « 18 ans ou plus » ou non réussie. Nous recevons aussi la date et la méthode (estimation par selfie ou vérification par une personne). Didit ne nous envoie jamais la photo. Notre serveur lit l’âge estimé une seule fois, pour le comparer à ta date de naissance, et ne le garde jamais.
- Ton parent ou responsable légal, si tu n’as pas l’âge du consentement numérique de ton pays : son adresse e-mail et sa réponse. Nous gardons aussi la date et la version de cette politique qui lui a été montrée.
- Google, Microsoft ou Discord, si tu te connectes avec eux : ton adresse e-mail. Si tu l’autorises, nous recevons aussi ton nom (de Discord, ton nom d’utilisateur). Ils ne nous disent pas ton âge.
- Ton pays : à l’inscription, nous le lisons à partir de ta connexion internet et gardons seulement le code du pays. Au Canada et aux États-Unis, nous lisons aussi ta province ou ton État. Nous gardons son code seulement si cet endroit a ses propres règles d’âge.
- Ton fuseau horaire, comme Europe/Stockholm : nous le lisons à partir de ton appareil quand tu utilises {{productName}}. Nous gardons seulement le dernier. Aucun autre membre ne peut le voir, et les pages de notre équipe ne l’affichent pas.
- Ton adresse IP (le numéro qui identifie ta connexion internet) : quand tu crées un compte, nous gardons l’adresse sous une forme rendue illisible, pendant 30 jours, pour la sécurité. Supabase, qui gère notre connexion, garde aussi l’adresse complète de chaque connexion jusqu’à ce que tu te déconnectes sur cet appareil. Nous n’utilisons pas l’adresse complète et nous ne la montrons à personne, à une exception près. Si notre équipe confirme une image soupçonnée d’être une image sexuelle d’un enfant, nous gardons les adresses IP que nous avons pour ce compte, pour la police. Si un compte exclu a utilisé la même adresse rendue illisible au cours des 30 derniers jours, une personne de la modération regarde le nouveau compte. Nous ne bloquons personne à cause de cela, car des écoles et des familles partagent leur connexion.
- Comment l’appli marche pour toi : nous gardons une note chaque fois que l’appli demande quelque chose à nos serveurs. Elle dit de quel type de demande il s’agissait, si elle a marché, son code d’erreur et combien de temps elle a pris. Elle dit aussi sur quelle page tu étais, la version de l’appli et, si ta session est ouverte, l’identifiant de ton compte. Elle ne dit jamais ce que tu as envoyé ni ce que tu as vu. Seuls le propriétaire et les administrateurs peuvent la consulter, et nous enregistrons chaque consultation des demandes d’une personne. Nous supprimons les notes après 30 jours.
- Les autres : des signalements sur toi ou sur tes contenus et, dans un espace de classe, ce qu’ajoute la personne qui enseigne.
- Les autorités : les injonctions et les demandes qu’elles nous envoient.
- Notre équipe : de courtes notes que ses membres laissent sur ton compte les uns pour les autres. Par exemple, ce que tu as demandé à l’assistance ou ce que la modération a vérifié. Les notes contiennent des faits et ne sont jamais publiques. Tu peux demander à les voir.

Ton identifiant d’utilisateur. Chaque compte reçoit un identifiant aléatoire et permanent qui relie tout ce que tu crées sur {{productName}}. Aucun autre membre ne le voit jamais. Notre équipe peut le voir, pour trouver le bon compte. Tu le trouves dans les fichiers de données que tu télécharges.

Ce que nous ne recueillons jamais :

- ton nom légal ;
- ta position exacte ;
- tes contacts ;
- aucun selfie.

Les diplômes montrent ton nom de plume ou ton nom d’utilisateur. La personne qui enseigne peut imprimer des diplômes de classe avec les vrais noms. Elle écrit ces noms au moment d’imprimer, et nous ne les gardons pas.

Les seuls documents d’identité que nous détenons sont les justificatifs d’âge, envoyés pour qu’une personne les vérifie. Nous les supprimons dès que nous avons décidé (voir « Justificatif d’âge » plus bas).

Ce que tu dois nous donner. Pour créer un compte, nous avons besoin de ton adresse e-mail, d’un mot de passe ou d’un lien de connexion et de ta date de naissance. Si tu n’as pas l’âge du consentement numérique de ton pays, nous avons aussi besoin de l’accord de ton parent ou responsable légal. Sans cela, nous ne pouvons pas ouvrir de compte pour toi. Tout le reste dépend de toi.

Vérification de l’âge au Royaume-Uni, en Australie et au Brésil. Si tu t’inscris depuis l’un de ces pays, il te faut aussi une vérification de l’âge par Didit.

## 3. Pourquoi nous les utilisons

**En bref**

- Pour faire marcher ton compte et montrer ton travail au public.
- Pour protéger les gens, avec la vérification de l’âge, le consentement parental et la modération, qui peut comprendre la vérification des images.
- Nous utilisons tes données pour te donner le service que tu as demandé en t’inscrivant, parce que la loi l’exige, ou pour que {{productName}} reste sûr. Quelques options en plus demandent ton consentement. Chaque utilisation et sa raison sont indiquées plus bas.

**Texte complet**

La loi dit qu’il nous faut une raison valable, appelée « base légale », pour chaque façon d’utiliser tes données. Voici les raisons que nous utilisons :

- Contrat : nous avons besoin des données pour te donner ce que tu as demandé en t’inscrivant.
- Obligation légale : une loi nous dit d’utiliser les données.
- Consentement : toi, ou ton parent ou responsable légal, avez dit oui.
- Intérêt légitime : nous avons une bonne raison d’utiliser les données, et tes droits ne pèsent pas plus lourd. Tu peux t’y opposer.
- Intérêts vitaux : nous devons protéger la vie ou la sécurité de quelqu’un.

Voici chaque utilisation et sa raison.

Faire marcher ton compte et montrer ton travail. Cela comprend :

- créer ton compte, et te donner Pro gratuitement si tu y as droit ;
- montrer tes histoires, tes commentaires et tes messages au public que tes paramètres permettent ;
- les messages privés, les notifications, ta bibliothèque et tes paramètres.

Base légale : le contrat entre nous. C’est ce que tu as demandé en acceptant les Conditions d’utilisation (RGPD, art. 6, par. 1, point b)). Si tu n’as pas l’âge du consentement numérique de ton pays, ton parent ou responsable légal doit aussi donner son accord.

Ta date de naissance. Elle nous sert à appliquer les règles d’âge le bon jour. Ces règles décident quelles histoires tu peux voir et quand les protections pour les moins de 18 ans s’appliquent. Là où ton pays le demande, elles décident aussi si un parent ou responsable légal doit donner son accord. Nous demandons la date entière parce que l’année seule ne nous dit pas quel jour exactement tu as 13, 16 ou 18 ans.

Base légale : le contrat avec toi (RGPD, art. 6, par. 1, point b)) et nos obligations légales de protéger les mineurs (RGPD, art. 6, par. 1, point c) ; règlement sur les services numériques, art. 28).

Vérifier ton âge. La loi exige une vraie vérification de l’âge au Royaume-Uni, en Australie et au Brésil. Si tu t’inscris depuis l’un de ces pays, Didit vérifie ton âge. Nous gardons le résultat, la méthode et la date. Dans les autres pays, il n’y a pas de selfie. Nous utilisons la date de naissance que tu donnes. Si nous avons de bonnes raisons de penser qu’elle est fausse, nous te demandons un justificatif d’âge (Conditions d’utilisation, section 2).

Base légale : notre obligation légale dans ces pays. Pour l’estimation par selfie, c’est ton consentement explicite sur l’écran de Didit (RGPD, art. 9, par. 2, point a)).

Justificatif d’âge. Parfois, une personne doit vérifier ton âge. Par exemple, une vérification de l’âge peut ne pas correspondre à la date de naissance que tu as donnée. Ou nous pouvons avoir de bonnes raisons de penser qu’une date de naissance est fausse. Nous ouvrons alors une demande d’assistance et te demandons un justificatif d’âge. Jusqu’à notre décision, tu peux seulement lire.

Nous te demandons aussi un justificatif d’âge si tu nous dis que ta date de naissance est fausse, alors que la date de ton compte indique moins de 18 ans et que la bonne date te donne un âge plus élevé. Pendant que nous vérifions cela, tu peux utiliser ton compte comme avant.

Tu peux envoyer un passeport, une carte d’identité ou un acte de naissance. Tout document officiel qui montre ta date de naissance convient, car tout le monde n’a pas de carte d’identité à ton âge. Envoie le document entier, sans rien de masqué ni de coupé, pour que nous puissions voir qu’il est authentique.

Si tu n’as aucun document, un parent ou responsable légal peut t’aider. Tu nous donnes son adresse e-mail et nous lui envoyons un lien privé. Cette personne envoie sa propre pièce d’identité et ton acte de naissance. Les deux nous servent seulement à confirmer ton âge et le fait qu’elle est bien ton parent ou responsable légal. Les règles de suppression ci-dessous s’appliquent aussi à ces fichiers.

Une personne de notre équipe vérifie le document. Nous regardons seulement ta date de naissance et si le document est authentique. Nous n’en copions rien d’autre, et il nous sert seulement à confirmer ton âge. Nous supprimons le fichier dès que nous avons décidé, dans les 30 jours au plus tard. Nous gardons seulement le résultat, la date et la personne qui a décidé.

Si nous corrigeons ta date de naissance, nous enregistrons la nouvelle date sur ton compte. Le journal de notre équipe garde l’ancienne et la nouvelle date pendant 3 ans.

Base légale : notre obligation légale de protéger les mineurs (RGPD, art. 6, par. 1, point c) ; règlement sur les services numériques, art. 28) et le contrat avec toi (RGPD, art. 6, par. 1, point b)).

Membres inscrits avant le 12 décembre 2026. À ta prochaine connexion, nous te demandons ta date de naissance complète. Nous te demandons aussi de confirmer ton adresse e-mail si ce n’est pas encore fait. Nous gardons l’année et le mois à côté de la date complète, parce que certaines de nos règles d’âge ne lisent que ces deux-là.

Consentement d’un parent ou responsable légal en dessous de l’âge du consentement numérique de ton pays. Le demander, l’enregistrer et vérifier la demande d’un parent en la comparant à cet enregistrement. Base légale : la loi exige que nous l’obtenions et que nous puissions montrer que nous l’avons obtenu.

Suggérer des auteurs à d’autres membres. Nous montrons ton nom d’utilisateur ou ton nom de plume, ton avatar et tes histoires publiées dans des listes comme Nouveaux auteurs qui montent et Auteurs à suivre. Nous le faisons seulement tant que « Me suggérer aux autres, avec mes histoires » est activé dans Paramètres › Confidentialité. Au départ, ce choix est activé pour les adultes et désactivé pour toute personne de moins de 18 ans.

Si tu n’as pas l’âge du consentement numérique de ton pays, ton parent ou responsable légal doit aussi dire oui. Cet accord est séparé du consentement pour le compte, et il peut être retiré à tout moment.

Base légale : pour les adultes, notre intérêt légitime à aider le public à trouver des auteurs. Tu peux désactiver ce choix à tout moment. Pour les membres de moins de 18 ans, ton consentement, parce que tu l’actives toi-même. En dessous de l’âge du consentement numérique de ton pays, le consentement de ton parent ou responsable légal aussi.

Protéger les gens. Nous lisons les signalements, modérons, avertissons, suspendons, envoyons des exposés des motifs et traitons les réclamations. Quand quelqu’un signale quelque chose, ou quand nous ouvrons un dossier à ce sujet d’une autre façon, nous enregistrons une copie du texte tel qu’il était à ce moment-là. Si le texte est modifié ou supprimé plus tard, notre équipe peut encore voir ce qui a été signalé. Pour une histoire, nous enregistrons le titre, le résumé et les paramètres, pas les chapitres. Nous vérifions aussi les images quand elles sont téléversées, tant que cette vérification est activée. Base légale : nos obligations légales selon le droit de l’UE sur les plateformes. C’est aussi notre intérêt légitime à ce que {{productName}} reste sûr, surtout pour les jeunes.

Protéger une personne en danger. Si la vie ou la sécurité de quelqu’un est en danger, nous pouvons transmettre ce qui est nécessaire à la police ou aux services d’urgence. Base légale : notre obligation légale de signaler les menaces pour la vie ou la sécurité, et la protection des intérêts vitaux d’une personne.

Des adresses IP pour la police. Si notre équipe confirme une image soupçonnée d’être une image sexuelle d’un enfant, nous gardons les adresses IP que nous avons pour ce compte, afin que la police puisse trouver qui les a utilisées. Base légale : notre intérêt légitime à protéger les enfants.

Comptes fermés par une exclusion. Nous masquons le compte et tout ce qu’il contient à tout le monde, sauf à notre équipe. Nous le gardons comme preuve pendant 12 mois, pour pouvoir répondre à une réclamation. Nous gardons aussi une forme rendue illisible de l’adresse e-mail, pour qu’elle ne puisse pas servir à une nouvelle inscription tant que l’exclusion dure.

Quand nous fermons ton compte, nous t’envoyons par e-mail un lien vers une copie de tes données, avec tes histoires dedans. Tu n’as pas à la demander. De ce que tu as créé, nous laissons de côté seulement ce qu’il est illégal de partager. Nous te disons ce que nous avons laissé de côté et pourquoi. La copie ne contient pas non plus les informations sur d’autres personnes, nos notes internes ni certaines données de sécurité et de protection. Elles sont absentes de tout téléchargement de données. Si la loi ou une affaire de police nous oblige à attendre, nous envoyons la copie plus tard. Si tu n’as jamais confirmé ton adresse e-mail, écris-nous depuis cette adresse et nous t’envoyons le lien. Le lien marche pendant 7 jours au plus. S’il ne marche plus, demande-nous-en un nouveau. Base légale pour la copie : notre contrat avec toi, les Conditions d’utilisation.

Nous supprimons tes histoires, tes commentaires, tes messages de forum, tes messages privés et ton profil 12 mois après le début de l’exclusion. Nous t’écrivons par e-mail 30 jours avant. La section 5 donne deux cas où nous les supprimons après 30 jours. Si tu nous demandes de les supprimer plus tôt, nous t’envoyons d’abord la copie et nous les supprimons dans le mois qui suit ta demande. Une fois supprimés, nous ne pouvons pas les récupérer, même si ta réclamation aboutit. Nous gardons plus longtemps l’exclusion, le dossier qui la concerne et l’adresse e-mail rendue illisible. Nous gardons aussi les enregistrements que la section 5 indique avec leur propre durée. Si la loi nous oblige à garder quelque chose plus longtemps, nous gardons seulement cela.

Si nous levons l’exclusion, nous supprimons l’adresse rendue illisible et tu peux supprimer le compte. Tu peux t’opposer à ce que nous gardons. Une personne examine alors tes raisons et te répond. Base légale pour ce que nous gardons : notre intérêt légitime à empêcher le retour des personnes exclues et à montrer pourquoi nous avons fermé le compte.

Injonctions des autorités. Exécuter les injonctions de retrait et les autres injonctions, et conserver le contenu retiré comme la loi l’exige. Base légale : obligation légale.

Sécurité et lutte contre le spam. Les adresses IP rendues illisibles, l’adresse IP de chaque connexion, les limites de connexion et les limites contre le spam. Base légale : notre intérêt légitime à ce que les comptes et {{productName}} restent sûrs.

Garder l’appli en état de marche. L’enregistrement des demandes de l’appli (voir plus haut), pour trouver et réparer les pannes et pour retrouver la cause d’un problème dont tu nous parles. Base légale : notre intérêt légitime à avoir une appli qui marche.

Ton pays. Nous ne te le demandons pas. Nous le lisons à partir de ta connexion quand tu crées ton compte, et nous ne lisons jamais ta position exacte. Il fixe les âges qui s’appliquent à toi : l’âge pour s’inscrire, et l’âge en dessous duquel un parent ou responsable légal doit donner son accord. Il nous sert aussi à masquer les histoires qui ne sont pas disponibles là où tu es. Et nous comptons les lectures, les J’aime, les commentaires et les membres par pays, en totaux.

Base légale : notre obligation légale d’appliquer les règles d’âge là où tu habites. Pour les autres utilisations, c’est notre intérêt légitime à respecter le droit d’auteur et à montrer ce qui est populaire dans chaque pays.

Ta province ou ton État, au Canada et aux États-Unis seulement. Certaines provinces et certains États ont leurs propres règles d’âge (voir « Les âges par pays »). Quand tu y crées ton compte, nous lisons ta province ou ton État à partir de ta connexion, pour que les bons âges s’appliquent. Nous ne lisons jamais ta position exacte. Nous le gardons seulement si cet endroit a ses propres règles d’âge, et il ne nous sert à rien d’autre.

Parfois, nous ne pouvons pas savoir dans quelle province ou quel État tu te trouves. Les âges les plus stricts de ce pays s’appliquent alors :

- au Canada, un parent ou responsable légal doit donner son accord si tu as moins de 14 ans ;
- aux États-Unis, tu ne peux pas t’inscrire si tu as moins de 14 ans. Un parent ou responsable légal doit donner son accord si tu as moins de 18 ans.

Si nous nous sommes trompés, écris-nous et nous le corrigerons. Base légale : notre intérêt légitime à respecter les lois sur l’âge de l’endroit où tu habites et à protéger les mineurs.

Te répondre. Nous répondons aux demandes d’assistance et aux demandes sur les données. Base légale pour l’assistance : le contrat entre nous (RGPD, art. 6, par. 1, point b)). Base légale pour les demandes sur les données : notre obligation légale de répondre aux demandes sur tes données.

Badges Enseignement et diplômes. Vérifier que tu enseignes, et imprimer des diplômes avec ton nom de plume ou ton nom d’utilisateur. Base légale : ton consentement pour le badge Enseignement ; le contrat avec toi pour les diplômes (RGPD, art. 6, par. 1, point b)).

Garder les messages de forum après la suppression d’un compte. Pour que les conversations gardent leur sens, les messages restent sous « Compte supprimé ». Base légale : notre intérêt légitime à ce que les discussions restent lisibles. Tu peux nous demander d’en retirer les informations personnelles.

Garder des traces en cas de litige. Garder les signalements et les décisions pendant une durée limitée après leur clôture. Base légale : notre intérêt légitime à pouvoir montrer ce qui s’est passé si une décision est contestée.

Compter ce qui marche. Nous comptons ces choses en totaux, sans cookies et sans pister personne :

- les œuvres, les chapitres et les commentaires publiés ;
- les lectures et les chapitres terminés ;
- les inscriptions, les membres actifs et les personnes qui reviennent lire ;
- les personnes qui ajoutent des mots à leurs chapitres, et combien de mots elles ajoutent ensemble ;
- les minutes passées dans l’appli et à lire.

Pour compter les membres actifs, nous gardons une date par membre : le dernier jour où tu as utilisé l’appli. Chaque nouveau jour remplace le précédent, donc cette date ne devient jamais une liste de jours ou de pages. Nous supprimons la date 35 jours après ta dernière visite.

Pour compter les personnes qui écrivent et les mots, nous utilisons les jours d’écriture de tous les membres. Nous gardons seulement les totaux, et les totaux ne montrent jamais qui a écrit. Nous pouvons montrer les totaux d’un mois sur nos pages, mais seulement si au moins cinq membres ont écrit ce mois-là.

Nous comptons aussi combien de membres a chaque pays. Nous pouvons montrer ce total sur nos pages, seulement pour les pays qui ont au moins cinq membres. Le total comprend des membres de tous les âges et ne montre jamais le nom ni l’âge de personne.

Base légale : notre intérêt légitime à savoir comment va {{productName}} et à le montrer.

Supprimer les comptes que personne n’utilise. Pour cela, nous gardons une deuxième date, séparée de la précédente : le jour de ta dernière connexion ou de ta dernière utilisation de l’appli. Chaque nouveau jour remplace le précédent. Nous gardons cette date aussi longtemps que tu as un compte. Tant que personne n’utilise un compte, voici ce qui se passe :

- nous envoyons un rappel par e-mail une fois par an, et tous les 3 mois pendant la cinquième année ;
- après 5 ans, nous t’écrivons que le compte ferme dans 30 jours ;
- le jour de la fermeture, nous envoyons par e-mail un lien pour télécharger une copie de tes données. Le lien marche pendant 14 jours à partir de ce jour-là, et il faut te connecter pour l’utiliser ;
- ensuite, nous supprimons le compte et tout ce qu’il contient, de la même façon que quand tu le supprimes toi-même.

Pour garder le compte, connecte-toi et utilise le site à n’importe quel moment avant cela. Télécharger la copie ne suffit pas à le garder. Base légale : nous gardons les données personnelles seulement tant qu’elles sont nécessaires (RGPD, art. 5, par. 1, point e)).

L’archive des histoires. Quand nous supprimons un compte inutilisé, nous gardons ses histoires, ses chapitres et son Story Atlas (pas les images) dans une archive privée pendant 5 ans de plus. Nous le faisons pour que la personne qui les a écrits puisse les récupérer. Personne ne lit l’archive, pas même notre équipe. Rien n’est archivé quand tu supprimes toi-même ton compte.

Avec les histoires, nous gardons ce qui nous permet de reconnaître la personne qui les a écrites : l’année de naissance, le nom de plume et le nom d’utilisateur. Nous gardons aussi une forme rendue illisible de l’adresse e-mail (un hash), jamais l’adresse elle-même.

Pour récupérer les histoires, ouvre un nouveau compte avec la même adresse e-mail et confirme-la. Donne ensuite l’année de naissance, plus le nom de plume, le nom d’utilisateur ou le titre d’une histoire. Trois essais faux bloquent le formulaire pendant un jour.

Nous supprimons l’archive après 5 ans. Nous la supprimons plus tôt si les histoires sont récupérées, si tu nous le demandes ou si {{productName}} ferme. Base légale pour l’archive : notre intérêt légitime, et celui de la personne qui a écrit, à ne pas perdre son œuvre (RGPD, art. 6, par. 1, point f)). Tu peux t’y opposer à tout moment.

Suggestions tirées de tes lectures. Quand tu termines une histoire, elle peut compter pour « Histoires similaires ». Cette liste montre des histoires qu’au moins 5 mêmes personnes ont terminées. Elle utilise des totaux sans noms. La page Lire montre aussi « Parce que tu as lu », à partir des histoires que tu as terminées. C’est activé pour les adultes et désactivé pour toute personne de moins de 18 ans. Tu peux le désactiver ou l’activer dans Paramètres › Confidentialité. Base légale : notre intérêt légitime. Pour les membres de moins de 18 ans, l’activer est leur propre choix.

Ton fuseau horaire et tes jours de lecture. Ton fuseau horaire nous sert pour les heures calmes, les rappels, les heures dans tes e-mails et ton graphique de lecture. Il ne nous sert à rien d’autre. Si nous ne le connaissons pas, nous utilisons le fuseau horaire principal de ton pays. Si tu nous demandes de compter tes jours de lecture, avec ou sans série de jours, nous gardons aussi les minutes que tu lis chaque jour, ton objectif quotidien et l’heure de ton rappel. Aucun autre membre ne peut les voir. Base légale : le contrat avec toi. Pour les heures calmes qui protègent les membres de moins de 18 ans, c’est notre intérêt légitime à les laisser se reposer la nuit.

Tes jours d’écriture. Nous te montrons les jours où tu as écrit et où tu en es dans ton mois d’écriture. Base légale : le contrat avec toi.

En train d’écrire. Ton avatar peut apparaître dans la rangée des personnes en train d’écrire sur la page d’accueil si :

- tu as 18 ans ou plus ;
- ton profil est ouvert à tout le monde ;
- tu as enregistré ou publié un chapitre dans les 7 derniers jours.

Chaque visage mène à un profil. La rangée ne montre jamais ce que quelqu’un écrit, et le nombre à côté est un total. Quand personne n’a écrit, la rangée ne s’affiche pas. Les personnes que tu as bloquées ne t’y voient jamais. Nous n’y montrons jamais une personne de moins de 18 ans.

C’est activé pour les adultes. Tu peux le désactiver à tout moment dans Paramètres › Confidentialité (« Me montrer dans En train d’écrire »). Nous n’enregistrons rien de nouveau pour cela, à part ce choix. Base légale : notre intérêt légitime à montrer que de vraies personnes écrivent ici. Tu peux t’y opposer en le désactivant.

Clés d’accès. Une clé d’accès te permet de te connecter avec ton empreinte digitale, ton visage ou le verrouillage de ton écran à la place d’un mot de passe. Si tu en ajoutes une, nous gardons seulement sa clé publique et un nom pour elle. La clé publique est un code qui nous permet de vérifier que c’est bien toi, et elle ne peut pas servir à se connecter. Le nom te permet de distinguer tes clés d’accès. Ton empreinte digitale, ton visage ou le verrouillage de ton écran ne quittent jamais ton appareil.

Liens et codes de connexion. Si tu te connectes avec un lien ou un code, nous l’envoyons par e-mail à l’adresse de ton compte, avec Brevo. Il marche une seule fois et expire au bout d’une heure.

Quand nous nous appuyons sur l’intérêt légitime, tu peux t’y opposer, comme l’explique « Tes droits ».

Retirer ton consentement. Nous nous appuyons sur ton consentement seulement pour des options en plus. Tu peux le retirer à tout moment en écrivant à {{privacyEmail}} ou par Nous contacter. Ce que nous avons fait avant que tu le retires reste légal. Pour que nous n’utilisions plus tes données pour faire marcher ton compte, supprime ton compte.

En dessous de l’âge du consentement numérique de ton pays. L’endroit où tu habites fixe l’âge à partir duquel tu peux accepter toi-même l’utilisation de tes données. C’est 16 ans en Roumanie. « Les âges par pays » donne les autres pays. En dessous de cet âge, un parent ou responsable légal doit aussi donner son accord. Nous lui envoyons un lien par e-mail. Tant qu’il n’y a pas d’accord, tu peux seulement lire. Un parent ou responsable légal peut retirer son consentement à tout moment. Tu peux alors seulement lire, et nous vous disons à tous les deux ce qui se passe ensuite.

Protections pour les moins de 18 ans. Si tu as moins de 18 ans, tes paramètres commencent par les choix les plus privés. Un adulte ne peut jamais envoyer de message à une personne de moins de 16 ans. Si tu as 16 ou 17 ans, les messages d’adultes sont désactivés sauf si tu les actives, et personne d’autre ne peut le faire. Rien sur {{productName}} ne dit à un adulte quel âge tu as. Tu ne reçois aucun e-mail publicitaire, et des heures calmes s’appliquent aux notifications.

Décisions automatiques. Nous ne laissons jamais un ordinateur prendre seul à ton sujet une décision qui a des effets juridiques ou d’une gravité similaire. Certaines choses sont en partie automatiques, et une personne est toujours disponible :

- La vérification de l’âge. L’estimation par selfie de Didit décide dans quel groupe d’âge tu es. Si le résultat est faux, tu peux demander à une personne de notre équipe de vérifier ton âge. Elle peut te demander un justificatif d’âge.

Ce que nous ne faisons jamais. Nous ne vendons pas tes données. Nous ne nous en servons pas pour choisir des publicités, pour personne. Seul « Parce que tu as lu » te fait des suggestions à partir des histoires que tu as terminées. « Histoires similaires » utilise seulement des totaux sans noms. Un seul réglage empêche les deux d’utiliser les histoires que tu termines (voir « Suggestions tirées de tes lectures »).

## 4. Qui d’autre les voit

**En bref**

- Didit, pour la vérification de l’âge.
- Les entreprises qui hébergent {{productName}} et envoient nos e-mails, chacune avec un contrat avec nous. La plupart sont dans l’UE.
- Nous n’utilisons pas tes données pour choisir des publicités.

**Texte complet**

Les autres personnes sur {{productName}}. Le public que tes paramètres et tes classifications permettent voit ce que tu publies, sous ton nom de plume ou ton nom d’utilisateur. Les personnes à qui tu écris voient tes messages. Les membres d’un espace ou d’une classe voient ce que tu publies dans cet espace, et la personne qui enseigne voit ce que tu partages avec la classe. Si tu es adulte et que tu ne l’as pas désactivé, les visiteurs peuvent voir que tu es en train d’écrire (section 3). Ils ne voient jamais ce que tu écris.

Quand tu écris, tu vois ton public seulement en totaux. En dessous de cinq personnes, tu vois « moins de 5 ». Personne d’autre ne voit ton adresse e-mail, ton âge, ta date de naissance ni le résultat de ta vérification de l’âge.

Moteurs de recherche et outils d’IA. Les moteurs de recherche et les outils d’IA, comme la recherche par IA, peuvent ouvrir deux choses, pour qu’on puisse les trouver :

- les pages de présentation des histoires publiées (titre, nom de plume, résumé et tags) ;
- les profils des membres de 18 ans et plus.

Ces entreprises conservent et utilisent ce qu’elles lisent selon leurs propres règles. Elles ne peuvent pas ouvrir le texte de tes chapitres, les profils des membres de moins de 18 ans, tes messages ni tes listes de lecture. Nous ne donnons jamais tes textes à qui que ce soit pour entraîner une IA. Base légale : notre intérêt légitime à aider le public à trouver des histoires et des auteurs (RGPD, art. 6, par. 1, point f)).

Notre équipe. Seules les personnes de notre équipe qui ont besoin de tes données pour leur travail peuvent les voir. Nous l’enregistrons quand elles ouvrent quelque chose de sensible, comme ton adresse e-mail complète, un message signalé, une image en attente ou ton justificatif d’âge. Elles lisent des messages privés seulement quand ces messages font partie d’un signalement ou que la loi l’exige. Quand une personne vérifie ton âge, elle voit ta date de naissance et tout justificatif d’âge que tu envoies. Personne d’autre dans notre équipe ne les voit.

Les entreprises qui travaillent pour nous. Ces entreprises traitent des données selon nos instructions, avec un contrat qui les protège (un accord sur le traitement des données). Seul Didit utilise aussi certaines données pour son propre but, et son paragraphe ci-dessous dit lequel :

- Didit (vérification de l’âge). Notre contrat est avec Didit Identity, Inc., une société aux États-Unis. La vérification elle-même se fait dans l’UE (Irlande) et y est conservée. Didit traite le selfie pour vérifier ton âge et garde seulement ce que notre contrat avec cette société permet. Didit utilise aussi certaines données des vérifications pour empêcher la fraude, sous une forme qui cache qui tu es. Pour cette utilisation, c’est Didit qui est responsable, pas nous.
- Supabase (notre base de données, la connexion et le stockage des fichiers), dans l’UE (Irlande).
- Cloudflare (hébergement du site, avec Cloudflare Pages), une société américaine couverte par le cadre de protection des données UE-États-Unis.
- Brevo (envoi de nos e-mails), dans l’UE.
- Google Workspace (notre boîte de réception). Google reçoit les e-mails que tu nous envoies. Il est couvert par le cadre de protection des données UE-États-Unis.

- Cloudflare Workers AI (recherche intelligente). Quand tu fais une recherche, Cloudflare transforme tes mots en nombres. Il fait la même chose avec les titres, les résumés et les tags publics des histoires. Cela nous permet de trouver des histoires qui veulent dire la même chose, même quand les mots sont différents ou mal écrits. Cloudflare le fait seulement pour nous, ne garde rien et n’entraîne jamais d’IA avec. Pour la recherche, nous n’envoyons jamais le texte des chapitres, les messages privés ni quoi que ce soit sur toi. Cloudflare est couvert par le cadre de protection des données UE-États-Unis.
- Cloudflare Workers AI (traduction des signalements). Quand notre équipe de modération ne sait pas lire la langue d’un signalement, elle peut faire traduire le texte par une machine. Cloudflare reçoit le texte signalé, les notes des personnes qui l’ont signalé et la réclamation, s’il y en a une. Si un message privé est signalé, Cloudflare reçoit aussi jusqu’à cinq messages qui le précèdent. Nous n’ajoutons pas de noms d’utilisateur, mais le texte peut contenir des noms que des personnes ont écrits. Cloudflare le fait seulement pour nous et n’entraîne jamais d’IA avec. Cloudflare ne garde pas le texte, sauf si la loi ou ses propres conditions l’exigent. C’est toujours une personne qui prend la décision. Cloudflare est couvert par le cadre de protection des données UE-États-Unis.

Les services que tu choisis d’utiliser. Quand tu te connectes avec Google, Microsoft ou Discord, cette société reçoit des données selon ses propres règles de confidentialité. Rien ne se charge depuis ces services avant que tu appuies sur leur bouton.

Écoles. Si tu fais partie d’un espace de classe, l’école reçoit les informations que la personne qui enseigne traite pour la classe, comme les notes et les retours.

Ton parent ou responsable légal. Si tu n’as pas l’âge du consentement numérique de ton pays, cette personne reçoit la demande de consentement et peut demander tes données en ton nom.

Autorités. Nous transmettons des données aux autorités seulement quand la loi l’exige, ou quand la vie ou la sécurité de quelqu’un est en danger. Ce peut être la police, le parquet, les tribunaux, la PTS (appelée Digitaliseringsmyndigheten à partir du 1er janvier 2027), IMY ou d’autres.

Conseillers. Nos avocats et nos comptables, quand ils en ont besoin pour nous conseiller, avec une obligation de confidentialité.

Données en dehors de l’UE. La plupart de tes données restent dans l’UE. Cloudflare est couvert par le cadre de protection des données UE-États-Unis, un ensemble de règles de protection des données auquel des sociétés américaines adhèrent. Nous envoyons des données en dehors de l’UE dans deux cas seulement :

- la Commission européenne a décidé que le pays protège correctement les données ;
- la société a signé les clauses contractuelles types de la Commission, qui sont des règles fixes pour protéger les données.

Tu peux nous demander une copie de ces garanties à {{privacyEmail}}.

Vérifications de l’âge en dehors de l’UE. Didit est une société aux États-Unis, mais elle fait la vérification de l’âge dans l’UE (Irlande). Quelques fournisseurs de Didit, par exemple pour les e-mails et les rapports d’erreur, sont aux États-Unis. Quand ils traitent des données personnelles, Didit utilise le cadre de protection des données UE-États-Unis ou les clauses contractuelles types de la Commission.

Publicité. Nous n’utilisons pas tes données pour choisir des publicités, pour personne.

## 5. Combien de temps nous les gardons

**En bref**

- Chaque type de données a sa propre durée, indiquée plus bas. Les signalements sont gardés pendant 3 ans après leur clôture.
- Quand tu supprimes ton compte, nous supprimons tes données et tes histoires, sauf ce que la loi nous oblige à garder et les données liées à la sécurité des personnes indiquées plus bas. Tes messages de forum restent, sous « Compte supprimé ».
- Si personne n’utilise un compte pendant 5 ans, nous t’écrivons par e-mail et le fermons 30 jours plus tard. Nous le supprimons de la même façon 14 jours après. Ses histoires restent dans une archive privée pendant 5 ans de plus.

**Texte complet**

Nous gardons les données seulement tant que nous en avons besoin. Ensuite, nos systèmes les suppriment automatiquement.

Ton compte

- Données du compte et du profil : aussi longtemps que tu as un compte. Quand tu supprimes ton compte, nous le désactivons tout de suite et le supprimons définitivement après 14 jours, sauf si tu changes d’avis.
- Le contenu et le profil d’un compte fermé par une exclusion : 12 mois après le début de l’exclusion (30 jours dans les deux cas ci-dessous), ou dans le mois si tu nous demandes de les supprimer. Tant qu’une réclamation, une affaire ou l’injonction d’une autorité est en cours, nous attendons pour les éléments concernés. Si l’exclusion a commencé avant cette version de la politique, les 12 mois commencent le jour où cette version est mise en ligne.
- L’exclusion, le dossier qui la concerne et l’adresse e-mail rendue illisible : 3 ans après le début de l’exclusion, ou après notre décision sur ta réclamation si elle est plus récente. Si nous avons confirmé une image sexuelle d’un enfant, 5 ans. Si nous avons fermé le compte seulement parce que tu n’as pas envoyé de justificatif d’âge, 12 mois. Ensuite, nous les supprimons.
- L’enregistrement du fait que tu as accepté les Conditions d’utilisation et cette politique, avec la version et la date : nous le gardons après la suppression de ton compte, comme preuve. Nous le supprimons quand plus personne ne peut engager d’action en justice à ce sujet.
- Ton identifiant d’utilisateur n’est jamais donné à quelqu’un d’autre, même après la suppression de ton compte.
- Les inscriptions qui ne vont jamais au bout : si tu ne confirmes pas ton e-mail, nous te le rappelons après 7 jours. Après 30 jours, nous supprimons le compte et tout ce qu’il contient.
- Dans un pays où la loi demande la vérification de l’âge, nous supprimons le compte et tout ce qu’il contient si aucune vérification n’est réussie dans les 14 jours et que tu n’as pas envoyé de justificatif d’âge. Si tu as écrit quelque chose sur {{productName}}, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Dans les autres pays, si nous demandons un justificatif d’âge parce que nous pensons que ta date de naissance est fausse et que tu ne l’envoies pas dans les 14 jours, nous fermons le compte. Nous le supprimons, avec l’exclusion et l’adresse e-mail rendue illisible, après 12 mois. Nous supprimons aussi le compte et tout ce qu’il contient si un parent ou responsable légal ne donne pas son accord dans les 14 jours. Ici aussi, si tu as écrit quelque chose, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Si un parent ou responsable légal dit non, nous le supprimons tout de suite.
- Pour un compte que nous avons fermé, nous supprimons le contenu et le profil après 30 jours dans deux cas. Soit nous avons de bonnes raisons de penser que tu n’as pas l’âge de t’inscrire dans ton pays, soit un parent ou responsable légal doit donner son accord et ne l’a pas fait. Nous t’envoyons d’abord la copie. Cela ne concerne pas les nouveaux comptes qui attendent la réponse d’un parent ou responsable légal : pour eux, ce sont les 14 jours ci-dessus qui s’appliquent.
- Les 14 jours de la vérification de l’âge commencent à ton inscription. Ils recommencent si tu déménages dans un pays où la loi demande la vérification, ou quand nous te demandons un justificatif d’âge. Si un parent ou responsable légal envoie le justificatif, nous attendons que son lien expire.
- Si tu n’as pas l’âge de t’inscrire dans ton pays, nous ne gardons rien de ce que tu as écrit dans le formulaire.

Vérification de l’âge

- Ton résultat, sa méthode et sa date : aussi longtemps que tu as un compte.
- Le lien temporaire entre ton compte et ta session Didit : supprimé dès que le résultat arrive.
- Chez Didit : nous supprimons la vérification, avec sa photo, dès que nous avons le résultat. Didit supprime ce qui reste après 30 jours au plus tard.

Consentement d’un parent ou responsable légal

- L’enregistrement du consentement : aussi longtemps que le compte existe. Il dit qui a donné son accord, quand, à quelle adresse e-mail la demande est partie et quelle version de cette politique a été montrée.

Ce que tu crées

- Histoires, chapitres, commentaires et images : jusqu’à ce que tu les supprimes, ou jusqu’à la suppression de ton compte. Les éléments supprimés sont retirés de nos systèmes dans les 30 jours. La copie d’un texte signalé peut rester plus longtemps (voir « Sécurité des personnes » plus bas).
- Messages de forum : ils restent après la suppression de ton compte, sous « Compte supprimé », jusqu’à ce que la modération ou l’espace les retire.
- Points dans une classe, et la note des chapitres que tu y as ouverts : supprimés 30 jours après l’archivage de la classe, ou quand tu quittes la classe.
- Messages privés : supprimés quand les deux personnes ont supprimé la conversation.
- Copies dans les sauvegardes : écrasées dans les 30 jours.

Sécurité des personnes

- Signalements, avec le nom et l’e-mail de la personne qui a signalé : 3 ans après la clôture du signalement, puis supprimés.
- Décisions de modération, exposés des motifs et réclamations : 3 ans après la clôture du dossier, puis supprimés.
- La copie d’un texte signalé, tel qu’il était quand quelqu’un l’a signalé ou quand le dossier a été ouvert : si nous avons pris une mesure, 3 ans après la clôture du dossier. Si nous n’avons pris aucune mesure, 6 mois après la clôture du dossier, ou jusqu’à notre décision sur une réclamation si elle intervient plus tard. Ensuite, nous la supprimons. Nous gardons la copie même si tu modifies ou supprimes le texte ou ton compte. Les messages privés signalés, les exclusions, les affaires de protection de l’enfance et le contenu terroriste ont leurs propres durées dans cette liste.
- Messages privés signalés, avec jusqu’à 20 messages avant chacun : 3 ans après notre décision, puis supprimés.
- Contenu retiré après une injonction de retrait de contenu terroriste : gardé pendant 6 mois, comme la loi l’exige, sauf si une autorité demande plus longtemps.
- Contenu concerné par une affaire en justice en cours : gardé jusqu’à la fin de l’affaire.
- Preuves gardées pour la police dans une affaire de protection de l’enfance : aussi longtemps que la police ou un tribunal en a besoin pour l’affaire. Nous les supprimons ensuite.
- Notes que notre équipe laisse sur ton compte : 3 ans à partir de la date de chaque note. Nous gardons le journal de ce que notre équipe a fait pendant la même durée.
- Une image soupçonnée d’être une image sexuelle d’un enfant : nous supprimons l’image elle-même immédiatement et ne la gardons jamais. Nous gardons les preuves pendant 5 ans. Les preuves sont le dossier, le compte, et les dates où l’image a été téléversée et trouvée. Elles comprennent aussi l’empreinte du fichier (un hash SHA-256, un code calculé à partir du fichier) et une courte description écrite par la modération pour la police. Nous les gardons plus longtemps seulement si la police les demande dans ce délai. Les adresses IP ont leur propre durée, sous « Sécurité technique » plus bas. Si nous découvrons plus tard que l’image ne montrait pas cela, nous supprimons les preuves immédiatement, avec les adresses IP. Nous les gardons seulement si la police les a demandées. Si nous avons déjà prévenu la police, nous lui disons aussi que notre décision était erronée.

Sécurité technique

- L’enregistrement des demandes de l’appli : 30 jours.
- L’adresse IP complète que Supabase garde pour une connexion : jusqu’à ce que tu te déconnectes sur cet appareil. Une image soupçonnée d’être une image sexuelle d’un enfant est l’exception (voir ci-dessous).
- Adresses IP rendues illisibles : supprimées après 30 jours. Une image soupçonnée d’être une image sexuelle d’un enfant est l’exception (voir ci-dessous).
- Adresses IP gardées pour la police, quand notre équipe confirme une image soupçonnée d’être une image sexuelle d’un enfant : nous gardons ces adresses IP, complètes et rendues illisibles, pendant 12 mois. Nous les gardons plus longtemps seulement si la police les demande dans ce délai. Seules les personnes de notre équipe qui s’occupent de la protection des enfants peuvent les voir.
- La liste des appareils où ta session est ouverte : un appareil y reste jusqu’à ce que tu t’y déconnectes ou que tu te déconnectes partout. La liste disparaît quand tu supprimes ton compte.

Demandes et assistance

- Tes fichiers de données à télécharger : supprimés 7 jours après qu’ils sont prêts.
- Enregistrements des demandes sur les données : 3 ans après la clôture de la demande. Ils disent ce qui a été demandé, quand, comment nous avons vérifié qui demandait, et ce que nous avons envoyé. Ils ne contiennent pas les fichiers.
- Demandes d’assistance : 2 ans après la clôture de la demande.

Options en plus

- Preuve pour le badge Enseignement : supprimée dès que nous l’avons vérifiée. Nous gardons seulement la façon dont tu l’as demandé, notre décision, la date et la personne qui a décidé.
- Justificatif d’âge : supprimé dès que nous avons décidé, dans les 30 jours au plus tard. Nous gardons seulement le résultat, la date et la personne qui a décidé. Si un parent ou responsable légal a aidé, nous supprimons son adresse e-mail et le lien dans les 30 jours après l’utilisation ou l’expiration du lien.
- Ton fuseau horaire : seulement le dernier, jusqu’à la suppression de ton compte.
- Tes jours de lecture : les minutes de chaque jour sont supprimées après 14 jours. Si tu désactives le compte des jours, nous supprimons tout de suite les minutes, l’objectif et l’heure du rappel.
- Tes jours d’écriture : 400 jours. Si ton compte est supprimé avant, nous les supprimons avec lui.
- Diplômes : supprimés quand ton compte est supprimé. Le code du diplôme affiche alors « n’est plus disponible ».

Ce que la loi nous oblige à garder

- Factures et documents comptables, si des sponsors ou des écoles nous paient : 7 ans après la fin de l’année à laquelle ils se rapportent. La loi suédoise sur la comptabilité l’exige.

## 6. Tes droits

**En bref**

- Vois tes données et télécharges-en une copie complète depuis les Paramètres. Tu peux l’ouvrir dans d’autres applis. Tu reçois aussi tes histoires en fichiers Word.
- Corrige-les, supprime-les ou oppose-toi à la façon dont nous les utilisons.
- Introduis une réclamation auprès d’IMY, l’autorité suédoise de protection des données, ou auprès de celle du pays où tu habites.

**Texte complet**

Tu as ces droits sur tes données. Les exercer est gratuit.

- Voir tes données et en avoir une copie. Dans les Paramètres, tu peux télécharger tout ce que tu as mis sur {{productName}}, plus les données de ton compte et ton identifiant d’utilisateur. D’autres applis peuvent lire le fichier. Tu peux aussi télécharger tes histoires en fichiers Word, une par une ou toutes à la fois.
- Emporter tes données ailleurs. Le même téléchargement te donne tes données sous une forme que tu peux transférer vers un autre service.
- Les corriger. Tu peux changer la plupart des choses toi-même dans les Paramètres. Pour tout le reste, demande-nous.
- Les supprimer. Tu peux supprimer ton compte et ses données depuis les Paramètres, sur n’importe quel appareil ou sur le site. Tu peux aussi supprimer une histoire, un commentaire ou un message à tout moment.
- Limiter la façon dont nous les utilisons, par exemple pendant que nous examinons une réclamation que tu as faite.
- T’opposer à la façon dont nous les utilisons, quand nous nous appuyons sur notre intérêt légitime. Nous arrêterons, sauf si nous avons des raisons impérieuses que la loi accepte.
- Retirer ton consentement à tout moment. Voir « Pourquoi nous les utilisons ».
- Demander qu’une personne réexamine toute décision prise avec un outil automatique.

Comment demander. Utilise les Paramètres, Nous contacter ou {{privacyEmail}}. Nous répondons dans un délai d’un mois. Si une demande est compliquée, il peut nous falloir jusqu’à deux mois de plus. Nous te le dirons au cours du premier mois.

Si tu demandes depuis l’extérieur de ton compte, nous vérifions d’abord que tu es bien la personne que tu dis être. Nous envoyons un lien à l’adresse e-mail de ton compte ou nous te demandons de te connecter. Nous n’envoyons jamais tes données à une autre adresse.

Si tu n’as pas l’âge du consentement numérique de ton pays. Tu peux télécharger tes propres données depuis ton propre compte. Un parent ou responsable légal peut aussi le demander en ton nom ; nous vérifions d’abord son identité avec l’enregistrement du consentement.

Réclamations. Si tu penses que nous avons fait une erreur, dis-le-nous d’abord si tu le peux. Tu peux toujours introduire une réclamation auprès d’Integritetsskyddsmyndigheten (IMY), l’autorité suédoise de protection des données (imy.se). Tu peux aussi introduire une réclamation auprès de l’autorité du pays où tu habites ou travailles, par exemple l’ANSPDCP en Roumanie (dataprotection.ro).

## 7. Cookies et stockage

**En bref**

- Pas de cookies de pistage.
- Nous conservons sur ton appareil seulement ce dont l’appli a besoin pour marcher, par exemple pour que ta session reste ouverte. C’est pourquoi il n’y a pas de bandeau de cookies.

**Texte complet**

Nous n’utilisons pas de cookies de pistage, et nous ne laissons personne d’autre te pister à travers {{productName}}.

Ce que nous conservons sur ton appareil. Seulement ce dont {{productName}} a besoin pour marcher, parce que tu as demandé à l’utiliser. Rien de tout cela n’est un cookie. Ta connexion et les réponses que tu donnes avant d’ouvrir certaines histoires partent vers nos serveurs avec chaque demande, pour que nous sachions quoi te montrer. Le reste demeure sur ton appareil jusqu’à ce que tu l’envoies, ou jusqu’à ce que nous l’enregistrions sur ton compte :

- auth-session : garde ta session ouverte. Jusqu’à ce que tu te déconnectes.
- interface-language : la langue que tu as choisie. Jusqu’à ce que tu la changes.
- theme-preference, theme-look-choice et theme-shown-look : le mode clair ou nuit et l’apparence que tu as choisie, pour que la page s’ouvre ainsi. Jusqu’à ce que tu les changes.
- high-contrast et less-motion : tes choix d’affichage. Jusqu’à ce que tu les changes.
- tmc-reading-settings : tes réglages de lecture, comme la taille et la police du texte. Jusqu’à ce que tu les changes.
- story-reading-language : l’édition que tu as choisie pour une histoire, dans une langue donnée. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- remembered-… (un élément pour chaque type d’endroit) : où tu en étais dans une histoire ou son Story Atlas, pour qu’elle s’y rouvre. Nous gardons au plus 200 endroits de chaque type. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- recent-searches : tes dernières recherches, montrées à toi seulement. Jusqu’à ce que tu les effaces.
- story-list-sort : la façon dont tu as trié une liste d’histoires. Supprimé quand tu fermes l’onglet.
- path-after-sign-up : la page où te ramener après ton inscription. Supprimé une fois que tu y es.
- visitor-said-adult : le fait que tu as dit avoir 18 ans ou plus avant d’ouvrir une histoire 18+ sans connexion à un compte. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- forum-thread-draft:… et writing-drafts : une discussion de forum ou un chapitre que tu n’as pas fini d’envoyer. Rien n’est perdu si la connexion se coupe. Supprimé dès que nous l’avons reçu.
- tmc-atlas-visits, atlas-storyline-view et atlas-tree-swipe-seen : les conseils du Story Atlas que tu as vus et la vue que tu as choisie. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- website-content:… : la dernière copie d’une page du site que tu as ouverte, montrée si la page ne se charge pas. Jusqu’à ce qu’une copie plus récente la remplace.
- reader-counted-chapters, forum-counted-threads et tmc-atlas-visit-counted : le fait que cette visite a déjà compté un chapitre, une discussion ou une visite du Story Atlas. Ainsi, nous ne comptons rien deux fois. Supprimé quand tu fermes l’onglet.
- closed-notices : les avis que tu as fermés en haut de la page. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- offer-banner-hidden : l’offre que tu as fermée en haut de la page. Jusqu’à ce que tu effaces le stockage de ton navigateur.
- joinPrompt.visit et joinPrompt.notNow : si nous t’avons déjà proposé de t’inscrire, et le fait que tu as répondu « Pas maintenant ». Ainsi, nous ne te le demandons pas trop souvent. Le premier est supprimé quand tu fermes l’onglet. Le second reste jusqu’à ce que tu effaces le stockage de ton navigateur.
- kept-sketch : ce que tu as écrit dans le petit éditeur de la page d’accueil, pour en faire un brouillon dans ton nouveau compte. Supprimé à ton inscription. Nous ne l’utilisons plus après 30 jours.
- reading-place-before-sign-in : où tu en étais dans une histoire avant de te connecter, pour qu’elle arrive dans ta bibliothèque. Supprimé dès que tu te connectes. Nous ne l’utilisons plus après un jour.
- social-sign-up-answers : tes réponses d’inscription, y compris ta date de naissance, pendant que tu es chez Google, Microsoft ou Discord. Supprimé quand tu reviens ou que tu fermes l’onglet.
- visitor-said-mature et visitor-said-historical : le fait que tu as accepté d’ouvrir une histoire au contenu pour adultes ou un document historique sans connexion à un compte. Supprimé quand tu fermes l’onglet.
- finish-account-shown-… : le fait que nous t’avons montré la page pour terminer ton compte pendant cette visite. Supprimé quand tu fermes l’onglet.
- recipe-ticks:… et cook-view:… : les ingrédients que tu as cochés dans une recette et l’étape où tu en es. Les coches restent jusqu’à ce que tu les effaces. Nous oublions l’étape après 12 heures.
- canva-trip : l’histoire dont tu crées la couverture, pendant que tu es sur Canva. Supprimé quand tu fermes l’onglet.
- staleBuildReloadAt : quand la page s’est rechargée pour la dernière fois afin de recevoir une version plus récente de {{productName}}. Supprimé quand tu fermes l’onglet.
- staff-… : la façon dont notre équipe a organisé ses propres pages. Seule notre équipe en a.

Ce que nous ne conservons pas. Pas de cookies publicitaires, pas de cookies d’analyse et rien qui te suive sur d’autres sites. Nos comptages de visites se font sans cookies.

Comme tout ce que nous conservons est nécessaire pour que {{productName}} marche, la loi ne nous oblige pas à demander d’abord. C’est pourquoi il n’y a pas de bandeau de cookies.

Chaque nouveau script ou élément conservé est vérifié avant sa mise en ligne, pour que cette liste reste vraie.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'es', $legal_text$Política de privacidad$legal_text$,
  $legal_text$## En resumen

- Recopilamos lo menos posible: tu correo electrónico, tu nombre de usuario, tu fecha de nacimiento y lo que decides publicar.
- Lo usamos para llevar tu cuenta, proteger a las personas y cumplir la ley. Nunca lo usamos para elegir anuncios y no te rastreamos.
- Si no llegas a la edad que tu país fija para dar el consentimiento (16 años en Rumania), tu madre, padre o tutor legal también tiene que estar de acuerdo.
- Nos ayudan unas pocas empresas, la mayoría en la UE. Aquí se nombra cada una.
- Puedes ver, descargar, corregir y eliminar tus datos. También puedes reclamar ante IMY, la autoridad sueca de protección de datos, o ante la del lugar donde vives.

## 1. Quién cuida de tus datos

**En resumen**

- {{operatorName}}, el fundador que lleva {{productName}}, es responsable de tus datos.
- Preguntas sobre tus datos: {{privacyEmail}}.

**Texto completo**

{{productName}} lo lleva su fundador, {{operatorName}}, como particular. Si más adelante una empresa se hace cargo, te lo diremos antes de que lo haga. Nuestra dirección postal está en la página de contacto. Somos el “responsable del tratamiento” de tus datos personales. Eso significa que decidimos cómo y por qué se usan, y que tenemos la responsabilidad de cuidarlos.

Cómo contactarnos sobre tus datos: {{privacyEmail}}, o Contáctanos en Configuración. Puedes escribir en rumano o en inglés.

Por nuestro tamaño, no estamos obligados a nombrar un delegado de protección de datos. Las preguntas sobre tus datos van a {{privacyEmail}}.

Espacios de clase. En un espacio de clase, la escuela es responsable de la información que aporta el docente, como el material de clase, las calificaciones y los comentarios. Los estudiantes son dueños de su trabajo, y nosotros somos responsables de todo lo demás en {{productName}}.

Esta política puede cambiar. Si hacemos un cambio importante, te lo decimos en {{productName}} antes de que se aplique. Guardamos todas las versiones anteriores con su fecha. Si quieres leer una, pídenosla.

## 2. Qué recopilamos

**En resumen**

- Tu correo electrónico, tu contraseña, tu fecha de nacimiento, tu nombre de usuario y tu seudónimo, si agregas uno. Guardamos tu contraseña en una forma que nadie puede leer.
- Lo que escribes, comentas y envías en mensajes, y las imágenes que subes.
- En el Reino Unido, Australia y Brasil, el resultado de tu verificación de edad con Didit: superada o no. Nunca la foto.
- Tu país, que tomamos de tu conexión cuando creas tu cuenta. Si te registraste hasta el 12 de diciembre de 2026, puede que lo eligieras tú, con tu provincia o estado. La sección 3 dice para qué lo usamos.
- Solo en Canadá y Estados Unidos: tu provincia o estado, si tiene sus propias reglas de edad. Lo tomamos de tu conexión cuando creas tu cuenta.

**Texto completo**

Recopilamos lo menos posible. Aquí está todo.

Lo que nos das tú:

- Tu cuenta: tu correo electrónico, tu contraseña y tu fecha de nacimiento. Guardamos la contraseña en una forma ilegible que nadie puede leer, ni siquiera nosotros. Nunca te pedimos tu nombre legal.
- Pro, si lo tienes gratis: por qué lo recibiste y la fecha en que termina. El motivo es un enlace de invitación o haberte registrado a más tardar el 31 de enero de 2027. Nadie más en {{productName}} lo ve.
- Tu perfil: tu nombre de usuario, y tu seudónimo y tu biografía si los agregas. Guardamos el avatar dibujado que creas como una lista de las opciones que elegiste. Nunca es una foto, y no se sube nada.
- Tu configuración: el idioma de la interfaz y el aspecto que tiene el sitio para ti (tema, claro o noche). También guardamos las categorías y etiquetas que te gustan, y tu provincia o región si eliges una.
- Tu mes de cumpleaños, si agregas uno: solo el mes, nunca el día ni el año. Solo lo ves tú, y lo usamos solo para desearte un feliz mes de cumpleaños. Puedes quitarlo en Configuración en cualquier momento.
- Lo que creas: historias, capítulos, borradores, comentarios, mensajes en los foros, mensajes privados, imágenes y dibujos. También las clasificaciones y los avisos que pones a tus historias.
- Lo que haces: los me gusta, a quién sigues, tu biblioteca y en qué punto de una historia estás, y los votos en contra, que son privados (solo nuestro equipo puede verlos). Las lecturas se cuentan por día como totales, no como una lista de quién leyó qué. Hay una excepción. En una clase que usa puntos, anotamos qué capítulos de la clase abriste, porque solo puedes dar puntos a un capítulo que abriste. Ni tu docente ni el resto de la clase pueden ver esa nota.
- Tus días de escritura: cuántas palabras agregas a tus capítulos cada día. Guardamos solo el número, nunca las palabras. Ningún otro miembro puede verlo.
- Cuando nos contactas: mensajes de ayuda, denuncias que haces, reclamaciones y solicitudes de datos.
- El distintivo Docente, si lo pides: tu correo electrónico de la escuela o la prueba que envías. Eliminamos la prueba en cuanto la hemos revisado.
- La prueba de edad, solo si te la pedimos: un documento como un pasaporte, un documento de identidad o un certificado de nacimiento. Una persona de nuestro equipo lo usa para comprobar tu edad y para nada más. Lo eliminamos en cuanto decidimos, en 30 días como máximo. Si no tienes ningún documento, puede ayudarte tu madre, padre o tutor legal. Entonces tenemos su correo electrónico, su documento de identidad y tu certificado de nacimiento.

Lo que recibimos de otros:

- Didit: el resultado de tu verificación de edad, que es “13 años o más”, “18 años o más” o no superada. También recibimos la fecha y cómo se hizo la verificación (estimación por selfie o revisión de una persona). Didit nunca nos envía la foto. Nuestro servidor lee la edad estimada una vez, para compararla con tu fecha de nacimiento, y nunca la guarda.
- Tu madre, padre o tutor legal, si no llegas a la edad que tu país fija para dar el consentimiento: su correo electrónico y su respuesta. También guardamos la fecha y la versión de esta política que vio.
- Google, Microsoft o Discord, si inicias sesión con ellos: tu correo electrónico. Si lo permites, también recibimos tu nombre (de Discord, tu nombre de usuario). No nos dicen tu edad.
- Tu país: cuando te registras, lo vemos por tu conexión a internet y guardamos solo el código del país. En Canadá y Estados Unidos también vemos tu provincia o estado. Guardamos su código solo si ese lugar tiene sus propias reglas de edad.
- Tu zona horaria, como Europe/Stockholm: la leemos de tu dispositivo cuando usas {{productName}}. Guardamos solo la última. Ningún otro miembro puede verla, y las páginas de nuestro equipo no la muestran.
- Tu dirección IP (el número que identifica tu conexión a internet): cuando creas una cuenta, guardamos la dirección en forma ilegible, durante 30 días, por seguridad. Supabase, que se encarga de nuestro inicio de sesión, también guarda la dirección completa de cada inicio de sesión hasta que cierras la sesión en ese dispositivo. No usamos la dirección completa y no se la mostramos a nadie, con una excepción. Si nuestro equipo confirma una presunta imagen sexual de un menor, conservamos las direcciones IP que tenemos de esa cuenta, para la policía. Si una cuenta expulsada usó la misma dirección ilegible en los últimos 30 días, una persona del equipo de moderación mira la cuenta nueva. No bloqueamos a nadie por eso, porque las escuelas y las familias comparten conexiones.
- Cómo te funciona la aplicación: guardamos una nota cada vez que la aplicación pide algo a nuestros servidores. Dice qué tipo de petición fue, si funcionó, su código de error y cuánto tardó. También dice en qué página estabas, la versión de la aplicación y, si tienes la sesión iniciada, el identificador de tu cuenta. Nunca dice qué enviaste ni qué viste. Solo pueden mirarlo el propietario y los administradores, y registramos cada vez que se miran las peticiones de una persona. Eliminamos las notas a los 30 días.
- Otras personas: denuncias sobre ti o tu contenido y, en un espacio de clase, lo que agrega tu docente.
- Autoridades: órdenes y solicitudes que nos envían.
- Nuestro equipo: notas cortas que las personas del equipo se dejan entre sí en tu cuenta. Por ejemplo, qué preguntaste al equipo de ayuda o qué comprobó el equipo de moderación. Las notas contienen hechos y nunca son públicas. Puedes pedir verlas.

Tu identificador de usuario. Cada cuenta recibe un identificador aleatorio y permanente que une todo lo que creas en {{productName}}. Ningún otro miembro lo ve nunca. Nuestro equipo puede verlo, para encontrar la cuenta correcta. Lo encuentras en las descargas de tus propios datos.

Lo que nunca recopilamos:

- tu nombre legal;
- tu ubicación exacta;
- tus contactos;
- ninguna selfie.

Los diplomas muestran tu seudónimo o tu nombre de usuario. Un docente puede imprimir los diplomas de la clase con nombres reales. Escribe esos nombres al imprimir, y nosotros no los guardamos.

Los únicos documentos de identidad que llegamos a tener son las pruebas de edad, enviadas para que las revise una persona. Los eliminamos en cuanto decidimos (ver “Prueba de edad” más abajo).

Lo que tienes que darnos. Para crear una cuenta necesitamos tu correo electrónico, una contraseña o un enlace de inicio de sesión y tu fecha de nacimiento. Si no llegas a la edad que tu país fija para dar el consentimiento, también necesitamos el acuerdo de tu madre, padre o tutor legal. Sin esto no podemos abrirte una cuenta. Todo lo demás depende de ti.

Verificación de edad en el Reino Unido, Australia y Brasil. Si te registras desde uno de estos países, también necesitas una verificación de edad con Didit.

## 3. Por qué los usamos

**En resumen**

- Para llevar tu cuenta y mostrar tu obra a los lectores.
- Para proteger a las personas, con verificaciones de edad, el consentimiento de madres, padres o tutores y la moderación, que puede incluir la revisión de imágenes.
- Usamos tus datos para darte el servicio que pediste al registrarte, porque la ley lo exige o para mantener {{productName}} seguro. Unos pocos extras opcionales necesitan tu consentimiento. Cada uso y su motivo están en la lista de abajo.

**Texto completo**

La ley dice que necesitamos un motivo válido, llamado “base jurídica”, para cada forma en que usamos tus datos. Estos son los motivos que usamos:

- Contrato: necesitamos los datos para darte lo que pediste al registrarte.
- Obligación legal: una ley nos dice que usemos los datos.
- Consentimiento: tú, o tu madre, padre o tutor legal, dijo que sí.
- Interés legítimo: tenemos una buena razón para usar los datos, y tus derechos no pesan más que ella. Puedes oponerte.
- Intereses vitales: tenemos que proteger la vida o la seguridad de alguien.

Aquí está cada uso y su motivo.

Llevar tu cuenta y mostrar tu obra. Esto incluye:

- crear tu cuenta y darte Pro gratis si te corresponde;
- mostrar tus historias, comentarios y mensajes a los lectores que tu configuración permite;
- los mensajes, las notificaciones, tu biblioteca y tu configuración.

Base jurídica: el contrato entre nosotros. Son las cosas que pediste al aceptar las Condiciones de uso (RGPD, art. 6, apdo. 1, letra b). Si no llegas a la edad que tu país fija para dar el consentimiento, tu madre, padre o tutor legal también tiene que estar de acuerdo.

Tu fecha de nacimiento. La usamos para aplicar las reglas de edad el día que corresponde. Estas reglas deciden qué historias puedes ver y cuándo se aplican las protecciones para menores de 18 años. Donde tu país lo exige, también deciden si tu madre, padre o tutor legal tiene que estar de acuerdo. Pedimos la fecha completa porque el año por sí solo no nos dice el día exacto en que cumples 13, 16 o 18 años.

Base jurídica: el contrato contigo (RGPD, art. 6, apdo. 1, letra b) y nuestras obligaciones legales de proteger a los menores (RGPD, art. 6, apdo. 1, letra c; Reglamento de Servicios Digitales, art. 28).

Comprobar tu edad. La ley exige una verificación de edad real en el Reino Unido, Australia y Brasil. Si te registras desde uno de estos países, Didit comprueba tu edad. Guardamos el resultado, cómo se hizo y cuándo. En otros países no hay selfie. Usamos la fecha de nacimiento que das. Si tenemos buenas razones para pensar que es falsa, te pedimos una prueba de edad (Condiciones de uso, sección 2).

Base jurídica: nuestra obligación legal en esos países. Para la estimación por selfie, es tu consentimiento explícito en la pantalla de Didit (RGPD, art. 9, apdo. 2, letra a)).

Prueba de edad. A veces tenemos que comprobar tu edad a mano. Por ejemplo, puede que una verificación de edad no coincida con la fecha de nacimiento que diste. O puede que tengamos buenas razones para pensar que una fecha de nacimiento es falsa. Entonces abrimos una solicitud de ayuda y te pedimos una prueba de edad. Hasta que decidimos, solo puedes leer.

También te pedimos una prueba de edad si nos dices que tu fecha de nacimiento está mal, la fecha de tu cuenta dice que tienes menos de 18 años y la fecha correcta te da una edad mayor. Mientras lo comprobamos, puedes usar tu cuenta como antes.

Puedes enviar un pasaporte, un documento de identidad o un certificado de nacimiento. Sirve cualquier documento oficial que muestre tu fecha de nacimiento, porque no todas las personas de tu edad tienen documento de identidad. Envía el documento entero, sin partes tapadas ni cortadas, para que podamos saber que es auténtico.

Si no tienes ningún documento, puede ayudarte tu madre, padre o tutor legal. Nos das su correo electrónico y le enviamos un enlace privado. Envía su propio documento de identidad y tu certificado de nacimiento. Usamos los dos solo para confirmar tu edad y que es tu madre, padre o tutor legal. Las reglas de eliminación de abajo también se aplican a sus archivos.

Lo revisa una persona de nuestro equipo. Miramos solo tu fecha de nacimiento y si el documento es auténtico. No copiamos nada más de él, y lo usamos solo para confirmar tu edad. Eliminamos el archivo en cuanto decidimos, en 30 días como máximo. Guardamos solo el resultado, la fecha y quién decidió.

Si corregimos tu fecha de nacimiento, guardamos la nueva fecha en tu cuenta. El registro de nuestro equipo guarda la fecha antigua y la nueva durante 3 años.

Base jurídica: nuestra obligación legal de proteger a los menores (RGPD, art. 6, apdo. 1, letra c; Reglamento de Servicios Digitales, art. 28) y el contrato contigo (RGPD, art. 6, apdo. 1, letra b).

Miembros que se registraron antes del 12 de diciembre de 2026. La próxima vez que inicies sesión, te pedimos tu fecha de nacimiento completa. También te pedimos que confirmes tu correo electrónico, si no lo has hecho. Guardamos el año y el mes junto a la fecha completa, porque algunas de nuestras reglas de edad solo leen esos datos.

Consentimiento de la madre, el padre o el tutor legal por debajo de la edad que tu país fija para darlo. Pedirlo, registrarlo y comprobar con él las solicitudes de la madre, el padre o el tutor legal. Base jurídica: la ley nos exige obtenerlo y poder demostrar que lo obtuvimos.

Sugerir autores a otros lectores. Mostramos tu nombre de usuario o seudónimo, tu avatar y tus historias publicadas en listas como Nuevas voces y A quién seguir. Solo lo hacemos mientras “Sugerir mi perfil y mis historias a otros” está activado en Configuración › Privacidad. Al principio está activado para los adultos y desactivado para cualquier menor de 18 años.

Si no llegas a la edad que tu país fija para dar el consentimiento, tu madre, padre o tutor legal también tiene que decir que sí. Esto es aparte del consentimiento para la cuenta, y puede retirarlo en cualquier momento.

Base jurídica: para los adultos, nuestro interés legítimo en ayudar a los lectores a encontrar a quienes escriben. Puedes desactivarlo en cualquier momento. Para los miembros menores de 18 años, tu consentimiento, porque lo activas tú. Por debajo de la edad que tu país fija para dar el consentimiento, también el consentimiento de tu madre, padre o tutor legal.

Proteger a las personas. Leemos denuncias, moderamos, advertimos, suspendemos, enviamos declaraciones de motivos y tratamos reclamaciones. Cuando alguien denuncia algo, o cuando abrimos un caso sobre ello de otra manera, guardamos una copia del texto tal como estaba en ese momento. Si el texto se cambia o se elimina después, nuestro equipo todavía puede ver qué se denunció. De una historia guardamos el título, la sinopsis y la configuración, no los capítulos. También revisamos las imágenes cuando se suben, mientras esa revisión está activada. Base jurídica: nuestras obligaciones legales según el derecho de la UE sobre plataformas. También es nuestro interés legítimo en mantener {{productName}} seguro, sobre todo para los más jóvenes.

Proteger a alguien en peligro. Si la vida o la seguridad de alguien está en riesgo, podemos compartir lo necesario con la policía o los servicios de emergencia. Base jurídica: nuestra obligación legal de comunicar amenazas para la vida o la seguridad, y la protección de los intereses vitales de una persona.

Direcciones IP para la policía. Si nuestro equipo confirma una presunta imagen sexual de un menor, conservamos las direcciones IP que tenemos de esa cuenta, para que la policía pueda averiguar quién las usó. Base jurídica: nuestro interés legítimo en proteger a los menores.

Cuentas cerradas por una expulsión. Ocultamos la cuenta y todo lo que contiene a todo el mundo, excepto a nuestro equipo. La conservamos como prueba durante 12 meses, para poder responder a una reclamación. También guardamos una forma ilegible del correo electrónico, para que no se pueda usar para registrarse de nuevo mientras dure la expulsión.

Cuando cerramos tu cuenta, te enviamos por correo electrónico un enlace a una copia de tus datos, con tus historias incluidas. No tienes que pedirla. De lo que creaste, solo dejamos fuera lo que es ilegal compartir. Te decimos qué dejamos fuera y por qué. La copia tampoco incluye datos sobre otras personas, nuestras notas internas ni algunos datos de seguridad y protección. No aparecen en ninguna descarga de datos. Si la ley o un caso policial nos hace esperar, enviamos la copia más tarde. Si nunca confirmaste tu correo electrónico, escríbenos desde esa dirección y te enviamos el enlace. El enlace funciona hasta 7 días. Si ya no funciona, pídenos uno nuevo. Base jurídica de la copia: nuestro contrato contigo, las Condiciones de uso.

Eliminamos tus historias, comentarios, mensajes en los foros, mensajes privados y perfil 12 meses después del inicio de la expulsión. Te avisamos por correo electrónico 30 días antes. La sección 5 nombra dos casos en los que los eliminamos a los 30 días. Si nos pides que los eliminemos antes, te enviamos primero la copia y los eliminamos en el plazo de un mes desde tu solicitud. Después de eliminarlos, no podemos recuperarlos, aunque ganes una reclamación. Conservamos durante más tiempo la expulsión, el caso sobre ella y el correo electrónico en forma ilegible. También conservamos los registros que la sección 5 enumera con su propio plazo. Si la ley nos obliga a conservar algo más tiempo, conservamos solo eso.

Si levantamos la expulsión, eliminamos la dirección ilegible y puedes eliminar la cuenta. Puedes oponerte a lo que conservamos. Entonces una persona examina tus razones y te responde. Base jurídica de lo que conservamos: nuestro interés legítimo en mantener fuera a las personas expulsadas y en mostrar por qué cerramos la cuenta.

Órdenes de las autoridades. Cumplir órdenes de retirada y otras órdenes, y conservar el contenido retirado como exige la ley. Base jurídica: obligación legal.

Seguridad y lucha contra el spam. Direcciones IP en forma ilegible, la dirección IP de cada inicio de sesión, límites de inicio de sesión y límites contra el spam. Base jurídica: nuestro interés legítimo en mantener seguras las cuentas y {{productName}}.

Mantener la aplicación en funcionamiento. El registro de las peticiones de la aplicación (arriba), para encontrar y corregir fallos y para seguir el rastro de un problema que nos cuentas. Base jurídica: nuestro interés legítimo en una aplicación que funcione.

Tu país. No te lo preguntamos. Lo vemos por tu conexión cuando creas tu cuenta, y nunca vemos tu ubicación exacta. Fija las edades que se te aplican: la edad para registrarte y la edad por debajo de la cual tu madre, padre o tutor legal tiene que estar de acuerdo. También lo usamos para ocultar historias que no están disponibles donde estás. Y contamos lecturas, me gusta, comentarios y miembros por país, como totales.

Base jurídica: nuestra obligación legal de aplicar las reglas de edad del lugar donde vives. Para los demás usos, es nuestro interés legítimo en respetar los derechos de autor y mostrar lo que es popular en cada país.

Tu provincia o estado, solo en Canadá y Estados Unidos. Algunas provincias y algunos estados tienen sus propias reglas de edad (ver “Edades por país”). Cuando creas tu cuenta allí, vemos tu provincia o estado por tu conexión, para que se apliquen las edades correctas. Nunca vemos tu ubicación exacta. Lo guardamos solo si ese lugar tiene sus propias reglas de edad, y no lo usamos para nada más.

A veces no podemos saber en qué provincia o estado estás. Entonces se aplican las edades más estrictas de ese país:

- en Canadá, tu madre, padre o tutor legal tiene que estar de acuerdo si tienes menos de 14 años;
- en Estados Unidos, no puedes registrarte si tienes menos de 14 años. Tu madre, padre o tutor legal tiene que estar de acuerdo si tienes menos de 18.

Si nos equivocamos, escríbenos y lo corregiremos. Base jurídica: nuestro interés legítimo en cumplir las leyes de edad del lugar donde vives y en proteger a los menores.

Responderte. Respondemos a solicitudes de ayuda y a solicitudes de datos. Base jurídica de la ayuda: el contrato entre nosotros (RGPD, art. 6, apdo. 1, letra b). Base jurídica de las solicitudes de datos: nuestra obligación legal de responder a las solicitudes sobre tus datos.

Distintivos Docente y diplomas. Comprobar que das clases, e imprimir diplomas con tu seudónimo o nombre de usuario. Base jurídica: tu consentimiento para el distintivo Docente; el contrato contigo para los diplomas (RGPD, art. 6, apdo. 1, letra b).

Conservar los mensajes de los foros después de eliminar una cuenta. Para que las conversaciones se sigan entendiendo, los mensajes se quedan con el nombre “Cuenta eliminada”. Base jurídica: nuestro interés legítimo en que las conversaciones se puedan leer. Puedes pedirnos que quitemos los datos personales que contengan.

Conservar registros por si hay un conflicto. Conservar denuncias y decisiones durante un tiempo limitado después de cerrarlas. Base jurídica: nuestro interés legítimo en poder mostrar qué pasó si se impugna una decisión.

Contar lo que funciona. Contamos estas cosas como totales, sin cookies y sin rastrear a nadie:

- obras, capítulos y comentarios publicados;
- lecturas y capítulos terminados;
- registros, miembros activos y lectores que vuelven;
- personas que agregan palabras a sus capítulos, y cuántas palabras agregan en conjunto;
- minutos pasados en la aplicación y leyendo.

Para contar los miembros activos, guardamos una fecha por miembro: el último día en que usaste la aplicación. Cada día nuevo sustituye al anterior, así que esta fecha nunca se convierte en una lista de días o de páginas. Eliminamos la fecha 35 días después de tu última visita.

Para contar las personas que escriben y las palabras, usamos los días de escritura de todos los miembros. Guardamos solo los totales, y los totales nunca muestran quién escribió. Podemos mostrar los totales de un mes en nuestras páginas, pero solo si al menos cinco miembros escribieron ese mes.

También contamos cuántos miembros tiene cada país. Podemos mostrar ese total en nuestras páginas, solo para países con cinco miembros o más. El total incluye a miembros de todas las edades y nunca muestra el nombre ni la edad de nadie.

Base jurídica: nuestro interés legítimo en saber cómo va {{productName}} y en mostrarlo.

Eliminar cuentas que nadie usa. Para esto guardamos una segunda fecha, aparte de la anterior: el último día en que iniciaste sesión o usaste la aplicación. Cada día nuevo sustituye al anterior. Guardamos esta fecha mientras tengas una cuenta. Mientras nadie usa una cuenta, pasa lo siguiente:

- enviamos un recordatorio por correo una vez al año, y cada 3 meses en el quinto año;
- después de 5 años, te avisamos por correo de que la cuenta se cierra en 30 días;
- el día en que se cierra, enviamos por correo un enlace para descargar una copia de tus datos. El enlace funciona durante 14 días desde ese día, y tienes que iniciar sesión para usarlo;
- después eliminamos la cuenta y todo lo que contiene, igual que cuando la eliminas tú.

Para conservar la cuenta, inicia sesión y usa el sitio en cualquier momento antes de eso. Descargar solo la copia no la conserva. Base jurídica: conservamos datos personales solo mientras hacen falta (RGPD, art. 5, apdo. 1, letra e).

El archivo de historias. Cuando eliminamos una cuenta sin uso, guardamos sus historias, sus capítulos y Story Atlas (no las imágenes) en un archivo privado durante 5 años más. Lo hacemos para que quien las escribió pueda recuperarlas. Nadie lee el archivo, tampoco nuestro equipo. No se archiva nada cuando eliminas tu cuenta tú.

Con las historias guardamos lo que nos permite reconocer a quien las escribió: el año de nacimiento, el seudónimo y el nombre de usuario. También guardamos una forma ilegible del correo electrónico (un hash), nunca la dirección misma.

Para recuperar las historias, abre una cuenta nueva con el mismo correo electrónico y confírmalo. Después da el año de nacimiento, además del seudónimo, el nombre de usuario o el título de una historia. Tres intentos fallidos bloquean el formulario durante un día.

Eliminamos el archivo a los 5 años. Lo eliminamos antes si se recuperan las historias, si nos lo pides o si {{productName}} cierra. Base jurídica del archivo: nuestro interés legítimo, y el de quien escribió las historias, en no perder su obra (RGPD, art. 6, apdo. 1, letra f). Puedes oponerte en cualquier momento.

Sugerencias a partir de lo que lees. Cuando terminas una historia, puede contar para “Historias parecidas”. Esta lista muestra historias que terminaron al menos 5 de los mismos lectores. Usa totales sin nombres. La página Leer también muestra “Porque leíste”, a partir de las historias que terminaste. Está activado para los adultos y desactivado para cualquier menor de 18 años. Puedes activarlo o desactivarlo en Configuración › Privacidad. Base jurídica: nuestro interés legítimo. Para los miembros menores de 18 años, activarlo es su propia decisión.

Tu zona horaria y tus días de lectura. Usamos tu zona horaria para las horas de silencio, los recordatorios, las horas de tus correos y tu gráfico de lectura. No la usamos para nada más. Si no la sabemos, usamos la zona horaria principal de tu país. Si nos pides que contemos tus días de lectura, con o sin racha, también guardamos los minutos que lees cada día, tu objetivo diario y la hora de tu recordatorio. Ningún otro miembro puede verlos. Base jurídica: el contrato contigo. Para las horas de silencio que protegen a los miembros menores de 18 años, es nuestro interés legítimo en dejarlos descansar por la noche.

Tus días de escritura. Te mostramos los días en que escribiste y cuánto llevas en tu mes de escritura. Base jurídica: el contrato contigo.

Escribiendo ahora. Tu avatar puede aparecer en la fila “Escribiendo ahora” de la página de inicio si:

- tienes 18 años o más;
- tu perfil está abierto para cualquiera;
- guardaste o publicaste un capítulo en los últimos 7 días.

Cada cara lleva a un perfil. La fila nunca muestra qué escribe nadie, y el número que está al lado es un total. Cuando nadie ha escrito, la fila no aparece. Las personas que bloqueaste nunca te ven ahí. Nunca mostramos a nadie menor de 18 años.

Está activado para los adultos. Puedes desactivarlo en cualquier momento en Configuración › Privacidad (“Mostrarme en Escribiendo ahora”). No guardamos nada nuevo para esto, aparte de esa opción. Base jurídica: nuestro interés legítimo en mostrar que aquí escriben personas reales. Puedes oponerte desactivándolo.

Llaves de acceso. Una llave de acceso te permite iniciar sesión con la huella, la cara o el bloqueo de pantalla en lugar de una contraseña. Si agregas una, guardamos solo su clave pública y un nombre para ella. La clave pública es un código que nos permite comprobar que eres tú, y no se puede usar para iniciar sesión. El nombre te permite distinguir tus llaves de acceso. Tu huella, tu cara o tu bloqueo de pantalla nunca salen de tu dispositivo.

Enlaces y códigos de inicio de sesión. Si inicias sesión con un enlace o un código, lo enviamos al correo electrónico de tu cuenta a través de Brevo. Funciona una vez y caduca a la hora.

Cuando nos basamos en el interés legítimo, puedes oponerte, como se explica en “Tus derechos”.

Retirar el consentimiento. Nos basamos en tu consentimiento solo para extras opcionales. Puedes retirarlo en cualquier momento escribiendo a {{privacyEmail}} o a través de Contáctanos. Lo que hicimos antes de que lo retiraras sigue siendo lícito. Para que dejemos de usar tus datos para llevar tu cuenta, elimina tu cuenta.

Por debajo de la edad que tu país fija para dar el consentimiento. El lugar donde vives fija la edad desde la que puedes aceptar tú el uso de tus datos. Es de 16 años en Rumania. “Edades por país” enumera los demás países. Por debajo de esa edad, tu madre, padre o tutor legal también tiene que estar de acuerdo. Le enviamos un enlace por correo electrónico. Hasta que esté de acuerdo, solo puedes leer. Tu madre, padre o tutor legal puede retirar su consentimiento en cualquier momento. Entonces solo puedes leer, y les decimos a los dos qué pasa después.

Protecciones para menores de 18 años. Si tienes menos de 18 años, tu configuración empieza con las opciones más privadas. Los adultos nunca pueden enviar mensajes a nadie menor de 16 años. Si tienes 16 o 17 años, los mensajes de adultos están desactivados a menos que los actives, y solo tú puedes hacerlo. Nada en {{productName}} le dice a un adulto qué edad tienes. No recibes correos de marketing, y se aplican horas de silencio a las notificaciones.

Decisiones automáticas. Nunca dejamos que una computadora sola tome una decisión sobre ti que tenga efectos jurídicos o de gravedad parecida. Algunas cosas son en parte automáticas, y siempre hay una persona disponible:

- La verificación de edad. La estimación por selfie de Didit decide en qué grupo de edad estás. Si el resultado es incorrecto, puedes pedir a una persona de nuestro equipo que compruebe tu edad. Puede pedirte una prueba de edad.

Lo que nunca hacemos. No vendemos tus datos. No los usamos para elegir anuncios, para nadie. Solo “Porque leíste” te hace sugerencias a partir de las historias que terminaste. “Historias parecidas” usa solo totales sin nombres. Una sola opción impide que las dos usen las historias que terminas (ver “Sugerencias a partir de lo que lees”).

## 4. Quién más los ve

**En resumen**

- Didit, para la verificación de edad.
- Las empresas que alojan {{productName}} y envían nuestros correos, cada una con un contrato con nosotros. La mayoría está en la UE.
- No usamos tus datos para elegir anuncios.

**Texto completo**

Otras personas en {{productName}}. Los lectores que tu configuración y tus clasificaciones permiten ven lo que publicas, con tu seudónimo o nombre de usuario. Las personas a las que escribes ven tus mensajes. Los miembros de un espacio o de una clase ven lo que publicas allí, y tu docente ve lo que compartes con la clase. Si eres una persona adulta y no lo has desactivado, quienes visitan el sitio pueden ver que estás escribiendo ahora (sección 3). Nunca ven qué escribes ahí.

Quienes escriben ven a sus lectores solo como totales. Por debajo de cinco lectores ven “menos de 5”. Nadie más ve tu correo electrónico, tu edad, tu fecha de nacimiento ni el resultado de tu verificación de edad.

Buscadores y herramientas de IA. Los buscadores y las herramientas de IA, como la búsqueda con IA, pueden abrir dos cosas, para que la gente pueda encontrarlas:

- las páginas principales de las historias publicadas (título, seudónimo, sinopsis y etiquetas);
- los perfiles de los miembros de 18 años o más.

Esas empresas guardan y usan lo que leen según sus propias reglas. No pueden abrir el texto de tus capítulos, los perfiles de los miembros menores de 18 años, tus mensajes ni tus listas de lectura. Nunca le damos a nadie lo que escribes para entrenar IA. Base jurídica: nuestro interés legítimo en ayudar a los lectores a encontrar historias y a quienes las escriben (RGPD, art. 6, apdo. 1, letra f).

Nuestro equipo. Solo pueden ver tus datos las personas del equipo que los necesitan para su trabajo. Lo registramos cuando abren algo delicado, como tu correo electrónico completo, un mensaje denunciado, una imagen retenida o tu prueba de edad. Leen mensajes privados solo cuando los mensajes forman parte de una denuncia o la ley lo exige. Cuando una persona comprueba tu edad, ve tu fecha de nacimiento y cualquier prueba de edad que envíes. Nadie más de nuestro equipo las ve.

Empresas que trabajan para nosotros. Estas empresas tratan datos siguiendo nuestras instrucciones, con un contrato que los protege (un contrato de tratamiento de datos). Solo Didit usa también algunos datos para un fin propio, y su línea de abajo dice cuál:

- Didit (verificación de edad). Nuestro contrato es con Didit Identity, Inc., una empresa de Estados Unidos. La verificación se hace en la UE (Irlanda) y se guarda allí. Didit trata la selfie para comprobar tu edad y guarda solo lo que permite nuestro contrato con ella. Didit también usa algunos datos de las verificaciones para prevenir el fraude, en una forma que oculta quién eres. De ese uso es responsable Didit, no nosotros.
- Supabase (nuestra base de datos, el inicio de sesión y el almacenamiento de archivos), en la UE (Irlanda).
- Cloudflare (alojamiento del sitio web, con Cloudflare Pages), una empresa de Estados Unidos incluida en el Marco de Privacidad de Datos UE-EE. UU.
- Brevo (envío de nuestros correos), en la UE.
- Google Workspace (nuestro buzón de correo). Google recibe los correos que nos envías. Está incluida en el Marco de Privacidad de Datos UE-EE. UU.

- Cloudflare Workers AI (búsqueda inteligente). Cuando buscas, Cloudflare convierte las palabras de tu búsqueda en números. Hace lo mismo con los títulos, las sinopsis y las etiquetas públicas de las historias. Esto nos permite encontrar historias que significan lo mismo, aunque las palabras sean distintas o tengan faltas. Cloudflare lo hace solo para nosotros, no guarda nada y nunca entrena con ello. Para la búsqueda, nunca enviamos texto de los capítulos, mensajes privados ni nada sobre ti. Cloudflare está incluida en el Marco de Privacidad de Datos UE-EE. UU.
- Cloudflare Workers AI (traducción de denuncias). Cuando nuestro equipo de moderación no puede leer el idioma de una denuncia, puede pedir que una máquina traduzca el texto. Cloudflare recibe el texto denunciado, las notas de las personas que lo denunciaron y la reclamación, si la hay. Si se denuncia un mensaje privado, también recibe hasta cinco mensajes anteriores. No agregamos nombres de usuario, pero el texto puede contener nombres que alguien escribió. Cloudflare lo hace solo para nosotros y nunca entrena con ello. No guarda el texto, salvo que la ley o sus propias condiciones lo exijan. La decisión siempre la toma una persona. Cloudflare está incluida en el Marco de Privacidad de Datos UE-EE. UU.

Servicios que decides usar. Cuando inicias sesión con Google, Microsoft o Discord, esa empresa recibe datos según sus propias reglas de privacidad. No se carga nada de ellas hasta que pulsas su botón.

Escuelas. Si estás en un espacio de clase, la escuela recibe la información que el docente maneja para la clase, como las calificaciones y los comentarios.

Tu madre, padre o tutor legal. Si no llegas a la edad que tu país fija para dar el consentimiento, recibe la solicitud de consentimiento y puede pedir tus datos en tu nombre.

Autoridades. Compartimos datos con las autoridades solo cuando la ley lo exige, o cuando la vida o la seguridad de alguien está en riesgo. Pueden ser la policía, la fiscalía, los tribunales, PTS (llamada Digitaliseringsmyndigheten desde el 1 de enero de 2027), IMY u otras.

Asesores. Nuestros abogados y contables, cuando los necesitan para asesorarnos, con deber de confidencialidad.

Datos fuera de la UE. La mayor parte de tus datos se queda en la UE. Cloudflare está incluida en el Marco de Privacidad de Datos UE-EE. UU., un conjunto de reglas de protección de datos al que se adhieren empresas de Estados Unidos. Solo enviamos datos fuera de la UE en dos casos:

- la Comisión Europea ha decidido que el país protege los datos de forma adecuada;
- la empresa ha firmado las cláusulas contractuales tipo de la Comisión, que son reglas fijas para proteger los datos.

Puedes pedirnos una copia de estas garantías en {{privacyEmail}}.

Verificaciones de edad fuera de la UE. Didit es una empresa de Estados Unidos, pero hace la verificación de edad en la UE (Irlanda). Algunos proveedores de Didit, por ejemplo para el correo y los informes de errores, están en Estados Unidos. Cuando tratan datos personales, Didit usa el Marco de Privacidad de Datos UE-EE. UU. o las cláusulas contractuales tipo de la Comisión.

Publicidad. No usamos tus datos para elegir anuncios, para nadie.

## 5. Cuánto tiempo los conservamos

**En resumen**

- Cada tipo de datos tiene su propio plazo, indicado abajo. Las denuncias se conservan 3 años después de cerrarlas.
- Cuando eliminas tu cuenta, eliminamos tus datos y tus historias, salvo lo que la ley dice que tenemos que conservar y los registros sobre la seguridad de las personas que aparecen más abajo. Tus mensajes en los foros se quedan, con el nombre “Cuenta eliminada”.
- Si nadie usa una cuenta durante 5 años, te escribimos por correo y la cerramos 30 días después. La eliminamos de la misma forma 14 días después de eso. Sus historias se quedan en un archivo privado durante 5 años más.

**Texto completo**

Conservamos los datos solo mientras los necesitamos. Después, nuestros sistemas los eliminan de forma automática.

Tu cuenta

- Datos de la cuenta y del perfil: mientras tengas una cuenta. Cuando eliminas tu cuenta, la desactivamos de inmediato y la eliminamos definitivamente a los 14 días, a menos que cambies de idea.
- El contenido y el perfil de una cuenta cerrada por una expulsión: 12 meses después del inicio de la expulsión (30 días en los dos casos de abajo), o en el plazo de un mes si nos pides que los eliminemos. Mientras haya abierta una reclamación, un caso o la orden de una autoridad, esperamos con los elementos de los que trata. Si la expulsión es anterior a esta versión de la política, los 12 meses empiezan el día en que esta versión se publica.
- La expulsión, el caso sobre ella y el correo electrónico en forma ilegible: 3 años después del inicio de la expulsión, o después de que decidamos tu reclamación si es más tarde. Si confirmamos una imagen sexual de un menor, 5 años. Si cerramos la cuenta solo porque no enviaste una prueba de edad, 12 meses. Después los eliminamos.
- El registro de que aceptaste las Condiciones de uso y esta política, con la versión y la fecha: lo conservamos después de eliminar tu cuenta, como prueba. Lo eliminamos cuando ya nadie puede presentar una reclamación judicial sobre ello.
- Tu identificador de usuario nunca se le da a nadie más, ni siquiera después de eliminar tu cuenta.
- Registros que no se completan: si no confirmas tu correo electrónico, te lo recordamos a los 7 días. A los 30 días eliminamos la cuenta y todo lo que contiene.
- En un país donde la ley pide la verificación de edad, eliminamos la cuenta y todo lo que contiene si no se supera ninguna verificación en 14 días y no has enviado una prueba de edad. Si has escrito algo en {{productName}}, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. En otros países, si te pedimos una prueba de edad porque creemos que tu fecha de nacimiento es falsa y no la envías en 14 días, cerramos la cuenta. La eliminamos, junto con la expulsión y el correo electrónico en forma ilegible, a los 12 meses. También eliminamos la cuenta y todo lo que contiene si tu madre, padre o tutor legal no da su acuerdo en 14 días. También aquí, si has escrito algo, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. Si tu madre, padre o tutor legal dice que no, la eliminamos de inmediato.
- En una cuenta que cerramos nosotros, eliminamos el contenido y el perfil a los 30 días en dos casos. Esto no trata de las cuentas nuevas que esperan la respuesta de una madre, un padre o un tutor legal: para ellas valen los 14 días de arriba. Los dos casos son: tenemos buenas razones para pensar que no llegas a la edad para registrarte en tu país, o tu madre, padre o tutor legal tiene que estar de acuerdo y no lo ha hecho. Primero te enviamos la copia.
- Los 14 días para la verificación de edad empiezan cuando te registras. Empiezan de nuevo si te mudas a un país donde la ley pide la verificación, o cuando te pedimos una prueba de edad. Si es tu madre, padre o tutor legal quien envía la prueba, esperamos hasta que caduque su enlace.
- Si no llegas a la edad para registrarte en tu país, no guardamos nada de lo que escribiste.

Verificación de edad

- Tu resultado, su método y su fecha: mientras tengas una cuenta.
- El vínculo temporal entre tu cuenta y tu sesión de Didit: se elimina en cuanto llega el resultado.
- En Didit: eliminamos la verificación, con su foto, en cuanto tenemos el resultado. Didit elimina todo lo que quede a los 30 días como máximo.

Consentimiento de la madre, el padre o el tutor legal

- El registro del consentimiento: mientras exista la cuenta. Dice quién dio su acuerdo, cuándo, a qué correo electrónico se envió y qué versión de esta política vio.

Lo que creas

- Historias, capítulos, comentarios e imágenes: hasta que los eliminas, o hasta que se elimina tu cuenta. Lo eliminado se quita de nuestros sistemas en 30 días. La copia de un texto denunciado puede conservarse más tiempo (ver “Seguridad de las personas”, más abajo).
- Mensajes en los foros: se quedan después de eliminar tu cuenta, con el nombre “Cuenta eliminada”, hasta que los retira el equipo de moderación o el espacio.
- Los puntos en una clase, y la nota de qué capítulos abriste allí: se eliminan 30 días después de archivar la clase, o cuando sales de la clase.
- Mensajes privados: se eliminan cuando las dos personas han eliminado la conversación.
- Copias de seguridad: se sobrescriben en 30 días.

Seguridad de las personas

- Las denuncias, con el nombre y el correo electrónico de quien denunció: 3 años después de cerrar la denuncia, y después se eliminan.
- Decisiones de moderación, declaraciones de motivos y reclamaciones: 3 años después de cerrar el caso, y después se eliminan.
- La copia de un texto denunciado, tal como estaba cuando alguien lo denunció o cuando se abrió el caso: si tomamos una medida, 3 años después de cerrar el caso. Si no tomamos ninguna medida, 6 meses después de cerrar el caso, o hasta que decidamos sobre una reclamación si eso ocurre más tarde. Después la eliminamos. Conservamos la copia aunque cambies o elimines el texto o tu cuenta. Los mensajes privados denunciados, las expulsiones, los casos de protección de menores y el contenido terrorista tienen sus propios plazos en esta lista.
- Mensajes privados denunciados, con hasta 20 mensajes anteriores a cada uno: 3 años después de que decidamos, y después se eliminan.
- Contenido retirado tras una orden de retirar contenido terrorista: se conserva 6 meses, como exige la ley, a menos que una autoridad pida más tiempo.
- Contenido de un procedimiento judicial abierto: se conserva hasta que termina el procedimiento.
- Pruebas conservadas para la policía en un caso de protección de menores: mientras la policía o un tribunal las necesiten para el caso. Después las eliminamos.
- Notas que nuestro equipo deja en tu cuenta: 3 años desde que se escribió cada nota. Conservamos el registro de lo que hizo nuestro equipo durante el mismo tiempo.
- Una presunta imagen sexual de un menor: eliminamos la imagen misma de inmediato y nunca la conservamos. Conservamos las pruebas durante 5 años. Las pruebas son el caso, la cuenta, y cuándo se subió y se encontró la imagen. También incluyen la huella digital del archivo (un hash SHA-256, un código calculado a partir del archivo) y una descripción corta para la policía hecha por el equipo de moderación. Las conservamos más tiempo solo si la policía las pide dentro de ese plazo. Las direcciones IP tienen su propio plazo, en “Seguridad técnica”, más abajo. Si después descubrimos que la imagen no mostraba eso, eliminamos las pruebas de inmediato, con las direcciones IP. Las conservamos solo si la policía las ha pedido. Si ya se lo hemos comunicado a la policía, también le decimos que nuestra decisión fue incorrecta.

Seguridad técnica

- El registro de las peticiones de la aplicación: 30 días.
- La dirección IP completa que Supabase guarda de un inicio de sesión: hasta que cierras la sesión en ese dispositivo. Una presunta imagen sexual de un menor es la excepción (abajo).
- Direcciones IP en forma ilegible: se eliminan a los 30 días. Una presunta imagen sexual de un menor es la excepción (abajo).
- Direcciones IP conservadas para la policía, cuando nuestro equipo confirma una presunta imagen sexual de un menor: conservamos estas direcciones IP, completas y en forma ilegible, durante 12 meses. Las conservamos más tiempo solo si la policía las pide dentro de ese plazo. Solo pueden verlas las personas del equipo que se ocupan de la protección de menores.
- La lista de dispositivos con tu sesión iniciada: un dispositivo sigue en ella hasta que cierras la sesión allí o en todas partes. La lista desaparece cuando eliminas tu cuenta.

Solicitudes y ayuda

- Los archivos de descarga de tus datos: se eliminan 7 días después de estar listos.
- Registros de solicitudes de datos: 3 años después de cerrar la solicitud. Dicen qué se pidió, cuándo, cómo comprobamos quién lo pidió y qué enviamos. No incluyen los archivos.
- Solicitudes de ayuda: 2 años después de cerrar la solicitud.

Extras opcionales

- La prueba para el distintivo Docente: se elimina en cuanto la hemos revisado. Guardamos solo cómo lo pediste, nuestra decisión, la fecha y quién decidió.
- La prueba de edad: se elimina en cuanto hemos decidido, en 30 días como máximo. Guardamos solo el resultado, la fecha y quién decidió. Si te ayudó tu madre, padre o tutor legal, eliminamos su correo electrónico y el enlace en los 30 días siguientes a que se use o caduque el enlace.
- Tu zona horaria: solo la última, hasta que se elimina tu cuenta.
- Tus días de lectura: los minutos de cada día se eliminan a los 14 días. Si desactivas el conteo de días, eliminamos de inmediato los minutos, el objetivo y la hora del recordatorio.
- Tus días de escritura: 400 días. Si tu cuenta se elimina antes, los eliminamos con ella.
- Diplomas: se eliminan cuando se elimina tu cuenta. El código del diploma muestra entonces “ya no está disponible”.

Registros que la ley nos obliga a conservar

- Facturas y registros contables, si nos pagan patrocinadores o escuelas: 7 años después del final del año al que pertenecen. Lo exige la ley sueca de contabilidad.

## 6. Tus derechos

**En resumen**

- Ver tus datos y descargar una copia completa desde Configuración. Puedes abrirla en otras aplicaciones. También recibes tus historias en Word.
- Corregirlos, eliminarlos u oponerte a cómo los usamos.
- Reclamar ante IMY, la autoridad sueca de protección de datos, o ante la del lugar donde vives.

**Texto completo**

Tienes estos derechos sobre tus datos. Usarlos es gratis.

- Ver tus datos y recibir una copia. En Configuración puedes descargar todo lo que has puesto en {{productName}}, además de los datos de tu cuenta y tu identificador de usuario. Otras aplicaciones pueden leer el archivo. También puedes descargar tus historias en Word, una por historia o todas a la vez.
- Llevarte tus datos a otro lugar. La misma descarga te da tus datos en un formato que puedes pasar a otro servicio.
- Corregirlos. Puedes cambiar tú la mayoría de las cosas en Configuración. Para todo lo demás, pídenoslo.
- Eliminarlos. Puedes eliminar tu cuenta y sus datos desde Configuración, en cualquier dispositivo o en el sitio web. También puedes eliminar historias, comentarios y mensajes sueltos en cualquier momento.
- Limitar cómo los usamos, por ejemplo mientras comprobamos una queja que has presentado.
- Oponerte a cómo los usamos, cuando nos basamos en nuestro interés legítimo. Dejaremos de hacerlo, a menos que tengamos razones de peso que la ley acepta.
- Retirar tu consentimiento en cualquier momento. Ver “Por qué los usamos”.
- Pedir que una persona vuelva a examinar cualquier decisión tomada con una herramienta automática.

Cómo pedirlo. Usa Configuración, Contáctanos o {{privacyEmail}}. Respondemos en el plazo de un mes. Si una solicitud es complicada, puede que necesitemos hasta dos meses más. Te lo diremos dentro del primer mes.

Si lo pides desde fuera de tu cuenta, primero comprobamos que eres quien dices ser. Enviamos un enlace al correo electrónico de tu cuenta o te pedimos que inicies sesión. Nunca enviamos tus datos a ninguna otra dirección.

Si no llegas a la edad que tu país fija para dar el consentimiento. Puedes descargar tus propios datos desde tu propia cuenta. Tu madre, padre o tutor legal también puede pedirlos en tu nombre; primero lo comprobamos con el registro del consentimiento.

Quejas. Si crees que nos equivocamos en algo, dínoslo primero si puedes. Siempre puedes reclamar ante Integritetsskyddsmyndigheten (IMY), la autoridad sueca de protección de datos (imy.se). También puedes reclamar ante la autoridad del lugar donde vives o trabajas, por ejemplo ANSPDCP en Rumania (dataprotection.ro).

## 7. Cookies y almacenamiento

**En resumen**

- Sin cookies de rastreo.
- Guardamos en tu dispositivo solo lo que la aplicación necesita para funcionar, como mantener tu sesión iniciada. Por eso no hay un aviso de cookies.

**Texto completo**

No usamos cookies de rastreo, y no dejamos que nadie más te rastree a través de {{productName}}.

Qué guardamos en tu dispositivo. Solo lo que {{productName}} necesita para funcionar, porque pediste usarlo. Nada de ello es una cookie. Tu inicio de sesión y las respuestas que das antes de abrir algunas historias van a nuestros servidores con cada petición, para que sepamos qué mostrarte. Lo demás se queda en tu dispositivo hasta que lo envías, o hasta que lo guardamos en tu cuenta:

- auth-session: mantiene tu sesión iniciada. Hasta que cierras la sesión.
- interface-language: el idioma que elegiste. Hasta que lo cambias.
- theme-preference, theme-look-choice y theme-shown-look: el modo claro o noche y el aspecto que elegiste, para que la página se abra así. Hasta que los cambias.
- high-contrast y less-motion: tus opciones de pantalla. Hasta que las cambias.
- tmc-reading-settings: tu configuración de lectura, como el tamaño y el tipo de letra. Hasta que la cambias.
- story-reading-language: la edición de idioma que elegiste para una historia. Hasta que borras el almacenamiento de tu navegador.
- remembered-… (un elemento por cada tipo de lugar): en qué punto estabas de una historia o de su Story Atlas, para que se abra allí de nuevo. Guardamos como máximo 200 lugares de cada tipo. Hasta que borras el almacenamiento de tu navegador.
- recent-searches: tus últimas búsquedas, que solo ves tú. Hasta que las borras.
- story-list-sort: cómo ordenaste una lista de historias. Se elimina cuando cierras la pestaña.
- path-after-sign-up: la página a la que te devolvemos después de registrarte. Se elimina cuando has vuelto.
- visitor-said-adult: que dijiste que tienes 18 años o más antes de abrir una historia 18+ sin iniciar sesión. Hasta que borras el almacenamiento de tu navegador.
- forum-thread-draft:… y writing-drafts: un hilo del foro o un capítulo que no has terminado de enviar. No se pierde nada si se corta la conexión. Se elimina cuando nos llega.
- tmc-atlas-visits, atlas-storyline-view y atlas-tree-swipe-seen: qué consejos de Story Atlas has visto y la vista que elegiste. Hasta que borras el almacenamiento de tu navegador.
- website-content:…: la última copia de una página del sitio que abriste, que se muestra si la página no se puede cargar. Hasta que la sustituye una copia más nueva.
- reader-counted-chapters, forum-counted-threads y tmc-atlas-visit-counted: que esta visita ya contó un capítulo, un hilo o una visita a Story Atlas. Así no contamos nada dos veces. Se elimina cuando cierras la pestaña.
- closed-notices: los avisos que cerraste en la parte superior de la página. Hasta que borras el almacenamiento de tu navegador.
- offer-banner-hidden: la oferta que cerraste en la parte superior de la página. Hasta que borras el almacenamiento de tu navegador.
- joinPrompt.visit y joinPrompt.notNow: si ya te propusimos registrarte, y que dijiste “Ahora no”. Así no te lo proponemos demasiadas veces. El primero se elimina cuando cierras la pestaña. El segundo se queda hasta que borras el almacenamiento de tu navegador.
- kept-sketch: lo que escribiste en el pequeño editor de la página de inicio, para que se convierta en un borrador en tu cuenta nueva. Se elimina cuando te registras. No lo usamos después de 30 días.
- reading-place-before-sign-in: en qué punto de una historia estabas antes de iniciar sesión, para que llegue a tu biblioteca. Se elimina cuando inicias sesión. No lo usamos después de un día.
- social-sign-up-answers: tus respuestas del registro, incluida tu fecha de nacimiento, mientras estás en Google, Microsoft o Discord. Se elimina cuando vuelves o cierras la pestaña.
- visitor-said-mature y visitor-said-historical: que aceptaste abrir una historia con contenido para adultos o un documento histórico sin iniciar sesión. Se elimina cuando cierras la pestaña.
- finish-account-shown-…: que te mostramos en esta visita la página para completar la cuenta. Se elimina cuando cierras la pestaña.
- recipe-ticks:… y cook-view:…: los ingredientes que marcaste en una receta y el paso en el que estás. Las marcas se quedan hasta que las borras. Olvidamos el paso a las 12 horas.
- canva-trip: para qué historia estás diseñando una portada, mientras estás en Canva. Se elimina cuando cierras la pestaña.
- staleBuildReloadAt: cuándo se recargó la página por última vez para obtener una versión más nueva de {{productName}}. Se elimina cuando cierras la pestaña.
- staff-…: cómo organizó nuestro equipo sus propias páginas. Solo lo tiene nuestro equipo.

Lo que no guardamos. Ninguna cookie de publicidad, ninguna cookie de análisis y nada que te siga por otros sitios web. Contamos las visitas sin cookies.

Como todo lo que guardamos es necesario para que {{productName}} funcione, la ley no nos exige preguntarte antes. Por eso no hay un aviso de cookies.

Cada script nuevo o elemento guardado se comprueba antes de publicarse, para que esta lista siga siendo cierta.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'it', $legal_text$Informativa sulla privacy$legal_text$,
  $legal_text$## In breve

- Raccogliamo il meno possibile: email, nome utente, data di nascita e quello che scegli di pubblicare.
- Usiamo i tuoi dati per gestire il tuo account, proteggere le persone e rispettare la legge. Non li usiamo mai per scegliere la pubblicità e non ti tracciamo.
- Se non hai ancora l’età per dare il consenso nel tuo paese (16 anni in Romania), deve dire di sì anche un genitore o tutore.
- Ci aiutano poche società, per lo più nell’UE. Ognuna è indicata qui per nome.
- Puoi vedere, scaricare, correggere ed eliminare i tuoi dati. Puoi anche presentare un reclamo a IMY, l’autorità svedese per la protezione dei dati, o a quella del posto in cui vivi.

## 1. Chi si occupa dei tuoi dati

**In breve**

- {{operatorName}}, il fondatore che gestisce {{productName}}, è responsabile dei tuoi dati.
- Domande sui tuoi dati: {{privacyEmail}}.

**Testo completo**

{{productName}} è gestito dal suo fondatore, {{operatorName}}, come privato. Se in seguito una società subentra, te lo diremo prima che lo faccia. Il nostro indirizzo postale è nella pagina dei contatti. Siamo il “titolare del trattamento” dei tuoi dati personali. Vuol dire che decidiamo come e perché vengono usati, e che abbiamo la responsabilità di proteggerli.

Come contattarci per i tuoi dati: {{privacyEmail}}, o Contattaci nelle Impostazioni. Puoi scrivere in rumeno o in inglese.

Con le nostre dimensioni non siamo obbligati a nominare un responsabile della protezione dei dati. Le domande sui tuoi dati vanno a {{privacyEmail}}.

Spazi classe. In uno spazio classe, la scuola è responsabile delle informazioni che fornisce il docente, come materiali, voti e commenti. Gli studenti sono proprietari dei loro lavori, e noi siamo responsabili di tutto il resto su {{productName}}.

Questa informativa può cambiare. Se facciamo una modifica importante, te lo diciamo su {{productName}} prima che si applichi. Conserviamo ogni versione precedente con la sua data. Se vuoi leggerne una, chiedicela.

## 2. Che cosa raccogliamo

**In breve**

- Email, password, data di nascita, nome utente e pseudonimo, se ne aggiungi uno. Conserviamo la password in una forma che nessuno può leggere.
- Quello che scrivi, commenti e mandi nei messaggi, e le immagini che carichi.
- Nel Regno Unito, in Australia e in Brasile, il risultato della verifica dell’età con Didit: superata o no. Mai la foto.
- Il tuo paese, che ricaviamo dalla tua connessione quando crei l’account. Se ti sei iscritto entro il 12 dicembre 2026, forse lo hai scelto tu, con la tua provincia o il tuo stato. La sezione 3 dice per che cosa lo usiamo.
- Solo in Canada e negli Stati Uniti: la tua provincia o il tuo stato, se ha regole proprie sull’età. Lo ricaviamo dalla tua connessione quando crei l’account.

**Testo completo**

Raccogliamo il meno possibile. Ecco tutto.

Che cosa ci dai tu:

- Il tuo account: indirizzo email, password e data di nascita. Conserviamo la password in una forma illeggibile, che nessuno può leggere, nemmeno noi. Non ti chiediamo mai il nome anagrafico.
- Pro, se ce l’hai gratis: perché ce l’hai e la data in cui finisce. Il motivo è un link di invito o l’iscrizione entro il 31 gennaio 2027. Nessun altro su {{productName}} lo vede.
- Il tuo profilo: nome utente, e pseudonimo e bio se li aggiungi. L’avatar disegnato che crei lo conserviamo come elenco delle scelte che hai fatto. Non è mai una foto, e non viene caricato niente.
- Le tue impostazioni: la lingua dell’interfaccia e come vedi il sito (tema, chiaro o notte). Conserviamo anche le categorie e i tag che ti piacciono, e la tua provincia o regione se ne scegli una.
- Il mese del tuo compleanno, se lo aggiungi: solo il mese, mai il giorno o l’anno. Lo vedi solo tu, e lo usiamo solo per farti gli auguri nel mese del tuo compleanno. Puoi toglierlo dalle Impostazioni in qualsiasi momento.
- Quello che crei: storie, capitoli, bozze, commenti, post nei forum, messaggi privati, immagini e disegni. Anche le classificazioni e le etichette che dai alle tue storie.
- Quello che fai: mi piace, account che segui, la tua biblioteca e il punto in cui sei in una storia, e i voti contrari privati (li può vedere solo il nostro team). Le letture si contano come totali al giorno, non come elenco di chi ha letto che cosa. C’è un’eccezione. In una classe che usa i punti, annotiamo quali capitoli dei tuoi compagni hai aperto, perché puoi dare punti solo a un capitolo che hai aperto. Il docente e i compagni non possono vedere quella nota.
- I tuoi giorni di scrittura: quante parole aggiungi ai tuoi capitoli ogni giorno. Conserviamo solo il numero, mai le parole. Nessun altro membro può vederlo.
- Quando ci contatti: messaggi di assistenza, segnalazioni che fai, reclami e richieste sui dati.
- Badge Docente, se ne chiedi uno: il tuo indirizzo email della scuola o la prova che invii. Eliminiamo la prova dopo averla controllata.
- Prova dell’età, solo se te la chiediamo: un documento come un passaporto, una carta d’identità o un certificato di nascita. Una persona del nostro team lo usa per controllare la tua età e per nient’altro. Lo eliminiamo appena decidiamo, al più tardi entro 30 giorni. Se non hai documenti, può aiutarti un genitore o tutore. In quel caso abbiamo il suo indirizzo email, il suo documento d’identità e il tuo certificato di nascita.

Che cosa riceviamo da altri:

- Didit: il risultato della tua verifica dell’età, che è “13 anni o più”, “18 anni o più” o non superata. Riceviamo anche la data e come è stata fatta la verifica (stima da selfie o controllo di una persona). Didit non ci manda mai la foto. Il nostro server legge l’età stimata una volta, per confrontarla con la tua data di nascita, e non la conserva mai.
- Il tuo genitore o tutore, se non hai ancora l’età per dare il consenso nel tuo paese: il suo indirizzo email e la sua risposta. Conserviamo anche la data e la versione di questa informativa che ha visto.
- Google, Microsoft o Discord, se accedi con uno di loro: il tuo indirizzo email. Se lo permetti, riceviamo anche il tuo nome (da Discord, il tuo nome utente). Non ci dicono la tua età.
- Il tuo paese: quando ti iscrivi, lo leggiamo dalla tua connessione a internet e conserviamo solo il codice del paese. In Canada e negli Stati Uniti leggiamo anche la tua provincia o il tuo stato. Ne conserviamo il codice solo se quel posto ha regole proprie sull’età.
- Il tuo fuso orario, per esempio Europe/Stockholm: lo leggiamo dal tuo dispositivo quando usi {{productName}}. Conserviamo solo l’ultimo. Nessun altro membro può vederlo, e le pagine del nostro team non lo mostrano.
- Il tuo indirizzo IP (il numero che identifica la tua connessione a internet): quando crei un account, conserviamo l’indirizzo in una forma illeggibile, per 30 giorni, per la sicurezza. Anche Supabase, che gestisce il nostro accesso, conserva l’indirizzo completo di ogni accesso finché non esci da quel dispositivo. Non usiamo l’indirizzo completo e non lo mostriamo a nessuno, con un’eccezione. Se il nostro team conferma una sospetta immagine sessuale di un minore, conserviamo per la polizia gli indirizzi IP che abbiamo per quell’account. Se un account espulso ha usato lo stesso indirizzo illeggibile negli ultimi 30 giorni, un moderatore guarda il nuovo account. Non blocchiamo nessuno per questo, perché scuole e famiglie condividono le connessioni.
- Come funziona l’app per te: conserviamo una nota ogni volta che l’app chiede qualcosa ai nostri server. Dice che tipo di richiesta era, se è andata a buon fine, il codice di errore e quanto tempo ha richiesto. Dice anche in quale pagina eri, la versione dell’app e, se hai effettuato l’accesso, l’ID del tuo account. Non dice mai che cosa hai inviato o che cosa hai visto. Possono guardarla solo il proprietario e gli amministratori, e registriamo ogni volta che qualcuno guarda le richieste di una persona. Eliminiamo le note dopo 30 giorni.
- Altre persone: segnalazioni su di te o sui tuoi contenuti e, in uno spazio classe, quello che aggiunge il docente.
- Autorità: ordini e richieste che ci mandano.
- Il nostro team: brevi note che i suoi membri si lasciano a vicenda sul tuo account. Per esempio che cosa hai chiesto all’assistenza o che cosa ha controllato un moderatore. Le note contengono fatti e non sono mai pubbliche. Puoi chiedere di vederle.

Il tuo ID utente. Ogni account riceve un ID casuale e permanente che collega tutto quello che crei su {{productName}}. Nessun altro membro lo vede mai. Il nostro team può vederlo, per trovare l’account giusto. Lo trovi nei file dei dati che scarichi.

Che cosa non raccogliamo mai:

- il tuo nome anagrafico;
- la tua posizione esatta;
- i tuoi contatti;
- nessun selfie.

Gli attestati mostrano il tuo pseudonimo o nome utente. Un docente può stampare gli attestati della classe con i nomi veri. Il docente scrive quei nomi al momento della stampa, e noi non li conserviamo.

Gli unici documenti d’identità che abbiamo mai sono prove dell’età, inviate a noi per il controllo di una persona. Li eliminiamo appena decidiamo (vedi “Prova dell’età” più sotto).

Che cosa devi darci. Per creare un account ci servono il tuo indirizzo email, una password o un link di accesso e la tua data di nascita. Se non hai ancora l’età per dare il consenso nel tuo paese, ci serve anche il consenso del tuo genitore o tutore. Senza queste cose non possiamo aprirti un account. Tutto il resto dipende da te.

Verifica dell’età nel Regno Unito, in Australia e in Brasile. Se ti iscrivi da uno di questi paesi, ti serve anche una verifica dell’età con Didit.

## 3. Perché usiamo i tuoi dati

**In breve**

- Per gestire il tuo account e mostrare le tue opere ai lettori.
- Per proteggere le persone, con le verifiche dell’età, il consenso dei genitori e la moderazione, che può comprendere il controllo delle immagini.
- Usiamo i tuoi dati per darti il servizio a cui ti sei iscritto, perché la legge lo richiede, o per tenere {{productName}} sicuro. Alcune funzioni facoltative richiedono il tuo consenso. Ogni uso e il suo motivo sono elencati qui sotto.

**Testo completo**

La legge dice che ci serve un motivo valido, chiamato “base giuridica”, per ogni modo in cui usiamo i tuoi dati. Questi sono i motivi che usiamo:

- Contratto: i dati ci servono per darti quello a cui ti sei iscritto.
- Obbligo legale: una legge ci impone di usare i dati.
- Consenso: tu, o il tuo genitore o tutore, avete detto di sì.
- Legittimo interesse: abbiamo un buon motivo per usare i dati, e i tuoi diritti non prevalgono su di esso. Puoi opporti.
- Interessi vitali: dobbiamo proteggere la vita o la sicurezza di qualcuno.

Ecco ogni uso e il suo motivo.

Gestire il tuo account e mostrare le tue opere. Questo comprende:

- creare il tuo account, e darti Pro gratis se ne hai diritto;
- mostrare le tue storie, i commenti e i post ai lettori ammessi dalle tue impostazioni;
- messaggi, notifiche, la tua biblioteca e le tue impostazioni.

Base giuridica: il contratto tra noi. Sono le cose a cui ti sei iscritto quando hai accettato le Condizioni d’uso (GDPR art. 6, par. 1, lett. b)). Se non hai ancora l’età per dare il consenso nel tuo paese, deve essere d’accordo anche il tuo genitore o tutore.

La tua data di nascita. La usiamo per applicare le regole sull’età nel giorno giusto. Queste regole decidono quali storie puoi vedere e quando si applicano le protezioni per chi ha meno di 18 anni. Dove il tuo paese lo richiede, decidono anche se deve dare il consenso un genitore o tutore. Chiediamo la data completa perché l’anno da solo non ci dice il giorno esatto in cui compi 13, 16 o 18 anni.

Base giuridica: il contratto con te (GDPR art. 6, par. 1, lett. b)) e i nostri obblighi legali di proteggere i minori (GDPR art. 6, par. 1, lett. c); regolamento sui servizi digitali, art. 28).

Verificare la tua età. La legge richiede una vera verifica dell’età nel Regno Unito, in Australia e in Brasile. Se ti iscrivi da uno di questi paesi, Didit verifica la tua età. Conserviamo il risultato, come è stata fatta la verifica e quando. Negli altri paesi non c’è nessun selfie. Usiamo la data di nascita che indichi. Se abbiamo buoni motivi per pensare che sia falsa, ti chiediamo una prova dell’età (Condizioni d’uso, sezione 2).

Base giuridica: il nostro obbligo legale in quei paesi. Per la stima da selfie, è il tuo consenso esplicito sulla schermata di Didit (GDPR art. 9, par. 2, lett. a)).

Prova dell’età. A volte dobbiamo controllare la tua età a mano. Per esempio, una verifica dell’età può non corrispondere alla data di nascita che hai indicato. Oppure possiamo avere buoni motivi per pensare che una data di nascita sia falsa. Allora apriamo una richiesta di assistenza e ti chiediamo una prova dell’età. Finché non decidiamo, puoi solo leggere.

Ti chiediamo una prova dell’età anche se ci dici che la tua data di nascita è sbagliata, se secondo la data del tuo account hai meno di 18 anni e se con quella giusta risulti più grande. Mentre la controlliamo, puoi usare l’account come prima.

Puoi inviare un passaporto, una carta d’identità o un certificato di nascita. Va bene qualsiasi documento ufficiale che mostri la tua data di nascita, perché non tutti alla tua età hanno una carta d’identità. Invia il documento intero, senza parti coperte o tagliate, così possiamo capire se è autentico.

Se non hai documenti, può aiutarti un genitore o tutore. Tu ci dai il suo indirizzo email e noi gli mandiamo un link privato. Lui o lei invia il proprio documento d’identità e il tuo certificato di nascita. Usiamo tutti e due solo per confermare la tua età e che è il tuo genitore o tutore. Le regole di eliminazione qui sotto valgono anche per i suoi file.

Li controlla una persona del nostro team. Guardiamo solo la tua data di nascita e se il documento è autentico. Non copiamo nient’altro dal documento, e lo usiamo solo per confermare la tua età. Eliminiamo il file appena decidiamo, al più tardi entro 30 giorni. Conserviamo solo il risultato, la data e chi ha deciso.

Se correggiamo la tua data di nascita, salviamo la nuova data nel tuo account. Il registro del nostro team conserva la vecchia e la nuova data per 3 anni.

Base giuridica: il nostro obbligo legale di proteggere i minori (GDPR art. 6, par. 1, lett. c); regolamento sui servizi digitali, art. 28) e il contratto con te (GDPR art. 6, par. 1, lett. b)).

Membri iscritti prima del 12 dicembre 2026. Al prossimo accesso ti chiediamo la data di nascita completa. Ti chiediamo anche di confermare l’indirizzo email, se non l’hai fatto. Accanto alla data completa conserviamo l’anno e il mese, perché alcune delle nostre regole sull’età leggono solo quelli.

Consenso di un genitore o tutore sotto l’età per dare il consenso nel tuo paese. Chiederlo, registrarlo e confrontare con esso la richiesta di un genitore. Base giuridica: la legge ci impone di ottenerlo e di poter dimostrare che l’abbiamo ottenuto.

Suggerire autori ad altri lettori. Mostriamo il tuo nome utente o pseudonimo, l’avatar e le storie pubblicate in elenchi come Nuove voci tra gli autori e Autori da seguire. Lo facciamo solo finché “Suggerite me e le mie storie agli altri” è attivo in Impostazioni › Privacy. All’inizio è attivo per gli adulti e disattivato per chi ha meno di 18 anni.

Se non hai ancora l’età per dare il consenso nel tuo paese, deve dire di sì anche il tuo genitore o tutore. È un consenso separato da quello per l’account, e può revocarlo in qualsiasi momento.

Base giuridica: per gli adulti, il nostro legittimo interesse ad aiutare i lettori a trovare autori. Puoi disattivarlo in qualsiasi momento. Per i membri con meno di 18 anni, il tuo consenso, perché lo attivi tu. Sotto l’età per dare il consenso nel tuo paese, anche il consenso del tuo genitore o tutore.

Proteggere le persone. Leggiamo le segnalazioni, moderiamo, avvertiamo, sospendiamo, inviamo motivazioni e gestiamo i reclami. Quando qualcuno segnala qualcosa, o quando apriamo un caso al riguardo in un altro modo, salviamo una copia del testo com’era in quel momento. Se in seguito il testo viene modificato o eliminato, il nostro team può ancora vedere che cosa è stato segnalato. Di una storia salviamo il titolo, la trama e le impostazioni, non i capitoli. Controlliamo anche le immagini quando vengono caricate, finché quel controllo è attivo. Base giuridica: i nostri obblighi legali secondo il diritto dell’UE sulle piattaforme. È anche il nostro legittimo interesse a tenere {{productName}} sicuro, soprattutto per i giovani.

Proteggere chi è in pericolo. Se la vita o la sicurezza di qualcuno è a rischio, possiamo condividere quello che serve con la polizia o i servizi di emergenza. Base giuridica: il nostro obbligo legale di segnalare le minacce alla vita o alla sicurezza, e la protezione degli interessi vitali di qualcuno.

Indirizzi IP per la polizia. Se il nostro team conferma una sospetta immagine sessuale di un minore, conserviamo gli indirizzi IP che abbiamo per quell’account, perché la polizia possa trovare chi li ha usati. Base giuridica: il nostro legittimo interesse a proteggere i minori.

Account chiusi con un’espulsione. Nascondiamo l’account e tutto quello che contiene a tutti tranne che al nostro team. Lo conserviamo come prova per 12 mesi, per poter rispondere a un reclamo. Conserviamo anche una forma illeggibile dell’indirizzo email, perché non si possa usare per iscriversi di nuovo finché dura l’espulsione.

Quando chiudiamo il tuo account, ti mandiamo per email un link a una copia dei tuoi dati, con dentro le tue storie. Non devi chiederla. Di quello che hai creato, lasciamo fuori solo ciò che è illegale condividere. Ti diciamo che cosa abbiamo lasciato fuori e perché. La copia non contiene nemmeno i dati su altre persone, le nostre note interne né alcuni dati di sicurezza e protezione. Mancano in ogni download dei dati. Se la legge o un caso di polizia ci fa aspettare, mandiamo la copia più tardi. Se non hai mai confermato il tuo indirizzo email, scrivici da quell’indirizzo e ti mandiamo il link. Il link funziona per un massimo di 7 giorni. Se non funziona più, chiedicene uno nuovo. Base giuridica per la copia: il nostro contratto con te, le Condizioni d’uso.

Eliminiamo le tue storie, i commenti, i post nei forum, i messaggi e il profilo 12 mesi dopo l’inizio dell’espulsione. Ti scriviamo per email 30 giorni prima. La sezione 5 indica due casi in cui li eliminiamo dopo 30 giorni. Se ci chiedi di eliminarli prima, ti mandiamo prima la copia e li eliminiamo entro un mese dalla tua richiesta. Dopo averli eliminati non possiamo recuperarli, nemmeno se il tuo reclamo viene accolto. Conserviamo più a lungo l’espulsione, il caso che la riguarda e l’indirizzo email illeggibile. Conserviamo anche i dati che la sezione 5 elenca con un termine proprio. Se la legge ci impone di conservare qualcosa più a lungo, conserviamo solo quello.

Se togliamo l’espulsione, eliminiamo l’indirizzo illeggibile e tu puoi eliminare l’account. Puoi opporti a quello che conserviamo. In quel caso una persona esamina i tuoi motivi e ti risponde. Base giuridica per quello che conserviamo: il nostro legittimo interesse a tenere fuori le persone espulse e a mostrare perché abbiamo chiuso l’account.

Ordini delle autorità. Eseguire gli ordini di rimozione e altri ordini, e conservare i contenuti rimossi come la legge richiede. Base giuridica: obbligo legale.

Sicurezza e lotta allo spam. Indirizzi IP illeggibili, l’indirizzo IP di ogni accesso, limiti agli accessi e limiti contro lo spam. Base giuridica: il nostro legittimo interesse a tenere sicuri gli account e {{productName}}.

Tenere l’app in funzione. Il registro delle richieste dell’app (vedi sopra), per trovare e correggere i guasti e per ricostruire un problema che ci segnali. Base giuridica: il nostro legittimo interesse ad avere un’app che funziona.

Il tuo paese. Non te lo chiediamo. Lo leggiamo dalla tua connessione quando crei l’account, e non leggiamo mai la tua posizione esatta. Stabilisce le età che valgono per te: l’età per iscriverti, e l’età sotto la quale deve dare il consenso un genitore o tutore. Lo usiamo anche per nascondere le storie che non sono disponibili dove ti trovi. E contiamo letture, mi piace, commenti e membri per paese, come totali.

Base giuridica: il nostro obbligo legale di applicare le regole sull’età del posto in cui vivi. Per gli altri usi, è il nostro legittimo interesse a rispettare il diritto d’autore e a mostrare che cosa è popolare in ogni paese.

La tua provincia o il tuo stato, solo in Canada e negli Stati Uniti. Alcune province e alcuni stati hanno regole proprie sull’età (vedi “Età per paese”). Quando crei l’account lì, leggiamo la tua provincia o il tuo stato dalla tua connessione, così si applicano le età giuste. Non leggiamo mai la tua posizione esatta. Conserviamo questo dato solo se quel posto ha regole proprie sull’età, e non lo usiamo per nient’altro.

A volte non riusciamo a capire in quale provincia o stato ti trovi. Allora si applicano le età più severe di quel paese:

- in Canada, deve dare il consenso un genitore o tutore se hai meno di 14 anni;
- negli Stati Uniti, non puoi iscriverti se hai meno di 14 anni. Deve dare il consenso un genitore o tutore se hai meno di 18 anni.

Se abbiamo sbagliato, scrivici e lo correggiamo. Base giuridica: il nostro legittimo interesse a rispettare le leggi sull’età del posto in cui vivi e a proteggere i minori.

Risponderti. Rispondiamo alle richieste di assistenza e alle richieste sui dati. Base giuridica per l’assistenza: il contratto tra noi (GDPR art. 6, par. 1, lett. b)). Base giuridica per le richieste sui dati: il nostro obbligo legale di rispondere alle richieste sui tuoi dati.

Badge Docente e attestati. Controllare che insegni, e stampare attestati con il tuo pseudonimo o nome utente. Base giuridica: il tuo consenso per il badge Docente; il contratto con te per gli attestati (GDPR art. 6, par. 1, lett. b)).

Conservare i post nei forum dopo l’eliminazione di un account. Perché le conversazioni si capiscano ancora, i post restano con il nome “Account eliminato”. Base giuridica: il nostro legittimo interesse a mantenere leggibili le discussioni. Puoi chiederci di togliere le informazioni personali che contengono.

Conservare documentazione in caso di controversia. Conservare segnalazioni e decisioni per un tempo limitato dopo la loro chiusura. Base giuridica: il nostro legittimo interesse a poter mostrare che cosa è successo se una decisione viene contestata.

Contare che cosa funziona. Contiamo queste cose come totali, senza cookie e senza tracciare nessuno:

- opere, capitoli e commenti pubblicati;
- letture e capitoli finiti;
- iscrizioni, membri attivi e lettori che tornano;
- persone che aggiungono parole ai loro capitoli, e quante parole aggiungono in tutto;
- minuti passati nell’app e a leggere.

Per contare i membri attivi conserviamo una data per ogni membro: l’ultimo giorno in cui hai usato l’app. Ogni nuovo giorno sostituisce quello vecchio, quindi questa data non diventa mai un elenco di giorni o di pagine. Eliminiamo la data 35 giorni dopo la tua ultima visita.

Per contare chi scrive e le parole usiamo i giorni di scrittura di tutti i membri. Conserviamo solo i totali, e i totali non mostrano mai chi ha scritto. Possiamo mostrare i totali di un mese sulle nostre pagine, ma solo se in quel mese hanno scritto almeno cinque membri.

Contiamo anche quanti membri ha ogni paese. Possiamo mostrare quel totale nelle nostre pagine, solo per i paesi con cinque membri o più. Il totale comprende membri di ogni età e non mostra mai il nome o l’età di nessuno.

Base giuridica: il nostro legittimo interesse a sapere come va {{productName}} e a mostrarlo.

Eliminare gli account che nessuno usa. Per questo conserviamo una seconda data, separata da quella qui sopra: l’ultimo giorno in cui hai effettuato l’accesso o usato l’app. Ogni nuovo giorno sostituisce quello vecchio. Conserviamo questa data finché hai un account. Se nessuno usa un account, succede questo:

- mandiamo per email un promemoria una volta all’anno, e ogni 3 mesi nel quinto anno;
- dopo 5 anni, ti scriviamo per email che l’account si chiude entro 30 giorni;
- il giorno in cui si chiude, mandiamo per email un link per scaricare una copia dei tuoi dati. Il link funziona per 14 giorni da quel giorno, e devi accedere per usarlo;
- poi eliminiamo l’account e tutto quello che contiene, nello stesso modo di quando lo elimini tu.

Per conservare l’account, accedi e usa il sito in qualsiasi momento prima di allora. Scaricare la copia da solo non basta a conservarlo. Base giuridica: conserviamo i dati personali solo finché servono (GDPR art. 5, par. 1, lett. e)).

L’archivio delle storie. Quando eliminiamo un account non usato, conserviamo le sue storie, i capitoli e lo Story Atlas (non le immagini) in un archivio privato per altri 5 anni. Lo facciamo perché chi le ha scritte possa riaverle. Nessuno legge l’archivio, nemmeno il nostro team. Quando elimini tu il tuo account, non archiviamo niente.

Insieme alle storie conserviamo quello che ci permette di riconoscere chi le ha scritte: l’anno di nascita, lo pseudonimo e il nome utente. Conserviamo anche una forma illeggibile dell’indirizzo email (un hash), mai l’indirizzo stesso.

Per riavere le storie, apri un nuovo account con lo stesso indirizzo email e confermalo. Poi indica l’anno di nascita, più lo pseudonimo, il nome utente o il titolo di una storia. Tre tentativi sbagliati bloccano il modulo per un giorno.

Eliminiamo l’archivio dopo 5 anni. Lo eliminiamo prima se le storie vengono recuperate, se ce lo chiedi o se {{productName}} chiude. Base giuridica per l’archivio: il legittimo interesse nostro, e di chi ha scritto le storie, a non perdere la sua opera (GDPR art. 6, par. 1, lett. f)). Puoi opporti in qualsiasi momento.

Suggerimenti in base alla lettura. Quando finisci una storia, può contare per “Storie simili a questa”. Questo elenco mostra storie che almeno 5 degli stessi lettori hanno finito. Usa totali senza nomi. La pagina Leggi mostra anche “Perché hai letto”, in base alle storie che hai finito. È attivo per gli adulti e disattivato per chi ha meno di 18 anni. Puoi disattivarlo o attivarlo in Impostazioni › Privacy. Base giuridica: il nostro legittimo interesse. Per i membri con meno di 18 anni, è una loro scelta attivarlo.

Il tuo fuso orario e i tuoi giorni di lettura. Usiamo il tuo fuso orario per le ore di silenzio, i promemoria, gli orari nelle email e il tuo grafico di lettura. Non lo usiamo per nient’altro. Se non lo conosciamo, usiamo il fuso orario principale del tuo paese. Se ci chiedi di contare i tuoi giorni di lettura, consecutivi o no, conserviamo anche i minuti che leggi ogni giorno, il tuo obiettivo giornaliero e l’ora del tuo promemoria. Nessun altro membro può vederli. Base giuridica: il contratto con te. Per le ore di silenzio che proteggono i membri con meno di 18 anni, è il nostro legittimo interesse a lasciarli riposare di notte.

I tuoi giorni di scrittura. Ti mostriamo i giorni in cui hai scritto e a che punto sei nel tuo mese di scrittura. Base giuridica: il contratto con te.

Chi scrive in questo momento. Il tuo avatar può comparire nella riga “Chi scrive in questo momento” della home page se:

- hai 18 anni o più;
- il tuo profilo è aperto a tutti;
- hai salvato o pubblicato un capitolo negli ultimi 7 giorni.

Ogni volto porta a un profilo. La riga non mostra mai che cosa sta scrivendo qualcuno, e il numero accanto è un totale. Quando nessuno ha scritto, la riga non compare. Le persone che hai bloccato non ti vedono mai lì. Non mostriamo mai nessuno con meno di 18 anni.

È attivo per gli adulti. Puoi disattivarlo in qualsiasi momento in Impostazioni › Privacy (“Mostrami in Chi scrive in questo momento”). Per questo non conserviamo niente di nuovo, a parte quella scelta. Base giuridica: il nostro legittimo interesse a mostrare che qui scrivono persone reali. Puoi opporti disattivandolo.

Passkey. Una passkey ti permette di accedere con l’impronta, il volto o il blocco schermo invece che con una password. Se ne aggiungi una, conserviamo solo la sua chiave pubblica e un nome per riconoscerla. La chiave pubblica è un codice che ci permette di controllare che sei tu, e non si può usare per accedere. Il nome ti serve per distinguere le tue passkey. L’impronta, il volto o il blocco schermo non lasciano mai il tuo dispositivo.

Link e codici di accesso. Se accedi con un link o un codice, lo mandiamo per email all’indirizzo del tuo account tramite Brevo. Funziona una volta sola e scade dopo un’ora.

Dove ci basiamo sul legittimo interesse, puoi opporti, come spiega “I tuoi diritti”.

Revocare il consenso. Ci basiamo sul tuo consenso solo per funzioni facoltative. Puoi revocarlo in qualsiasi momento scrivendo a {{privacyEmail}} o tramite Contattaci. Quello che abbiamo fatto prima della revoca resta lecito. Perché smettiamo di usare i tuoi dati per gestire il tuo account, elimina l’account.

Sotto l’età per dare il consenso nel tuo paese. Il posto in cui vivi stabilisce da quale età puoi dare da solo il consenso all’uso dei tuoi dati. È di 16 anni in Romania. “Età per paese” elenca gli altri paesi. Sotto quell’età deve dare il consenso anche un genitore o tutore. Gli mandiamo un link per email. Finché non dà il consenso, puoi solo leggere. Un genitore o tutore può revocare il consenso in qualsiasi momento. Da allora puoi solo leggere, e diciamo a tutti e due che cosa succede dopo.

Protezioni per chi ha meno di 18 anni. Se hai meno di 18 anni, le tue impostazioni partono dalle scelte più riservate. Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni. Se hai 16 o 17 anni, i messaggi degli adulti sono disattivati a meno che tu non li attivi, e puoi farlo solo tu. Niente su {{productName}} dice a un adulto quanti anni hai. Non ricevi email di marketing, e per le notifiche valgono ore di silenzio.

Decisioni automatiche. Non lasciamo mai che sia solo un computer a prendere su di te una decisione con effetti giuridici o altrettanto seri. Alcune cose sono in parte automatiche, e c’è sempre una persona a disposizione:

- La verifica dell’età. La stima da selfie di Didit decide in quale fascia d’età sei. Se il risultato è sbagliato, puoi chiedere a qualcuno del nostro team di controllare la tua età. Può chiederti una prova dell’età.

Che cosa non facciamo mai. Non vendiamo i tuoi dati. Non li usiamo per scegliere la pubblicità, per nessuno. Solo “Perché hai letto” ti dà suggerimenti in base alle storie che hai finito. “Storie simili a questa” usa solo totali senza nomi. Un solo interruttore impedisce a tutti e due di usare le storie che finisci (vedi “Suggerimenti in base alla lettura”).

## 4. Chi altro vede i tuoi dati

**In breve**

- Didit, per la verifica dell’età.
- Le società che ospitano {{productName}} e mandano le nostre email, ognuna con un contratto con noi. La maggior parte è nell’UE.
- Non usiamo i tuoi dati per scegliere la pubblicità.

**Testo completo**

Altre persone su {{productName}}. I lettori ammessi dalle tue impostazioni e dalle classificazioni vedono quello che pubblichi, con il tuo pseudonimo o nome utente. Le persone a cui scrivi vedono i tuoi messaggi. I membri di uno spazio o di una classe vedono quello che pubblichi lì, e il docente vede quello che condividi con la classe. Se sei una persona adulta e non l’hai disattivato, chi visita il sito può vedere che stai scrivendo in questo momento (sezione 3). Lì non vede mai che cosa scrivi.

Chi scrive vede i propri lettori solo come totali. Sotto i cinque lettori vede “meno di 5”. Nessun altro vede il tuo indirizzo email, la tua età, la tua data di nascita o il risultato della verifica dell’età.

Motori di ricerca e strumenti di IA. I motori di ricerca e gli strumenti di IA, come la ricerca con IA, possono aprire due cose, così le persone possono trovarle:

- le pagine di presentazione delle storie pubblicate (titolo, pseudonimo, trama e tag);
- i profili dei membri dai 18 anni in su.

Quelle società conservano e usano quello che leggono secondo le proprie regole. Non possono aprire il testo dei tuoi capitoli, i profili dei membri con meno di 18 anni, i tuoi messaggi o le tue liste di lettura. Non diamo mai i tuoi testi a nessuno per addestrare l’IA. Base giuridica: il nostro legittimo interesse ad aiutare i lettori a trovare storie e autori (GDPR art. 6, par. 1, lett. f)).

Il nostro team. Può vedere i tuoi dati solo chi nel team ne ha bisogno per il proprio lavoro. Registriamo quando qualcuno apre qualcosa di delicato, come il tuo indirizzo email completo, un messaggio segnalato, un’immagine trattenuta o la tua prova dell’età. Il team legge i messaggi privati solo quando fanno parte di una segnalazione o quando la legge lo richiede. Quando una persona controlla la tua età, vede la tua data di nascita e l’eventuale prova dell’età che invii. Nessun altro nel nostro team le vede.

Società che lavorano per noi. Queste società trattano i dati secondo le nostre istruzioni, con un contratto che li protegge (un accordo sul trattamento dei dati). Solo Didit usa alcuni dati anche per uno scopo proprio, e la sua riga qui sotto dice quale:

- Didit (verifica dell’età). Il nostro contratto è con Didit Identity, Inc., una società degli Stati Uniti. La verifica avviene nell’UE (Irlanda) e viene conservata lì. Didit tratta il selfie per verificare la tua età e conserva solo quello che il nostro contratto permette. Didit usa anche alcuni dati delle verifiche per prevenire le frodi, in una forma che nasconde chi sei. Di quell’uso è responsabile Didit, non noi.
- Supabase (il nostro database, l’accesso e l’archiviazione dei file), nell’UE (Irlanda).
- Cloudflare (hosting del sito, tramite Cloudflare Pages), una società statunitense che aderisce al Data Privacy Framework UE-USA.
- Brevo (invio delle nostre email), nell’UE.
- Google Workspace (la nostra casella di posta). Google riceve le email che ci mandi. Aderisce al Data Privacy Framework UE-USA.

- Cloudflare Workers AI (ricerca intelligente). Quando cerchi, Cloudflare trasforma in numeri le parole che cerchi. Fa lo stesso con i titoli, le trame e i tag pubblici delle storie. Questo ci permette di trovare storie che dicono la stessa cosa, anche quando le parole sono diverse o scritte male. Cloudflare lo fa solo per noi, non conserva niente e non usa mai questi dati per l’addestramento. Per la ricerca non mandiamo mai il testo dei capitoli, i messaggi privati o qualcosa che ti riguarda. Cloudflare aderisce al Data Privacy Framework UE-USA.
- Cloudflare Workers AI (traduzione delle segnalazioni). Quando i nostri moderatori non sanno leggere la lingua di una segnalazione, possono far tradurre il testo da una macchina. Cloudflare riceve il testo segnalato, le note di chi lo ha segnalato e l’eventuale reclamo. Se viene segnalato un messaggio privato, riceve anche fino a cinque messaggi precedenti. Non aggiungiamo nomi utente, ma il testo può contenere nomi scritti dalle persone. Cloudflare lo fa solo per noi e non usa mai questi testi per l’addestramento. Non conserva il testo, a meno che la legge o le sue stesse condizioni lo richiedano. La decisione la prende sempre una persona. Cloudflare aderisce al Data Privacy Framework UE-USA.

Servizi che scegli di usare. Quando accedi con Google, Microsoft o Discord, quella società riceve dati secondo le proprie regole sulla privacy. Non si carica niente da loro finché non premi il loro pulsante.

Scuole. Se sei in uno spazio classe, la scuola riceve le informazioni che il docente gestisce per la classe, come voti e commenti.

Il tuo genitore o tutore. Se non hai ancora l’età per dare il consenso nel tuo paese, riceve la richiesta di consenso e può chiedere i tuoi dati per tuo conto.

Autorità. Condividiamo dati con le autorità solo quando la legge lo richiede, o quando la vita o la sicurezza di qualcuno è a rischio. Possono essere la polizia, le procure, i tribunali, PTS (che dal 1º gennaio 2027 si chiama Digitaliseringsmyndigheten), IMY o altre.

Consulenti. I nostri avvocati e commercialisti, quando ne hanno bisogno per consigliarci, con un obbligo di riservatezza.

Dati fuori dall’UE. La maggior parte dei tuoi dati resta nell’UE. Cloudflare aderisce al Data Privacy Framework UE-USA, un insieme di regole sulla protezione dei dati a cui le società statunitensi si impegnano. Mandiamo dati fuori dall’UE solo in due casi:

- la Commissione europea ha deciso che il paese protegge i dati in modo adeguato;
- la società ha firmato le clausole contrattuali tipo della Commissione, che sono regole fisse per proteggere i dati.

Puoi chiederci una copia di queste garanzie a {{privacyEmail}}.

Verifiche dell’età fuori dall’UE. Didit è una società degli Stati Uniti, ma esegue la verifica dell’età nell’UE (Irlanda). Alcuni fornitori di Didit, per esempio per le email e le segnalazioni di errori, sono negli Stati Uniti. Quando trattano dati personali, Didit usa il Data Privacy Framework UE-USA o le clausole contrattuali tipo della Commissione.

Pubblicità. Non usiamo i tuoi dati per scegliere la pubblicità, per nessuno.

## 5. Per quanto tempo conserviamo i dati

**In breve**

- Ogni tipo di dato ha il proprio termine, elencato qui sotto. Le segnalazioni si conservano per 3 anni dopo la chiusura.
- Quando elimini l’account, eliminiamo i tuoi dati e le tue storie, tranne quello che la legge ci impone di conservare e i dati sulla protezione delle persone elencati più avanti. I tuoi post nei forum restano, con il nome “Account eliminato”.
- Se nessuno usa un account per 5 anni, ti scriviamo per email e lo chiudiamo 30 giorni dopo. Lo eliminiamo nello stesso modo 14 giorni dopo la chiusura. Le sue storie restano in un archivio privato per altri 5 anni.

**Testo completo**

Conserviamo i dati solo finché ci servono. Poi i nostri sistemi li eliminano in automatico.

Il tuo account

- Dati dell’account e del profilo: finché hai un account. Quando elimini l’account, lo disattiviamo subito e lo eliminiamo definitivamente dopo 14 giorni, a meno che tu non cambi idea.
- I contenuti e il profilo di un account chiuso con un’espulsione: 12 mesi dopo l’inizio dell’espulsione (30 giorni nei due casi qui sotto), o entro un mese se ci chiedi di eliminarli. Finché è aperto un reclamo, un caso o l’ordine di un’autorità, aspettiamo con gli elementi che ne sono oggetto. Se l’espulsione è precedente a questa versione dell’informativa, i 12 mesi partono dal giorno in cui questa versione viene pubblicata.
- L’espulsione, il caso che la riguarda e l’indirizzo email illeggibile: 3 anni dopo l’inizio dell’espulsione, o dopo che abbiamo deciso il tuo reclamo se è successivo. Se abbiamo confermato un’immagine sessuale di un minore, 5 anni. Se abbiamo chiuso l’account solo perché non hai inviato una prova dell’età, 12 mesi. Poi li eliminiamo.
- La registrazione che hai accettato le Condizioni d’uso e questa informativa, con la versione e la data: la conserviamo dopo l’eliminazione del tuo account, come prova. La eliminiamo quando nessuno può più far valere pretese legali al riguardo.
- Il tuo ID utente non viene mai dato a nessun altro, nemmeno dopo l’eliminazione del tuo account.
- Iscrizioni mai completate: se non confermi la tua email, te lo ricordiamo dopo 7 giorni. Dopo 30 giorni eliminiamo l’account e tutto quello che contiene.
- In un paese dove la legge richiede la verifica dell’età, eliminiamo l’account e tutto quello che contiene se nessuna verifica viene superata entro 14 giorni e non hai inviato una prova dell’età. Se hai scritto qualcosa su {{productName}}, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Negli altri paesi, se ti chiediamo una prova dell’età perché pensiamo che la tua data di nascita sia falsa e non la invii entro 14 giorni, chiudiamo l’account. Eliminiamo l’account, l’espulsione e l’indirizzo email illeggibile dopo 12 mesi. Eliminiamo l’account e tutto quello che contiene anche se un genitore o tutore non dà il consenso entro 14 giorni. Anche qui, se hai scritto qualcosa, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Se un genitore o tutore dice di no, lo eliminiamo subito.
- Per un account che abbiamo chiuso noi, eliminiamo i contenuti e il profilo dopo 30 giorni in due casi. Non si tratta dei nuovi account che aspettano la risposta di un genitore o tutore: per quelli valgono i 14 giorni di cui sopra. O abbiamo buoni motivi per pensare che tu non abbia l’età per iscriverti nel tuo paese, o un genitore o tutore deve dare il consenso e non l’ha dato. Prima ti mandiamo la copia.
- I 14 giorni per la verifica dell’età partono da quando ti iscrivi. Ripartono se ti trasferisci in un paese dove la legge richiede la verifica, o quando ti chiediamo una prova dell’età. Se la prova la invia un genitore o tutore, aspettiamo la scadenza del suo link.
- Se non hai l’età per iscriverti nel tuo paese, non conserviamo niente di quello che hai scritto.

Verifica dell’età

- Il risultato, il metodo e la data: finché hai un account.
- Il collegamento temporaneo tra il tuo account e la tua sessione Didit: eliminato appena arriva il risultato.
- Presso Didit: eliminiamo la verifica, con la foto, appena abbiamo il risultato. Didit elimina quello che resta al più tardi dopo 30 giorni.

Consenso di un genitore o tutore

- La registrazione del consenso: finché esiste l’account. Dice chi ha dato il consenso, quando, a quale email è stata mandata la richiesta e quale versione di questa informativa ha visto.

Quello che crei

- Storie, capitoli, commenti e immagini: finché non li elimini, o finché non viene eliminato il tuo account. Quello che elimini viene tolto dai nostri sistemi entro 30 giorni. La copia di un testo segnalato può restare più a lungo (vedi “Protezione” più sotto).
- Post nei forum: restano dopo l’eliminazione del tuo account, con il nome “Account eliminato”, finché non li rimuove un moderatore o lo spazio.
- Punti di classe, e la nota di quali capitoli hai aperto lì: eliminati 30 giorni dopo che la classe è stata archiviata, o quando lasci la classe.
- Messaggi privati: eliminati quando tutte e due le persone hanno eliminato la conversazione.
- Copie nei backup: sovrascritte entro 30 giorni.

Protezione

- Segnalazioni, compresi il nome e l’email di chi ha segnalato: 3 anni dopo la chiusura della segnalazione, poi eliminate.
- Decisioni di moderazione, motivazioni e reclami: 3 anni dopo la chiusura del caso, poi eliminati.
- La copia di un testo segnalato, com’era quando qualcuno lo ha segnalato o quando è stato aperto il caso: se abbiamo preso un provvedimento, 3 anni dopo la chiusura del caso. Se non abbiamo preso alcun provvedimento, 6 mesi dopo la chiusura del caso, o fino alla nostra decisione su un reclamo, se arriva più tardi. Poi la eliminiamo. Conserviamo la copia anche se modifichi o elimini il testo o il tuo account. I messaggi privati segnalati, le espulsioni, i casi di protezione dei minori e i contenuti terroristici hanno termini propri in questo elenco.
- Messaggi privati segnalati, con un massimo di 20 messaggi prima di ognuno: 3 anni dopo la nostra decisione, poi eliminati.
- Contenuti rimossi dopo un ordine di rimuovere contenuti terroristici: conservati per 6 mesi, come la legge richiede, a meno che un’autorità non chieda un periodo più lungo.
- Contenuti oggetto di una causa aperta: conservati finché la causa non finisce.
- Prove conservate per la polizia in un caso di protezione di un minore: finché servono per il caso alla polizia o a un tribunale. Poi le eliminiamo.
- Note che il nostro team lascia sul tuo account: 3 anni da quando è stata scritta ogni nota. Conserviamo per lo stesso tempo il registro di quello che ha fatto il nostro team.
- Una sospetta immagine sessuale di un minore: eliminiamo subito l’immagine e non la conserviamo mai. Conserviamo le prove per 5 anni. Le prove sono il caso, l’account e quando l’immagine è stata caricata e trovata. Comprendono anche l’impronta del file (un hash SHA-256, un codice calcolato dal file) e una breve descrizione scritta da un moderatore per la polizia. Le conserviamo più a lungo solo se la polizia le chiede entro quel tempo. Gli indirizzi IP hanno un termine proprio, sotto “Sicurezza” più avanti. Se in seguito scopriamo che l’immagine non mostrava questo, eliminiamo subito le prove, insieme agli indirizzi IP. Le conserviamo solo se la polizia le ha chieste. Se abbiamo già informato la polizia, le diciamo anche che la nostra decisione era sbagliata.

Sicurezza

- Il registro delle richieste dell’app: 30 giorni.
- L’indirizzo IP completo che Supabase conserva per un accesso: finché non esci da quel dispositivo. Una sospetta immagine sessuale di un minore è l’eccezione (qui sotto).
- Indirizzi IP illeggibili: eliminati dopo 30 giorni. Una sospetta immagine sessuale di un minore è l’eccezione (qui sotto).
- Indirizzi IP conservati per la polizia, quando il nostro team conferma una sospetta immagine sessuale di un minore: conserviamo questi indirizzi IP, completi e illeggibili, per 12 mesi. Li conserviamo più a lungo solo se la polizia li chiede entro quel tempo. Può vederli solo chi nel team si occupa della protezione dei minori.
- L’elenco dei dispositivi da cui hai effettuato l’accesso: un dispositivo ci resta finché non esci da lì o non esci da tutti. L’elenco sparisce quando elimini l’account.

Richieste e assistenza

- I file per scaricare i tuoi dati: eliminati 7 giorni dopo che sono pronti.
- Registrazioni delle richieste sui dati: 3 anni dopo la chiusura della richiesta. Dicono che cosa è stato chiesto, quando, come abbiamo controllato chi lo chiedeva e che cosa abbiamo mandato. Non comprendono i file.
- Richieste di assistenza: 2 anni dopo la chiusura della richiesta.

Funzioni facoltative

- Prova per il badge Docente: eliminata appena l’abbiamo controllata. Conserviamo solo come hai fatto la richiesta, la nostra decisione, la data e chi ha deciso.
- Prova dell’età: eliminata appena abbiamo deciso, al più tardi entro 30 giorni. Conserviamo solo il risultato, la data e chi ha deciso. Se ti ha aiutato un genitore o tutore, eliminiamo il suo indirizzo email e il link entro 30 giorni da quando il link è stato usato o è scaduto.
- Il tuo fuso orario: solo l’ultimo, finché non viene eliminato il tuo account.
- I tuoi giorni di lettura: i minuti di ogni giorno vengono eliminati dopo 14 giorni. Se disattivi il conteggio, eliminiamo subito i minuti, l’obiettivo e l’ora del promemoria.
- I tuoi giorni di scrittura: 400 giorni. Se il tuo account viene eliminato prima, li eliminiamo insieme all’account.
- Attestati: eliminati quando viene eliminato il tuo account. Il codice dell’attestato mostra allora “non più disponibile”.

Documenti che la legge ci impone di conservare

- Fatture e documenti contabili, se sponsor o scuole ci pagano: 7 anni dopo la fine dell’anno a cui si riferiscono. Lo richiede la legge svedese sulla contabilità.

## 6. I tuoi diritti

**In breve**

- Vedi i tuoi dati e scarica una copia completa dalle Impostazioni. Puoi aprirla in altre app. Ricevi anche le tue storie come file Word.
- Correggili, eliminali o opponiti a come li usiamo.
- Presenta un reclamo a IMY, l’autorità svedese per la protezione dei dati, o a quella del posto in cui vivi.

**Testo completo**

Hai questi diritti sui tuoi dati. Esercitarli è gratis.

- Vedere i tuoi dati e averne una copia. Nelle Impostazioni puoi scaricare tutto quello che hai messo su {{productName}}, più i dati del tuo account e il tuo ID utente. Altre app possono leggere il file. Puoi anche scaricare le tue storie come file Word, uno per storia o tutte insieme.
- Portare i tuoi dati altrove. Lo stesso download ti dà i tuoi dati in una forma che puoi trasferire a un altro servizio.
- Correggerli. Puoi cambiare da te la maggior parte delle cose nelle Impostazioni. Per tutto il resto, chiedi a noi.
- Eliminarli. Puoi eliminare l’account e i suoi dati dalle Impostazioni, su qualsiasi dispositivo o sul sito. Puoi anche eliminare singole storie, commenti e post in qualsiasi momento.
- Limitare come li usiamo, per esempio mentre controlliamo un tuo reclamo.
- Opporti a come li usiamo, dove ci basiamo sul nostro legittimo interesse. Smetteremo, a meno che non abbiamo motivi forti che la legge accetta.
- Revocare il consenso in qualsiasi momento. Vedi “Perché usiamo i tuoi dati”.
- Chiedere che una persona riesamini qualsiasi decisione presa con uno strumento automatico.

Come chiedere. Usa le Impostazioni, Contattaci o {{privacyEmail}}. Rispondiamo entro un mese. Se una richiesta è complessa, possono servirci fino a due mesi in più. Te lo diremo entro il primo mese.

Se fai la richiesta da fuori del tuo account, prima controlliamo che tu sia chi dici di essere. Mandiamo un link all’indirizzo email del tuo account o ti chiediamo di accedere. Non mandiamo mai i tuoi dati a nessun altro indirizzo.

Se non hai ancora l’età per dare il consenso nel tuo paese. Puoi scaricare i tuoi dati dal tuo account. Anche un genitore o tutore può chiederli per tuo conto; prima controlliamo che corrisponda alla registrazione del consenso.

Reclami. Se pensi che abbiamo sbagliato qualcosa, dillo prima a noi, se puoi. Puoi sempre presentare un reclamo a Integritetsskyddsmyndigheten (IMY), l’autorità svedese per la protezione dei dati (imy.se). Puoi anche presentarlo all’autorità del posto in cui vivi o lavori, per esempio ANSPDCP in Romania (dataprotection.ro).

## 7. Cookie e memoria del dispositivo

**In breve**

- Nessun cookie di tracciamento.
- Conserviamo sul tuo dispositivo solo quello che serve all’app per funzionare, per esempio per non farti uscire dall’account. Per questo non c’è un banner dei cookie.

**Testo completo**

Non usiamo cookie di tracciamento, e non permettiamo a nessun altro di tracciarti attraverso {{productName}}.

Che cosa conserviamo sul tuo dispositivo. Solo quello che serve a {{productName}} per funzionare, perché hai chiesto di usarlo. Niente di tutto questo è un cookie. Il tuo accesso e le risposte che dai prima di aprire alcune storie vanno ai nostri server con ogni richiesta, così sappiamo che cosa mostrarti. Il resto rimane sul tuo dispositivo finché non lo invii, o finché non lo salviamo nel tuo account:

- auth-session: mantiene attivo il tuo accesso. Finché non esci.
- interface-language: la lingua che hai scelto. Finché non la cambi.
- theme-preference, theme-look-choice e theme-shown-look: modalità chiara o notte e l’aspetto che hai scelto, così la pagina si apre già così. Finché non li cambi.
- high-contrast e less-motion: le tue scelte di visualizzazione. Finché non le cambi.
- tmc-reading-settings: le tue impostazioni di lettura, come dimensione del testo e carattere. Finché non le cambi.
- story-reading-language: l’edizione linguistica che hai scelto per una storia. Finché non cancelli la memoria del browser.
- remembered-… (un elemento per ogni tipo di punto): dove eri in una storia o nel suo Story Atlas, così si riapre lì. Conserviamo al massimo 200 punti per ogni tipo. Finché non cancelli la memoria del browser.
- recent-searches: le tue ultime ricerche, che vedi solo tu. Finché non le cancelli.
- story-list-sort: come hai ordinato un elenco di storie. Eliminato quando chiudi la scheda.
- path-after-sign-up: la pagina a cui riportarti dopo l’iscrizione. Eliminato quando ci torni.
- visitor-said-adult: che hai detto di avere 18 anni o più prima di aprire una storia 18+ senza aver effettuato l’accesso. Finché non cancelli la memoria del browser.
- forum-thread-draft:… e writing-drafts: una discussione del forum o un capitolo che non hai finito di inviare. Se cade la connessione, non si perde niente. Eliminati quando ci arrivano.
- tmc-atlas-visits, atlas-storyline-view e atlas-tree-swipe-seen: quali suggerimenti dello Story Atlas hai visto e la vista che hai scelto. Finché non cancelli la memoria del browser.
- website-content:…: l’ultima copia di una pagina del sito che hai aperto, mostrata se la pagina non riesce a caricarsi. Finché non la sostituisce una copia più recente.
- reader-counted-chapters, forum-counted-threads e tmc-atlas-visit-counted: che questa visita ha già contato un capitolo, una discussione o una visita allo Story Atlas. Così non contiamo niente due volte. Eliminati quando chiudi la scheda.
- closed-notices: gli avvisi che hai chiuso in cima alla pagina. Finché non cancelli la memoria del browser.
- offer-banner-hidden: l’offerta che hai chiuso in cima alla pagina. Finché non cancelli la memoria del browser.
- joinPrompt.visit e joinPrompt.notNow: se ti abbiamo già chiesto di iscriverti, e che hai risposto “Non adesso”. Così non te lo chiediamo troppo spesso. Il primo viene eliminato quando chiudi la scheda. Il secondo resta finché non cancelli la memoria del browser.
- kept-sketch: quello che hai scritto nel piccolo editor della home page, così diventa una bozza nel tuo nuovo account. Eliminato quando ti iscrivi. Non lo usiamo dopo 30 giorni.
- reading-place-before-sign-in: dove eri in una storia prima di accedere, così arriva nella tua biblioteca. Eliminato quando accedi. Non lo usiamo dopo un giorno.
- social-sign-up-answers: le risposte che hai dato all’iscrizione, compresa la data di nascita, mentre sei su Google, Microsoft o Discord. Eliminato quando torni o chiudi la scheda.
- visitor-said-mature e visitor-said-historical: che hai accettato di aprire una storia con contenuti per adulti o un documento storico senza aver effettuato l’accesso. Eliminati quando chiudi la scheda.
- finish-account-shown-…: che in questa visita ti abbiamo mostrato la pagina per completare l’account. Eliminato quando chiudi la scheda.
- recipe-ticks:… e cook-view:…: gli ingredienti che hai spuntato in una ricetta e il passaggio a cui sei. I segni di spunta restano finché non li cancelli. Il passaggio lo dimentichiamo dopo 12 ore.
- canva-trip: per quale storia stai creando una copertina, mentre sei su Canva. Eliminato quando chiudi la scheda.
- staleBuildReloadAt: quando la pagina si è ricaricata l’ultima volta per avere una versione più recente di {{productName}}. Eliminato quando chiudi la scheda.
- staff-…: come il nostro team ha organizzato le proprie pagine. Li ha solo il team.

Che cosa non conserviamo. Nessun cookie pubblicitario, nessun cookie di analisi e niente che ti segua su altri siti. Contiamo le visite senza cookie.

Tutto quello che conserviamo è necessario perché {{productName}} funzioni, quindi la legge non ci impone di chiedertelo prima. Per questo non c’è un banner dei cookie.

Ogni nuovo script o elemento conservato viene controllato prima di andare online, così questo elenco resta vero.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5.1', 'pt', $legal_text$Aviso de privacidade$legal_text$,
  $legal_text$## Em resumo

- Coletamos o mínimo que podemos: seu e-mail, seu nome de usuário, sua data de nascimento e o que você escolhe postar.
- Usamos esses dados para manter sua conta, proteger as pessoas e cumprir a lei. Nunca os usamos para escolher anúncios, e não rastreamos você.
- Abaixo da idade de consentimento digital do seu país (16 anos na Romênia), sua mãe, seu pai ou seu responsável legal também precisa concordar.
- Algumas empresas nos ajudam, a maioria na UE. Cada uma é citada aqui pelo nome.
- Você pode ver, baixar, corrigir e excluir seus dados. Também pode reclamar à IMY, a autoridade sueca de proteção de dados, ou à autoridade do lugar onde mora.

## 1. Quem cuida dos seus dados

**Em resumo**

- {{operatorName}}, o fundador que mantém o {{productName}}, é responsável pelos seus dados.
- Perguntas sobre seus dados: {{privacyEmail}}.

**Texto completo**

O {{productName}} é mantido pelo seu fundador, {{operatorName}}, como pessoa física. Se uma empresa o assumir no futuro, avisaremos você antes que isso aconteça. Nosso endereço postal está na página de contato. Somos o “responsável pelo tratamento” dos seus dados pessoais. Isso quer dizer que decidimos como e por que eles são usados, e que respondemos pelo cuidado com eles.

Como falar com a gente sobre seus dados: {{privacyEmail}}, ou Fale conosco em Configurações. Você pode escrever em romeno ou em inglês.

Com o nosso tamanho, não somos obrigados a nomear um encarregado da proteção de dados. As perguntas sobre seus dados vão para {{privacyEmail}}.

Espaços de turma. Em um espaço de turma, a escola é responsável pelas informações que o docente fornece, como materiais de aula, notas e comentários de avaliação. As obras são dos estudantes, e nós somos responsáveis por tudo o mais no {{productName}}.

Este aviso pode mudar. Se fizermos uma mudança importante, avisamos você no {{productName}} antes que ela passe a valer. Guardamos cada versão anterior com a data dela. Se quiser ler uma, peça a nós.

## 2. O que coletamos

**Em resumo**

- Seu e-mail, sua senha, sua data de nascimento, seu nome de usuário e seu pseudônimo, se você acrescentar um. Guardamos sua senha em uma forma que ninguém consegue ler.
- O que você escreve, comenta e manda em mensagens, e as imagens que envia.
- No Reino Unido, na Austrália e no Brasil, o resultado da sua verificação de idade com a Didit: passou ou não. Nunca a foto.
- Seu país, que tiramos da sua conexão quando você cria a conta. Se você criou a conta até 12 de dezembro de 2026, talvez tenha escolhido o país por conta própria, com sua província ou seu estado. A seção 3 diz para que o usamos.
- Só no Canadá e nos Estados Unidos: sua província ou seu estado, se tiver regras de idade próprias. Nós o tiramos da sua conexão quando você cria a conta.

**Texto completo**

Coletamos o mínimo que podemos. Aqui está tudo.

O que você nos dá:

- Sua conta: seu e-mail, sua senha e sua data de nascimento. Guardamos a senha em uma forma ilegível, que ninguém consegue ler, nem nós. Nunca pedimos seu nome legal.
- O Pro, se você o tem de graça: por que o recebeu e a data em que acaba. O motivo é um link de convite ou ter criado a conta até 31 de janeiro de 2027. Ninguém mais no {{productName}} vê isso.
- Seu perfil: seu nome de usuário e, se você os acrescentar, seu pseudônimo e sua bio. Guardamos o avatar desenhado que você monta como uma lista das escolhas que fez. Ele nunca é uma foto, e nada é enviado.
- Suas configurações: o idioma da interface e a aparência do site para você (tema, modo claro ou noturno). Também guardamos as categorias e as tags de que você gosta, e seu condado ou sua região, se escolher um.
- O mês do seu aniversário, se você o acrescentar: só o mês, nunca o dia nem o ano. Só você o vê, e só o usamos para desejar a você um feliz mês de aniversário. Você pode retirá-lo em Configurações a qualquer momento.
- O que você cria: histórias, capítulos, rascunhos, comentários, posts nos fóruns, mensagens privadas, imagens e desenhos. Também as classificações e as etiquetas que dá às suas histórias.
- O que você faz: curtidas, quem e o que você segue, sua biblioteca e onde você está em uma história, e votos contra, que são privados (só nossa equipe pode vê-los). As leituras são contadas por dia como totais, não como uma lista de quem leu o quê. Há uma exceção. Em uma turma que usa pontos, anotamos quais capítulos de colegas você abriu, porque você só pode dar pontos a um capítulo que abriu. Seu docente e seus colegas não podem ver essa anotação.
- Seus dias de escrita: quantas palavras você adiciona aos seus capítulos a cada dia. Guardamos só o número, nunca as palavras. Nenhum outro membro pode vê-lo.
- Quando você fala com a gente: mensagens de ajuda, denúncias que você faz, reclamações contra decisões e pedidos de dados.
- O selo Docente, se você o pedir: seu e-mail da escola ou a prova que você envia. Excluímos a prova depois de verificá-la.
- Prova de idade, só se nós a pedirmos: um documento como passaporte, carteira de identidade ou certidão de nascimento. Uma pessoa da nossa equipe o usa para verificar sua idade e para mais nada. Nós o excluímos assim que decidimos, em no máximo 30 dias. Se você não tem documento, sua mãe, seu pai ou seu responsável legal pode ajudar. Temos então o e-mail dessa pessoa, a identidade dela e sua certidão de nascimento.

O que recebemos de outros:

- Da Didit: o resultado da sua verificação de idade, que é “13 anos ou mais”, “18 anos ou mais” ou não aprovada. Também recebemos a data e como a verificação foi feita (estimativa por selfie ou verificação por uma pessoa). A Didit nunca nos manda a foto. Nosso servidor lê a idade estimada uma vez, para compará-la com sua data de nascimento, e nunca a guarda.
- Da sua mãe, do seu pai ou do seu responsável legal, se você está abaixo da idade de consentimento digital do seu país: o e-mail e a resposta dessa pessoa. Também guardamos a data e a versão deste aviso que ela viu.
- Do Google, da Microsoft ou do Discord, se você entra com eles: seu e-mail. Se você permitir, também recebemos seu nome (do Discord, seu nome de usuário). Eles não nos dizem sua idade.
- Seu país: quando você cria a conta, nós o lemos da sua conexão de internet e guardamos só o código do país. No Canadá e nos Estados Unidos também lemos sua província ou seu estado. Só guardamos o código dele se esse lugar tiver regras de idade próprias.
- Seu fuso horário, como Europe/Stockholm: nós o lemos do seu dispositivo quando você usa o {{productName}}. Guardamos só o mais recente. Nenhum outro membro pode vê-lo, e nossas páginas da equipe não o mostram.
- Seu endereço IP (o número que identifica sua conexão de internet): quando você cria uma conta, guardamos o endereço em uma forma ilegível, por 30 dias, por segurança. A Supabase, que opera nosso sistema de entrada, também guarda o endereço completo de cada entrada até você sair nesse dispositivo. Não usamos o endereço completo e não o mostramos a ninguém, com uma exceção. Se nossa equipe confirmar uma suspeita de imagem sexual de uma criança ou adolescente, guardamos os endereços IP que temos dessa conta, para a polícia. Se uma conta banida usou o mesmo endereço ilegível nos últimos 30 dias, um moderador olha a conta nova. Não bloqueamos ninguém por isso, já que escolas e famílias dividem conexões.
- Como o aplicativo funciona para você: guardamos um registro cada vez que o aplicativo pede algo aos nossos servidores. Ele diz que tipo de pedido foi, se deu certo, o código do erro e quanto demorou. Também diz em que página você estava, a versão do aplicativo e, se você tinha entrado, o ID da sua conta. Nunca diz o que você mandou nem o que viu. Só o dono e os administradores podem olhar, e registramos cada consulta aos pedidos de uma pessoa. Excluímos os registros depois de 30 dias.
- De outras pessoas: denúncias sobre você ou seu conteúdo e, em um espaço de turma, o que seu docente acrescenta.
- De autoridades: ordens e pedidos que elas nos mandam.
- Da nossa equipe: notas curtas que ela deixa na sua conta para os colegas. São exemplos o que você perguntou à ajuda ou o que um moderador verificou. As notas contêm fatos e nunca são públicas. Você pode pedir para vê-las.

Seu ID de usuário. Cada conta recebe um ID aleatório e permanente que liga tudo o que você cria no {{productName}}. Nenhum outro membro o vê. Nossa equipe pode vê-lo, para encontrar a conta certa. Você o encontra nos seus próprios downloads de dados.

O que nunca coletamos:

- seu nome legal;
- sua localização exata;
- seus contatos;
- nenhuma selfie.

Os certificados mostram seu pseudônimo ou seu nome de usuário. Um docente pode imprimir certificados da turma com nomes reais. O docente digita esses nomes ao imprimir, e nós não os guardamos.

Os únicos documentos de identidade que chegamos a ter são provas de idade, enviadas a nós para verificação por uma pessoa. Nós os excluímos assim que decidimos (veja “Prova de idade” abaixo).

O que você precisa nos dar. Para criar uma conta, precisamos do seu e-mail, de uma senha ou de um link de entrada e da sua data de nascimento. Se você está abaixo da idade de consentimento digital do seu país, também precisamos da concordância da sua mãe, do seu pai ou do seu responsável legal. Sem isso, não podemos abrir uma conta para você. Todo o resto fica a seu critério.

Verificação de idade no Reino Unido, na Austrália e no Brasil. Se você cria a conta em um desses países, também precisa de uma verificação de idade com a Didit.

## 3. Por que os usamos

**Em resumo**

- Para manter sua conta e mostrar sua obra aos leitores.
- Para proteger as pessoas, com verificações de idade, consentimento da mãe, do pai ou do responsável legal e moderação, que pode incluir a verificação de imagens.
- Usamos seus dados para dar a você o serviço que pediu ao criar a conta, porque a lei exige ou para manter o {{productName}} seguro. Alguns extras opcionais precisam do seu consentimento. Cada uso e o motivo dele estão listados abaixo.

**Texto completo**

A lei diz que precisamos de um motivo válido, chamado “base legal”, para cada forma como usamos seus dados. Estes são os motivos que usamos:

- Contrato: precisamos dos dados para dar a você o que pediu ao criar a conta.
- Obrigação legal: uma lei nos manda usar os dados.
- Consentimento: você, sua mãe, seu pai ou seu responsável legal disse sim.
- Interesse legítimo: temos um bom motivo para usar os dados, e seus direitos não pesam mais do que ele. Você pode se opor.
- Interesses vitais: precisamos proteger a vida ou a segurança de alguém.

Aqui está cada uso e o motivo dele.

Manter sua conta e mostrar sua obra. Isso inclui:

- criar sua conta, e dar a você o Pro grátis, se for o caso;
- mostrar suas histórias, seus comentários e seus posts aos leitores que suas configurações permitem;
- mensagens, notificações, sua biblioteca e suas configurações.

Base legal: o contrato entre nós. Essas são as coisas que você pediu quando aceitou os Termos (RGPD, art. 6(1)(b)). Se você está abaixo da idade de consentimento digital do seu país, sua mãe, seu pai ou seu responsável legal também precisa concordar.

Sua data de nascimento. Nós a usamos para aplicar as regras de idade no dia certo. Essas regras decidem quais histórias você pode ver e quando valem as proteções para menores de 18 anos. Onde seu país exige, elas também decidem se a mãe, o pai ou o responsável legal precisa concordar. Pedimos a data inteira porque só o ano não nos diz o dia exato em que você faz 13, 16 ou 18 anos.

Base legal: o contrato com você (RGPD, art. 6(1)(b)) e nossas obrigações legais de proteger menores (RGPD, art. 6(1)(c); Regulamento dos Serviços Digitais, art. 28).

Verificar sua idade. A lei exige uma verificação de idade de verdade no Reino Unido, na Austrália e no Brasil. Se você cria a conta em um desses países, a Didit verifica sua idade. Guardamos o resultado, como foi feita e quando. Nos outros países não há selfie. Usamos a data de nascimento que você informa. Se temos bons motivos para achar que ela é falsa, pedimos uma prova de idade (Termos, seção 2).

Base legal: nossa obrigação legal nesses países. Para a estimativa por selfie, é seu consentimento explícito na tela da Didit (RGPD, art. 9(2)(a)).

Prova de idade. Às vezes precisamos verificar sua idade manualmente. Por exemplo, uma verificação de idade pode não bater com a data de nascimento que você informou. Ou podemos ter bons motivos para achar que uma data de nascimento é falsa. Abrimos então um pedido de ajuda e pedimos uma prova de idade. Até decidirmos, você só pode ler.

Também pedimos uma prova de idade se você nos disser que sua data de nascimento está errada, a data na sua conta disser que você tem menos de 18 anos e a data certa mostrar que você é mais velho. Enquanto verificamos isso, você pode usar sua conta como antes.

Você pode enviar um passaporte, uma carteira de identidade ou uma certidão de nascimento. Serve qualquer documento oficial que mostre sua data de nascimento, porque nem todo mundo da sua idade tem carteira de identidade. Envie o documento inteiro, sem partes cobertas ou cortadas, para que possamos ver que é verdadeiro.

Se você não tem documento, sua mãe, seu pai ou seu responsável legal pode ajudar. Você nos dá o e-mail dessa pessoa, e mandamos a ela um link privado. Ela envia a própria identidade e sua certidão de nascimento. Usamos os dois só para confirmar sua idade e que ela é sua mãe, seu pai ou seu responsável legal. As regras de exclusão abaixo também valem para os arquivos dela.

Uma pessoa da nossa equipe verifica o documento. Olhamos só sua data de nascimento e se o documento é verdadeiro. Não copiamos mais nada dele, e o usamos só para confirmar sua idade. Excluímos o arquivo assim que decidimos, em no máximo 30 dias. Guardamos só o resultado, a data e quem decidiu.

Se corrigimos sua data de nascimento, salvamos a nova data na sua conta. O registro da nossa equipe guarda a data antiga e a nova por 3 anos.

Base legal: nossa obrigação legal de proteger menores (RGPD, art. 6(1)(c); Regulamento dos Serviços Digitais, art. 28) e o contrato com você (RGPD, art. 6(1)(b)).

Membros que criaram conta antes de 12 de dezembro de 2026. Na próxima vez que você entrar, pedimos sua data de nascimento completa. Também pedimos que confirme seu e-mail, se ainda não confirmou. Guardamos o ano e o mês ao lado da data completa, porque algumas das nossas regras de idade leem só esses dois.

Consentimento da mãe, do pai ou do responsável legal abaixo da idade de consentimento digital do seu país. Pedi-lo, registrá-lo e comparar com ele o pedido de uma mãe, de um pai ou de um responsável legal. Base legal: a lei exige que nós o obtenhamos e possamos mostrar que o obtivemos.

Sugerir escritores a outros leitores. Mostramos seu nome de usuário ou pseudônimo, seu avatar e suas histórias publicadas em listas como Novas vozes e Escritores para seguir. Só fazemos isso enquanto “Sugerir a mim e minhas histórias a outras pessoas” estiver ativado em Configurações › Privacidade. Começa ativado para adultos e desativado para quem tem menos de 18 anos.

Se você está abaixo da idade de consentimento digital do seu país, sua mãe, seu pai ou seu responsável legal também precisa dizer sim. Isso é separado do consentimento para a conta, e essa pessoa pode retirá-lo a qualquer momento.

Base legal: para adultos, nosso interesse legítimo em ajudar leitores a encontrar escritores. Você pode desativar a qualquer momento. Para membros com menos de 18 anos, seu consentimento, porque é você quem ativa. Abaixo da idade de consentimento digital do seu país, também o consentimento da sua mãe, do seu pai ou do seu responsável legal.

Proteger as pessoas. Lemos denúncias, moderamos, alertamos, suspendemos, mandamos exposições de motivos e tratamos reclamações contra decisões. Quando alguém denuncia algo, ou quando abrimos um caso sobre isso de outra forma, salvamos uma cópia do texto como ele estava naquele momento. Se o texto for alterado ou excluído depois, nossa equipe ainda pode ver o que foi denunciado. De uma história, salvamos o título, a sinopse e as configurações, não os capítulos. Também verificamos as imagens quando são enviadas, enquanto essa verificação estiver ativada. Base legal: nossas obrigações legais segundo o direito da UE sobre plataformas. É também nosso interesse legítimo em manter o {{productName}} seguro, sobretudo para os jovens.

Proteger alguém em perigo. Se a vida ou a segurança de alguém está em risco, podemos compartilhar o necessário com a polícia ou os serviços de emergência. Base legal: nossa obrigação legal de comunicar ameaças à vida ou à segurança, e a proteção dos interesses vitais de alguém.

Endereços IP para a polícia. Se nossa equipe confirmar uma suspeita de imagem sexual de uma criança ou adolescente, guardamos os endereços IP que temos dessa conta, para que a polícia possa descobrir quem os usou. Base legal: nosso interesse legítimo em proteger crianças ou adolescentes.

Contas encerradas por um banimento. Ocultamos a conta e tudo o que há nela de todos, menos da nossa equipe. Nós a guardamos como prova por 12 meses, para podermos responder a uma reclamação. Também guardamos uma forma ilegível do e-mail, para que ele não possa ser usado para criar conta de novo enquanto o banimento durar.

Quando encerramos sua conta, mandamos por e-mail um link para uma cópia dos seus dados, com suas histórias dentro. Você não precisa pedir. Do que você criou, deixamos de fora só o que é ilegal compartilhar. Dizemos o que deixamos de fora e por quê. A cópia também não inclui dados sobre outras pessoas, nossas notas internas nem alguns dados de segurança e proteção. Eles ficam fora de todo download de dados. Se a lei ou um caso policial nos obriga a esperar, mandamos a cópia mais tarde. Se você nunca confirmou seu e-mail, escreva para nós desse endereço e mandamos o link. O link funciona por até 7 dias. Se ele não funcionar mais, peça um novo. Base legal da cópia: nosso contrato com você, os Termos.

Excluímos suas histórias, seus comentários, seus posts nos fóruns, suas mensagens e seu perfil 12 meses depois do início do banimento. Mandamos um e-mail 30 dias antes. A seção 5 cita dois casos em que os excluímos depois de 30 dias. Se você pedir que os excluamos mais cedo, mandamos primeiro a cópia e os excluímos em até um mês depois do seu pedido. Depois de excluí-los, não podemos trazê-los de volta, nem se sua reclamação for aceita. Guardamos por mais tempo o banimento, o caso sobre ele e o e-mail ilegível. Também guardamos os registros que a seção 5 lista com um prazo próprio. Se a lei nos obriga a guardar algo por mais tempo, guardamos só isso.

Se retiramos o banimento, excluímos o endereço ilegível, e você pode excluir a conta. Você pode se opor ao que guardamos. Uma pessoa então analisa seus motivos e responde a você. Base legal do que guardamos: nosso interesse legítimo em manter fora quem foi banido e em mostrar por que encerramos a conta.

Ordens de autoridades. Cumprir ordens de remoção e outras ordens, e guardar o conteúdo removido como a lei exige. Base legal: obrigação legal.

Segurança e combate ao spam. Endereços IP ilegíveis, o endereço IP de cada entrada, limites de entrada e limites contra spam. Base legal: nosso interesse legítimo em manter seguras as contas e o {{productName}}.

Manter o aplicativo funcionando. O registro dos pedidos do aplicativo (acima), para encontrar e corrigir falhas e para rastrear um problema que você nos conta. Base legal: nosso interesse legítimo em um aplicativo que funciona.

Seu país. Não perguntamos qual é. Nós o lemos da sua conexão quando você cria a conta, e nunca lemos sua localização exata. Ele define as idades que valem para você: a idade para criar conta e a idade abaixo da qual a mãe, o pai ou o responsável legal precisa concordar. Também o usamos para ocultar histórias que não estão disponíveis onde você está. E contamos leituras, curtidas, comentários e membros por país, como totais.

Base legal: nossa obrigação legal de aplicar as regras de idade do lugar onde você mora. Para os outros usos, é nosso interesse legítimo em respeitar os direitos autorais e em mostrar o que é popular em cada país.

Sua província ou seu estado, só no Canadá e nos Estados Unidos. Algumas províncias e alguns estados têm regras de idade próprias (veja “Idades por país”). Quando você cria a conta lá, lemos sua província ou seu estado da sua conexão, para que valham as idades certas. Nunca lemos sua localização exata. Só guardamos essa informação se o lugar tiver regras de idade próprias, e não a usamos para mais nada.

Às vezes não conseguimos saber em que província ou estado você está. Valem então as idades mais rigorosas desse país:

- no Canadá, a mãe, o pai ou o responsável legal precisa concordar se você tem menos de 14 anos;
- nos Estados Unidos, você não pode criar conta se tem menos de 14 anos. A mãe, o pai ou o responsável legal precisa concordar se você tem menos de 18 anos.

Se erramos, escreva para nós e corrigimos. Base legal: nosso interesse legítimo em seguir as leis de idade do lugar onde você mora e em proteger menores.

Responder a você. Respondemos a pedidos de ajuda e a pedidos de dados. Base legal para a ajuda: o contrato entre nós (RGPD, art. 6(1)(b)). Base legal para os pedidos de dados: nossa obrigação legal de responder a pedidos sobre seus dados.

Selos Docente e certificados. Verificar que você ensina, e imprimir certificados com seu pseudônimo ou seu nome de usuário. Base legal: seu consentimento para o selo Docente; o contrato com você para os certificados (RGPD, art. 6(1)(b)).

Manter os posts nos fóruns depois que uma conta é excluída. Para que as conversas ainda façam sentido, os posts ficam com o nome “Conta excluída”. Base legal: nosso interesse legítimo em manter as discussões legíveis. Você pode pedir que removamos informações pessoais que estejam neles.

Guardar registros para o caso de um litígio. Guardar denúncias e decisões por um tempo limitado depois que são fechadas. Base legal: nosso interesse legítimo em poder mostrar o que aconteceu se uma decisão for contestada.

Contar o que funciona. Contamos estas coisas como totais, sem cookies e sem rastrear ninguém:

- obras, capítulos e comentários publicados;
- leituras e capítulos terminados;
- contas criadas, membros ativos e leitores que voltam;
- pessoas que adicionam palavras aos seus capítulos, e quantas palavras elas adicionam juntas;
- minutos passados no aplicativo e lendo.

Para contar os membros ativos, guardamos uma data por membro: o último dia em que você usou o aplicativo. Cada novo dia substitui o anterior, então essa data nunca vira uma lista de dias ou de páginas. Excluímos a data 35 dias depois da sua última visita.

Para contar quem escreve e as palavras, usamos os dias de escrita de todos os membros. Guardamos só os totais, e os totais nunca mostram quem escreveu. Podemos mostrar os totais de um mês em nossas páginas, mas só quando pelo menos cinco membros escreveram naquele mês.

Também contamos quantos membros cada país tem. Podemos mostrar esse total nas nossas páginas, só para países com cinco membros ou mais. O total inclui membros de todas as idades e nunca mostra o nome nem a idade de ninguém.

Base legal: nosso interesse legítimo em saber como vai o {{productName}} e em mostrar isso.

Excluir contas que ninguém usa. Para isso guardamos uma segunda data, separada da anterior: o último dia em que você entrou ou usou o aplicativo. Cada novo dia substitui o anterior. Guardamos essa data enquanto você tiver uma conta. Enquanto ninguém usa uma conta, acontece o seguinte:

- mandamos um lembrete por e-mail uma vez por ano, e a cada 3 meses no quinto ano;
- depois de 5 anos, avisamos por e-mail que a conta será encerrada em 30 dias;
- no dia em que ela é encerrada, mandamos por e-mail um link para baixar uma cópia dos seus dados. O link funciona por 14 dias a partir desse dia, e você precisa entrar na conta para usá-lo;
- depois excluímos a conta e tudo o que há nela, da mesma forma que quando você mesmo a exclui.

Para manter a conta, entre e use o site a qualquer momento antes disso. Só baixar a cópia não mantém a conta. Base legal: guardamos dados pessoais só enquanto são necessários (RGPD, art. 5(1)(e)).

O arquivo de histórias. Quando excluímos uma conta sem uso, guardamos as histórias, os capítulos e o Story Atlas dela (não as imagens) em um arquivo privado por mais 5 anos. Fazemos isso para que quem escreveu possa tê-los de volta. Ninguém lê o arquivo, nem nossa equipe. Nada é arquivado quando você mesmo exclui sua conta.

Com as histórias guardamos o que nos permite reconhecer quem as escreveu: o ano de nascimento, o pseudônimo e o nome de usuário. Também guardamos uma forma ilegível do e-mail (um hash), nunca o endereço em si.

Para ter as histórias de volta, abra uma conta nova com o mesmo e-mail e confirme-o. Depois informe o ano de nascimento e mais o pseudônimo, o nome de usuário ou o título de uma história. Três tentativas erradas bloqueiam o formulário por um dia.

Excluímos o arquivo depois de 5 anos. Nós o excluímos antes se as histórias forem recuperadas, se você nos pedir ou se o {{productName}} fechar. Base legal do arquivo: nosso interesse legítimo, e o de quem escreveu, em não perder a obra (RGPD, art. 6(1)(f)). Você pode se opor a qualquer momento.

Sugestões a partir da leitura. Quando você termina uma história, isso pode contar para “Histórias parecidas”. Essa lista mostra histórias que pelo menos 5 dos mesmos leitores terminaram. Ela usa totais sem nomes. A página Ler também mostra “Porque você leu”, a partir das histórias que você terminou. Está ativado para adultos e desativado para quem tem menos de 18 anos. Você pode ativar ou desativar em Configurações › Privacidade. Base legal: nosso interesse legítimo. Para membros com menos de 18 anos, ativar é uma escolha deles.

Seu fuso horário e seus dias de leitura. Usamos seu fuso horário para as horas de silêncio, os lembretes, os horários nos seus e-mails e seu gráfico de leitura. Não o usamos para mais nada. Se não o conhecemos, usamos o fuso horário principal do seu país. Se você nos pedir para contar seus dias de leitura, com ou sem sequência, também guardamos os minutos que você lê por dia, sua meta diária e o horário do seu lembrete. Nenhum outro membro pode vê-los. Base legal: o contrato com você. Para as horas de silêncio que protegem membros com menos de 18 anos, é nosso interesse legítimo em deixá-los descansar à noite.

Seus dias de escrita. Mostramos a você os dias em que você escreveu e até onde chegou no seu mês de escrita. Base legal: o contrato com você.

Escrevendo agora. Seu avatar pode aparecer na linha “escrevendo agora” da página inicial se:

- você tem 18 anos ou mais;
- seu perfil está aberto a todos;
- você salvou ou publicou um capítulo nos últimos 7 dias.

Cada rosto leva a um perfil. A linha nunca mostra o que alguém está escrevendo, e o número ao lado é um total. Quando ninguém escreveu, a linha não aparece. As pessoas que você bloqueou nunca veem você ali. Nunca mostramos ninguém com menos de 18 anos.

Está ativado para adultos. Você pode desativar a qualquer momento em Configurações › Privacidade (“Mostrar a mim em Escrevendo agora”). Não guardamos nada de novo para isso além dessa escolha. Base legal: nosso interesse legítimo em mostrar que pessoas reais escrevem aqui. Você pode se opor desativando.

Chaves de acesso. Uma chave de acesso permite entrar com sua impressão digital, seu rosto ou o bloqueio de tela em vez de uma senha. Se você acrescentar uma, guardamos só a chave pública e um nome para ela. A chave pública é um código que nos permite verificar que é você, e não pode ser usada para entrar. O nome permite diferenciar suas chaves de acesso. Sua impressão digital, seu rosto ou seu bloqueio de tela nunca sai do seu dispositivo.

Links e códigos de entrada. Se você entra com um link ou um código, nós o mandamos por e-mail ao endereço da sua conta, pela Brevo. Ele funciona uma vez e vence depois de uma hora.

Onde nos baseamos no interesse legítimo, você pode se opor, como explica “Seus direitos”.

Retirar o consentimento. Só nos baseamos no seu consentimento para extras opcionais. Você pode retirá-lo a qualquer momento escrevendo para {{privacyEmail}} ou pelo Fale conosco. O que fizemos antes de você retirá-lo continua legal. Para que deixemos de usar seus dados para manter sua conta, exclua sua conta.

Abaixo da idade de consentimento digital do seu país. O lugar onde você mora define a idade a partir da qual você pode concordar por conta própria com o uso dos seus dados. É 16 anos na Romênia. “Idades por país” lista os outros países. Abaixo dessa idade, a mãe, o pai ou o responsável legal também precisa concordar. Mandamos a essa pessoa um link por e-mail. Até ela concordar, você só pode ler. A mãe, o pai ou o responsável legal pode retirar o consentimento a qualquer momento. Você passa então a só poder ler, e contamos a vocês dois o que acontece depois.

Proteções para menores de 18 anos. Se você tem menos de 18 anos, suas configurações começam nas opções mais privadas. Adultos nunca podem mandar mensagens a quem tem menos de 16 anos. Se você tem 16 ou 17 anos, as mensagens de adultos ficam desativadas a menos que você as ative, e só você pode fazer isso. Nada no {{productName}} diz a um adulto quantos anos você tem. Você não recebe e-mails de marketing, e as notificações seguem horas de silêncio.

Decisões automáticas. Nunca deixamos um computador sozinho tomar uma decisão sobre você que tenha efeitos legais ou efeitos de gravidade semelhante. Algumas coisas são em parte automáticas, e há sempre uma pessoa disponível:

- A verificação de idade. A estimativa por selfie da Didit decide em que faixa de idade você está. Se o resultado estiver errado, você pode pedir que alguém da nossa equipe verifique sua idade. Essa pessoa pode pedir uma prova de idade.

O que nunca fazemos. Não vendemos seus dados. Não os usamos para escolher anúncios, para ninguém. Só “Porque você leu” faz sugestões para você a partir das histórias que terminou. “Histórias parecidas” usa só totais sem nomes. Uma só opção impede as duas de usarem as histórias que você termina (veja “Sugestões a partir da leitura”).

## 4. Quem mais os vê

**Em resumo**

- A Didit, para a verificação de idade.
- As empresas que hospedam o {{productName}} e enviam nossos e-mails, cada uma com um contrato conosco. A maioria fica na UE.
- Não usamos seus dados para escolher anúncios.

**Texto completo**

Outras pessoas no {{productName}}. Os leitores que suas configurações e classificações permitem veem o que você publica, com seu pseudônimo ou seu nome de usuário. As pessoas com quem você troca mensagens veem suas mensagens. Os membros de um espaço ou de uma turma veem o que você posta nesse espaço, e seu docente vê o que você compartilha com a turma. Se você é adulto e não desativou isso, os visitantes podem ver que você está escrevendo agora (seção 3). Eles nunca veem o que você escreve ali.

Quem escreve vê seus leitores só como totais. Abaixo de cinco leitores, vê “menos de 5”. Ninguém mais vê seu e-mail, sua idade, sua data de nascimento ou o resultado da sua verificação de idade.

Buscadores e ferramentas de IA. Buscadores e ferramentas de IA, como a busca com IA, podem abrir duas coisas, para que as pessoas as encontrem:

- as páginas de entrada das histórias publicadas (título, pseudônimo, sinopse e tags);
- os perfis de membros com 18 anos ou mais.

Essas empresas guardam e usam o que leem segundo as próprias regras. Elas não podem abrir o texto dos seus capítulos, os perfis de membros com menos de 18 anos, suas mensagens nem suas listas de leitura. Nunca damos seus textos a ninguém para treinar IA. Base legal: nosso interesse legítimo em ajudar leitores a encontrar histórias e escritores (RGPD, art. 6(1)(f)).

Nossa equipe. Só quem da equipe precisa dos seus dados para o trabalho pode vê-los. Registramos quando alguém abre algo sensível, como seu e-mail completo, uma mensagem denunciada, uma imagem retida ou sua prova de idade. A equipe só lê mensagens privadas quando elas fazem parte de uma denúncia ou a lei exige. Quando uma pessoa verifica sua idade, essa pessoa da equipe vê sua data de nascimento e qualquer prova de idade que você enviar. Ninguém mais da nossa equipe vê.

Empresas que trabalham para nós. Estas empresas tratam dados seguindo nossas instruções, com um contrato que os protege (um contrato de tratamento de dados). Só a Didit também usa alguns dados para um fim próprio, e a linha dela abaixo diz qual:

- Didit (verificação de idade). Nosso contrato é com a Didit Identity, Inc., uma empresa dos Estados Unidos. A verificação em si acontece na UE (Irlanda) e fica guardada lá. A Didit trata a selfie para verificar sua idade e guarda só o que nosso contrato com ela permite. A Didit também usa alguns dados das verificações para prevenir fraudes, em uma forma que esconde quem você é. Por esse uso, a responsável é a Didit, não nós.
- Supabase (nosso banco de dados, sistema de entrada e armazenamento de arquivos), na UE (Irlanda).
- Cloudflare (hospedagem do site, pelo Cloudflare Pages), uma empresa dos EUA coberta pelo Quadro de Privacidade de Dados UE-EUA.
- Brevo (envio dos nossos e-mails), na UE.
- Google Workspace (nossa caixa de e-mail). O Google recebe os e-mails que você nos manda. Ele está coberto pelo Quadro de Privacidade de Dados UE-EUA.

- Cloudflare Workers AI (busca inteligente). Quando você faz uma busca, a Cloudflare transforma as palavras da busca em números. Ela faz o mesmo com os títulos, as sinopses e as tags públicas das histórias. Isso nos permite encontrar histórias que querem dizer a mesma coisa, mesmo quando as palavras são diferentes ou têm erros. A Cloudflare faz isso só para nós, não guarda nada e nunca treina com isso. Para a busca, nunca mandamos texto de capítulos, mensagens privadas nem nada sobre você. A Cloudflare está coberta pelo Quadro de Privacidade de Dados UE-EUA.
- Cloudflare Workers AI (tradução de denúncias). Quando nossa equipe de moderação não sabe ler o idioma de uma denúncia, ela pode pedir que uma máquina traduza o texto. A Cloudflare recebe o texto denunciado, as observações de quem o denunciou e a reclamação, se houver. Se uma mensagem privada for denunciada, ela também recebe até cinco mensagens anteriores. Não adicionamos nomes de usuário, mas o texto pode conter nomes que alguém escreveu. A Cloudflare faz isso só para nós e nunca treina com isso. Ela não guarda o texto, a menos que a lei ou seus próprios termos exijam. Quem toma a decisão é sempre uma pessoa. A Cloudflare está coberta pelo Quadro de Privacidade de Dados UE-EUA.

Serviços que você escolhe usar. Quando você entra com Google, Microsoft ou Discord, essa empresa recebe dados segundo as próprias regras de privacidade. Nada deles é carregado até você pressionar o botão.

Escolas. Se você está em um espaço de turma, a escola recebe as informações com que o docente trabalha para a turma, como notas e comentários de avaliação.

Sua mãe, seu pai ou seu responsável legal. Se você está abaixo da idade de consentimento digital do seu país, essa pessoa recebe o pedido de consentimento e pode pedir seus dados em seu nome.

Autoridades. Só compartilhamos dados com autoridades quando a lei exige, ou quando a vida ou a segurança de alguém está em risco. Elas podem ser a polícia, promotores, tribunais, a PTS (chamada Digitaliseringsmyndigheten a partir de 1º de janeiro de 2027), a IMY ou outras.

Consultores. Nossos advogados e contadores, quando precisam deles para nos aconselhar, com dever de confidencialidade.

Dados fora da UE. A maior parte dos seus dados fica na UE. A Cloudflare está coberta pelo Quadro de Privacidade de Dados UE-EUA, um conjunto de regras de proteção de dados ao qual empresas dos EUA aderem. Só mandamos dados para fora da UE em dois casos:

- a Comissão Europeia decidiu que o país protege os dados de forma adequada;
- a empresa assinou as cláusulas contratuais padrão da Comissão, que são regras fixas para proteger dados.

Você pode nos pedir uma cópia dessas garantias em {{privacyEmail}}.

Verificações de idade fora da UE. A Didit é uma empresa dos Estados Unidos, mas faz a verificação de idade na UE (Irlanda). Alguns fornecedores da própria Didit, por exemplo de e-mail e de relatórios de erros, ficam nos Estados Unidos. Onde eles tratam dados pessoais, a Didit usa o Quadro de Privacidade de Dados UE-EUA ou as cláusulas contratuais padrão da Comissão.

Anúncios. Não usamos seus dados para escolher anúncios, para ninguém.

## 5. Por quanto tempo os guardamos

**Em resumo**

- Cada tipo de dado tem um prazo próprio, listado abaixo. As denúncias são guardadas por 3 anos depois de fechadas.
- Quando você exclui sua conta, excluímos seus dados e suas histórias, menos o que a lei diz que precisamos guardar e os registros sobre a segurança das pessoas listados abaixo. Seus posts nos fóruns ficam, com o nome “Conta excluída”.
- Se ninguém usar uma conta por 5 anos, mandamos um e-mail e a encerramos 30 dias depois. Nós a excluímos da mesma forma 14 dias depois disso. As histórias dela ficam em um arquivo privado por mais 5 anos.

**Texto completo**

Só guardamos dados enquanto precisamos deles. Depois nossos sistemas os excluem automaticamente.

Sua conta

- Dados da conta e do perfil: enquanto você tiver uma conta. Quando você exclui sua conta, nós a desativamos na hora e a excluímos de vez depois de 14 dias, a menos que você mude de ideia.
- O conteúdo e o perfil de uma conta encerrada por um banimento: 12 meses depois do início do banimento (30 dias nos dois casos abaixo), ou em até um mês se você nos pedir que os excluamos. Enquanto uma reclamação, um caso ou uma ordem de uma autoridade estiver em aberto, esperamos com os itens de que ele trata. Se o banimento é mais antigo que esta versão do aviso, os 12 meses começam no dia em que esta versão entra no ar.
- O banimento, o caso sobre ele e o e-mail ilegível: 3 anos depois do início do banimento, ou depois de decidirmos sua reclamação, se isso for mais tarde. Se confirmamos uma imagem sexual de uma criança ou adolescente, 5 anos. Se encerramos a conta só porque você não enviou a prova de idade, 12 meses. Depois os excluímos.
- O registro de que você aceitou os Termos e este aviso, com a versão e a data: nós o guardamos depois que sua conta é excluída, como prova. Nós o excluímos quando ninguém mais puder apresentar uma ação judicial sobre isso.
- Seu ID de usuário nunca é dado a mais ninguém, nem depois que sua conta é excluída.
- Cadastros que nunca terminam: se você não confirmar seu e-mail, mandamos um lembrete depois de 7 dias. Depois de 30 dias excluímos a conta e tudo o que há nela.
- Em um país em que a lei pede a verificação de idade, excluímos a conta e tudo o que há nela se nenhuma verificação der certo em 14 dias e você não tiver enviado a prova de idade. Se você escreveu algo no {{productName}}, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Nos outros países, se pedirmos uma prova de idade porque achamos que sua data de nascimento é falsa e você não a enviar em 14 dias, encerramos a conta. Excluímos a conta, o banimento e o e-mail ilegível depois de 12 meses. Também excluímos a conta e tudo o que há nela se a mãe, o pai ou o responsável legal não concordar em 14 dias. Aqui também, se você escreveu algo, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Se a mãe, o pai ou o responsável legal disser não, nós a excluímos na hora.
- Em uma conta que nós encerramos, excluímos o conteúdo e o perfil depois de 30 dias em dois casos. Isto não trata de contas novas que esperam a resposta da mãe, do pai ou do responsável legal: para elas valem os 14 dias acima. Ou temos bons motivos para achar que você ainda não tem a idade mínima para criar conta no seu país, ou a mãe, o pai ou o responsável legal precisa concordar e não concordou. Mandamos a cópia antes.
- Os 14 dias da verificação de idade começam quando você cria a conta. Eles recomeçam se você se mudar para um país em que a lei pede a verificação, ou quando pedimos uma prova de idade. Se a mãe, o pai ou o responsável legal for enviar a prova, esperamos até o link dessa pessoa vencer.
- Se você ainda não tem a idade para criar conta no seu país, não guardamos nada do que digitou.

Verificação de idade

- Seu resultado, o método e a data: enquanto você tiver uma conta.
- A ligação temporária entre sua conta e sua sessão na Didit: excluída assim que o resultado chega.
- Na Didit: excluímos a verificação, com a foto, assim que temos o resultado. A Didit exclui o que ainda restar em no máximo 30 dias.

Consentimento da mãe, do pai ou do responsável legal

- O registro do consentimento: enquanto a conta existir. Ele diz quem concordou, quando, para que e-mail foi e que versão deste aviso a pessoa viu.

O que você cria

- Histórias, capítulos, comentários e imagens: até você os excluir, ou até sua conta ser excluída. Os itens excluídos saem dos nossos sistemas em até 30 dias. A cópia de um texto denunciado pode ficar por mais tempo (veja “Segurança das pessoas” abaixo).
- Posts nos fóruns: ficam depois que sua conta é excluída, com o nome “Conta excluída”, até que um moderador ou o espaço os remova.
- Pontos em uma turma, e a anotação de quais capítulos você abriu ali: excluídos 30 dias depois que a turma é arquivada, ou quando você sai da turma.
- Mensagens privadas: excluídas quando as duas pessoas tiverem excluído a conversa.
- Cópias em backups: substituídas em até 30 dias.

Segurança das pessoas

- Denúncias, com o nome e o e-mail de quem denunciou: 3 anos depois de a denúncia ser fechada, e então excluídas.
- Decisões de moderação, exposições de motivos e reclamações contra decisões: 3 anos depois de o caso ser fechado, e então excluídos.
- A cópia de um texto denunciado, como ele estava quando alguém o denunciou ou quando o caso foi aberto: se tomamos uma medida, 3 anos depois de o caso ser fechado. Se não tomamos nenhuma medida, 6 meses depois de o caso ser fechado, ou até decidirmos sobre uma reclamação contra a decisão, se isso acontecer mais tarde. Depois a excluímos. Guardamos a cópia mesmo que você altere ou exclua o texto ou sua conta. As mensagens privadas denunciadas, os banimentos, os casos de proteção de crianças e adolescentes e o conteúdo terrorista têm prazos próprios nesta lista.
- Mensagens privadas denunciadas, com até 20 mensagens antes de cada uma: 3 anos depois da nossa decisão, e então excluídas.
- Conteúdo removido por uma ordem de remoção de conteúdo terrorista: guardado por 6 meses, como a lei exige, a menos que uma autoridade peça mais tempo.
- Conteúdo ligado a um processo judicial em aberto: guardado até o processo acabar.
- Provas guardadas para a polícia em um caso de proteção de crianças e adolescentes: enquanto a polícia ou um tribunal precisar delas para o caso. Depois as excluímos.
- Notas que nossa equipe deixa na sua conta: 3 anos a partir de quando cada nota foi escrita. Guardamos pelo mesmo tempo o registro do que nossa equipe fez.
- Uma suspeita de imagem sexual de uma criança ou adolescente: excluímos a imagem em si na hora e nunca a guardamos. Guardamos as provas por 5 anos. As provas são o caso, a conta e quando a imagem foi enviada e encontrada. Incluem também a impressão digital do arquivo (um hash SHA-256, um código calculado a partir do arquivo) e uma descrição curta de um moderador para a polícia. Só as guardamos por mais tempo se a polícia as pedir dentro desse prazo. Os endereços IP têm um prazo próprio, em “Segurança das contas” abaixo. Se descobrirmos depois que a imagem não mostrava isso, excluímos as provas na hora, com os endereços IP. Só as guardamos se a polícia as tiver pedido. Se já tivermos avisado a polícia, também contamos a ela que nossa decisão estava errada.

Segurança das contas

- O registro dos pedidos do aplicativo: 30 dias.
- O endereço IP completo que a Supabase guarda de uma entrada: até você sair nesse dispositivo. Uma suspeita de imagem sexual de uma criança ou adolescente é a exceção (abaixo).
- Endereços IP ilegíveis: excluídos depois de 30 dias. Uma suspeita de imagem sexual de uma criança ou adolescente é a exceção (abaixo).
- Endereços IP guardados para a polícia, quando nossa equipe confirma uma suspeita de imagem sexual de uma criança ou adolescente: guardamos esses endereços IP, completos e ilegíveis, por 12 meses. Só os guardamos por mais tempo se a polícia os pedir dentro desse prazo. Só quem da equipe cuida da proteção de crianças e adolescentes pode vê-los.
- A lista de dispositivos em que você entrou: um dispositivo fica nela até você sair nele ou sair de todos os dispositivos. A lista desaparece quando você exclui sua conta.

Pedidos e ajuda

- Seus arquivos de download de dados: excluídos 7 dias depois de ficarem prontos.
- Registros de pedidos de dados: 3 anos depois de o pedido ser fechado. Eles dizem o que foi pedido, quando, como verificamos quem pediu e o que mandamos. Não incluem os arquivos.
- Pedidos de ajuda: 2 anos depois de o pedido ser fechado.

Extras opcionais

- A prova para o selo Docente: excluída assim que a verificamos. Guardamos só como você pediu, nossa decisão, a data e quem decidiu.
- Prova de idade: excluída assim que decidimos, em no máximo 30 dias. Guardamos só o resultado, a data e quem decidiu. Se a mãe, o pai ou o responsável legal ajudou, excluímos o e-mail dessa pessoa e o link em até 30 dias depois de o link ser usado ou vencer.
- Seu fuso horário: só o mais recente, até sua conta ser excluída.
- Seus dias de leitura: os minutos de cada dia são excluídos depois de 14 dias. Se você desativar a contagem, excluímos na hora os minutos, a meta e o horário do lembrete.
- Seus dias de escrita: 400 dias. Se sua conta for excluída antes disso, nós os excluímos com ela.
- Certificados: excluídos quando sua conta é excluída. O código do certificado mostra então “não está mais disponível”.

Registros que a lei nos obriga a guardar

- Faturas e registros contábeis, se patrocinadores ou escolas nos pagarem: 7 anos depois do fim do ano a que pertencem. A lei contábil sueca exige isso.

## 6. Seus direitos

**Em resumo**

- Veja seus dados e baixe uma cópia completa em Configurações. Você pode abri-la em outros aplicativos. Também recebe suas histórias como arquivos Word.
- Corrija-os, exclua-os ou oponha-se à forma como os usamos.
- Reclame à IMY, a autoridade sueca de proteção de dados, ou à autoridade do lugar onde mora.

**Texto completo**

Você tem estes direitos sobre seus dados. Usá-los é grátis.

- Ver seus dados e receber uma cópia. Em Configurações, você pode baixar tudo o que pôs no {{productName}}, mais os dados da sua conta e seu ID de usuário. Outros aplicativos conseguem ler o arquivo. Você também pode baixar suas histórias como arquivos Word, um por história ou todas de uma vez.
- Levar seus dados para outro lugar. O mesmo download dá a você seus dados em uma forma que pode levar para outro serviço.
- Corrigi-los. Você mesmo pode mudar a maioria das coisas em Configurações. Para todo o resto, peça a nós.
- Excluí-los. Você pode excluir sua conta e os dados dela em Configurações, em qualquer dispositivo ou no site. Também pode excluir histórias, comentários e posts, um por um, a qualquer momento.
- Limitar como os usamos, por exemplo enquanto verificamos uma reclamação que você fez.
- Opor-se à forma como os usamos, onde nos baseamos no nosso interesse legítimo. Paramos, a menos que tenhamos motivos fortes que a lei aceita.
- Retirar seu consentimento a qualquer momento. Veja “Por que os usamos”.
- Pedir que uma pessoa olhe de novo qualquer decisão tomada com uma ferramenta automática.

Como pedir. Use Configurações, Fale conosco ou {{privacyEmail}}. Respondemos em até um mês. Se um pedido for complicado, podemos precisar de até mais dois meses. Avisamos você dentro do primeiro mês.

Se você pedir de fora da sua conta, primeiro verificamos que você é quem diz ser. Mandamos um link para o e-mail da sua conta ou pedimos que você entre. Nunca mandamos seus dados para nenhum outro endereço.

Se você está abaixo da idade de consentimento digital do seu país. Você pode baixar seus próprios dados na sua própria conta. A mãe, o pai ou o responsável legal também pode pedir em seu nome; primeiro comparamos essa pessoa com o registro do consentimento.

Reclamações. Se você acha que erramos em algo, conte primeiro a nós, se puder. Você sempre pode reclamar à Integritetsskyddsmyndigheten (IMY), a autoridade sueca de proteção de dados (imy.se). Também pode reclamar à autoridade do lugar onde mora ou trabalha, por exemplo a ANSPDCP na Romênia (dataprotection.ro).

## 7. Cookies e armazenamento

**Em resumo**

- Nenhum cookie de rastreamento.
- Só guardamos o que o aplicativo precisa para funcionar no seu dispositivo, como manter sua sessão aberta. Por isso não há aviso de cookies.

**Texto completo**

Não usamos cookies de rastreamento, e não deixamos mais ninguém rastrear você pelo {{productName}}.

O que guardamos no seu dispositivo. Só o que o {{productName}} precisa para funcionar, porque você pediu para usá-lo. Nada disso é um cookie. Sua sessão e as respostas que você dá antes de abrir algumas histórias vão para nossos servidores a cada pedido, para sabermos o que mostrar a você. O resto fica no seu dispositivo até você enviá-lo, ou até nós o salvarmos na sua conta:

- auth-session: mantém sua sessão aberta. Até você sair.
- interface-language: o idioma que você escolheu. Até você mudá-lo.
- theme-preference, theme-look-choice e theme-shown-look: modo claro ou noturno e a aparência que você escolheu, para que a página já abra assim. Até você mudá-los.
- high-contrast e less-motion: suas escolhas de exibição. Até você mudá-las.
- tmc-reading-settings: suas configurações de leitura, como o tamanho do texto e a fonte. Até você mudá-las.
- story-reading-language: a edição de idioma que você escolheu para uma história. Até você limpar o armazenamento do navegador.
- remembered-… (um item para cada tipo de lugar): onde você estava em uma história ou no Story Atlas dela, para que ela abra ali de novo. Guardamos no máximo 200 lugares de cada tipo. Até você limpar o armazenamento do navegador.
- recent-searches: suas últimas buscas, mostradas só a você. Até você limpá-las.
- story-list-sort: como você ordenou uma lista de histórias. Excluído quando você fecha a aba.
- path-after-sign-up: a página à qual levar você de volta depois de criar a conta. Excluído quando você está de volta.
- visitor-said-adult: que você disse ter 18 anos ou mais antes de abrir uma história 18+ sem ter entrado. Até você limpar o armazenamento do navegador.
- forum-thread-draft:… e writing-drafts: um tópico de fórum ou um capítulo que você ainda não terminou de enviar. Nada se perde se a conexão cair. Excluído quando chega a nós.
- tmc-atlas-visits, atlas-storyline-view e atlas-tree-swipe-seen: quais dicas do Story Atlas você viu e a visualização que escolheu. Até você limpar o armazenamento do navegador.
- website-content:…: a última cópia de uma página do site que você abriu, mostrada se a página não carregar. Até uma cópia mais nova substituí-la.
- reader-counted-chapters, forum-counted-threads e tmc-atlas-visit-counted: que esta visita já contou um capítulo, um tópico ou uma visita ao Story Atlas. Assim não contamos nada duas vezes. Excluído quando você fecha a aba.
- closed-notices: os avisos que você fechou no topo da página. Até você limpar o armazenamento do navegador.
- offer-banner-hidden: a oferta que você fechou no topo da página. Até você limpar o armazenamento do navegador.
- joinPrompt.visit e joinPrompt.notNow: se já convidamos você a criar conta, e que você disse “Agora não”. Assim não perguntamos vezes demais. O primeiro é excluído quando você fecha a aba. O segundo fica até você limpar o armazenamento do navegador.
- kept-sketch: o que você escreveu no pequeno editor da página inicial, para que vire um rascunho na sua conta nova. Excluído quando você cria a conta. Não o usamos depois de 30 dias.
- reading-place-before-sign-in: onde você estava em uma história antes de entrar, para que ela chegue à sua biblioteca. Excluído quando você entra. Não o usamos depois de um dia.
- social-sign-up-answers: suas respostas do cadastro, com sua data de nascimento, enquanto você está no Google, na Microsoft ou no Discord. Excluído quando você volta ou fecha a aba.
- visitor-said-mature e visitor-said-historical: que você concordou em abrir uma história com conteúdo adulto ou um documento histórico sem ter entrado. Excluído quando você fecha a aba.
- finish-account-shown-…: que mostramos a você a página Completar a conta nesta visita. Excluído quando você fecha a aba.
- recipe-ticks:… e cook-view:…: os ingredientes que você marcou em uma receita e o passo em que está. As marcas ficam até você limpá-las. Esquecemos o passo depois de 12 horas.
- canva-trip: para qual história você está criando uma capa, enquanto está no Canva. Excluído quando você fecha a aba.
- staleBuildReloadAt: quando a página recarregou pela última vez para buscar uma versão mais nova do {{productName}}. Excluído quando você fecha a aba.
- staff-…: como nossa equipe organizou as próprias páginas. Só a equipe tem isso.

O que não guardamos. Nenhum cookie de publicidade, nenhum cookie de análise e nada que siga você por outros sites. Nossas contagens de visitas são feitas sem cookies.

Como tudo o que guardamos é necessário para o {{productName}} funcionar, a lei não exige que perguntemos antes. Por isso não há aviso de cookies.

Cada novo script ou item guardado é verificado antes de entrar no ar, para que esta lista continue verdadeira.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

-- Last step: the line about what changed, which the Legal centre shows with the new version.
update public.legal_document_versions as versions
set change_summary = new_lines.change_summary
from (values
  ('en',
   $words$A notice you close at the top of the page now stays closed on that device.$words$),
  ('ro',
   $words$Un anunț pe care îl închizi în partea de sus a paginii rămâne acum închis pe acel dispozitiv.$words$),
  ('sv',
   $words$Ett meddelande som du stänger högst upp på sidan förblir nu stängt på den enheten.$words$),
  ('nb',
   $words$En melding du lukker øverst på siden, forblir nå lukket på den enheten.$words$),
  ('da',
   $words$En meddelelse, du lukker øverst på siden, forbliver nu lukket på den enhed.$words$),
  ('de',
   $words$Wenn du einen Hinweis oben auf der Seite schließt, bleibt er jetzt auf diesem Gerät geschlossen.$words$),
  ('fr',
   $words$Un avis que tu fermes en haut de la page reste maintenant fermé sur cet appareil.$words$),
  ('es',
   $words$Un aviso que cierras en la parte superior de la página ahora se queda cerrado en ese dispositivo.$words$),
  ('it',
   $words$Un avviso che chiudi in cima alla pagina ora resta chiuso su quel dispositivo.$words$),
  ('pt',
   $words$Um aviso que você fecha no topo da página agora continua fechado nesse dispositivo.$words$)
) as new_lines (language, change_summary), public.legal_documents as documents
where documents.slug = 'privacy'
  and versions.document_id = documents.id
  and versions.version_label = '1.5.1'
  and versions.language = new_lines.language;
