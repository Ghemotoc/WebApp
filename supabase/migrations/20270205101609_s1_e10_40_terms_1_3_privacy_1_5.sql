/*
 * Migration: Terms of use 1.3 and Privacy notice 1.5, in ten languages (stories S1-E10-40 and S1-E2-33).
 *
 * Why, Terms section 12 (S1-E2-33): free Pro starts on the day plans open, not on the day a person
 * joins (Robert, 28 Dec 2026, 07:38 UTC: "From the day plans open."; 07:41 UTC, on the 24 invitation
 * months: "Yes, start both when plans open").
 * Why, Terms sections 4 and 8 and Privacy sections 3 and 5 (S1-E10-40): a report keeps a copy of the
 * reported text as it was, and the pages say who sees the copy and when it is deleted. The switch
 * keep_reported_text stays off here; a later release turns it on.
 * Why, Terms section 2 (S1-E2-34): a new Teacher badge comes only after the school has signed an
 * agreement (Robert, 28 Dec 2026, 08:42 UTC: "No, contract first"). Badges given before stay.
 * Terms 1.2 was only a draft: 1.3 holds its change too, so members get one new version, not two.
 *
 * LEGAL decided that none of the changes is an important one (is_material = false), so nobody accepts
 * anything again. English and Romanian by the LEGAL thread, read by PRIVACY; the eight others by the
 * LANGUAGES thread.
 *
 * Ships only together with 20270205101608_s1_e2_33_free_pro_starts_when_plans_open.sql, which makes
 * the site do what section 12 says.
 *
 * How: the output of scripts/build-legal-migration.ts, from content/legal/ and its language folders;
 * brand values are {{tokens}} the Legal centre fills in from src/config/brand.ts. Do not edit the
 * texts by hand. One thing differs from the output: a version counts from the start of 31 December
 * 2026, or from an hour ago on a database that runs this earlier: a version with a later time is not
 * shown yet.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre. Guarded by supabase/tests/database/712-legal-terms-1-3-privacy-1-5.test.sql.
 */
insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'en', $legal_text$Terms of use$legal_text$,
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

Teachers. Adults can get a Teacher badge once their school has signed an agreement with us. Our staff check that they teach there, and delete any proof they send. This rule is for new badges. The badge lets you create class spaces. It is not a background check.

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
- How long it lasts. It ends when you delete the work, or when the work is deleted with your account. Copies can stay in caches for up to 7 days and in backups for up to 30 days. We keep a copy longer only in three cases. The law requires it. We need it for an open report, a legal case or an authority’s order. Or it is the copy of a reported text (section 8). In the first two cases we keep it only for as long as that lasts. The Privacy notice says how long we keep the copy of a reported text.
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

Our own team moderates {{productName}}, in Romanian and English. We don’t use outside moderation companies. We don’t scan your writing automatically. We act on reports. When someone reports something, or we open a case about it in another way, we save a copy of its text as it was at that moment, so changing the text later doesn’t hide it. Only staff who may open the case can see that copy. If our moderators can’t read the language of a report, a machine may translate it for them. A person always decides. Anyone can report a story, chapter, comment, profile, space, thread, post, picture or message, with or without an account. We deal first with anything that may put a child at risk.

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

- if you joined through an invitation link, 24 months;
- if you join by 31 January 2027 (Romanian time), 12 months;
- if both apply, the longer one.

These months start on the day plans open. That is the first day when anyone can buy a paid plan on {{productName}}. We haven’t set that day yet, and we will tell you when we do. If you join after that day through an invitation link, the months start on the day you join. The same rule applies if you joined before this version of the terms.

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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'ro', $legal_text$Termeni de utilizare$legal_text$,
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

Profesori. Adulții pot primi insigna de Profesor după ce școala lor a semnat un acord cu noi. Echipa noastră verifică dacă predau acolo și șterge orice dovadă trimisă. Regula este pentru insignele noi. Insigna îți permite să creezi spații de clasă. Nu este o verificare a trecutului unei persoane.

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
- Cât durează. Se încheie când ștergi textul sau când textul e șters odată cu contul tău. Copiile pot rămâne în cache cel mult 7 zile și în copiile de siguranță cel mult 30 de zile. Păstrăm o copie mai mult doar în trei cazuri. Legea o cere. Avem nevoie de ea pentru o raportare deschisă, un caz juridic ori un ordin al unei autorități. Sau este copia unui text raportat (secțiunea 8). În primele două cazuri o păstrăm doar cât durează acestea. Nota de confidențialitate spune cât păstrăm copia unui text raportat.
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

Echipa noastră moderează {{productName}}, în română și engleză. Nu folosim companii de moderare din afară. Nu îți scanăm automat scrisul. Acționăm pe baza raportărilor. Când cineva raportează ceva sau când deschidem un caz în alt mod, salvăm o copie a textului așa cum era în acel moment, ca o schimbare de mai târziu să nu îl ascundă. Doar cei din echipă care pot deschide cazul văd această copie. Dacă moderatorii noștri nu cunosc limba unei raportări, textul poate fi tradus automat pentru ei. Decizia o ia întotdeauna o persoană. Oricine poate raporta, cu sau fără cont. Se pot raporta povești, capitole, comentarii, profiluri, spații, discuții, postări, imagini și mesaje. Ne ocupăm întâi de tot ce poate pune un copil în pericol.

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

- dacă te-ai înscris printr-un link de invitație, 24 de luni;
- dacă te înscrii până la 31 ianuarie 2027 (ora României), 12 luni;
- dacă se aplică amândouă, perioada mai lungă.

Aceste luni încep în ziua în care se deschid planurile. Adică în prima zi în care cineva poate cumpăra un plan plătit pe {{productName}}. Nu am stabilit încă ziua și îți spunem când o stabilim. Dacă te înscrii după acea zi printr-un link de invitație, lunile încep în ziua în care te înscrii. Aceeași regulă se aplică și dacă te-ai înscris înainte de această versiune a termenilor.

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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'sv', $legal_text$Användarvillkor$legal_text$,
  $legal_text$## I korthet

- Det här är avtalet mellan dig och {{operatorName}}, grundaren som driver {{productName}}.
- Ange ditt riktiga födelsedatum när du går med. Om det visar sig vara falskt stänger vi kontot.
- Det du skriver är ditt. Du ger oss en begränsad och kostnadsfri rätt att visa det, och den upphör när du raderar det. Vi använder det aldrig för att träna AI.
- Sätt ärliga åldersgränser på dina berättelser och följ Riktlinjerna för gemenskapen.
- En människa läser varje anmälan. Vi kan dölja eller begränsa innehåll eller ta bort en olaglig del, men vi ändrar aldrig dina ord, och vi berättar alltid varför.
- Du kan överklaga alla beslut, och du behåller alla rättigheter som lagen ger dig som konsument.

## Det här tror vi på

Den som skriver äger sina texter. På {{productName}} kan vem som helst skriva, bli läst och prata om berättelser. Ingen ska behöva ge upp sina verk, bli spårad eller känna sig otrygg för att göra det. De här villkoren säger vad vi gör, vad vi aldrig gör och vad vi ber dig om.

## 1. Det här avtalet

**I korthet**

- De här villkoren, integritetspolicyn och Riktlinjerna för gemenskapen är ett och samma avtal.
- Du godkänner dem när du skapar ett konto. Besökare som bara läser godkänner de delar som handlar om att använda webbplatsen.

**Hela texten**

De här villkoren är avtalet mellan dig och {{operatorName}} (”vi”, ”oss”), som driver {{productName}} som privatperson. Om ett företag tar över {{productName}} längre fram berättar vi det för dig innan det sker. Avtalet går då över till företaget på samma villkor. Våra kontaktuppgifter finns på kontaktsidan.

Integritetspolicyn och Riktlinjerna för gemenskapen är en del av avtalet. Vissa funktioner har egna regler, till exempel en tävling eller ett klassrum. Vi visar dig de reglerna innan du använder funktionen. De kompletterar de här villkoren. De tar aldrig ifrån dig en rättighet som villkoren ger dig.

Om du läser på {{productName}} utan konto gäller avsnitt 6, 7, 8 och 16 också för dig.

## 2. Vem kan gå med

**I korthet**

- Hur gammal du måste vara för att gå med beror på vilket land du bor i. Listan ”Åldersgränser per land” under villkoren visar det.
- Vi frågar efter hela ditt födelsedatum. Det måste vara sant. Ingen annan på {{productName}} ser det.
- I Storbritannien, Australien och Brasilien kontrollerar Didit också din ålder när du går med. Vi sparar bara resultatet.
- Om ditt födelsedatum visar sig vara falskt stänger vi kontot.
- Om du enligt lagen i ditt land är för ung för att själv samtycka till hur dina uppgifter används (16 år i Rumänien) måste en förälder eller vårdnadshavare också säga ja.

**Hela texten**

Ålder. Hur gammal du måste vara för att gå med beror på vilket land du bor i. ”Åldersgränser per land”, under villkoren, visar alla regler vi följer. Om du inte är gammal nog att gå med kan du inte skapa ett konto, och vi sparar inget av det du skrev in. Du kan försöka igen när du är gammal nog.

Ditt land. Vi frågar inte vilket land du bor i. Vi läser av det från din anslutning när du skapar ditt konto. Sedan gäller det landets regler för ditt konto. Om du flyttar, eller om vi har fått fel land, berätta det för oss via Kontakta oss.

Dölj inte var du är när du skapar ditt konto, till exempel med en VPN. Om du gör det kan vi komma att följa fel lands regler. Det är ditt ansvar, inte vårt. Du måste ändå följa åldersreglerna i landet där du bor. Vi kan stänga ditt konto om vi upptäcker att du dolde var du var, med en VPN eller på något annat sätt.

Utanför Storbritannien, Australien och Brasilien är det genom ditt födelsedatum vi vet hur gammal du är. Skydden för den som är under 18 år i de här villkoren och i Riktlinjerna för gemenskapen gäller utifrån det datum du anger.

Ditt födelsedatum. När du går med frågar vi efter hela ditt födelsedatum. Vi använder det för att åldersreglerna ska gälla från rätt dag. Reglerna avgör:

- vilka berättelser du kan se;
- när skydden för den som är under 18 år gäller;
- om en förälder eller vårdnadshavare måste säga ja, där ditt land kräver det.

Ingen annan på {{productName}} kan se ditt födelsedatum, din ålder eller resultatet av någon kontroll. Du kan inte ändra ditt födelsedatum själv. Om du har skrivit fel, skriv till oss. Vi rättar det när vi är säkra på att det nya datumet stämmer.

Ditt födelsedatum måste vara sant. Ett falskt födelsedatum bryter mot de här villkoren. Ibland har vi goda skäl att tro att ett datum är falskt, till exempel på grund av:

- en anmälan;
- något du har publicerat;
- något du har berättat för oss.

Då kan vi be dig om ett åldersbevis, och en person i vårt team kontrollerar det. Medan vi kontrollerar kan du bara läsa. Vi stänger kontot om datumet var falskt, eller om du inte skickar ett åldersbevis inom 14 dagar. Då gäller reglerna om stängning i avsnitt 15. Om du skickar ett bevis senare och det visar att datumet var sant, öppnar vi kontot igen.

Är du förälder eller vårdnadshavare? Om du tror att ditt barn har gått med med ett falskt födelsedatum, skriv till oss så agerar vi.

Ålderskontrollen i Storbritannien, Australien och Brasilien. Lagen i de här länderna kräver att plattformar kontrollerar åldern ordentligt. Om du går med från något av dem kontrollerar därför Didit din ålder när du skapar ett konto. Du tar en snabb selfie på Didits sida. Didit uppskattar din ålder utifrån den.

Vi sparar bara resultatet (till exempel ”18 år eller äldre”), hur kontrollen gjordes och när. Vi får aldrig fotot. Tills en kontroll är godkänd kan du bara läsa.

Ibland stämmer uppskattningen inte med födelsedatumet du angav. Vi stänger aldrig ett konto bara på grund av uppskattningen. Vi öppnar ett supportärende och ber dig om ett åldersbevis. Skicka hela dokumentet, inte en övertäckt eller beskuren kopia. En person i vårt team kontrollerar det. Integritetspolicyn förklarar det under ”Åldersbevis”.

Vi raderar kontot om ingen kontroll har godkänts inom 14 dagar och du inte har skickat ett åldersbevis. Om du har skrivit något på {{productName}} mejlar vi dig först och väntar minst 7 dagar efter det mejlet. Vi kan komma att införa kontrollen i fler länder när lagen där kräver det. Då berättar vi det först för medlemmarna där.

De 14 dagarna för ålderskontrollen börjar när du går med. De börjar om ifall du flyttar till ett land där lagen kräver kontrollen, eller när vi ber dig om ett åldersbevis. Om en förälder eller vårdnadshavare ska skicka beviset väntar vi tills deras länk har gått ut.

Om du är för ung för att själv samtycka i ditt land. I varje land finns en ålder då du själv får samtycka till hur dina uppgifter används. Är du yngre måste en förälder eller vårdnadshavare också säga ja. Åldern är 16 år i Rumänien, 13 år i Storbritannien och 14 år i Quebec. Den är 16 år i alla länder som inte finns i vår tabell.

Du ger oss din förälders eller vårdnadshavares e-postadress och vi skickar en länk dit. Tills de säger ja kan du bara läsa. Om de säger nej, eller inte svarar inom 14 dagar, raderar vi kontot och dess uppgifter, och vi berättar det för dig. Om de inte svarar och du har skrivit något på {{productName}} mejlar vi dig först och väntar minst 7 dagar efter det mejlet. Din förälder eller vårdnadshavare godkänner de här villkoren tillsammans med dig.

Medlemmar som gick med före den 12 december 2026. Nästa gång du loggar in frågar vi efter hela ditt födelsedatum. Vi ber dig också att bekräfta din e-postadress om du inte har gjort det. Tills båda är klara kan du läsa, men inte skriva inlägg, kommentarer eller meddelanden.

Logga in med Google, Microsoft eller Discord. De tjänsterna berättar inte för oss hur gammal du är, så födelsedatumet och, där den gäller, ålderskontrollen gäller ändå.

Lärare. Vuxna kan få ett Lärarmärke när deras skola har skrivit under ett avtal med oss. Vårt team kontrollerar att de undervisar där och raderar alla bevis som de skickar. Regeln gäller nya märken. Med märket kan du skapa klassrum. Det är ingen bakgrundskontroll.

## 3. Ditt konto

**I korthet**

- En person, ett konto. Håll ditt lösenord för dig själv.
- Berätta för oss direkt om någon annan tar sig in.
- Teamets konton är separata och kan inte användas som medlemskonton.

**Hela texten**

Ditt konto är bara till för dig. Dela det inte, sälj det inte och låt ingen annan använda det. Använd en e-postadress som du kommer åt, för vi använder den för att skydda ditt konto. Om du förlorar tillgången till adressen kanske vi inte kan ge dig kontot tillbaka.

Skydda ditt lösenord och använd ett annat än på dina andra konton. Om du tror att någon annan har tagit sig in, byt lösenord, logga ut överallt från Inställningar och berätta det för oss. Vi håller dig inte ansvarig för vad någon gjorde efter att du berättade för oss att de hade tagit sig in.

Du väljer ett användarnamn och kan lägga till en pseudonym. Båda måste följa Riktlinjerna för gemenskapen och får inte ge sken av att du är någon annan, till exempel någon i vårt team. Användarnamn som slutar på _{{productName}} tillhör vårt team. Du kan byta pseudonym en gång var 30:e dag.

Du får ha ett konto. Om vi har stängt ett av dina konton för att du bröt mot reglerna får du inte öppna ett nytt så länge spärren gäller, om vi inte har gått med på det skriftligt. Avsnitt 15 säger hur länge en spärr gäller.

## 4. Det du skriver är ditt

**I korthet**

- Du behåller alla rättigheter till det du skriver.
- Du ger oss en begränsad och kostnadsfri rätt att lagra det och visa det för de läsare som dina inställningar tillåter. Den upphör när du raderar verket.
- Vi säljer eller bearbetar aldrig dina verk. Vi använder dem aldrig för att träna AI, och vi låter aldrig någon annan göra det.

**Hela texten**

Du äger det du skriver. Du behåller upphovsrätten till dina berättelser, dikter, pjäser, essäer, kommentarer, inlägg och bilder. Du behåller också dina ideella rättigheter som upphovsperson. Du väljer vilket namn verket bär, och verket förblir helt.

Rätten du ger oss. När du sparar eller publicerar något på {{productName}} ger du oss en licens på de här villkoren:

- Vad den omfattar. Vi får lagra ditt verk och visa det för de läsare som dina inställningar tillåter. Vi får visa det på {{productName}}s webbplats och, när de finns, i {{productName}}s appar. Vi får bara kopiera det så mycket som behövs för att driva {{productName}}. Det betyder vår databas, våra säkerhetskopior och kortlivade cacheminnen (tillfälliga kopior som gör att sidor laddas snabbare).
- De tekniska versioner som behövs. Vi får ändra storlek på bilder och anpassa text till olika skärmar. Vi får visa din berättelses kort (omslag, titel, baksidestext och pseudonym) på hyllor, i listor och i förhandsvisningar av länkar. Vi får låta sökmotorer se det som dina inställningar och din ålder tillåter. Vi får lägga ditt verk i de exportfiler du ber om.
- Vad den aldrig omfattar. Vi får inte sälja ditt verk, trycka det eller göra en e-bok av det. Vi får inte översätta, bearbeta eller redigera det. Det finns ett undantag. Om ditt verk blir anmält och våra moderatorer inte kan läsa språket får vi låta en maskin översätta det åt dem, bara för att de ska kunna fatta beslut om anmälan. Vi får inte använda det i reklam utanför {{productName}}. Vi får inte ge det till någon för deras egna syften. Vi får inte använda det, eller låta någon använda det, för att träna eller förbättra AI. Om vi någon gång vill göra något av detta frågar vi dig först, separat och skriftligt.
- Icke-exklusiv, för hela världen och kostnadsfri. Icke-exklusiv betyder att du kan publicera ditt verk var du vill utöver här. För hela världen betyder att läsare kan se det överallt där {{productName}} är öppet. Kostnadsfri betyder att ingen av oss betalar den andra för licensen.
- Företag som hjälper oss. Några företag lagrar och driver {{productName}} åt oss, och integritetspolicyn räknar upp dem. De får bara hantera ditt verk för att göra det arbetet åt oss.
- Hur länge den gäller. Den upphör när du raderar verket, eller när verket raderas med ditt konto. Kopior kan finnas kvar i cacheminnen i upp till 7 dagar och i säkerhetskopior i upp till 30 dagar. Vi sparar en kopia längre bara i tre fall. Lagen kräver det. Vi behöver den för en öppen anmälan, ett rättsfall eller ett föreläggande från en myndighet. Eller så är det kopian av en anmäld text (avsnitt 8). I de två första fallen sparar vi den bara så länge det pågår. Integritetspolicyn säger hur länge vi sparar kopian av en anmäld text.
- Vem som har den: den som driver {{productName}} och som nämns på kontaktsidan. Om ett företag tar över {{productName}} längre fram går licensen över till företaget på samma villkor.

AI och automatisk insamling. Vi förbehåller oss rättigheterna till medlemmarnas texter när det gäller text- och datautvinning. Text- och datautvinning betyder att använda program för att analysera stora mängder text. Vi anger det i den maskinläsbara form som EU-rätten erkänner, så att också program kan läsa det.

Texten i medlemmarnas berättelser (kapitlen) är stängd för alla AI-robotar vi känner till. Den används aldrig för att träna AI. Varje företag som hanterar dina verk åt oss är genom avtal bundet att inte använda dem för att träna AI.

Sökmotorer och AI-verktyg kan öppna en berättelses förstasida och vuxna medlemmars profiler, så att människor kan hitta dem. Förstasidan visar titeln, skribentens pseudonym, baksidestexten och taggarna. Sökmotorer och AI-söktjänster kan också läsa texten i de flesta klassiker som är fria att använda.

Foruminlägg. När du raderar ditt konto finns dina foruminlägg kvar så att konversationerna fortfarande går att förstå, och de visas under ”Raderat konto”. Licensen för de inläggen gäller så länge de finns kvar. Ta bort ett inlägg innan du går om du vill att det ska försvinna, eller be oss att ta bort dina personliga uppgifter ur det.

Din kopia. Du kan när som helst ladda ner dina berättelser som Word-filer från Inställningar. Ha en egen kopia av allt som är viktigt för dig.

Kopieringsskydd. Vi stänger av högerklick och kopiering av kapiteltext. Det gör det svårare att kopiera, men det går inte att stoppa helt: skärmbilder fungerar fortfarande.

## 5. Det du publicerar

**I korthet**

- Publicera bara det du har skrivit eller får dela.
- Sätt en ärlig åldersgräns på varje berättelse: För alla, Unga vuxna eller Vuxna.
- Märk fan fiction, parodi och hjälp av AI.
- En åldersgräns gör aldrig förbjudet innehåll tillåtet.

**Hela texten**

Du ansvarar för allt du publicerar, lägger upp, kommenterar, laddar upp eller skickar.

Dina egna verk. Publicera bara verk som du har skrivit, eller verk som du har rätt att dela. Verk som är fria att använda (public domain) går bra om du anger det. Korta citat går bra för recension, kritik, kommentar eller parodi, om du anger författaren och källan. Att kopiera någon annans text och ge sig ut för att ha skrivit den är plagiat, och vi tar bort den.

Fan fiction. Du får publicera fan fiction, parodi och andra verk som bygger på någon annans värld om du följer de här reglerna:

- texten är din egen;
- den säljs inte;
- den kopierar inte långa stycken ur originalet;
- du märker den när du publicerar.

Om en rättighetsinnehavare berättar för oss att ett sådant verk gör intrång i deras rättigheter följer vi avsnitt 7.

Verkliga människor. Du får skriva påhittade berättelser om verkliga offentliga personer om det tydligt står att de är påhittade. Du får inte:

- skriva sexuellt innehåll om någon verklig person;
- ta med verkliga människors privata uppgifter i en berättelse;
- använda en berättelse för att trakassera, hota eller håna en privatperson.

Åldersgränser. Sätt åldersgränsen För alla, Unga vuxna eller Vuxna på varje berättelse, efter den starkaste delen. Ett ”i” bredvid varje åldersgräns säger vem den är för, och det gör också Riktlinjerna för gemenskapen. Läsare som är yngre än åldersgränsen kan inte hitta eller öppna berättelsen, och skribenter som är yngre än åldersgränsen kan inte publicera med den. Bara medlemmar som är 18 år eller äldre kan alltså läsa eller publicera berättelser med åldersgränsen Vuxna. Om vi tycker att en åldersgräns är för låg höjer vi den och berättar varför. Vi sänker aldrig en åldersgräns som du har valt. En åldersgräns tillåter aldrig något som Riktlinjerna för gemenskapen förbjuder.

Skriva med AI. När du publicerar väljer du ”Ingen AI”, ”AI för idéer eller disposition” eller ”Delvis skriven av AI”. Ibland anmäler flera läsare att AI har skrivit en berättelse utan att skribenten har sagt det. Om våra moderatorer bekräftar det får berättelsen märkningen ”Skriven av AI, inte angivet” och du får en varning. Vi beslutar aldrig utifrån poäng från AI-detektorer, för de har ofta fel.

Bilder. Du får ladda upp alla bilder som inte visar någon verklig person och som aldrig visar nakenhet eller något sexuellt. Det gäller också för berättelser med åldersgränsen Vuxna. Vi kan kontrollera bilder när de laddas upp, och en människa tittar på varje bild som blir anmäld. Om en bild visar någon under 18 år på ett sexuellt sätt tar vi bort den direkt och stänger kontot. Vi anmäler det också där lagen kräver det.

## 6. Det här får ingen göra på {{productName}}

**I korthet**

- Bryt inte mot lagen, Riktlinjerna för gemenskapen eller andras rättigheter.
- Inga botar, ingen automatisk insamling, inga falska konton eller läsningar och inget kringgående av våra gränser.
- Inga falska anmälningar.

**Hela texten**

Oavsett om du har ett konto får du inte:

- publicera eller skicka något olagligt, eller något som Riktlinjerna för gemenskapen förbjuder;
- ge sken av att vara någon annan, till exempel någon i vårt team;
- skicka spam eller kedjemeddelanden, följa massor av konton på en gång eller göra reklam utanför de platser där vi tillåter det;
- blåsa upp läsningar, gilla-markeringar, följare eller nivåer med botar, extra konton eller byten;
- kopiera, samla in eller ladda ner innehåll från {{productName}} automatiskt (sökmotorer får läsa av det som våra inställningar tillåter);
- använda innehåll från {{productName}} för att bygga en datamängd eller träna AI;
- kringgå våra åldersregler, säkerhetsfunktioner, blockeringar, gränser för antal eller en tillfällig avstängning;
- öppna ett nytt konto medan en spärr gäller för dig;
- förstöra, överbelasta, leta säkerhetshål i eller angripa {{productName}};
- försöka komma åt uppgifter som du inte får se;
- göra anmälningar som du vet är falska, eller anmäla samma sak om och om igen för att trakassera någon.

Om du gör falska eller upprepade anmälningar kan vi sluta hantera dina anmälningar ett tag. Vi berättar varför. Om du hittar ett säkerhetsproblem, berätta det för oss via kontaktadressen.

## 7. Anmälningar om upphovsrätt och plagiat

**I korthet**

- Om någon har publicerat ditt verk utan tillåtelse, berätta det för oss via anmälningsformuläret.
- Skribenten får svara. Vi beslutar utifrån fakta och berättar det för er båda.
- Tre bekräftade upphovsrättsintrång gör att ett konto stängs.

**Hela texten**

Om du tror att något på {{productName}} gör intrång i din upphovsrätt eller någon annan rättighet, använd anmälningsformuläret. Välj ”Kopierat från ett utgivet verk” om texten kommer från en bok eller en artikel. Välj ”Upphovsrätt” för alla andra kopior av ditt verk, och ”Annat” för andra rättigheter. Berätta för oss:

- vem du är;
- vilket verk som är ditt;
- var kopian finns på {{productName}};
- varför du tror att den gör intrång i dina rättigheter.

Vi kan be om bevis.

Vi berättar för skribenten vad som har anmälts, och skribenten får svara. Om anmälan är tydlig och välgrundad tar vi bort eller döljer kopian. Vi skickar skribenten en motivering, ett meddelande som säger vad vi har gjort och varför (avsnitt 8). Om skribenten visar att anmälan var fel lägger vi tillbaka verket och berättar det för er båda.

Varje bekräftat upphovsrättsintrång ger en anmärkning. En anmärkning gäller i 12 månader. Ett konto med tre gällande anmärkningar stängs. Ett enda allvarligt fall, som att ladda upp en hel utgiven bok, kan göra att kontot stängs direkt. En anmärkning tas bort om en invändning mot anmälan eller ett överklagande får rätt.

## 8. Så fungerar modereringen

**I korthet**

- En människa läser varje anmälan. De allvarligaste går först.
- Vilket regelbrott som helst kan göra att ett konto stängs direkt. Brott mot lagen eller säkerhetsreglerna gör det alltid.
- För Riktlinjerna för gemenskapen varnar vi oftast först. Efter tre anmärkningar stängs kontot vid nästa regelbrott.
- Vi redigerar aldrig dina ord, och du får alltid veta varför.

**Hela texten**

Vårt eget team modererar {{productName}}, på rumänska och engelska. Vi använder inga utomstående modereringsföretag. Vi skannar inte dina texter automatiskt. Vi agerar på anmälningar. När någon anmäler något, eller när vi öppnar ett ärende om det på något annat sätt, sparar vi en kopia av texten så som den var i det ögonblicket, så att en senare ändring inte döljer den. Bara de i teamet som får öppna ärendet kan se kopian. Om våra moderatorer inte kan läsa språket i en anmälan kan vi låta en maskin översätta den åt dem. Det är alltid en människa som beslutar. Vem som helst kan anmäla en berättelse, ett kapitel, en kommentar, en profil, ett rum, en tråd, ett inlägg, en bild eller ett meddelande, med eller utan konto. Vi tar först hand om allt som kan innebära en risk för ett barn.

Vad vi kan göra. Om något bryter mot lagen, de här villkoren eller Riktlinjerna för gemenskapen kan vi:

- dölja en berättelse, ett kapitel eller ett inlägg, eller begränsa vem som kan se det;
- ändra inställningarna: var det går att läsa, om kommentarer är på, åldersgränsen (bara höja) och märkningen;
- rätta uppgifterna: kategori, taggar eller språk;
- ta bort en olaglig del, eller någons personliga uppgifter. Vi klipper bort just det stycket och lämnar en synlig markering, ”[Borttaget av moderatorerna]”;
- dölja ett omslag (då visas ett automatiskt omslag i stället) eller dölja en titel på offentliga sidor tills du ändrar den;
- lägga till en notering på en berättelse som vi har bekräftat är kopierad, eller ta bort berättelsen;
- varna dig, begränsa vad du kan göra ett tag, stänga av ditt konto tillfälligt eller stänga det.

Så väljer vi. Om du bryter mot de här villkoren eller Riktlinjerna för gemenskapen kan ditt konto stängas direkt, utan varning först. Vad vi oftast gör beror på vilket slags regel du bröt mot.

Stängs direkt. Vissa regler håller {{productName}} lagligt och tryggt. Om du bryter mot lagen eller någon av de reglerna stänger vi kontot direkt, utan varning. Det gäller:

- att skada ett barn, eller grooming;
- terrorisminnehåll;
- verkliga hot om våld;
- att sprida någons intima bilder;
- att ange ett falskt födelsedatum;
- att dölja var du är när du går med, till exempel med en VPN;
- att kringgå en ålderskontroll, en förälders eller vårdnadshavares samtycke eller en spärr;
- att använda någon annans konto eller identitet;
- att köpa eller sälja konton.

Om vi måste kontrollera något först, till exempel en översättning, stänger vi av kontot tillfälligt tills vi har kontrollerat det.

Vi kan också berätta det för polisen.

Varningar först. Riktlinjerna för gemenskapen handlar om hur vi behandlar varandra, åldersgränser och märkning, spam och att spela rättvist. Om du bryter mot någon av dem försöker vi först förstå vad som har hänt. Vi går oftast steg för steg. Varje steg är en anmärkning, och en anmärkning ligger kvar på kontot i 12 månader:

1. Första anmärkningen: en varning, och vi förklarar vad du ska ändra.
1. Andra anmärkningen: en varning och en begränsning i 7 dagar, till exempel inga kommentarer eller meddelanden.
1. Tredje anmärkningen: en varning, och kontot är tillfälligt avstängt i 30 dagar.
1. Efter tre anmärkningar stängs kontot vid nästa regelbrott.

Vid ett allvarligt regelbrott kan vi hoppa över steg.

Det här gör vi aldrig. Vårt team redigerar aldrig dina ord, inte ens om du ber om det. Vi skriver aldrig en ny titel åt dig.

Du får alltid höra av oss. Vi dokumenterar varje steg. Vi kan ångra alla steg utom ett: när vi raderar en bild som visar övergrepp mot barn är den borta för alltid. Om vi tar bort eller begränsar något, eller begränsar ditt konto, får du en motivering. Den berättar:

- vad vi har gjort;
- vad som har hänt;
- om ett automatiskt verktyg var inblandat;
- vilken regel eller lag vi har utgått från;
- hur du kan ifrågasätta beslutet.

Vi kan vänta med att berätta det för dig bara när lagen kräver det, till exempel under en polisutredning.

Privata meddelanden är inte totalsträckskrypterade, vilket betyder att vi tekniskt sett kan läsa dem. Vi behöver det för att kontrollera anmälda meddelanden. Teamet läser ett privat meddelande bara när det är en del av en anmälan eller när lagen kräver det.

Rum. Den som äger ett rum och de moderatorer som ägaren väljer sköter sitt eget rum, och lärare modererar sina klassrum. Våra moderatorer kan agera i alla rum, och deras beslut går först.

Myndigheter. Vi agerar på en avlägsnandeorder om terrorisminnehåll inom en timme. Om vi får veta att någons liv eller säkerhet är i fara kan vi berätta det för polisen eller räddningstjänsten.

## 9. Överklaganden

**I korthet**

- Du kan be oss att titta igen inom sex månader.
- Om du fortfarande inte håller med kan du vända dig till ett certifierat organ utanför domstol eller till en domstol.

**Hela texten**

Du kan överklaga alla beslut om ditt innehåll eller ditt konto. Den som har anmält något kan också överklaga vårt beslut om anmälan. Du har sex månader på dig. Använd länken i vårt meddelande, eller Inställningar. När det är möjligt tittar en moderator som inte fattade det första beslutet på det. Vi berättar resultatet och varför. Om vi hade fel ändrar vi tillbaka det.

Om du är i EU kan du också ta tvisten till ett organ för tvistlösning utanför domstol som är certifierat enligt förordningen om digitala tjänster. Vi medverkar i god tro. Du kan när som helst gå till domstol.

## 10. Så ordnar och rekommenderar vi

**I korthet**

- Hyllorna utgår från allas läsningar, gilla-markeringar, kommentarer, delningar och utlästa kapitel.
- En hylla, ”För att du har läst”, använder berättelserna du har läst ut. Du kan stänga av den.
- Sponsorer kan aldrig flytta upp en berättelse på en lista.

**Hela texten**

Sidan Läs blandar hyllor som Populärt, Nytt, Avslutat och Nya och på väg upp, så att läsare hittar nya skribenter och inte bara populära. En berättelses plats på Populärt bestäms av läsningar, gilla-markeringar, kommentarer, delningar och hur många läsare som läser ut kapitlen. Det som har hänt nyligen räknas mer. Vi använder aldrig privata nedröster. Vårt team väljer Utvalt den här veckan.

Bara en hylla utgår från det du läser. ”För att du har läst” föreslår berättelser utifrån dem du har läst ut. Den är på från början för vuxna och av för den som är under 18 år. Du kan stänga av den eller slå på den i Inställningar › Integritet. ”Liknande berättelser” använder bara summor av vad många läsare har läst ut, utan namn. Kategorierna och taggarna du väljer avgör vilka hyllor du ser först, och du kan ändra dem i Inställningar. Du ser bara berättelser med en åldersgräns som passar din ålder. Sidan ”Så fungerar ordningen” räknar upp alla signaler i klarspråk.

## 11. Annonser och sponsorer

**I korthet**

- Det finns inga annonser på {{productName}} i dag.
- Om vi lägger till annonser märker vi dem och gör dem aldrig personanpassade. De visas aldrig inne i en berättelse. Vi uppdaterar de här villkoren först.

**Hela texten**

Det finns inga annonser och inget sponsrat innehåll på {{productName}} i dag. Om vi lägger till annonser:

- märker vi dem ”Annons”;
- väljer vi dem bara utifrån sidan på skärmen, aldrig utifrån något om dig;
- visar vi dem aldrig inne i en berättelses text eller i klassrum;
- visar vi dem aldrig på sidor för att gå med, trygghet, juridik och hjälp;
- uppdaterar vi de här villkoren och berättar det för dig innan de börjar.

Sponsorer kommer aldrig att få bestämma över vad vi publicerar, hur vi ordnar eller vad vi tar bort.

## 12. Abonnemang och gratis Pro

**I korthet**

- {{productName}} är gratis. Pro är gratis för tidiga medlemmar ett tag.
- Gratis Pro blir aldrig ett betalt abonnemang av sig självt.
- Vi tar inte betalt än.

**Hela texten**

Hur länge du får Pro gratis beror på hur du gick med:

- om du gick med via en inbjudningslänk: 24 månader;
- om du går med senast den 31 januari 2027 (rumänsk tid): 12 månader;
- om båda gäller: den längre av de två.

De här månaderna börjar den dag då abonnemangen öppnar. Det är den första dagen då någon kan köpa ett betalt abonnemang på {{productName}}. Vi har inte bestämt den dagen än, och vi berättar det för dig när vi gör det. Om du går med via en inbjudningslänk efter den dagen börjar månaderna den dag du går med. Samma regel gäller om du gick med före den här versionen av villkoren.

Gratis Pro kostar ingenting och vi frågar aldrig efter ditt kort. Det blir aldrig ett betalt abonnemang av sig självt. När det tar slut går ditt konto tillbaka till gratisabonnemanget, om du inte själv väljer ett betalt. Vi visar på {{productName}} vad Pro innehåller. Vi berättar det för dig minst 30 dagar innan ditt gratis Pro tar slut.

Vi tar inte betalt i dag. Tills vi gör det får alla medlemmar alla Premium-funktioner gratis. Premium betyder det som {{productName}} beskriver som Premium vid den tidpunkten. Innan vi tar betalt lägger vi till villkoren för betalda abonnemang och berättar det för dig först. Där kommer din rätt att ångra köpet inom 14 dagar att ingå, där lagen ger den.

## 13. Andra tjänster och länkar

Länkar i berättelser och inlägg leder till webbplatser som vi inte styr över.

## 14. När de här villkoren ändras

**I korthet**

- Vi berättar om en viktig ändring minst 30 dagar i förväg, och du godkänner den innan du publicerar något igen.
- En ändring gäller aldrig bakåt i tiden.

**Hela texten**

Vi ändrar bara de här villkoren av goda skäl:

- en ändrad lag, eller ett föreläggande från en myndighet;
- en ny eller borttagen funktion;
- en ändring i hur vi driver {{productName}}, till exempel om ett företag tar över;
- missbruk eller en säkerhetsrisk som vi behöver hantera;
- för att göra villkoren tydligare.

Vid en viktig ändring berättar vi på {{productName}} och via e-post vad som har ändrats och varför. Vi berättar det minst 30 dagar i förväg, om inte lagen eller en säkerhetsrisk kräver att det går snabbare. Du kan fortsätta läsa, men du godkänner den nya versionen innan du publicerar något igen. Om du inte vill godkänna den kan du ladda ner dina uppgifter och radera ditt konto.

En ändring gäller aldrig sådant som hände före den. Ett rättat skrivfel eller en tydligare formulering som inte ändrar betydelsen gäller när vi publicerar den.

Du kan läsa de här villkoren på alla språk som {{productName}} erbjuder. Alla versioner gäller lika. Om de någon gång skiljer sig åt gäller den som är mest förmånlig för dig. Om en kort version och hela texten verkar säga olika saker gäller hela texten, och vi rättar den korta versionen.

## 15. Lämna, tillfällig avstängning och stängning

**I korthet**

- Du kan radera ditt konto när som helst och har 14 dagar på dig att ändra dig.
- Vi kan stänga av ett konto som bryter mot reglerna tillfälligt, eller stänga det (avsnitt 8), och vi berättar varför.
- Konton som inte används stängs efter 5 år.

**Hela texten**

Lämna. Du kan när som helst radera ditt konto från Inställningar. Vi stänger det direkt och raderar det för gott efter 14 dagar. Du kan ändra dig innan dess. Säkerhetskopior där det fortfarande finns skrivs över inom 30 dagar efter det. Vi raderar dina berättelser, kapitel och kommentarer med kontot. Dina foruminlägg finns kvar under ”Raderat konto”. Ladda ner dina uppgifter och berättelser först om du vill ha dem.

Tillfällig avstängning. Medan ditt konto är tillfälligt avstängt kan du fortfarande logga in, läsa, överklaga och ladda ner dina uppgifter. Du kan inte skriva inlägg, kommentarer eller meddelanden. Vi berättar hur länge det gäller.

Stängning. Om vi stänger ditt konto för att du har brutit mot reglerna förblir det stängt. Du får inte öppna ett nytt så länge spärren gäller. Vi spärrar e-postadressen du använde. Vi kan stänga nya konton som vi har rimliga skäl att tro är dina. Innan vi stänger ett konto berättar vi det för dig och ger dig chansen att svara. Det gör vi inte när skadan är allvarlig eller lagen hindrar oss.

Hur länge en spärr gäller. En spärr gäller i 3 år. De 3 åren börjar den dag då vi stänger kontot. Om du överklagar börjar de den dag då vi beslutar om överklagandet. Om vi stängde kontot på grund av en sexuell bild av ett barn får du aldrig öppna ett nytt. Om vi stängde det bara för att du inte skickade ett åldersbevis gäller spärren i 12 månader. Om du var under 18 år när vi spärrade dig kan du be oss att avsluta spärren i förtid. En människa beslutar och berättar varför.

En kopia av dina uppgifter. När vi stänger ditt konto mejlar vi dig en länk till en kopia av dina uppgifter, med dina berättelser i. Du behöver inte be om den. Av det du har skapat utelämnar vi bara det som är olagligt att dela. Vi berättar vad vi har utelämnat och varför. Kopian innehåller inte heller uppgifter om andra personer, våra interna anteckningar eller vissa uppgifter om säkerhet och trygghet. De saknas i alla nedladdningar av uppgifter. Om lagen eller ett polisärende gör att vi måste vänta skickar vi kopian senare. Om du aldrig bekräftade din e-postadress kan du skriva till oss från den adressen, så skickar vi dig länken. Länken fungerar i upp till 7 dagar. Om den inte fungerar längre, be oss om en ny.

Vad vi raderar. Vi raderar berättelserna och allt annat i det stängda kontot 12 månader efter att spärren började. Vi mejlar dig 30 dagar innan. Vi raderar dem tidigare, 30 dagar efter att vi har stängt kontot, i två fall. Antingen har vi goda skäl att tro att du inte är gammal nog att gå med i ditt land, eller så måste en förälder eller vårdnadshavare säga ja och har inte gjort det. Vi skickar dig kopian först. Du kan be oss att radera dem tidigare. Då skickar vi dig kopian först och raderar dem inom en månad från att du bad om det. Medan ett överklagande, ett ärende eller ett föreläggande från en myndighet är öppet väntar vi med det som det gäller. När vi har raderat något kan vi inte ta tillbaka det, inte ens om du får rätt i ett överklagande. Integritetspolicyn säger vad vi sparar.

Konton som ingen använder. Om ingen loggar in på ett konto på 5 år stänger vi det och raderar det. Vi skickar först mejlen som beskrivs i integritetspolicyn. Sedan sparar vi kontots berättelser, kapitel och Story Atlas (inte bilder) i ett privat arkiv i 5 år till. Ingen läser arkivet. För att få tillbaka berättelserna öppnar du ett nytt konto med samma e-postadress och visar att det gamla var ditt. Om du raderar ditt konto själv arkiverar vi ingenting.

Om vi stänger {{productName}} berättar vi det minst 60 dagar innan, så att du kan ladda ner dina uppgifter och berättelser.

Om en medlem dör. En familjemedlem eller den som sköter dödsboet kan skriva till oss. Vi stänger kontot och berättar, där lagen tillåter det, hur berättelserna kan bevaras.

Vad som finns kvar efteråt. Avsnitt 4 (för foruminlägg som finns kvar), 7, 9, 16 och 17 fortsätter att gälla när avtalet har upphört.

## 16. Vårt ansvar

**I korthet**

- Vi arbetar för att {{productName}} ska vara tryggt och fungera, men ibland kan något gå sönder.
- Vi ansvarar för skada som vi orsakar, så som lagen säger. Dina rättigheter som konsument finns kvar.
- Vissa klassiker är historiska dokument som vi inte ställer oss bakom. Du väljer själv att öppna dem och ansvarar för vad du gör med dem.

**Hela texten**

Vi arbetar för att {{productName}} ska vara tryggt, privat och fungera och för att följa de här villkoren. Vi kan inte lova att det alltid är tillgängligt eller fritt från fel. Vi kan ändra eller ta bort funktioner. Om vi tar bort en som du är beroende av berättar vi det i god tid.

Lagen ger konsumenter en lagstadgad garanti för digitala tjänster, och den har du kvar. Om {{productName}} inte fungerar som de här villkoren beskriver rättar vi till det. Du har också de möjligheter att kräva rättelse eller ersättning som lagen ger.

Vi ansvarar för förutsebar skada som vi orsakar genom att bryta mot de här villkoren eller lagen. Inget i de här villkoren begränsar:

- vårt ansvar för dödsfall eller personskada;
- vårt ansvar för skada som orsakats med avsikt eller genom grov vårdslöshet;
- någon rättighet du har som konsument och som lagen inte låter oss begränsa.

Vi ansvarar inte för vad andra människor publicerar. Men vi agerar på anmälningar, så som de här villkoren förklarar.

Historiska dokument i biblioteket. Vissa klassiker i biblioteket är historiska dokument som uttrycker åsikter vi tar avstånd från. Ett exempel är politiska texter av extremister på yttersta högerkanten eller yttersta vänsterkanten. Vi har dem bara för att människor ska kunna studera och förstå historien. Att vi har dem betyder inte att vi håller med om dem eller rekommenderar dem.

- Åldersgränsen Vuxna: de här verken har åldersgränsen Vuxna.
- Bekräftelse krävs: du måste bekräfta ett meddelande innan du läser dem.
- Gränser i lagen: de är dolda i länder där lagen förbjuder dem.
- Ditt ansvar: du väljer själv att läsa dem, och du ansvarar för vad du gör med det du läser. Så långt lagen tillåter ansvarar vi inte för någon läsares åsikter, val eller handlingar. Vi behåller allt ansvar som lagen inte låter oss begränsa (se ovan).

## 17. Klagomål, lagen och domstolar

**I korthet**

- Berätta för oss först. Vi svarar på rumänska eller engelska.
- Svensk lag gäller, men du behåller konsumentskyddet i landet där du bor och kan gå till domstol där.

**Hela texten**

Om något går fel, berätta det för oss först via Kontakta oss eller kontaktadressen. För beslut om innehåll eller konton, använd vägarna för att överklaga i avsnitt 9.

Om du inte är nöjd med hur vi har hanterat ett klagomål kan du vända dig till:

- Allmänna reklamationsnämnden (ARN, den svenska nämnden för konsumenttvister), eller konsumentorganet där du bor;
- Konsumentverket (den svenska konsumentmyndigheten), eller konsumentmyndigheten där du bor, till exempel ANPC i Rumänien;
- PTS (heter Digitaliseringsmyndigheten från och med den 1 januari 2027), den svenska myndigheten som utövar tillsyn över onlineplattformar, eller samordnaren för digitala tjänster i ditt eget EU-land, till exempel ANCOM i Rumänien.

Svensk lag gäller för de här villkoren. Var du än bor, i eller utanför EU, behåller du skyddet i ditt lands tvingande konsumentlagar. Du kan gå till domstol där. Vi ber aldrig konsumenter att avstå från rätten att gå till domstol eller att delta i en grupptalan.

Om en domstol anser att en del av de här villkoren är ogiltig gäller resten ändå. Om vi inte kräver att ett villkor följs direkt kan vi ändå göra det senare.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'nb', $legal_text$Vilkår$legal_text$,
  $legal_text$## Kort sagt

- Dette er avtalen mellom deg og {{operatorName}}, grunnleggeren som driver {{productName}}.
- Oppgi den virkelige fødselsdatoen din når du blir med. Hvis den viser seg å være falsk, stenger vi kontoen.
- Det du skriver, er fortsatt ditt. Du gir oss en snever, gratis tillatelse til å vise det, og den opphører når du sletter det. Vi bruker det aldri til å trene KI.
- Sett ærlige aldersgrenser på fortellingene dine, og følg Retningslinjer for fellesskapet.
- Et menneske leser hver rapport. Vi kan skjule eller begrense innhold eller fjerne en ulovlig del, men vi endrer aldri ordene dine, og vi forteller deg alltid hvorfor.
- Du kan klage på alle avgjørelser, og du beholder alle rettighetene loven gir deg som forbruker.

## Det vi tror på

Skribenter eier det de skriver. På {{productName}} kan alle skrive, bli lest og snakke om fortellinger. Ingen skal måtte gi fra seg det de har laget, bli sporet eller føle seg utrygge for å gjøre det. Disse vilkårene sier hva vi gjør, hva vi aldri gjør, og hva vi ber deg om.

## 1. Denne avtalen

**Kort sagt**

- Disse vilkårene, personvernerklæringen og Retningslinjer for fellesskapet er én avtale.
- Du godtar dem når du oppretter en konto. Besøkende som bare leser, godtar delene om å bruke nettstedet.

**Hele teksten**

Disse vilkårene er avtalen mellom deg og {{operatorName}} («vi», «oss»), som driver {{productName}} som privatperson. Hvis et selskap overtar {{productName}} senere, sier vi fra til deg før det skjer. Da går avtalen over til selskapet på de samme vilkårene. Kontaktopplysningene våre står på kontaktsiden.

Personvernerklæringen og Retningslinjer for fellesskapet er en del av denne avtalen. Noen funksjoner har egne regler, for eksempel en konkurranse eller et klasserom. Vi viser deg de reglene før du bruker funksjonen. De kommer i tillegg til disse vilkårene. De tar aldri fra deg en rettighet som disse vilkårene gir deg.

Hvis du leser {{productName}} uten konto, gjelder punkt 6, 7, 8 og 16 også for deg.

## 2. Hvem som kan bli med

**Kort sagt**

- Hvor gammel du må være for å bli med, avhenger av hvilket land du bor i. Listen «Aldersgrenser i hvert land» under disse vilkårene viser det.
- Vi spør om hele fødselsdatoen din. Den må være riktig. Ingen andre på {{productName}} ser den.
- I Storbritannia, Australia og Brasil kontrollerer Didit også alderen din når du blir med. Vi lagrer bare resultatet.
- Hvis fødselsdatoen din viser seg å være falsk, stenger vi kontoen.
- Hvis du er for ung til å samtykke selv i landet ditt (under 16 år i Romania), må også en forelder eller foresatt si ja.

**Hele teksten**

Alder. Hvor gammel du må være for å bli med, avhenger av hvilket land du bor i. «Aldersgrenser i hvert land», under disse vilkårene, viser alle reglene vi følger. Hvis du ikke er gammel nok til å bli med, kan du ikke opprette en konto, og vi lagrer ingenting av det du skrev inn. Du kan prøve igjen når du er gammel nok.

Landet ditt. Vi spør ikke hvilket land du bor i. Vi leser det av tilkoblingen din når du oppretter kontoen. Deretter bruker vi reglene i det landet for kontoen din. Hvis du flytter, eller hvis vi fikk feil land, kan du si fra via Kontakt oss.

Ikke skjul hvor du er når du oppretter kontoen, for eksempel med en VPN. Hvis du gjør det, kan vi komme til å bruke reglene for feil land. Det er ditt ansvar, ikke vårt. Du må fortsatt følge aldersreglene i landet du bor i. Vi kan stenge kontoen din hvis vi finner ut at du skjulte hvor du var, med en VPN eller på en annen måte.

Utenfor Storbritannia, Australia og Brasil er det fødselsdatoen som forteller oss hvor gammel du er. Beskyttelsen for dem som er under 18 år, i disse vilkårene og i Retningslinjer for fellesskapet, gjelder ut fra datoen du oppgir.

Fødselsdatoen din. Når du blir med, spør vi om hele fødselsdatoen din. Vi bruker den for å følge aldersreglene på riktig dag. Reglene avgjør:

- hvilke fortellinger du kan se;
- når beskyttelsen for dem som er under 18 år, gjelder;
- om en forelder eller foresatt må samtykke, der landet ditt krever det.

Ingen andre på {{productName}} kan se fødselsdatoen din, alderen din eller resultatet av en kontroll. Du kan ikke endre fødselsdatoen selv. Skriv til oss hvis du har gjort en feil. Vi retter den når vi er overbevist om at den nye datoen er riktig.

Fødselsdatoen din må være riktig. En falsk fødselsdato er et brudd på disse vilkårene. Noen ganger har vi god grunn til å tro at en dato er falsk, for eksempel på grunn av:

- en rapport;
- noe du har lagt ut;
- noe du har fortalt oss.

Da kan vi be deg om et aldersbevis, og et menneske i teamet vårt kontrollerer det. Mens vi kontrollerer, kan du bare lese. Vi stenger kontoen hvis datoen var falsk, eller hvis du ikke sender et aldersbevis innen 14 dager. Da gjelder reglene om stenging i punkt 15. Hvis du sender et bevis senere og det viser at datoen var riktig, åpner vi kontoen igjen.

Er du forelder eller foresatt? Hvis du tror at barnet ditt ble med ved å oppgi en falsk fødselsdato, kan du skrive til oss, så gjør vi noe med det.

Alderskontrollen i Storbritannia, Australia og Brasil. Loven i disse landene krever at plattformer kontrollerer alder på en ordentlig måte. Derfor kontrollerer Didit alderen din når du oppretter en konto derfra. Du tar en rask selfie på siden til Didit. Didit anslår alderen din ut fra den.

Vi lagrer bare resultatet (for eksempel «18 år eller eldre»), hvordan kontrollen ble gjort, og når. Vi får aldri bildet. Du kan bare lese til en kontroll er godkjent.

Noen ganger stemmer ikke anslaget med fødselsdatoen du oppga. Vi stenger aldri en konto bare på grunn av anslaget. Vi oppretter en sak hos brukerstøtten og ber deg om et aldersbevis. Send hele dokumentet, ikke en tildekket eller beskåret kopi. Et menneske i teamet vårt kontrollerer det. Personvernerklæringen forklarer dette under «Aldersbevis».

Vi sletter kontoen hvis ingen kontroll er godkjent innen 14 dager og du ikke har sendt et aldersbevis. Hvis du har skrevet noe på {{productName}}, sender vi deg en e-post først og venter minst 7 dager etter den. Vi kan innføre kontrollen i flere land når loven der krever det. Da sier vi først fra til medlemmene der.

De 14 dagene for alderskontrollen begynner når du blir med. De begynner på nytt hvis du flytter til et land der loven krever kontrollen, eller når vi ber deg om et aldersbevis. Hvis det er en forelder eller foresatt som skal sende beviset, venter vi til lenken deres utløper.

Hvis du er for ung til å samtykke selv i landet ditt. I alle land finnes det en alder der en forelder eller foresatt også må si ja hvis du er yngre. Den er 16 år i Romania, 13 år i Storbritannia og 14 år i Québec. Den er 16 år i alle land som ikke står i tabellen vår.

Du gir oss e-postadressen til forelderen eller den foresatte, og vi sender dem en lenke. Du kan bare lese til de har samtykket. Hvis de sier nei, eller ikke svarer innen 14 dager, sletter vi kontoen og opplysningene i den, og vi sier fra til deg. Hvis de ikke svarer og du har skrevet noe på {{productName}}, sender vi deg en e-post først og venter minst 7 dager etter den. Forelderen eller den foresatte godtar disse vilkårene sammen med deg.

Medlemmer som ble med før 12. desember 2026. Neste gang du logger inn, spør vi om hele fødselsdatoen din. Vi ber deg også om å bekrefte e-postadressen hvis du ikke har gjort det. Før begge deler er gjort, kan du lese, men ikke skrive innlegg, kommentarer eller meldinger.

Logge inn med Google, Microsoft eller Discord. Disse tjenestene forteller oss ikke hvor gammel du er. Derfor gjelder fødselsdatoen og, der den brukes, alderskontrollen likevel.

Lærere. Voksne kan få et lærermerke når skolen deres har signert en avtale med oss. Teamet vårt kontrollerer at de underviser der, og sletter alle bevis de sender. Regelen gjelder nye merker. Med merket kan du opprette klasserom. Merket er ikke en bakgrunnssjekk.

## 3. Kontoen din

**Kort sagt**

- Én person, én konto. Hold passordet for deg selv.
- Si fra til oss med en gang hvis noen andre kommer seg inn.
- Teamets kontoer er atskilt og kan ikke brukes som medlemskontoer.

**Hele teksten**

Kontoen din er bare for deg. Ikke del den, selg den eller la noen andre bruke den. Bruk en e-postadresse du har tilgang til, for vi bruker den til å holde kontoen trygg. Hvis du mister tilgangen til adressen, er det ikke sikkert at vi kan gi deg kontoen tilbake.

Pass godt på passordet, og bruk et annet enn på de andre kontoene dine. Hvis du tror at noen andre har kommet seg inn, må du bytte passord, logge ut overalt fra Innstillinger og si fra til oss. Vi holder deg ikke ansvarlig for det noen gjorde etter at du fortalte oss at de hadde kommet seg inn.

Du velger et brukernavn og kan legge til et pseudonym. Begge må følge Retningslinjer for fellesskapet og må ikke gi seg ut for å være noen andre, heller ikke noen i teamet vårt. Brukernavn som slutter på _{{productName}}, tilhører teamet vårt. Du kan bytte pseudonym én gang hver 30. dag.

Du kan ha én konto. Hvis vi har stengt en konto du hadde, fordi du brøt reglene, har du ikke lov til å åpne en ny så lenge utestengelsen varer, med mindre vi samtykker skriftlig. Punkt 15 sier hvor lenge en utestengelse varer.

## 4. Det du skriver, er fortsatt ditt

**Kort sagt**

- Du beholder alle rettigheter til det du skriver.
- Du gir oss en snever, gratis tillatelse til å lagre det og vise det til leserne som innstillingene dine tillater. Den opphører når du sletter verket.
- Vi selger eller bearbeider aldri verkene dine. Vi bruker dem aldri til å trene KI, og vi lar aldri noen andre gjøre det.

**Hele teksten**

Du eier det du skriver. Du beholder opphavsretten til fortellingene, diktene, skuespillene, essayene, kommentarene, innleggene og bildene dine. Du beholder også rettighetene dine som opphaver. Du velger navnet som står på verket ditt, og verket forblir helt.

Tillatelsen du gir oss. Når du lagrer eller publiserer noe på {{productName}}, gir du oss en lisens på disse vilkårene:

- Hva den omfatter. Vi har lov til å lagre verket ditt og vise det til leserne som innstillingene dine tillater. Vi har lov til å vise det på nettstedet til {{productName}} og, når de finnes, i appene til {{productName}}. Vi har bare lov til å kopiere det så langt det trengs for å drive {{productName}}. Det betyr databasen vår, sikkerhetskopiene våre og kortvarige mellomlagre (midlertidige kopier som gjør at sidene lastes raskere).
- De tekniske versjonene det krever. Vi har lov til å endre størrelsen på bilder og tilpasse tekst til ulike skjermer. Vi har lov til å vise kortet til fortellingen din (omslag, tittel, baksidetekst og pseudonym) på hyller, i lister og i forhåndsvisninger av lenker. Vi har lov til å la søkemotorer se det som innstillingene dine og alderen din tillater. Vi har lov til å legge verket ditt i eksportfilene du ber om.
- Hva den aldri omfatter. Vi har ikke lov til å selge verket ditt, trykke det eller lage en e-bok av det. Vi har ikke lov til å oversette, bearbeide eller redigere det. Det finnes ett unntak. Hvis verket ditt blir rapportert og moderatorene våre ikke kan lese språket, kan vi la en maskin oversette det for dem, bare for at de skal kunne ta en avgjørelse om rapporten. Vi har ikke lov til å bruke det i reklame utenfor {{productName}}. Vi har ikke lov til å gi det til noen som vil bruke det til egne formål. Vi har ikke lov til å bruke det, eller la noen bruke det, til å trene eller forbedre KI. Hvis vi noen gang ønsker noe av dette, spør vi deg først, særskilt og skriftlig.
- Ikke eksklusiv, verdensomspennende og gratis. Ikke eksklusiv betyr at du kan publisere verket ditt hvor som helst ellers. Verdensomspennende betyr at lesere kan se det overalt der {{productName}} er åpent. Gratis betyr at ingen av oss betaler den andre for lisensen.
- Selskaper som hjelper oss. Noen selskaper lagrer og drifter {{productName}} for oss, og personvernerklæringen lister dem opp. De har bare lov til å håndtere verket ditt for å gjøre den jobben for oss.
- Hvor lenge den varer. Den opphører når du sletter verket, eller når verket blir slettet sammen med kontoen din. Kopier kan bli liggende i mellomlagre i opptil 7 dager og i sikkerhetskopier i opptil 30 dager. Vi beholder en kopi lenger bare i tre tilfeller. Loven krever det. Vi trenger den til en åpen rapport, en rettssak eller et pålegg fra en myndighet. Eller det er kopien av en rapportert tekst (punkt 8). I de to første tilfellene beholder vi den bare så lenge det varer. Personvernerklæringen sier hvor lenge vi beholder kopien av en rapportert tekst.
- Hvem som har den: den som driver {{productName}} og er oppgitt på kontaktsiden. Hvis et selskap overtar {{productName}} senere, går lisensen over til selskapet på de samme vilkårene.

KI og automatisk innhenting. Vi tar forbehold om rettighetene til medlemmenes tekster når det gjelder tekst- og datautvinning. Tekst- og datautvinning betyr å bruke programvare til å analysere store mengder tekst. Vi oppgir dette i den maskinlesbare formen som EU-retten anerkjenner, slik at også programvare kan lese det.

Teksten i medlemmenes fortellinger (kapitlene deres) er stengt for alle KI-roboter vi kjenner til. Den blir aldri brukt til å trene KI. Alle selskaper som håndterer verket ditt for oss, er bundet av en avtale om ikke å bruke det til å trene KI.

Søkemotorer og KI-verktøy kan åpne forsiden til en fortelling og profilene til voksne medlemmer, slik at folk kan finne dem. Forsiden viser tittelen, pseudonymet til skribenten, baksideteksten og emneordene. Søkemotorer og KI-søketjenester kan også lese teksten i de fleste klassikere som har falt i det fri.

Foruminnlegg. Når du sletter kontoen din, blir foruminnleggene dine igjen, slik at samtalene fortsatt gir mening. De vises under «Slettet konto». Lisensen for de innleggene varer så lenge de ligger ute. Slett et innlegg før du går hvis du vil ha det bort, eller be oss om å fjerne personopplysningene dine fra det.

Kopien din. Du kan når som helst laste ned fortellingene dine som Word-filer fra Innstillinger. Ta vare på din egen kopi av alt som er viktig for deg.

Kopibeskyttelse. Vi slår av høyreklikk og kopiering på kapitteltekst. Det gjør det vanskeligere å kopiere, men det kan ikke hindre det: Skjermbilder fungerer fortsatt.

## 5. Det du legger ut

**Kort sagt**

- Legg bare ut det du har skrevet selv, eller har lov til å dele.
- Sett en ærlig aldersgrense på hver fortelling: For alle, Unge voksne eller Voksne.
- Merk fanfiksjon, parodi og hjelp fra KI.
- En aldersgrense gjør aldri forbudt innhold tillatt.

**Hele teksten**

Du er ansvarlig for alt du publiserer, legger ut, kommenterer, laster opp eller sender.

Ditt eget verk. Legg bare ut verk du har skrevet selv, eller verk du har rett til å dele. Verk som har falt i det fri, er greit hvis du sier det. Korte sitater er greit i en anmeldelse, kritikk, kommentar eller parodi hvis du oppgir forfatteren og kilden. Å kopiere det noen andre har skrevet, og gi det ut for å være ditt eget, er plagiat, og vi fjerner det.

Fanfiksjon. Du kan legge ut fanfiksjon, parodi og andre verk som bygger på en verden noen andre har skapt, hvis du følger disse reglene:

- det er din egen tekst;
- det blir ikke solgt;
- det kopierer ikke lange utdrag av originalen;
- du merker det når du publiserer.

Hvis en rettighetshaver sier fra til oss om at et fanverk krenker rettighetene deres, følger vi punkt 7.

Virkelige personer. Du kan skrive fiksjon om virkelige offentlige personer hvis du tydelig merker det som fiksjon. Du har ikke lov til å:

- skrive seksuelt innhold om en virkelig person;
- legge private opplysninger om virkelige personer i en fortelling;
- bruke fiksjon til å trakassere, true eller håne en privatperson.

Aldersgrenser. Sett aldersgrensen For alle, Unge voksne eller Voksne på hver fortelling, ut fra den sterkeste delen. Symbolet «i» ved siden av hver aldersgrense sier hvem den er for, og det gjør også Retningslinjer for fellesskapet. Lesere som er yngre enn en aldersgrense, kan ikke finne eller åpne fortellingen, og skribenter som er yngre enn en aldersgrense, kan ikke publisere med den. Derfor kan bare medlemmer som er 18 år eller eldre, lese eller publisere fortellinger for Voksne. Hvis vi mener at en aldersgrense er for lav, hever vi den og forteller deg hvorfor. Vi senker aldri en aldersgrense du har valgt. En aldersgrense tillater aldri noe som Retningslinjer for fellesskapet forbyr.

Å skrive med KI. Når du publiserer, velger du «Ingen KI», «KI til idémyldring eller disposisjon» eller «Delvis skrevet av KI». Noen ganger rapporterer flere lesere at KI har skrevet en fortelling, og at skribenten ikke har sagt det. Hvis moderatorene våre bekrefter det, får fortellingen merkingen «Skrevet av KI uten at det er oppgitt», og du får en advarsel. Vi bruker aldri resultater fra KI-detektorer til å avgjøre det, fordi de ofte tar feil.

Bilder. Du kan laste opp alle bilder som ikke viser en virkelig person, og som aldri viser nakenhet eller noe seksuelt. Det gjelder også i fortellinger for Voksne. Vi kan kontrollere bilder når de lastes opp, og et menneske ser på alle bilder som blir rapportert. Hvis et bilde viser noen under 18 år på en seksuell måte, fjerner vi det med en gang og stenger kontoen. Vi melder det også til myndighetene der loven krever det.

## 6. Dette har ingen lov til på {{productName}}

**Kort sagt**

- Ikke bryt loven, Retningslinjer for fellesskapet eller andres rettigheter.
- Ingen roboter, automatisk innhenting, falske kontoer, falske lesninger eller omgåelse av grensene våre.
- Ingen falske rapporter.

**Hele teksten**

Enten du har en konto eller ikke, har du ikke lov til å:

- legge ut eller sende noe ulovlig, eller noe som Retningslinjer for fellesskapet forbyr;
- gi deg ut for å være noen andre, heller ikke noen i teamet vårt;
- sende spam eller kjedemeldinger, følge mange kontoer på én gang eller reklamere utenfor stedene der vi tillater det;
- blåse opp lesninger, likerklikk, følgere eller nivåer med roboter, ekstra kontoer eller bytteavtaler;
- kopiere, samle inn, gjennomsøke eller laste ned innhold fra {{productName}} automatisk (søkemotorer kan gjennomsøke det som innstillingene våre tillater);
- bruke innhold fra {{productName}} til å bygge et datasett eller trene KI;
- omgå aldersreglene, sikkerhetsfunksjonene, blokkeringene eller grensene for hvor mye du kan gjøre, eller en midlertidig stenging;
- åpne en ny konto mens en utestengelse gjelder for deg;
- ødelegge, overbelaste, undersøke svakheter i eller angripe {{productName}};
- prøve å få tak i data du ikke har lov til å se;
- sende rapporter som du vet er falske, eller rapportere det samme gang på gang for å trakassere noen.

Hvis du sender falske eller gjentatte rapporter, kan vi slutte å behandle rapportene dine en stund. Vi forteller deg hvorfor. Hvis du finner et sikkerhetsproblem, kan du si fra til oss på kontaktadressen.

## 7. Meldinger om opphavsrett og plagiat

**Kort sagt**

- Hvis noen har lagt ut verket ditt uten tillatelse, kan du si fra til oss i rapportskjemaet.
- Skribenten får svare. Vi avgjør saken ut fra fakta og sier fra til dere begge.
- Tre bekreftede brudd på opphavsretten gjør at en konto blir stengt.

**Hele teksten**

Hvis du mener at noe på {{productName}} krenker opphavsretten din eller en annen rettighet, kan du bruke rapportskjemaet. Velg «Kopiert fra et utgitt verk» hvis teksten kommer fra en bok eller en artikkel. Velg «Opphavsrett» for alle andre kopier av verket ditt, og «Annet» for alle andre rettigheter. Fortell oss:

- hvem du er;
- hvilket verk som er ditt;
- hvor på {{productName}} kopien er;
- hvorfor du mener at den krenker rettighetene dine.

Vi kan be om bevis.

Vi forteller skribenten hva som er rapportert, og de kan svare. Hvis meldingen er tydelig og godt begrunnet, fjerner eller skjuler vi kopien. Vi sender skribenten en begrunnelse, det vil si en melding om hva vi gjorde, og hvorfor (punkt 8). Hvis skribenten viser at meldingen var feil, legger vi verket ut igjen og sier fra til dere begge.

Hvert bekreftede brudd på opphavsretten er en anmerkning. En anmerkning varer i 12 måneder. En konto med tre gjeldende anmerkninger blir stengt. Ett alvorlig tilfelle, for eksempel å laste opp en hel utgitt bok, kan gjøre at en konto blir stengt med en gang. En anmerkning fjernes hvis skribenten får medhold i en innsigelse eller en klage.

## 8. Slik fungerer modereringen

**Kort sagt**

- Et menneske leser hver rapport. De mest alvorlige kommer først.
- Ethvert regelbrudd kan føre til at en konto blir stengt med en gang. Brudd på loven eller sikkerhetsreglene gjør det alltid.
- For Retningslinjer for fellesskapet gir vi vanligvis en advarsel først. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd.
- Vi redigerer aldri ordene dine, og du får alltid vite hvorfor.

**Hele teksten**

Vårt eget team modererer {{productName}}, på rumensk og engelsk. Vi bruker ingen eksterne modereringsselskaper. Vi skanner ikke tekstene dine automatisk. Vi handler ut fra rapporter. Når noen rapporterer noe, eller når vi åpner en sak om det på en annen måte, lagrer vi en kopi av teksten slik den var i det øyeblikket, slik at en senere endring ikke skjuler den. Bare de i teamet som har lov til å åpne saken, kan se kopien. Hvis moderatorene våre ikke kan lese språket i en rapport, kan vi la en maskin oversette den for dem. Det er alltid et menneske som avgjør. Hvem som helst kan rapportere en fortelling, et kapittel, en kommentar, en profil, et rom, en tråd, et innlegg, et bilde eller en melding, med eller uten konto. Vi tar først det som kan sette et barn i fare.

Hva vi kan gjøre. Hvis noe bryter loven, disse vilkårene eller Retningslinjer for fellesskapet, kan vi:

- skjule en fortelling, et kapittel eller et innlegg, eller begrense hvem som kan se det;
- endre innstillingene: hvor det kan leses, om kommentarer er på, aldersgrensen (bare heve den) og merkingen;
- rette opplysningene: kategori, emneord eller språk;
- fjerne en ulovlig del, eller personopplysningene til noen. Vi klipper ut akkurat det avsnittet og setter inn en synlig markering, «[Fjernet av moderatorene]»;
- skjule et omslag (da vises et automatisk omslag i stedet) eller skjule en tittel på offentlige sider til du endrer den;
- legge en merknad på en fortelling som vi har bekreftet er kopiert, eller fjerne fortellingen;
- gi deg en advarsel, begrense hva du kan gjøre en stund, stenge kontoen din midlertidig eller helt.

Slik velger vi. Hvis du bryter disse vilkårene eller Retningslinjer for fellesskapet, kan kontoen din bli stengt med en gang, uten advarsel først. Hva vi vanligvis gjør, avhenger av hva slags regel du brøt.

Stengt med en gang. Noen regler holder {{productName}} lovlig og trygt. Hvis du bryter loven eller en av de reglene, stenger vi kontoen med en gang, uten advarsel. Det gjelder:

- å skade et barn, eller grooming;
- terrorinnhold;
- reelle trusler om vold;
- å dele intime bilder av noen;
- å oppgi en falsk fødselsdato;
- å skjule hvor du er når du blir med, for eksempel med en VPN;
- å omgå en alderskontroll, samtykket fra en forelder eller foresatt eller en utestengelse;
- å bruke kontoen eller identiteten til noen andre;
- å kjøpe eller selge kontoer.

Hvis vi må kontrollere noe først, for eksempel en oversettelse, stenger vi kontoen midlertidig til vi har kontrollert det.

Vi kan også si fra til politiet.

Advarsler først. Retningslinjer for fellesskapet handler om hvordan vi behandler hverandre, aldersgrenser og merking, spam og ærlig spill. Hvis du bryter en av dem, prøver vi først å forstå hva som har skjedd. Vi går vanligvis steg for steg. Hvert steg er en anmerkning, og en anmerkning blir stående på kontoen i 12 måneder:

1. Første anmerkning: en advarsel, og vi forklarer hva du må endre.
1. Andre anmerkning: en advarsel og en begrensning i 7 dager, for eksempel ingen kommentarer eller meldinger.
1. Tredje anmerkning: en advarsel, og kontoen er midlertidig stengt i 30 dager.
1. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd.

Ved et alvorlig brudd kan vi hoppe over steg.

Dette gjør vi aldri. Teamet vårt redigerer aldri ordene dine, ikke engang hvis du ber om det. Vi skriver aldri en ny tittel for deg.

Du hører alltid fra oss. Vi dokumenterer hvert steg. Vi kan omgjøre alle steg unntatt ett: Når vi sletter et bilde som viser overgrep mot barn, er det borte for godt. Hvis vi fjerner eller begrenser noe, eller begrenser kontoen din, får du en begrunnelse. Den forteller deg:

- hva vi gjorde;
- hva som har skjedd;
- om et automatisk verktøy var involvert;
- hvilken regel eller lov vi bygde på;
- hvordan du kan klage på avgjørelsen.

Vi kan vente med å fortelle deg det bare når loven krever det, for eksempel under en politietterforskning.

Private meldinger er ikke ende-til-ende-kryptert, og det betyr at vi teknisk sett kan lese dem. Vi trenger det for å kontrollere rapporterte meldinger. Teamet leser en privat melding bare når den er en del av en rapport, eller når loven krever det.

Rom. Den som eier et rom, og moderatorene som eieren velger, passer på sitt eget rom, og lærere modererer klasserommene sine. Moderatorene våre kan gripe inn i alle rom, og avgjørelsen deres går foran.

Myndigheter. Vi følger et pålegg om å fjerne terrorinnhold innen én time. Hvis vi får vite at livet eller sikkerheten til noen er i fare, kan vi si fra til politiet eller nødetatene.

## 9. Klager

**Kort sagt**

- Du kan be oss se på saken igjen innen seks måneder.
- Hvis du fortsatt er uenig, kan du gå til et sertifisert organ utenfor domstolene eller til en domstol.

**Hele teksten**

Du kan klage på alle avgjørelser om innholdet eller kontoen din. Den som har rapportert noe, kan også klage på avgjørelsen vår om rapporten. Du har seks måneder på deg. Bruk lenken i meldingen fra oss, eller Innstillinger. Når det er mulig, ser en moderator som ikke tok den første avgjørelsen, på saken. Vi forteller deg resultatet og hvorfor. Hvis vi tok feil, omgjør vi det vi gjorde.

Hvis du er i EU, kan du også ta tvisten til et organ for utenrettslig tvisteløsning som er sertifisert etter forordningen om digitale tjenester (DSA). Vi deltar i god tro. Du kan når som helst gå til domstolene.

## 10. Slik rangerer og anbefaler vi

**Kort sagt**

- Hyllene bygger på alles lesninger, likerklikk, kommentarer, delinger og ferdigleste kapitler.
- Én hylle, «Fordi du leste», bruker fortellingene du har lest ferdig. Du kan slå den av.
- Sponsorer kan aldri flytte en fortelling oppover på en liste.

**Hele teksten**

Siden Les blander hyller som Populært, Nytt, Fullført og Nye på vei opp, slik at lesere finner nye skribenter og ikke bare de populære. Plassen til en fortelling på Populært kommer av lesninger, likerklikk, kommentarer, delinger og hvor mange lesere som leser ferdig kapitlene. Det som har skjedd nylig, teller mer. Vi bruker aldri private nedstemmer. Teamet vårt velger Fremhevet denne uka.

Bare én hylle bygger på det du leser. «Fordi du leste» foreslår fortellinger ut fra dem du har lest ferdig. Den er på fra starten for voksne og av for alle under 18 år. Du kan slå den av eller på i Innstillinger › Personvern. «Lignende fortellinger» bruker bare summer av hva mange lesere har lest ferdig, uten navn. Kategoriene og emneordene du velger, avgjør hvilke hyller du ser først, og du kan endre dem i Innstillinger. Du ser bare fortellinger med en aldersgrense som passer for alderen din. Siden «Slik virker rangeringen» lister opp alle signalene i klart språk.

## 11. Annonser og sponsorer

**Kort sagt**

- Det er ingen annonser på {{productName}} i dag.
- Hvis vi innfører dem, merker vi dem og tilpasser dem aldri til deg. De vises aldri inne i en fortelling. Vi oppdaterer disse vilkårene først.

**Hele teksten**

Det er ingen annonser og ikke noe sponset innhold på {{productName}} i dag. Hvis vi innfører annonser:

- merker vi dem med «Annonse»;
- velger vi dem bare ut fra siden på skjermen, aldri ut fra noe om deg;
- viser vi dem aldri inne i teksten til en fortelling eller i klasserom;
- viser vi dem aldri på sider om å bli med, sikkerhet, juridiske spørsmål og hjelp;
- oppdaterer vi disse vilkårene og sier fra til deg før de starter.

Sponsorer får aldri noe å si for hva vi publiserer, rangerer eller fjerner.

## 12. Abonnementer og gratis Pro

**Kort sagt**

- {{productName}} er gratis. Pro er gratis for tidlige medlemmer en stund.
- Gratis Pro blir aldri til et betalt abonnement av seg selv.
- Vi tar ikke imot betaling ennå.

**Hele teksten**

Hvor lenge du får Pro gratis, avhenger av hvordan du ble med:

- hvis du ble med gjennom en invitasjonslenke, 24 måneder;
- hvis du blir med senest 31. januar 2027 (rumensk tid), 12 måneder;
- hvis begge deler gjelder, den lengste perioden.

Disse månedene starter den dagen abonnementene åpner. Det er den første dagen noen kan kjøpe et betalt abonnement på {{productName}}. Vi har ikke bestemt den dagen ennå, og vi sier fra til deg når vi gjør det. Hvis du blir med gjennom en invitasjonslenke etter den dagen, starter månedene den dagen du blir med. Den samme regelen gjelder hvis du ble med før denne versjonen av vilkårene.

Gratis Pro koster ingenting, og vi spør aldri om kortet ditt. Det blir aldri til et betalt abonnement av seg selv. Når det er slutt, går kontoen din tilbake til gratisabonnementet, med mindre du selv velger et betalt abonnement. Vi viser på {{productName}} hva Pro inneholder. Vi sier fra minst 30 dager før gratis Pro er slutt.

Vi tar ikke imot betaling i dag. Til vi gjør det, får alle medlemmer alle Premium-funksjoner gratis. Premium betyr det som {{productName}} til enhver tid beskriver som Premium. Før vi tar imot betaling, legger vi til vilkårene for betalte abonnementer og sier fra til deg først. De vil omfatte retten din til å angre innen 14 dager der loven gir deg den.

## 13. Andre tjenester og lenker

Lenker i fortellinger og innlegg fører til nettsteder vi ikke har kontroll over.

## 14. Når disse vilkårene endres

**Kort sagt**

- Vi sier fra minst 30 dager før en viktig endring, og du godtar den før du legger ut noe igjen.
- En endring gjelder aldri bakover i tid.

**Hele teksten**

Vi endrer disse vilkårene bare når vi har en god grunn:

- en endring i loven, eller et pålegg fra en myndighet;
- en ny eller fjernet funksjon;
- en endring i hvordan vi driver {{productName}}, for eksempel hvis et selskap overtar;
- misbruk eller en sikkerhetsrisiko vi må gjøre noe med;
- for å gjøre vilkårene tydeligere.

Ved en viktig endring forteller vi deg på {{productName}} og på e-post hva som er endret, og hvorfor. Vi sier fra minst 30 dager i forveien, med mindre loven eller en sikkerhetsrisiko krever at det skjer raskere. Du kan fortsette å lese, men du må godta den nye versjonen før du legger ut noe igjen. Hvis du ikke vil godta den, kan du laste ned opplysningene dine og slette kontoen.

En endring gjelder aldri det som skjedde før den. En rettet skrivefeil eller en tydeligere formulering som ikke endrer betydningen, gjelder fra vi publiserer den.

Du kan lese disse vilkårene på alle språk som {{productName}} tilbyr. Alle versjonene er like gyldige. Hvis de noen gang er ulike, gjelder den som er best for deg. Hvis en kortversjon og den hele teksten ser ut til å si imot hverandre, gjelder den hele teksten, og vi retter kortversjonen.

## 15. Forlate {{productName}}, midlertidig stenging og stenging av kontoen

**Kort sagt**

- Du kan slette kontoen din når som helst, og du har 14 dager på deg til å ombestemme deg.
- Vi kan stenge en konto som bryter reglene, midlertidig eller helt (punkt 8), og vi forteller deg hvorfor.
- Kontoer som ikke brukes, blir avsluttet etter 5 år.

**Hele teksten**

Å forlate {{productName}}. Du kan når som helst slette kontoen din fra Innstillinger. Vi slår den av med en gang og sletter den for godt etter 14 dager. Du kan ombestemme deg før det. Sikkerhetskopier der den fortsatt finnes, blir overskrevet innen 30 dager etter det. Vi sletter fortellingene, kapitlene og kommentarene dine sammen med kontoen. Foruminnleggene dine blir igjen under «Slettet konto». Last ned opplysningene og fortellingene dine først hvis du vil ha dem.

Midlertidig stenging. Mens kontoen din er midlertidig stengt, kan du fortsatt logge inn, lese, klage og laste ned opplysningene dine. Du kan ikke skrive innlegg, kommentarer eller meldinger. Vi forteller deg hvor lenge det varer.

Stenging av kontoen. Hvis vi stenger kontoen din fordi du har brutt reglene, forblir den stengt. Du har ikke lov til å åpne en ny så lenge utestengelsen varer. Vi sperrer e-postadressen du brukte. Vi kan stenge alle nye kontoer som vi har rimelig grunn til å tro er dine. Før vi stenger en konto, sier vi fra til deg og gir deg mulighet til å svare. Det gjør vi ikke når skaden er alvorlig, eller når loven hindrer oss.

Hvor lenge en utestengelse varer. En utestengelse varer i 3 år. De 3 årene begynner den dagen vi stenger kontoen. Hvis du klager, begynner de den dagen vi avgjør klagen. Hvis vi stengte kontoen på grunn av et seksuelt bilde av et barn, har du aldri lov til å åpne en ny. Hvis vi stengte den bare fordi du ikke sendte et aldersbevis, varer utestengelsen i 12 måneder. Hvis du var under 18 år da vi utestengte deg, kan du be oss om å avslutte utestengelsen før tiden. Et menneske avgjør det og forteller deg hvorfor.

En kopi av opplysningene dine. Når vi stenger kontoen din, sender vi deg en e-post med en lenke til en kopi av opplysningene dine, med fortellingene dine i. Du trenger ikke å be om den. Av det du har laget, utelater vi bare det som er ulovlig å dele. Vi forteller deg hva vi har utelatt, og hvorfor. Kopien inneholder heller ikke opplysninger om andre personer, våre interne notater eller enkelte opplysninger om sikkerhet og trygghet. De mangler i alle nedlastinger av opplysninger. Hvis loven eller en politisak gjør at vi må vente, sender vi kopien senere. Hvis du aldri bekreftet e-postadressen din, kan du skrive til oss fra den adressen, så sender vi deg lenken. Lenken virker i opptil 7 dager. Hvis den ikke virker lenger, kan du be oss om en ny.

Hva vi sletter. Vi sletter fortellingene og alt annet i den stengte kontoen 12 måneder etter at utestengelsen begynte. Vi sender deg en e-post 30 dager før. Vi sletter dem tidligere, 30 dager etter at vi stengte kontoen, i to tilfeller. Enten har vi god grunn til å tro at du ikke er gammel nok til å bli med i landet ditt, eller så må en forelder eller foresatt samtykke og har ikke gjort det. Vi sender deg kopien først. Du kan be oss om å slette dem tidligere. Da sender vi deg kopien først og sletter dem innen én måned etter at du ba om det. Så lenge en klage, en sak eller et pålegg fra en myndighet er åpent, venter vi med det som saken gjelder. Når vi har slettet noe, kan vi ikke få det tilbake, selv om du vinner en klage. Personvernerklæringen sier hva vi beholder.

Kontoer som ingen bruker. Hvis ingen logger inn på en konto på 5 år, avslutter vi den og sletter den. Vi sender først e-postene som er beskrevet i personvernerklæringen. Deretter beholder vi fortellingene, kapitlene og Story Atlas fra kontoen (ikke bilder) i et privat arkiv i 5 år til. Ingen leser arkivet. For å få fortellingene tilbake åpner du en ny konto med den samme e-postadressen og viser at den gamle var din. Hvis du sletter kontoen din selv, arkiverer vi ingenting.

Hvis vi legger ned {{productName}}, sier vi fra minst 60 dager før, slik at du kan laste ned opplysningene og fortellingene dine.

Hvis et medlem dør. Et familiemedlem eller den som tar seg av dødsboet, kan skrive til oss. Vi avslutter kontoen og forteller dem, der loven tillater det, hvordan fortellingene kan bevares.

Hva som gjelder etterpå. Punkt 4 (for foruminnlegg som blir liggende), 7, 9, 16 og 17 fortsetter å gjelde etter at avtalen er slutt.

## 16. Ansvaret vårt

**Kort sagt**

- Vi arbeider for at {{productName}} skal være trygt og fungere, men av og til kan noe svikte.
- Vi er ansvarlige for skade vi forårsaker, slik loven sier. Du beholder rettighetene dine som forbruker.
- Noen klassikere er historiske dokumenter som vi ikke støtter. Du åpner dem frivillig og svarer for det du gjør med dem.

**Hele teksten**

Vi arbeider for at {{productName}} skal være trygt, privat og i drift, og for å følge disse vilkårene. Vi kan ikke love at det alltid er tilgjengelig eller uten feil. Vi kan endre eller fjerne funksjoner. Hvis vi fjerner en du er avhengig av, sier vi fra i god tid.

Loven gir forbrukere rettigheter når det er feil ved en digital tjeneste, og de beholder du. Hvis {{productName}} ikke fungerer slik disse vilkårene beskriver, retter vi det. Du har også de andre rettighetene som loven gir deg.

Vi er ansvarlige for påregnelig skade som vi forårsaker ved å bryte disse vilkårene eller loven. Ingenting i disse vilkårene begrenser:

- ansvaret vårt for dødsfall eller personskade;
- ansvaret vårt for skade som er voldt med vilje eller ved grov uaktsomhet;
- rettigheter du har som forbruker, og som loven ikke lar oss begrense.

Vi er ikke ansvarlige for det andre legger ut. Men vi handler ut fra rapporter, slik disse vilkårene forklarer.

Historiske dokumenter i biblioteket. Noen klassikere i biblioteket er historiske dokumenter som gir uttrykk for synspunkter vi tar avstand fra. Ett eksempel er ekstremistiske politiske tekster fra ytterste høyre eller ytterste venstre. Vi har dem bare for at folk skal kunne studere og forstå historien. At vi har dem, betyr ikke at vi er enige i dem eller anbefaler dem.

- Aldersgrensen Voksne: Disse verkene har aldersgrensen Voksne.
- Bekreftelse kreves: Du må bekrefte en melding før du leser dem.
- Grenser i loven: De er skjult i land der loven forbyr dem.
- Ansvaret ditt: Det er ditt valg å lese dem, og du er ansvarlig for det du gjør med det du leser. Så langt loven tillater det, er vi ikke ansvarlige for synspunktene, valgene eller handlingene til noen leser. Vi beholder alt ansvar som loven ikke lar oss begrense (se over).

## 17. Klager, loven og domstolene

**Kort sagt**

- Si fra til oss først. Vi svarer på rumensk eller engelsk.
- Svensk lov gjelder, men du beholder forbrukervernet i landet du bor i, og kan gå til domstolene der.

**Hele teksten**

Hvis noe går galt, kan du først si fra til oss via Kontakt oss eller på kontaktadressen. For avgjørelser om innhold eller kontoer bruker du klagemulighetene i punkt 9.

Hvis du ikke er fornøyd med hvordan vi behandlet en klage, kan du gå til:

- Allmänna reklamationsnämnden (ARN, den svenske nemnda for forbrukertvister), eller forbrukerorganet der du bor;
- Konsumentverket (den svenske forbrukermyndigheten), eller forbrukermyndigheten der du bor, for eksempel ANPC i Romania;
- PTS (heter Digitaliseringsmyndigheten fra 1. januar 2027), den svenske myndigheten som fører tilsyn med nettplattformer, eller koordinatoren for digitale tjenester i ditt eget EU-land, for eksempel ANCOM i Romania.

Svensk lov gjelder for disse vilkårene. Uansett hvor du bor, i EU eller andre steder, beholder du vernet i de ufravikelige forbrukerlovene i landet ditt. Du kan gå til domstolene der. Vi ber aldri forbrukere om å gi fra seg retten til å gå til domstolene eller å være med i et gruppesøksmål.

Hvis en domstol mener at en del av disse vilkårene er ugyldig, gjelder resten likevel. Hvis vi ikke håndhever et vilkår med en gang, kan vi fortsatt håndheve det senere.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'da', $legal_text$Vilkår$legal_text$,
  $legal_text$## Kort fortalt

- Dette er aftalen mellem dig og {{operatorName}}, grundlæggeren, der driver {{productName}}.
- Angiv din rigtige fødselsdato, når du bliver medlem. Hvis den viser sig at være falsk, lukker vi kontoen.
- Det, du skriver, er stadig dit. Du giver os en snæver, gratis tilladelse til at vise det, og den ophører, når du sletter det. Vi bruger det aldrig til at træne AI.
- Sæt ærlige aldersgrænser på dine fortællinger, og følg Retningslinjer for fællesskabet.
- Et menneske læser hver rapport. Vi kan skjule eller begrænse indhold eller fjerne en ulovlig del, men vi ændrer aldrig dine ord, og vi fortæller dig altid hvorfor.
- Du kan klage over enhver afgørelse, og du beholder alle de rettigheder, loven giver dig som forbruger.

## Det tror vi på

Skribenter ejer det, de skriver. På {{productName}} kan alle skrive, blive læst og snakke om fortællinger. Ingen skal give afkald på deres værk, blive sporet eller føle sig utryg for at gøre det. Disse vilkår siger, hvad vi gør, hvad vi aldrig gør, og hvad vi beder dig om.

## 1. Denne aftale

**Kort fortalt**

- Disse vilkår, privatlivspolitikken og Retningslinjer for fællesskabet er én aftale.
- Du accepterer dem, når du opretter en konto. Besøgende, der kun læser, accepterer de dele, der handler om at bruge webstedet.

**Hele teksten**

Disse vilkår er aftalen mellem dig og {{operatorName}} (»vi«, »os«), der driver {{productName}} som privatperson. Hvis et selskab senere overtager {{productName}}, fortæller vi dig det, før det sker. Aftalen går så over til selskabet på de samme vilkår. Vores kontaktoplysninger står på siden Kontakt.

Privatlivspolitikken og Retningslinjer for fællesskabet er en del af denne aftale. Nogle funktioner har deres egne regler, for eksempel en konkurrence eller et klasserum. Vi viser dig de regler, før du bruger funktionen. De kommer oven i disse vilkår. De tager aldrig en rettighed fra dig, som disse vilkår giver dig.

Hvis du læser på {{productName}} uden en konto, gælder afsnit 6, 7, 8 og 16 også for dig.

## 2. Hvem der kan blive medlem

**Kort fortalt**

- Minimumsalderen for at blive medlem afhænger af det land, du bor i. Listen »Aldersgrænser i hvert land« under disse vilkår viser den.
- Vi beder om din fulde fødselsdato. Den skal være sand. Ingen andre på {{productName}} kan se den.
- I Storbritannien, Australien og Brasilien kontrollerer Didit også din alder, når du bliver medlem. Vi gemmer kun resultatet.
- Hvis din fødselsdato viser sig at være falsk, lukker vi kontoen.
- Hvis du er for ung til selv at give samtykke i dit land (under 16 i Rumænien), skal en forælder eller værge også sige ja.

**Hele teksten**

Alder. Minimumsalderen for at blive medlem afhænger af det land, du bor i. »Aldersgrænser i hvert land«, under disse vilkår, viser alle de regler, vi bruger. Hvis du er under minimumsalderen, kan du ikke blive medlem, og vi gemmer intet af det, du har skrevet. Du kan prøve igen, når du er gammel nok.

Dit land. Vi spørger ikke, hvilket land du bor i. Vi aflæser det af din forbindelse, når du opretter din konto. Derefter bruger vi det lands regler på din konto. Hvis du flytter, eller vi har fået dit land forkert, så fortæl os det via Kontakt os.

Skjul ikke, hvor du er, når du opretter din konto, for eksempel med en VPN. Hvis du gør det, kan vi komme til at bruge det forkerte lands regler. Det er dit ansvar, ikke vores. Du skal stadig følge aldersreglerne i det land, du bor i. Vi kan lukke din konto, hvis vi finder ud af, at du skjulte, hvor du var, med en VPN eller på en anden måde.

Uden for Storbritannien, Australien og Brasilien er det din fødselsdato, der fortæller os din alder. Den beskyttelse, som personer under 18 har efter disse vilkår og Retningslinjer for fællesskabet, gælder ud fra den dato, du angiver.

Din fødselsdato. Når du bliver medlem, beder vi om din fulde fødselsdato. Vi bruger den til at anvende aldersreglerne på den rigtige dag. Reglerne afgør:

- hvilke fortællinger du kan se;
- hvornår beskyttelsen af personer under 18 gælder;
- om en forælder eller værge skal sige ja, hvor dit land kræver det.

Ingen andre på {{productName}} kan se din fødselsdato, din alder eller resultatet af en kontrol. Du kan ikke selv ændre din fødselsdato. Hvis du har lavet en fejl, så skriv til os. Vi retter den, når vi er overbevist om, at den nye dato er rigtig.

Din fødselsdato skal være sand. En falsk fødselsdato er et brud på disse vilkår. Nogle gange har vi god grund til at tro, at en dato er falsk, for eksempel på grund af:

- en rapport;
- noget, du har skrevet eller lagt op;
- noget, du har fortalt os.

Så kan vi bede dig om et aldersbevis, og et menneske på vores team kontrollerer det. Mens vi kontrollerer, kan du kun læse. Vi lukker kontoen, hvis datoen var falsk, eller hvis du ikke sender et aldersbevis inden for 14 dage. Så gælder reglerne om lukning i afsnit 15. Hvis du sender et bevis senere, og det viser, at datoen var sand, åbner vi kontoen igen.

Er du forælder eller værge? Hvis du tror, at dit barn er blevet medlem med en falsk fødselsdato, så skriv til os, og vi gør noget ved det.

Alderskontrollen i Storbritannien, Australien og Brasilien. Loven i disse lande kræver, at platforme kontrollerer alderen ordentligt. Så hvis du bliver medlem derfra, kontrollerer Didit din alder, når du opretter kontoen. Du tager en hurtig selfie på Didits side. Didit skønner din alder ud fra den.

Vi gemmer kun resultatet (for eksempel »18 år eller derover«), hvordan kontrollen blev lavet og hvornår. Vi får aldrig billedet. Indtil en kontrol er bestået, kan du kun læse.

Nogle gange passer skønnet ikke med den fødselsdato, du har angivet. Vi lukker aldrig en konto alene på grund af skønnet. Vi åbner en supportsag og beder dig om et aldersbevis. Send hele dokumentet, ikke en tildækket eller beskåret kopi. Et menneske på vores team kontrollerer det. Privatlivspolitikken forklarer det under »Aldersbevis«.

Vi sletter kontoen, hvis ingen kontrol er bestået inden for 14 dage, og du ikke har sendt et aldersbevis. Hvis du har skrevet noget på {{productName}}, sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail. Vi kan indføre kontrollen i flere lande, når deres lov kræver det. Vi fortæller det til medlemmerne der først.

De 14 dage til alderskontrollen begynder, når du bliver medlem. De begynder forfra, hvis du flytter til et land, hvor loven kræver kontrollen, eller når vi beder dig om et aldersbevis. Hvis en forælder eller værge sender beviset, venter vi, til deres link udløber.

Hvis du er for ung til selv at give samtykke i dit land. I hvert land findes der en alder, og er du yngre end den, skal en forælder eller værge også sige ja. Den er 16 i Rumænien, 13 i Storbritannien og 14 i Québec. Den er 16 i alle lande, der ikke står i vores tabel.

Du giver os din forælders eller værges e-mailadresse, og vi sender dem et link. Indtil de siger ja, kan du kun læse. Hvis de siger nej eller ikke svarer inden for 14 dage, sletter vi kontoen og dens data, og vi fortæller dig det. Hvis de ikke svarer, og du har skrevet noget på {{productName}}, sender vi dig en e-mail først og venter mindst 7 dage efter den e-mail. Din forælder eller værge accepterer disse vilkår sammen med dig.

Medlemmer, der kom til før 12. december 2026. Næste gang du logger ind, beder vi om din fulde fødselsdato. Vi beder dig også bekræfte din e-mailadresse, hvis du ikke har gjort det. Indtil begge dele er gjort, kan du læse, men du kan ikke publicere, kommentere eller sende beskeder.

Log ind med Google, Microsoft eller Discord. Disse tjenester fortæller os ikke, hvor gammel du er, så fødselsdatoen og, hvor den gælder, alderskontrollen gælder stadig.

Lærere. Voksne kan få et Lærermærke, når deres skole har underskrevet en aftale med os. Vores medarbejdere kontrollerer, at de underviser der, og sletter alle beviser, som de sender. Reglen gælder for nye mærker. Mærket giver dig mulighed for at oprette klasserum. Det er ikke en baggrundskontrol.

## 3. Din konto

**Kort fortalt**

- Én person, én konto. Hold din adgangskode for dig selv.
- Fortæl os det med det samme, hvis en anden kommer ind.
- Medarbejderkonti er adskilt og kan ikke bruges som medlemskonti.

**Hele teksten**

Din konto er kun til dig. Du må ikke dele den, sælge den eller lade andre bruge den. Brug en e-mailadresse, du har adgang til, for vi bruger den til at holde din konto sikker. Hvis du mister adgangen til den adresse, kan vi måske ikke give dig kontoen tilbage.

Pas på din adgangskode, og brug en anden end på dine andre konti. Hvis du tror, at en anden er kommet ind, så skift adgangskode, log ud overalt under Indstillinger, og fortæl os det. Vi gør dig ikke ansvarlig for det, nogen gjorde, efter du fortalte os, at de var kommet ind.

Du vælger et brugernavn, og du kan tilføje et pseudonym. Begge skal følge Retningslinjer for fællesskabet og må ikke give indtryk af, at du er en anden, heller ikke en af vores medarbejdere. Brugernavne, der ender på _{{productName}}, tilhører vores medarbejdere. Du kan ændre dit pseudonym én gang hver 30. dag.

Du må have én konto. Hvis vi har lukket en af dine konti, fordi reglerne blev brudt, må du ikke åbne en ny, så længe udelukkelsen varer, medmindre vi siger ja skriftligt. Afsnit 15 siger, hvor længe en udelukkelse varer.

## 4. Det, du skriver, er stadig dit

**Kort fortalt**

- Du beholder alle rettigheder til det, du skriver.
- Du giver os en snæver, gratis tilladelse til at gemme det og vise det til de læsere, dine indstillinger tillader. Den ophører, når du sletter værket.
- Vi sælger eller bearbejder aldrig dit værk. Vi bruger det aldrig til at træne AI, og vi lader aldrig andre gøre det.

**Hele teksten**

Du ejer det, du skriver. Du beholder ophavsretten til dine fortællinger, digte, skuespil, essays, kommentarer, indlæg og billeder. Du beholder også dine rettigheder som ophavsmand. Du vælger det navn, dit værk bærer, og dit værk forbliver helt.

Den tilladelse, du giver os. Når du gemmer eller publicerer noget på {{productName}}, giver du os en licens på disse vilkår:

- Hvad den dækker. Vi må gemme dit værk og vise det til de læsere, dine indstillinger tillader. Vi må vise det på {{productName}}s websted og, når de findes, i {{productName}}s apps. Vi må kun kopiere det, i det omfang driften af {{productName}} kræver det. Det vil sige vores database, vores sikkerhedskopier og kortvarige cacher (midlertidige kopier, der får sider til at åbne hurtigere).
- De tekniske versioner, det kræver. Vi må ændre størrelsen på billeder og tilpasse tekst til forskellige skærme. Vi må vise din fortællings kort (omslag, titel, bagsidetekst og pseudonym) på hylder, i lister og i forhåndsvisninger af links. Vi må lade søgemaskiner se det, dine indstillinger og din alder tillader. Vi må lægge dit værk i de eksportfiler, du beder om.
- Hvad den aldrig dækker. Vi må ikke sælge dit værk, trykke det eller lave en e-bog af det. Vi må ikke oversætte, bearbejde eller redigere det. Der er én undtagelse. Hvis dit værk bliver rapporteret, og vores moderatorer ikke kan læse sproget, må vi lade en maskine oversætte det for dem, kun så de kan træffe afgørelse om rapporten. Vi må ikke bruge det i reklamer uden for {{productName}}. Vi må ikke give det til nogen, så de kan bruge det til deres egne formål. Vi må ikke bruge det, eller lade nogen bruge det, til at træne eller forbedre AI. Hvis vi nogensinde ønsker noget af dette, spørger vi dig først, særskilt og skriftligt.
- Ikke eksklusiv, verdensomspændende og gratis. Ikke eksklusiv betyder, at du kan udgive dit værk alle andre steder. Verdensomspændende betyder, at læsere kan se det overalt, hvor {{productName}} er åben. Gratis betyder, at ingen af os betaler den anden for licensen.
- Virksomheder, der hjælper os. Nogle virksomheder hoster og driver {{productName}} for os, og privatlivspolitikken viser en liste over dem. De må kun behandle dit værk for at udføre det arbejde for os.
- Hvor længe den varer. Den ophører, når du sletter værket, eller når værket bliver slettet sammen med din konto. Kopier kan blive i cacher i op til 7 dage og i sikkerhedskopier i op til 30 dage. Vi beholder kun en kopi længere i tre tilfælde. Loven kræver det. Vi har brug for den til en åben rapport, en retssag eller et påbud fra en myndighed. Eller det er kopien af en rapporteret tekst (afsnit 8). I de to første tilfælde beholder vi den kun, så længe det varer. Privatlivspolitikken siger, hvor længe vi beholder kopien af en rapporteret tekst.
- Hvem der har den: den ansvarlige, der er nævnt på siden Kontakt. Hvis et selskab senere overtager {{productName}}, går licensen over til selskabet på de samme vilkår.

AI og scraping. Vi tager forbehold for rettighederne til medlemmernes tekster over for tekst- og datamining. Tekst- og datamining betyder at bruge software til at analysere store mængder tekst. Vi angiver det i den maskinlæsbare form, som EU-retten anerkender, så software også kan læse det.

Teksten i medlemmernes fortællinger (deres kapitler) er lukket for alle AI-crawlere, vi kender. Den bliver aldrig brugt til at træne AI. Alle virksomheder, der behandler dit værk for os, er ved kontrakt forpligtet til ikke at bruge det til at træne AI.

Søgemaskiner og AI-værktøjer kan åbne en fortællings forside og voksne medlemmers profiler, så folk kan finde dem. Forsiden viser titlen, skribentens pseudonym, bagsideteksten og emneordene. Søgemaskiner og AI-søgeværktøjer kan også læse teksten i de fleste klassikere, der er fri af ophavsret.

Forumindlæg. Når du sletter din konto, bliver dine forumindlæg stående, så samtalerne stadig giver mening, vist under »Slettet konto«. Licensen til de indlæg varer, så længe de bliver stående. Slet et indlæg, før du går, hvis du vil have det væk, eller bed os fjerne dine personoplysninger fra det.

Din kopi. Du kan når som helst downloade dine fortællinger som Word-filer under Indstillinger. Behold din egen kopi af alt, der betyder noget for dig.

Beskyttelse mod kopiering. Vi slår højreklik og kopiering fra på kapiteltekst. Det gør det sværere at kopiere, men det kan ikke forhindre det: Skærmbilleder virker stadig.

## 5. Det, du lægger op

**Kort fortalt**

- Læg kun det op, du selv har skrevet eller må dele.
- Sæt en ærlig aldersgrænse på hver fortælling: For alle, Unge voksne eller Voksne.
- Mærk fanfiktion, parodi og hjælp fra AI.
- En aldersgrænse gør aldrig forbudt indhold tilladt.

**Hele teksten**

Du er ansvarlig for alt, hvad du publicerer, skriver, kommenterer, uploader eller sender.

Dit eget værk. Læg kun værker op, som du selv har skrevet, eller som du har ret til at dele. Værker, der er fri af ophavsret, er i orden, hvis du siger det. Korte citater er i orden i anmeldelser, kritik, kommentarer eller parodi, hvis du nævner ophavsmanden og kilden. At kopiere en andens tekst og udgive den for din egen er plagiat, og det fjerner vi.

Fanfiktion. Du kan lægge fanfiktion, parodi og andre værker op, der bygger på en andens verden, hvis du følger disse regler:

- det er din egen tekst;
- den bliver ikke solgt;
- den kopierer ikke lange passager fra originalen;
- du mærker den, når du publicerer.

Hvis en rettighedshaver fortæller os, at et fanværk krænker deres rettigheder, følger vi afsnit 7.

Virkelige personer. Du må skrive fiktion om virkelige offentlige personer, hvis du tydeligt mærker det som fiktion. Du må ikke:

- skrive seksuelt indhold om nogen virkelig person;
- lægge virkelige menneskers private oplysninger i en fortælling;
- bruge fiktion til at chikanere, true eller håne en privatperson.

Aldersgrænser. Sæt aldersgrænsen For alle, Unge voksne eller Voksne på hver fortælling ud fra dens stærkeste del. Et »i« ved siden af hver aldersgrænse siger, hvem den er til, og det gør Retningslinjer for fællesskabet også. Læsere, der er yngre end en aldersgrænse, kan ikke finde eller åbne fortællingen, og skribenter, der er yngre end en aldersgrænse, kan ikke publicere med den. Så kun medlemmer på 18 år og derover kan læse eller publicere fortællinger med aldersgrænsen Voksne. Hvis vi mener, at en aldersgrænse er for lav, hæver vi den og fortæller dig hvorfor. Vi sænker aldrig en aldersgrænse, du har valgt. En aldersgrænse tillader aldrig noget, som Retningslinjer for fællesskabet forbyder.

At skrive med AI. Når du publicerer, vælger du »Ingen AI«, »AI til idéer eller disposition« eller »Delvist skrevet af AI«. Nogle gange rapporterer flere læsere, at AI har skrevet en fortælling, og at skribenten ikke har sagt det. Hvis vores moderatorer bekræfter det, får fortællingen mærket »Skrevet af AI, ikke oplyst«, og du får en advarsel. Vi bruger aldrig tal fra AI-detektorer til at afgøre det, for de tager ofte fejl.

Billeder. Du kan uploade ethvert billede, der ikke viser en virkelig person og aldrig viser nøgenhed eller noget seksuelt. Det gælder også fortællinger med aldersgrænsen Voksne. Vi kan kontrollere billeder, når de bliver uploadet, og et menneske ser på hvert billede, der bliver rapporteret. Hvis et billede viser nogen under 18 på en seksuel måde, fjerner vi det med det samme og lukker kontoen. Vi anmelder det også, hvor loven kræver det.

## 6. Det må ingen gøre på {{productName}}

**Kort fortalt**

- Bryd ikke loven, Retningslinjer for fællesskabet eller andres rettigheder.
- Ingen bots, scraping, falske konti, falske læsninger eller omgåelse af vores grænser.
- Ingen falske rapporter.

**Hele teksten**

Uanset om du har en konto eller ej, må du ikke:

- publicere eller sende noget ulovligt eller noget, som Retningslinjer for fællesskabet forbyder;
- give dig ud for at være en anden, heller ikke en af vores medarbejdere;
- sende spam, kædebeskeder eller følge folk i store mængder, eller reklamere uden for de steder, hvor vi tillader det;
- puste læsninger, likes, følgere eller niveauer op med bots, ekstra konti eller bytteaftaler;
- kopiere, scrape, crawle eller downloade indhold fra {{productName}} automatisk (søgemaskiner må crawle det, vores indstillinger tillader);
- bruge indhold fra {{productName}} til at bygge et datasæt eller træne AI;
- omgå vores aldersregler, sikkerhedsfunktioner, blokeringer, grænser for antal eller en midlertidig lukning;
- åbne en ny konto, så længe du er udelukket;
- ødelægge, overbelaste, afsøge eller angribe {{productName}};
- forsøge at få adgang til data, du ikke har lov til at se;
- sende rapporter, du ved er falske, eller rapportere det samme igen og igen for at chikanere nogen.

Hvis du sender falske eller gentagne rapporter, kan vi holde op med at behandle dine rapporter i en periode. Vi fortæller dig hvorfor. Hvis du finder et sikkerhedsproblem, så fortæl os det på kontaktadressen.

## 7. Henvendelser om ophavsret og plagiat

**Kort fortalt**

- Hvis nogen har lagt dit værk op uden tilladelse, så fortæl os det via rapportformularen.
- Skribenten kan svare. Vi afgør sagen ud fra fakta og fortæller det til jer begge.
- Tre bekræftede brud på ophavsretten lukker en konto.

**Hele teksten**

Hvis du mener, at noget på {{productName}} krænker din ophavsret eller en anden rettighed, så brug rapportformularen. Vælg »Kopieret fra et udgivet værk«, hvis teksten kommer fra en bog eller en artikel. Vælg »Ophavsret« ved enhver anden kopi af dit værk og »Andet« ved enhver anden rettighed. Fortæl os:

- hvem du er;
- hvilket værk der er dit;
- hvor kopien er på {{productName}};
- hvorfor du mener, at den krænker dine rettigheder.

Vi kan bede om bevis.

Vi fortæller skribenten, hvad der er rapporteret, og skribenten kan svare. Hvis henvendelsen er klar og velbegrundet, fjerner eller skjuler vi kopien. Vi sender skribenten en begrundelse, som er en besked, der siger, hvad vi gjorde og hvorfor (afsnit 8). Hvis skribenten viser, at henvendelsen var forkert, lægger vi værket tilbage og fortæller det til jer begge.

Hvert bekræftet brud på ophavsretten er en anmærkning. En anmærkning varer 12 måneder. En konto med tre gældende anmærkninger bliver lukket. Ét alvorligt tilfælde, for eksempel upload af en hel udgivet bog, kan lukke en konto med det samme. En anmærkning bliver fjernet, hvis en indsigelse eller en klage får medhold.

## 8. Sådan fungerer moderering

**Kort fortalt**

- Et menneske læser hver rapport. De mest alvorlige kommer først.
- Ethvert brud kan lukke en konto med det samme. Et brud på loven eller sikkerhedsreglerne gør det altid.
- Ved Retningslinjer for fællesskabet giver vi som regel en advarsel først. Efter tre anmærkninger lukker det næste brud kontoen.
- Vi redigerer aldrig dine ord, og du får altid at vide hvorfor.

**Hele teksten**

Vores eget team modererer {{productName}} på rumænsk og engelsk. Vi bruger ikke eksterne modereringsfirmaer. Vi scanner ikke dine tekster automatisk. Vi handler på rapporter. Når nogen rapporterer noget, eller når vi åbner en sag om det på en anden måde, gemmer vi en kopi af teksten, som den var i det øjeblik, så en senere ændring ikke skjuler den. Kun de medarbejdere, der må åbne sagen, kan se kopien. Hvis vores moderatorer ikke kan læse sproget i en rapport, må vi lade en maskine oversætte den for dem. Det er altid et menneske, der træffer afgørelsen. Alle kan rapportere en fortælling, et kapitel, en kommentar, en profil, et rum, en tråd, et indlæg, et billede eller en besked, med eller uden en konto. Vi behandler først alt, der kan bringe et barn i fare.

Det kan vi gøre. Hvis noget bryder loven, disse vilkår eller Retningslinjer for fællesskabet, kan vi:

- skjule en fortælling, et kapitel eller et indlæg eller begrænse, hvem der kan se det;
- ændre dets indstillinger: hvor det kan læses, om kommentarer er slået til, aldersgrænsen (kun hæve den) og mærkningen;
- rette dets detaljer: kategori, emneord eller sprog;
- fjerne en ulovlig del eller en persons personoplysninger. Vi skærer netop den passage ud og efterlader en synlig markering, »[Fjernet af moderatorerne]«;
- skjule et omslag (så vises et automatisk omslag i stedet) eller skjule en titel på offentlige sider, indtil du ændrer den;
- tilføje en bemærkning til en fortælling, vi har bekræftet er kopieret, eller fjerne den;
- give dig en advarsel, begrænse, hvad du kan gøre i en periode, lukke din konto midlertidigt eller helt.

Sådan vælger vi. Et brud på disse vilkår eller Retningslinjer for fællesskabet kan få din konto lukket med det samme, uden en advarsel først. Hvad vi som regel gør, afhænger af, hvilken slags regel du har brudt.

Lukket med det samme. Nogle regler holder {{productName}} lovligt og sikkert. Hvis du bryder loven eller en af de regler, lukker vi kontoen med det samme, uden advarsel. Det gælder:

- skade på et barn eller grooming;
- terrorindhold;
- reelle trusler om vold;
- deling af nogens intime billeder;
- at angive en falsk fødselsdato;
- at skjule, hvor du er, når du bliver medlem, for eksempel med en VPN;
- at omgå en alderskontrol, en forælders eller værges samtykke eller en udelukkelse;
- at bruge en andens konto eller identitet;
- at købe eller sælge konti.

Hvis vi først skal undersøge noget, for eksempel en oversættelse, lukker vi kontoen midlertidigt, indtil vi har undersøgt det.

Vi kan også fortælle det til politiet.

Advarsler først. Retningslinjer for fællesskabet handler om, hvordan vi behandler hinanden, aldersgrænser og mærkning, spam og fair spil. Hvis du bryder en af dem, prøver vi først at forstå, hvad der skete. Vi går som regel trin for trin. Hvert trin er en anmærkning, og en anmærkning bliver på kontoen i 12 måneder:

1. Første anmærkning: en advarsel, og vi forklarer, hvad du skal ændre.
1. Anden anmærkning: en advarsel og en begrænsning i 7 dage, for eksempel ingen kommentarer eller beskeder.
1. Tredje anmærkning: en advarsel og en midlertidig lukning i 30 dage.
1. Efter tre anmærkninger lukker det næste brud kontoen.

Et alvorligt brud kan springe trin over.

Det gør vi aldrig. Vores medarbejdere redigerer aldrig dine ord, heller ikke hvis du beder om det. Vi skriver aldrig en ny titel for dig.

Du hører altid fra os. Vi registrerer hvert trin. Vi kan omgøre alle trin undtagen ét: Når vi sletter et billede, der viser seksuelt misbrug af børn, er det væk for altid. Hvis vi fjerner eller begrænser noget eller begrænser din konto, får du en begrundelse. Den fortæller dig:

- hvad vi har gjort;
- fakta i sagen;
- om et automatisk værktøj var involveret;
- hvilken regel eller lov vi har bygget på;
- hvordan du kan anfægte afgørelsen.

Vi kan kun vente med at fortælle dig det, hvor loven kræver det, for eksempel under en politiefterforskning.

Private beskeder er ikke end-to-end-krypterede, og det betyder, at vi teknisk set kan læse dem. Det har vi brug for, så vi kan undersøge rapporterede beskeder. Medarbejdere læser kun en privat besked, når den er en del af en rapport, eller loven kræver det.

Rum. Ejere af rum og de moderatorer, de vælger, passer deres eget rum, og lærere modererer deres klasserum. Vores moderatorer kan gribe ind i alle rum, og deres afgørelse går forud.

Myndigheder. Vi efterkommer et påbud om at fjerne terrorindhold inden for én time. Hvis vi får at vide, at nogens liv eller sikkerhed er i fare, kan vi fortælle det til politiet eller alarmberedskabet.

## 9. Klager

**Kort fortalt**

- Du kan bede os se på sagen igen inden for seks måneder.
- Hvis du stadig er uenig, kan du gå til et certificeret udenretsligt organ eller til en domstol.

**Hele teksten**

Du kan klage over enhver afgørelse om dit indhold eller din konto. Alle, der har rapporteret noget, kan også klage over vores afgørelse om deres rapport. Du har seks måneder. Brug linket i vores besked eller Indstillinger. Hvor det er muligt, ser en moderator, der ikke traf den første afgørelse, på sagen. Vi fortæller dig resultatet og hvorfor. Hvis vi tog fejl, omgør vi trinnet.

Hvis du er i EU, kan du også indbringe tvisten for et udenretsligt tvistbilæggelsesorgan, der er certificeret efter forordningen om digitale tjenester. Vi deltager i god tro. Du kan når som helst gå til en domstol.

## 10. Sådan rangerer og anbefaler vi

**Kort fortalt**

- Hylderne bruger alles læsninger, likes, kommentarer, delinger og færdiglæste kapitler.
- Én hylde, »Fordi du har læst«, bruger de fortællinger, du har læst færdig. Du kan slå den fra.
- Sponsorer kan aldrig flytte en fortælling op på en liste.

**Hele teksten**

Siden Læs blander hylder som Populært, Nyt, Afsluttede og Nye og på vej frem, så læserne finder nye skribenter og ikke kun de populære. En fortællings plads på Populært kommer af læsninger, likes, kommentarer, delinger og hvor mange læsere der læser dens kapitler færdig. Det, der er sket for nylig, tæller mere. Vi bruger aldrig private nedstemmer. Vores team vælger Ugens udvalgte.

Kun én hylde bygger på det, du læser. »Fordi du har læst« foreslår fortællinger ud fra dem, du har læst færdig. Den er slået til fra starten for voksne og slået fra for alle under 18. Du kan slå den fra eller til under Indstillinger › Privatliv. »Fortællinger, der ligner« bruger kun samlede tal uden navne for, hvad mange læsere har læst færdig. De kategorier og emneord, du vælger, afgør, hvilke hylder du ser først, og du kan ændre dem under Indstillinger. Du ser kun fortællinger med en aldersgrænse, der passer til din alder. Siden »Sådan fungerer rækkefølgen« viser hvert signal i almindelige ord.

## 11. Annoncer og sponsorer

**Kort fortalt**

- Der er ingen annoncer på {{productName}} i dag.
- Hvis vi indfører dem, mærker vi dem og tilpasser dem aldrig til den enkelte. De bliver aldrig vist inde i en fortælling. Vi opdaterer disse vilkår først.

**Hele teksten**

Der er ingen annoncer eller sponsoreret indhold på {{productName}} i dag. Hvis vi indfører annoncer:

- mærker vi dem »Annonce«;
- vælger vi dem kun ud fra siden på skærmen, aldrig ud fra noget om dig;
- viser vi dem aldrig inde i en fortællings tekst eller i klasserum;
- viser vi dem aldrig på sider om tilmelding, sikkerhed, jura og hjælp;
- opdaterer vi disse vilkår og fortæller dig det, før de begynder.

Sponsorer får aldrig noget at sige om, hvad vi publicerer, rangerer eller fjerner.

## 12. Abonnementer og gratis Pro

**Kort fortalt**

- {{productName}} er gratis. Pro er gratis for tidlige medlemmer i en periode.
- Gratis Pro bliver aldrig til et betalt abonnement af sig selv.
- Vi tager ikke imod betaling endnu.

**Hele teksten**

Hvor længe du får Pro gratis, afhænger af, hvordan du blev medlem:

- hvis du blev medlem via et invitationslink, 24 måneder;
- hvis du bliver medlem senest 31. januar 2027 (rumænsk tid), 12 måneder;
- hvis begge dele gælder, den længste af dem.

Disse måneder begynder den dag, abonnementerne åbner. Det er den første dag, hvor nogen kan købe et betalt abonnement på {{productName}}. Vi har ikke fastsat den dag endnu, og vi fortæller dig det, når vi gør det. Hvis du bliver medlem via et invitationslink efter den dag, begynder månederne den dag, du bliver medlem. Den samme regel gælder, hvis du blev medlem før denne version af vilkårene.

Gratis Pro koster intet, og vi beder aldrig om dit kort. Det bliver aldrig til et betalt abonnement af sig selv. Når det slutter, går din konto tilbage til gratisabonnementet, medmindre du selv vælger et betalt abonnement. Vi viser på {{productName}}, hvad Pro indeholder. Vi fortæller dig det mindst 30 dage, før din gratis Pro slutter.

Vi tager ikke imod betaling i dag. Indtil vi gør det, får alle medlemmer alle Premium-funktioner gratis. Premium betyder det, som {{productName}} beskriver som Premium på det tidspunkt. Før vi tager imod betaling, tilføjer vi vilkårene for betalte abonnementer og fortæller dig det først. De vil omfatte din ret til at fortryde inden for 14 dage, hvor loven giver den.

## 13. Andre tjenester og links

Links i fortællinger og indlæg fører til websteder, vi ikke styrer.

## 14. Når disse vilkår ændres

**Kort fortalt**

- Vi giver mindst 30 dages varsel om en vigtig ændring, og du accepterer den, før du publicerer igen.
- En ændring gælder aldrig for fortiden.

**Hele teksten**

Vi ændrer kun disse vilkår, når der er en god grund:

- en ændring i loven eller et påbud fra en myndighed;
- en ny eller fjernet funktion;
- en ændring i, hvordan vi driver {{productName}}, for eksempel hvis et selskab overtager;
- misbrug eller en sikkerhedsrisiko, vi er nødt til at gøre noget ved;
- for at gøre vilkårene klarere.

Ved en vigtig ændring fortæller vi dig på {{productName}} og på e-mail, hvad der er ændret og hvorfor. Vi giver dig mindst 30 dages varsel, medmindre loven eller en sikkerhedsrisiko kræver, at det sker før. Du kan blive ved med at læse, men du accepterer den nye version, før du publicerer igen. Hvis du ikke vil acceptere den, kan du downloade dine data og slette din konto.

En ændring gælder aldrig for noget, der skete før den. En rettet stavefejl eller en klarere formulering, der ikke ændrer nogen betydning, gælder, når vi offentliggør den.

Du kan læse disse vilkår på alle de sprog, {{productName}} tilbyder. Alle versioner er lige gyldige. Hvis de nogensinde afviger fra hinanden, gælder den, der er mest fordelagtig for dig. Hvis en kort version og hele teksten ser ud til at være uenige, gælder hele teksten, og vi retter den korte version.

## 15. At forlade {{productName}}, midlertidig lukning og lukning af kontoen

**Kort fortalt**

- Du kan når som helst slette din konto, og du har 14 dage til at fortryde.
- Vi kan lukke en konto midlertidigt eller helt, hvis den bryder reglerne (afsnit 8), og vi fortæller dig hvorfor.
- Konti, der ikke bliver brugt, bliver nedlagt efter 5 år.

**Hele teksten**

At forlade {{productName}}. Du kan når som helst slette din konto under Indstillinger. Vi slår den fra med det samme og sletter den for altid efter 14 dage. Du kan fortryde inden da. Sikkerhedskopier, der stadig indeholder den, bliver overskrevet inden for 30 dage derefter. Vi sletter dine fortællinger, kapitler og kommentarer sammen med kontoen. Dine forumindlæg bliver stående under »Slettet konto«. Download dine data og fortællinger først, hvis du vil have dem.

Midlertidig lukning. Mens din konto er midlertidigt lukket, kan du stadig logge ind, læse, klage og downloade dine data. Du kan ikke publicere, kommentere eller sende beskeder. Vi fortæller dig, hvor længe det varer.

Lukning af kontoen. Hvis vi lukker din konto, fordi du har brudt reglerne, forbliver den lukket. Du må ikke åbne en ny, så længe udelukkelsen varer. Vi blokerer den e-mailadresse, du brugte. Vi kan lukke enhver ny konto, som vi med rimelighed mener er din. Før vi lukker en konto, fortæller vi dig det og giver dig mulighed for at svare. Det gør vi ikke, hvis skaden er alvorlig, eller loven forhindrer os i det.

Hvor længe en udelukkelse varer. En udelukkelse varer 3 år. De 3 år begynder den dag, vi lukker kontoen. Hvis du klager, begynder de den dag, vi afgør klagen. Hvis vi lukkede kontoen på grund af et seksuelt billede af et barn, må du aldrig åbne en ny. Hvis vi kun lukkede den, fordi du ikke sendte et aldersbevis, varer udelukkelsen 12 måneder. Hvis du var under 18, da vi udelukkede dig, kan du bede os afslutte udelukkelsen før tid. Et menneske afgør det og fortæller dig hvorfor.

En kopi af dine data. Når vi lukker din konto, sender vi dig en e-mail med et link til en kopi af dine data, med dine fortællinger i. Du behøver ikke at bede om det. Af det, du har lavet, udelader vi kun det, der er ulovligt at dele. Vi fortæller dig, hvad vi har udeladt og hvorfor. Kopien indeholder heller ikke oplysninger om andre personer, vores interne noter eller visse data om sikkerhed og tryghed. De mangler i alle downloads af data. Hvis loven eller en politisag tvinger os til at vente, sender vi kopien senere. Hvis du aldrig har bekræftet din e-mailadresse, så skriv til os fra den adresse, og vi sender dig linket. Linket virker i op til 7 dage. Hvis det ikke længere virker, så bed os om et nyt.

Det sletter vi. Vi sletter fortællingerne og alt andet på den lukkede konto 12 måneder efter at udelukkelsen begyndte. Vi sender dig en e-mail 30 dage før. I to tilfælde sletter vi det før, nemlig 30 dage efter at vi har lukket kontoen. Enten har vi god grund til at tro, at du er under minimumsalderen for at blive medlem i dit land, eller også skal en forælder eller værge sige ja og har ikke gjort det. Vi sender dig kopien først. Du kan bede os slette det før. Så sender vi dig kopien først og sletter det inden for en måned efter din anmodning. Så længe en klage, en sag eller et påbud fra en myndighed er åben, venter vi med det, som den handler om. Når vi har slettet noget, kan vi ikke hente det tilbage, heller ikke hvis du får medhold i en klage. Privatlivspolitikken siger, hvad vi beholder.

Konti, ingen bruger. Hvis ingen logger ind på en konto i 5 år, nedlægger og sletter vi den. Vi sender de e-mails, der er beskrevet i privatlivspolitikken, først. Derefter opbevarer vi dens fortællinger, kapitler og Story Atlas (ikke billeder) i et privat arkiv i 5 år mere. Ingen læser arkivet. Hvis du vil have fortællingerne tilbage, så åbn en ny konto med den samme e-mailadresse, og bevis, at den gamle var din. Hvis du selv sletter din konto, arkiverer vi intet.

Hvis vi lukker {{productName}}, fortæller vi dig det mindst 60 dage før, så du kan downloade dine data og fortællinger.

Hvis et medlem dør. Et familiemedlem eller den, der behandler dødsboet, kan skrive til os. Vi nedlægger kontoen og fortæller dem, hvor loven tillader det, hvordan fortællingerne kan bevares.

Det gælder stadig efter ophøret. Afsnit 4 (for forumindlæg, der bliver stående), 7, 9, 16 og 17 gælder stadig, efter at aftalen er ophørt.

## 16. Vores ansvar

**Kort fortalt**

- Vi arbejder for at holde {{productName}} sikkert og kørende, men nogle gange kan noget gå i stykker.
- Vi er ansvarlige for den skade, vi forvolder, sådan som loven siger. Dine rettigheder som forbruger består.
- Nogle klassikere er historiske dokumenter, som vi ikke står bag. Du åbner dem frivilligt og svarer for, hvad du gør med dem.

**Hele teksten**

Vi arbejder for at holde {{productName}} sikkert, privat og kørende og for at følge disse vilkår. Vi kan ikke love, at det altid er tilgængeligt eller uden fejl. Vi kan ændre eller fjerne funktioner. Hvis vi fjerner en, du er afhængig af, fortæller vi dig det i god tid.

Loven giver forbrugere rettigheder, når der er mangler ved en digital tjeneste, og dem beholder du. Hvis {{productName}} ikke fungerer, som disse vilkår beskriver, retter vi det. Du har også de beføjelser, loven giver.

Vi er ansvarlige for forudsigelig skade, som vi forvolder ved at bryde disse vilkår eller loven. Intet i disse vilkår begrænser:

- vores ansvar for død eller personskade;
- vores ansvar for skade, der er forvoldt med vilje eller ved grov uagtsomhed;
- nogen rettighed, du har som forbruger, og som loven ikke lader os begrænse.

Vi er ikke ansvarlige for, hvad andre lægger op. Vi handler på rapporter, sådan som disse vilkår forklarer.

Historiske dokumenter i biblioteket. Nogle klassikere i biblioteket er historiske dokumenter, der udtrykker holdninger, vi tager afstand fra. Et eksempel er ekstremistiske politiske tekster fra det yderste højre eller det yderste venstre. Vi har dem kun, for at folk kan studere og forstå historien. At vi har dem, betyder ikke, at vi er enige med dem eller anbefaler dem.

- Aldersgrænsen Voksne: Disse værker har aldersgrænsen Voksne.
- Bekræftelse kræves: Du skal bekræfte en meddelelse, før du læser dem.
- Lovens grænser: De er skjult i lande, hvor loven forbyder dem.
- Dit ansvar: Det er dit valg at læse dem, og du er ansvarlig for, hvad du gør med det, du læser. Så vidt loven tillader det, er vi ikke ansvarlige for nogen læsers holdninger, valg eller handlinger. Vi beholder ethvert ansvar, som loven ikke lader os begrænse (se ovenfor).

## 17. Problemer, loven og domstole

**Kort fortalt**

- Fortæl os det først. Vi svarer på rumænsk eller engelsk.
- Svensk ret gælder, men du beholder forbrugerbeskyttelsen i det land, du bor i, og kan gå til domstolene der.

**Hele teksten**

Hvis noget går galt, så fortæl os det først via Kontakt os eller på kontaktadressen. Ved afgørelser om indhold eller konti skal du bruge klagemulighederne i afsnit 9.

Hvis du ikke er tilfreds med, hvordan vi har behandlet en klage, kan du gå til:

- Allmänna reklamationsnämnden (ARN, det svenske nævn for forbrugertvister) eller forbrugerorganet, hvor du bor;
- Konsumentverket (den svenske forbrugermyndighed) eller forbrugermyndigheden, hvor du bor, for eksempel ANPC i Rumænien;
- PTS (hedder Digitaliseringsmyndigheten fra 1. januar 2027), den svenske myndighed, der fører tilsyn med onlineplatforme, eller koordinatoren for digitale tjenester i dit eget EU-land, for eksempel ANCOM i Rumænien.

Disse vilkår er underlagt svensk ret. Uanset hvor du bor, i EU eller andre steder, beholder du beskyttelsen i dit lands ufravigelige forbrugerlove. Du kan gå til domstolene der. Vi beder aldrig forbrugere om at give afkald på retten til at gå til domstolene eller til at være med i et gruppesøgsmål.

Hvis en domstol finder en del af disse vilkår ugyldig, gælder resten stadig. Hvis vi ikke håndhæver et vilkår med det samme, kan vi stadig håndhæve det senere.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'de', $legal_text$Nutzungsbedingungen$legal_text$,
  $legal_text$## Kurz gesagt

- Das ist der Vertrag zwischen dir und {{operatorName}}, dem Gründer, der {{productName}} betreibt.
- Gib dein richtiges Geburtsdatum an, wenn du Mitglied wirst. Stellt sich heraus, dass es falsch ist, schließen wir das Konto.
- Was du schreibst, bleibt deins. Du gibst uns eine eng begrenzte, kostenlose Erlaubnis, es zu zeigen, und sie endet, wenn du es löschst. Wir trainieren damit nie eine KI.
- Gib deinen Geschichten eine ehrliche Altersfreigabe und halte dich an die Community-Richtlinien.
- Ein Mensch liest jede Meldung. Wir können Inhalte ausblenden oder einschränken oder einen rechtswidrigen Teil entfernen, aber wir ändern nie deine Worte, und wir sagen dir immer, warum.
- Du kannst gegen jede Entscheidung Beschwerde einlegen, und du behältst alle Rechte, die dir das Gesetz als Verbraucherin oder Verbraucher gibt.

## Woran wir glauben

Wer etwas schreibt, dem gehört es. Auf {{productName}} können alle schreiben, gelesen werden und über Geschichten reden. Niemand muss dafür sein Werk hergeben, sich verfolgen lassen oder sich unsicher fühlen. Diese Bedingungen sagen, was wir tun, was wir nie tun und worum wir dich bitten.

## 1. Dieser Vertrag

**Kurz gesagt**

- Diese Bedingungen, die Datenschutzerklärung und die Community-Richtlinien sind ein einziger Vertrag.
- Du nimmst sie an, wenn du ein Konto erstellst. Wer nur zu Besuch ist und liest, nimmt die Teile über die Nutzung der Website an.

**Vollständiger Text**

Diese Bedingungen sind der Vertrag zwischen dir und {{operatorName}} („wir“, „uns“), der {{productName}} als Privatperson betreibt. Wenn später ein Unternehmen {{productName}} übernimmt, sagen wir es dir vorher. Der Vertrag geht dann zu denselben Bedingungen auf das Unternehmen über. Unsere Kontaktdaten stehen auf der Seite Kontakt.

Die Datenschutzerklärung und die Community-Richtlinien sind Teil dieses Vertrags. Manche Funktionen haben eigene Regeln, zum Beispiel ein Wettbewerb oder ein Klassenraum. Wir zeigen dir diese Regeln, bevor du die Funktion nutzt. Sie ergänzen diese Bedingungen. Sie nehmen dir nie ein Recht, das dir diese Bedingungen geben.

Wenn du {{productName}} ohne Konto liest, gelten die Abschnitte 6, 7, 8 und 16 auch für dich.

## 2. Wer Mitglied werden kann

**Kurz gesagt**

- Das Mindestalter hängt von dem Land ab, in dem du lebst. Die Liste „Altersgrenzen nach Land“ unter diesen Bedingungen zeigt es.
- Wir fragen nach deinem vollständigen Geburtsdatum. Es muss stimmen. Niemand sonst auf {{productName}} sieht es.
- Im Vereinigten Königreich, in Australien und Brasilien prüft außerdem Didit dein Alter, wenn du Mitglied wirst. Wir behalten nur das Ergebnis.
- Stellt sich heraus, dass dein Geburtsdatum falsch ist, schließen wir das Konto.
- Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst (16 in Rumänien), muss auch ein Elternteil oder eine sorgeberechtigte Person Ja sagen.

**Vollständiger Text**

Alter. Das Mindestalter hängt von dem Land ab, in dem du lebst. „Altersgrenzen nach Land“, unter diesen Bedingungen, führt jede Regel auf, die wir anwenden. Wenn du unter dem Mindestalter bist, kannst du dich nicht registrieren, und wir speichern nichts von dem, was du eingegeben hast. Du kannst es noch einmal versuchen, sobald du alt genug bist.

Dein Land. Wir fragen nicht, in welchem Land du lebst. Wir lesen es aus deiner Verbindung ab, wenn du dein Konto erstellst. Dann wenden wir die Regeln dieses Landes auf dein Konto an. Wenn du umziehst oder wir dein Land falsch erkannt haben, sag es uns über Kontakt.

Verbirg nicht, wo du bist, wenn du dein Konto erstellst, zum Beispiel mit einem VPN. Wenn du es doch tust, wenden wir vielleicht die Regeln des falschen Landes an. Dafür bist du verantwortlich, nicht wir. Du musst dich trotzdem an die Altersregeln des Landes halten, in dem du lebst. Wir können dein Konto schließen, wenn wir feststellen, dass du verborgen hast, wo du warst, mit einem VPN oder auf andere Weise.

Außerhalb des Vereinigten Königreichs, Australien und Brasilien kennen wir dein Alter durch dein Geburtsdatum. Der Schutz für Mitglieder unter 18 in diesen Bedingungen und in den Community-Richtlinien richtet sich nach dem Datum, das du angibst.

Dein Geburtsdatum. Wenn du Mitglied wirst, fragen wir nach deinem vollständigen Geburtsdatum. Wir nutzen es, um die Altersregeln am richtigen Tag anzuwenden. Diese Regeln entscheiden:

- welche Geschichten du sehen kannst;
- wann der Schutz für Mitglieder unter 18 gilt;
- ob ein Elternteil oder eine sorgeberechtigte Person zustimmen muss, wo dein Land das verlangt.

Niemand sonst auf {{productName}} kann dein Geburtsdatum, dein Alter oder das Ergebnis einer Prüfung sehen. Du kannst dein Geburtsdatum nicht selbst ändern. Wenn du dich vertan hast, schreib uns. Wir korrigieren es, sobald wir überzeugt sind, dass das neue Datum stimmt.

Dein Geburtsdatum muss stimmen. Ein falsches Geburtsdatum verstößt gegen diese Bedingungen. Manchmal haben wir gute Gründe anzunehmen, dass ein Datum falsch ist, zum Beispiel wegen:

- einer Meldung;
- etwas, das du gepostet hast;
- etwas, das du uns gesagt hast.

Dann können wir dich um einen Altersnachweis bitten, und ein Mensch aus unserem Team prüft ihn. Während wir prüfen, kannst du nur lesen. Wir schließen das Konto, wenn das Datum falsch war oder wenn du nicht innerhalb von 14 Tagen einen Altersnachweis sendest. Dann gelten die Regeln zur Schließung in Abschnitt 15. Wenn du später einen Nachweis sendest und er zeigt, dass das Datum stimmte, öffnen wir das Konto wieder.

Bist du ein Elternteil oder eine sorgeberechtigte Person? Wenn du glaubst, dass dein Kind mit einem falschen Geburtsdatum Mitglied geworden ist, schreib uns, und wir kümmern uns darum.

Die Altersprüfung im Vereinigten Königreich, Australien und Brasilien. Das Gesetz in diesen Ländern verlangt von Plattformen, das Alter richtig zu prüfen. Wenn du also von dort aus Mitglied wirst, prüft Didit dein Alter bei der Registrierung. Du machst auf der Seite von Didit ein kurzes Selfie. Didit schätzt daraus dein Alter.

Wir behalten nur das Ergebnis (zum Beispiel „18 oder älter“), wie die Prüfung gemacht wurde und wann. Das Foto bekommen wir nie. Bis eine Prüfung bestanden ist, kannst du nur lesen.

Manchmal passt die Schätzung nicht zu dem Geburtsdatum, das du angegeben hast. Wir schließen nie ein Konto allein wegen der Schätzung. Wir öffnen eine Supportanfrage und bitten dich um einen Altersnachweis. Sende das ganze Dokument, keine abgedeckte oder zugeschnittene Kopie. Ein Mensch aus unserem Team prüft es. Die Datenschutzerklärung erklärt das unter „Altersnachweis“.

Wir löschen das Konto, wenn innerhalb von 14 Tagen keine Prüfung bestanden wird und du keinen Altersnachweis gesendet hast. Wenn du auf {{productName}} etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. Wir können die Prüfung in weiteren Ländern einführen, wenn deren Gesetz sie verlangt. Den Mitgliedern dort sagen wir es vorher.

Die 14 Tage für die Altersprüfung beginnen, wenn du Mitglied wirst. Sie beginnen neu, wenn du in ein Land ziehst, dessen Gesetz die Prüfung verlangt, oder wenn wir dich um einen Altersnachweis bitten. Wenn ein Elternteil oder eine sorgeberechtigte Person den Nachweis sendet, warten wir, bis der Link für diese Person abläuft.

Wenn du jünger bist als das Alter, ab dem du in deinem Land selbst einwilligen kannst. In jedem Land gibt es ein Alter, unter dem auch ein Elternteil oder eine sorgeberechtigte Person Ja sagen muss. Es liegt bei 16 in Rumänien, 13 im Vereinigten Königreich und 14 in Quebec. In jedem Land, das nicht in unserer Tabelle steht, liegt es bei 16.

Du gibst uns die E-Mail-Adresse deines Elternteils oder der sorgeberechtigten Person, und wir senden dieser Person einen Link. Bis sie zustimmt, kannst du nur lesen. Wenn sie Nein sagt oder nicht innerhalb von 14 Tagen antwortet, löschen wir das Konto und seine Daten und sagen es dir. Wenn sie nicht antwortet und du auf {{productName}} etwas geschrieben hast, senden wir dir zuerst eine E-Mail und warten danach mindestens 7 Tage. Dein Elternteil oder die sorgeberechtigte Person stimmt diesen Bedingungen gemeinsam mit dir zu.

Wer vor dem 12. Dezember 2026 Mitglied geworden ist. Wenn du dich das nächste Mal einloggst, fragen wir nach deinem vollständigen Geburtsdatum. Wir bitten dich auch, deine E-Mail-Adresse zu bestätigen, falls du das noch nicht getan hast. Bis beides erledigt ist, kannst du lesen, aber nicht posten, kommentieren oder Nachrichten schreiben.

Einloggen mit Google, Microsoft oder Discord. Diese Dienste sagen uns nicht, wie alt du bist, deshalb gelten das Geburtsdatum und, wo sie vorgesehen ist, die Altersprüfung trotzdem.

Lehrkräfte. Erwachsene können ein Lehrkraft-Abzeichen bekommen, sobald ihre Schule eine Vereinbarung mit uns unterschrieben hat. Unser Team prüft, ob sie dort unterrichten, und löscht jeden Nachweis, den sie senden. Diese Regel gilt für neue Abzeichen. Mit dem Abzeichen kannst du Klassenräume eröffnen. Es ist keine Überprüfung der Person.

## 3. Dein Konto

**Kurz gesagt**

- Eine Person, ein Konto. Behalte dein Passwort für dich.
- Sag uns sofort Bescheid, wenn jemand anderes hineinkommt.
- Konten unseres Teams sind getrennt und können nicht als Mitgliedskonten genutzt werden.

**Vollständiger Text**

Dein Konto ist nur für dich. Teile es nicht, verkaufe es nicht und lass niemand anderen es nutzen. Nutze eine E-Mail-Adresse, auf die du Zugriff hast, denn damit schützen wir dein Konto. Wenn du den Zugriff auf diese Adresse verlierst, können wir dir das Konto vielleicht nicht zurückgeben.

Schütze dein Passwort und nutze ein anderes als bei deinen übrigen Konten. Wenn du glaubst, dass jemand anderes hineingekommen ist, ändere dein Passwort, logge dich in den Einstellungen überall aus und sag uns Bescheid. Wir machen dich nicht für das verantwortlich, was jemand getan hat, nachdem du uns davon erzählt hast.

Du wählst einen Benutzernamen und kannst ein Pseudonym hinzufügen. Beide müssen den Community-Richtlinien folgen und dürfen nicht vorgeben, jemand anderes zu sein, auch nicht unser Team. Benutzernamen, die auf _{{productName}} enden, gehören unserem Team. Dein Pseudonym kannst du einmal in 30 Tagen ändern.

Du darfst ein Konto haben. Wenn wir ein Konto von dir wegen eines Regelverstoßes geschlossen haben, darfst du kein anderes eröffnen, solange der Ausschluss dauert, außer wir stimmen schriftlich zu. Abschnitt 15 sagt, wie lange ein Ausschluss dauert.

## 4. Was du schreibst, bleibt deins

**Kurz gesagt**

- Du behältst alle Rechte an dem, was du schreibst.
- Du gibst uns eine eng begrenzte, kostenlose Erlaubnis, es zu speichern und den Lesenden zu zeigen, die deine Einstellungen zulassen. Sie endet, wenn du das Werk löschst.
- Wir verkaufen oder bearbeiten dein Werk nie. Wir trainieren damit nie eine KI, und wir lassen es auch niemand anderen tun.

**Vollständiger Text**

Dir gehört, was du schreibst. Du behältst das Urheberrecht an deinen Geschichten, Gedichten, Theaterstücken, Essays, Kommentaren, Beiträgen und Bildern. Du behältst auch deine Urheberpersönlichkeitsrechte an deinem Werk. Du bestimmst, welchen Namen dein Werk trägt, und dein Werk bleibt ganz.

Die Erlaubnis, die du uns gibst. Wenn du auf {{productName}} etwas speicherst oder veröffentlichst, gibst du uns eine Lizenz zu diesen Bedingungen:

- Was sie umfasst. Wir dürfen dein Werk speichern und den Lesenden zeigen, die deine Einstellungen zulassen. Wir dürfen es auf der Website von {{productName}} zeigen und, sobald es sie gibt, in den Apps von {{productName}}. Wir dürfen es nur so weit kopieren, wie der Betrieb von {{productName}} es erfordert. Das heißt: unsere Datenbank, unsere Sicherungskopien und kurzlebige Caches (vorübergehende Kopien, mit denen Seiten schneller laden).
- Die technischen Fassungen, die dafür nötig sind. Wir dürfen die Größe von Bildern ändern und Text an verschiedene Bildschirme anpassen. Wir dürfen die Karte deiner Geschichte (Cover, Titel, Klappentext und Pseudonym) in Regalen, in Listen und in Linkvorschauen zeigen. Wir dürfen Suchmaschinen sehen lassen, was deine Einstellungen und dein Alter erlauben. Wir dürfen dein Werk in die Exportdateien aufnehmen, die du anforderst.
- Was sie nie umfasst. Wir dürfen dein Werk nicht verkaufen, nicht drucken und kein E-Book daraus machen. Wir dürfen es nicht übersetzen, bearbeiten oder redigieren. Es gibt eine Ausnahme. Wenn dein Werk gemeldet wird und unser Moderationsteam die Sprache nicht lesen kann, darf eine Maschine es für das Team übersetzen, nur damit es über die Meldung entscheiden kann. Wir dürfen es nicht für Werbung außerhalb von {{productName}} nutzen. Wir dürfen es niemandem für eigene Zwecke geben. Wir dürfen damit keine KI trainieren oder verbessern und es auch niemand anderem erlauben. Wenn wir je etwas davon möchten, fragen wir dich vorher, gesondert und schriftlich.
- Nicht ausschließlich, weltweit und kostenlos. Nicht ausschließlich heißt, dass du dein Werk überall sonst veröffentlichen kannst. Weltweit heißt, dass Lesende es überall sehen können, wo {{productName}} geöffnet ist. Kostenlos heißt, dass keine Seite der anderen etwas für die Lizenz zahlt.
- Unternehmen, die uns helfen. Einige Unternehmen hosten und betreiben {{productName}} für uns, und die Datenschutzerklärung führt sie auf. Sie dürfen mit deinem Werk nur umgehen, um diese Aufgabe für uns zu erledigen.
- Wie lange sie dauert. Sie endet, wenn du das Werk löschst oder wenn das Werk mit deinem Konto gelöscht wird. Kopien können bis zu 7 Tage in Caches und bis zu 30 Tage in Sicherungskopien bleiben. Nur in drei Fällen behalten wir eine Kopie länger. Das Gesetz verlangt es. Wir brauchen sie für eine offene Meldung, ein Gerichtsverfahren oder die Anordnung einer Behörde. Oder es ist die Kopie eines gemeldeten Textes (Abschnitt 8). In den ersten beiden Fällen behalten wir sie nur, solange das dauert. In der Datenschutzerklärung steht, wie lange wir die Kopie eines gemeldeten Textes behalten.
- Wer sie hält: der auf der Seite Kontakt genannte Betreiber. Wenn später ein Unternehmen {{productName}} übernimmt, geht die Lizenz zu denselben Bedingungen auf dieses Unternehmen über.

KI und automatisches Auslesen. Wir behalten uns die Rechte an den Texten der Mitglieder gegenüber Text- und Data-Mining vor. Text- und Data-Mining heißt, große Mengen Text mit Software auszuwerten. Wir erklären das in der maschinenlesbaren Form, die das EU-Recht anerkennt, damit auch Software es lesen kann.

Der Text der Geschichten von Mitgliedern (ihre Kapitel) ist für jeden KI-Crawler gesperrt, den wir kennen. Er wird nie zum Training von KI genutzt. Jedes Unternehmen, das für uns mit deinem Werk umgeht, ist vertraglich verpflichtet, damit keine KI zu trainieren.

Suchmaschinen und KI-Tools können die Titelseite einer Geschichte und die Profile erwachsener Mitglieder öffnen, damit man sie finden kann. Die Titelseite zeigt den Titel, das Pseudonym der Person, die schreibt, den Klappentext und die Schlagwörter. Suchmaschinen und KI-Suchdienste können auch den Text der meisten gemeinfreien Klassiker lesen.

Beiträge in Foren. Wenn du dein Konto löschst, bleiben deine Beiträge in den Foren, damit Gespräche verständlich bleiben. Sie stehen dann unter „Gelöschtes Konto“. Die Lizenz für diese Beiträge gilt, solange sie stehen bleiben. Lösche einen Beitrag, bevor du gehst, wenn er verschwinden soll, oder bitte uns, deine persönlichen Angaben daraus zu entfernen.

Deine Kopie. Du kannst deine Geschichten jederzeit in den Einstellungen als Word-Dateien herunterladen. Behalte eine eigene Kopie von allem, was dir wichtig ist.

Kopierschutz. Wir schalten bei Kapiteltexten den Rechtsklick und das Kopieren aus. Das macht das Kopieren schwerer, kann es aber nicht verhindern: Screenshots gehen trotzdem.

## 5. Was du postest

**Kurz gesagt**

- Poste nur, was du selbst geschrieben hast oder teilen darfst.
- Gib jeder Geschichte eine ehrliche Altersfreigabe: „Für alle“, „Junge Erwachsene“ oder „Erwachsene“.
- Kennzeichne Fanfiction, Parodie und Hilfe durch KI.
- Eine Altersfreigabe macht verbotene Inhalte nie erlaubt.

**Vollständiger Text**

Du bist für alles verantwortlich, was du veröffentlichst, postest, kommentierst, hochlädst oder sendest.

Dein eigenes Werk. Poste nur Werke, die du geschrieben hast oder die du teilen darfst. Gemeinfreie Werke sind in Ordnung, wenn du es dazuschreibst. Kurze Zitate sind für Rezension, Kritik, Kommentar oder Parodie in Ordnung, wenn du die Autorin oder den Autor und die Quelle nennst. Texte von anderen zu kopieren und als eigene auszugeben ist Plagiat, und wir entfernen es.

Fanfiction. Du kannst Fanfiction, Parodien und andere Werke posten, die auf der Welt einer anderen Person aufbauen, wenn du dich an diese Regeln hältst:

- du hast den Text selbst geschrieben;
- er wird nicht verkauft;
- er kopiert keine langen Passagen aus dem Original;
- du kennzeichnest ihn beim Veröffentlichen.

Wenn uns jemand, dem die Rechte gehören, sagt, dass ein Fanwerk diese Rechte verletzt, gehen wir nach Abschnitt 7 vor.

Reale Menschen. Du darfst Fiktion über reale Personen des öffentlichen Lebens schreiben, wenn du sie deutlich als Fiktion kennzeichnest. Du darfst nicht:

- sexuelle Inhalte über irgendeine reale Person schreiben;
- private Angaben über reale Menschen in eine Geschichte setzen;
- Fiktion nutzen, um eine Privatperson zu belästigen, zu bedrohen oder zu verspotten.

Altersfreigaben. Gib jeder Geschichte die Freigabe „Für alle“, „Junge Erwachsene“ oder „Erwachsene“, nach ihrer stärksten Stelle. Das „i“ neben jeder Freigabe sagt, für wen sie ist, und die Community-Richtlinien sagen es auch. Wer zum Lesen zu jung für eine Freigabe ist, kann die Geschichte weder finden noch öffnen, und wer zum Schreiben zu jung dafür ist, kann nicht mit ihr veröffentlichen. Deshalb können nur Mitglieder ab 18 Geschichten mit der Freigabe Erwachsene lesen oder veröffentlichen. Wenn wir eine Freigabe für zu niedrig halten, setzen wir sie herauf und sagen dir, warum. Wir setzen nie eine Freigabe herab, die du gewählt hast. Eine Freigabe erlaubt nie etwas, das die Community-Richtlinien verbieten.

Schreiben mit KI. Wähle beim Veröffentlichen „Keine KI“, „KI für Ideen oder die Gliederung“ oder „Teilweise von KI geschrieben“. Manchmal melden mehrere Lesende, dass eine KI eine Geschichte geschrieben hat und das nicht angegeben ist. Wenn unser Moderationsteam das bestätigt, bekommt die Geschichte die Kennzeichnung „Von KI geschrieben, nicht angegeben“ und du bekommst eine Warnung. Wir entscheiden nie nach den Werten von KI-Detektoren, weil sie oft falsch liegen.

Bilder. Du kannst jedes Bild hochladen, das keine reale Person und nie Nacktheit oder etwas Sexuelles zeigt. Das gilt auch für Geschichten mit der Freigabe Erwachsene. Wir können Bilder beim Hochladen prüfen, und ein Mensch sieht sich jedes gemeldete Bild an. Wenn ein Bild einen Menschen unter 18 auf sexuelle Weise zeigt, entfernen wir es sofort und schließen das Konto. Wir melden es außerdem, wo das Gesetz es verlangt.

## 6. Was auf {{productName}} niemand tun darf

**Kurz gesagt**

- Kein Verstoß gegen das Gesetz, die Community-Richtlinien oder die Rechte anderer.
- Keine Bots, kein automatisches Auslesen, keine falschen Konten, keine falschen Aufrufe und kein Umgehen unserer Grenzen.
- Keine falschen Meldungen.

**Vollständiger Text**

Ob mit oder ohne Konto, du darfst nicht:

- etwas Rechtswidriges posten oder senden, oder etwas, das die Community-Richtlinien verbieten;
- vorgeben, jemand anderes zu sein, auch nicht unser Team;
- Spam oder Kettennachrichten senden, massenhaft anderen folgen oder außerhalb der Stellen werben, an denen wir es erlauben;
- Aufrufe, Likes, Follower oder Ränge mit Bots, zusätzlichen Konten oder Tauschgeschäften hochtreiben;
- Inhalte von {{productName}} automatisiert kopieren, auslesen, durchsuchen oder herunterladen (Suchmaschinen dürfen durchsuchen, was unsere Einstellungen erlauben);
- Inhalte von {{productName}} nutzen, um einen Datensatz aufzubauen oder eine KI zu trainieren;
- unsere Altersregeln, Schutzfunktionen, Blockierungen, Mengengrenzen oder eine vorübergehende Kontosperrung umgehen;
- ein neues Konto eröffnen, solange ein Ausschluss gegen dich dauert;
- {{productName}} beschädigen, überlasten, ausforschen oder angreifen;
- versuchen, an Daten zu kommen, die du nicht sehen darfst;
- Meldungen machen, von denen du weißt, dass sie falsch sind, oder dieselbe Sache immer wieder melden, um jemanden zu belästigen.

Wenn du falsche oder wiederholte Meldungen machst, können wir deine Meldungen eine Zeit lang nicht mehr bearbeiten. Wir sagen dir, warum. Wenn du eine Sicherheitslücke findest, sag es uns über die Kontaktadresse.

## 7. Hinweise zu Urheberrecht und Plagiat

**Kurz gesagt**

- Wenn jemand dein Werk ohne Erlaubnis gepostet hat, sag es uns über das Meldeformular.
- Die Person, die es gepostet hat, kann antworten. Wir entscheiden nach den Tatsachen und sagen es euch beiden.
- Drei bestätigte Urheberrechtsverstöße führen dazu, dass ein Konto geschlossen wird.

**Vollständiger Text**

Wenn du glaubst, dass etwas auf {{productName}} dein Urheberrecht oder ein anderes Recht verletzt, nutze das Meldeformular. Wähle „Aus einem veröffentlichten Werk kopiert“, wenn der Text aus einem Buch oder Artikel stammt. Wähle „Urheberrecht“ für jede andere Kopie deines Werks und „Anderer Grund“ für jedes andere Recht. Sag uns:

- wer du bist;
- welches Werk deins ist;
- wo die Kopie auf {{productName}} steht;
- warum du glaubst, dass sie deine Rechte verletzt.

Wir können dich um einen Nachweis bitten.

Wir sagen der Person, die den Text gepostet hat, was gemeldet wurde, und sie kann antworten. Wenn der Hinweis klar und gut begründet ist, entfernen wir die Kopie oder blenden sie aus. Wir senden dieser Person eine Begründung. Das ist eine Nachricht, die sagt, was wir getan haben und warum (Abschnitt 8). Wenn sie zeigt, dass der Hinweis falsch war, stellen wir das Werk wieder her und sagen es euch beiden.

Jeder bestätigte Urheberrechtsverstoß ist eine Verwarnung. Eine Verwarnung gilt 12 Monate. Ein Konto mit drei gültigen Verwarnungen wird geschlossen. Ein einzelner schwerer Fall, zum Beispiel das Hochladen eines ganzen veröffentlichten Buchs, kann sofort zur Schließung führen. Eine Verwarnung wird gestrichen, wenn deine Antwort auf die Meldung oder deine Beschwerde Erfolg hat.

## 8. Wie die Moderation funktioniert

**Kurz gesagt**

- Ein Mensch liest jede Meldung. Die schwersten kommen zuerst.
- Jeder Verstoß kann sofort zur Schließung eines Kontos führen. Ein Verstoß gegen das Gesetz oder die Sicherheitsregeln führt immer dazu.
- Bei den Community-Richtlinien warnen wir normalerweise zuerst. Nach drei Verwarnungen schließt der nächste Verstoß das Konto.
- Wir bearbeiten nie deine Worte, und du erfährst immer, warum.

**Vollständiger Text**

Unser eigenes Team moderiert {{productName}}, auf Rumänisch und Englisch. Wir nutzen keine externen Moderationsfirmen. Wir durchsuchen deine Texte nicht automatisch. Wir handeln auf Meldungen hin. Wenn jemand etwas meldet oder wir auf anderem Weg einen Fall dazu eröffnen, speichern wir eine Kopie des Textes, wie er in diesem Moment war. So kann eine spätere Änderung ihn nicht verbergen. Nur Teammitglieder, die den Fall öffnen dürfen, können diese Kopie sehen. Wenn unser Moderationsteam die Sprache einer Meldung nicht lesen kann, darf eine Maschine sie für das Team übersetzen. Es entscheidet immer ein Mensch. Alle können eine Geschichte, ein Kapitel, einen Kommentar, ein Profil, einen Raum, einen Thread, einen Beitrag, ein Bild oder eine Nachricht melden, mit oder ohne Konto. Zuerst kümmern wir uns um alles, was ein Kind gefährden könnte.

Was wir tun können. Wenn etwas gegen das Gesetz, diese Bedingungen oder die Community-Richtlinien verstößt, können wir:

- eine Geschichte, ein Kapitel oder einen Beitrag ausblenden oder einschränken, wer sie sehen kann;
- die Einstellungen ändern: wo sie gelesen werden kann, ob Kommentare an sind, ihre Altersfreigabe (nur heraufsetzen) und ihre Kennzeichnungen;
- ihre Angaben korrigieren: Kategorie, Schlagwörter oder Sprache;
- einen rechtswidrigen Teil oder persönliche Angaben über jemanden entfernen. Wir schneiden genau diese Stelle heraus und lassen eine sichtbare Markierung „[Vom Moderationsteam entfernt]“ stehen;
- ein Cover ausblenden (stattdessen erscheint ein automatisches Cover) oder einen Titel auf öffentlichen Seiten ausblenden, bis du ihn änderst;
- einer Geschichte, bei der wir das Kopieren bestätigt haben, einen Hinweis hinzufügen oder sie entfernen;
- dich warnen, eine Zeit lang einschränken, was du tun kannst, dein Konto vorübergehend sperren oder schließen.

Wie wir auswählen. Ein Verstoß gegen diese Bedingungen oder die Community-Richtlinien kann dazu führen, dass dein Konto sofort geschlossen wird, ohne Warnung vorher. Was wir normalerweise tun, hängt davon ab, gegen welche Art von Regel du verstoßen hast.

Sofort geschlossen. Einige Regeln sorgen dafür, dass {{productName}} rechtmäßig und sicher bleibt. Wenn du gegen das Gesetz oder eine dieser Regeln verstößt, schließen wir das Konto sofort, ohne Warnung. Das betrifft:

- Schaden an einem Kind oder Grooming;
- terroristische Inhalte;
- echte Androhungen von Gewalt;
- das Teilen intimer Bilder einer Person;
- die Angabe eines falschen Geburtsdatums;
- das Verbergen, wo du bist, wenn du Mitglied wirst, zum Beispiel mit einem VPN;
- das Umgehen einer Altersprüfung, der Einwilligung eines Elternteils oder einer sorgeberechtigten Person oder eines Ausschlusses;
- das Nutzen des Kontos oder der Identität einer anderen Person;
- das Kaufen oder Verkaufen von Konten.

Wenn wir vorher etwas prüfen müssen, zum Beispiel eine Übersetzung, sperren wir das Konto vorübergehend, bis wir es geprüft haben.

Wir können auch die Polizei informieren.

Erst Warnungen. In den Community-Richtlinien geht es darum, wie wir miteinander umgehen, um Altersfreigaben und Kennzeichnungen, um Spam und um Fairness. Wenn du gegen eine dieser Regeln verstößt, versuchen wir zuerst zu verstehen, was passiert ist. Normalerweise gehen wir Schritt für Schritt vor. Jeder Schritt ist eine Verwarnung, und eine Verwarnung bleibt 12 Monate beim Konto:

1. Erste Verwarnung: Wir warnen dich und erklären, was du ändern sollst.
1. Zweite Verwarnung: Wir warnen dich und schränken dein Konto für 7 Tage ein. Du kannst dann zum Beispiel keine Kommentare oder Nachrichten schreiben.
1. Dritte Verwarnung: Wir warnen dich und sperren dein Konto vorübergehend für 30 Tage.
1. Nach drei Verwarnungen schließt der nächste Verstoß das Konto.

Ein schwerer Verstoß kann Schritte überspringen.

Was wir nie tun. Unser Team bearbeitet nie deine Worte, auch nicht, wenn du darum bittest. Wir schreiben nie einen neuen Titel für dich.

Du hörst immer von uns. Wir halten jeden Schritt fest. Wir können jeden Schritt rückgängig machen, außer einem: Wenn wir ein Bild löschen, das sexuellen Missbrauch von Kindern zeigt, ist es für immer weg. Wenn wir etwas entfernen oder einschränken oder dein Konto einschränken, bekommst du eine Begründung. Sie sagt dir:

- was wir getan haben;
- die Tatsachen;
- ob ein automatisches Werkzeug beteiligt war;
- auf welche Regel oder welches Gesetz wir uns gestützt haben;
- wie du die Entscheidung anfechten kannst.

Wir dürfen es dir nur dann später sagen, wenn das Gesetz es verlangt, zum Beispiel während einer polizeilichen Ermittlung.

Private Nachrichten sind nicht Ende-zu-Ende-verschlüsselt, das heißt, wir können sie technisch lesen. Wir brauchen das, um gemeldete Nachrichten zu prüfen. Unser Team liest eine private Nachricht nur, wenn sie Teil einer Meldung ist oder das Gesetz es verlangt.

Räume. Wer einen Raum leitet, kümmert sich um diesen Raum, zusammen mit den Moderatorinnen und Moderatoren, die diese Person auswählt, und Lehrkräfte moderieren ihre Klassenräume. Unser Moderationsteam kann in jedem Raum handeln, und seine Entscheidung geht vor.

Behörden. Eine Anordnung, terroristische Inhalte zu entfernen, führen wir innerhalb einer Stunde aus. Wenn wir erfahren, dass das Leben oder die Sicherheit eines Menschen in Gefahr ist, können wir die Polizei oder die Rettungsdienste informieren.

## 9. Beschwerden

**Kurz gesagt**

- Du kannst uns innerhalb von sechs Monaten bitten, es noch einmal anzusehen.
- Wenn du dann immer noch anderer Meinung bist, kannst du zu einer zertifizierten Stelle für außergerichtliche Streitbeilegung oder vor Gericht gehen.

**Vollständiger Text**

Du kannst gegen jede Entscheidung über deine Inhalte oder dein Konto Beschwerde einlegen. Wer etwas gemeldet hat, kann auch gegen unsere Entscheidung über diese Meldung Beschwerde einlegen. Du hast sechs Monate Zeit. Nutze den Link in unserer Nachricht oder die Einstellungen. Wo es möglich ist, sieht sich jemand aus dem Moderationsteam die Sache an, der die erste Entscheidung nicht getroffen hat. Wir sagen dir das Ergebnis und den Grund. Wenn wir falsch lagen, machen wir den Schritt rückgängig.

Wenn du in der EU bist, kannst du den Streit auch vor eine Stelle für außergerichtliche Streitbeilegung bringen, die nach dem Gesetz über digitale Dienste zertifiziert ist. Wir wirken nach Treu und Glauben mit. Du kannst jederzeit vor Gericht gehen.

## 10. Wie wir ordnen und empfehlen

**Kurz gesagt**

- Regale nutzen die Aufrufe, Likes, Kommentare, geteilten Links und beendeten Kapitel aller.
- Ein Regal, „Weil du gelesen hast“, nutzt die Geschichten, die du beendet hast. Du kannst es ausschalten.
- Sponsoren können nie eine Geschichte in einer Liste nach oben bringen.

**Vollständiger Text**

Die Seite Lesen mischt Regale wie Beliebt, Neu, Abgeschlossen und Neu und im Kommen, damit man neue Schreibende genauso findet wie beliebte. Der Platz einer Geschichte unter Beliebt ergibt sich aus Aufrufen, Likes, Kommentaren, geteilten Links und daraus, wie viele Lesende ihre Kapitel beenden. Was vor Kurzem passiert ist, zählt mehr. Private Negativstimmen nutzen wir nie. Unser Team wählt „Diese Woche empfohlen“ aus.

Nur ein Regal beruht darauf, was du liest. „Weil du gelesen hast“ schlägt Geschichten vor, die auf den von dir beendeten beruhen. Es ist am Anfang für Erwachsene an und für alle unter 18 aus. Du kannst es unter Einstellungen › Privatsphäre aus- oder einschalten. „Ähnliche Geschichten“ nutzt nur Summen dessen, was viele Lesende beendet haben, ohne Namen. Die Kategorien und Schlagwörter, die du auswählst, bestimmen, welche Regale du zuerst siehst, und du kannst sie in den Einstellungen ändern. Du siehst nur Geschichten, die für dein Alter freigegeben sind. Die Seite „So entsteht die Reihenfolge“ führt jedes Signal in einfachen Worten auf.

## 11. Anzeigen und Sponsoren

**Kurz gesagt**

- Auf {{productName}} gibt es heute keine Anzeigen.
- Wenn wir welche einführen, kennzeichnen wir sie und personalisieren sie nie. Sie stehen nie in einer Geschichte. Vorher aktualisieren wir diese Bedingungen.

**Vollständiger Text**

Auf {{productName}} gibt es heute keine Anzeigen und keine gesponserten Inhalte. Wenn wir Anzeigen einführen:

- kennzeichnen wir sie mit „Anzeige“;
- wählen wir sie nur nach der Seite auf dem Bildschirm aus, nie nach irgendetwas über dich;
- zeigen wir sie nie im Text einer Geschichte oder in Klassenräumen;
- zeigen wir sie nie auf Seiten zu Registrierung, Sicherheit, Recht und Hilfe;
- aktualisieren wir diese Bedingungen und sagen es dir, bevor es losgeht.

Sponsoren werden nie mitbestimmen, was wir veröffentlichen, wie wir es ordnen oder was wir entfernen.

## 12. Tarife und kostenloses Pro

**Kurz gesagt**

- {{productName}} ist kostenlos. Pro ist für frühe Mitglieder eine Zeit lang kostenlos.
- Aus kostenlosem Pro wird nie von selbst ein bezahlter Tarif.
- Wir nehmen noch keine Zahlungen an.

**Vollständiger Text**

Wie lange du Pro kostenlos bekommst, hängt davon ab, wie du Mitglied geworden bist:

- wenn du über einen Einladungslink Mitglied geworden bist: 24 Monate;
- wenn du bis zum 31. Januar 2027 (rumänische Zeit) Mitglied wirst: 12 Monate;
- wenn beides zutrifft: der längere Zeitraum.

Diese Monate beginnen an dem Tag, an dem die Tarife starten. Das ist der erste Tag, an dem jemand auf {{productName}} einen bezahlten Tarif kaufen kann. Wir haben diesen Tag noch nicht festgelegt und sagen es dir, wenn wir es tun. Wenn du nach diesem Tag über einen Einladungslink Mitglied wirst, beginnen die Monate an dem Tag, an dem du Mitglied wirst. Dieselbe Regel gilt, wenn du vor dieser Version der Nutzungsbedingungen Mitglied geworden bist.

Kostenloses Pro kostet nichts, und wir fragen nie nach deiner Karte. Es wird nie von selbst zu einem bezahlten Tarif. Wenn es endet, geht dein Konto zum kostenlosen Tarif zurück, außer du wählst selbst einen bezahlten Tarif. Wir zeigen auf {{productName}}, was Pro enthält. Wir sagen es dir mindestens 30 Tage, bevor dein kostenloses Pro endet.

Heute nehmen wir keine Zahlungen an. Bis es so weit ist, bekommt jedes Mitglied jede Premium-Funktion kostenlos. Premium ist das, was {{productName}} zu der jeweiligen Zeit als Premium beschreibt. Bevor wir Zahlungen annehmen, fügen wir die Bedingungen für bezahlte Tarife hinzu und sagen es dir vorher. Sie werden dein Recht enthalten, innerhalb von 14 Tagen zu widerrufen, wo das Gesetz es dir gibt.

## 13. Andere Dienste und Links

Links in Geschichten und Beiträgen führen zu Seiten, über die wir keine Kontrolle haben.

## 14. Wenn sich diese Bedingungen ändern

**Kurz gesagt**

- Eine wichtige Änderung kündigen wir mindestens 30 Tage vorher an, und du nimmst sie an, bevor du wieder postest.
- Eine Änderung gilt nie für die Vergangenheit.

**Vollständiger Text**

Wir ändern diese Bedingungen nur aus gutem Grund:

- eine Änderung des Gesetzes oder eine Anordnung einer Behörde;
- eine neue oder entfernte Funktion;
- eine Änderung daran, wie wir {{productName}} betreiben, zum Beispiel wenn ein Unternehmen es übernimmt;
- Missbrauch oder ein Sicherheitsrisiko, mit dem wir umgehen müssen;
- um die Bedingungen klarer zu machen.

Bei einer wichtigen Änderung sagen wir dir auf {{productName}} und per E-Mail, was sich geändert hat und warum. Wir kündigen sie mindestens 30 Tage vorher an, außer das Gesetz oder ein Sicherheitsrisiko verlangt es früher. Du kannst weiter lesen, aber du nimmst die neue Fassung an, bevor du wieder postest. Wenn du sie nicht annehmen möchtest, kannst du deine Daten herunterladen und dein Konto löschen.

Eine Änderung gilt nie für Dinge, die vor ihr passiert sind. Ein korrigierter Tippfehler oder eine klarere Formulierung, die nichts an der Bedeutung ändert, gilt ab dem Tag, an dem wir sie veröffentlichen.

Du kannst diese Bedingungen in jeder Sprache lesen, die {{productName}} anbietet. Alle Fassungen sind gleich gültig. Wenn sie sich je unterscheiden, gilt die für dich günstigere. Wenn eine Kurzfassung und der vollständige Text einander zu widersprechen scheinen, gilt der vollständige Text, und wir korrigieren die Kurzfassung.

## 15. Gehen, vorübergehende Sperrung und Schließung

**Kurz gesagt**

- Du kannst dein Konto jederzeit löschen und hast 14 Tage, um es dir anders zu überlegen.
- Wir können ein Konto, das gegen die Regeln verstößt (Abschnitt 8), vorübergehend sperren oder schließen, und wir sagen dir, warum.
- Ungenutzte Konten werden nach 5 Jahren geschlossen.

**Vollständiger Text**

Gehen. Du kannst dein Konto jederzeit in den Einstellungen löschen. Wir schalten es sofort ab und löschen es nach 14 Tagen endgültig. Bis dahin kannst du es dir anders überlegen. Sicherungskopien, die es noch enthalten, werden innerhalb von 30 Tagen danach überschrieben. Deine Geschichten, Kapitel und Kommentare löschen wir mit dem Konto. Deine Beiträge in den Foren bleiben unter „Gelöschtes Konto“ stehen. Lade vorher deine Daten und Geschichten herunter, wenn du sie behalten möchtest.

Vorübergehende Sperrung. Während dein Konto vorübergehend gesperrt ist, kannst du dich weiter einloggen, lesen, Beschwerde einlegen und deine Daten herunterladen. Du kannst nicht posten, kommentieren oder Nachrichten schreiben. Wir sagen dir, wie lange das dauert.

Schließung. Wenn wir dein Konto wegen eines Regelverstoßes schließen, bleibt es geschlossen. Du darfst kein anderes eröffnen, solange der Ausschluss dauert. Wir sperren die E-Mail-Adresse, die du genutzt hast. Wir können jedes neue Konto schließen, von dem wir vernünftigerweise annehmen, dass es deins ist. Bevor wir ein Konto schließen, sagen wir es dir und geben dir die Möglichkeit zu antworten. Das tun wir nicht, wenn der Schaden schwer ist oder das Gesetz es uns nicht erlaubt.

Wie lange ein Ausschluss dauert. Ein Ausschluss dauert 3 Jahre. Die 3 Jahre beginnen an dem Tag, an dem wir das Konto schließen. Wenn du Beschwerde einlegst, beginnen sie an dem Tag, an dem wir über die Beschwerde entscheiden. Wenn wir das Konto wegen eines sexuellen Bildes von einem Kind geschlossen haben, darfst du nie wieder eins eröffnen. Wenn wir es nur geschlossen haben, weil du keinen Altersnachweis gesendet hast, dauert der Ausschluss 12 Monate. Wenn du unter 18 warst, als wir dich ausgeschlossen haben, kannst du uns bitten, den Ausschluss früher zu beenden. Ein Mensch entscheidet und sagt dir, warum.

Eine Kopie deiner Daten. Wenn wir dein Konto schließen, senden wir dir per E-Mail einen Link zu einer Kopie deiner Daten, mit deinen Geschichten darin. Du musst nicht darum bitten. Von dem, was du erstellt hast, lassen wir nur weg, was rechtswidrig wäre weiterzugeben. Wir sagen dir, was wir weggelassen haben und warum. In der Kopie fehlen auch Angaben über andere Personen, unsere internen Notizen und einige Daten zu Sicherheit und Schutz. Sie fehlen in jedem Datendownload. Wenn das Gesetz oder eine polizeiliche Ermittlung uns warten lässt, senden wir die Kopie später. Wenn du deine E-Mail-Adresse nie bestätigt hast, schreib uns von dieser Adresse, und wir senden dir den Link. Der Link funktioniert bis zu 7 Tage. Wenn er nicht mehr funktioniert, bitte uns um einen neuen.

Was wir löschen. Wir löschen die Geschichten und alles andere im geschlossenen Konto 12 Monate nach Beginn des Ausschlusses. 30 Tage vorher senden wir dir eine E-Mail. In zwei Fällen löschen wir früher, nämlich 30 Tage, nachdem wir das Konto geschlossen haben. Entweder haben wir gute Gründe anzunehmen, dass du unter dem Mindestalter deines Landes bist, oder ein Elternteil oder eine sorgeberechtigte Person muss zustimmen und hat es nicht getan. Wir senden dir die Kopie vorher. Du kannst uns bitten, früher zu löschen. Dann senden wir dir zuerst die Kopie und löschen innerhalb eines Monats nach deiner Bitte. Solange eine Beschwerde, ein Fall oder die Anordnung einer Behörde offen ist, warten wir mit den Inhalten, um die es dabei geht. Was wir gelöscht haben, können wir nicht zurückholen, auch wenn deine Beschwerde Erfolg hat. Die Datenschutzerklärung sagt, was wir behalten.

Konten, die niemand nutzt. Wenn sich 5 Jahre lang niemand in ein Konto einloggt, schließen wir es und löschen es. Vorher senden wir die E-Mails, die in der Datenschutzerklärung beschrieben sind. Danach bewahren wir seine Geschichten, Kapitel und den Story Atlas (keine Bilder) 5 weitere Jahre in einem privaten Archiv auf. Niemand liest das Archiv. Um die Geschichten zurückzubekommen, eröffne ein neues Konto mit derselben E-Mail-Adresse und weise nach, dass das alte deins war. Wenn du dein Konto selbst löschst, archivieren wir nichts.

Wenn wir {{productName}} schließen, sagen wir es dir mindestens 60 Tage vorher, damit du deine Daten und Geschichten herunterladen kannst.

Wenn ein Mitglied stirbt. Ein Familienmitglied oder die Person, die den Nachlass regelt, kann uns schreiben. Wir schließen das Konto und sagen, wo das Gesetz es erlaubt, wie die Geschichten erhalten werden können.

Was nach dem Ende bleibt. Die Abschnitte 4 (für Beiträge in Foren, die stehen bleiben), 7, 9, 16 und 17 gelten nach dem Ende des Vertrags weiter.

## 16. Unsere Verantwortung

**Kurz gesagt**

- Wir arbeiten daran, dass {{productName}} sicher ist und läuft, aber manchmal kann etwas ausfallen.
- Wir sind für Schäden verantwortlich, die wir verursachen, so wie es das Gesetz sagt. Deine Rechte als Verbraucherin oder Verbraucher bleiben.
- Einige Klassiker sind historische Dokumente, die wir nicht gutheißen. Du öffnest sie aus eigener Entscheidung und bist dafür verantwortlich, was du damit tust.

**Vollständiger Text**

Wir arbeiten daran, dass {{productName}} sicher und privat ist und läuft, und halten uns an diese Bedingungen. Wir können nicht versprechen, dass es immer erreichbar oder fehlerfrei ist. Wir können Funktionen ändern oder entfernen. Wenn wir eine entfernen, auf die du dich verlässt, sagen wir es dir rechtzeitig.

Das Gesetz gibt Verbraucherinnen und Verbrauchern eine gesetzliche Gewährleistung für digitale Dienstleistungen, und du behältst sie. Wenn {{productName}} nicht so funktioniert, wie diese Bedingungen es beschreiben, beheben wir das. Du hast außerdem die Rechte, die das Gesetz für diesen Fall vorsieht.

Wir sind für vorhersehbare Schäden verantwortlich, die wir verursachen, wenn wir gegen diese Bedingungen oder das Gesetz verstoßen. Nichts in diesen Bedingungen beschränkt:

- unsere Verantwortung für den Tod oder die Verletzung eines Menschen;
- unsere Verantwortung für Schäden, die vorsätzlich oder grob fahrlässig verursacht wurden;
- irgendein Recht, das du als Verbraucherin oder Verbraucher hast und das wir nach dem Gesetz nicht beschränken dürfen.

Wir sind nicht für das verantwortlich, was andere posten. Wir handeln aber auf Meldungen hin, wie diese Bedingungen es erklären.

Historische Dokumente in der Bibliothek. Einige Klassiker in der Bibliothek sind historische Dokumente, die Ansichten ausdrücken, die wir ablehnen. Ein Beispiel sind extremistische politische Schriften von ganz rechts oder ganz links. Wir stellen sie nur bereit, damit Menschen Geschichte erforschen und verstehen können. Dass wir sie bereitstellen, heißt nicht, dass wir ihnen zustimmen oder sie empfehlen.

- Freigabe Erwachsene: Diese Werke haben die Altersfreigabe Erwachsene.
- Bestätigung nötig: Du musst einen Hinweis bestätigen, bevor du sie liest.
- Rechtliche Grenzen: Sie sind in Ländern ausgeblendet, in denen das Gesetz sie verbietet.
- Deine Verantwortung: Sie zu lesen ist deine Entscheidung, und du bist dafür verantwortlich, was du mit dem Gelesenen tust. Soweit das Gesetz es erlaubt, sind wir nicht für die Ansichten, Entscheidungen oder Handlungen von Lesenden verantwortlich. Wir behalten jede Verantwortung, die wir nach dem Gesetz nicht beschränken dürfen (siehe oben).

## 17. Probleme, das Recht und Gerichte

**Kurz gesagt**

- Sag es zuerst uns. Wir antworten auf Rumänisch oder Englisch.
- Es gilt schwedisches Recht, aber du behältst den Verbraucherschutz des Landes, in dem du lebst, und kannst dort vor Gericht gehen.

**Vollständiger Text**

Wenn etwas schiefgeht, sag es zuerst uns, über Kontakt oder die Kontaktadresse. Bei Entscheidungen über Inhalte oder Konten nutze die Beschwerdewege in Abschnitt 9.

Wenn du nicht zufrieden damit bist, wie wir mit einem Problem umgegangen sind, kannst du dich wenden an:

- die Allmänna reklamationsnämnden (ARN, die schwedische Stelle für Verbraucherstreitigkeiten) oder die Verbraucherstelle, wo du lebst;
- Konsumentverket (die schwedische Verbraucherbehörde) oder die Verbraucherbehörde, wo du lebst, zum Beispiel ANPC in Rumänien;
- PTS (ab dem 1. Januar 2027 Digitaliseringsmyndigheten), die schwedische Behörde, die Online-Plattformen beaufsichtigt, oder den Koordinator für digitale Dienste in deinem eigenen EU-Land, zum Beispiel ANCOM in Rumänien.

Für diese Bedingungen gilt schwedisches Recht. Wo auch immer du lebst, in der EU oder anderswo, behältst du den Schutz der zwingenden Verbrauchergesetze deines Landes. Du kannst dort vor Gericht gehen. Wir verlangen von Verbraucherinnen und Verbrauchern nie, auf das Recht zu verzichten, vor Gericht zu gehen oder sich einer Sammelklage anzuschließen.

Wenn ein Gericht einen Teil dieser Bedingungen für ungültig hält, gilt der Rest weiter. Wenn wir eine Bedingung nicht sofort durchsetzen, können wir es trotzdem später tun.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'fr', $legal_text$Conditions d’utilisation$legal_text$,
  $legal_text$## En bref

- Ce document est le contrat entre toi et {{operatorName}}, le fondateur, qui exploite {{productName}}.
- Donne ta vraie date de naissance à l’inscription. Si elle se révèle fausse, nous fermons le compte.
- Tes textes restent à toi. Tu nous donnes une autorisation limitée et gratuite de les montrer, qui prend fin quand tu les supprimes. Nous ne nous en servons jamais pour entraîner une IA.
- Classe tes histoires honnêtement et respecte les Règles de la communauté.
- Une personne lit chaque signalement. Nous pouvons masquer un contenu, en limiter l’accès ou en retirer une partie illégale, mais nous ne changeons jamais tes mots, et nous te disons toujours pourquoi.
- Tu peux contester toute décision, et tu gardes tous les droits que la loi te donne en tant que consommateur.

## Ce que nous croyons

Ce qu’on écrit appartient à la personne qui l’écrit. Sur {{productName}}, tout le monde peut écrire, être lu et parler d’histoires. Pour cela, personne n’a à renoncer à son œuvre, à être pisté ou à se sentir en danger. Ces conditions disent ce que nous faisons, ce que nous ne faisons jamais et ce que nous te demandons.

## 1. Ce contrat

**En bref**

- Ces conditions, la Politique de confidentialité et les Règles de la communauté forment un seul contrat.
- Tu l’acceptes quand tu crées un compte. Les personnes qui lisent seulement, sans compte, acceptent les parties sur l’utilisation du site.

**Texte complet**

Ces conditions sont le contrat entre toi et {{operatorName}} (« nous »), qui exploite {{productName}} en tant que personne privée. Si une société reprend {{productName}} plus tard, nous te le dirons avant. Le contrat passe alors à cette société, aux mêmes conditions. Nos coordonnées sont sur la page Contact.

La Politique de confidentialité et les Règles de la communauté font partie de ce contrat. Certaines fonctions ont leurs propres règles, par exemple un concours ou un espace de classe. Nous te montrons ces règles avant que tu utilises la fonction. Elles s’ajoutent à ces conditions. Elles ne t’enlèvent jamais un droit que ces conditions te donnent.

Si tu lis {{productName}} sans compte, les sections 6, 7, 8 et 16 s’appliquent aussi à toi.

## 2. Qui peut s’inscrire

**En bref**

- L’âge minimum pour s’inscrire dépend du pays où tu habites. La liste « Les âges par pays », sous ces conditions, l’indique.
- Nous te demandons ta date de naissance complète. Elle doit être vraie. Personne d’autre ne la voit sur {{productName}}.
- Au Royaume-Uni, en Australie et au Brésil, Didit vérifie aussi ton âge à l’inscription. Nous ne gardons que le résultat.
- Si ta date de naissance se révèle fausse, nous fermons le compte.
- Si tu n’as pas l’âge du consentement au traitement des données dans ton pays (16 ans en Roumanie), un parent ou responsable légal doit aussi dire oui.

**Texte complet**

Âge. L’âge minimum pour s’inscrire dépend du pays où tu habites. « Les âges par pays », sous ces conditions, donne la liste de toutes les règles que nous appliquons. Si tu n’as pas encore l’âge, tu ne peux pas t’inscrire, et nous ne gardons rien de ce que tu as écrit dans le formulaire. Tu peux réessayer quand tu auras l’âge.

Ton pays. Nous ne te demandons pas dans quel pays tu habites. Nous le lisons à partir de ta connexion quand tu crées ton compte. Nous appliquons ensuite les règles de ce pays à ton compte. Si tu déménages, ou si nous nous sommes trompés de pays, dis-le-nous par la page Nous contacter.

Ne cache pas où tu te trouves quand tu crées ton compte, par exemple avec un VPN. Si tu le fais, nous pouvons appliquer les règles du mauvais pays. C’est alors ta responsabilité, pas la nôtre. Tu dois quand même respecter les règles d’âge du pays où tu habites. Nous pouvons fermer ton compte si nous découvrons que tu as caché où tu te trouvais, avec un VPN ou autrement.

En dehors du Royaume-Uni, de l’Australie et du Brésil, c’est par ta date de naissance que nous connaissons ton âge. Les protections pour les moins de 18 ans, dans ces conditions et dans les Règles de la communauté, s’appliquent selon la date que tu donnes.

Ta date de naissance. À l’inscription, nous te demandons ta date de naissance complète. Elle nous sert à appliquer les règles d’âge le bon jour. Ces règles décident :

- quelles histoires tu peux voir ;
- quand les protections pour les moins de 18 ans s’appliquent ;
- si un parent ou responsable légal doit donner son accord, là où ton pays le demande.

Personne d’autre sur {{productName}} ne peut voir ta date de naissance, ton âge ni le résultat d’une vérification. Tu ne peux pas changer ta date de naissance toi-même. S’il y a une erreur, écris-nous. Nous la corrigeons une fois que nous avons la conviction que la nouvelle date est juste.

Ta date de naissance doit être vraie. Une fausse date de naissance est contraire à ces conditions. Parfois, nous avons de bonnes raisons de penser qu’une date est fausse, par exemple à cause :

- d’un signalement ;
- d’une chose que tu as publiée ;
- d’une chose que tu nous as dite.

Nous pouvons alors te demander un justificatif d’âge, et une personne de notre équipe le vérifie. Pendant la vérification, tu peux seulement lire. Nous fermons le compte si la date était fausse, ou si tu n’envoies pas de justificatif d’âge dans les 14 jours. Les règles de fermeture de la section 15 s’appliquent alors. Si tu envoies un justificatif plus tard et qu’il montre que la date était vraie, nous rouvrons le compte.

Vous êtes parent ou responsable légal ? Si vous pensez que votre enfant s’est inscrit avec une fausse date de naissance, écrivez-nous et nous agirons.

La vérification de l’âge au Royaume-Uni, en Australie et au Brésil. La loi de ces pays demande aux plateformes de vérifier l’âge correctement. Si tu t’inscris depuis l’un d’eux, Didit vérifie donc ton âge à l’inscription. Tu prends un selfie rapide sur la page de Didit. Didit estime ton âge à partir de ce selfie.

Nous gardons seulement le résultat (par exemple « 18 ans ou plus »), la méthode de la vérification et sa date. Nous ne recevons jamais la photo. Tant qu’aucune vérification n’est réussie, tu peux seulement lire.

Parfois, l’estimation ne correspond pas à la date de naissance que tu as donnée. Nous ne fermons jamais un compte à cause de la seule estimation. Nous ouvrons une demande d’assistance et te demandons un justificatif d’âge. Envoie le document entier, pas une copie masquée ou recadrée. Une personne de notre équipe le vérifie. La Politique de confidentialité l’explique sous « Justificatif d’âge ».

Nous supprimons le compte si aucune vérification n’est réussie dans les 14 jours et que tu n’as pas envoyé de justificatif d’âge. Si tu as écrit quelque chose sur {{productName}}, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Nous pouvons ajouter la vérification dans d’autres pays quand leur loi le demande. Nous le dirons d’abord aux membres de ces pays.

Les 14 jours de la vérification de l’âge commencent à ton inscription. Ils recommencent si tu déménages dans un pays où la loi demande la vérification, ou quand nous te demandons un justificatif d’âge. Si un parent ou responsable légal envoie le justificatif, nous attendons que son lien expire.

Si tu n’as pas l’âge du consentement numérique de ton pays. Dans chaque pays, il existe un âge en dessous duquel un parent ou responsable légal doit aussi dire oui au traitement des données. C’est 16 ans en Roumanie, 13 ans au Royaume-Uni et 14 ans au Québec. C’est 16 ans dans tout pays absent de notre tableau.

Tu nous donnes l’adresse e-mail de ton parent ou responsable légal et nous lui envoyons un lien. Tant qu’il n’y a pas d’accord, tu peux seulement lire. Si la réponse est non, ou s’il n’y a pas de réponse dans les 14 jours, nous supprimons le compte et ses données, et nous te le disons. S’il n’y a pas de réponse et que tu as écrit quelque chose sur {{productName}}, nous t’écrivons d’abord par e-mail et attendons au moins 7 jours après cet e-mail. Ton parent ou responsable légal accepte ces conditions avec toi.

Membres inscrits avant le 12 décembre 2026. À ta prochaine connexion, nous te demandons ta date de naissance complète. Nous te demandons aussi de confirmer ton adresse e-mail si ce n’est pas encore fait. Tant que les deux ne sont pas faits, tu peux lire, mais tu ne peux pas publier, commenter ni envoyer de messages.

Connexion avec Google, Microsoft ou Discord. Ces services ne nous disent pas quel âge tu as. La date de naissance et, là où elle est demandée, la vérification de l’âge s’appliquent donc quand même.

Enseignement. Un adulte peut obtenir un badge Enseignement une fois que son école a signé un accord avec nous. Notre équipe vérifie qu’il y enseigne et supprime toute preuve qu’il envoie. Cette règle concerne les nouveaux badges. Le badge permet de créer des espaces de classe. Ce n’est pas une vérification des antécédents.

## 3. Ton compte

**En bref**

- Une personne, un compte. Garde ton mot de passe pour toi.
- Dis-le-nous tout de suite si quelqu’un d’autre entre dans ton compte.
- Les comptes de notre équipe sont séparés et ne peuvent pas servir de comptes de membre.

**Texte complet**

Ton compte est pour toi et personne d’autre. Ne le partage pas, ne le vends pas et ne laisse personne d’autre s’en servir. Utilise une adresse e-mail à laquelle tu as accès, car elle nous sert à protéger ton compte. Si tu perds cette adresse, nous ne pourrons peut-être pas te rendre le compte.

Garde ton mot de passe en lieu sûr et choisis-en un différent de ceux de tes autres comptes. Si tu penses que quelqu’un est entré dans ton compte, change ton mot de passe, déconnecte tous les appareils depuis les Paramètres et dis-le-nous. Tu n’es pas responsable de ce que quelqu’un a fait après que tu nous as dit qu’il était entré.

Tu choisis un nom d’utilisateur et tu peux ajouter un nom de plume. Les deux doivent respecter les Règles de la communauté et ne doivent pas te faire passer pour quelqu’un d’autre, y compris notre équipe. Les noms d’utilisateur qui finissent par _{{productName}} sont ceux de notre équipe. Tu peux changer ton nom de plume une fois tous les 30 jours.

Tu peux avoir un seul compte. Si nous avons fermé un de tes comptes parce que tu n’as pas respecté les règles, tu ne peux pas en ouvrir un autre tant que l’exclusion dure, sauf si nous l’acceptons par écrit. La section 15 dit combien de temps dure une exclusion.

## 4. Tes textes restent à toi

**En bref**

- Tu gardes tous les droits sur ce que tu écris.
- Tu nous donnes une autorisation limitée et gratuite de conserver tes textes et de les montrer au public que tes paramètres permettent. Elle prend fin quand tu supprimes l’œuvre.
- Nous ne vendons et n’adaptons jamais ton œuvre. Nous ne l’utilisons jamais pour entraîner une IA, et nous ne laissons jamais personne d’autre le faire.

**Texte complet**

Ce que tu écris t’appartient. Tu gardes les droits d’auteur sur tes histoires, poèmes, pièces, essais, commentaires, messages et images. Tu gardes aussi tes droits moraux. Tu choisis le nom que porte ton œuvre, et ton œuvre reste entière.

L’autorisation que tu nous donnes. Quand tu enregistres ou publies quelque chose sur {{productName}}, tu nous donnes une licence aux conditions suivantes :

- Ce qu’elle couvre. Nous pouvons conserver ton œuvre et la montrer au public que tes paramètres permettent. Nous pouvons la montrer sur le site {{productName}} et, quand elles existeront, dans les applis {{productName}}. Nous ne pouvons la copier que dans la mesure où le fonctionnement de {{productName}} le demande. Cela veut dire notre base de données, nos sauvegardes et des caches de courte durée (des copies temporaires qui aident les pages à s’afficher plus vite).
- Les versions techniques nécessaires. Nous pouvons changer la taille des images et ajuster le texte à différents écrans. Nous pouvons montrer la carte de ton histoire (couverture, titre, résumé et nom de plume) dans les rayons, dans les listes et dans les aperçus de liens. Nous pouvons laisser les moteurs de recherche voir ce que tes paramètres et ton âge permettent. Nous pouvons mettre ton œuvre dans les fichiers que tu demandes à exporter.
- Ce qu’elle ne couvre jamais. Nous ne pouvons pas vendre ton œuvre, l’imprimer ni en faire un livre numérique. Nous ne pouvons pas la traduire, l’adapter ni la modifier. Il y a une exception. Si ton œuvre est signalée et que notre équipe de modération ne sait pas lire sa langue, une machine peut la traduire pour elle, uniquement pour qu’elle puisse décider de la suite à donner au signalement. Nous ne pouvons pas l’utiliser dans de la publicité en dehors de {{productName}}. Nous ne pouvons la donner à personne pour ses propres besoins. Nous ne pouvons pas l’utiliser, ni laisser quelqu’un l’utiliser, pour entraîner ou améliorer une IA. Si un jour nous voulons l’une de ces choses, nous te le demandons d’abord, à part et par écrit.
- Non exclusive, mondiale et gratuite. Non exclusive veut dire que tu peux publier ton œuvre partout ailleurs. Mondiale veut dire qu’on peut la voir partout où {{productName}} est ouvert. Gratuite veut dire qu’aucun de nous ne paie l’autre pour la licence.
- Les entreprises qui nous aident. Certaines entreprises hébergent et font fonctionner {{productName}} pour nous, et la Politique de confidentialité en donne la liste. Elles ne peuvent traiter ton œuvre que pour faire ce travail pour nous.
- Combien de temps elle dure. Elle prend fin quand tu supprimes l’œuvre, ou quand l’œuvre est supprimée avec ton compte. Des copies peuvent rester jusqu’à 7 jours dans les caches et jusqu’à 30 jours dans les sauvegardes. Nous gardons une copie plus longtemps dans trois cas seulement. La loi l’exige. Nous en avons besoin pour un signalement en cours, une affaire en justice ou l’injonction d’une autorité. Ou il s’agit de la copie d’un texte signalé (section 8). Dans les deux premiers cas, nous la gardons seulement tant que cela dure. La Politique de confidentialité indique combien de temps nous gardons la copie d’un texte signalé.
- Qui la détient : l’exploitant nommé sur la page Contact. Si une société reprend {{productName}} plus tard, la licence lui est transmise aux mêmes conditions.

IA et extraction automatique. Nous réservons les droits sur les textes des membres contre la fouille de textes et de données. La fouille de textes et de données veut dire l’utilisation de logiciels pour analyser de grandes quantités de texte. Nous l’indiquons dans le format lisible par machine que le droit de l’UE reconnaît, pour que les logiciels puissent aussi le lire.

Le texte des histoires des membres (leurs chapitres) est fermé à tous les robots d’IA que nous connaissons. Il ne sert jamais à entraîner une IA. Chaque entreprise qui traite ton œuvre pour nous s’engage par contrat à ne pas l’utiliser pour entraîner une IA.

Les moteurs de recherche et les outils d’IA peuvent ouvrir la page de présentation d’une histoire et les profils des membres adultes, pour qu’on puisse les trouver. La page de présentation montre le titre, le nom de plume, le résumé et les tags. Les moteurs de recherche et les outils de recherche par IA peuvent aussi lire le texte de la plupart des classiques du domaine public.

Messages des forums. Quand tu supprimes ton compte, tes messages dans les forums restent, pour que les conversations gardent leur sens. Ils s’affichent sous « Compte supprimé ». La licence sur ces messages dure tant qu’ils restent en ligne. Supprime un message avant de partir si tu veux qu’il disparaisse, ou demande-nous d’en retirer tes informations personnelles.

Ta copie. Tu peux télécharger tes histoires en fichiers Word depuis les Paramètres à tout moment. Garde ta propre copie de tout ce qui compte pour toi.

Protection contre la copie. Nous désactivons le clic droit et la copie sur le texte des chapitres. Cela rend la copie plus difficile, mais ne peut pas l’empêcher : les captures d’écran marchent toujours.

## 5. Ce que tu publies

**En bref**

- Publie seulement ce que tu as écrit ou ce que tu as le droit de partager.
- Classe chaque histoire honnêtement : Tout public, Jeunes adultes ou Adultes.
- Indique la fan fiction, la parodie et l’aide de l’IA.
- Une classification ne rend jamais permis un contenu interdit.

**Texte complet**

Tu es responsable de tout ce que tu publies, commentes, téléverses ou envoies.

Ton propre travail. Publie seulement des œuvres que tu as écrites ou que tu as le droit de partager. Les œuvres du domaine public sont permises si tu l’indiques. Les courtes citations sont permises pour une critique, une analyse, un commentaire ou une parodie, si tu nommes l’auteur et la source. Copier le texte de quelqu’un d’autre et le présenter comme le tien, c’est du plagiat, et nous le retirons.

Fan fiction. Tu peux publier de la fan fiction, de la parodie et d’autres œuvres construites sur l’univers de quelqu’un d’autre si tu respectes ces règles :

- c’est toi qui l’as écrite ;
- elle n’est pas vendue ;
- elle ne copie pas de longs passages de l’original ;
- tu l’indiques quand tu publies.

Si le titulaire des droits nous dit qu’une œuvre de fan porte atteinte à ses droits, nous suivons la section 7.

Personnes réelles. Tu peux écrire de la fiction sur de vraies personnalités publiques si tu indiques clairement que c’est de la fiction. Tu ne peux pas :

- écrire du contenu sexuel sur une personne réelle, quelle qu’elle soit ;
- mettre dans une histoire des informations privées de personnes réelles ;
- te servir de la fiction pour harceler, menacer ou ridiculiser une personne privée.

Classification. Classe chaque histoire Tout public, Jeunes adultes ou Adultes, selon son passage le plus fort. Le « i » à côté de chaque classification dit à qui elle s’adresse, et les Règles de la communauté le disent aussi. Avant l’âge d’une classification, on ne peut ni trouver ni ouvrir l’histoire, et on ne peut pas publier avec cette classification. Seuls les membres de 18 ans et plus peuvent donc lire ou publier des histoires Adultes. Si nous pensons qu’une classification est trop basse, nous la relevons et te disons pourquoi. Nous n’abaissons jamais une classification que tu as choisie. Une classification ne permet jamais ce que les Règles de la communauté interdisent.

Écrire avec l’IA. Quand tu publies, choisis « Sans IA », « IA pour chercher des idées ou faire un plan » ou « Écrite en partie par l’IA ». Il arrive que plusieurs personnes signalent qu’une histoire a été écrite par l’IA sans que ce soit indiqué. Si notre équipe de modération le confirme, l’histoire reçoit la mention « Écrite par l’IA, non indiqué » et tu reçois un avertissement. Nous n’utilisons jamais les scores des détecteurs d’IA pour décider, car ils se trompent souvent.

Images. Tu peux téléverser toute image qui ne montre aucune personne réelle et qui ne contient jamais de nudité ni de contenu sexuel. Cela vaut aussi pour les histoires Adultes. Nous pouvons vérifier les images quand elles sont téléversées, et une personne regarde chaque image signalée. Si une image montre une personne de moins de 18 ans de façon sexuelle, nous la retirons immédiatement et fermons le compte. Nous la signalons aussi là où la loi l’exige.

## 6. Ce que personne ne peut faire sur {{productName}}

**En bref**

- Ne pas enfreindre la loi, les Règles de la communauté ni les droits des autres.
- Pas de robots, d’extraction automatique, de faux comptes, de fausses lectures ni de contournement de nos limites.
- Pas de faux signalements.

**Texte complet**

Que tu aies un compte ou non, tu ne peux pas :

- publier ou envoyer quoi que ce soit d’illégal, ou d’interdit par les Règles de la communauté ;
- te faire passer pour quelqu’un d’autre, y compris notre équipe ;
- envoyer du spam ou des chaînes de messages, t’abonner en masse à des comptes, ou faire de la publicité en dehors des endroits que nous autorisons ;
- gonfler les lectures, les J’aime, les abonnements ou les rangs avec des robots, des comptes en plus ou des échanges ;
- copier, extraire, parcourir ou télécharger le contenu de {{productName}} par des moyens automatisés (les moteurs de recherche peuvent parcourir ce que nos paramètres permettent) ;
- utiliser le contenu de {{productName}} pour construire un jeu de données ou entraîner une IA ;
- contourner nos règles d’âge, nos fonctions de sécurité, les blocages, les limites de fréquence ou une suspension ;
- ouvrir un nouveau compte tant que tu es sous le coup d’une exclusion ;
- casser, surcharger, sonder ou attaquer {{productName}} ;
- essayer d’atteindre des données que tu n’as pas le droit de voir ;
- faire des signalements que tu sais faux, ou signaler la même chose encore et encore pour harceler quelqu’un.

Si tu fais des signalements faux ou répétés, nous pouvons arrêter de traiter tes signalements pendant un certain temps. Nous te disons pourquoi. Si tu trouves un problème de sécurité, écris-nous à l’adresse de contact.

## 7. Signaler une atteinte au droit d’auteur ou un plagiat

**En bref**

- Si quelqu’un a publié ton œuvre sans autorisation, dis-le-nous avec le formulaire de signalement.
- La personne qui a publié le texte peut répondre. Nous décidons selon les faits et vous le disons à tous les deux.
- Trois atteintes confirmées au droit d’auteur ferment un compte.

**Texte complet**

Si tu penses que quelque chose sur {{productName}} porte atteinte à ton droit d’auteur ou à un autre droit, utilise le formulaire de signalement. Choisis « Copié d’une œuvre publiée » si le texte vient d’un livre ou d’un article. Choisis « Droit d’auteur » pour toute autre copie de ton œuvre, et « Autre » pour tout autre droit. Dis-nous :

- qui tu es ;
- quelle œuvre est à toi ;
- où se trouve la copie sur {{productName}} ;
- pourquoi tu penses qu’elle porte atteinte à tes droits.

Nous pouvons te demander une preuve.

Nous disons à la personne qui a publié le texte ce qui a été signalé, et elle peut répondre. Si le signalement est clair et fondé, nous retirons ou masquons la copie. Nous envoyons à cette personne un exposé des motifs, c’est-à-dire un message qui dit ce que nous avons fait et pourquoi (section 8). Si elle montre que le signalement était erroné, nous remettons l’œuvre en ligne et vous le disons à tous les deux.

Chaque atteinte confirmée au droit d’auteur compte comme une sanction. Une sanction dure 12 mois. Un compte qui a trois sanctions en cours est fermé. Un seul cas grave, comme la mise en ligne d’un livre publié entier, peut fermer un compte immédiatement. Une sanction est retirée si une réponse au signalement ou une réclamation aboutit.

## 8. Comment marche la modération

**En bref**

- Une personne lit chaque signalement. Les plus graves passent en premier.
- Tout manquement peut fermer un compte immédiatement. Enfreindre la loi ou les règles de sécurité le ferme toujours.
- Pour les Règles de la communauté, nous avertissons d’habitude d’abord. Après trois sanctions, le manquement suivant ferme le compte.
- Nous ne modifions jamais tes mots, et tu sais toujours pourquoi.

**Texte complet**

C’est notre propre équipe qui modère {{productName}}, en roumain et en anglais. Nous ne faisons pas appel à des entreprises de modération extérieures. Nous n’analysons pas tes textes automatiquement. Nous agissons sur signalement. Quand quelqu’un signale quelque chose, ou quand nous ouvrons un dossier à ce sujet d’une autre façon, nous enregistrons une copie du texte tel qu’il était à ce moment-là, pour qu’une modification faite plus tard ne le cache pas. Seules les personnes de notre équipe qui ont le droit d’ouvrir le dossier peuvent voir cette copie. Si notre équipe de modération ne sait pas lire la langue d’un signalement, une machine peut le traduire pour elle. C’est toujours une personne qui décide. Tout le monde peut signaler une histoire, un chapitre, un commentaire, un profil, un espace, une discussion, un message du forum, une image ou un message privé, avec ou sans compte. Nous traitons en premier tout ce qui peut mettre un enfant en danger.

Ce que nous pouvons faire. Si quelque chose enfreint la loi, ces conditions ou les Règles de la communauté, nous pouvons :

- masquer une histoire, un chapitre ou un message, ou limiter les personnes qui peuvent le voir ;
- changer ses paramètres : où on peut le lire, si les commentaires sont ouverts, sa classification (seulement la relever) et ses mentions ;
- corriger ses détails : catégorie, tags ou langue ;
- retirer une partie illégale, ou les informations personnelles de quelqu’un. Nous coupons exactement ce passage et laissons une marque visible : « [Retiré par l’équipe de modération] » ;
- masquer une couverture (une couverture automatique s’affiche à la place) ou masquer un titre sur les pages publiques jusqu’à ce que tu le changes ;
- ajouter une note à une histoire dont nous avons confirmé qu’elle était copiée, ou la retirer ;
- t’avertir, limiter ce que tu peux faire pendant un certain temps, suspendre ton compte ou le fermer.

Comment nous choisissons. Un manquement à ces conditions ou aux Règles de la communauté peut entraîner la fermeture immédiate de ton compte, sans avertissement préalable. Ce que nous faisons d’habitude dépend du type de règle que tu n’as pas respectée.

Fermé immédiatement. Certaines règles gardent {{productName}} légal et sûr. Si tu enfreins la loi ou l’une de ces règles, nous fermons le compte immédiatement, sans avertissement. Cela concerne :

- faire du mal à un enfant, ou l’approcher à des fins sexuelles ;
- le contenu terroriste ;
- les vraies menaces de violence ;
- le partage d’images intimes de quelqu’un ;
- donner une fausse date de naissance ;
- cacher où tu te trouves à l’inscription, par exemple avec un VPN ;
- contourner une vérification de l’âge, le consentement d’un parent ou responsable légal, ou une exclusion ;
- utiliser le compte ou l’identité de quelqu’un d’autre ;
- acheter ou vendre des comptes.

Si nous devons d’abord vérifier quelque chose, par exemple une traduction, nous suspendons le compte jusqu’à la fin de la vérification.

Nous pouvons aussi prévenir la police.

Des avertissements d’abord. Les Règles de la communauté portent sur la façon dont nous nous traitons les uns les autres, sur les classifications et les mentions, sur le spam et sur l’honnêteté. Si tu ne respectes pas l’une d’elles, nous essayons d’abord de comprendre ce qui s’est passé. D’habitude, nous avançons étape par étape. Chaque étape est une sanction, et une sanction reste sur le compte pendant 12 mois :

1. Première sanction : un avertissement, et nous expliquons ce qu’il faut changer.
1. Deuxième sanction : un avertissement et une limitation de 7 jours, par exemple pas de commentaires ni de messages.
1. Troisième sanction : un avertissement et une suspension de 30 jours.
1. Après trois sanctions, le manquement suivant ferme le compte.

Un manquement grave peut faire sauter des étapes.

Ce que nous ne faisons jamais. Notre équipe ne modifie jamais tes mots, même si tu le demandes. Nous n’écrivons jamais un nouveau titre à ta place.

Nous te répondons toujours. Nous gardons une trace de chaque étape. Nous pouvons annuler chaque étape sauf une : quand nous supprimons une image qui montre des violences sexuelles sur un enfant, elle disparaît définitivement. Si nous retirons ou limitons quelque chose, ou si nous limitons ton compte, tu reçois un exposé des motifs. Il te dit :

- ce que nous avons fait ;
- les faits ;
- si un outil automatique est intervenu ;
- la règle ou la loi sur laquelle nous nous appuyons ;
- comment contester la décision.

Nous ne pouvons attendre avant de te le dire que là où la loi l’exige, par exemple pendant une enquête de police.

Les messages privés ne sont pas chiffrés de bout en bout, ce qui veut dire que nous pouvons techniquement les lire. Nous en avons besoin pour vérifier les messages signalés. Notre équipe ne lit un message privé que s’il fait partie d’un signalement ou si la loi l’exige.

Espaces. Les personnes responsables d’un espace, et celles qu’elles choisissent pour le modérer, s’occupent de leur propre espace. Dans un espace de classe, c’est la personne qui enseigne qui modère. Notre équipe de modération peut agir dans tous les espaces, et sa décision passe en premier.

Autorités. Nous exécutons une injonction de retrait de contenu terroriste dans l’heure. Si nous apprenons que la vie ou la sécurité de quelqu’un est en danger, nous pouvons prévenir la police ou les services d’urgence.

## 9. Contester une décision

**En bref**

- Tu peux nous demander de réexaminer une décision pendant six mois.
- Si tu n’es toujours pas d’accord, tu peux saisir un organe de règlement extrajudiciaire des litiges certifié ou un tribunal.

**Texte complet**

Tu peux contester toute décision sur ton contenu ou ton compte. Toute personne qui a fait un signalement peut aussi contester notre décision sur ce signalement. Tu as six mois. Utilise le lien dans notre message, ou les Paramètres. Si possible, une autre personne que celle qui a pris la première décision l’examine. Nous te disons le résultat et pourquoi. Si nous nous sommes trompés, nous annulons la mesure.

Si tu es dans l’UE, tu peux aussi porter le litige devant un organe de règlement extrajudiciaire des litiges certifié au titre du règlement sur les services numériques. Nous y participons de bonne foi. Tu peux saisir un tribunal à tout moment.

## 10. Comment nous classons et recommandons

**En bref**

- Les rayons se servent des lectures, des J’aime, des commentaires, des partages et des chapitres terminés de tout le monde.
- Un seul rayon, « Parce que tu as lu », se sert des histoires que tu as terminées. Tu peux la désactiver.
- Un sponsor ne peut jamais faire monter une histoire dans une liste.

**Texte complet**

La page Lire mélange des rayons comme Populaires, Nouveau, Terminées et Nouveautés qui montent, pour qu’on y trouve de nouvelles plumes aussi bien que des plumes connues. La place d’une histoire dans Populaires vient des lectures, des J’aime, des commentaires, des partages et du nombre de personnes qui terminent ses chapitres. L’activité récente compte plus. Nous n’utilisons jamais les votes contre, qui sont privés. Notre équipe choisit À la une cette semaine.

Un seul rayon se base sur ce que tu lis. « Parce que tu as lu » propose des histoires à partir de celles que tu as terminées. Au départ, il est activé pour les adultes et désactivé pour toute personne de moins de 18 ans. Tu peux le désactiver ou l’activer dans Paramètres › Confidentialité. « Histoires similaires » utilise seulement les totaux de ce que beaucoup de personnes ont terminé, sans noms. Les catégories et les tags que tu choisis décident quels rayons tu vois en premier, et tu peux les changer dans les Paramètres. Tu vois seulement les histoires classées pour ton âge. La page « Comment marche le classement » donne la liste de tous les signaux avec des mots simples.

## 11. Publicité et sponsors

**En bref**

- Il n’y a pas de publicité sur {{productName}} aujourd’hui.
- Si nous en ajoutons, elle sera signalée et jamais personnalisée. Elle n’apparaîtra jamais dans une histoire. Nous mettrons d’abord ces conditions à jour.

**Texte complet**

Il n’y a ni publicité ni contenu sponsorisé sur {{productName}} aujourd’hui. Si nous ajoutons de la publicité :

- nous la signalons par le mot « Publicité » ;
- nous la choisissons seulement d’après la page affichée, jamais d’après quoi que ce soit sur toi ;
- nous ne la montrons jamais dans le texte d’une histoire ni dans les espaces de classe ;
- nous ne la montrons jamais sur les pages d’inscription, de sécurité, d’aide ni sur les pages juridiques ;
- nous mettons ces conditions à jour et te prévenons avant qu’elle commence.

Les sponsors n’auront jamais leur mot à dire sur ce que nous publions, classons ou retirons.

## 12. Formules et Pro gratuit

**En bref**

- {{productName}} est gratuit. Pro est gratuit pendant un certain temps pour les premiers membres.
- Pro gratuit ne devient jamais une formule payante tout seul.
- Nous n’acceptons pas encore de paiements.

**Texte complet**

La durée de ton Pro gratuit dépend de ton inscription :

- avec un lien d’invitation, 24 mois ;
- avec une inscription au plus tard le 31 janvier 2027 (heure de Roumanie), 12 mois ;
- si les deux s’appliquent, la durée la plus longue.

Ces mois commencent le jour de l’ouverture des formules. C’est le premier jour où quelqu’un peut acheter une formule payante sur {{productName}}. Nous n’avons pas encore fixé ce jour et nous te le dirons quand ce sera fait. Si tu t’inscris après ce jour avec un lien d’invitation, les mois commencent le jour de ton inscription. La même règle s’applique si ton inscription date d’avant cette version des conditions.

Pro gratuit ne coûte rien et nous ne demandons jamais ta carte bancaire. Il ne devient jamais une formule payante tout seul. Quand il se termine, ton compte revient à la formule gratuite, sauf si tu choisis toi-même une formule payante. Nous montrons sur {{productName}} ce que Pro comprend. Nous te prévenons au moins 30 jours avant la fin de ton Pro gratuit.

Nous n’acceptons pas de paiements aujourd’hui. Tant que c’est le cas, chaque membre a toutes les fonctions Premium gratuitement. Premium veut dire ce que {{productName}} décrit comme Premium à ce moment-là. Avant d’accepter des paiements, nous ajouterons les conditions des formules payantes et nous te le dirons d’abord. Elles comprendront ton droit de rétractation de 14 jours là où la loi le donne.

## 13. Autres services et liens

Les liens dans les histoires et les messages mènent à des sites que nous ne contrôlons pas.

## 14. Quand ces conditions changent

**En bref**

- Nous prévenons au moins 30 jours avant un changement important, et tu l’acceptes avant de publier à nouveau.
- Un changement ne s’applique jamais au passé.

**Texte complet**

Nous changeons ces conditions seulement pour une bonne raison :

- un changement de la loi, ou l’injonction d’une autorité ;
- une fonction ajoutée ou retirée ;
- un changement dans la façon dont nous exploitons {{productName}}, par exemple si une société le reprend ;
- un abus ou un risque pour la sécurité que nous devons traiter ;
- pour rendre les conditions plus claires.

Pour un changement important, nous te disons sur {{productName}} et par e-mail ce qui a changé et pourquoi. Nous te prévenons au moins 30 jours avant, sauf si la loi ou un risque pour la sécurité demande d’aller plus vite. Tu peux continuer à lire, mais tu acceptes la nouvelle version avant de publier à nouveau. Si tu ne veux pas l’accepter, tu peux télécharger tes données et supprimer ton compte.

Un changement ne s’applique jamais à ce qui s’est passé avant lui. La correction d’une faute ou une formulation plus claire qui ne change pas le sens prend effet dès que nous la publions.

Tu peux lire ces conditions dans toutes les langues que {{productName}} propose. Toutes les versions ont la même valeur. Si elles diffèrent un jour, c’est la plus favorable pour toi qui s’applique. Si une version courte et le texte complet semblent se contredire, c’est le texte complet qui s’applique, et nous corrigeons la version courte.

## 15. Départ, suspension et fermeture

**En bref**

- Tu peux supprimer ton compte à tout moment, et tu as 14 jours pour changer d’avis.
- Nous pouvons suspendre ou fermer un compte qui ne respecte pas les règles (section 8), et nous te disons pourquoi.
- Les comptes inutilisés sont fermés après 5 ans.

**Texte complet**

Départ. Tu peux supprimer ton compte à tout moment depuis les Paramètres. Nous le désactivons tout de suite et le supprimons définitivement après 14 jours. Tu peux changer d’avis avant. Les sauvegardes qui le contiennent encore sont écrasées dans les 30 jours qui suivent. Nous supprimons tes histoires, tes chapitres et tes commentaires avec le compte. Tes messages dans les forums restent, sous « Compte supprimé ». Télécharge d’abord tes données et tes histoires si tu veux les garder.

Suspension. Pendant que ton compte est suspendu, tu peux toujours te connecter, lire, faire une réclamation et télécharger tes données. Tu ne peux pas publier, commenter ni envoyer de messages. Nous te disons combien de temps cela dure.

Fermeture. Si nous fermons ton compte parce que tu n’as pas respecté les règles, il reste fermé. Tu ne peux pas en ouvrir un autre tant que l’exclusion dure. Nous bloquons l’adresse e-mail que tu utilisais. Nous pouvons fermer tout nouveau compte dont nous avons des raisons sérieuses de penser qu’il est à toi. Avant de fermer un compte, nous te le disons et te laissons la possibilité de répondre. Nous ne le faisons pas quand le dommage est grave ou que la loi nous en empêche.

Combien de temps dure une exclusion. Une exclusion dure 3 ans. Les 3 ans commencent le jour où nous fermons le compte. Si tu fais une réclamation, ils commencent le jour où nous décidons de la réclamation. Si nous avons fermé le compte à cause d’une image sexuelle d’un enfant, tu ne pourras jamais en ouvrir un autre. Si nous l’avons fermé seulement parce que tu n’as pas envoyé de justificatif d’âge, l’exclusion dure 12 mois. Si tu avais moins de 18 ans au moment de l’exclusion, tu peux nous demander de mettre fin à l’exclusion plus tôt. Une personne décide et te dit pourquoi.

Une copie de tes données. Quand nous fermons ton compte, nous t’envoyons par e-mail un lien vers une copie de tes données, avec tes histoires dedans. Tu n’as pas à la demander. De ce que tu as créé, nous laissons de côté seulement ce qu’il est illégal de partager. Nous te disons ce que nous avons laissé de côté et pourquoi. La copie ne contient pas non plus les informations sur d’autres personnes, nos notes internes ni certaines données de sécurité et de protection. Elles sont absentes de tout téléchargement de données. Si la loi ou une affaire de police nous oblige à attendre, nous envoyons la copie plus tard. Si tu n’as jamais confirmé ton adresse e-mail, écris-nous depuis cette adresse et nous t’envoyons le lien. Le lien marche pendant 7 jours au plus. S’il ne marche plus, demande-nous-en un nouveau.

Ce que nous supprimons. Nous supprimons les histoires et tout le reste du compte fermé 12 mois après le début de l’exclusion. Nous t’écrivons par e-mail 30 jours avant. Nous les supprimons plus tôt, 30 jours après la fermeture du compte, dans deux cas. Soit nous avons de bonnes raisons de penser que tu n’as pas l’âge de t’inscrire dans ton pays, soit un parent ou responsable légal doit donner son accord et ne l’a pas fait. Nous t’envoyons d’abord la copie. Tu peux nous demander de les supprimer plus tôt. Nous t’envoyons alors d’abord la copie, et nous les supprimons dans le mois qui suit ta demande. Tant qu’une réclamation, une affaire ou l’injonction d’une autorité est en cours, nous attendons pour les éléments concernés. Une fois que nous avons supprimé quelque chose, nous ne pouvons pas le récupérer, même si ta réclamation aboutit. La Politique de confidentialité dit ce que nous gardons.

Les comptes que personne n’utilise. Si personne ne se connecte à un compte pendant 5 ans, nous le fermons et le supprimons. Nous envoyons d’abord les e-mails décrits dans la Politique de confidentialité. Nous gardons ensuite ses histoires, ses chapitres et son Story Atlas (pas les images) dans une archive privée pendant 5 ans de plus. Personne ne lit l’archive. Pour récupérer les histoires, ouvre un nouveau compte avec la même adresse e-mail et prouve que l’ancien était à toi. Si tu supprimes toi-même ton compte, nous n’archivons rien.

Si nous fermons {{productName}}, nous te le disons au moins 60 jours avant, pour que tu puisses télécharger tes données et tes histoires.

Si un membre meurt. Un membre de sa famille ou la personne chargée de sa succession peut nous écrire. Nous fermons le compte et, là où la loi le permet, nous lui disons comment les histoires peuvent être conservées.

Ce qui reste après la fin. Les sections 4 (pour les messages de forum qui restent en ligne), 7, 9, 16 et 17 continuent de s’appliquer après la fin du contrat.

## 16. Notre responsabilité

**En bref**

- Nous travaillons pour que {{productName}} reste sûr et disponible, mais il peut parfois tomber en panne.
- Nous sommes responsables du dommage que nous causons, comme le dit la loi. Tu gardes tes droits de consommateur.
- Certains classiques sont des documents historiques que nous n’approuvons pas. Tu choisis de les ouvrir et tu réponds de ce que tu en fais.

**Texte complet**

Nous travaillons pour que {{productName}} reste sûr, privé et disponible, et pour respecter ces conditions. Nous ne pouvons pas promettre qu’il sera toujours disponible ou sans erreur. Nous pouvons changer ou retirer des fonctions. Si nous en retirons une dont tu as besoin, nous te le disons suffisamment à l’avance.

La loi donne aux consommateurs une garantie légale pour les services numériques, et tu la gardes. Si {{productName}} ne marche pas comme ces conditions le décrivent, nous le réparons. Tu as aussi les autres recours que la loi prévoit.

Nous sommes responsables du dommage prévisible que nous causons en ne respectant pas ces conditions ou la loi. Rien dans ces conditions ne limite :

- notre responsabilité en cas de décès ou de dommage corporel ;
- notre responsabilité pour un dommage causé volontairement ou par une faute lourde ;
- tout droit que tu as en tant que consommateur et que la loi ne nous permet pas de limiter.

Nous ne sommes pas responsables de ce que les autres publient. Nous agissons en revanche sur les signalements, comme ces conditions l’expliquent.

Documents historiques de la bibliothèque. Certains classiques de la bibliothèque sont des documents historiques qui expriment des idées que nous rejetons. C’est le cas, par exemple, d’écrits politiques extrémistes d’extrême droite ou d’extrême gauche. Nous les hébergeons seulement pour qu’on puisse étudier et comprendre l’histoire. Les héberger ne veut pas dire que nous sommes d’accord avec eux ni que nous les recommandons.

- Classification Adultes : ces œuvres sont classées Adultes.
- Confirmation obligatoire : tu dois confirmer un avis avant de les lire.
- Limites légales : elles sont masquées dans les pays où la loi les interdit.
- Ta responsabilité : les lire est ton choix, et tu es responsable de ce que tu fais de ce que tu lis. Dans la mesure où la loi le permet, nous ne sommes pas responsables des opinions, des choix ou des actes des personnes qui les lisent. Nous gardons toute responsabilité que la loi ne nous permet pas de limiter (voir plus haut).

## 17. Réclamations, droit applicable et tribunaux

**En bref**

- Parle-nous-en d’abord. Nous répondons en roumain ou en anglais.
- Le droit suédois s’applique, mais tu gardes la protection des consommateurs du pays où tu habites et tu peux y saisir un tribunal.

**Texte complet**

Si quelque chose ne va pas, dis-le-nous d’abord par la page Nous contacter ou à l’adresse de contact. Pour les décisions sur un contenu ou un compte, utilise la procédure de réclamation de la section 9.

Si la façon dont nous avons traité une réclamation ne te satisfait pas, tu peux t’adresser :

- à Allmänna reklamationsnämnden (ARN, la commission suédoise des litiges de consommation), ou à l’organisme de consommation de ton lieu de résidence ;
- à Konsumentverket (l’autorité suédoise de la consommation), ou à l’autorité de la consommation de ton lieu de résidence, par exemple l’ANPC en Roumanie ;
- à la PTS (appelée Digitaliseringsmyndigheten à partir du 1er janvier 2027), l’autorité suédoise qui surveille les plateformes en ligne, ou au coordinateur pour les services numériques de ton propre pays de l’UE, par exemple l’ANCOM en Roumanie.

Le droit suédois régit ces conditions. Où que tu habites, dans l’UE ou ailleurs, tu gardes la protection des lois de consommation impératives de ton pays. Tu peux y saisir un tribunal. Nous ne demandons jamais aux consommateurs de renoncer au droit de saisir un tribunal ou de se joindre à une action de groupe.

Si un tribunal juge qu’une partie de ces conditions n’est pas valable, le reste s’applique toujours. Si nous ne faisons pas appliquer une clause tout de suite, nous pouvons encore le faire plus tard.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'es', $legal_text$Condiciones de uso$legal_text$,
  $legal_text$## En resumen

- Este es el acuerdo entre tú y {{operatorName}}, el fundador que lleva {{productName}}.
- Da tu fecha de nacimiento real al registrarte. Si resulta ser falsa, cerramos la cuenta.
- Lo que escribes sigue siendo tuyo. Nos das un permiso limitado y gratuito para mostrarlo, que termina cuando lo eliminas. Nunca lo usamos para entrenar IA.
- Clasifica tus historias con honestidad y respeta las Normas de la comunidad.
- Una persona lee cada denuncia. Podemos ocultar o limitar contenido o quitar una parte ilícita, pero nunca cambiamos tus palabras, y siempre te decimos por qué.
- Puedes reclamar contra cualquier decisión, y conservas todos los derechos que la ley te da como consumidor.

## En qué creemos

Lo que se escribe es de quien lo escribe. En {{productName}}, cualquiera puede escribir, encontrar lectores y hablar de historias. Nadie tiene que renunciar a su obra, dejarse rastrear ni sentirse en peligro para hacerlo. Estas condiciones dicen qué hacemos, qué no hacemos nunca y qué te pedimos.

## 1. Este acuerdo

**En resumen**

- Estas condiciones, la Política de privacidad y las Normas de la comunidad son un solo acuerdo.
- Las aceptas al crear una cuenta. Quienes visitan el sitio y solo leen aceptan las partes sobre el uso del sitio.

**Texto completo**

Estas condiciones son el acuerdo entre tú y {{operatorName}} (“nosotros”), que lleva {{productName}} como particular. Si más adelante una empresa se hace cargo de {{productName}}, te lo diremos antes de que lo haga. El acuerdo pasa entonces a la empresa con las mismas condiciones. Nuestros datos de contacto están en la página de contacto.

La Política de privacidad y las Normas de la comunidad forman parte de este acuerdo. Algunas funciones tienen sus propias reglas, por ejemplo un concurso o un espacio de clase. Te mostramos esas reglas antes de que uses la función. Se suman a estas condiciones. Nunca te quitan un derecho que te dan estas condiciones.

Si lees {{productName}} sin una cuenta, también se te aplican las secciones 6, 7, 8 y 16.

## 2. Quién puede registrarse

**En resumen**

- La edad mínima para registrarse depende del país en el que vives. La lista “Edades por país”, debajo de estas condiciones, la muestra.
- Te pedimos tu fecha de nacimiento completa. Tiene que ser verdadera. Nadie más en {{productName}} la ve.
- En el Reino Unido, Australia y Brasil, Didit también comprueba tu edad al registrarte. Solo guardamos el resultado.
- Si tu fecha de nacimiento resulta ser falsa, cerramos la cuenta.
- Si no llegas a la edad que tu país fija para dar el consentimiento (16 años en Rumania), tu madre, padre o tutor legal también tiene que decir que sí.

**Texto completo**

Edad. La edad mínima para registrarse depende del país en el que vives. “Edades por país”, debajo de estas condiciones, enumera todas las reglas que aplicamos. Si no llegas a la edad para registrarte, no puedes hacerlo, y no guardamos nada de lo que escribiste. Puedes volver a intentarlo cuando tengas la edad suficiente.

Tu país. No te preguntamos en qué país vives. Lo vemos por tu conexión cuando creas tu cuenta. Después aplicamos a tu cuenta las reglas de ese país. Si te mudas, o si nos equivocamos de país, dínoslo a través de Contáctanos.

No ocultes dónde estás al crear tu cuenta, por ejemplo con una VPN. Si lo haces, puede que apliquemos las reglas del país equivocado. Eso es responsabilidad tuya, no nuestra. De todos modos tienes que respetar las reglas de edad del país en el que vives. Podemos cerrar tu cuenta si descubrimos que ocultaste dónde estabas, con una VPN o de otra forma.

Fuera del Reino Unido, Australia y Brasil, sabemos tu edad por tu fecha de nacimiento. Las protecciones para menores de 18 años de estas condiciones y de las Normas de la comunidad se aplican según la fecha que das.

Tu fecha de nacimiento. Al registrarte, te pedimos tu fecha de nacimiento completa. La usamos para aplicar las reglas de edad el día que corresponde. Estas reglas deciden:

- qué historias puedes ver;
- cuándo se aplican las protecciones para menores de 18 años;
- si tu madre, padre o tutor legal tiene que estar de acuerdo, donde tu país lo exige.

Nadie más en {{productName}} puede ver tu fecha de nacimiento, tu edad ni el resultado de ninguna verificación. No puedes cambiar tu fecha de nacimiento por tu cuenta. Si te equivocaste, escríbenos. La corregimos cuando tenemos la seguridad de que la nueva fecha es correcta.

Tu fecha de nacimiento tiene que ser verdadera. Una fecha de nacimiento falsa incumple estas condiciones. A veces tenemos buenas razones para pensar que una fecha es falsa, por ejemplo por:

- una denuncia;
- algo que publicaste;
- algo que nos dijiste.

Entonces podemos pedirte una prueba de edad, y una persona de nuestro equipo la revisa. Mientras la revisamos, solo puedes leer. Cerramos la cuenta si la fecha era falsa, o si no envías una prueba de edad en 14 días. Se aplican entonces las reglas de cierre de la sección 15. Si envías la prueba más tarde y muestra que la fecha era verdadera, volvemos a abrir la cuenta.

¿Tienes a tu cargo a un menor, como madre, padre o tutor legal? Si crees que se registró con una fecha de nacimiento falsa, escríbenos y actuaremos.

La verificación de edad en el Reino Unido, Australia y Brasil. La ley de estos países pide a las plataformas que comprueben la edad de forma adecuada. Por eso, si te registras desde uno de ellos, Didit comprueba tu edad al crear la cuenta. Te haces una selfie rápida en la página de Didit. Didit estima tu edad a partir de ella.

Solo guardamos el resultado (por ejemplo “18 años o más”), cómo se hizo la verificación y cuándo. Nunca recibimos la foto. Hasta que se supera una verificación, solo puedes leer.

A veces la estimación no coincide con la fecha de nacimiento que diste. Nunca cerramos una cuenta solo por la estimación. Abrimos una solicitud de ayuda y te pedimos una prueba de edad. Envía el documento entero, no una copia tapada ni recortada. Una persona de nuestro equipo lo revisa. La Política de privacidad lo explica en “Prueba de edad”.

Eliminamos la cuenta si no se supera ninguna verificación en 14 días y no has enviado una prueba de edad. Si has escrito algo en {{productName}}, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. Podemos agregar la verificación en más países cuando su ley lo exija. Avisaremos primero a los miembros de allí.

Los 14 días para la verificación de edad empiezan cuando te registras. Empiezan de nuevo si te mudas a un país donde la ley pide la verificación, o cuando te pedimos una prueba de edad. Si es tu madre, padre o tutor legal quien envía la prueba, esperamos hasta que caduque su enlace.

Si no llegas a la edad que tu país fija para dar el consentimiento. En cada país hay una edad por debajo de la cual tu madre, padre o tutor legal también tiene que decir que sí. Es de 16 años en Rumania, 13 en el Reino Unido y 14 en Quebec. Es de 16 en cualquier país que no aparezca en nuestra tabla.

Nos das el correo electrónico de tu madre, padre o tutor legal y le enviamos un enlace. Hasta que esté de acuerdo, solo puedes leer. Si dice que no, o no responde en 14 días, eliminamos la cuenta y sus datos, y te lo decimos. Si no responde y has escrito algo en {{productName}}, primero te enviamos un correo y esperamos al menos 7 días después de ese correo. Tu madre, padre o tutor legal acepta estas condiciones junto contigo.

Miembros que se registraron antes del 12 de diciembre de 2026. La próxima vez que inicies sesión, te pedimos tu fecha de nacimiento completa. También te pedimos que confirmes tu correo electrónico, si no lo has hecho. Hasta que las dos cosas estén hechas, puedes leer, pero no publicar, comentar ni enviar mensajes.

Iniciar sesión con Google, Microsoft o Discord. Estos servicios no nos dicen qué edad tienes, así que la fecha de nacimiento y, donde corresponda, la verificación de edad se aplican igual.

Docentes. Las personas adultas pueden recibir el distintivo Docente una vez que su escuela haya firmado un acuerdo con nosotros. Nuestro equipo comprueba que dan clases allí y elimina cualquier prueba que envíen. Esta regla es para los distintivos nuevos. El distintivo te permite crear espacios de clase. No es una comprobación de antecedentes.

## 3. Tu cuenta

**En resumen**

- Una persona, una cuenta. No le des tu contraseña a nadie.
- Avísanos de inmediato si otra persona entra en tu cuenta.
- Las cuentas del equipo están separadas y no se pueden usar como cuentas de miembro.

**Texto completo**

Tu cuenta es solo para ti. No la compartas, no la vendas ni dejes que nadie más la use. Usa un correo electrónico al que tengas acceso, porque lo usamos para mantener segura tu cuenta. Si pierdes ese correo, puede que no podamos devolverte la cuenta.

Mantén segura tu contraseña y usa una distinta de las de tus otras cuentas. Si crees que otra persona entró, cambia tu contraseña, cierra la sesión en todas partes desde Configuración y avísanos. No te haremos responsable de lo que alguien haya hecho después de que nos dijeras que entró.

Eliges un nombre de usuario y puedes agregar un seudónimo. Los dos tienen que respetar las Normas de la comunidad y no pueden hacerse pasar por otra persona, incluido nuestro equipo. Los nombres de usuario que terminan en _{{productName}} son de nuestro equipo. Puedes cambiar tu seudónimo una vez cada 30 días.

Puedes tener una sola cuenta. Si cerramos una cuenta tuya por incumplir las normas, no puedes abrir otra mientras dure la expulsión, a menos que lo aceptemos por escrito. La sección 15 dice cuánto dura una expulsión.

## 4. Lo que escribes sigue siendo tuyo

**En resumen**

- Conservas todos los derechos sobre lo que escribes.
- Nos das un permiso limitado y gratuito para guardarlo y mostrarlo a los lectores que tu configuración permite. Termina cuando eliminas la obra.
- Nunca vendemos ni adaptamos tu obra. Nunca la usamos para entrenar IA, y nunca dejamos que nadie más lo haga.

**Texto completo**

Lo que escribes es tuyo. Conservas los derechos de autor de tus historias, poemas, obras de teatro, ensayos, comentarios, mensajes e imágenes. También conservas tus derechos morales. Eliges el nombre que lleva tu obra, y tu obra se mantiene íntegra.

El permiso que nos das. Cuando guardas o publicas algo en {{productName}}, nos das una licencia con estas condiciones:

- Qué cubre. Podemos guardar tu obra y mostrarla a los lectores que tu configuración permite. Podemos mostrarla en el sitio web de {{productName}} y, cuando existan, en las aplicaciones de {{productName}}. Solo podemos copiarla en la medida en que lo necesita el funcionamiento de {{productName}}. Eso significa nuestra base de datos, nuestras copias de seguridad y las cachés de corta duración (copias temporales que ayudan a que las páginas carguen más rápido).
- Las versiones técnicas que esto necesita. Podemos cambiar el tamaño de las imágenes y ajustar el texto a distintas pantallas. Podemos mostrar la tarjeta de tu historia (portada, título, sinopsis y seudónimo) en estantes, en listas y en vistas previas de enlaces. Podemos dejar que los buscadores vean lo que permiten tu configuración y tu edad. Podemos incluir tu obra en los archivos de exportación que pidas.
- Qué no cubre nunca. No podemos vender tu obra, imprimirla ni hacer un libro electrónico con ella. No podemos traducirla, adaptarla ni modificarla. Hay una excepción. Si alguien denuncia tu obra y nuestro equipo de moderación no puede leer el idioma, una máquina puede traducírsela, solo para que pueda decidir sobre la denuncia. No podemos usarla en publicidad fuera de {{productName}}. No podemos dársela a nadie para que la use con sus propios fines. No podemos usarla, ni dejar que nadie la use, para entrenar o mejorar IA. Si alguna vez queremos algo de esto, te lo pedimos antes, por separado y por escrito.
- No exclusiva, mundial y gratuita. No exclusiva significa que puedes publicar tu obra en cualquier otro lugar. Mundial significa que los lectores pueden verla dondequiera que {{productName}} esté abierto. Gratuita significa que ni tú ni nosotros pagamos por la licencia.
- Empresas que nos ayudan. Algunas empresas alojan y hacen funcionar {{productName}} para nosotros, y la Política de privacidad las enumera. Solo pueden tratar tu obra para hacer ese trabajo para nosotros.
- Cuánto dura. Termina cuando eliminas la obra, o cuando la obra se elimina con tu cuenta. Pueden quedar copias en cachés hasta 7 días y en copias de seguridad hasta 30 días. Solo conservamos una copia más tiempo en tres casos: cuando la ley lo exige, cuando la necesitamos para una denuncia abierta, un procedimiento judicial o la orden de una autoridad, o cuando es la copia de un texto denunciado (sección 8). En los dos primeros casos la conservamos solo mientras dure eso. La Política de privacidad dice cuánto tiempo conservamos la copia de un texto denunciado.
- Quién la tiene: el responsable indicado en la página de contacto. Si más adelante una empresa se hace cargo de {{productName}}, la licencia pasa a ella con las mismas condiciones.

IA y extracción de datos. Reservamos los derechos sobre los textos de los miembros frente a la minería de textos y datos. La minería de textos y datos es el uso de programas para analizar grandes cantidades de texto. Lo declaramos en el formato legible por máquina que reconoce el derecho de la UE, para que los programas también puedan leerlo.

El texto de las historias de los miembros (sus capítulos) está cerrado para todos los rastreadores de IA que conocemos. Nunca se usa para entrenar IA. Toda empresa que trata tu obra para nosotros está obligada por contrato a no usarla para entrenar IA.

Los buscadores y las herramientas de IA pueden abrir la página principal de una historia y los perfiles de los miembros adultos, para que la gente pueda encontrarlos. La página principal muestra el título, el seudónimo de quien escribe, la sinopsis y las etiquetas. Los buscadores y las herramientas de búsqueda con IA también pueden leer el texto de la mayoría de los clásicos de dominio público.

Mensajes en los foros. Cuando eliminas tu cuenta, tus mensajes en los foros se quedan para que las conversaciones se sigan entendiendo, con el nombre “Cuenta eliminada”. La licencia de esos mensajes dura mientras sigan publicados. Elimina un mensaje antes de irte si quieres que desaparezca, o pídenos que quitemos de él tus datos personales.

Tu copia. Puedes descargar tus historias en Word desde Configuración en cualquier momento. Guarda tu propia copia de todo lo que te importe.

Protección contra copias. Desactivamos el clic derecho y la copia en el texto de los capítulos. Eso hace más difícil copiar, pero no puede impedirlo: las capturas de pantalla siguen funcionando.

## 5. Lo que publicas

**En resumen**

- Publica solo lo que escribiste tú o lo que tienes permiso para compartir.
- Clasifica cada historia con honestidad: Todo público, Jóvenes adultos o Adultos.
- Indica si es fan fiction o parodia y si te ayudó la IA.
- Una clasificación nunca hace que se permita un contenido prohibido.

**Texto completo**

Eres responsable de todo lo que publicas, comentas, subes o envías.

Tu propia obra. Publica solo obras que escribiste tú, u obras que tienes derecho a compartir. Las obras de dominio público están bien si lo dices. Las citas cortas están bien para reseñas, críticas, comentarios o parodias, si nombras al autor y la fuente. Copiar lo que escribió otra persona y hacerlo pasar por tuyo es plagio, y lo retiramos.

Fan fiction. Puedes publicar fan fiction, parodias y otras obras basadas en el mundo de otra persona si cumples estas reglas:

- el texto es tuyo;
- no se vende;
- no copia fragmentos largos del original;
- lo indicas al publicar.

Si el titular de unos derechos nos dice que una obra de fans los vulnera, seguimos la sección 7.

Personas reales. Puedes escribir ficción sobre figuras públicas reales si indicas claramente que es ficción. No puedes:

- escribir contenido sexual sobre ninguna persona real;
- poner información privada de personas reales en una historia;
- usar la ficción para acosar, amenazar o ridiculizar a un particular.

Clasificaciones. Clasifica cada historia como Todo público, Jóvenes adultos o Adultos, según su parte más fuerte. La “i” junto a cada clasificación dice para quién es, y también lo dicen las Normas de la comunidad. Los lectores que no llegan a la edad de una clasificación no pueden encontrar ni abrir la historia, y quienes escriben y no llegan a esa edad no pueden publicar con ella. Así que solo los miembros de 18 años o más pueden leer o publicar historias para Adultos. Si creemos que una clasificación es demasiado baja, la subimos y te decimos por qué. Nunca bajamos una clasificación que elegiste. Una clasificación nunca permite algo que prohíben las Normas de la comunidad.

Escribir con IA. Al publicar, elige “Sin IA”, “IA para buscar ideas o hacer el esquema” o “Escrita en parte con IA”. A veces varios lectores denuncian que una historia la escribió una IA y que no se declaró. Si nuestro equipo de moderación lo confirma, la historia recibe la etiqueta “Escrita con IA, sin declararlo” y tú recibes una advertencia. Nunca usamos las puntuaciones de los detectores de IA para decidir, porque se equivocan a menudo.

Imágenes. Puedes subir cualquier imagen que no muestre a una persona real y que nunca contenga desnudos ni contenido sexual. Esto vale también para las historias para Adultos. Podemos revisar las imágenes cuando se suben, y una persona mira cada imagen que se denuncia. Si una imagen muestra a alguien menor de 18 años de forma sexual, la retiramos de inmediato y cerramos la cuenta. También la denunciamos ante las autoridades donde la ley lo exige.

## 6. Lo que nadie puede hacer en {{productName}}

**En resumen**

- No incumplas la ley, las Normas de la comunidad ni los derechos de otras personas.
- No uses bots, extracción automática, cuentas falsas ni lecturas falsas, y no te saltes nuestros límites.
- No hagas denuncias falsas.

**Texto completo**

Tengas o no una cuenta, no puedes:

- publicar ni enviar nada ilegal, ni nada que prohíban las Normas de la comunidad;
- hacerte pasar por otra persona, incluido nuestro equipo;
- enviar spam o mensajes en cadena, seguir cuentas en masa ni hacer publicidad fuera de los lugares que permitimos;
- inflar lecturas, me gusta, seguidores o niveles con bots, cuentas adicionales o intercambios;
- copiar, extraer, rastrear ni descargar contenido de {{productName}} por medios automáticos (los buscadores pueden rastrear lo que permite nuestra configuración);
- usar contenido de {{productName}} para crear un conjunto de datos o entrenar IA;
- saltarte nuestras reglas de edad, funciones de seguridad, bloqueos, límites de frecuencia o una suspensión;
- abrir una cuenta nueva mientras dure tu expulsión;
- dañar, sobrecargar, sondear o atacar {{productName}};
- intentar acceder a datos que no tienes permiso para ver;
- hacer denuncias que sabes que son falsas, ni denunciar lo mismo una y otra vez para acosar a alguien.

Si haces denuncias falsas o repetidas, podemos dejar de atender tus denuncias por un tiempo. Te decimos por qué. Si encuentras un problema de seguridad, avísanos en la dirección de contacto.

## 7. Avisos de derechos de autor y plagio

**En resumen**

- Si alguien publicó tu obra sin permiso, dínoslo con el formulario de denuncia.
- Quien la publicó puede responder. Decidimos según los hechos y se lo decimos a las dos partes.
- Tres infracciones confirmadas de derechos de autor cierran una cuenta.

**Texto completo**

Si crees que algo en {{productName}} vulnera tus derechos de autor u otro derecho, usa el formulario de denuncia. Elige “Copiado de una obra publicada” si el texto viene de un libro o de un artículo. Elige “Derechos de autor” para cualquier otra copia de tu obra, y “Otro motivo” para cualquier otro derecho. Dinos:

- quién eres;
- cuál es tu obra;
- dónde está la copia en {{productName}};
- por qué crees que vulnera tus derechos.

Podemos pedirte una prueba.

Le decimos a quien publicó el texto qué se denunció, y puede responder. Si el aviso es claro y está bien fundado, retiramos u ocultamos la copia. Le enviamos una declaración de motivos, que es un mensaje que dice qué hicimos y por qué (sección 8). Si demuestra que el aviso era incorrecto, volvemos a poner la obra y se lo decimos a las dos partes.

Cada infracción confirmada de derechos de autor es una falta. Una falta dura 12 meses. Una cuenta con tres faltas vigentes se cierra. Un solo caso grave, como subir un libro publicado entero, puede cerrar una cuenta de inmediato. Una falta se quita si prospera una respuesta al aviso o una reclamación.

## 8. Cómo funciona la moderación

**En resumen**

- Una persona lee cada denuncia. Las más graves van primero.
- Cualquier incumplimiento puede cerrar una cuenta de inmediato. Incumplir la ley o las normas de seguridad la cierra siempre.
- Con las Normas de la comunidad, normalmente primero advertimos. Después de tres faltas, el siguiente incumplimiento cierra la cuenta.
- Nunca editamos tus palabras, y siempre te decimos por qué.

**Texto completo**

Nuestro propio equipo modera {{productName}}, en rumano y en inglés. No usamos empresas de moderación externas. No analizamos de forma automática lo que escribes. Actuamos a partir de las denuncias. Cuando alguien denuncia algo, o cuando abrimos un caso sobre ello de otra manera, guardamos una copia del texto tal como estaba en ese momento, para que un cambio posterior no lo oculte. Solo las personas del equipo que pueden abrir el caso pueden ver esa copia. Si nuestro equipo de moderación no puede leer el idioma de una denuncia, una máquina puede traducírsela. Siempre decide una persona. Cualquiera puede denunciar una historia, un capítulo, un comentario, un perfil, un espacio, un hilo, un mensaje del foro, una imagen o un mensaje privado, con o sin cuenta. Primero atendemos todo lo que pueda poner en riesgo a un menor.

Qué podemos hacer. Si algo incumple la ley, estas condiciones o las Normas de la comunidad, podemos:

- ocultar una historia, un capítulo o un mensaje, o limitar quién puede verlo;
- cambiar su configuración: dónde se puede leer, si los comentarios están activados, su clasificación (solo subirla) y sus avisos;
- corregir sus datos: categoría, etiquetas o idioma;
- quitar una parte ilícita, o los datos personales de alguien. Cortamos exactamente ese fragmento y dejamos una marca visible, “[Retirado por el equipo de moderación]”;
- ocultar una portada (en su lugar se ve una portada automática) u ocultar un título en las pantallas públicas hasta que lo cambies;
- agregar una nota a una historia que confirmamos que fue copiada, o retirarla;
- advertirte, limitar lo que puedes hacer por un tiempo, suspender tu cuenta o cerrarla.

Cómo elegimos. Incumplir estas condiciones o las Normas de la comunidad puede llevar al cierre inmediato de tu cuenta, sin advertencia previa. Lo que hacemos normalmente depende del tipo de norma que incumpliste.

Cierre inmediato. Algunas normas mantienen {{productName}} legal y seguro. Si incumples la ley o una de esas normas, cerramos la cuenta de inmediato, sin advertencia. Esto incluye:

- hacer daño a un menor, o acercarse a él con fines de abuso sexual (grooming);
- contenido terrorista;
- amenazas reales de violencia;
- compartir imágenes íntimas de otra persona;
- dar una fecha de nacimiento falsa;
- ocultar dónde estás al registrarte, por ejemplo con una VPN;
- saltarse una verificación de edad, el consentimiento de la madre, el padre o el tutor legal, o una expulsión;
- usar la cuenta o la identidad de otra persona;
- comprar o vender cuentas.

Si antes tenemos que comprobar algo, por ejemplo una traducción, suspendemos la cuenta hasta haberlo comprobado.

También podemos avisar a la policía.

Primero, advertencias. Las Normas de la comunidad tratan de cómo nos comportamos entre nosotros, de las clasificaciones y los avisos, del spam y del juego limpio. Si incumples una de ellas, primero intentamos entender qué pasó. Normalmente vamos paso a paso. Cada paso es una falta, y una falta se queda en la cuenta durante 12 meses:

1. Primera falta: una advertencia, y te explicamos qué cambiar.
1. Segunda falta: una advertencia y un límite de 7 días, por ejemplo sin comentarios ni mensajes.
1. Tercera falta: una advertencia y una suspensión de 30 días.
1. Después de tres faltas, el siguiente incumplimiento cierra la cuenta.

Un incumplimiento grave puede saltarse pasos.

Lo que nunca hacemos. Nuestro equipo nunca edita tus palabras, ni siquiera si lo pides. Nunca escribimos un título nuevo por ti.

Siempre te lo decimos. Registramos cada paso. Podemos deshacer todos los pasos menos uno: cuando eliminamos una imagen que muestra abuso sexual infantil, desaparece para siempre. Si retiramos o limitamos algo, o limitamos tu cuenta, recibes una declaración de motivos. Te dice:

- qué hicimos;
- los hechos;
- si intervino una herramienta automática;
- la norma o la ley en la que nos basamos;
- cómo impugnar la decisión.

Solo podemos tardar en decírtelo cuando la ley lo exige, por ejemplo durante una investigación policial.

Los mensajes privados no están cifrados de extremo a extremo, lo que significa que técnicamente podemos leerlos. Lo necesitamos para revisar los mensajes denunciados. El equipo solo lee un mensaje privado cuando forma parte de una denuncia o cuando la ley lo exige.

Espacios. Quienes dirigen un espacio y las personas que eligen para moderar cuidan de su propio espacio, y los docentes moderan sus espacios de clase. Nuestro equipo de moderación puede actuar en cualquier espacio, y su decisión va primero.

Autoridades. Cumplimos una orden de retirar contenido terrorista en el plazo de una hora. Si sabemos que la vida o la seguridad de alguien está en riesgo, podemos avisar a la policía o a los servicios de emergencia.

## 9. Reclamar contra una decisión

**En resumen**

- Puedes pedirnos que lo revisemos de nuevo en un plazo de seis meses.
- Si sigues sin estar de acuerdo, puedes acudir a un órgano extrajudicial certificado o a un tribunal.

**Texto completo**

Puedes reclamar contra cualquier decisión sobre tu contenido o tu cuenta. Quien denunció algo también puede reclamar contra nuestra decisión sobre su denuncia. Tienes seis meses. Usa el enlace de nuestro mensaje, o Configuración. Cuando es posible, lo revisa una persona del equipo de moderación que no tomó la primera decisión. Te decimos el resultado y por qué. Si nos equivocamos, deshacemos el paso.

Si estás en la UE, también puedes llevar el litigio a un órgano de resolución extrajudicial de litigios certificado según el Reglamento de Servicios Digitales. Participamos de buena fe. Puedes acudir a un tribunal en cualquier momento.

## 10. Cómo ordenamos y recomendamos

**En resumen**

- Los estantes usan las lecturas, los me gusta, los comentarios, las veces que se comparte y los capítulos terminados de todos.
- Un estante, “Porque leíste”, usa las historias que terminaste. Puedes desactivarlo.
- Los patrocinadores nunca pueden hacer que una historia suba en una lista.

**Texto completo**

La página Leer mezcla estantes como Populares, Nuevas, Terminadas y Nuevas voces, para que los lectores encuentren tanto a quienes empiezan como a los más leídos. El lugar de una historia en Populares depende de las lecturas, los me gusta, los comentarios, las veces que se comparte y cuántos lectores terminan sus capítulos. La actividad reciente cuenta más. Nunca usamos los votos en contra, que son privados. Nuestro equipo elige lo Destacado de la semana.

Solo un estante se basa en lo que lees. “Porque leíste” sugiere historias a partir de las que terminaste. Al principio está activado para los adultos y desactivado para cualquier menor de 18 años. Puedes activarlo o desactivarlo en Configuración › Privacidad. “Historias parecidas” usa solo totales de lo que terminaron muchos lectores, sin nombres. Las categorías y etiquetas que eliges deciden qué estantes ves primero, y puedes cambiarlas en Configuración. Solo ves historias clasificadas para tu edad. La página “Cómo funciona el orden” enumera cada señal con palabras sencillas.

## 11. Publicidad y patrocinadores

**En resumen**

- Hoy no hay publicidad en {{productName}}.
- Si la agregamos, la señalaremos y nunca la personalizaremos. Nunca aparecerá dentro de una historia. Antes actualizaremos estas condiciones.

**Texto completo**

Hoy no hay publicidad ni contenido patrocinado en {{productName}}. Si agregamos publicidad:

- la señalamos como “Publicidad”;
- la elegimos solo por la página que está en pantalla, nunca por nada sobre ti;
- nunca la mostramos dentro del texto de una historia ni en los espacios de clase;
- nunca la mostramos en las páginas de registro, seguridad, legales y de ayuda;
- actualizamos estas condiciones y te lo decimos antes de que empiece.

Los patrocinadores nunca podrán opinar sobre lo que publicamos, ordenamos o retiramos.

## 12. Planes y Pro gratis

**En resumen**

- {{productName}} es gratis. Pro es gratis durante un tiempo para los primeros miembros.
- Pro gratis nunca se convierte por sí solo en un plan de pago.
- Todavía no aceptamos pagos.

**Texto completo**

El tiempo que tienes Pro gratis depende de cómo te registraste:

- si te registraste con un enlace de invitación, 24 meses;
- si te registras a más tardar el 31 de enero de 2027 (hora de Rumania), 12 meses;
- si se cumplen las dos cosas, el plazo más largo.

Estos meses empiezan el día en que abran los planes. Es el primer día en que alguien pueda comprar un plan de pago en {{productName}}. Todavía no hemos fijado ese día y te lo diremos cuando lo hagamos. Si te registras después de ese día con un enlace de invitación, los meses empiezan el día en que te registras. La misma regla se aplica si te registraste antes de esta versión de las condiciones.

Pro gratis no cuesta nada y nunca te pedimos la tarjeta. Nunca se convierte por sí solo en un plan de pago. Cuando termina, tu cuenta vuelve al plan gratis, a menos que tú elijas un plan de pago. En {{productName}} mostramos qué incluye Pro. Te avisamos al menos 30 días antes de que termine tu Pro gratis.

Hoy no aceptamos pagos. Hasta que lo hagamos, todos los miembros tienen gratis todas las funciones de Premium. Premium significa lo que {{productName}} describe como Premium en cada momento. Antes de aceptar pagos, agregaremos las condiciones de los planes de pago y te lo diremos primero. Incluirán tu derecho a desistir en un plazo de 14 días donde la ley lo concede.

## 13. Otros servicios y enlaces

Los enlaces en historias y mensajes llevan a sitios que no controlamos.

## 14. Cuando cambian estas condiciones

**En resumen**

- Avisamos de un cambio importante con al menos 30 días de antelación, y lo aceptas antes de volver a publicar.
- Un cambio nunca se aplica al pasado.

**Texto completo**

Solo cambiamos estas condiciones por una buena razón:

- un cambio en la ley, o la orden de una autoridad;
- una función nueva o retirada;
- un cambio en la forma de llevar {{productName}}, por ejemplo si una empresa se hace cargo;
- un mal uso o un riesgo de seguridad que tenemos que atender;
- para que las condiciones sean más claras.

Si el cambio es importante, te decimos en {{productName}} y por correo electrónico qué cambió y por qué. Te avisamos con al menos 30 días de antelación, a menos que la ley o un riesgo de seguridad exijan hacerlo antes. Puedes seguir leyendo, pero aceptas la nueva versión antes de volver a publicar. Si no quieres aceptarla, puedes descargar tus datos y eliminar tu cuenta.

Un cambio nunca se aplica a lo que pasó antes. La corrección de una errata o una redacción más clara que no cambia el significado vale desde que la publicamos.

Puedes leer estas condiciones en todos los idiomas que ofrece {{productName}}. Todas las versiones tienen la misma validez. Si alguna vez difieren, se aplica la más favorable para ti. Si un resumen y el texto completo parecen contradecirse, se aplica el texto completo y corregimos el resumen.

## 15. Irse, suspensión y cierre

**En resumen**

- Puedes eliminar tu cuenta en cualquier momento, con 14 días para cambiar de idea.
- Podemos suspender o cerrar una cuenta que incumple las normas (sección 8), y te decimos por qué.
- Las cuentas sin uso se cierran a los 5 años.

**Texto completo**

Irse. Puedes eliminar tu cuenta en cualquier momento desde Configuración. La desactivamos de inmediato y la eliminamos definitivamente a los 14 días. Antes de eso puedes cambiar de idea. Las copias de seguridad que todavía la contienen se sobrescriben en los 30 días siguientes. Eliminamos tus historias, capítulos y comentarios con la cuenta. Tus mensajes en los foros se quedan con el nombre “Cuenta eliminada”. Descarga antes tus datos y tus historias si los quieres.

Suspensión. Mientras tu cuenta está suspendida, puedes iniciar sesión, leer, reclamar y descargar tus datos. No puedes publicar, comentar ni enviar mensajes. Te decimos cuánto dura.

Cierre. Si cerramos tu cuenta por incumplir las normas, se queda cerrada. No puedes abrir otra mientras dure la expulsión. Bloqueamos el correo electrónico que usaste. Podemos cerrar cualquier cuenta nueva que creamos, con motivos razonables, que es tuya. Antes de cerrar una cuenta, te lo decimos y te damos la oportunidad de responder. No lo hacemos cuando el daño es grave o la ley nos lo impide.

Cuánto dura una expulsión. Una expulsión dura 3 años. Los 3 años empiezan el día en que cerramos la cuenta. Si reclamas, empiezan el día en que decidimos la reclamación. Si cerramos la cuenta por una imagen sexual de un menor, nunca puedes abrir otra. Si la cerramos solo porque no enviaste una prueba de edad, la expulsión dura 12 meses. Si tenías menos de 18 años cuando te expulsamos, puedes pedirnos que terminemos antes la expulsión. Una persona decide y te dice por qué.

Una copia de tus datos. Cuando cerramos tu cuenta, te enviamos por correo electrónico un enlace a una copia de tus datos, con tus historias incluidas. No tienes que pedirla. De lo que creaste, solo dejamos fuera lo que es ilegal compartir. Te decimos qué dejamos fuera y por qué. La copia tampoco incluye datos sobre otras personas, nuestras notas internas ni algunos datos de seguridad y protección. No aparecen en ninguna descarga de datos. Si la ley o un caso policial nos hace esperar, enviamos la copia más tarde. Si nunca confirmaste tu correo electrónico, escríbenos desde esa dirección y te enviamos el enlace. El enlace funciona hasta 7 días. Si ya no funciona, pídenos uno nuevo.

Qué eliminamos. Eliminamos las historias y todo lo demás de la cuenta cerrada 12 meses después del inicio de la expulsión. Te avisamos por correo electrónico 30 días antes. Lo eliminamos antes, 30 días después de cerrar la cuenta, en dos casos: cuando tenemos buenas razones para pensar que no llegas a la edad para registrarte en tu país, o cuando tu madre, padre o tutor legal tiene que estar de acuerdo y no lo ha hecho. Primero te enviamos la copia. Puedes pedirnos que lo eliminemos antes. Entonces te enviamos primero la copia y lo eliminamos en el plazo de un mes desde tu solicitud. Mientras haya abierta una reclamación, un caso o la orden de una autoridad, esperamos con los elementos de los que trata. Después de eliminar algo, no podemos recuperarlo, aunque ganes una reclamación. La Política de privacidad dice qué conservamos.

Cuentas que nadie usa. Si nadie inicia sesión en una cuenta durante 5 años, la cerramos y la eliminamos. Antes enviamos los correos que describe la Política de privacidad. Después guardamos sus historias, sus capítulos y Story Atlas (no las imágenes) en un archivo privado durante 5 años más. Nadie lee el archivo. Para recuperar las historias, abre una cuenta nueva con el mismo correo electrónico y demuestra que la antigua era tuya. Si eliminas tú tu cuenta, no archivamos nada.

Si cerramos {{productName}}, te lo decimos al menos 60 días antes, para que puedas descargar tus datos y tus historias.

Si un miembro muere. Un familiar o la persona que se ocupa de su herencia puede escribirnos. Cerramos la cuenta y, donde la ley lo permite, le decimos cómo se pueden conservar las historias.

Lo que sigue vigente después del final. Las secciones 4 (para los mensajes en los foros que siguen publicados), 7, 9, 16 y 17 se siguen aplicando después de que termine el acuerdo.

## 16. Nuestra responsabilidad

**En resumen**

- Trabajamos para que {{productName}} sea seguro y funcione, pero a veces puede fallar.
- Somos responsables del daño que causamos, como dice la ley. Tus derechos como consumidor se mantienen.
- Algunos clásicos son documentos históricos que no respaldamos. Los abres porque quieres y respondes de lo que haces con ellos.

**Texto completo**

Trabajamos para que {{productName}} sea seguro, privado y funcione, y para cumplir estas condiciones. No podemos prometer que siempre esté disponible o que no tenga errores. Podemos cambiar o retirar funciones. Si retiramos una que necesitas, te avisamos con tiempo.

La ley da a los consumidores una garantía legal para los servicios digitales, y la conservas. Si {{productName}} no funciona como describen estas condiciones, lo arreglamos. También tienes las soluciones que prevé la ley.

Somos responsables del daño previsible que causamos al incumplir estas condiciones o la ley. Nada en estas condiciones limita:

- nuestra responsabilidad por muerte o lesiones personales;
- nuestra responsabilidad por el daño causado de forma intencionada o por negligencia grave;
- ningún derecho que tengas como consumidor y que la ley no nos deje limitar.

No somos responsables de lo que publican otras personas. Sí actuamos a partir de las denuncias, como explican estas condiciones.

Documentos históricos en la biblioteca. Algunos clásicos de la biblioteca son documentos históricos que expresan ideas que rechazamos. Un ejemplo son los textos políticos extremistas de la extrema derecha o la extrema izquierda. Los alojamos solo para que la gente pueda estudiar y entender la historia. Alojarlos no significa que estemos de acuerdo con ellos ni que los recomendemos.

- Clasificación para Adultos: estas obras están clasificadas para Adultos.
- Confirmación necesaria: tienes que confirmar un aviso antes de leerlas.
- Límites legales: están ocultas en los países donde la ley las prohíbe.
- Tu responsabilidad: leerlas es decisión tuya, y eres responsable de lo que haces con lo que lees. En la medida en que la ley lo permite, no somos responsables de las opiniones, decisiones o actos de ningún lector. Conservamos toda responsabilidad que la ley no nos deja limitar (ver arriba).

## 17. Quejas, la ley y los tribunales

**En resumen**

- Dínoslo primero a nosotros. Respondemos en rumano o en inglés.
- Se aplica la ley sueca, pero conservas la protección como consumidor del país en el que vives y puedes acudir allí a un tribunal.

**Texto completo**

Si algo va mal, dínoslo primero a través de Contáctanos o en la dirección de contacto. Para las decisiones sobre contenido o cuentas, usa las vías de reclamación de la sección 9.

Si no te satisface cómo tratamos una queja, puedes acudir a:

- Allmänna reklamationsnämnden (ARN, la junta sueca de litigios de consumo), o al organismo de consumo del lugar donde vives;
- Konsumentverket (la autoridad sueca de consumo), o a la autoridad de consumo del lugar donde vives, por ejemplo ANPC en Rumania;
- PTS (llamada Digitaliseringsmyndigheten desde el 1 de enero de 2027), la autoridad sueca que supervisa las plataformas en línea, o al coordinador de servicios digitales de tu propio país de la UE, por ejemplo ANCOM en Rumania.

Estas condiciones se rigen por la ley sueca. Vivas donde vivas, en la UE o fuera de ella, conservas la protección de las leyes de consumo obligatorias de tu país. Puedes acudir allí a un tribunal. Nunca pedimos a los consumidores que renuncien al derecho de acudir a un tribunal o de unirse a una demanda colectiva.

Si un tribunal declara inválida una parte de estas condiciones, el resto se sigue aplicando. Si no hacemos cumplir una condición de inmediato, todavía podemos hacerla cumplir más tarde.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'it', $legal_text$Condizioni d’uso$legal_text$,
  $legal_text$## In breve

- Questo è l’accordo tra te e {{operatorName}}, il fondatore che gestisce {{productName}}.
- Quando ti iscrivi, indica la tua vera data di nascita. Se risulta falsa, chiudiamo l’account.
- Quello che scrivi resta tuo. Ci dai un permesso limitato e gratuito di mostrarlo, che finisce quando lo elimini. Non lo usiamo mai per addestrare l’IA.
- Classifica le tue storie con onestà e rispetta le Regole della community.
- Una persona legge ogni segnalazione. Possiamo nascondere o limitare dei contenuti o rimuovere una parte illecita, ma non cambiamo mai le tue parole, e ti diciamo sempre perché.
- Puoi contestare qualsiasi decisione, e conservi tutti i diritti che la legge ti dà come consumatore.

## In che cosa crediamo

Quello che si scrive è di chi lo scrive. Su {{productName}} chiunque può scrivere, essere letto e parlare di storie. Nessuno deve rinunciare alla propria opera, farsi tracciare o sentirsi in pericolo per farlo. Queste condizioni dicono che cosa facciamo, che cosa non facciamo mai e che cosa ti chiediamo.

## 1. Questo accordo

**In breve**

- Queste condizioni, l’Informativa sulla privacy e le Regole della community sono un unico accordo.
- Le accetti quando crei un account. Chi visita il sito e legge soltanto accetta le parti sull’uso del sito.

**Testo completo**

Queste condizioni sono l’accordo tra te e {{operatorName}} (“noi”), che gestisce {{productName}} come privato. Se in seguito una società subentra nella gestione di {{productName}}, te lo diremo prima che lo faccia. L’accordo passa allora alla società alle stesse condizioni. I nostri contatti sono nella pagina dei contatti.

L’Informativa sulla privacy e le Regole della community fanno parte di questo accordo. Alcune funzioni hanno regole proprie, per esempio un concorso o uno spazio classe. Ti mostriamo quelle regole prima che tu usi la funzione. Si aggiungono a queste condizioni. Non ti tolgono mai un diritto che queste condizioni ti danno.

Se leggi {{productName}} senza un account, anche a te si applicano le sezioni 6, 7, 8 e 16.

## 2. Chi può iscriversi

**In breve**

- L’età minima per iscriversi dipende dal paese in cui vivi. La trovi nell’elenco “Età per paese”, sotto queste condizioni.
- Ti chiediamo la data di nascita completa. Deve essere vera. Nessun altro su {{productName}} la vede.
- Nel Regno Unito, in Australia e in Brasile, quando ti iscrivi anche Didit verifica la tua età. Noi conserviamo solo il risultato.
- Se la tua data di nascita risulta falsa, chiudiamo l’account.
- Se non hai ancora l’età per dare il consenso nel tuo paese (16 anni in Romania), anche un genitore o tutore deve dire di sì.

**Testo completo**

Età. L’età minima per iscriversi dipende dal paese in cui vivi. “Età per paese”, sotto queste condizioni, elenca ogni regola che applichiamo. Se non hai l’età per iscriverti, non puoi farlo, e non conserviamo niente di quello che hai scritto. Puoi riprovare quando avrai l’età giusta.

Il tuo paese. Non ti chiediamo in quale paese vivi. Lo ricaviamo dalla tua connessione quando crei l’account. Poi applichiamo al tuo account le regole di quel paese. Se cambi paese, o se abbiamo sbagliato paese, diccelo tramite Contattaci.

Quando crei l’account non nascondere dove ti trovi, per esempio con una VPN. Se lo fai, potremmo applicare le regole del paese sbagliato. La responsabilità è tua, non nostra. Devi comunque rispettare le regole sull’età del paese in cui vivi. Possiamo chiudere il tuo account se scopriamo che hai nascosto dove ti trovavi, con una VPN o in un altro modo.

Fuori dal Regno Unito, dall’Australia e dal Brasile, conosciamo la tua età dalla data di nascita. Le protezioni per chi ha meno di 18 anni, in queste condizioni e nelle Regole della community, si applicano in base alla data che indichi.

La tua data di nascita. Quando ti iscrivi, ti chiediamo la data di nascita completa. La usiamo per applicare le regole sull’età nel giorno giusto. Queste regole decidono:

- quali storie puoi vedere;
- quando si applicano le protezioni per chi ha meno di 18 anni;
- se un genitore o tutore deve dare il consenso, dove il tuo paese lo richiede.

Nessun altro su {{productName}} può vedere la tua data di nascita, la tua età o il risultato di una verifica. Non puoi cambiare da te la data di nascita. Se hai sbagliato, scrivici. La correggiamo quando abbiamo la certezza che la nuova data è giusta.

La tua data di nascita deve essere vera. Una data di nascita falsa viola queste condizioni. A volte abbiamo buoni motivi per pensare che una data sia falsa, per esempio per via di:

- una segnalazione;
- qualcosa che hai pubblicato;
- qualcosa che ci hai detto.

In questi casi possiamo chiederti una prova dell’età, e una persona del nostro team la controlla. Mentre la controlliamo, puoi solo leggere. Chiudiamo l’account se la data era falsa, o se non invii la prova dell’età entro 14 giorni. Si applicano allora le regole sulla chiusura della sezione 15. Se invii la prova più tardi e dimostra che la data era vera, riapriamo l’account.

Sei un genitore o tutore? Se pensi che tuo figlio o tua figlia si sia iscritto con una data di nascita falsa, scrivici e interverremo.

La verifica dell’età nel Regno Unito, in Australia e in Brasile. La legge di questi paesi chiede alle piattaforme di verificare davvero l’età. Quindi, se ti iscrivi da uno di questi paesi, Didit verifica la tua età durante l’iscrizione. Ti fai un selfie veloce sulla pagina di Didit. Didit stima la tua età da quello.

Conserviamo solo il risultato (per esempio “18 anni o più”), come è stata fatta la verifica e quando. Non riceviamo mai la foto. Finché una verifica non è superata, puoi solo leggere.

A volte la stima non corrisponde alla data di nascita che hai indicato. Non chiudiamo mai un account solo per la stima. Apriamo una richiesta di assistenza e ti chiediamo una prova dell’età. Invia il documento intero, non una copia coperta o ritagliata. Una persona del nostro team lo controlla. L’Informativa sulla privacy lo spiega sotto “Prova dell’età”.

Eliminiamo l’account se nessuna verifica viene superata entro 14 giorni e non hai inviato una prova dell’età. Se hai scritto qualcosa su {{productName}}, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Possiamo aggiungere la verifica in altri paesi quando la loro legge lo richiede. Prima lo diremo ai membri che vivono lì.

I 14 giorni per la verifica dell’età partono da quando ti iscrivi. Ripartono se ti trasferisci in un paese dove la legge richiede la verifica, o quando ti chiediamo una prova dell’età. Se la prova la invia un genitore o tutore, aspettiamo la scadenza del suo link.

Se non hai ancora l’età per dare il consenso nel tuo paese. In ogni paese c’è un’età sotto la quale anche un genitore o tutore deve dire di sì. È di 16 anni in Romania, 13 nel Regno Unito e 14 in Québec. È di 16 anni in ogni paese che la nostra tabella non elenca.

Ci dai l’indirizzo email del tuo genitore o tutore e noi gli mandiamo un link. Finché non dà il consenso, puoi solo leggere. Se dice di no, o non risponde entro 14 giorni, eliminiamo l’account e i suoi dati, e te lo diciamo. Se non risponde e hai scritto qualcosa su {{productName}}, prima ti scriviamo per email e aspettiamo almeno 7 giorni dopo quell’email. Il tuo genitore o tutore accetta queste condizioni insieme a te.

Membri iscritti prima del 12 dicembre 2026. Al prossimo accesso ti chiediamo la data di nascita completa. Ti chiediamo anche di confermare l’indirizzo email, se non l’hai ancora fatto. Finché non hai fatto tutte e due le cose, puoi leggere ma non pubblicare, commentare o mandare messaggi.

Accedere con Google, Microsoft o Discord. Questi servizi non ci dicono quanti anni hai, quindi la data di nascita e, dove prevista, la verifica dell’età valgono lo stesso.

Docenti. Gli adulti possono ottenere un badge Docente dopo che la loro scuola ha firmato un accordo con noi. Il nostro team controlla che insegnino lì ed elimina ogni prova che inviano. Questa regola vale per i nuovi badge. Il badge permette di creare spazi classe. Non è un controllo dei precedenti.

## 3. Il tuo account

**In breve**

- Una persona, un account. Tieni la password per te.
- Diccelo subito se qualcun altro entra nel tuo account.
- Gli account del team sono separati e non si possono usare come account di membri.

**Testo completo**

Il tuo account è solo per te. Non condividerlo, non venderlo e non farlo usare a nessun altro. Usa un indirizzo email a cui puoi accedere, perché ci serve per tenere al sicuro il tuo account. Se perdi quell’indirizzo, potremmo non riuscire a restituirti l’account.

Tieni al sicuro la password e usane una diversa da quelle dei tuoi altri account. Se pensi che qualcun altro sia entrato, cambia la password, disconnetti tutti i dispositivi dalle Impostazioni e diccelo. Non ti riterremo responsabile di quello che qualcuno ha fatto dopo che ci hai detto che era entrato.

Scegli un nome utente e puoi aggiungere uno pseudonimo. Tutti e due devono rispettare le Regole della community e non devono farti passare per qualcun altro, nemmeno per il nostro team. I nomi utente che finiscono in _{{productName}} appartengono al nostro team. Puoi cambiare lo pseudonimo una volta ogni 30 giorni.

Puoi avere un solo account. Se abbiamo chiuso un tuo account per violazione delle regole, non puoi aprirne un altro finché dura l’espulsione, a meno che non siamo d’accordo per iscritto. La sezione 15 dice quanto dura un’espulsione.

## 4. Quello che scrivi resta tuo

**In breve**

- Conservi ogni diritto su quello che scrivi.
- Ci dai un permesso limitato e gratuito di conservarlo e di mostrarlo ai lettori ammessi dalle tue impostazioni. Finisce quando elimini l’opera.
- Non vendiamo e non adattiamo mai la tua opera. Non la usiamo mai per addestrare l’IA, e non permettiamo mai a nessun altro di farlo.

**Testo completo**

Quello che scrivi è tuo. Conservi il diritto d’autore sulle tue storie, poesie, opere teatrali, saggi, commenti, post e immagini. Conservi anche i tuoi diritti come autore. Scegli il nome che accompagna la tua opera, e la tua opera resta integra.

Il permesso che ci dai. Quando salvi o pubblichi qualcosa su {{productName}}, ci dai una licenza a queste condizioni:

- Che cosa comprende. Possiamo conservare la tua opera e mostrarla ai lettori ammessi dalle tue impostazioni. Possiamo mostrarla sul sito di {{productName}} e, quando esisteranno, nelle app di {{productName}}. Possiamo copiarla solo quanto serve per far funzionare {{productName}}. Cioè nel nostro database, nei nostri backup e in cache di breve durata (copie temporanee che fanno caricare le pagine più in fretta).
- Le versioni tecniche necessarie. Possiamo ridimensionare le immagini e adeguare il testo a schermi diversi. Possiamo mostrare la scheda della tua storia (copertina, titolo, trama e pseudonimo) sugli scaffali, negli elenchi e nelle anteprime dei link. Possiamo far vedere ai motori di ricerca quello che le tue impostazioni e la tua età permettono. Possiamo mettere la tua opera nei file di esportazione che chiedi.
- Che cosa non comprende mai. Non possiamo vendere la tua opera, stamparla o farne un ebook. Non possiamo tradurla, adattarla o modificarla. C’è un’eccezione. Se la tua opera viene segnalata e i nostri moderatori non sanno leggere la lingua, una macchina può tradurla per loro, solo perché possano decidere sulla segnalazione. Non possiamo usarla nella pubblicità fuori da {{productName}}. Non possiamo darla a nessuno perché la usi per i propri scopi. Non possiamo usarla, né permettere ad altri di usarla, per addestrare o migliorare l’IA. Se un giorno vorremo fare una di queste cose, te lo chiederemo prima, a parte e per iscritto.
- Non esclusiva, mondiale e gratuita. Non esclusiva vuol dire che puoi pubblicare la tua opera da qualsiasi altra parte. Mondiale vuol dire che i lettori possono vederla ovunque {{productName}} sia aperto. Gratuita vuol dire che nessuno dei due paga l’altro per la licenza.
- Le società che ci aiutano. Alcune società ospitano e fanno funzionare {{productName}} per noi, e l’Informativa sulla privacy le elenca. Possono trattare la tua opera solo per fare quel lavoro per noi.
- Quanto dura. Finisce quando elimini l’opera, o quando l’opera viene eliminata con il tuo account. Delle copie possono restare nelle cache fino a 7 giorni e nei backup fino a 30 giorni. Conserviamo una copia più a lungo solo in tre casi. Lo richiede la legge. Ci serve per una segnalazione aperta, una causa o l’ordine di un’autorità. Oppure è la copia di un testo segnalato (sezione 8). Nei primi due casi la conserviamo solo finché dura quella necessità. L’Informativa sulla privacy dice per quanto tempo conserviamo la copia di un testo segnalato.
- Chi la detiene: il gestore indicato nella pagina dei contatti. Se in seguito una società subentra nella gestione di {{productName}}, la licenza passa a lei alle stesse condizioni.

IA e raccolta automatica. Riserviamo i diritti sui testi dei membri contro l’estrazione di testo e di dati. L’estrazione di testo e di dati è l’uso di software per analizzare grandi quantità di testo. Lo dichiariamo nella forma leggibile da dispositivo automatico che il diritto dell’UE riconosce, così che anche il software possa leggerlo.

Il testo delle storie dei membri (i loro capitoli) è chiuso a ogni crawler dell’IA che conosciamo. Non viene mai usato per addestrare l’IA. Ogni società che tratta la tua opera per noi è vincolata per contratto a non usarla per addestrare l’IA.

I motori di ricerca e gli strumenti di IA possono aprire la pagina di presentazione di una storia e i profili dei membri adulti, così le persone possono trovarli. La pagina di presentazione mostra il titolo, lo pseudonimo di chi l’ha scritta, la trama e i tag. I motori di ricerca e gli strumenti di ricerca con IA possono anche leggere il testo della maggior parte dei classici di pubblico dominio.

Post nei forum. Quando elimini l’account, i tuoi post nei forum restano perché le conversazioni si capiscano ancora, con il nome “Account eliminato”. La licenza per quei post dura finché restano pubblicati. Elimina un post prima di andartene se vuoi che sparisca, o chiedici di togliere da lì i tuoi dati personali.

La tua copia. Puoi scaricare le tue storie come file Word dalle Impostazioni in qualsiasi momento. Tieni una tua copia di tutto quello a cui tieni.

Protezione dalla copia. Disattiviamo il clic destro e la copia sul testo dei capitoli. Così copiare è più difficile, ma non impossibile: gli screenshot funzionano comunque.

## 5. Che cosa pubblichi

**In breve**

- Pubblica solo quello che hai scritto tu o che puoi condividere.
- Classifica ogni storia con onestà: Per tutti, Giovani adulti o Adulti.
- Segnala con un’etichetta fan fiction, parodia e aiuto dell’IA.
- Una classificazione non rende mai ammessi i contenuti vietati.

**Testo completo**

La responsabilità di tutto quello che pubblichi, commenti, carichi o invii è tua.

La tua opera. Pubblica solo opere scritte da te, o che hai il diritto di condividere. Le opere di pubblico dominio vanno bene, se lo dici. Vanno bene le citazioni brevi per recensione, critica, commento o parodia, se indichi l’autore e la fonte. Copiare il testo di qualcun altro e farlo passare per tuo è plagio, e lo rimuoviamo.

Fan fiction. Puoi pubblicare fan fiction, parodie e altre opere basate sul mondo di qualcun altro se rispetti queste regole:

- il testo è scritto da te;
- non è in vendita;
- non copia lunghi passaggi dell’originale;
- la segnali con un’etichetta quando pubblichi.

Se un titolare dei diritti ci dice che un’opera di fan viola i suoi diritti, seguiamo la sezione 7.

Persone reali. Puoi scrivere storie inventate su personaggi pubblici reali se indichi chiaramente che sono inventate. Non puoi:

- scrivere contenuti sessuali su nessuna persona reale;
- mettere in una storia informazioni private di persone reali;
- usare una storia inventata per molestare, minacciare o deridere una persona privata.

Classificazioni. Classifica ogni storia Per tutti, Giovani adulti o Adulti, in base alla sua parte più forte. La “i” accanto a ogni classificazione dice per chi è, e lo dicono anche le Regole della community. I lettori sotto l’età di una classificazione non possono trovare o aprire la storia, e chi scrive non può pubblicare con una classificazione superiore alla propria età. Quindi solo i membri dai 18 anni in su possono leggere o pubblicare storie Adulti. Se pensiamo che una classificazione sia troppo bassa, la alziamo e ti diciamo perché. Non abbassiamo mai una classificazione che hai scelto tu. Una classificazione non permette mai qualcosa che le Regole della community vietano.

Scrivere con l’IA. Quando pubblichi, scegli “Senza IA”, “IA per trovare idee o fare la scaletta” o “Scritta in parte con l’IA”. A volte più lettori segnalano che una storia è stata scritta dall’IA e che chi l’ha pubblicata non l’ha detto. Se i nostri moderatori lo confermano, la storia riceve l’etichetta “Scritta con l’IA, non dichiarato” e tu ricevi un avvertimento. Non decidiamo mai in base ai punteggi dei rilevatori di IA, perché spesso sbagliano.

Immagini. Puoi caricare qualsiasi immagine che non mostri nessuna persona reale e che non contenga mai nudità o contenuti sessuali. Vale anche per le storie Adulti. Possiamo controllare le immagini quando vengono caricate, e una persona guarda ogni immagine segnalata. Se un’immagine mostra in modo sessuale qualcuno con meno di 18 anni, la rimuoviamo subito e chiudiamo l’account. La segnaliamo anche alle autorità dove la legge lo richiede.

## 6. Che cosa nessuno può fare su {{productName}}

**In breve**

- Non violare la legge, le Regole della community o i diritti degli altri.
- Niente bot, raccolta automatica, account falsi, letture false o modi per aggirare i nostri limiti.
- Niente segnalazioni false.

**Testo completo**

Con o senza un account, non puoi:

- pubblicare o inviare qualcosa di illegale, o qualcosa che le Regole della community vietano;
- farti passare per qualcun altro, nemmeno per il nostro team;
- inviare spam o catene di messaggi, seguire account in massa o fare pubblicità fuori dagli spazi che lo permettono;
- gonfiare letture, mi piace, follower o livelli con bot, altri account o scambi;
- copiare, raccogliere, scansionare o scaricare contenuti da {{productName}} con mezzi automatici (i motori di ricerca possono scansionare quello che le nostre impostazioni permettono);
- usare contenuti di {{productName}} per creare un insieme di dati o addestrare l’IA;
- aggirare le nostre regole sull’età, le funzioni di sicurezza, i blocchi, i limiti di frequenza o una sospensione;
- aprire un nuovo account mentre dura una tua espulsione;
- danneggiare, sovraccaricare, sondare o attaccare {{productName}};
- cercare di raggiungere dati che non hai il permesso di vedere;
- fare segnalazioni che sai essere false, o segnalare più volte la stessa cosa per molestare qualcuno.

Se fai segnalazioni false o ripetute, possiamo smettere per un po’ di occuparci delle tue segnalazioni. Ti diciamo perché. Se trovi un problema di sicurezza, diccelo all’indirizzo di contatto.

## 7. Segnalazioni di diritto d’autore e plagio

**In breve**

- Se qualcuno ha pubblicato una tua opera senza permesso, diccelo con il modulo di segnalazione.
- Chi l’ha pubblicata può rispondere. Decidiamo in base ai fatti e lo diciamo a tutti e due.
- Tre violazioni confermate del diritto d’autore chiudono un account.

**Testo completo**

Se pensi che qualcosa su {{productName}} violi il tuo diritto d’autore o un altro diritto, usa il modulo di segnalazione. Scegli “Copiato da un’opera pubblicata” se il testo viene da un libro o da un articolo. Scegli “Diritto d’autore” per qualsiasi altra copia della tua opera, e “Altro” per qualsiasi altro diritto. Dicci:

- chi sei;
- quale opera è tua;
- dove si trova la copia su {{productName}};
- perché pensi che violi i tuoi diritti.

Possiamo chiederti una prova.

Diciamo a chi ha pubblicato il testo che cosa è stato segnalato, e può rispondere. Se la segnalazione è chiara e fondata, rimuoviamo o nascondiamo la copia. A chi l’ha pubblicata inviamo una motivazione, cioè un messaggio che dice che cosa abbiamo fatto e perché (sezione 8). Se dimostra che la segnalazione era sbagliata, rimettiamo l’opera al suo posto e lo diciamo a tutti e due.

Ogni violazione confermata del diritto d’autore è un’ammonizione. Un’ammonizione dura 12 mesi. Un account con tre ammonizioni attive viene chiuso. Un solo caso grave, come caricare un intero libro pubblicato, può chiudere subito un account. Un’ammonizione viene tolta se una contestazione o un reclamo viene accolto.

## 8. Come funziona la moderazione

**In breve**

- Una persona legge ogni segnalazione. Le più gravi vengono prima.
- Qualsiasi violazione può chiudere subito un account. Violare la legge o le regole di sicurezza lo fa sempre.
- Per le Regole della community di solito prima avvertiamo. Dopo tre ammonizioni, la violazione successiva chiude l’account.
- Non modifichiamo mai le tue parole, e sai sempre perché decidiamo qualcosa.

**Testo completo**

A moderare {{productName}} è il nostro team, in rumeno e in inglese. Non usiamo società di moderazione esterne. Non analizziamo i tuoi testi in modo automatico. Interveniamo in base alle segnalazioni. Quando qualcuno segnala qualcosa, o quando apriamo un caso al riguardo in un altro modo, salviamo una copia del testo com’era in quel momento, così una modifica successiva non lo nasconde. Solo chi nel team può aprire il caso può vedere quella copia. Se i nostri moderatori non sanno leggere la lingua di una segnalazione, una macchina può tradurla per loro. Decide sempre una persona. Chiunque può segnalare una storia, un capitolo, un commento, un profilo, uno spazio, una discussione, un post, un’immagine o un messaggio, con o senza un account. Ci occupiamo per prima cosa di tutto quello che può mettere in pericolo un minore.

Che cosa possiamo fare. Se qualcosa viola la legge, queste condizioni o le Regole della community, possiamo:

- nascondere una storia, un capitolo o un post, o limitare chi può vederlo;
- cambiare le sue impostazioni: dove si può leggere, se i commenti sono attivi, la sua classificazione (solo alzarla) e le sue etichette;
- correggere i suoi dettagli: categoria, tag o lingua;
- rimuovere una parte illecita, o i dati personali di qualcuno. Togliamo esattamente quel passaggio e lasciamo un segno visibile: “[Rimosso dal team di moderazione]”;
- nascondere una copertina (al suo posto compare una copertina automatica) o nascondere un titolo nelle pagine pubbliche finché non lo cambi;
- aggiungere una nota a una storia che abbiamo confermato essere copiata, o rimuoverla;
- darti un avvertimento, limitare per un po’ quello che puoi fare, sospendere il tuo account o chiuderlo.

Come scegliamo. Violare queste condizioni o le Regole della community può portare alla chiusura immediata del tuo account, senza un avvertimento prima. Quello che facciamo di solito dipende dal tipo di regola che hai violato.

Chiusura immediata. Alcune regole tengono {{productName}} legale e sicuro. Se violi la legge o una di quelle regole, chiudiamo subito l’account, senza avvertimento. Si tratta di:

- danni a un minore, o adescamento;
- contenuti terroristici;
- minacce reali di violenza;
- condividere immagini intime di qualcuno;
- indicare una data di nascita falsa;
- nascondere dove ti trovi quando ti iscrivi, per esempio con una VPN;
- aggirare una verifica dell’età, il consenso di un genitore o tutore o un’espulsione;
- usare l’account o l’identità di qualcun altro;
- comprare o vendere account.

Se prima dobbiamo controllare qualcosa, per esempio una traduzione, sospendiamo l’account finché non l’abbiamo controllata.

Possiamo anche informare la polizia.

Prima gli avvertimenti. Le Regole della community riguardano come ci trattiamo tra noi, classificazioni ed etichette, spam e correttezza. Se ne violi una, per prima cosa cerchiamo di capire che cosa è successo. Di solito procediamo per gradi. Ogni passo è un’ammonizione, e un’ammonizione resta sull’account per 12 mesi:

1. Prima ammonizione: un avvertimento, e spieghiamo che cosa cambiare.
1. Seconda ammonizione: un avvertimento e un limite per 7 giorni, per esempio niente commenti o messaggi.
1. Terza ammonizione: un avvertimento e una sospensione per 30 giorni.
1. Dopo tre ammonizioni, la violazione successiva chiude l’account.

Una violazione grave può saltare dei passaggi.

Che cosa non facciamo mai. Il nostro team non modifica mai le tue parole, nemmeno se lo chiedi. Non scriviamo mai un nuovo titolo al posto tuo.

Ti informiamo sempre. Registriamo ogni passo. Possiamo annullare ogni passo tranne uno: quando eliminiamo un’immagine che mostra abusi su un minore, è persa per sempre. Se rimuoviamo o limitiamo qualcosa, o limitiamo il tuo account, ricevi una motivazione. Ti dice:

- che cosa abbiamo fatto;
- i fatti;
- se è stato usato uno strumento automatico;
- la regola o la legge su cui ci siamo basati;
- come contestare la decisione.

Possiamo ritardare la comunicazione solo dove la legge lo richiede, per esempio durante un’indagine della polizia.

I messaggi privati non sono crittografati end-to-end, il che vuol dire che tecnicamente possiamo leggerli. Ci serve per controllare i messaggi segnalati. Il nostro team legge un messaggio privato solo quando fa parte di una segnalazione o quando la legge lo richiede.

Spazi. I responsabili degli spazi e i moderatori che scelgono si occupano del proprio spazio, e i docenti moderano i loro spazi classe. I nostri moderatori possono intervenire in qualsiasi spazio, e la loro decisione prevale.

Autorità. Eseguiamo entro un’ora un ordine di rimozione di contenuti terroristici. Se veniamo a sapere che la vita o la sicurezza di qualcuno è in pericolo, possiamo informare la polizia o i servizi di emergenza.

## 9. Contestare una decisione

**In breve**

- Puoi chiederci di riesaminare una decisione entro sei mesi.
- Se non sei ancora d’accordo, puoi rivolgerti a un organismo extragiudiziale certificato o a un tribunale.

**Testo completo**

Puoi presentare un reclamo interno contro qualsiasi decisione sui tuoi contenuti o sul tuo account. Anche chi ha segnalato qualcosa può contestare la nostra decisione sulla sua segnalazione. Hai sei mesi. Usa il link nel nostro messaggio, o le Impostazioni. Dove possibile, se ne occupa un moderatore che non ha preso la prima decisione. Ti diciamo il risultato e perché. Se abbiamo sbagliato, annulliamo il provvedimento.

Se ti trovi nell’UE, puoi anche portare la controversia davanti a un organismo di risoluzione extragiudiziale delle controversie certificato ai sensi del regolamento sui servizi digitali. Partecipiamo in buona fede. Puoi rivolgerti a un tribunale in qualsiasi momento.

## 10. Come ordiniamo e consigliamo

**In breve**

- Gli scaffali usano letture, mi piace, commenti, condivisioni e capitoli finiti di tutti.
- Uno scaffale, “Perché hai letto”, usa le storie che hai finito. Puoi disattivarlo.
- Gli sponsor non possono mai far salire una storia in un elenco.

**Testo completo**

La pagina Leggi mescola scaffali come Popolari, Novità, Concluse e Nuove voci, così i lettori trovano autori nuovi oltre a quelli popolari. Il posto di una storia in Popolari dipende da letture, mi piace, commenti, condivisioni e da quanti lettori ne finiscono i capitoli. L’attività recente conta di più. Non usiamo mai i voti contrari privati. In evidenza questa settimana lo sceglie il nostro team.

Solo uno scaffale si basa su quello che leggi. “Perché hai letto” suggerisce storie in base a quelle che hai finito. All’inizio è attivo per gli adulti e disattivato per chi ha meno di 18 anni. Puoi disattivarlo o attivarlo in Impostazioni › Privacy. “Storie simili a questa” usa solo i totali di quello che molti lettori hanno finito, senza nomi. Le categorie e i tag che scegli decidono quali scaffali vedi per primi, e puoi cambiarli nelle Impostazioni. Vedi solo storie classificate per la tua età. La pagina “Come funziona l’ordine” elenca ogni segnale in parole semplici.

## 11. Pubblicità e sponsor

**In breve**

- Oggi su {{productName}} non c’è pubblicità.
- Se la aggiungeremo, la segnaleremo come tale e non la personalizzeremo mai. Non comparirà mai dentro una storia. Prima aggiorneremo queste condizioni.

**Testo completo**

Oggi su {{productName}} non ci sono pubblicità né elementi sponsorizzati. Se aggiungiamo la pubblicità:

- la segnaliamo con la parola “Pubblicità”;
- la scegliamo solo in base alla pagina sullo schermo, mai in base a qualcosa che ti riguarda;
- non la mostriamo mai dentro il testo di una storia o negli spazi classe;
- non la mostriamo mai nelle pagine di iscrizione, sicurezza, informazioni legali e aiuto;
- aggiorniamo queste condizioni e te lo diciamo prima che inizi.

Gli sponsor non avranno mai voce in capitolo su quello che pubblichiamo, ordiniamo o rimuoviamo.

## 12. Piani e Pro gratis

**In breve**

- {{productName}} è gratis. Pro è gratis per un certo periodo per i primi membri.
- Pro gratis non diventa mai da solo un piano a pagamento.
- Non accettiamo ancora pagamenti.

**Testo completo**

Per quanto tempo hai Pro gratis dipende da come ti sei iscritto:

- se ti sei iscritto con un link di invito, 24 mesi;
- se ti iscrivi entro il 31 gennaio 2027 (ora della Romania), 12 mesi;
- se valgono tutti e due i casi, il periodo più lungo.

Questi mesi cominciano il giorno dell’apertura dei piani. È il primo giorno in cui qualcuno può comprare un piano a pagamento su {{productName}}. Non abbiamo ancora fissato quel giorno e te lo diremo quando lo faremo. Se ti iscrivi dopo quel giorno con un link di invito, i mesi cominciano il giorno in cui ti iscrivi. La stessa regola vale se la tua iscrizione è precedente a questa versione dei termini.

Pro gratis non costa niente e non ti chiediamo mai la carta. Non diventa mai da solo un piano a pagamento. Quando finisce, il tuo account torna al piano gratuito, a meno che tu non scelga un piano a pagamento. Su {{productName}} mostriamo che cosa comprende Pro. Ti avvisiamo almeno 30 giorni prima che finisca il tuo Pro gratis.

Oggi non accettiamo pagamenti. Finché non lo faremo, ogni membro ha gratis tutte le funzioni di Premium. Premium vuol dire quello che {{productName}} descrive come Premium in quel momento. Prima di accettare pagamenti, aggiungeremo le condizioni per i piani a pagamento e te lo diremo in anticipo. Comprenderanno il tuo diritto di recesso entro 14 giorni, dove la legge lo prevede.

## 13. Altri servizi e link

I link nelle storie e nei post portano a siti che non controlliamo.

## 14. Quando queste condizioni cambiano

**In breve**

- Diamo almeno 30 giorni di preavviso per una modifica importante, e tu la accetti prima di pubblicare di nuovo.
- Una modifica non si applica mai al passato.

**Testo completo**

Cambiamo queste condizioni solo per un buon motivo:

- una modifica della legge, o l’ordine di un’autorità;
- una funzione nuova o tolta;
- un cambiamento nel modo in cui gestiamo {{productName}}, per esempio se subentra una società;
- un abuso o un rischio per la sicurezza che dobbiamo affrontare;
- rendere le condizioni più chiare.

Per una modifica importante, ti diciamo su {{productName}} e per email che cosa è cambiato e perché. Ti diamo almeno 30 giorni di preavviso, a meno che la legge o un rischio per la sicurezza non richieda di farlo prima. Puoi continuare a leggere, ma accetti la nuova versione prima di pubblicare di nuovo. Se non vuoi accettarla, puoi scaricare i tuoi dati ed eliminare l’account.

Una modifica non si applica mai a quello che è successo prima. La correzione di un refuso o una formulazione più chiara che non cambia il significato vale da quando la pubblichiamo.

Puoi leggere queste condizioni in ogni lingua che {{productName}} offre. Tutte le versioni hanno lo stesso valore. Se mai differissero, si applica quella più favorevole a te. Se una versione breve e il testo completo sembrano in contrasto, si applica il testo completo e noi correggiamo la versione breve.

## 15. Uscita, sospensione e chiusura

**In breve**

- Puoi eliminare l’account in qualsiasi momento, con 14 giorni per cambiare idea.
- Possiamo sospendere o chiudere un account che viola le regole (sezione 8), e ti diciamo perché.
- Gli account non usati si chiudono dopo 5 anni.

**Testo completo**

Uscita. Puoi eliminare l’account in qualsiasi momento dalle Impostazioni. Lo disattiviamo subito e lo eliminiamo definitivamente dopo 14 giorni. Prima di allora puoi cambiare idea. I backup che lo contengono ancora vengono sovrascritti entro i 30 giorni successivi. Insieme all’account eliminiamo le tue storie, i capitoli e i commenti. I tuoi post nei forum restano con il nome “Account eliminato”. Se vuoi i tuoi dati e le tue storie, scaricali prima.

Sospensione. Mentre il tuo account è sospeso puoi ancora accedere, leggere, presentare un reclamo e scaricare i tuoi dati. Non puoi pubblicare, commentare o mandare messaggi. Ti diciamo quanto dura.

Chiusura. Se chiudiamo il tuo account per violazione delle regole, resta chiuso. Non puoi aprirne un altro finché dura l’espulsione. Blocchiamo l’indirizzo email che hai usato. Possiamo chiudere qualsiasi nuovo account che riteniamo ragionevolmente tuo. Prima di chiudere un account te lo diciamo e ti diamo la possibilità di rispondere. Non lo facciamo quando il danno è grave o quando la legge ce lo impedisce.

Quanto dura un’espulsione. Un’espulsione dura 3 anni. I 3 anni partono dal giorno in cui chiudiamo l’account. Se presenti un reclamo, partono dal giorno in cui decidiamo il reclamo. Se abbiamo chiuso l’account a causa di un’immagine sessuale di un minore, non puoi mai più aprirne un altro. Se l’abbiamo chiuso solo perché non hai inviato una prova dell’età, l’espulsione dura 12 mesi. Se avevi meno di 18 anni quando ti abbiamo espulso, puoi chiederci di far finire prima l’espulsione. Decide una persona, e ti dice perché.

Una copia dei tuoi dati. Quando chiudiamo il tuo account, ti mandiamo per email un link a una copia dei tuoi dati, con dentro le tue storie. Non devi chiederla. Di quello che hai creato, lasciamo fuori solo ciò che è illegale condividere. Ti diciamo che cosa abbiamo lasciato fuori e perché. La copia non contiene nemmeno i dati su altre persone, le nostre note interne né alcuni dati di sicurezza e protezione. Mancano in ogni download dei dati. Se la legge o un caso di polizia ci fa aspettare, mandiamo la copia più tardi. Se non hai mai confermato il tuo indirizzo email, scrivici da quell’indirizzo e ti mandiamo il link. Il link funziona per un massimo di 7 giorni. Se non funziona più, chiedicene uno nuovo.

Che cosa eliminiamo. Eliminiamo le storie e tutto il resto dell’account chiuso 12 mesi dopo l’inizio dell’espulsione. Ti scriviamo per email 30 giorni prima. Le eliminiamo prima, 30 giorni dopo la chiusura dell’account, in due casi. O abbiamo buoni motivi per pensare che tu non abbia l’età per iscriverti nel tuo paese, o un genitore o tutore deve dare il consenso e non l’ha dato. Prima ti mandiamo la copia. Puoi chiederci di eliminarle prima. In quel caso ti mandiamo prima la copia e le eliminiamo entro un mese dalla tua richiesta. Finché è aperto un reclamo, un caso o l’ordine di un’autorità, aspettiamo con gli elementi che ne sono oggetto. Dopo che abbiamo eliminato qualcosa, non possiamo recuperarlo, nemmeno se il tuo reclamo viene accolto. L’Informativa sulla privacy dice che cosa conserviamo.

Account che nessuno usa. Se nessuno accede a un account per 5 anni, lo chiudiamo e lo eliminiamo. Prima mandiamo le email descritte nell’Informativa sulla privacy. Poi conserviamo le sue storie, i capitoli e lo Story Atlas (non le immagini) in un archivio privato per altri 5 anni. Nessuno legge l’archivio. Per riavere le storie, apri un nuovo account con lo stesso indirizzo email e dimostra che quello vecchio era tuo. Se elimini tu il tuo account, non archiviamo niente.

Se chiudiamo {{productName}}, te lo diciamo almeno 60 giorni prima, così puoi scaricare i tuoi dati e le tue storie.

Se un membro muore. Può scriverci un familiare o la persona che si occupa della sua eredità. Chiudiamo l’account e, dove la legge lo permette, diciamo come si possono conservare le storie.

Che cosa resta dopo la fine. Le sezioni 4 (per i post nei forum che restano pubblicati), 7, 9, 16 e 17 continuano ad applicarsi dopo la fine dell’accordo.

## 16. La nostra responsabilità

**In breve**

- Lavoriamo perché {{productName}} sia sicuro e funzioni, ma a volte può guastarsi.
- Siamo responsabili dei danni che causiamo, come dice la legge. I tuoi diritti di consumatore restano.
- Alcuni classici sono documenti storici che non approviamo. Li apri per tua scelta e rispondi di quello che ne fai.

**Testo completo**

Lavoriamo perché {{productName}} sia sicuro, riservato e funzionante e per rispettare queste condizioni. Non possiamo promettere che sia sempre disponibile o senza errori. Possiamo cambiare o togliere delle funzioni. Se ne togliamo una su cui conti, te lo diciamo con un buon anticipo.

La legge dà ai consumatori una garanzia legale per i servizi digitali, e tu la conservi. Se {{productName}} non funziona come descritto in queste condizioni, lo sistemiamo. Hai anche i rimedi previsti dalla legge.

Siamo responsabili dei danni prevedibili che causiamo violando queste condizioni o la legge. Niente in queste condizioni limita:

- la nostra responsabilità per morte o lesioni personali;
- la nostra responsabilità per danni causati con dolo o colpa grave;
- qualsiasi tuo diritto di consumatore che la legge non ci permette di limitare.

Non siamo responsabili di quello che pubblicano gli altri. Interveniamo però sulle segnalazioni, come spiegano queste condizioni.

Documenti storici nella biblioteca. Alcuni classici della biblioteca sono documenti storici che esprimono opinioni che rifiutiamo. Un esempio sono gli scritti politici estremisti di estrema destra o di estrema sinistra. Li ospitiamo solo perché le persone possano studiare e capire la storia. Ospitarli non vuol dire che siamo d’accordo o che li consigliamo.

- Classificazione Adulti: queste opere sono classificate Adulti.
- Conferma obbligatoria: devi confermare un avviso prima di leggerle.
- Limiti legali: sono nascoste nei paesi in cui la legge le vieta.
- La tua responsabilità: leggerle è una tua scelta, e rispondi di quello che fai con ciò che leggi. Nei limiti permessi dalla legge, non siamo responsabili delle opinioni, delle scelte o delle azioni di nessun lettore. Conserviamo ogni responsabilità che la legge non ci permette di limitare (vedi sopra).

## 17. Reclami, legge e tribunali

**In breve**

- Parlane prima con noi. Rispondiamo in rumeno o in inglese.
- Si applica la legge svedese, ma conservi la protezione dei consumatori del paese in cui vivi e puoi rivolgerti a un tribunale lì.

**Testo completo**

Se qualcosa va storto, prima diccelo tramite Contattaci o all’indirizzo di contatto. Per le decisioni su contenuti o account, usa la procedura di reclamo della sezione 9.

Se non ti soddisfa come abbiamo gestito un reclamo, puoi rivolgerti a:

- Allmänna reklamationsnämnden (ARN, l’organismo svedese per le controversie dei consumatori), o l’organismo per i consumatori del paese in cui vivi;
- Konsumentverket (l’autorità svedese per i consumatori), o l’autorità per i consumatori del paese in cui vivi, per esempio ANPC in Romania;
- PTS (che dal 1º gennaio 2027 si chiama Digitaliseringsmyndigheten), l’autorità svedese che vigila sulle piattaforme online, o il coordinatore dei servizi digitali del tuo paese dell’UE, per esempio ANCOM in Romania.

A queste condizioni si applica la legge svedese. Ovunque tu viva, nell’UE o altrove, conservi la protezione delle norme imperative sui consumatori del tuo paese. Puoi rivolgerti a un tribunale lì. Non chiediamo mai ai consumatori di rinunciare al diritto di andare in tribunale o di partecipare a un’azione collettiva.

Se un tribunale ritiene invalida una parte di queste condizioni, il resto continua ad applicarsi. Se non facciamo valere subito una condizione, possiamo comunque farla valere più tardi.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'pt', $legal_text$Termos de uso$legal_text$,
  $legal_text$## Em resumo

- Este é o contrato entre você e {{operatorName}}, o fundador que mantém o {{productName}}.
- Informe sua data de nascimento verdadeira ao criar a conta. Se ela se mostrar falsa, encerramos a conta.
- O que você escreve continua seu. Você nos dá uma permissão limitada e gratuita para mostrá-lo, que acaba quando você o exclui. Nunca o usamos para treinar IA.
- Classifique suas histórias com honestidade e siga as Regras da comunidade.
- Uma pessoa lê cada denúncia. Podemos ocultar ou limitar conteúdo ou remover uma parte ilegal, mas nunca mudamos suas palavras, e sempre dizemos por quê.
- Você pode contestar qualquer decisão, e mantém todos os direitos que a lei dá a você como consumidor.

## No que acreditamos

O que se escreve é de quem escreveu. No {{productName}}, qualquer pessoa pode escrever, ser lida e conversar sobre histórias. Ninguém precisa abrir mão da própria obra, ser rastreado ou se sentir inseguro para isso. Estes termos dizem o que fazemos, o que nunca fazemos e o que pedimos a você.

## 1. Este contrato

**Em resumo**

- Estes termos, o Aviso de privacidade e as Regras da comunidade são um só contrato.
- Você os aceita quando cria uma conta. Quem visita o site e só lê aceita as partes sobre o uso do site.

**Texto completo**

Estes termos são o contrato entre você e {{operatorName}} (“nós”), que mantém o {{productName}} como pessoa física. Se uma empresa assumir o {{productName}} no futuro, avisaremos você antes que isso aconteça. O contrato passa então para a empresa, nos mesmos termos. Nossos dados de contato estão na página de contato.

O Aviso de privacidade e as Regras da comunidade fazem parte deste contrato. Alguns recursos têm regras próprias, por exemplo um concurso ou um espaço de turma. Mostramos essas regras antes de você usar o recurso. Elas se somam a estes termos. Nunca tiram um direito que estes termos dão a você.

Se você lê o {{productName}} sem conta, as seções 6, 7, 8 e 16 também valem para você.

## 2. Quem pode criar conta

**Em resumo**

- A idade mínima para criar conta depende do país em que você mora. A lista “Idades por país”, abaixo destes termos, mostra qual é.
- Pedimos sua data de nascimento completa. Ela tem de ser verdadeira. Ninguém mais no {{productName}} a vê.
- No Reino Unido, na Austrália e no Brasil, a Didit também verifica sua idade quando você cria a conta. Só guardamos o resultado.
- Se sua data de nascimento se mostrar falsa, encerramos a conta.
- Se você ainda não tem a idade de consentimento digital do seu país (16 anos na Romênia), sua mãe, seu pai ou seu responsável legal também precisa dizer sim.

**Texto completo**

Idade. A idade mínima para criar conta depende do país em que você mora. “Idades por país”, abaixo destes termos, lista todas as regras que aplicamos. Se você ainda não tem a idade mínima, não pode criar conta, e não guardamos nada do que digitou. Você pode tentar de novo quando tiver a idade.

Seu país. Não perguntamos em que país você mora. Nós o identificamos pela sua conexão quando você cria a conta. Depois aplicamos à sua conta as regras desse país. Se você se mudar, ou se identificamos o país errado, avise pelo Fale conosco.

Não esconda onde você está ao criar a conta, por exemplo com uma VPN. Se fizer isso, podemos aplicar as regras do país errado. Essa responsabilidade é sua, não nossa. Você ainda precisa seguir as regras de idade do país em que mora. Podemos encerrar sua conta se descobrirmos que você escondeu onde estava, com uma VPN ou de outra forma.

Fora do Reino Unido, da Austrália e do Brasil, é pela sua data de nascimento que sabemos sua idade. As proteções para menores de 18 anos, nestes termos e nas Regras da comunidade, valem a partir da data que você informa.

Sua data de nascimento. Quando você cria a conta, pedimos sua data de nascimento completa. Nós a usamos para aplicar as regras de idade no dia certo. Essas regras decidem:

- quais histórias você pode ver;
- quando valem as proteções para menores de 18 anos;
- se a mãe, o pai ou o responsável legal precisa concordar, onde seu país exige.

Ninguém mais no {{productName}} pode ver sua data de nascimento, sua idade ou o resultado de uma verificação. Você não pode mudar sua data de nascimento por conta própria. Se você errou, escreva para nós. Nós a corrigimos quando tivermos certeza de que a nova data está certa.

Sua data de nascimento precisa ser verdadeira. Uma data de nascimento falsa viola estes termos. Às vezes temos bons motivos para achar que uma data é falsa, por exemplo por causa de:

- uma denúncia;
- algo que você publicou;
- algo que você nos contou.

Podemos então pedir uma prova de idade, e uma pessoa da nossa equipe a verifica. Enquanto verificamos, você só pode ler. Encerramos a conta se a data era falsa, ou se você não enviar a prova de idade em até 14 dias. Valem então as regras de encerramento da seção 15. Se você enviar a prova mais tarde e ela mostrar que a data era verdadeira, abrimos a conta de novo.

Você é mãe, pai ou responsável legal? Se acha que seu filho ou sua filha criou conta com uma data de nascimento falsa, escreva para nós e vamos agir.

A verificação de idade no Reino Unido, na Austrália e no Brasil. A lei desses países pede que as plataformas verifiquem a idade de verdade. Por isso, se você cria a conta em um deles, a Didit verifica sua idade no cadastro. Você tira uma selfie rápida na página da Didit. A Didit estima sua idade a partir dela.

Guardamos só o resultado (por exemplo, “18 anos ou mais”), como a verificação foi feita e quando. Nunca recebemos a foto. Até uma verificação dar certo, você só pode ler.

Às vezes a estimativa não bate com a data de nascimento que você informou. Nunca encerramos uma conta só por causa da estimativa. Abrimos um pedido de ajuda e pedimos uma prova de idade. Envie o documento inteiro, não uma cópia coberta ou cortada. Uma pessoa da nossa equipe o verifica. O Aviso de privacidade explica isso em “Prova de idade”.

Excluímos a conta se nenhuma verificação der certo em 14 dias e você não tiver enviado a prova de idade. Se você escreveu algo no {{productName}}, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Podemos incluir a verificação em mais países quando a lei deles exigir. Avisaremos antes os membros de lá.

Os 14 dias da verificação de idade começam quando você cria a conta. Eles recomeçam se você se mudar para um país em que a lei pede a verificação, ou quando pedimos uma prova de idade. Se a mãe, o pai ou o responsável legal for enviar a prova, esperamos até o link dessa pessoa vencer.

Se você ainda não tem a idade de consentimento digital do seu país. Em todo país há uma idade abaixo da qual a mãe, o pai ou o responsável legal também precisa dizer sim. É 16 anos na Romênia, 13 no Reino Unido e 14 em Quebec. É 16 em qualquer país que nossa tabela não lista.

Você nos dá o e-mail da sua mãe, do seu pai ou do seu responsável legal, e enviamos um link a essa pessoa. Até ela concordar, você só pode ler. Se ela disser não, ou não responder em 14 dias, excluímos a conta e os dados dela, e avisamos você. Se ela não responder e você tiver escrito algo no {{productName}}, mandamos antes um e-mail e esperamos pelo menos 7 dias depois dele. Sua mãe, seu pai ou seu responsável legal concorda com estes termos junto com você.

Membros que criaram conta antes de 12 de dezembro de 2026. Na próxima vez que você entrar, pedimos sua data de nascimento completa. Também pedimos que confirme seu e-mail, se ainda não confirmou. Até as duas coisas estarem feitas, você pode ler, mas não pode postar, comentar nem mandar mensagens.

Entrar com Google, Microsoft ou Discord. Esses serviços não nos dizem sua idade, então a data de nascimento e, onde for o caso, a verificação de idade continuam valendo.

Docentes. Adultos podem receber o selo Docente depois que a escola deles assinar um acordo conosco. Nossa equipe verifica se eles ensinam lá e exclui qualquer prova que enviarem. Esta regra vale para os novos selos. O selo permite criar espaços de turma. Ele não é uma verificação de antecedentes.

## 3. Sua conta

**Em resumo**

- Uma pessoa, uma conta. Guarde sua senha só para você.
- Avise imediatamente se outra pessoa entrar na conta.
- As contas da equipe são separadas e não podem ser usadas como contas de membro.

**Texto completo**

Sua conta é só sua. Não a compartilhe, não a venda e não deixe mais ninguém usá-la. Use um e-mail ao qual você tenha acesso, porque nós o usamos para manter sua conta segura. Se você perder esse e-mail, talvez não possamos devolver a conta.

Guarde sua senha em segurança e use uma diferente das suas outras contas. Se achar que outra pessoa entrou, mude a senha, saia de todos os dispositivos em Configurações e avise a gente. Não responsabilizamos você pelo que alguém fez depois que você nos avisou de que essa pessoa tinha entrado.

Você escolhe um nome de usuário e pode acrescentar um pseudônimo. Os dois precisam seguir as Regras da comunidade e não podem fingir ser outra pessoa, nossa equipe incluída. Os nomes de usuário terminados em _{{productName}} são da nossa equipe. Você pode mudar seu pseudônimo uma vez a cada 30 dias.

Você pode ter uma conta. Se encerramos uma conta sua por quebrar as regras, você não pode abrir outra enquanto o banimento durar, a menos que concordemos por escrito. A seção 15 diz quanto dura um banimento.

## 4. O que você escreve continua seu

**Em resumo**

- Você mantém todos os direitos sobre o que escreve.
- Você nos dá uma permissão limitada e gratuita para guardar e mostrar sua obra aos leitores que suas configurações permitem. Ela acaba quando você exclui a obra.
- Nunca vendemos nem adaptamos sua obra. Nunca a usamos para treinar IA e nunca deixamos ninguém fazer isso.

**Texto completo**

O que você escreve é seu. Você mantém os direitos autorais sobre suas histórias, poemas, peças, ensaios, comentários, posts e imagens. Você também mantém seus direitos morais de autor. Você escolhe o nome que sua obra leva, e sua obra fica íntegra.

A permissão que você nos dá. Quando você salva ou publica algo no {{productName}}, você nos dá uma licença nestes termos:

- O que ela cobre. Podemos guardar sua obra e mostrá-la aos leitores que suas configurações permitem. Podemos mostrá-la no site do {{productName}} e, quando existirem, nos aplicativos do {{productName}}. Podemos copiá-la só na medida em que o funcionamento do {{productName}} precisa. Isso quer dizer nosso banco de dados, nossos backups e caches de curta duração (cópias temporárias que ajudam as páginas a carregar mais rápido).
- As versões técnicas que isso exige. Podemos redimensionar imagens e ajustar o texto a telas diferentes. Podemos mostrar o cartão da sua história (capa, título, sinopse e pseudônimo) em prateleiras, em listas e em prévias de links. Podemos deixar os buscadores verem o que suas configurações e sua idade permitem. Podemos pôr sua obra nos arquivos de exportação que você pede.
- O que ela nunca cobre. Não podemos vender sua obra, imprimi-la nem fazer um e-book dela. Não podemos traduzi-la, adaptá-la nem modificá-la. Há uma exceção. Se sua obra for denunciada e nossa equipe de moderação não souber ler o idioma, uma máquina pode traduzi-la para a equipe, só para que ela possa decidir sobre a denúncia. Não podemos usá-la em publicidade fora do {{productName}}. Não podemos dá-la a ninguém para fins próprios. Não podemos usá-la, nem deixar ninguém usá-la, para treinar ou melhorar IA. Se um dia quisermos alguma dessas coisas, pedimos antes a você, em separado e por escrito.
- Não exclusiva, mundial e gratuita. Não exclusiva quer dizer que você pode publicar sua obra em qualquer outro lugar. Mundial quer dizer que leitores podem vê-la onde quer que o {{productName}} esteja aberto. Gratuita quer dizer que nenhum de nós paga ao outro pela licença.
- Empresas que nos ajudam. Algumas empresas hospedam e operam o {{productName}} para nós, e o Aviso de privacidade as lista. Elas só podem lidar com sua obra para fazer esse trabalho para nós.
- Quanto tempo ela dura. Ela acaba quando você exclui a obra, ou quando a obra é excluída com sua conta. Cópias podem ficar em caches por até 7 dias e em backups por até 30 dias. Guardamos uma cópia por mais tempo só em três casos. A lei exige. Precisamos dela para uma denúncia aberta, um processo ou uma ordem de uma autoridade. Ou é a cópia de um texto denunciado (seção 8). Nos dois primeiros casos, nós a guardamos só enquanto isso durar. O Aviso de privacidade diz por quanto tempo guardamos a cópia de um texto denunciado.
- Quem a detém: o operador indicado na página de contato. Se uma empresa assumir o {{productName}} no futuro, a licença passa para ela nos mesmos termos.

IA e coleta automática. Reservamos os direitos sobre os textos dos membros contra a mineração de textos e dados. Mineração de textos e dados quer dizer usar programas para analisar grandes quantidades de texto. Declaramos isso no formato legível por máquina que o direito da UE reconhece, para que os programas também possam ler.

O texto das histórias dos membros (os capítulos) está fechado a todos os robôs de IA que conhecemos. Ele nunca é usado para treinar IA. Toda empresa que lida com sua obra para nós está obrigada por contrato a não usá-la para treinar IA.

Buscadores e ferramentas de IA podem abrir a página de entrada de uma história e os perfis de membros adultos, para que as pessoas os encontrem. A página de entrada mostra o título, o pseudônimo de quem escreveu, a sinopse e as tags. Buscadores e ferramentas de busca com IA também podem ler o texto da maioria dos clássicos em domínio público.

Posts nos fóruns. Quando você exclui sua conta, seus posts nos fóruns ficam, para que as conversas ainda façam sentido, com o nome “Conta excluída”. A licença desses posts dura enquanto eles estiverem no ar. Exclua um post antes de sair se quiser que ele suma, ou peça que retiremos dele suas informações pessoais.

Sua cópia. Você pode baixar suas histórias como arquivos Word em Configurações a qualquer momento. Guarde uma cópia sua de tudo o que importa para você.

Proteção contra cópia. Desativamos o botão direito e a cópia no texto dos capítulos. Isso dificulta a cópia, mas não a impede: capturas de tela ainda funcionam.

## 5. O que você posta

**Em resumo**

- Poste só o que você escreveu ou pode compartilhar.
- Classifique cada história com honestidade: Para todos, Jovens adultos ou Adultos.
- Identifique fanfic, paródia e ajuda de IA.
- Uma classificação nunca torna permitido um conteúdo proibido.

**Texto completo**

Você é responsável por tudo o que publica, posta, comenta, envia ao site ou manda a alguém.

Sua própria obra. Poste só textos que você escreveu ou que tem o direito de compartilhar. Obras em domínio público podem, se você disser que são. Citações curtas podem, para resenha, crítica, comentário ou paródia, se você disser o autor e a fonte. Copiar o texto de outra pessoa e apresentá-lo como seu é plágio, e nós o removemos.

Fanfic. Você pode postar fanfic, paródia e outras obras baseadas no mundo de outra pessoa se seguir estas regras:

- o texto é seu;
- ele não é vendido;
- ele não copia trechos longos do original;
- você o identifica ao publicar.

Se um titular de direitos nos disser que uma obra de fã viola os direitos dele, seguimos a seção 7.

Pessoas reais. Você pode escrever ficção sobre figuras públicas reais se deixar claro que é ficção. Você não pode:

- escrever conteúdo sexual sobre nenhuma pessoa real;
- pôr informações privadas de pessoas reais em uma história;
- usar a ficção para assediar, ameaçar ou ridicularizar uma pessoa que não é pública.

Classificações. Classifique cada história como Para todos, Jovens adultos ou Adultos, pela parte mais forte dela. O “i” ao lado de cada classificação diz para quem ela é, e as Regras da comunidade também. Leitores mais novos que uma classificação não podem encontrar nem abrir a história, e escritores mais novos que uma classificação não podem publicar com ela. Assim, só membros com 18 anos ou mais podem ler ou publicar histórias para Adultos. Se acharmos que uma classificação é baixa demais, nós a subimos e dizemos por quê. Nunca baixamos uma classificação que você escolheu. Uma classificação nunca permite algo que as Regras da comunidade proíbem.

Escrever com IA. Ao publicar, escolha “Sem IA”, “IA para ideias ou para o esboço” ou “Escrita em parte por IA”. Às vezes vários leitores denunciam que uma IA escreveu uma história e que a pessoa não disse isso. Se nossos moderadores confirmarem, a história recebe a etiqueta “Escrita por IA, não declarada” e você recebe um alerta. Nunca usamos pontuações de detectores de IA para decidir, porque elas erram muitas vezes.

Imagens. Você pode enviar qualquer imagem que não mostre nenhuma pessoa real e que nunca mostre nudez nem sexo. Isso vale também para histórias para Adultos. Podemos verificar as imagens quando são enviadas, e uma pessoa olha cada imagem denunciada. Se uma imagem mostra alguém com menos de 18 anos de forma sexual, nós a removemos na hora e encerramos a conta. Também denunciamos o caso às autoridades onde a lei exige.

## 6. O que ninguém pode fazer no {{productName}}

**Em resumo**

- Não quebrar a lei, as Regras da comunidade nem os direitos de outras pessoas.
- Nada de robôs, coleta automática, contas falsas, leituras falsas ou formas de burlar nossos limites.
- Nada de denúncias falsas.

**Texto completo**

Com ou sem conta, você não pode:

- postar ou mandar nada ilegal, nem nada que as Regras da comunidade proíbem;
- fingir ser outra pessoa, nossa equipe incluída;
- mandar spam, correntes ou seguir contas em massa, nem fazer publicidade fora dos lugares que permitimos;
- inflar leituras, curtidas, seguidores ou níveis com robôs, contas extras ou trocas;
- copiar, coletar, rastrear ou baixar conteúdo do {{productName}} por meios automáticos (os buscadores podem rastrear o que nossas configurações permitem);
- usar conteúdo do {{productName}} para montar um conjunto de dados ou treinar IA;
- burlar nossas regras de idade, recursos de segurança, bloqueios, limites de uso ou uma suspensão;
- abrir uma conta nova enquanto durar um banimento seu;
- quebrar, sobrecarregar, sondar ou atacar o {{productName}};
- tentar chegar a dados que você não pode ver;
- fazer denúncias que você sabe que são falsas, ou denunciar a mesma coisa várias vezes para assediar alguém.

Se você fizer denúncias falsas ou repetidas, podemos deixar de tratar suas denúncias por um tempo. Dizemos por quê. Se encontrar uma falha de segurança, avise no endereço de contato.

## 7. Avisos de direitos autorais e plágio

**Em resumo**

- Se alguém postou sua obra sem permissão, avise pelo formulário de denúncia.
- Quem publicou pode responder. Decidimos com base nos fatos e avisamos vocês dois.
- Três violações de direitos autorais confirmadas encerram uma conta.

**Texto completo**

Se você acha que algo no {{productName}} viola seus direitos autorais ou outro direito, use o formulário de denúncia. Escolha “Copiado de uma obra publicada” se o texto vem de um livro ou de um artigo. Escolha “Direitos autorais” para qualquer outra cópia da sua obra, e “Outro” para qualquer outro direito. Diga:

- quem é você;
- qual obra é sua;
- onde a cópia está no {{productName}};
- por que você acha que ela viola seus direitos.

Podemos pedir provas.

Contamos a quem publicou o que foi denunciado, e essa pessoa pode responder. Se o aviso for claro e bem fundamentado, removemos ou ocultamos a cópia. Mandamos a quem publicou uma exposição de motivos, que é uma mensagem que diz o que fizemos e por quê (seção 8). Se quem publicou mostrar que o aviso estava errado, colocamos a obra de volta e avisamos vocês dois.

Cada violação de direitos autorais confirmada é uma advertência. Uma advertência dura 12 meses. Uma conta com três advertências ativas é encerrada. Um caso grave, como enviar um livro publicado inteiro, pode encerrar uma conta na hora. Uma advertência é retirada se uma contranotificação ou uma reclamação for aceita.

## 8. Como funciona a moderação

**Em resumo**

- Uma pessoa lê cada denúncia. As mais graves vêm primeiro.
- Qualquer violação pode encerrar uma conta na hora. Quebrar a lei ou as regras de segurança sempre encerra.
- Nas Regras da comunidade, em geral alertamos primeiro. Depois de três advertências, a violação seguinte encerra a conta.
- Nunca editamos suas palavras, e você sempre fica sabendo por quê.

**Texto completo**

Nossa própria equipe modera o {{productName}}, em romeno e em inglês. Não usamos empresas de moderação externas. Não analisamos seus textos automaticamente. Agimos a partir de denúncias. Quando alguém denuncia algo, ou quando abrimos um caso sobre isso de outra forma, salvamos uma cópia do texto como ele estava naquele momento, para que uma alteração feita depois não o esconda. Só as pessoas da equipe que podem abrir o caso podem ver essa cópia. Se nossa equipe de moderação não souber ler o idioma de uma denúncia, uma máquina pode traduzi-la para a equipe. Quem decide é sempre uma pessoa. Qualquer pessoa pode denunciar uma história, um capítulo, um comentário, um perfil, um espaço, um tópico, um post, uma imagem ou uma mensagem, com ou sem conta. Tratamos primeiro de tudo o que possa pôr uma criança ou adolescente em risco.

O que podemos fazer. Se algo viola a lei, estes termos ou as Regras da comunidade, podemos:

- ocultar uma história, um capítulo ou um post, ou limitar quem pode ver;
- mudar as configurações dela: onde pode ser lida, se os comentários estão ativados, a classificação (só para subir) e as etiquetas;
- corrigir os detalhes dela: categoria, tags ou idioma;
- remover uma parte ilegal, ou informações pessoais de alguém. Cortamos exatamente esse trecho e deixamos visível a marca “[Removido pela equipe de moderação]”;
- ocultar uma capa (aparece no lugar uma capa automática) ou ocultar um título nas telas públicas até você mudá-lo;
- acrescentar uma nota a uma história que confirmamos ser cópia, ou removê-la;
- alertar você, limitar por um tempo o que você pode fazer, suspender sua conta ou encerrá-la.

Como escolhemos. Quebrar estes termos ou as Regras da comunidade pode fazer sua conta ser encerrada na hora, sem alerta antes. O que fazemos em geral depende do tipo de regra que você quebrou.

Encerramento na hora. Algumas regras mantêm o {{productName}} dentro da lei e seguro. Se você quebrar a lei ou uma dessas regras, encerramos a conta na hora, sem alerta. Isso inclui:

- causar dano a uma criança ou adolescente, ou aliciar menores de idade;
- conteúdo terrorista;
- ameaças reais de violência;
- compartilhar imagens íntimas de alguém;
- informar uma data de nascimento falsa;
- esconder onde você está ao criar a conta, por exemplo com uma VPN;
- burlar uma verificação de idade, o consentimento da mãe, do pai ou do responsável legal ou um banimento;
- usar a conta ou a identidade de outra pessoa;
- comprar ou vender contas.

Se antes precisarmos verificar algo, por exemplo uma tradução, suspendemos a conta até terminar de verificar.

Também podemos avisar a polícia.

Alertas primeiro. As Regras da comunidade tratam de como nos tratamos uns aos outros, de classificações e etiquetas, de spam e de jogo limpo. Se você quebrar uma delas, primeiro tentamos entender o que aconteceu. Em geral, vamos passo a passo. Cada passo é uma advertência, e uma advertência fica na conta por 12 meses:

1. Primeira advertência: um alerta, e explicamos o que mudar.
1. Segunda advertência: um alerta e um limite por 7 dias, por exemplo sem comentários nem mensagens.
1. Terceira advertência: um alerta e uma suspensão por 30 dias.
1. Depois de três advertências, a violação seguinte encerra a conta.

Uma violação grave pode pular passos.

O que nunca fazemos. Nossa equipe nunca edita suas palavras, nem se você pedir. Nunca escrevemos um título novo para você.

Você sempre tem notícias nossas. Registramos cada passo. Podemos desfazer todos os passos, menos um: quando excluímos uma imagem que mostra abuso infantil, ela some de vez. Se removemos ou limitamos algo, ou limitamos sua conta, você recebe uma exposição de motivos. Ela diz:

- o que fizemos;
- os fatos;
- se uma ferramenta automática participou;
- a regra ou a lei em que nos baseamos;
- como contestar a decisão.

Só podemos demorar a avisar você onde a lei exige, por exemplo durante uma investigação policial.

As mensagens privadas não têm criptografia de ponta a ponta, o que quer dizer que tecnicamente podemos lê-las. Precisamos disso para verificar mensagens denunciadas. A equipe só lê uma mensagem privada quando ela faz parte de uma denúncia ou a lei exige.

Espaços. Quem é responsável por um espaço e os moderadores que essa pessoa escolhe cuidam do próprio espaço, e docentes moderam seus espaços de turma. Nossos moderadores podem agir em qualquer espaço, e a decisão deles vem primeiro.

Autoridades. Cumprimos uma ordem de remoção de conteúdo terrorista em até uma hora. Se soubermos que a vida ou a segurança de alguém está em risco, podemos avisar a polícia ou os serviços de emergência.

## 9. Contestar uma decisão

**Em resumo**

- Você pode pedir que olhemos de novo em até seis meses.
- Se ainda discordar, pode ir a um organismo extrajudicial certificado ou a um tribunal.

**Texto completo**

Você pode apresentar uma reclamação contra qualquer decisão sobre seu conteúdo ou sua conta. Quem denunciou algo também pode contestar nossa decisão sobre a denúncia. Você tem seis meses. Use o link na nossa mensagem ou Configurações. Sempre que possível, quem analisa é um moderador que não tomou a primeira decisão. Dizemos o resultado e por quê. Se erramos, desfazemos o passo.

Se você está na UE, também pode levar o caso a um organismo de resolução extrajudicial de litígios certificado segundo o Regulamento dos Serviços Digitais. Participamos de boa-fé. Você pode ir a um tribunal a qualquer momento.

## 10. Como ordenamos e recomendamos

**Em resumo**

- As prateleiras usam as leituras, as curtidas, os comentários, os compartilhamentos e os capítulos terminados de todos.
- Uma prateleira, “Porque você leu”, usa as histórias que você terminou. Você pode desativá-la.
- Patrocinadores nunca podem fazer uma história subir em uma lista.

**Texto completo**

A página Ler mistura prateleiras como Populares, Novas, Concluídas e Novas vozes, para que os leitores encontrem tanto escritores novos quanto os populares. O lugar de uma história em Populares vem das leituras, das curtidas, dos comentários, dos compartilhamentos e de quantos leitores terminam os capítulos dela. A atividade recente pesa mais. Nunca usamos os votos contra, que são privados. Nossa equipe escolhe os Destaques da semana.

Só uma prateleira se baseia no que você lê. “Porque você leu” sugere histórias a partir das que você terminou. Ela começa ativada para adultos e desativada para quem tem menos de 18 anos. Você pode ativá-la ou desativá-la em Configurações › Privacidade. “Histórias parecidas” usa só totais do que muitos leitores terminaram, sem nomes. As categorias e as tags que você escolhe decidem quais prateleiras você vê primeiro, e você pode mudá-las em Configurações. Você só vê histórias classificadas para sua idade. A página “Como funciona a ordem” lista cada sinal em palavras simples.

## 11. Anúncios e patrocinadores

**Em resumo**

- Hoje não há anúncios no {{productName}}.
- Se os incluirmos, vamos identificá-los e nunca personalizá-los. Eles nunca vão aparecer dentro de uma história. Vamos atualizar estes termos antes.

**Texto completo**

Hoje não há anúncios nem itens patrocinados no {{productName}}. Se incluirmos anúncios:

- nós os identificamos com a palavra “Anúncio”;
- nós os escolhemos só pela página na tela, nunca por algo sobre você;
- nunca os mostramos dentro do texto de uma história nem em espaços de turma;
- nunca os mostramos nas páginas de cadastro, de segurança, jurídicas e de ajuda;
- atualizamos estes termos e avisamos você antes de eles começarem.

Patrocinadores nunca terão voz sobre o que publicamos, ordenamos ou removemos.

## 12. Planos e Pro grátis

**Em resumo**

- O {{productName}} é grátis. O Pro é grátis por um tempo para os primeiros membros.
- O Pro grátis nunca vira um plano pago sozinho.
- Ainda não aceitamos pagamentos.

**Texto completo**

Por quanto tempo você tem o Pro grátis depende de como criou a conta:

- se criou a conta por um link de convite, 24 meses;
- se criar a conta até 31 de janeiro de 2027 (horário da Romênia), 12 meses;
- se as duas coisas valerem, o período mais longo.

Esses meses começam no dia da abertura dos planos. É o primeiro dia em que alguém pode comprar um plano pago no {{productName}}. Ainda não marcamos esse dia e avisaremos você quando marcarmos. Se você criar a conta depois desse dia por um link de convite, os meses começam no dia em que você criar a conta. A mesma regra vale se você criou a conta antes desta versão dos termos.

O Pro grátis não custa nada, e nunca pedimos seu cartão. Ele nunca vira um plano pago sozinho. Quando acaba, sua conta volta ao plano grátis, a menos que você mesmo escolha um plano pago. Mostramos no {{productName}} o que o Pro inclui. Avisamos você pelo menos 30 dias antes de o seu Pro grátis acabar.

Hoje não aceitamos pagamentos. Até aceitarmos, cada membro tem todos os recursos Premium de graça. Premium quer dizer o que o {{productName}} descreve como Premium no momento. Antes de aceitarmos pagamentos, vamos acrescentar os termos dos planos pagos e avisar você primeiro. Eles vão incluir seu direito de cancelar em até 14 dias, onde a lei o dá.

## 13. Outros serviços e links

Links em histórias e posts levam a sites que não controlamos.

## 14. Quando estes termos mudam

**Em resumo**

- Avisamos uma mudança importante com pelo menos 30 dias de antecedência, e você a aceita antes de postar de novo.
- Uma mudança nunca vale para o passado.

**Texto completo**

Só mudamos estes termos por um bom motivo:

- uma mudança na lei, ou uma ordem de uma autoridade;
- um recurso novo ou retirado;
- uma mudança em como mantemos o {{productName}}, por exemplo se uma empresa o assumir;
- mau uso ou um risco de segurança que precisamos tratar;
- para deixar os termos mais claros.

Em uma mudança importante, dizemos a você no {{productName}} e por e-mail o que mudou e por quê. Avisamos com pelo menos 30 dias de antecedência, a menos que a lei ou um risco de segurança exija que seja antes. Você pode continuar lendo, mas aceita a nova versão antes de postar de novo. Se não quiser aceitá-la, pode baixar seus dados e excluir sua conta.

Uma mudança nunca vale para coisas que aconteceram antes dela. A correção de um erro de digitação ou uma redação mais clara que não muda o sentido vale a partir do momento em que a publicamos.

Você pode ler estes termos em todos os idiomas que o {{productName}} oferece. Todas as versões são igualmente válidas. Se um dia forem diferentes, vale a que for mais favorável a você. Se uma versão curta e o texto completo parecerem se contradizer, vale o texto completo, e corrigimos a versão curta.

## 15. Saída, suspensão e encerramento

**Em resumo**

- Você pode excluir sua conta a qualquer momento, com 14 dias para mudar de ideia.
- Podemos suspender ou encerrar uma conta que quebra as regras (seção 8), e dizemos por quê.
- Contas sem uso são encerradas depois de 5 anos.

**Texto completo**

Sair. Você pode excluir sua conta a qualquer momento em Configurações. Nós a desativamos na hora e a excluímos de vez depois de 14 dias. Você pode mudar de ideia antes disso. Os backups que ainda a contêm são substituídos em até 30 dias depois disso. Excluímos suas histórias, seus capítulos e seus comentários junto com a conta. Seus posts nos fóruns ficam com o nome “Conta excluída”. Se quiser seus dados e suas histórias, baixe-os antes.

Suspensão. Enquanto sua conta está suspensa, você ainda pode entrar, ler, contestar a decisão e baixar seus dados. Você não pode postar, comentar nem mandar mensagens. Dizemos quanto tempo dura.

Encerramento. Se encerramos sua conta por quebrar as regras, ela continua encerrada. Você não pode abrir outra enquanto o banimento durar. Bloqueamos o e-mail que você usou. Podemos encerrar qualquer conta nova que, com bons motivos, acreditamos ser sua. Antes de encerrar uma conta, avisamos você e damos a chance de responder. Não fazemos isso quando o dano é grave ou a lei nos impede.

Quanto dura um banimento. Um banimento dura 3 anos. Os 3 anos começam no dia em que encerramos a conta. Se você apresentar uma reclamação, eles começam no dia em que a decidimos. Se encerramos a conta por causa de uma imagem sexual de uma criança ou adolescente, você nunca mais pode abrir outra. Se a encerramos só porque você não enviou a prova de idade, o banimento dura 12 meses. Se você tinha menos de 18 anos quando banimos você, pode pedir que o banimento acabe antes. Uma pessoa decide e diz a você por quê.

Uma cópia dos seus dados. Quando encerramos sua conta, mandamos por e-mail um link para uma cópia dos seus dados, com suas histórias dentro. Você não precisa pedir. Do que você criou, deixamos de fora só o que é ilegal compartilhar. Dizemos o que deixamos de fora e por quê. A cópia também não inclui dados sobre outras pessoas, nossas notas internas nem alguns dados de segurança e proteção. Eles ficam fora de todo download de dados. Se a lei ou um caso policial nos obriga a esperar, mandamos a cópia mais tarde. Se você nunca confirmou seu e-mail, escreva para nós desse endereço e mandamos o link. O link funciona por até 7 dias. Se ele não funcionar mais, peça um novo.

O que excluímos. Excluímos as histórias e tudo o mais que há na conta encerrada 12 meses depois do início do banimento. Mandamos um e-mail 30 dias antes. Excluímos antes, 30 dias depois de encerrar a conta, em dois casos. Ou temos bons motivos para achar que você ainda não tem a idade mínima para criar conta no seu país, ou a mãe, o pai ou o responsável legal precisa concordar e não concordou. Mandamos a cópia antes. Você pode pedir que excluamos mais cedo. Nesse caso, mandamos primeiro a cópia e excluímos em até um mês depois do seu pedido. Enquanto uma reclamação, um caso ou uma ordem de uma autoridade estiver em aberto, esperamos com os itens de que ele trata. Depois de excluir algo, não podemos trazê-lo de volta, nem se sua reclamação for aceita. O Aviso de privacidade diz o que guardamos.

Contas que ninguém usa. Se ninguém entrar em uma conta por 5 anos, nós a encerramos e a excluímos. Mandamos antes os e-mails descritos no Aviso de privacidade. Depois guardamos as histórias, os capítulos e o Story Atlas dela (não as imagens) em um arquivo privado por mais 5 anos. Ninguém lê o arquivo. Para ter as histórias de volta, abra uma conta nova com o mesmo e-mail e prove que a antiga era sua. Se você mesmo excluir sua conta, não arquivamos nada.

Se fecharmos o {{productName}}, avisamos você pelo menos 60 dias antes, para que possa baixar seus dados e suas histórias.

Se um membro morrer. Um familiar ou a pessoa que cuida da herança pode escrever para nós. Encerramos a conta e, onde a lei permite, dizemos como as histórias podem ser preservadas.

O que fica depois do fim. As seções 4 (para os posts nos fóruns que continuam no ar), 7, 9, 16 e 17 continuam valendo depois que o contrato acaba.

## 16. Nossa responsabilidade

**Em resumo**

- Trabalhamos para manter o {{productName}} seguro e no ar, mas às vezes ele pode falhar.
- Somos responsáveis pelos danos que causamos, como a lei diz. Seus direitos de consumidor continuam.
- Alguns clássicos são documentos históricos com os quais não concordamos. Você os abre por escolha própria e responde pelo que faz com eles.

**Texto completo**

Trabalhamos para manter o {{productName}} seguro, privado e no ar e para cumprir estes termos. Não podemos prometer que ele estará sempre disponível ou sem erros. Podemos mudar ou retirar recursos. Se retirarmos um de que você depende, avisamos com boa antecedência.

A lei dá aos consumidores uma garantia legal para serviços digitais, e você a mantém. Se o {{productName}} não funcionar como estes termos descrevem, nós o consertamos. Você também tem as soluções que a lei prevê.

Somos responsáveis pelos danos previsíveis que causamos ao violar estes termos ou a lei. Nada nestes termos limita:

- nossa responsabilidade por morte ou lesão corporal;
- nossa responsabilidade por danos causados de propósito ou por negligência grave;
- qualquer direito seu de consumidor que a lei não nos deixa limitar.

Não somos responsáveis pelo que outras pessoas postam. Mas agimos a partir de denúncias, como estes termos explicam.

Documentos históricos na biblioteca. Alguns clássicos da biblioteca são documentos históricos que expressam ideias que rejeitamos. Um exemplo são textos políticos extremistas de extrema direita ou de extrema esquerda. Nós os hospedamos só para que as pessoas possam estudar e entender a história. Hospedá-los não quer dizer que concordamos com eles ou que os recomendamos.

- Classificação Adultos: essas obras são classificadas como Adultos.
- Confirmação obrigatória: você precisa confirmar um aviso antes de lê-las.
- Limites legais: elas ficam ocultas nos países em que a lei as proíbe.
- Sua responsabilidade: lê-las é uma escolha sua, e você é responsável pelo que faz com o que lê. Na medida em que a lei permite, não somos responsáveis pelas opiniões, escolhas ou ações de nenhum leitor. Mantemos toda a responsabilidade que a lei não nos deixa limitar (veja acima).

## 17. Reclamações, a lei e os tribunais

**Em resumo**

- Fale primeiro com a gente. Respondemos em romeno ou em inglês.
- Vale a lei sueca, mas você mantém a proteção ao consumidor do país em que mora e pode ir a um tribunal lá.

**Texto completo**

Se algo der errado, fale primeiro com a gente pelo Fale conosco ou no endereço de contato. Para decisões sobre conteúdo ou contas, use os caminhos da seção 9.

Se não ficou satisfeito com a forma como tratamos uma reclamação, você pode ir a:

- Allmänna reklamationsnämnden (ARN, o órgão sueco para litígios de consumo), ou o órgão de defesa do consumidor onde você mora;
- Konsumentverket (a autoridade sueca do consumidor), ou a autoridade do consumidor onde você mora, por exemplo a ANPC na Romênia;
- PTS (chamada Digitaliseringsmyndigheten a partir de 1º de janeiro de 2027), a autoridade sueca que supervisiona as plataformas online, ou o Coordenador dos Serviços Digitais do seu próprio país da UE, por exemplo a ANCOM na Romênia.

A lei sueca rege estes termos. Onde quer que você more, na UE ou fora dela, você mantém a proteção das leis obrigatórias de defesa do consumidor do seu país. Você pode ir a um tribunal lá. Nunca pedimos que consumidores abram mão do direito de ir a um tribunal ou de participar de uma ação coletiva.

Se um tribunal considerar inválida uma parte destes termos, o resto continua valendo. Se não aplicarmos um termo na hora, ainda podemos aplicá-lo mais tarde.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'en', $legal_text$Privacy notice$legal_text$,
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'ro', $legal_text$Notă de confidențialitate$legal_text$,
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'sv', $legal_text$Integritetspolicy$legal_text$,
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
- closed-notices: meddelandena du har stängt högst upp på sidan. Raderas när du stänger fliken.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'nb', $legal_text$Personvernerklæring$legal_text$,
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
- closed-notices: meldingene du har lukket øverst på siden. Slettes når du lukker fanen.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'da', $legal_text$Privatlivspolitik$legal_text$,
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
- closed-notices: de meddelelser, du har lukket øverst på siden. Slettes, når du lukker fanen.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'de', $legal_text$Datenschutzerklärung$legal_text$,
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
- closed-notices: die Hinweise oben auf der Seite, die du geschlossen hast. Gelöscht, wenn du den Tab schließt.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'fr', $legal_text$Politique de confidentialité$legal_text$,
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
- closed-notices : les avis que tu as fermés en haut de la page. Supprimé quand tu fermes l’onglet.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'es', $legal_text$Política de privacidad$legal_text$,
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
- closed-notices: los avisos que cerraste en la parte superior de la página. Se elimina cuando cierras la pestaña.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'it', $legal_text$Informativa sulla privacy$legal_text$,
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
- closed-notices: gli avvisi che hai chiuso in cima alla pagina. Eliminato quando chiudi la scheda.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.5', 'pt', $legal_text$Aviso de privacidade$legal_text$,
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
- closed-notices: os avisos que você fechou no topo da página. Excluído quando você fecha a aba.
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
  false, false, least(now() - interval '1 hour', timestamptz '2026-12-31T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'privacy';
