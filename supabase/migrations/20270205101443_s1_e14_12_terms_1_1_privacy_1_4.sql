/*
 * Migration: Terms of use 1.1, Privacy notice 1.4, Community guidelines 1.1, Accessibility
 * statement 1.1 and Contact and company details 1.2, English and Romanian (story S1-E14-12).
 *
 * Why: a ban now has an end. The pages say how long it lasts, that every banned person gets a copy
 * of their data without asking, and when their content is deleted (Robert, 23 Dec 2026, 06:42,
 * 06:45 and 06:52 UTC; GDPR art. 5(1)(e), 15, 17 and 20). They also correct lines that did not
 * match the site ("Because you read", the names in the report form) and use American spelling
 * (Robert, 23 Dec 2026, 07:38 UTC). One line is new: a machine may translate reported text for the
 * moderators, only so that a person can decide on the report (S1-E18-04, DSA art. 14(1) and 16(6);
 * GDPR art. 13(1)(e)). LEGAL decided on 24 Dec 2026 that no change here is an important one
 * (is_material = false), so nobody accepts anything again. The Help page "Writers' rights" says the
 * same exception, so Help and the Terms agree. Words by the LEGAL thread.
 *
 * Ships only with or after the stories that do what the pages say: S1-E13-10, S1-E13-11,
 * S1-E13-12 and S1-E2-32. The flag banned_account_rights goes on in the same release.
 *
 * How: the output of scripts/build-legal-migration.ts, from content/legal/ and content/legal/ro/;
 * brand values are {{tokens}} the Legal centre fills in from src/config/brand.ts. Do not edit the
 * texts by hand.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre. Guarded by supabase/tests/database/626-legal-terms-1-1-privacy-1-4.test.sql.
 */

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'en', $legal_text$Terms of use$legal_text$,
  $legal_text$## In short

- This is the agreement between you and {{operatorName}}, the founder who runs {{productName}}.
- Give your real date of birth when you join. If it turns out to be false, we close the account.
- Your writing stays yours. You give us a narrow, free permission to show it, which ends when you delete it. We never use it to train AI.
- Rate your stories honestly and follow the Community guidelines.
- A person reads every report. We may hide or limit content or remove an unlawful part, but we never change your words, and we always tell you why.
- You can appeal any decision, and you keep every right the law gives you as a consumer.

## What we believe

Writers own what they write. On {{productName}}, anyone can write, be read and talk about stories. Nobody has to give up their work, be tracked or feel unsafe to do it. These terms say what we do, what we never do and what we ask of you.

## 1. This agreement

**In short**

- These terms, the Privacy notice and the Community guidelines are one agreement.
- You accept them when you create an account. Visitors who only read accept the parts about using the site.

**Full text**

These terms are the agreement between you and {{operatorName}} (“we”, “us”), who runs {{productName}} as a private person. If a company takes over {{productName}} later, we will tell you before it does. The agreement then moves to the company on the same terms. Our contact details are on the Contact page.

The Privacy notice and the Community guidelines are part of this agreement. Some features have their own rules, for example a contest or a class space. We show you those rules before you use the feature. They add to these terms. They never take away a right these terms give you.

If you read {{productName}} without an account, sections 6, 7, 8 and 16 apply to you too.

## 2. Who can join

**In short**

- The minimum age to join depends on the country you live in. The “Ages by country” list under these terms shows it.
- We ask for your full date of birth. It must be true. Nobody else on {{productName}} sees it.
- In the UK, Australia and Brazil, Didit also checks your age when you join. We only keep the result.
- If your date of birth turns out to be false, we close the account.
- If you’re under your country’s age for consent (16 in Romania), a parent or guardian also has to say yes.

**Full text**

Age. The minimum age to join depends on the country you live in. “Ages by country”, under these terms, lists every rule we apply. If you’re below the age to join, you can’t sign up, and we keep nothing you typed. You can try again once you’re old enough.

Your country. We don’t ask which country you live in. We read it from your connection when you create your account. We then apply that country’s rules to your account. If you move, or we got your country wrong, tell us through Contact us.

Don’t hide where you are when you create your account, for example with a VPN. If you do, we may apply the rules of the wrong country. That is your responsibility, not ours. You must still follow the age rules of the country you live in. We may close your account if we find that you hid where you were, with a VPN or in another way.

Outside the UK, Australia and Brazil, your date of birth is how we know your age. The protections for under-18s in these terms and the Community guidelines apply from the date you give.

Your date of birth. When you join, we ask for your full date of birth. We use it to apply the age rules on the right day. These rules decide:

- which stories you can see;
- when the protections for under-18s apply;
- whether a parent or guardian has to agree, where your country needs it.

Nobody else on {{productName}} can see your date of birth, your age or any check result. You can’t change your date of birth yourself. If you made a mistake, write to us. We correct it once we’re satisfied the new date is right.

Your date of birth must be true. A false date of birth breaks these terms. Sometimes we have good reason to think a date is false, for example because of:

- a report;
- something you posted;
- something you told us.

We may then ask you for proof of age, and a person on our team checks it. While we check, you can only read. We close the account if the date was false, or if you don’t send proof of age within 14 days. The closing rules in section 15 then apply. If you send proof later and it shows that the date was true, we open the account again.

Are you a parent or guardian? If you think your child joined with a false date of birth, write to us and we’ll act on it.

The age check in the UK, Australia and Brazil. The law in these countries asks platforms to check age properly. So if you join from one of them, Didit checks your age when you sign up. You take a quick selfie on Didit’s page. Didit estimates your age from it.

We keep only the result (for example “18 or over”), how the check was done and when. We never get the photo. Until a check passes, you can only read.

Sometimes the estimate doesn’t match the date of birth you gave. We never close an account because of the estimate alone. We open a support ticket and ask you for proof of age. Send the whole document, not a covered or cropped copy. A person on our team checks it. The Privacy notice explains this under “Proof of age”.

We delete the account if no check passes within 14 days and you haven’t sent proof of age. If you have written something on {{productName}}, we email you first and wait at least 7 days after that email. We may add the check in more countries when their law requires it. We will tell members there first.

The 14 days for the age check start when you join. They start again if you move to a country where the law asks for the check, or when we ask you for proof of age. If a parent or guardian is sending the proof, we wait until their link runs out.

If you’re below your country’s age for consent. In every country there is an age below which a parent or guardian also has to say yes. It is 16 in Romania, 13 in the UK and 14 in Quebec. It is 16 in any country our table doesn’t list.

You give us your parent’s or guardian’s email address and we send them a link. Until they agree, you can only read. If they say no, or don’t answer within 14 days, we delete the account and its data, and we tell you. If they don’t answer and you have written something on {{productName}}, we email you first and wait at least 7 days after that email. Your parent or guardian agrees to these terms together with you.

Members who joined before 12 December 2026. The next time you sign in, we ask for your full date of birth. We also ask you to confirm your email address if you haven’t. Until both are done, you can read but you can’t post, comment or message.

Signing in with Google, Microsoft or Discord. These services don’t tell us how old you are, so the date of birth and, where it applies, the age check still apply.

Teachers. Adults can ask for a Teacher badge by confirming a school email address or sending proof that they teach. Our staff check it and then delete the proof. The badge lets you create class spaces. It is not a background check.

## 3. Your account

**In short**

- One person, one account. Keep your password to yourself.
- Tell us right away if someone else gets in.
- Staff accounts are separate and can’t be used as member accounts.

**Full text**

Your account is for you alone. Don’t share it, sell it or let anyone else use it. Use an email address you can get into, because we use it to keep your account safe. If you lose that address, we may not be able to give the account back.

Keep your password safe and use a different one from your other accounts. If you think someone else got in, change your password, sign out everywhere from Settings and tell us. We won’t hold you responsible for what someone did after you told us they got in.

You choose a username and you can add a pen name. Both must follow the Community guidelines and must not pretend to be someone else, including our staff. Usernames ending in _{{productName}} belong to our staff. You can change your pen name once every 30 days.

You may have one account. If we closed an account of yours for breaking the rules, you may not open another one while the ban lasts, unless we agree in writing. Section 15 says how long a ban lasts.

## 4. Your writing stays yours

**In short**

- You keep every right in what you write.
- You give us a narrow, free permission to store and show it to the readers your settings allow. It ends when you delete the work.
- We never sell or adapt your work. We never use it to train AI, and we never let anyone else do it.

**Full text**

You own what you write. You keep the copyright in your stories, poems, plays, essays, comments, posts and pictures. You also keep your rights as an author. You choose the name your work carries, and your work stays whole.

The permission you give us. When you save or publish anything on {{productName}}, you give us a license on these terms:

- What it covers. We may store your work and show it to the readers your settings allow. We may show it on the {{productName}} website and, once they exist, in the {{productName}} apps. We may copy it only as far as running {{productName}} needs. That means our database, our backups and short-lived caches (temporary copies that help pages load faster).
- The technical versions this needs. We may resize pictures and fit text to different screens. We may show your story’s card (cover, title, blurb and pen name) on shelves, in lists and in link previews. We may let search engines see what your settings and age allow. We may put your work in the export files you ask for.
- What it never covers. We may not sell your work, print it or make an ebook of it. We may not translate, adapt or edit it. There is one exception. If your work is reported and our moderators can’t read its language, a machine may translate it for them, only so that they can decide on the report. We may not use it in advertising outside {{productName}}. We may not give it to anyone to use for their own purposes. We may not use it, or let anyone use it, to train or improve AI. If we ever want any of these, we ask you first, separately and in writing.
- Not exclusive, worldwide and free. Not exclusive means you can publish your work anywhere else. Worldwide means readers can see it wherever {{productName}} is open. Free means neither of us pays the other for the license.
- Companies that help us. Some companies host and run {{productName}} for us, and the Privacy notice lists them. They may handle your work only to do that job for us.
- How long it lasts. It ends when you delete the work, or when the work is deleted with your account. Copies can stay in caches for up to 7 days and in backups for up to 30 days. We keep a copy longer only in two cases. Either the law requires it, or we need it for an open report, a legal case or an authority’s order. We then keep it only for as long as that lasts.
- Who holds it: the operator named on the Contact page. If a company takes over {{productName}} later, the license passes to it on the same terms.

AI and scraping. We reserve the rights in members’ writing against text and data mining. Text and data mining means using software to analyze large amounts of text. We state this in the machine-readable form that EU law recognizes, so that software can read it too.

The text of members’ stories (their chapters) is closed to every AI crawler we know. It is never used to train AI. Every company that handles your work for us is bound by contract not to use it to train AI.

Search engines and AI tools can open a story’s front page and the profiles of adult members, so that people can find them. The front page shows the title, the writer’s pen name, the blurb and the tags. Search engines and AI search tools can also read the text of most public-domain classics.

Forum posts. When you delete your account, your forum posts stay so that conversations still make sense, shown under “Deleted account”. The license for those posts lasts as long as they stay up. Delete a post before you leave if you want it gone, or ask us to remove your personal information from it.

Your copy. You can download your stories as Word files from Settings at any time. Keep your own copy of anything that matters to you.

Copy protection. We switch off right-click and copying on chapter text. That makes copying harder, but it can’t stop it: screenshots still work.

## 5. What you post

**In short**

- Post only what you wrote or may share.
- Rate every story honestly: Everyone, Young Adult or Adult.
- Label fan fiction, parody and AI help.
- A rating never makes banned content allowed.

**Full text**

You’re responsible for everything you publish, post, comment, upload or send.

Your own work. Post only work you wrote, or work you have the right to share. Public-domain work is fine if you say so. Short quotes are fine for review, criticism, comment or parody, if you name the author and the source. Copying someone else’s writing and passing it off as yours is plagiarism, and we remove it.

Fan fiction. You can post fan fiction, parody and other work built on someone else’s world if you follow these rules:

- it is your own writing;
- it isn’t sold;
- it doesn’t copy long passages of the original;
- you label it when you publish.

If a rights holder tells us a fan work breaks their rights, we follow section 7.

Real people. You may write fiction about real public figures if you clearly mark it as fiction. You may not:

- write sexual content about any real person;
- put real people’s private information in a story;
- use fiction to harass, threaten or mock a private person.

Ratings. Rate every story Everyone, Young Adult or Adult, by its strongest part. The “i” next to each rating says who it is for, and so do the Community guidelines. Readers younger than a rating can’t find or open the story, and writers younger than a rating can’t publish at it. So only members of 18 and over can read or publish Adult stories. If we think a rating is too low, we raise it and tell you why. We never lower a rating you chose. A rating never allows something the Community guidelines ban.

Writing with AI. When you publish, choose “No AI”, “AI for brainstorming or outlining” or “Partly AI-written”. Sometimes several readers report that AI wrote a story and the writer didn’t say so. If our moderators confirm it, the story gets an “AI-written, not disclosed” label and you get a warning. We never use AI-detector scores to decide, because they are often wrong.

Pictures. You can upload any picture that shows no real person and is never nude or sexual. This applies to Adult stories too. We may check pictures when they’re uploaded, and a person looks at every picture that’s reported. If a picture shows anyone under 18 in a sexual way, we remove it at once and close the account for good. We also report it where the law requires.

## 6. Things nobody may do on {{productName}}

**In short**

- No breaking the law, the Community guidelines or other people’s rights.
- No bots, scraping, fake accounts, fake reads or getting round our limits.
- No false reports.

**Full text**

Whether or not you have an account, you may not:

- post or send anything illegal, or anything the Community guidelines ban;
- pretend to be someone else, including our staff;
- send spam, chain messages or bulk follows, or advertise outside the places we allow;
- inflate reads, likes, follows or ranks with bots, extra accounts or swaps;
- copy, scrape, crawl or download content from {{productName}} by automated means (search engines may crawl what our settings allow);
- use content from {{productName}} to build a dataset or train AI;
- get round our age rules, safety features, blocks, rate limits or a suspension;
- open a new account while a ban on you lasts;
- break, overload, probe or attack {{productName}};
- try to reach data you aren’t allowed to see;
- make reports you know are false, or report the same thing again and again to harass someone.

If you make false or repeated reports, we may stop dealing with your reports for a while. We tell you why. If you find a security problem, tell us at the contact address.

## 7. Copyright and plagiarism notices

**In short**

- If someone posted your work without permission, tell us through the report form.
- The writer can answer. We decide on the facts and tell both of you.
- Three confirmed copyright breaches close an account.

**Full text**

If you think something on {{productName}} breaks your copyright or another right, use the report form. Choose “Copied from a published work” if the text comes from a book or an article. Choose “Copyright” for any other copy of your work, and “Other” for any other right. Tell us:

- who you are;
- which work is yours;
- where the copy is on {{productName}};
- why you think it breaks your rights.

We may ask for proof.

We tell the writer what was reported and they can answer. If the notice is clear and well founded, we remove or hide the copy. We send the writer a statement of reasons, which is a message that says what we did and why (section 8). If the writer shows the notice was wrong, we put the work back and tell you both.

Each confirmed copyright breach is a strike. A strike lasts 12 months. An account with three live strikes is closed. One serious case, such as uploading a whole published book, can close an account at once. A strike is removed if a counter-notice or an appeal succeeds.

## 8. How moderation works

**In short**

- A person reads every report. The most serious come first.
- Any breach can close an account right away. Breaking the law or the safety rules always does.
- For the Community guidelines we usually warn first. After three strikes, the next breach closes the account.
- We never edit your words, and you always hear why.

**Full text**

Our own team moderates {{productName}}, in Romanian and English. We don’t use outside moderation companies. We don’t scan your writing automatically. We act on reports. If our moderators can’t read the language of a report, a machine may translate it for them. A person always decides. Anyone can report a story, chapter, comment, profile, space, thread, post, picture or message, with or without an account. We deal first with anything that may put a child at risk.

What we may do. If something breaks the law, these terms or the Community guidelines, we may:

- hide a story, chapter or post, or limit who can see it;
- change its settings: where it can be read, whether comments are on, its rating (raise only) and its labels;
- fix its details: category, tags or language;
- remove an unlawful part, or someone’s personal information. We cut out that exact passage and leave a visible “[Removed by the moderation team]” marker;
- hide a cover (an automatic cover shows instead) or hide a title on public screens until you change it;
- add a note to a story we confirmed was copied, or remove it;
- warn you, limit what you can do for a while, suspend your account or close it.

How we choose. Breaking these terms or the Community guidelines can get your account closed right away, without a warning first. What we usually do depends on the kind of rule you broke.

Closed at once. Some rules keep {{productName}} lawful and safe. If you break the law or one of those rules, we close the account right away, with no warning. This covers:

- harm to a child, or grooming;
- terrorist content;
- real threats of violence;
- sharing someone’s intimate images;
- giving a false date of birth;
- hiding where you are when you join, for example with a VPN;
- getting round an age check, a parent’s or guardian’s consent or a ban;
- using someone else’s account or identity;
- buying or selling accounts.

If we must check something first, for example a translation, we suspend the account until we have checked it.

We may also tell the police.

Warnings first. The Community guidelines cover how we treat each other, ratings and labels, spam and playing fair. If you break one of them, we first try to understand what happened. We usually go step by step. Each step is a strike, and a strike stays on the account for 12 months:

1. First strike: a warning, and we explain what to change.
1. Second strike: a warning and a limit for 7 days, for example no comments or messages.
1. Third strike: a warning and a suspension for 30 days.
1. After three strikes, the next breach closes the account.

A serious breach can skip steps.

What we never do. Our staff never edit your words, not even if you ask. We never write a new title for you.

You always hear from us. We record every step. We can undo every step except one: when we delete a picture that shows child abuse, it is gone for good. If we remove or limit anything, or limit your account, you get a statement of reasons. It tells you:

- what we did;
- the facts;
- whether an automatic tool was involved;
- the rule or law we relied on;
- how to challenge the decision.

We may delay telling you only where the law requires it, for example during a police investigation.

Private messages aren’t end-to-end encrypted, which means we can technically read them. We need this to check reported messages. Staff read a private message only when it is part of a report or the law requires it.

Spaces. Space owners and the moderators they pick look after their own space, and teachers moderate their class spaces. Our moderators can act in any space, and their decision comes first.

Authorities. We act on an order to remove terrorist content within one hour. If we learn that someone’s life or safety is at risk, we may tell the police or the emergency services.

## 9. Appeals

**In short**

- You can ask us to look again within six months.
- If you still disagree, you can go to a certified out-of-court body or a court.

**Full text**

You can appeal any decision about your content or your account. Anyone who reported something can also appeal our decision on their report. You have six months. Use the link in our message, or Settings. Where possible, a moderator who didn’t make the first decision looks at it. We tell you the result and why. If we got it wrong, we undo the step.

If you’re in the EU, you can also take the dispute to an out-of-court dispute settlement body certified under the Digital Services Act. We take part in good faith. You can go to court at any time.

## 10. How we rank and recommend

**In short**

- Shelves use everyone’s reads, likes, comments, shares and finished chapters.
- One shelf, “Because you read”, uses the stories you finished. You can turn it off.
- Sponsors can never move a story up a list.

**Full text**

The Read page mixes shelves such as Popular, New, Completed and New and rising, so readers find new writers as well as popular ones. A story’s place on Popular comes from reads, likes, comments, shares and how many readers finish its chapters. Recent activity counts more. We never use private downvotes. Our team picks Featured this week.

Only one shelf is based on what you read. “Because you read” suggests stories based on the ones you finished. It starts on for adults and off for anyone under 18. You can turn it off or on in Settings › Privacy. “Stories like this” uses only totals of what many readers finished, without names. The categories and tags you pick decide which shelves you see first, and you can change them in Settings. You only see stories rated for your age. The “How ranking works” page lists every signal in plain words.

## 11. Ads and sponsors

**In short**

- There are no ads on {{productName}} today.
- If we add them, we will label them and never personalize them. They will never appear inside a story. We’ll update these terms first.

**Full text**

There are no ads or sponsored items on {{productName}} today. If we add ads:

- we label them “Ad”;
- we choose them only from the page on screen, never from anything about you;
- we never show them inside a story’s text or in class spaces;
- we never show them on sign-up, safety, legal and help pages;
- we update these terms and tell you before they start.

Sponsors will never have a say over what we publish, rank or remove.

## 12. Plans and free Pro

**In short**

- {{productName}} is free. Pro is free for early members for a while.
- Free Pro never turns into a paid plan by itself.
- We don’t take payments yet.

**Full text**

How long you get Pro free depends on how you joined:

- if you joined through an invitation link, 24 months from the day you joined;
- if you join by 31 January 2027 (Romanian time), 12 months;
- if both apply, the longer one.

Free Pro costs nothing and we never ask for your card. It never turns into a paid plan by itself. When it ends, your account goes back to the free plan, unless you choose a paid plan yourself. We show on {{productName}} what Pro includes. We tell you at least 30 days before your free Pro ends.

We don’t take payments today. Until we do, every member gets every Premium feature free. Premium means what {{productName}} describes as Premium at the time. Before we take payments, we will add the terms for paid plans and tell you first. They will include your right to cancel within 14 days where the law gives it.

## 13. Other services and links

Links in stories and posts lead to sites we don’t control.

## 14. When these terms change

**In short**

- We give at least 30 days’ notice of an important change, and you accept it before you post again.
- A change never applies to the past.

**Full text**

We change these terms only for a good reason:

- a change in the law, or an order from an authority;
- a new or removed feature;
- a change in how we run {{productName}}, for example if a company takes over;
- misuse or a safety risk we need to deal with;
- to make the terms clearer.

For an important change, we tell you on {{productName}} and by email what changed and why. We give you at least 30 days’ notice, unless the law or a safety risk needs it sooner. You can keep reading, but you accept the new version before you post again. If you don’t want to accept it, you can download your data and delete your account.

A change never applies to things that happened before it. A typo fix or clearer wording that changes no meaning takes effect when we publish it.

You can read these terms in every language that {{productName}} offers. All versions are equally valid. If they ever differ, the one more favorable to you applies. If a short version and the full text seem to disagree, the full text applies and we fix the short version.

## 15. Leaving, suspension and closure

**In short**

- You can delete your account at any time, with 14 days to change your mind.
- We may suspend or close an account that breaks the rules (section 8), and we tell you why.
- Unused accounts close after 5 years.

**Full text**

Leaving. You can delete your account at any time from Settings. We switch it off right away and delete it for good after 14 days. You can change your mind before then. Backups that still hold it are overwritten within 30 days after that. We delete your stories, chapters and comments with the account. Your forum posts stay under “Deleted account”. Download your data and stories first if you want them.

Suspension. While your account is suspended you can still sign in, read, appeal and download your data. You can’t post, comment or message. We tell you how long it lasts.

Closure. If we close your account for breaking the rules, it stays closed. You may not open another one while the ban lasts. We block the email address you used. We may close any new account we reasonably believe is yours. Before we close an account, we tell you and give you the chance to answer. We don’t do this where the harm is serious or the law stops us.

How long a ban lasts. A ban lasts 3 years. The 3 years start on the day we close the account. If you appeal, they start on the day we decide the appeal. If we closed the account because of a sexual image of a child, you may never open another one. If we closed it only because you didn’t send proof of age, the ban lasts 12 months. If you were under 18 when we banned you, you can ask us to end the ban early. A person decides and tells you why.

A copy of your data. When we close your account, we email you a link to a copy of your data, with your stories in it. You don’t have to ask. From what you made, we leave out only what is illegal to share. We tell you what we left out and why. The copy also leaves out details about other people, our internal notes and some security and safety data. Every data download leaves these out. If the law or a police case makes us wait, we send the copy later. If you never confirmed your email address, write to us from that address and we send you the link. The link works for up to 7 days. If it no longer works, ask us for a new one.

What we delete. We delete the stories and everything else in the closed account 12 months after the ban. We email you 30 days before. We delete them sooner, 30 days after we close the account, in two cases. Either we have good reason to think that you’re below the age to join in your country, or a parent or guardian must agree and hasn’t. We send you the copy first. You can ask us to delete them sooner. We then send you the copy first and delete them within one month of your request. While an appeal, a case or an authority’s order is open, we wait with the items it is about. After we delete something, we can’t bring it back, even if you win an appeal. The Privacy notice says what we keep.

Accounts nobody uses. If nobody signs in to an account for 5 years, we close it and delete it. We send the emails described in the Privacy notice first. We then keep its stories, chapters and Story Atlas (not pictures) in a private archive for 5 more years. Nobody reads the archive. To get the stories back, open a new account with the same email address and prove the old one was yours. If you delete your own account, we archive nothing.

If we close {{productName}}, we tell you at least 60 days before, so you can download your data and stories.

If a member dies. A family member or the person handling their estate can write to us. We close the account and, where the law allows, tell them how the stories can be kept.

What stays after the end. Sections 4 (for forum posts that stay up), 7, 9, 16 and 17 keep applying after the agreement ends.

## 16. Our responsibility

**In short**

- We work to keep {{productName}} safe and running, but it may sometimes break.
- We’re responsible for harm we cause, as the law says. Your consumer rights stay.
- Some classics are historical documents we don’t endorse. You open them by choice and answer for what you do with them.

**Full text**

We work to keep {{productName}} safe, private and running and to follow these terms. We can’t promise it will always be available or free of mistakes. We may change or remove features. If we remove one you rely on, we tell you in good time.

The law gives consumers a legal guarantee for digital services, and you keep it. If {{productName}} doesn’t work as these terms describe, we fix it. You also have the remedies the law provides.

We’re responsible for foreseeable harm we cause by breaking these terms or the law. Nothing in these terms limits:

- our responsibility for death or personal injury;
- our responsibility for harm caused on purpose or through gross negligence;
- any right you have as a consumer that the law doesn’t let us limit.

We aren’t responsible for what other people post. We do act on reports, as these terms explain.

Historical documents in the library. Some classics in the library are historical documents that express views we reject. One example is extremist political writing from the far right or far left. We host them only so people can study and understand history. Hosting them doesn’t mean we agree with or recommend them.

- Adult rating: these works are rated Adult.
- Confirmation required: you must confirm a notice before reading them.
- Legal limits: they are hidden in countries where the law bans them.
- Your responsibility: reading them is your choice, and you’re responsible for what you do with what you read. As far as the law allows, we aren’t responsible for any reader’s views, choices or actions. We keep every responsibility that the law doesn’t let us limit (see above).

## 17. Complaints, the law and courts

**In short**

- Tell us first. We answer in Romanian or English.
- Swedish law applies, but you keep the consumer protection of the country you live in and can go to court there.

**Full text**

If something goes wrong, tell us first through Contact us or at the contact address. For decisions about content or accounts, use the appeal routes in section 9.

If you’re not happy with how we handled a complaint, you can go to:

- Allmänna reklamationsnämnden (ARN, the Swedish board for consumer disputes), or the consumer body where you live;
- Konsumentverket (the Swedish consumer authority), or the consumer authority where you live, for example ANPC in Romania;
- PTS (called Digitaliseringsmyndigheten from 1 January 2027), the Swedish authority that supervises online platforms, or the Digital Services Coordinator in your own EU country, for example ANCOM in Romania.

Swedish law governs these terms. Wherever you live, in the EU or elsewhere, you keep the protection of your country’s mandatory consumer laws. You can go to court there. We never ask consumers to give up the right to go to court or to join a group claim.

If a court finds part of these terms invalid, the rest still applies. If we don’t enforce a term right away, we can still enforce it later.
$legal_text$,
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'ro', $legal_text$Termeni de utilizare$legal_text$,
  $legal_text$## Pe scurt

- Acesta este acordul dintre tine și {{operatorName}}, fondatorul care administrează {{productName}}.
- Când te înscrii, dă-ne data ta reală de naștere. Dacă se dovedește falsă, închidem contul.
- Ce scrii rămâne al tău. Ne dai o permisiune restrânsă și gratuită să arătăm ce scrii, care se încheie când ștergi textul. Nu îl folosim niciodată ca să antrenăm AI.
- Clasifică-ți poveștile cinstit și respectă Regulile comunității.
- Un om citește fiecare raportare. Putem ascunde sau limita un conținut ori tăia o parte ilegală, dar nu îți schimbăm niciodată cuvintele și îți spunem mereu de ce.
- Poți contesta orice decizie și păstrezi toate drepturile pe care ți le dă legea ca consumator.

## Ce credem

Scriitorii dețin ce scriu. Pe {{productName}}, oricine poate să scrie, să fie citit și să vorbească despre povești. Nimeni nu trebuie să-și cedeze munca, să fie urmărit sau să se simtă în nesiguranță. Acești termeni spun ce facem, ce nu facem niciodată și ce îți cerem.

## 1. Acest acord

**Pe scurt**

- Acești termeni, Nota de confidențialitate și Regulile comunității formează un singur acord.
- Îi accepți când îți creezi un cont. Vizitatorii care doar citesc acceptă părțile despre folosirea site-ului.

**Text complet**

Acești termeni sunt acordul dintre tine și {{operatorName}} („noi”), care administrează {{productName}} ca persoană fizică. Dacă o companie preia {{productName}} mai târziu, îți spunem înainte. Acordul trece atunci la companie, în aceleași condiții. Datele noastre de contact sunt pe pagina Contact.

Nota de confidențialitate și Regulile comunității fac parte din acest acord. Unele funcții au regulile lor, de exemplu un concurs sau un spațiu de clasă. Îți arătăm acele reguli înainte să folosești funcția. Ele se adaugă acestor termeni. Nu îți iau niciodată un drept pe care ți-l dau acești termeni.

Dacă citești {{productName}} fără cont, secțiunile 6, 7, 8 și 16 se aplică și ție.

## 2. Cine se poate înscrie

**Pe scurt**

- Vârsta minimă de înscriere depinde de țara în care locuiești. Lista „Vârste pe țări” de sub acești termeni o arată.
- Îți cerem data completă a nașterii. Trebuie să fie adevărată. Nimeni altcineva de pe {{productName}} nu o vede.
- În Regatul Unit, Australia și Brazilia, Didit îți verifică și vârsta când te înscrii. Noi păstrăm doar rezultatul.
- Dacă data nașterii se dovedește falsă, închidem contul.
- Dacă ai sub vârsta de acord din țara ta (16 ani în România), e nevoie și de acordul unui părinte sau tutore.

**Text complet**

Vârsta. Vârsta minimă de înscriere depinde de țara în care locuiești. „Vârste pe țări”, sub acești termeni, arată fiecare regulă pe care o aplicăm. Dacă ești sub vârsta de înscriere, nu te poți înscrie și nu păstrăm nimic din ce ai scris. Poți încerca din nou când ai vârsta potrivită.

Țara ta. Nu te întrebăm în ce țară locuiești. O citim din conexiunea ta când îți creezi contul. Apoi aplicăm contului tău regulile acelei țări. Dacă te muți sau am greșit țara, spune-ne prin Contactează-ne.

Nu ascunde unde ești când îți creezi contul, de exemplu cu un VPN. Dacă o faci, putem aplica regulile altei țări decât a ta. Asta e responsabilitatea ta, nu a noastră. Trebuie să respecți în continuare regulile de vârstă din țara în care locuiești. Îți putem închide contul dacă aflăm că ai ascuns unde erai, cu un VPN sau în alt fel.

În afara Regatului Unit, Australiei și Braziliei, data nașterii este felul în care îți știm vârsta. Protecțiile pentru cei sub 18 ani din acești termeni și din Regulile comunității se aplică pornind de la data pe care o dai.

Data nașterii. Când te înscrii, îți cerem data completă a nașterii. O folosim ca să aplicăm regulile de vârstă în ziua potrivită. Aceste reguli hotărăsc:

- ce povești poți vedea;
- când se aplică protecțiile pentru cei sub 18 ani;
- dacă trebuie să fie de acord un părinte sau tutore, acolo unde țara ta o cere.

Nimeni altcineva de pe {{productName}} nu îți poate vedea data nașterii, vârsta sau vreun rezultat al verificării. Nu îți poți schimba singur data nașterii. Dacă ai greșit, scrie-ne. O corectăm după ce ne convingem că noua dată e corectă.

Data nașterii trebuie să fie adevărată. O dată a nașterii falsă încalcă acești termeni. Uneori avem motive serioase să credem că o dată e falsă, de exemplu din cauza:

- unei raportări;
- a ceva ce ai publicat;
- a ceva ce ne-ai spus.

Atunci îți putem cere o dovadă a vârstei, pe care o verifică un om din echipa noastră. Cât timp verificăm, poți doar să citești. Închidem contul dacă data era falsă sau dacă nu trimiți dovada vârstei în 14 zile. Se aplică atunci regulile de închidere din secțiunea 15. Dacă trimiți dovada mai târziu și ea arată că data era adevărată, redeschidem contul.

Ești părinte sau tutore? Dacă crezi că copilul tău s-a înscris cu o dată a nașterii falsă, scrie-ne și ne ocupăm.

Verificarea vârstei în Regatul Unit, Australia și Brazilia. Legea din aceste țări cere platformelor să verifice vârsta cum trebuie. De aceea, dacă te înscrii din una dintre ele, Didit îți verifică vârsta la înscriere. Îți faci un selfie rapid pe pagina Didit. Didit îți estimează vârsta din el.

Păstrăm doar rezultatul (de exemplu „18 ani sau peste”), cum s-a făcut verificarea și când. Nu primim niciodată fotografia. Până trece o verificare, poți doar să citești.

Uneori estimarea nu se potrivește cu data nașterii pe care ai dat-o. Nu închidem niciodată un cont doar din cauza estimării. Deschidem un tichet de asistență și îți cerem o dovadă a vârstei. Trimite documentul întreg, nu o copie acoperită sau tăiată. Un om din echipa noastră îl verifică. Nota de confidențialitate explică asta la „Dovada vârstei”.

Ștergem contul dacă nicio verificare nu trece în 14 zile și nu ai trimis o dovadă a vârstei. Dacă ai scris ceva pe {{productName}}, îți trimitem întâi un email și așteptăm cel puțin 7 zile după el. Putem adăuga verificarea și în alte țări, când legea lor o cere. Le spunem întâi membrilor de acolo.

Cele 14 zile pentru verificarea vârstei încep când te înscrii. Încep din nou dacă te muți într-o țară unde legea cere verificarea sau când îți cerem o dovadă a vârstei. Dacă un părinte sau tutore trimite dovada, așteptăm până expiră linkul lui.

Dacă ai sub vârsta de acord din țara ta. În fiecare țară există o vârstă sub care trebuie să spună da și un părinte sau tutore. Este 16 ani în România, 13 în Regatul Unit și 14 în Quebec. Este 16 ani în orice țară care nu e în tabelul nostru.

Ne dai adresa de email a părintelui sau tutorelui tău și îi trimitem un link. Până când este de acord, poți doar să citești. Dacă spune nu sau nu răspunde în 14 zile, ștergem contul și datele lui și îți spunem. Dacă nu răspunde și ai scris ceva pe {{productName}}, îți trimitem întâi un email și așteptăm cel puțin 7 zile după el. Părintele sau tutorele tău acceptă acești termeni împreună cu tine.

Membrii înscriși înainte de 12 decembrie 2026. Data viitoare când te conectezi, îți cerem data completă a nașterii. Îți cerem și să-ți confirmi adresa de email, dacă nu ai făcut-o. Până le faci pe amândouă, poți citi, dar nu poți publica, comenta sau trimite mesaje.

Conectarea cu Google, Microsoft sau Discord. Aceste servicii nu ne spun câți ani ai, așa că data nașterii și, acolo unde se aplică, verificarea vârstei rămân valabile.

Profesori. Adulții pot cere o insignă de Profesor confirmând o adresă de email a școlii sau trimițând o dovadă că predau. Echipa noastră o verifică și apoi șterge dovada. Insigna îți permite să creezi spații de clasă. Nu este o verificare a trecutului unei persoane.

## 3. Contul tău

**Pe scurt**

- O persoană, un cont. Parola rămâne doar la tine.
- Spune-ne imediat dacă intră altcineva în cont.
- Conturile echipei sunt separate și nu pot fi folosite drept conturi de membru.

**Text complet**

Contul este doar al tău. Nu îl împărți, nu îl vinde și nu lăsa pe altcineva să-l folosească. Folosește o adresă de email la care ai acces, pentru că prin ea îți păstrăm contul în siguranță. Dacă pierzi adresa, s-ar putea să nu-ți putem da contul înapoi.

Păstrează-ți parola în siguranță și folosește una diferită de cele de la alte conturi. Dacă crezi că a intrat altcineva, schimbă-ți parola, deconectează-te de peste tot din Setări și spune-ne. Nu te facem răspunzător pentru ce a făcut cineva după ce ne-ai spus că a intrat în cont.

Îți alegi un nume de utilizator și poți adăuga un pseudonim. Amândouă trebuie să respecte Regulile comunității și să nu se dea drept altcineva, inclusiv drept echipa noastră. Numele de utilizator care se termină în _{{productName}} aparțin echipei noastre. Îți poți schimba pseudonimul o dată la 30 de zile.

Poți avea un singur cont. Dacă ți-am închis un cont pentru încălcarea regulilor, nu poți deschide altul cât timp durează interdicția, decât dacă suntem de acord în scris. Secțiunea 15 spune cât durează o interdicție.

## 4. Ce scrii rămâne al tău

**Pe scurt**

- Păstrezi toate drepturile pentru ce scrii.
- Ne dai o permisiune restrânsă și gratuită să păstrăm textele și să le arătăm cititorilor pe care îi permit setările tale. Se încheie când ștergi textul.
- Nu îți vindem și nu îți adaptăm niciodată textele. Nu le folosim niciodată ca să antrenăm AI și nu lăsăm pe altcineva să o facă.

**Text complet**

Ce scrii este al tău. Păstrezi drepturile de autor pentru poveștile, poeziile, piesele de teatru, eseurile, comentariile, postările și imaginile tale. Păstrezi și drepturile morale de autor. Tu alegi numele care apare pe opera ta, iar opera rămâne întreagă.

Permisiunea pe care ne-o dai. Când salvezi sau publici ceva pe {{productName}}, ne dai o licență în aceste condiții:

- Ce acoperă. Îți putem păstra textele și le putem arăta cititorilor pe care îi permit setările tale. Le putem arăta pe site-ul {{productName}} și, când vor exista, în aplicațiile {{productName}}. Le putem copia doar cât e nevoie ca {{productName}} să funcționeze. Asta înseamnă baza noastră de date, copiile de siguranță și memoriile cache de scurtă durată. Memoriile cache sunt copii temporare care ajută paginile să se încarce mai repede.
- Versiunile tehnice de care e nevoie pentru asta. Putem redimensiona imaginile și potrivi textul pe ecrane diferite. Putem arăta cardul poveștii (copertă, titlu, descriere și pseudonim) pe rafturi, în liste și în previzualizările linkurilor. Putem lăsa motoarele de căutare să vadă ce permit setările și vârsta ta. Putem include textele în fișierele de export pe care le ceri.
- Ce nu acoperă niciodată. Nu avem voie să vindem textele tale, să le tipărim sau să facem din ele o carte electronică. Nu avem voie să le traducem, să le adaptăm sau să le edităm. Există o singură excepție. Dacă un text de-al tău este raportat și moderatorii noștri nu îi cunosc limba, textul poate fi tradus automat pentru ei, doar ca să poată decide asupra raportării. Nu avem voie să le folosim în reclame în afara {{productName}}. Nu avem voie să le dăm cuiva ca să le folosească în scopurile lui. Nu avem voie să le folosim, nici să lăsăm pe altcineva să le folosească, ca să antreneze sau să îmbunătățească AI. Dacă vom vrea vreodată oricare dintre acestea, te întrebăm întâi, separat și în scris.
- Neexclusivă, mondială și gratuită. Neexclusivă înseamnă că îți poți publica textele oriunde altundeva. Mondială înseamnă că cititorii le pot vedea oriunde e deschis {{productName}}. Gratuită înseamnă că niciunul dintre noi nu plătește licența.
- Companiile care ne ajută. Unele companii găzduiesc și administrează {{productName}} pentru noi, iar Nota de confidențialitate le enumeră. Se pot ocupa de textele tale doar ca să facă acea treabă pentru noi.
- Cât durează. Se încheie când ștergi textul sau când textul e șters odată cu contul tău. Copiile pot rămâne în cache cel mult 7 zile și în copiile de siguranță cel mult 30 de zile. Păstrăm o copie mai mult doar în două cazuri. Fie legea o cere, fie avem nevoie de ea pentru o raportare deschisă, un caz juridic ori un ordin al unei autorități. O păstrăm atunci doar cât durează acestea.
- Cine o deține: operatorul numit pe pagina Contact. Dacă o companie preia {{productName}} mai târziu, licența trece la ea, în aceleași condiții.

AI și extragerea automată. Ne rezervăm drepturile asupra textelor membrilor împotriva extragerii de text și date. Extragerea de text și date înseamnă folosirea unui program ca să analizeze cantități mari de text. Spunem asta în forma pe care legea UE o recunoaște și care poate fi citită automat, ca să o poată citi și programele.

Textul poveștilor membrilor (capitolele lor) este închis tuturor crawlerelor de AI pe care le cunoaștem. Nu este folosit niciodată pentru a antrena AI. Fiecare companie care se ocupă de textele tale pentru noi este obligată prin contract să nu le folosească pentru a antrena AI.

Motoarele de căutare și instrumentele de AI pot deschide pagina de prezentare a unei povești și profilurile membrilor adulți, ca oamenii să le poată găsi. Pagina de prezentare arată titlul, pseudonimul scriitorului, descrierea și etichetele. Motoarele de căutare și instrumentele de căutare cu AI pot citi și textul celor mai mulți clasici din domeniul public.

Postările de pe forum. Când îți ștergi contul, postările tale de pe forum rămân, ca discuțiile să aibă în continuare sens, și apar sub „Cont șters”. Licența pentru aceste postări durează cât timp rămân publicate. Șterge o postare înainte să pleci dacă vrei să dispară sau cere-ne să scoatem din ea informațiile tale personale.

Copia ta. Îți poți descărca oricând poveștile ca fișiere Word din Setări. Păstrează-ți propria copie a tot ce contează pentru tine.

Protecția la copiere. Oprim clicul dreapta și copierea pe textul capitolelor. Asta face copierea mai grea, dar nu o poate opri: capturile de ecran tot merg.

## 5. Ce publici

**Pe scurt**

- Publică doar ce ai scris tu sau ce ai dreptul să împarți.
- Clasifică fiecare poveste cinstit: Pentru toți, Young Adult sau Adulți.
- Marchează fan fiction-ul, parodia și ajutorul de la AI.
- O clasificare nu face niciodată permis un conținut interzis.

**Text complet**

Răspunzi pentru tot ce publici, postezi, comentezi, încarci sau trimiți.

Textele tale. Publică doar ce ai scris tu sau ce ai dreptul să împarți. Operele din domeniul public sunt în regulă dacă spui asta. Citatele scurte sunt în regulă pentru recenzie, critică, comentariu sau parodie, dacă numești autorul și sursa. Să copiezi scrisul altcuiva și să-l dai drept al tău este plagiat și îl ștergem.

Fan fiction. Poți publica fan fiction, parodie și alte texte construite pe lumea altcuiva dacă respecți aceste reguli:

- textul e scris de tine;
- nu e vândut;
- nu copiază pasaje lungi din original;
- îl marchezi când îl publici.

Dacă un deținător de drepturi ne spune că un text de fan fiction îi încalcă drepturile, urmăm secțiunea 7.

Oameni reali. Poți scrie ficțiune despre persoane publice reale dacă o marchezi clar ca ficțiune. Nu ai voie:

- să scrii conținut sexual despre vreo persoană reală;
- să pui într-o poveste informațiile private ale unor oameni reali;
- să folosești ficțiunea ca să hărțuiești, să ameninți sau să ridiculizezi o persoană privată.

Clasificări. Clasifică fiecare poveste Pentru toți, Young Adult sau Adulți, după partea ei cea mai puternică. „i”-ul de lângă fiecare clasificare spune pentru cine este, la fel ca Regulile comunității. Cititorii mai tineri decât o clasificare nu pot găsi și nu pot deschide povestea, iar scriitorii mai tineri decât ea nu pot publica la acea clasificare. Așadar, doar membrii de la 18 ani în sus pot citi sau publica povești pentru Adulți. Dacă credem că o clasificare e prea mică, o ridicăm și îți spunem de ce. Nu coborâm niciodată o clasificare aleasă de tine. O clasificare nu permite niciodată ceva ce Regulile comunității interzic.

Scrisul cu AI. Când publici, alege „Fără AI”, „AI pentru idei sau schiță” sau „Scrisă parțial cu AI”. Uneori mai mulți cititori raportează că o poveste e scrisă cu AI, iar scriitorul nu a spus asta. Dacă moderatorii noștri confirmă, povestea primește eticheta „Scrisă cu AI, nedeclarat” și tu primești un avertisment. Nu folosim niciodată scorurile detectoarelor de AI ca să decidem, pentru că greșesc des.

Imagini. Poți încărca orice imagine care nu arată o persoană reală și nu e niciodată nudă sau sexuală. Asta se aplică și poveștilor pentru Adulți. Putem verifica imaginile când sunt încărcate, iar un om se uită la fiecare imagine raportată. Dacă o imagine arată pe cineva sub 18 ani în mod sexual, o ștergem pe loc și închidem contul definitiv. O și raportăm acolo unde legea o cere.

## 6. Ce nu are voie nimeni să facă pe {{productName}}

**Pe scurt**

- Fără încălcarea legii, a Regulilor comunității sau a drepturilor altora.
- Fără roboți, extragere automată, conturi false, citiri false sau ocolirea limitelor noastre.
- Fără raportări false.

**Text complet**

Fie că ai cont, fie că nu, nu ai voie:

- să publici sau să trimiți ceva ilegal ori ceva ce interzic Regulile comunității;
- să te dai drept altcineva, inclusiv drept echipa noastră;
- să trimiți spam, mesaje în lanț sau urmăriri în masă ori să faci reclamă în afara locurilor în care o permitem;
- să umfli citirile, aprecierile, urmăritorii sau clasamentele cu roboți, conturi în plus sau schimburi;
- să copiezi, să extragi, să parcurgi sau să descarci conținut de pe {{productName}} prin mijloace automate (motoarele de căutare pot parcurge ce permit setările noastre);
- să folosești conținut de pe {{productName}} ca să construiești un set de date sau să antrenezi AI;
- să ocolești regulile noastre de vârstă, funcțiile de siguranță, blocările, limitele sau o suspendare;
- să deschizi un cont nou cât timp ai o interdicție;
- să strici, să supraîncarci, să testezi sau să ataci {{productName}};
- să încerci să ajungi la date pe care nu ai voie să le vezi;
- să faci raportări despre care știi că sunt false sau să raportezi același lucru iar și iar ca să hărțuiești pe cineva.

Dacă faci raportări false sau repetate, putem să nu mai tratăm o vreme raportările tale. Îți spunem de ce. Dacă găsești o problemă de securitate, spune-ne la adresa de contact.

## 7. Notificări privind drepturile de autor și plagiatul

**Pe scurt**

- Dacă cineva ți-a publicat textul fără permisiune, spune-ne prin formularul de raportare.
- Autorul poate răspunde. Decidem pe baza faptelor și vă spunem amândurora.
- Trei încălcări confirmate ale drepturilor de autor închid un cont.

**Text complet**

Dacă crezi că ceva de pe {{productName}} îți încalcă drepturile de autor sau un alt drept, folosește formularul de raportare. Alege „Copiat dintr-o lucrare publicată” dacă textul vine dintr-o carte sau dintr-un articol. Alege „Drepturi de autor” pentru orice altă copie a operei tale și „Altceva” pentru orice alt drept. Spune-ne:

- cine ești;
- care operă e a ta;
- unde e copia pe {{productName}};
- de ce crezi că îți încalcă drepturile.

Îți putem cere dovezi.

Îi spunem autorului ce s-a raportat și poate răspunde. Dacă notificarea e clară și întemeiată, ștergem sau ascundem copia. Îi trimitem autorului o expunere a motivelor, adică un mesaj care spune ce am făcut și de ce (secțiunea 8). Dacă autorul arată că notificarea era greșită, punem textul înapoi și vă spunem amândurora.

Fiecare încălcare confirmată a drepturilor de autor înseamnă o abatere. O abatere durează 12 luni. Un cont cu trei abateri în vigoare este închis. Un singur caz grav, de exemplu încărcarea unei cărți publicate întregi, poate închide un cont pe loc. O abatere se șterge dacă reușește o contranotificare sau o contestație.

## 8. Cum funcționează moderarea

**Pe scurt**

- Un om citește fiecare raportare. Cele mai grave vin primele.
- Orice încălcare poate închide un cont imediat. Încălcarea legii sau a regulilor de siguranță îl închide mereu.
- Pentru Regulile comunității de obicei avertizăm întâi. După trei avertismente, următoarea încălcare închide contul.
- Nu îți edităm niciodată cuvintele și afli mereu de ce.

**Text complet**

Echipa noastră moderează {{productName}}, în română și engleză. Nu folosim companii de moderare din afară. Nu îți scanăm automat scrisul. Acționăm pe baza raportărilor. Dacă moderatorii noștri nu cunosc limba unei raportări, textul poate fi tradus automat pentru ei. Decizia o ia întotdeauna o persoană. Oricine poate raporta, cu sau fără cont. Se pot raporta povești, capitole, comentarii, profiluri, spații, discuții, postări, imagini și mesaje. Ne ocupăm întâi de tot ce poate pune un copil în pericol.

Ce putem face. Dacă ceva încalcă legea, acești termeni sau Regulile comunității, putem:

- să ascundem o poveste, un capitol sau o postare ori să limităm cine o poate vedea;
- să-i schimbăm setările: unde poate fi citită, dacă sunt pornite comentariile, clasificarea (doar în sus) și etichetele;
- să-i corectăm detaliile: categoria, etichetele sau limba;
- să tăiem o parte ilegală sau informațiile personale ale cuiva. Scoatem exact acel pasaj și lăsăm un marcaj vizibil „[Șters de echipa de moderare]”;
- să ascundem o copertă (apare în schimb o copertă automată) sau să ascundem un titlu pe ecranele publice până îl schimbi;
- să adăugăm o notă la o poveste despre care am confirmat că e copiată sau s-o ștergem;
- să te avertizăm, să-ți limităm o vreme ce poți face, să-ți suspendăm contul sau să-l închidem.

Cum alegem. Dacă încalci acești termeni sau Regulile comunității, contul tău poate fi închis imediat, fără un avertisment înainte. Ce facem de obicei depinde de tipul regulii încălcate.

Închis pe loc. Unele reguli țin {{productName}} legal și sigur. Dacă încalci legea sau una dintre aceste reguli, închidem contul imediat, fără avertisment. Asta înseamnă:

- răul făcut unui copil sau grooming-ul;
- conținutul terorist;
- amenințările reale cu violență;
- distribuirea imaginilor intime ale cuiva;
- o dată a nașterii falsă;
- ascunderea locului în care ești când te înscrii, de exemplu cu un VPN;
- ocolirea unei verificări a vârstei, a acordului unui părinte sau tutore ori a unei interdicții;
- folosirea contului sau a identității altcuiva;
- cumpărarea sau vânzarea de conturi.

Dacă trebuie să verificăm întâi ceva, de exemplu o traducere, suspendăm contul până terminăm verificarea.

Putem anunța și poliția.

Întâi avertismente. Regulile comunității spun cum ne purtăm unii cu alții și cum folosim clasificările și etichetele. Ele acoperă și spamul și jocul corect. Dacă încalci una dintre ele, încercăm întâi să înțelegem ce s-a întâmplat. De obicei mergem pas cu pas. Fiecare pas e un avertisment care rămâne pe cont 12 luni:

1. Primul avertisment: îți explicăm ce să schimbi.
1. Al doilea avertisment: și o limită de 7 zile, de exemplu fără comentarii sau mesaje.
1. Al treilea avertisment: și o suspendare de 30 de zile.
1. După trei avertismente, următoarea încălcare închide contul.

O încălcare gravă poate sări peste pași.

Ce nu facem niciodată. Echipa noastră nu îți editează niciodată cuvintele, nici dacă ne ceri. Nu îți scriem niciodată un titlu nou.

Afli mereu de la noi. Înregistrăm fiecare pas. Putem anula orice pas, cu o singură excepție: când ștergem o imagine care arată abuzuri asupra copiilor, ea dispare definitiv. Dacă ștergem sau limităm ceva ori îți limităm contul, primești o expunere a motivelor. Ea îți spune:

- ce am făcut;
- faptele;
- dacă a fost implicat un instrument automat;
- regula sau legea pe care ne-am bazat;
- cum poți contesta decizia.

Putem amâna să-ți spunem doar când legea o cere, de exemplu în timpul unei anchete a poliției.

Mesajele private nu sunt criptate end-to-end, adică tehnic le putem citi. Avem nevoie de asta ca să verificăm mesajele raportate. Echipa citește un mesaj privat doar când face parte dintr-o raportare sau când legea o cere.

Spații. Proprietarii spațiilor și moderatorii pe care îi aleg au grijă de propriul spațiu, iar profesorii își moderează spațiile de clasă. Moderatorii noștri pot acționa în orice spațiu, iar decizia lor are întâietate.

Autorități. Acționăm în cel mult o oră la un ordin de ștergere a unui conținut terorist. Dacă aflăm că viața sau siguranța cuiva e în pericol, putem anunța poliția sau serviciile de urgență.

## 9. Contestații

**Pe scurt**

- Ne poți cere să ne uităm din nou în cel mult șase luni.
- Dacă tot nu ești de acord, poți merge la un organism extrajudiciar certificat sau în instanță.

**Text complet**

Poți contesta orice decizie despre conținutul sau contul tău. Oricine a raportat ceva poate contesta și decizia noastră despre raportarea lui. Ai la dispoziție șase luni. Folosește linkul din mesajul nostru sau Setările. Când se poate, se uită la ea un moderator care nu a luat prima decizie. Îți spunem rezultatul și de ce. Dacă am greșit, anulăm pasul.

Dacă ești în UE, poți duce disputa și la un organism de soluționare extrajudiciară a litigiilor certificat conform Regulamentului privind serviciile digitale. Participăm cu bună-credință. Poți merge oricând în instanță.

## 10. Cum ordonăm și recomandăm

**Pe scurt**

- Rafturile folosesc citirile, aprecierile, comentariile, distribuirile și capitolele terminate ale tuturor.
- Un singur raft, „Pentru că ai citit”, folosește poveștile pe care le-ai terminat tu. Îl poți opri.
- Sponsorii nu pot niciodată să urce o poveste într-o listă.

**Text complet**

Pagina Citește amestecă rafturi precum Populare, Noi, Terminate și Noi în ascensiune, ca cititorii să găsească și scriitori noi, nu doar pe cei populari. Locul unei povești în Populare vine din citiri, aprecieri, comentarii, distribuiri și din câți cititori îi termină capitolele. Activitatea recentă contează mai mult. Nu folosim niciodată voturile negative private. Echipa noastră alege Recomandarea săptămânii.

Un singur raft pornește de la ce citești. „Pentru că ai citit” îți sugerează povești pornind de la cele pe care le-ai terminat. Este pornit la început pentru adulți și oprit pentru cei sub 18 ani. Îl poți opri sau porni din Setări › Confidențialitate. „Povești asemănătoare” folosește doar totaluri fără nume, din ce au terminat mulți cititori. Categoriile și etichetele pe care le alegi decid ce rafturi vezi primele și le poți schimba în Setări. Vezi doar povești clasificate pentru vârsta ta. Pagina „Cum funcționează clasamentul” enumeră fiecare semnal pe înțelesul tuturor.

## 11. Reclame și sponsori

**Pe scurt**

- Azi nu există reclame pe {{productName}}.
- Dacă le adăugăm, le marcăm și nu le personalizăm niciodată. Nu vor apărea niciodată în interiorul unei povești. Înainte actualizăm acești termeni.

**Text complet**

Azi nu există reclame sau conținut sponsorizat pe {{productName}}. Dacă adăugăm reclame:

- le marcăm „Reclamă”;
- le alegem doar după pagina de pe ecran, niciodată după ceva despre tine;
- nu le arătăm niciodată în textul unei povești sau în spațiile de clasă;
- nu le arătăm niciodată pe paginile de înscriere, siguranță, juridice și de ajutor;
- actualizăm acești termeni și îți spunem înainte să înceapă.

Sponsorii nu vor avea niciodată un cuvânt de spus despre ce publicăm, cum ordonăm sau ce ștergem.

## 12. Planuri și Pro gratuit

**Pe scurt**

- {{productName}} este gratuit. Pro este gratuit o vreme pentru primii membri.
- Pro gratuit nu devine niciodată de la sine un plan plătit.
- Încă nu primim plăți.

**Text complet**

Cât timp ai Pro gratuit depinde de cum te-ai înscris:

- dacă te-ai înscris printr-un link de invitație, 24 de luni din ziua în care te-ai înscris;
- dacă te înscrii până la 31 ianuarie 2027 (ora României), 12 luni;
- dacă se aplică amândouă, perioada mai lungă.

Pro gratuit nu costă nimic și nu îți cerem niciodată cardul. Nu devine niciodată de la sine un plan plătit. Când se termină, contul tău revine la planul gratuit, în afară de cazul în care alegi tu un plan plătit. Arătăm pe {{productName}} ce include Pro. Îți spunem cu cel puțin 30 de zile înainte să se termine Pro gratuit.

Azi nu primim plăți. Cât timp nu primim plăți, fiecare membru primește gratuit toate funcțiile Premium. Premium înseamnă ce descrie {{productName}} ca Premium la acel moment. Înainte să primim plăți, adăugăm termenii pentru planurile plătite și îți spunem întâi. Ei vor include dreptul tău de a renunța în 14 zile, acolo unde legea ți-l dă.

## 13. Alte servicii și linkuri

Linkurile din povești și postări duc la site-uri pe care nu le controlăm.

## 14. Când se schimbă acești termeni

**Pe scurt**

- Anunțăm o schimbare importantă cu cel puțin 30 de zile înainte, iar tu o accepți înainte să publici din nou.
- O schimbare nu se aplică niciodată trecutului.

**Text complet**

Schimbăm acești termeni doar pentru un motiv întemeiat:

- o schimbare a legii sau un ordin al unei autorități;
- o funcție nouă sau scoasă;
- o schimbare în felul în care administrăm {{productName}}, de exemplu dacă îl preia o companie;
- un abuz sau un risc pentru siguranță de care trebuie să ne ocupăm;
- ca să facem termenii mai clari.

Pentru o schimbare importantă, îți spunem pe {{productName}} și pe email ce s-a schimbat și de ce. Îți dăm un preaviz de cel puțin 30 de zile. Preavizul poate fi mai scurt doar dacă o cere legea sau un risc pentru siguranță. Poți citi în continuare, dar accepți noua versiune înainte să publici din nou. Dacă nu vrei s-o accepți, îți poți descărca datele și îți poți șterge contul.

O schimbare nu se aplică niciodată lucrurilor petrecute înainte de ea. Corectarea unei greșeli de scriere sau o formulare mai clară care nu schimbă sensul se aplică din momentul în care o publicăm.

Poți citi acești termeni în fiecare limbă pe care o oferă {{productName}}. Toate versiunile au aceeași valoare. Dacă vreodată diferă, se aplică versiunea mai favorabilă ție. Dacă versiunea scurtă și textul complet par să nu se potrivească, se aplică textul complet și corectăm versiunea scurtă.

## 15. Plecarea, suspendarea și închiderea

**Pe scurt**

- Îți poți șterge contul oricând și ai 14 zile să te răzgândești.
- Putem suspenda sau închide un cont care încalcă regulile (secțiunea 8) și îți spunem de ce.
- Conturile nefolosite se închid după 5 ani.

**Text complet**

Plecarea. Îți poți șterge contul oricând din Setări. Îl oprim imediat și îl ștergem definitiv după 14 zile. Până atunci te poți răzgândi. Copiile de siguranță care încă îl conțin sunt suprascrise în cel mult 30 de zile după aceea. Ștergem poveștile, capitolele și comentariile tale odată cu contul. Postările de pe forum rămân sub „Cont șters”. Descarcă-ți întâi datele și poveștile dacă le vrei.

Suspendarea. Cât timp contul tău e suspendat, te poți conecta în continuare, poți citi, contesta și descărca datele. Nu poți publica, comenta sau trimite mesaje. Îți spunem cât durează.

Închiderea. Dacă îți închidem contul pentru încălcarea regulilor, rămâne închis. Nu poți deschide altul cât timp durează interdicția. Blocăm adresa de email pe care ai folosit-o. Putem închide orice cont nou despre care credem în mod rezonabil că e al tău. Înainte să închidem un cont, te anunțăm și îți dăm ocazia să răspunzi. Nu facem asta când răul e grav sau legea ne oprește.

Cât durează o interdicție. O interdicție durează 3 ani. Cei 3 ani încep în ziua în care închidem contul. Dacă faci contestație, încep în ziua în care decidem contestația. Dacă am închis contul din cauza unei imagini sexuale cu un copil, nu mai poți deschide niciodată altul. Dacă l-am închis doar pentru că nu ai trimis dovada vârstei, interdicția durează 12 luni. Dacă aveai sub 18 ani când ți-am dat interdicția, ne poți cere să o ridicăm mai devreme. Un om decide și îți spune de ce.

O copie a datelor tale. Când îți închidem contul, îți trimitem pe email un link către o copie a datelor tale, cu poveștile tale în ea. Nu trebuie să o ceri. Din ce ai creat tu, lăsăm deoparte doar ce este ilegal de distribuit. Îți spunem ce am lăsat deoparte și de ce. Copia nu conține nici detalii despre alte persoane, nici notele noastre interne, nici unele date de securitate și siguranță. Ele lipsesc din orice descărcare de date. Dacă legea sau un caz al poliției ne obligă să așteptăm, trimitem copia mai târziu. Dacă nu ți-ai confirmat niciodată adresa de email, scrie-ne de la acea adresă și îți trimitem linkul. Linkul funcționează cel mult 7 zile. Dacă nu mai funcționează, cere-ne unul nou.

Ce ștergem. Ștergem poveștile și tot ce mai este în contul închis la 12 luni după interdicție. Îți trimitem un email cu 30 de zile înainte. Le ștergem mai devreme, la 30 de zile după ce închidem contul, în două cazuri. Fie avem motive serioase să credem că ești sub vârsta de înscriere din țara ta, fie un părinte sau tutore trebuie să fie de acord și nu a fost. Îți trimitem mai întâi copia. Ne poți cere să le ștergem mai devreme. Îți trimitem atunci mai întâi copia și le ștergem în cel mult o lună de la cererea ta. Cât timp o contestație, un caz sau un ordin al unei autorități este deschis, așteptăm cu lucrurile la care se referă. După ce ștergem ceva, nu îl mai putem aduce înapoi, nici dacă îți câștigi contestația. Nota de confidențialitate spune ce păstrăm.

Conturile pe care nu le folosește nimeni. Dacă nimeni nu se conectează la un cont timp de 5 ani, îl închidem și îl ștergem. Trimitem întâi emailurile descrise în Nota de confidențialitate. Îi păstrăm apoi poveștile, capitolele și Story Atlas (fără imagini) într-o arhivă privată încă 5 ani. Nimeni nu citește arhiva. Ca să recuperezi poveștile, deschide un cont nou cu aceeași adresă de email și dovedește că vechiul cont era al tău. Dacă îți ștergi singur contul, nu arhivăm nimic.

Dacă închidem {{productName}}, îți spunem cu cel puțin 60 de zile înainte, ca să-ți poți descărca datele și poveștile.

Dacă un membru moare. Un membru al familiei sau persoana care se ocupă de moștenire ne poate scrie. Închidem contul și, acolo unde legea permite, îi spunem cum pot fi păstrate poveștile.

Ce rămâne după încheiere. Secțiunile 4 (pentru postările de pe forum care rămân publicate), 7, 9, 16 și 17 se aplică în continuare după încheierea acordului.

## 16. Răspunderea noastră

**Pe scurt**

- Muncim ca {{productName}} să fie sigur și să funcționeze, dar uneori se poate strica.
- Răspundem pentru răul pe care îl provocăm, cum spune legea. Drepturile tale de consumator rămân.
- Unii clasici sunt documente istorice pe care nu le susținem. Îi deschizi prin alegerea ta și răspunzi pentru ce faci cu ei.

**Text complet**

Muncim ca {{productName}} să fie sigur, privat și funcțional și să respectăm acești termeni. Nu putem promite că va fi mereu disponibil sau fără greșeli. Putem schimba sau scoate funcții. Dacă scoatem una pe care te bazezi, îți spunem din timp.

Legea le dă consumatorilor o garanție legală pentru serviciile digitale, iar tu o păstrezi. Dacă {{productName}} nu funcționează cum descriu acești termeni, îl reparăm. Ai și remediile prevăzute de lege.

Răspundem pentru răul previzibil pe care îl provocăm încălcând acești termeni sau legea. Nimic din acești termeni nu limitează:

- răspunderea noastră pentru deces sau vătămare corporală;
- răspunderea noastră pentru răul făcut intenționat sau din neglijență gravă;
- vreun drept pe care îl ai ca consumator și pe care legea nu ne lasă să-l limităm.

Nu răspundem pentru ce publică alți oameni. Acționăm însă la raportări, cum explică acești termeni.

Documente istorice în bibliotecă. Unii clasici din bibliotecă sunt documente istorice care exprimă opinii pe care le respingem. Un exemplu sunt scrierile politice extremiste de extremă dreaptă sau de extremă stângă. Îi găzduim doar ca oamenii să poată studia și înțelege istoria. Faptul că îi găzduim nu înseamnă că suntem de acord cu ei sau că îi recomandăm.

- Clasificarea Adulți: aceste opere sunt clasificate Adulți.
- Confirmare obligatorie: trebuie să confirmi o notă înainte să le citești.
- Limite legale: sunt ascunse în țările unde legea le interzice.
- Răspunderea ta: citirea lor e alegerea ta și tu răspunzi pentru ce faci cu ce citești. În măsura în care legea permite, nu răspundem pentru opiniile, alegerile sau faptele niciunui cititor. Păstrăm orice răspundere pe care legea nu ne lasă să o limităm (vezi mai sus).

## 17. Reclamații, legea și instanțele

**Pe scurt**

- Spune-ne întâi nouă. Îți răspundem în română sau engleză.
- Se aplică legea suedeză, dar păstrezi protecția consumatorului din țara în care locuiești și poți merge în instanță acolo.

**Text complet**

Dacă ceva nu merge bine, spune-ne întâi prin Contactează-ne sau la adresa de contact. Pentru deciziile despre conținut sau conturi, folosește căile de contestare din secțiunea 9.

Dacă nu ești mulțumit de felul în care am tratat o reclamație, poți merge la:

- Allmänna reklamationsnämnden (ARN, comisia suedeză pentru litigiile cu consumatorii) sau organismul pentru consumatori din țara ta;
- Konsumentverket (autoritatea suedeză pentru consumatori) sau autoritatea pentru protecția consumatorilor din țara ta, de exemplu ANPC în România;
- PTS (numită Digitaliseringsmyndigheten de la 1 ianuarie 2027), autoritatea suedeză care supraveghează platformele online, sau Coordonatorul serviciilor digitale din țara ta din UE, de exemplu ANCOM în România.

Acești termeni sunt guvernați de legea suedeză. Oriunde locuiești, în UE sau în altă parte, păstrezi protecția legilor obligatorii pentru consumatori din țara ta. Poți merge în instanță acolo. Nu le cerem niciodată consumatorilor să renunțe la dreptul de a merge în instanță sau de a se alătura unei acțiuni colective.

Dacă o instanță găsește nevalidă o parte din acești termeni, restul se aplică în continuare. Dacă nu aplicăm imediat o prevedere, o putem aplica mai târziu.
$legal_text$,
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'en', $legal_text$Community guidelines$legal_text$,
  $legal_text$## In short

- Write freely and treat people with care.
- A story can show anything a good story needs. It can’t be used to harm real people.
- Keep everyone safe, especially anyone under 18.
- Post your own work, rate it honestly and label fan fiction, parody and AI help.
- Report what’s wrong. A person reads every report.

## Why we have rules

{{productName}} is a place to write, and dark, strange and painful stories are welcome too. People only post and say what they think when they feel safe. That is why these guidelines give your stories wide freedom and ask you to treat other people with care.

They apply everywhere: stories, chapters, comments, forums, spaces, profiles, usernames, pictures and private messages. They apply in the same way to anything you made yourself and anything made with AI. They apply to staff accounts too.

## 1. Fiction is free, people are real

**In short**

- Stories may explore violence, cruelty, grief, abuse and crime.
- A story can’t sexualize children, teach real harm or target real people.

**Full text**

Characters can hate, and narrators can do terrible things. A poem can be about despair and offer no comfort. All of this is welcome here when you rate and label it honestly.

Political ideas of every kind are welcome too. You can discuss them, criticize them or show them in a story, including through characters who believe them. The same rule applies to every side. You can’t use a story, a poem or a post to spread hate or push people toward it.

We ask one question of dark content. Is it there to tell a story, or to harm? Content is not allowed, whatever its rating, when it:

- sexualizes anyone under 18, in any way (section 3);
- gives real, usable instructions for serious harm. Examples are making weapons or explosives, suicide or self-harm methods, or hiding abuse;
- praises or recruits for terrorist or violent extremist groups or real attacks;
- promotes extremism for its own sake, from any side;
- encourages hatred, discrimination or violence against people for who they are, hate crimes included;
- attacks, threatens or sexualizes a real person, or shares their private information;
- exists only to shock or degrade, with no story around it.

## 2. Be kind to people

**In short**

- Talk about the writing, not the writer.
- No harassment, threats or hate.

**Full text**

Honest feedback helps writers grow. Say what worked and what didn’t, and be specific. Don’t attack the person.

Not allowed:

- bullying, harassment, insults or getting others to pile on someone;
- threats of any kind, including “jokes” that sound like threats;
- hate, which means attacking or demeaning people because of race, ethnicity, nationality, religion, disability, sex, gender identity, sexual orientation, age or any similar trait;
- following someone around {{productName}} after they blocked you, or using another account to reach them;
- usernames, pen names or avatars that are hateful, sexual or pretend to be our staff or {{productName}}.

## 3. Keep people safe

**In short**

- No sexual content involving anyone under 18, real or fictional.
- No grooming. Adults never message under-16s.
- No one’s private information without their permission.

**Full text**

{{productName}} has young readers and writers as well as adults. Keeping young people safe comes first. We never allow the things below, and we report them to the authorities where the law says so:

- Sexual content involving anyone under 18, real or fictional, in words or pictures. Stories may tell of abuse and coercion and what they do to people. Characters aged 16 or 17 can have relationships, feelings and kisses. The story can say that something happened between them. But no story may describe a sexual act involving anyone under 18, not even in a mild way. No story may show anyone under 18 in an erotic way. This applies to stories about abuse too: say that it happened, but don’t describe the act. Rate a story Young Adult or Adult if it is about abuse or coercion, or says something sexual happened. Add a content note too.
- Grooming: an adult trying to build a private relationship with someone under 18. For example, the adult asks for pictures, personal details or secrecy, or asks them to move to another app.
- Sharing or threatening to share anyone’s intimate images.
- Real threats to hurt someone, or plans to.

Pictures. You can upload any picture that shows no real person and is never nude or sexual. This applies to Adult stories and to drawings too.

Private information. Don’t share anyone’s address, phone number, email, school, real name or photos without their permission. If you’re under 18, keep your own off your profile and public posts.

Messages. Adults can never message anyone under 16. If you’re 16 or 17, messages from adults are off unless you turn them on. Nobody on {{productName}} can see how old you are.

Spaces. Spaces made by under-16s are only for under-16s. Spaces made by people 16 or over are only for people 16 or over. Class spaces are by invitation, with the teacher and students together.

Self-harm and suicide. Stories can explore them with care and the right rating. Nothing may encourage them or show how. If someone tells you they’re in danger, report it and we’ll help. If it’s urgent, call your local emergency number (112 across the EU).

Scams and illegal goods. Don’t try to get money, passwords or personal details from people. Don’t sell or promote anything illegal, such as drugs or weapons.

## 4. Your own work, honestly labeled

**In short**

- Don’t copy other people’s writing.
- Fan fiction, parody and real-person fiction have their own rules.
- Rate by the strongest part. A rating never makes banned content allowed.

**Full text**

Post your own work. Don’t copy other people’s writing or pictures and pass them off as yours. Short quotes are fine if you name the author and source. If a story copies a published work, readers can report it as “Copied from a published work”. If we confirm it, we add a note or remove the story.

Fan fiction and parody are welcome when they are your own writing, aren’t sold and don’t copy long passages of the original. Label them and don’t pretend they’re official.

Real-person fiction about public figures is allowed when clearly marked as fiction. It may never be sexual, share private information or target private people.

AI. Say whether AI helped: “No AI”, “AI for brainstorming or outlining” or “Partly AI-written”.

Ratings. Rate every story by its strongest part. If you’re not sure, pick the higher rating. If a rating is too low, we may raise it, and we tell you why. We never lower yours.

- **Everyone.** Who can read it: anyone old enough to join, and fine for class. Can include: mild violence and peril, some swearing, romance without sexual detail, sad or scary themes.
- **Young Adult.** Who can read and publish it: 16 and over. Can include: strong swearing, more intense violence, sex mentioned but not described, drugs and alcohol. It can also include self-harm handled with care, with a content note where needed.
- **Adult.** Who can read and publish it: 18 and over. Can include: explicit sex between adults, graphic violence, the Erotica genre (which always sets Adult).
- **Never, in any rating:** sexual content involving anyone under 18, real instructions for harm, hate or harassment of real people, nude or sexual pictures.

## 5. Play fair

Don’t fake popularity or cheat. We don’t allow:

- bots or extra accounts;
- read, like or follow swaps;
- buying or selling reads, follows or accounts;
- spam, chain messages or bulk follows;
- posting the same story many times;
- tags that don’t fit a story;
- stories or posts made only to send people to another site.

## 6. If you see something wrong

**In short**

- Use Report. A person reads every report.
- Block anyone, any time.

**Full text**

Every story, chapter, comment, profile, space, thread, post, picture and message has a Report button. No account? Use the public report form. It takes every kind of report, including copyright and a child’s safety. We confirm we got your report and tell you what we decided.

You can block anyone from their profile or a conversation. They can’t message, mention or follow you. We don’t tell them.

We never tell the person you report who reported them. You can report a child’s safety without giving your name.

If you think someone broke the rules, report it. Don’t name them, shame them or get others to pile on. Report honestly. Reporting the same person again and again without reason also breaks the rules, and we may pause your reporting for a while.

## 7. If you break the rules

**In short**

- Breaking the rules can close an account right away, without a warning.
- Breaking the law or the safety rules always does.
- For everything else we usually warn first. After three strikes, the next breach closes the account.
- We always tell you why, and you can appeal.

**Full text**

Closed at once. These close the account right away, with no warning:

- sexual content involving a child, or grooming;
- terrorist content;
- real threats;
- sharing intimate images;
- a false date of birth;
- hiding where you are when you join, for example with a VPN;
- getting round an age check, a parent’s or guardian’s consent or a ban;
- using someone else’s account or identity;
- buying or selling accounts.

If we must check something first, for example a translation, we suspend the account until we have checked it.

We may tell the police.

Warnings first. For the rest of these guidelines we first try to understand what happened. We look at how serious it is, whether it happened before, the harm it caused and whether it looks deliberate. If the content is fine, we do nothing.

If it breaks the rules, we may add a label or a note, raise the rating or limit who sees it. We may also remove it, or the exact part that breaks the rules. Each breach is also a strike, and a strike stays on the account for 12 months:

1. First strike: a warning, and we explain what to change.
1. Second strike: a warning and a limit for 7 days, for example no comments or messages.
1. Third strike: a warning and a suspension for 30 days. You can still sign in, read, appeal and download your data, but can’t post, comment or message.
1. After three strikes, the next breach closes the account. You may not open another one while the ban lasts. Section 15 of the Terms says how long.

A serious breach can skip steps.

We always tell you what we did, why, and whether an automatic tool was involved. You can ask us to look again within six months. Where possible, a different moderator decides. Sections 8 and 9 of the Terms have every detail.
$legal_text$,
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'ro', $legal_text$Regulile comunității$legal_text$,
  $legal_text$## Pe scurt

- Scrie liber și poartă-te cu grijă cu oamenii.
- O poveste poate arăta orice are nevoie o poveste bună. Nu poate fi folosită ca să facă rău unor oameni reali.
- Păstrează-i pe toți în siguranță, mai ales pe cei sub 18 ani.
- Publică ce ai scris tu, clasifică cinstit și marchează fan fiction-ul, parodia și ajutorul de la AI.
- Raportează ce e în neregulă. Un om citește fiecare raportare.

## De ce avem reguli

{{productName}} este un loc în care să scrii, iar poveștile întunecate, ciudate și dureroase sunt și ele binevenite. Oamenii publică și spun ce cred doar când se simt în siguranță. De aceea, aceste reguli le dau poveștilor tale multă libertate și îți cer să te porți cu grijă cu ceilalți.

Se aplică peste tot: povești, capitole, comentarii, forumuri, spații, profiluri, nume de utilizator, imagini și mesaje private. Se aplică la fel pentru ce ai făcut tu și pentru ce e făcut cu AI. Se aplică și conturilor echipei.

## 1. Ficțiunea e liberă, oamenii sunt reali

**Pe scurt**

- Poveștile pot explora violența, cruzimea, doliul, abuzul și crima.
- O poveste nu poate sexualiza copii, nu poate învăța cum se face rău în realitate și nu poate ținti oameni reali.

**Text complet**

Personajele pot urî, iar naratorii pot face lucruri groaznice. O poezie poate vorbi despre disperare și poate să nu ofere nicio alinare. Toate acestea sunt binevenite aici când le clasifici și le marchezi cinstit.

Și ideile politice de orice fel sunt binevenite. Le poți discuta, critica sau arăta într-o poveste, inclusiv prin personaje care cred în ele. Aceeași regulă e valabilă pentru toate părțile. Nu poți folosi o poveste, o poezie sau o postare ca să răspândești ura sau să împingi oamenii spre ea.

Conținutului întunecat îi punem o singură întrebare. E acolo ca să spună o poveste sau ca să facă rău? Conținutul nu e permis, oricare i-ar fi clasificarea, când:

- sexualizează pe cineva sub 18 ani, în orice fel (secțiunea 3);
- dă instrucțiuni reale, care pot fi folosite, pentru un rău grav. De exemplu, fabricarea de arme sau explozibili, metode de sinucidere sau de autovătămare ori ascunderea unui abuz;
- laudă grupări teroriste sau extremiste violente ori atacuri reale sau recrutează pentru ele;
- promovează extremismul de dragul extremismului, din orice parte;
- îndeamnă la ură, discriminare sau violență împotriva oamenilor pentru cine sunt, inclusiv la infracțiuni motivate de ură;
- atacă, amenință sau sexualizează o persoană reală ori îi dezvăluie informațiile private;
- există doar ca să șocheze sau să degradeze, fără nicio poveste în jur.

## 2. Fii amabil cu oamenii

**Pe scurt**

- Vorbește despre text, nu despre autor.
- Fără hărțuire, amenințări sau ură.

**Text complet**

Părerile sincere îi ajută pe scriitori să crească. Spune ce a mers și ce nu și fii concret. Nu ataca persoana.

Nu sunt permise:

- bullying-ul, hărțuirea, insultele sau îndemnarea altora să se ia în grup de cineva;
- amenințările de orice fel, inclusiv „glumele” care sună a amenințare;
- ura, adică atacarea sau umilirea oamenilor din cauza rasei, etniei, naționalității, religiei, dizabilității, sexului, identității de gen, orientării sexuale, vârstei sau a oricărei trăsături asemănătoare;
- urmărirea cuiva pe {{productName}} după ce te-a blocat sau folosirea altui cont ca să ajungi la el;
- numele de utilizator, pseudonimele sau avatarurile care instigă la ură, sunt sexuale sau se dau drept echipa noastră ori drept {{productName}}.

## 3. Păstrează-i pe oameni în siguranță

**Pe scurt**

- Fără conținut sexual cu cineva sub 18 ani, real sau inventat.
- Fără grooming. Adulții nu trimit niciodată mesaje celor sub 16 ani.
- Fără informațiile private ale cuiva, dacă nu ți-a dat voie.

**Text complet**

Pe {{productName}} sunt cititori și scriitori tineri, alături de adulți. Siguranța tinerilor vine pe primul loc. Nu permitem niciodată lucrurile de mai jos și le raportăm autorităților acolo unde legea o cere:

- Conținutul sexual cu cineva sub 18 ani, real sau inventat, în cuvinte sau imagini. Poveștile pot vorbi despre abuz și constrângere și despre ce le fac acestea oamenilor. Personajele de 16 sau 17 ani pot avea relații, sentimente și săruturi. Povestea poate spune că între ele s-a întâmplat ceva. Dar nicio poveste nu poate descrie un act sexual cu cineva sub 18 ani, nici măcar în termeni blânzi. Nicio poveste nu poate arăta pe cineva sub 18 ani într-un mod erotic. Asta e valabil și pentru poveștile despre abuz: spune că s-a întâmplat, dar nu descrie actul. Clasifică povestea Young Adult sau Adulți dacă e despre abuz sau constrângere ori dacă spune că s-a întâmplat ceva sexual. Adaugă și o notă despre conținut.
- Grooming-ul: un adult care încearcă să construiască o relație privată cu cineva sub 18 ani. De exemplu, adultul îi cere poze, date personale sau să păstreze secrete ori îi cere să treacă pe altă aplicație.
- Distribuirea imaginilor intime ale cuiva sau amenințarea că le distribui.
- Amenințările reale că rănești pe cineva sau planurile de a o face.

Imagini. Poți încărca orice imagine care nu arată o persoană reală și nu e niciodată nudă sau sexuală. Asta se aplică și poveștilor pentru Adulți, și desenelor.

Informațiile private. Nu împărți adresa, numărul de telefon, emailul, școala, numele real sau pozele cuiva fără permisiunea lui. Dacă ai sub 18 ani, ține-le pe ale tale departe de profil și de postările publice.

Mesaje. Adulții nu pot trimite niciodată mesaje celor sub 16 ani. Dacă ai 16 sau 17 ani, mesajele de la adulți sunt oprite, în afară de cazul în care le pornești tu. Nimeni de pe {{productName}} nu poate vedea câți ani ai.

Spații. Spațiile făcute de cei sub 16 ani sunt doar pentru cei sub 16 ani. Spațiile făcute de cei de 16 ani sau peste sunt doar pentru cei de 16 ani sau peste. Spațiile de clasă sunt pe bază de invitație, cu profesorul și elevii împreună.

Autovătămarea și sinuciderea. Poveștile le pot explora cu grijă și cu clasificarea potrivită. Nimic nu le poate încuraja sau arăta cum se fac. Dacă cineva îți spune că e în pericol, raportează și te ajutăm. Dacă e urgent, sună la numărul local de urgență (112 în toată UE).

Înșelătorii și bunuri ilegale. Nu încerca să obții bani, parole sau date personale de la oameni. Nu vinde și nu promova nimic ilegal, cum ar fi droguri sau arme.

## 4. Textele tale, marcate cinstit

**Pe scurt**

- Nu copia scrisul altora.
- Fan fiction-ul, parodia și ficțiunea despre persoane reale au regulile lor.
- Clasifică după partea cea mai puternică. O clasificare nu face niciodată permis un conținut interzis.

**Text complet**

Publică ce ai scris tu. Nu copia textele sau imaginile altora ca să le dai drept ale tale. Citatele scurte sunt în regulă dacă numești autorul și sursa. Dacă o poveste copiază o operă publicată, cititorii o pot raporta ca „Copiat dintr-o lucrare publicată”. Dacă se confirmă, adăugăm o notă sau ștergem povestea.

Fan fiction-ul și parodia sunt binevenite când sunt scrise de tine, nu sunt vândute și nu copiază pasaje lungi din original. Marchează-le și nu pretinde că sunt oficiale.

Ficțiunea despre persoane publice reale e permisă când e marcată clar ca ficțiune. Nu poate fi niciodată sexuală, nu poate dezvălui informații private și nu poate ținti persoane private.

AI. Spune dacă te-a ajutat AI: „Fără AI”, „AI pentru idei sau schiță” sau „Scrisă parțial cu AI”.

Clasificări. Clasifică fiecare poveste după partea ei cea mai puternică. Dacă nu ești sigur, alege clasificarea mai mare. Dacă o clasificare e prea mică, o putem ridica și îți spunem de ce. Nu o coborâm niciodată pe a ta.

- **Pentru toți.** Cine o poate citi: oricine are vârsta de înscriere; potrivită pentru clasă. Poate include: violență și pericol ușoare, câteva înjurături, romantism fără detalii sexuale, teme triste sau înfricoșătoare.
- **Young Adult.** Cine o poate citi și publica: 16 ani și peste. Poate include: înjurături tari, violență mai intensă, sex menționat, dar nedescris, droguri și alcool. Poate include și autovătămare tratată cu grijă, cu o notă despre conținut unde e nevoie.
- **Adulți.** Cine o poate citi și publica: 18 ani și peste. Poate include: sex explicit între adulți, violență explicită, genul Erotica (care setează mereu Adulți).
- **Niciodată, la nicio clasificare:** conținut sexual cu cineva sub 18 ani, instrucțiuni reale pentru a face rău, ură sau hărțuire față de oameni reali, imagini nude sau sexuale.

## 5. Joacă cinstit

Nu falsifica popularitatea și nu trișa. Nu permitem:

- roboții sau conturile în plus;
- schimburile de citiri, aprecieri sau urmăriri;
- cumpărarea sau vânzarea de citiri, urmăritori sau conturi;
- spamul, mesajele în lanț sau urmăririle în masă;
- publicarea aceleiași povești de multe ori;
- etichetele care nu se potrivesc unei povești;
- poveștile sau postările făcute doar ca să trimită oamenii pe alt site.

## 6. Dacă vezi ceva în neregulă

**Pe scurt**

- Folosește Raportează. Un om citește fiecare raportare.
- Blochează pe oricine, oricând.

**Text complet**

Fiecare poveste, capitol, comentariu, profil, spațiu, discuție, postare, imagine și mesaj are un buton Raportează. Nu ai cont? Folosește formularul public de raportare. Primește orice fel de raportare, inclusiv despre drepturi de autor și siguranța unui copil. Confirmăm că am primit raportarea și îți spunem ce am decis.

Poți bloca pe oricine din profilul lui sau dintr-o conversație. Nu îți mai poate trimite mesaje, nu te poate menționa sau urmări. Nu îi spunem.

Nu îi spunem niciodată persoanei raportate cine a raportat-o. Poți trimite o raportare despre siguranța unui copil fără să-ți dai numele.

Dacă crezi că cineva a încălcat regulile, raportează. Nu îl numi public, nu îl face de rușine și nu îi îndemna pe alții să se ia de el. Raportează cinstit. Să raportezi aceeași persoană iar și iar fără motiv încalcă și asta regulile. Atunci putem opri o vreme raportările tale.

## 7. Dacă încalci regulile

**Pe scurt**

- Încălcarea regulilor poate închide un cont imediat, fără avertisment.
- Încălcarea legii sau a regulilor de siguranță îl închide mereu.
- Pentru restul, de obicei avertizăm întâi. După trei avertismente, următoarea încălcare închide contul.
- Îți spunem mereu de ce și poți contesta.

**Text complet**

Închis pe loc. Acestea închid contul imediat, fără avertisment:

- conținutul sexual cu un copil sau grooming-ul;
- conținutul terorist;
- amenințările reale;
- distribuirea imaginilor intime;
- o dată a nașterii falsă;
- ascunderea locului în care ești când te înscrii, de exemplu cu un VPN;
- ocolirea unei verificări a vârstei, a acordului unui părinte sau tutore ori a unei interdicții;
- folosirea contului sau a identității altcuiva;
- cumpărarea sau vânzarea de conturi.

Dacă trebuie să verificăm întâi ceva, de exemplu o traducere, suspendăm contul până terminăm verificarea.

Putem anunța poliția.

Întâi avertismente. Pentru restul acestor reguli încercăm întâi să înțelegem ce s-a întâmplat. Ne uităm cât de grav e, dacă s-a mai întâmplat, ce rău a făcut și dacă pare intenționat. Dacă conținutul e în regulă, nu facem nimic.

Dacă încalcă regulile, putem adăuga o etichetă sau o notă, putem ridica clasificarea sau putem limita cine îl vede. Îl putem și șterge, întreg sau doar partea exactă care încalcă regulile. Fiecare încălcare e și un avertisment, care rămâne pe cont 12 luni:

1. Primul avertisment: îți explicăm ce să schimbi.
1. Al doilea avertisment: și o limită de 7 zile, de exemplu fără comentarii sau mesaje.
1. Al treilea avertisment: și o suspendare de 30 de zile. Te poți conecta, poți citi, contesta și descărca datele, dar nu poți publica, comenta sau trimite mesaje.
1. După trei avertismente, următoarea încălcare închide contul. Nu poți deschide altul cât timp durează interdicția. Secțiunea 15 din Termeni spune cât.

O încălcare gravă poate sări peste pași.

Îți spunem mereu ce am făcut, de ce și dacă a fost implicat un instrument automat. Ne poți cere să ne uităm din nou în șase luni. Unde se poate, decide alt moderator. Secțiunile 8 și 9 din Termeni au toate detaliile.
$legal_text$,
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'en', $legal_text$Accessibility statement$legal_text$,
  $legal_text$## In short

- We aim to meet WCAG 2.2 at level AA, the international rules for websites everyone can use.
- Nobody from outside has checked us yet. Automatic accessibility checks run on every change.
- Tell us if something is hard to use, and a person will reply.
- No tracking cookies or outside tracking scripts.

## 1. Our target

**In short**

- We aim to meet WCAG 2.2 at level AA on the website and web app now. The apps will aim for the same when they arrive.

**Full text**

We want everyone to be able to read and write on {{productName}}. This includes people who use a screen reader, a keyboard, zoom, voice control or other assistive technology.

Our target is the Web Content Accessibility Guidelines (WCAG) 2.2 at level AA. This statement covers the {{productName}} website and web app at {{siteUrl}}. The {{productName}} apps are not out yet. They will aim for the same level, and this statement will cover them too.

What we do to get there:

- every screen works by keyboard alone, with a visible focus;
- every button and field has a name screen readers can read;
- every picture has alt text (a short description in words), which writers must add when they upload one;
- text and buttons meet WCAG color contrast, in light and night mode;
- text is real text, never a picture of text, including the titles on story covers;
- every change is checked with automatic accessibility tests before it goes live.

The law. The European Accessibility Act is Directive (EU) 2019/882. In Romania it is Law 232/2022. In Sweden it is lag (2023:254) om vissa produkters och tjänsters tillgänglighet. It has applied since 28 June 2025 to some services sold to consumers, such as online shops and ebooks.

Micro-enterprises (very small businesses) that provide services are exempt. One person runs {{productName}} today, so the Act’s rules for services don’t apply to us yet. We aim for WCAG 2.2 AA anyway. Many of our readers and writers are young, and everyone should be able to take part.

We prepared this statement on 31 October 2026 and last reviewed it on 22 December 2026.

## 2. What we tested

**In short**

- Nobody from outside has checked us yet. Automatic accessibility checks run on every change.

**Full text**

We haven’t had an independent accessibility audit yet. An audit is a full check by someone outside our team. We’ll publish the results here when we have them.

Automatic accessibility tests (axe) check every change before it goes live. They check the main pages at phone, tablet and desktop widths, in light and night mode, in Romanian and English.

## 3. Known gaps

**In short**

- We don’t have a full list yet. If something is hard to use, tell us and we’ll list it here.

**Full text**

We don’t have a full list yet. If you find a barrier, tell us. We’ll list it here with a planned fix date.

Parts we don’t fully control. Some parts of {{productName}} come from other companies, such as signing in with Google, Microsoft or Discord. We choose services that take accessibility seriously. We pass on any problem you tell us about.

The Didit age check page, used only where the age check applies, comes from another company too.

## 4. Tell us about a barrier

**In short**

- Email {{contactEmail}} or use the contact form in Settings.
- We reply within 10 working days.

**Full text**

If something on {{productName}} is hard or impossible for you to use, tell us.

How to reach us:

- email {{contactEmail}};
- or use Contact us in Settings, Help or the footer.

Tell us the page or the task, and what happened. If you like, tell us which device and assistive technology you use. A person reads every message. We reply within 10 working days and tell you what we’ll do and when. If we can’t fix it quickly, we’ll help you get the content or do the task another way.

If you’re not happy with our answer, you can complain to the authority where you live. In Sweden this is PTS (called Digitaliseringsmyndigheten from 1 January 2027), which checks the accessibility of online services. In Romania it is ANPC, the consumer authority. In other countries, ask your consumer authority.

## 5. No trackers

**In short**

- We use no tracking cookies or outside tracking scripts.
- Every new script or stored item is checked before it goes live.

**Full text**

We use no tracking cookies and no outside tracking scripts. This helps accessibility too. Fewer scripts mean faster pages and fewer pop-ups in the way of screen readers and keyboards.

There’s no cookie banner, because we only store what {{productName}} needs to work, such as keeping you signed in.

Every new script, cookie or stored item is checked automatically before it goes live. If it isn’t on our approved list, it doesn’t go live. Details are in our Privacy notice, under “Cookies and storage”.
$legal_text$,
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'accessibility';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.1', 'ro', $legal_text$Declarație de accesibilitate$legal_text$,
  $legal_text$## Pe scurt

- Ne propunem să respectăm WCAG 2.2 la nivelul AA, regulile internaționale pentru site-uri pe care le poate folosi oricine.
- Încă nu ne-a verificat nimeni din afară. La fiecare schimbare rulează verificări automate de accesibilitate.
- Spune-ne dacă ceva e greu de folosit și îți răspunde un om.
- Fără cookie-uri de urmărire și fără scripturi de urmărire din afară.

## 1. Ținta noastră

**Pe scurt**

- Ne propunem să respectăm WCAG 2.2 la nivelul AA pe site și în aplicația web acum. Aplicațiile vor urmări același nivel când vor apărea.

**Text complet**

Vrem ca toată lumea să poată citi și scrie pe {{productName}}. Asta îi include pe cei care folosesc un cititor de ecran, tastatura, mărirea, comanda vocală sau alte tehnologii de asistare.

Ținta noastră sunt Ghidurile de accesibilitate pentru conținutul web (WCAG) 2.2, la nivelul AA. Această declarație acoperă site-ul și aplicația web {{productName}} la {{siteUrl}}. Aplicațiile {{productName}} nu au apărut încă. Vor urmări același nivel, iar această declarație le va acoperi și pe ele.

Ce facem ca să ajungem acolo:

- fiecare ecran merge doar cu tastatura, cu un indicator de focalizare vizibil;
- fiecare buton și câmp are un nume pe care cititoarele de ecran îl pot citi;
- fiecare imagine are text alternativ (o scurtă descriere în cuvinte), pe care scriitorii trebuie să-l adauge când o încarcă;
- textul și butoanele respectă contrastul de culoare cerut de WCAG, în modul luminos și în modul de noapte;
- textul este text adevărat, niciodată o imagine cu text, inclusiv titlurile de pe copertele poveștilor;
- fiecare schimbare este verificată cu teste automate de accesibilitate înainte să intre live.

Legea. Actul european privind accesibilitatea este Directiva (UE) 2019/882. În România este Legea 232/2022. În Suedia este lag (2023:254) om vissa produkters och tjänsters tillgänglighet. Se aplică din 28 iunie 2025 unor servicii vândute consumatorilor, de exemplu magazinelor online și cărților electronice.

Microîntreprinderile (firmele foarte mici) care prestează servicii sunt scutite. Azi, o singură persoană administrează {{productName}}, așa că regulile Actului pentru servicii nu ni se aplică încă. Urmărim oricum WCAG 2.2 AA. Mulți dintre cititorii și scriitorii noștri sunt tineri și toată lumea ar trebui să poată participa.

Am pregătit această declarație pe 31 octombrie 2026 și am revizuit-o ultima dată pe 22 decembrie 2026.

## 2. Ce am testat

**Pe scurt**

- Încă nu ne-a verificat nimeni din afară. La fiecare schimbare rulează verificări automate de accesibilitate.

**Text complet**

Încă nu am avut un audit independent de accesibilitate. Un audit este o verificare completă făcută de cineva din afara echipei. Publicăm aici rezultatele când le avem.

Teste automate de accesibilitate (axe) verifică fiecare schimbare înainte să intre live. Verifică paginile principale la lățimi de telefon, tabletă și desktop, în modul de zi și de noapte, în română și engleză.

## 3. Probleme cunoscute

**Pe scurt**

- Încă nu avem o listă completă. Dacă ceva e greu de folosit, spune-ne și îl trecem aici.

**Text complet**

Încă nu avem o listă completă. Dacă găsești un obstacol, spune-ne. Îl trecem aici, cu data planificată a reparării.

Părți pe care nu le controlăm pe deplin. Unele părți din {{productName}} vin de la alte companii, de exemplu conectarea cu Google, Microsoft sau Discord. Alegem servicii care iau accesibilitatea în serios. Transmitem mai departe orice problemă ne semnalezi.

Pagina Didit pentru verificarea vârstei, folosită doar unde se aplică verificarea vârstei, vine tot de la altă companie.

## 4. Spune-ne despre un obstacol

**Pe scurt**

- Scrie la {{contactEmail}} sau folosește formularul de contact din Setări.
- Îți răspundem în 10 zile lucrătoare.

**Text complet**

Dacă ceva din {{productName}} îți este greu sau imposibil de folosit, spune-ne.

Cum ne găsești:

- scrie la {{contactEmail}};
- sau folosește Contactează-ne din Setări, Ajutor sau subsolul paginii.

Spune-ne pagina sau sarcina și ce s-a întâmplat. Dacă vrei, spune-ne ce dispozitiv și ce tehnologie de asistare folosești. Un om citește fiecare mesaj. Îți răspundem în 10 zile lucrătoare și îți spunem ce facem și când. Dacă nu putem repara repede, te ajutăm să ajungi la conținut sau să faci sarcina pe altă cale.

Dacă nu ești mulțumit de răspunsul nostru, poți depune o plângere la autoritatea din țara ta. În Suedia este PTS (numită Digitaliseringsmyndigheten de la 1 ianuarie 2027), care verifică accesibilitatea serviciilor online. În România este ANPC, autoritatea pentru consumatori. În alte țări, întreabă autoritatea pentru consumatori.

## 5. Fără instrumente de urmărire

**Pe scurt**

- Nu folosim cookie-uri de urmărire și nici scripturi de urmărire din afară.
- Fiecare script nou sau element stocat este verificat înainte să intre live.

**Text complet**

Nu folosim cookie-uri de urmărire și nici scripturi de urmărire din afară. Asta ajută și accesibilitatea. Mai puține scripturi înseamnă pagini mai rapide și mai puține ferestre care încurcă cititoarele de ecran și tastatura.

Nu avem un banner de cookie-uri, pentru că păstrăm doar ce îi trebuie lui {{productName}} ca să funcționeze, de exemplu ca să rămâi conectat.

Fiecare script, cookie sau element stocat nou este verificat automat înainte să intre live. Dacă nu este pe lista noastră aprobată, nu ajunge pe site. Detaliile sunt în Nota de confidențialitate, la „Cookie-uri și stocare”.
$legal_text$,
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'accessibility';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'en', $legal_text$Privacy notice$legal_text$,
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
- Your settings: the interface language and how the site looks to you (theme, light or night, seasonal themes on or off). We also keep the categories and tags you like, and your county or region if you pick one.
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

Keeping people safe. We read reports, moderate, warn, suspend, send statements of reasons and handle appeals. We also check pictures when they’re uploaded, while that check is on. Legal basis: our legal duties under EU platform law. It is also our legitimate interest in keeping {{productName}} safe, especially for young people.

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
- on the day it closes, we email a link for downloading a copy of your data. The link works for 14 days after you log in;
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
- When you delete your account, we delete your data and your stories, apart from what the law says we must keep. Your forum posts stay, shown as “Deleted account”.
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
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'ro', $legal_text$Notă de confidențialitate$legal_text$,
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
- Setările tale: limba interfeței și cum arată site-ul pentru tine (tema, luminos sau noapte, temele de sezon pornite sau oprite). Păstrăm și categoriile și etichetele care îți plac, plus județul sau regiunea, dacă alegi una.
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

Siguranța oamenilor. Citim raportări, moderăm, avertizăm, suspendăm, trimitem expuneri ale motivelor și ne ocupăm de contestații. Verificăm și imaginile la încărcare, cât timp această verificare e pornită. Temei legal: obligațiile noastre legale din legislația UE privind platformele. Este și interesul nostru legitim de a ține {{productName}} în siguranță, mai ales pentru tineri.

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
- în ziua în care se închide, îți trimitem un link pentru descărcarea unei copii a datelor. Linkul funcționează 14 zile după ce te conectezi;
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
- Când îți ștergi contul, îți ștergem datele și poveștile, în afară de ce legea spune că trebuie să păstrăm. Postările tale de pe forum rămân și apar ca „Cont șters”.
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
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'en', $legal_text$Contact and company details$legal_text$,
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

Email: {{authoritiesEmail}}. You can also use our report form and choose “Removal order from an authority” to send a removal order.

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
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'ro', $legal_text$Contact și datele companiei$legal_text$,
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

Email: {{authoritiesEmail}}. Poți folosi și formularul nostru de raportare, alegând „Ordin de eliminare de la o autoritate”, ca să trimiți un ordin de eliminare.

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
  false, false, '2026-12-24T02:00:00Z'
from public.legal_documents where legal_documents.slug = 'contact';

/* ---------- Help, "Writers' rights" ---------- */

/**
 * pg_temp.correct_writers_rights_page: publishes, from today, one new version of a live website entry with
 * several exact passages of one text field replaced. A temporary function.
 * Inputs: the content kind ('help_page'), the entry key, the language, the field
 * ('body') and the passages, as pairs of the words now live and the new words.
 * It does nothing when the entry isn't live, when staff wrote the live version, or when none of
 * the old words are there. A passage that is no longer there is skipped.
 * It has a name of its own because an older migration leaves a function named correct_live_text
 * behind in the same session.
 * Errors: none of its own; the cms_versions checks refuse content that breaks an entry's limits.
 */
create function pg_temp.correct_writers_rights_page(wanted_kind text, wanted_key text, wanted_language text,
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

select pg_temp.correct_writers_rights_page('help_page', 'writers-rights', 'en', 'body', array[
  [$w$use it in our advertising outside the app or give it to anyone else. We don't use it$w$,
   $w$use it in our advertising outside the app or give it to anyone else. One exception: if a story is reported and our moderators can't read its language, a machine may translate it for them, only to decide on the report. We don't use it$w$]
]);

select pg_temp.correct_writers_rights_page('help_page', 'writers-rights', 'ro', 'body', array[
  [$w$folosi în reclamele noastre în afara aplicației și nici da altcuiva. Nu o folosim$w$,
   $w$folosi în reclamele noastre în afara aplicației și nici da altcuiva. O singură excepție: dacă o poveste este raportată și moderatorii noștri nu îi cunosc limba, textul poate fi tradus automat pentru ei, doar ca să poată decide asupra raportării. Nu o folosim$w$]
]);

-- The temporary function has done its work.
drop function pg_temp.correct_writers_rights_page(text, text, text, text, text[]);
