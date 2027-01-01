/*
 * Migration: Terms of use 1.4, Community guidelines 1.2 and Contact 1.3, in ten languages (stories
 * S1-E14-24, S1-E14-23 and S1-E14-25).
 *
 * Why, Terms (LEGAL, 1 Jan 2027): the page says which simple checks run before something is posted
 * (DSA art. 14(1)) and that the apps don't show Adult works (S1-E5-53).
 * Why, Community guidelines section 3 (Robert, 1 Jan 2027, 01:55 and 01:56 UTC: "they should be banned
 * for under 18", "we will not remove them"): some old classics come back, rated Adult. They open only
 * after this page is live.
 * Why, Contact section 3 (LEGAL, 1 Jan 2027): one sentence goes, because nobody can be on call at all
 * times. The one hour stays.
 *
 * LEGAL decided that none of the changes is an important one (is_material = false), so nobody accepts
 * anything again. English and Romanian by the LEGAL thread, the eight others by the LANGUAGES thread.
 *
 * How: the output of scripts/build-legal-migration.ts, from content/legal/ and its language folders;
 * brand values are {{tokens}} the Legal centre fills in from src/config/brand.ts. Do not edit the
 * texts by hand. Two things differ from the output: a version counts from the start of 4 January 2027,
 * or from an hour ago on a database that runs this earlier, and the last step adds the line about what
 * changed. Another release day means another date here and in the 30 drafts.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Legal
 * centre. Guarded by supabase/tests/database/748-legal-terms-1-4-guidelines-1-2-contact-1-3.test.sql.
 */
insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'en', $legal_text$Terms of use$legal_text$,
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

Ratings. Rate every story Everyone, Young Adult or Adult, by its strongest part. The “i” next to each rating says who it is for, and so do the Community guidelines. Readers younger than a rating can’t find or open the story, and writers younger than a rating can’t publish at it. So only members of 18 and over can read or publish Adult stories. Our apps, once they exist, don’t show Adult works. Members of 18 and over can read them on the website. If we think a rating is too low, we raise it and tell you why. We never lower a rating you chose. A rating never allows something the Community guidelines ban.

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

Our own team moderates {{productName}}, in Romanian and English. We don’t use outside moderation companies. We don’t scan published writing automatically. A few simple checks run before something is posted. We refuse usernames and pen names with swearwords, and names that look like our team or like another member. We refuse unsafe links and code in any text. In its first day, a new account can add only a few links to a comment. If a comment has words that can hurt, we ask if you still want to send it, and you decide. We also limit how long a text can be and how often you can post. No automatic check takes down a text that is already published. We act on reports. When someone reports something, or we open a case about it in another way, we save a copy of its text as it was at that moment, so changing the text later doesn’t hide it. Only staff who may open the case can see that copy. If our moderators can’t read the language of a report, a machine may translate it for them. A person always decides. Anyone can report a story, chapter, comment, profile, space, thread, post, picture or message, with or without an account. We deal first with anything that may put a child at risk.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'ro', $legal_text$Termeni de utilizare$legal_text$,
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

Clasificări. Clasifică fiecare poveste Pentru toți, Young Adult sau Adulți, după partea ei cea mai puternică. „i”-ul de lângă fiecare clasificare spune pentru cine este, la fel ca Regulile comunității. Cititorii mai tineri decât o clasificare nu pot găsi și nu pot deschide povestea, iar scriitorii mai tineri decât ea nu pot publica la acea clasificare. Așadar, doar membrii de la 18 ani în sus pot citi sau publica povești pentru Adulți. Aplicațiile noastre, când vor exista, nu arată texte clasificate Adulți. Membrii de la 18 ani în sus le pot citi pe site. Dacă credem că o clasificare e prea mică, o ridicăm și îți spunem de ce. Nu coborâm niciodată o clasificare aleasă de tine. O clasificare nu permite niciodată ceva ce Regulile comunității interzic.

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

Echipa noastră moderează {{productName}}, în română și engleză. Nu folosim companii de moderare din afară. Nu scanăm automat textele publicate. Înainte să postezi ceva, rulează câteva verificări simple. Refuzăm numele de utilizator și pseudonimele cu înjurături, precum și numele care seamănă cu echipa noastră sau cu alt membru. Refuzăm linkurile nesigure și codul în orice text. În prima zi, un cont nou poate pune doar câteva linkuri într-un comentariu. Dacă un comentariu are cuvinte care pot răni, te întrebăm dacă vrei totuși să îl trimiți, iar tu decizi. Limităm și cât de lung poate fi un text și cât de des poți posta. Nicio verificare automată nu retrage un text deja publicat. Acționăm pe baza raportărilor. Când cineva raportează ceva sau când deschidem un caz în alt mod, salvăm o copie a textului așa cum era în acel moment, ca o schimbare de mai târziu să nu îl ascundă. Doar cei din echipă care pot deschide cazul văd această copie. Dacă moderatorii noștri nu cunosc limba unei raportări, textul poate fi tradus automat pentru ei. Decizia o ia întotdeauna o persoană. Oricine poate raporta, cu sau fără cont. Se pot raporta povești, capitole, comentarii, profiluri, spații, discuții, postări, imagini și mesaje. Ne ocupăm întâi de tot ce poate pune un copil în pericol.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'sv', $legal_text$Användarvillkor$legal_text$,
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

Åldersgränser. Sätt åldersgränsen För alla, Unga vuxna eller Vuxna på varje berättelse, efter den starkaste delen. Ett ”i” bredvid varje åldersgräns säger vem den är för, och det gör också Riktlinjerna för gemenskapen. Läsare som är yngre än åldersgränsen kan inte hitta eller öppna berättelsen, och skribenter som är yngre än åldersgränsen kan inte publicera med den. Bara medlemmar som är 18 år eller äldre kan alltså läsa eller publicera berättelser med åldersgränsen Vuxna. Våra appar visar, när de finns, inga verk med åldersgränsen Vuxna. Medlemmar som är 18 år eller äldre kan läsa dem på webbplatsen. Om vi tycker att en åldersgräns är för låg höjer vi den och berättar varför. Vi sänker aldrig en åldersgräns som du har valt. En åldersgräns tillåter aldrig något som Riktlinjerna för gemenskapen förbjuder.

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

Vårt eget team modererar {{productName}}, på rumänska och engelska. Vi använder inga utomstående modereringsföretag. Vi skannar inte publicerade texter automatiskt. Några enkla kontroller görs innan något publiceras. Vi tillåter inte användarnamn och pseudonymer med svordomar, och inte heller namn som liknar vårt team eller en annan medlem. Vi tillåter inte osäkra länkar eller kod i någon text. Under sitt första dygn kan ett nytt konto bara lägga in några få länkar i en kommentar. Om en kommentar innehåller ord som kan såra frågar vi om du ändå vill skicka den, och du bestämmer. Vi begränsar också hur lång en text får vara och hur ofta du kan publicera något. Ingen automatisk kontroll tar bort en text som redan är publicerad. Vi agerar på anmälningar. När någon anmäler något, eller när vi öppnar ett ärende om det på något annat sätt, sparar vi en kopia av texten så som den var i det ögonblicket, så att en senare ändring inte döljer den. Bara de i teamet som får öppna ärendet kan se kopian. Om våra moderatorer inte kan läsa språket i en anmälan kan vi låta en maskin översätta den åt dem. Det är alltid en människa som beslutar. Vem som helst kan anmäla en berättelse, ett kapitel, en kommentar, en profil, ett rum, en tråd, ett inlägg, en bild eller ett meddelande, med eller utan konto. Vi tar först hand om allt som kan innebära en risk för ett barn.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'nb', $legal_text$Vilkår$legal_text$,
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

Aldersgrenser. Sett aldersgrensen For alle, Unge voksne eller Voksne på hver fortelling, ut fra den sterkeste delen. Symbolet «i» ved siden av hver aldersgrense sier hvem den er for, og det gjør også Retningslinjer for fellesskapet. Lesere som er yngre enn en aldersgrense, kan ikke finne eller åpne fortellingen, og skribenter som er yngre enn en aldersgrense, kan ikke publisere med den. Derfor kan bare medlemmer som er 18 år eller eldre, lese eller publisere fortellinger for Voksne. Appene våre viser, når de finnes, ingen verk med aldersgrensen Voksne. Medlemmer som er 18 år eller eldre, kan lese dem på nettstedet. Hvis vi mener at en aldersgrense er for lav, hever vi den og forteller deg hvorfor. Vi senker aldri en aldersgrense du har valgt. En aldersgrense tillater aldri noe som Retningslinjer for fellesskapet forbyr.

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

Vårt eget team modererer {{productName}}, på rumensk og engelsk. Vi bruker ingen eksterne modereringsselskaper. Vi skanner ikke publiserte tekster automatisk. Noen enkle kontroller blir gjort før noe legges ut. Vi godtar ikke brukernavn og pseudonymer med banneord, og heller ikke navn som ligner på teamet vårt eller på et annet medlem. Vi godtar ikke utrygge lenker eller kode i noen tekst. Det første døgnet kan en ny konto bare legge noen få lenker i en kommentar. Hvis en kommentar har ord som kan såre, spør vi om du fortsatt vil sende den, og du bestemmer. Vi begrenser også hvor lang en tekst kan være, og hvor ofte du kan legge ut noe. Ingen automatisk kontroll fjerner en tekst som allerede er publisert. Vi handler ut fra rapporter. Når noen rapporterer noe, eller når vi åpner en sak om det på en annen måte, lagrer vi en kopi av teksten slik den var i det øyeblikket, slik at en senere endring ikke skjuler den. Bare de i teamet som har lov til å åpne saken, kan se kopien. Hvis moderatorene våre ikke kan lese språket i en rapport, kan vi la en maskin oversette den for dem. Det er alltid et menneske som avgjør. Hvem som helst kan rapportere en fortelling, et kapittel, en kommentar, en profil, et rom, en tråd, et innlegg, et bilde eller en melding, med eller uten konto. Vi tar først det som kan sette et barn i fare.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'da', $legal_text$Vilkår$legal_text$,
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

Aldersgrænser. Sæt aldersgrænsen For alle, Unge voksne eller Voksne på hver fortælling ud fra dens stærkeste del. Et »i« ved siden af hver aldersgrænse siger, hvem den er til, og det gør Retningslinjer for fællesskabet også. Læsere, der er yngre end en aldersgrænse, kan ikke finde eller åbne fortællingen, og skribenter, der er yngre end en aldersgrænse, kan ikke publicere med den. Så kun medlemmer på 18 år og derover kan læse eller publicere fortællinger med aldersgrænsen Voksne. Vores apps viser, når de findes, ingen værker med aldersgrænsen Voksne. Medlemmer på 18 år og derover kan læse dem på webstedet. Hvis vi mener, at en aldersgrænse er for lav, hæver vi den og fortæller dig hvorfor. Vi sænker aldrig en aldersgrænse, du har valgt. En aldersgrænse tillader aldrig noget, som Retningslinjer for fællesskabet forbyder.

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

Vores eget team modererer {{productName}} på rumænsk og engelsk. Vi bruger ikke eksterne modereringsfirmaer. Vi scanner ikke publicerede tekster automatisk. Nogle få enkle kontroller bliver lavet, før noget bliver lagt op. Vi afviser brugernavne og pseudonymer med bandeord og navne, der ligner vores team eller et andet medlem. Vi afviser usikre links og kode i enhver tekst. Det første døgn kan en ny konto kun sætte nogle få links ind i en kommentar. Hvis en kommentar har ord, der kan såre, spørger vi, om du stadig vil sende den, og du bestemmer. Vi begrænser også, hvor lang en tekst kan være, og hvor ofte du kan lægge noget op. Ingen automatisk kontrol fjerner en tekst, der allerede er publiceret. Vi handler på rapporter. Når nogen rapporterer noget, eller når vi åbner en sag om det på en anden måde, gemmer vi en kopi af teksten, som den var i det øjeblik, så en senere ændring ikke skjuler den. Kun de medarbejdere, der må åbne sagen, kan se kopien. Hvis vores moderatorer ikke kan læse sproget i en rapport, må vi lade en maskine oversætte den for dem. Det er altid et menneske, der træffer afgørelsen. Alle kan rapportere en fortælling, et kapitel, en kommentar, en profil, et rum, en tråd, et indlæg, et billede eller en besked, med eller uden en konto. Vi behandler først alt, der kan bringe et barn i fare.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'de', $legal_text$Nutzungsbedingungen$legal_text$,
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

Altersfreigaben. Gib jeder Geschichte die Freigabe „Für alle“, „Junge Erwachsene“ oder „Erwachsene“, nach ihrer stärksten Stelle. Das „i“ neben jeder Freigabe sagt, für wen sie ist, und die Community-Richtlinien sagen es auch. Wer zum Lesen zu jung für eine Freigabe ist, kann die Geschichte weder finden noch öffnen, und wer zum Schreiben zu jung dafür ist, kann nicht mit ihr veröffentlichen. Deshalb können nur Mitglieder ab 18 Geschichten mit der Freigabe Erwachsene lesen oder veröffentlichen. Unsere Apps zeigen, sobald es sie gibt, keine Werke mit der Freigabe Erwachsene. Mitglieder ab 18 können sie auf der Website lesen. Wenn wir eine Freigabe für zu niedrig halten, setzen wir sie herauf und sagen dir, warum. Wir setzen nie eine Freigabe herab, die du gewählt hast. Eine Freigabe erlaubt nie etwas, das die Community-Richtlinien verbieten.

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

Unser eigenes Team moderiert {{productName}}, auf Rumänisch und Englisch. Wir nutzen keine externen Moderationsfirmen. Wir durchsuchen veröffentlichte Texte nicht automatisch. Bevor etwas gepostet wird, laufen ein paar einfache Prüfungen. Wir lehnen Benutzernamen und Pseudonyme mit Schimpfwörtern ab, ebenso Namen, die unserem Team oder einem anderen Mitglied ähneln. Wir lehnen unsichere Links und Code in jedem Text ab. Am ersten Tag kann ein neues Konto nur wenige Links in einen Kommentar setzen. Wenn ein Kommentar Wörter enthält, die verletzen können, fragen wir, ob du ihn trotzdem senden möchtest, und du entscheidest. Wir begrenzen auch, wie lang ein Text sein kann und wie oft du posten kannst. Keine automatische Prüfung entfernt einen Text, der schon veröffentlicht ist. Wir handeln auf Meldungen hin. Wenn jemand etwas meldet oder wir auf anderem Weg einen Fall dazu eröffnen, speichern wir eine Kopie des Textes, wie er in diesem Moment war. So kann eine spätere Änderung ihn nicht verbergen. Nur Teammitglieder, die den Fall öffnen dürfen, können diese Kopie sehen. Wenn unser Moderationsteam die Sprache einer Meldung nicht lesen kann, darf eine Maschine sie für das Team übersetzen. Es entscheidet immer ein Mensch. Alle können eine Geschichte, ein Kapitel, einen Kommentar, ein Profil, einen Raum, einen Thread, einen Beitrag, ein Bild oder eine Nachricht melden, mit oder ohne Konto. Zuerst kümmern wir uns um alles, was ein Kind gefährden könnte.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'fr', $legal_text$Conditions d’utilisation$legal_text$,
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

Classification. Classe chaque histoire Tout public, Jeunes adultes ou Adultes, selon son passage le plus fort. Le « i » à côté de chaque classification dit à qui elle s’adresse, et les Règles de la communauté le disent aussi. Avant l’âge d’une classification, on ne peut ni trouver ni ouvrir l’histoire, et on ne peut pas publier avec cette classification. Seuls les membres de 18 ans et plus peuvent donc lire ou publier des histoires Adultes. Nos applis, quand elles existeront, ne montrent pas d’œuvres Adultes. Les membres de 18 ans et plus peuvent les lire sur le site. Si nous pensons qu’une classification est trop basse, nous la relevons et te disons pourquoi. Nous n’abaissons jamais une classification que tu as choisie. Une classification ne permet jamais ce que les Règles de la communauté interdisent.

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

C’est notre propre équipe qui modère {{productName}}, en roumain et en anglais. Nous ne faisons pas appel à des entreprises de modération extérieures. Nous n’analysons pas automatiquement les textes publiés. Quelques vérifications simples se font avant toute publication. Nous refusons les noms d’utilisateur et les noms de plume qui contiennent des gros mots, ainsi que les noms qui ressemblent à ceux de notre équipe ou d’un autre membre. Nous refusons les liens dangereux et le code dans tous les textes. Le premier jour, un nouveau compte ne peut mettre que quelques liens dans un commentaire. Si un commentaire contient des mots qui peuvent blesser, nous te demandons si tu veux quand même l’envoyer, et c’est toi qui décides. Nous limitons aussi la longueur des textes et le nombre de fois où tu peux poster. Aucune vérification automatique ne retire un texte déjà publié. Nous agissons sur signalement. Quand quelqu’un signale quelque chose, ou quand nous ouvrons un dossier à ce sujet d’une autre façon, nous enregistrons une copie du texte tel qu’il était à ce moment-là, pour qu’une modification faite plus tard ne le cache pas. Seules les personnes de notre équipe qui ont le droit d’ouvrir le dossier peuvent voir cette copie. Si notre équipe de modération ne sait pas lire la langue d’un signalement, une machine peut le traduire pour elle. C’est toujours une personne qui décide. Tout le monde peut signaler une histoire, un chapitre, un commentaire, un profil, un espace, une discussion, un message du forum, une image ou un message privé, avec ou sans compte. Nous traitons en premier tout ce qui peut mettre un enfant en danger.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'es', $legal_text$Condiciones de uso$legal_text$,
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

Clasificaciones. Clasifica cada historia como Todo público, Jóvenes adultos o Adultos, según su parte más fuerte. La “i” junto a cada clasificación dice para quién es, y también lo dicen las Normas de la comunidad. Los lectores que no llegan a la edad de una clasificación no pueden encontrar ni abrir la historia, y quienes escriben y no llegan a esa edad no pueden publicar con ella. Así que solo los miembros de 18 años o más pueden leer o publicar historias para Adultos. Nuestras aplicaciones, cuando existan, no muestran obras para Adultos. Los miembros de 18 años o más pueden leerlas en el sitio web. Si creemos que una clasificación es demasiado baja, la subimos y te decimos por qué. Nunca bajamos una clasificación que elegiste. Una clasificación nunca permite algo que prohíben las Normas de la comunidad.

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

Nuestro propio equipo modera {{productName}}, en rumano y en inglés. No usamos empresas de moderación externas. No analizamos de forma automática los textos publicados. Antes de que algo se publique, se hacen unas pocas comprobaciones sencillas. Rechazamos los nombres de usuario y seudónimos con groserías, y los nombres que se parecen a los de nuestro equipo o a los de otro miembro. Rechazamos los enlaces no seguros y el código en cualquier texto. Durante el primer día, una cuenta nueva solo puede poner unos pocos enlaces en un comentario. Si un comentario tiene palabras que pueden hacer daño, te preguntamos si aun así quieres enviarlo, y tú decides. También limitamos lo largo que puede ser un texto y la frecuencia con la que puedes publicar. Ninguna comprobación automática retira un texto ya publicado. Actuamos a partir de las denuncias. Cuando alguien denuncia algo, o cuando abrimos un caso sobre ello de otra manera, guardamos una copia del texto tal como estaba en ese momento, para que un cambio posterior no lo oculte. Solo las personas del equipo que pueden abrir el caso pueden ver esa copia. Si nuestro equipo de moderación no puede leer el idioma de una denuncia, una máquina puede traducírsela. Siempre decide una persona. Cualquiera puede denunciar una historia, un capítulo, un comentario, un perfil, un espacio, un hilo, un mensaje del foro, una imagen o un mensaje privado, con o sin cuenta. Primero atendemos todo lo que pueda poner en riesgo a un menor.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'it', $legal_text$Condizioni d’uso$legal_text$,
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

Classificazioni. Classifica ogni storia Per tutti, Giovani adulti o Adulti, in base alla sua parte più forte. La “i” accanto a ogni classificazione dice per chi è, e lo dicono anche le Regole della community. I lettori sotto l’età di una classificazione non possono trovare o aprire la storia, e chi scrive non può pubblicare con una classificazione superiore alla propria età. Quindi solo i membri dai 18 anni in su possono leggere o pubblicare storie Adulti. Le nostre app, quando esisteranno, non mostrano opere Adulti. I membri dai 18 anni in su possono leggerle sul sito. Se pensiamo che una classificazione sia troppo bassa, la alziamo e ti diciamo perché. Non abbassiamo mai una classificazione che hai scelto tu. Una classificazione non permette mai qualcosa che le Regole della community vietano.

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

A moderare {{productName}} è il nostro team, in rumeno e in inglese. Non usiamo società di moderazione esterne. Non analizziamo in modo automatico i testi pubblicati. Prima che qualcosa venga pubblicato, facciamo alcuni semplici controlli. Rifiutiamo i nomi utente e gli pseudonimi con parolacce, e i nomi che somigliano a quelli del nostro team o di un altro membro. Rifiutiamo i link non sicuri e il codice in qualsiasi testo. Il primo giorno, un nuovo account può mettere solo pochi link in un commento. Se un commento contiene parole che possono ferire, ti chiediamo se vuoi inviarlo lo stesso, e decidi tu. Limitiamo anche la lunghezza dei testi e quanto spesso puoi pubblicare. Nessun controllo automatico rimuove un testo già pubblicato. Interveniamo in base alle segnalazioni. Quando qualcuno segnala qualcosa, o quando apriamo un caso al riguardo in un altro modo, salviamo una copia del testo com’era in quel momento, così una modifica successiva non lo nasconde. Solo chi nel team può aprire il caso può vedere quella copia. Se i nostri moderatori non sanno leggere la lingua di una segnalazione, una macchina può tradurla per loro. Decide sempre una persona. Chiunque può segnalare una storia, un capitolo, un commento, un profilo, uno spazio, una discussione, un post, un’immagine o un messaggio, con o senza un account. Ci occupiamo per prima cosa di tutto quello che può mettere in pericolo un minore.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.4', 'pt', $legal_text$Termos de uso$legal_text$,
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

Classificações. Classifique cada história como Para todos, Jovens adultos ou Adultos, pela parte mais forte dela. O “i” ao lado de cada classificação diz para quem ela é, e as Regras da comunidade também. Leitores mais novos que uma classificação não podem encontrar nem abrir a história, e escritores mais novos que uma classificação não podem publicar com ela. Assim, só membros com 18 anos ou mais podem ler ou publicar histórias para Adultos. Nossos aplicativos, quando existirem, não mostram obras para Adultos. Membros com 18 anos ou mais podem lê-las no site. Se acharmos que uma classificação é baixa demais, nós a subimos e dizemos por quê. Nunca baixamos uma classificação que você escolheu. Uma classificação nunca permite algo que as Regras da comunidade proíbem.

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

Nossa própria equipe modera o {{productName}}, em romeno e em inglês. Não usamos empresas de moderação externas. Não analisamos automaticamente os textos publicados. Algumas verificações simples são feitas antes que algo seja postado. Recusamos nomes de usuário e pseudônimos com palavrões, e nomes parecidos com os da nossa equipe ou de outro membro. Recusamos links não seguros e código em qualquer texto. No primeiro dia, uma conta nova só pode colocar alguns poucos links em um comentário. Se um comentário tem palavras que podem machucar, perguntamos se você quer enviar mesmo assim, e você decide. Também limitamos o tamanho dos textos e a frequência com que você pode postar. Nenhuma verificação automática remove um texto já publicado. Agimos a partir de denúncias. Quando alguém denuncia algo, ou quando abrimos um caso sobre isso de outra forma, salvamos uma cópia do texto como ele estava naquele momento, para que uma alteração feita depois não o esconda. Só as pessoas da equipe que podem abrir o caso podem ver essa cópia. Se nossa equipe de moderação não souber ler o idioma de uma denúncia, uma máquina pode traduzi-la para a equipe. Quem decide é sempre uma pessoa. Qualquer pessoa pode denunciar uma história, um capítulo, um comentário, um perfil, um espaço, um tópico, um post, uma imagem ou uma mensagem, com ou sem conta. Tratamos primeiro de tudo o que possa pôr uma criança ou adolescente em risco.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'terms';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'en', $legal_text$Community guidelines$legal_text$,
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

Old classics. There is one exception, and only our team can use it. Some old books in our library contain scenes that these guidelines don’t allow in new writing. We keep these books, because they are part of the history of literature. They are always rated Adult, nobody under 18 may open them, and some of them stay closed in some countries because of the law there. The exception is only for the old book itself. It never covers a new story, fan fiction, a comment or a picture.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'ro', $legal_text$Regulile comunității$legal_text$,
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

Clasicii vechi. Există o singură excepție și doar echipa noastră o poate folosi. Unele cărți vechi din biblioteca noastră conțin scene pe care aceste reguli nu le permit în texte noi. Păstrăm aceste cărți, pentru că fac parte din istoria literaturii. Sunt mereu clasificate Adulți, nimeni sub 18 ani nu are voie să le deschidă, iar unele rămân închise în unele țări, din cauza legii de acolo. Excepția e doar pentru cartea veche. Nu acoperă niciodată o poveste nouă, un fan fiction, un comentariu sau o imagine.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'sv', $legal_text$Riktlinjer för gemenskapen$legal_text$,
  $legal_text$## I korthet

- Skriv fritt och var varsam om andra.
- En berättelse får visa allt som en bra berättelse behöver. Den får inte användas för att skada verkliga människor.
- Håll alla trygga, särskilt den som är under 18.
- Publicera dina egna verk, ange en ärlig åldersgräns och märk fan fiction, parodi och hjälp av AI.
- Anmäl det som är fel. En människa läser varje anmälan.

## Därför har vi regler

{{productName}} är en plats för att skriva, och mörka, märkliga och smärtsamma berättelser är också välkomna. Människor publicerar och säger vad de tänker bara när de känner sig trygga. Därför ger de här riktlinjerna dina berättelser stor frihet och ber dig att vara varsam om andra människor.

De gäller överallt: i berättelser, kapitel, kommentarer, forum, rum, profiler, användarnamn, bilder och privata meddelanden. De gäller på samma sätt för det du har gjort själv och det som är gjort med AI. De gäller också för teamets konton.

## 1. Berättelser är fria, människor är verkliga

**I korthet**

- Berättelser får utforska våld, grymhet, sorg, övergrepp och brott.
- En berättelse får inte sexualisera barn, lära ut hur man gör verklig skada eller rikta sig mot verkliga människor.

**Hela texten**

Karaktärer får hata, och berättare får göra fruktansvärda saker. En dikt får handla om förtvivlan utan att trösta. Allt det är välkommet här när du sätter en ärlig åldersgräns och märker innehållet.

Alla slags politiska idéer är också välkomna. Du får diskutera dem, kritisera dem eller visa dem i en berättelse, även genom karaktärer som tror på dem. Samma regel gäller för alla sidor. Du får inte använda en berättelse, en dikt eller ett inlägg för att sprida hat eller driva människor mot det.

Vi ställer en fråga om mörkt innehåll. Finns det där för att berätta något, eller för att skada? Innehåll är inte tillåtet, oavsett åldersgräns, när det:

- sexualiserar någon under 18 år, på något sätt (avsnitt 3);
- ger verkliga, användbara instruktioner för allvarlig skada. Exempel är att tillverka vapen eller sprängämnen, metoder för självmord eller självskada eller hur man döljer övergrepp;
- hyllar eller värvar till terroristgrupper, våldsbejakande extremistgrupper eller verkliga attentat;
- främjar extremism för dess egen skull, från vilken sida som helst;
- uppmuntrar till hat, diskriminering eller våld mot människor för vilka de är, även hatbrott;
- angriper, hotar eller sexualiserar en verklig person eller sprider personens privata uppgifter;
- bara finns för att chockera eller förnedra, utan någon berättelse omkring.

## 2. Var snäll mot människor

**I korthet**

- Prata om texten, inte om skribenten.
- Inga trakasserier, hot eller hat.

**Hela texten**

Ärliga synpunkter hjälper skribenter att utvecklas. Säg vad som fungerade och vad som inte gjorde det, och var konkret. Gå inte till angrepp mot personen.

Det här är inte tillåtet:

- mobbning, trakasserier, förolämpningar eller att få andra att ge sig på någon;
- hot av alla slag, även ”skämt” som låter som hot;
- hat, alltså att angripa eller förnedra människor på grund av hudfärg eller etniskt ursprung, nationalitet, religion, funktionsnedsättning, kön, könsidentitet, sexuell läggning, ålder eller någon liknande egenskap;
- att följa efter någon på {{productName}} när personen har blockerat dig, eller använda ett annat konto för att nå personen;
- användarnamn, pseudonymer eller profilbilder som är hatiska eller sexuella eller som utger sig för att vara vårt team eller {{productName}}.

## 3. Håll människor trygga

**I korthet**

- Inget sexuellt innehåll med någon under 18 år, verklig eller påhittad.
- Ingen grooming. Vuxna skickar aldrig meddelanden till någon under 16 år.
- Ingens privata uppgifter utan personens tillåtelse.

**Hela texten**

{{productName}} har både unga och vuxna läsare och skribenter. Ungas trygghet går först. Vi tillåter aldrig det som står här nedanför, och vi anmäler det till myndigheterna när lagen säger det:

- Sexuellt innehåll med någon under 18 år, verklig eller påhittad, i ord eller bild. Berättelser får handla om övergrepp och tvång och vad det gör med människor. Karaktärer som är 16 eller 17 år får ha känslor för varandra, vara tillsammans och kyssas. Berättelsen får säga att något har hänt mellan dem. Men ingen berättelse får skildra en sexuell handling med någon under 18 år, inte ens på ett milt sätt. Ingen berättelse får framställa någon under 18 år på ett erotiskt sätt. Det gäller också berättelser om övergrepp: berätta att det hände, men skildra inte handlingen. Ge en berättelse åldersgränsen Unga vuxna eller Vuxna om den handlar om övergrepp eller tvång, eller säger att något sexuellt har hänt. Lägg också till en innehållsvarning.
- Grooming: en vuxen som försöker skapa en privat relation med någon under 18 år. Den vuxna ber till exempel om bilder, personliga uppgifter eller att något ska hållas hemligt, eller ber personen att byta till en annan app.
- Att sprida någons intima bilder, eller hota att göra det.
- Verkliga hot om att skada någon, eller planer på det.

Gamla klassiker. Det finns ett enda undantag, och bara vårt team kan använda det. Några gamla böcker i vårt bibliotek innehåller scener som de här riktlinjerna inte tillåter i nya texter. Vi behåller böckerna, eftersom de är en del av litteraturhistorien. De har alltid åldersgränsen Vuxna, ingen under 18 år får öppna dem, och några av dem är stängda i vissa länder på grund av lagen där. Undantaget gäller bara själva den gamla boken. Det gäller aldrig en ny berättelse, fan fiction, en kommentar eller en bild.

Bilder. Du får ladda upp alla bilder som inte visar någon verklig person och som aldrig visar nakenhet eller något sexuellt. Det gäller också för berättelser med åldersgränsen Vuxna, och för teckningar.

Privata uppgifter. Sprid inte någons adress, telefonnummer, e-postadress, skola, riktiga namn eller foton utan personens tillåtelse. Om du är under 18 år, skriv inte ut dina egna i profilen eller i offentliga inlägg.

Meddelanden. Vuxna kan aldrig skicka meddelanden till någon under 16 år. Om du är 16 eller 17 år är meddelanden från vuxna avstängda om du inte slår på dem. Ingen på {{productName}} kan se hur gammal du är.

Rum. Rum som någon under 16 år har skapat är bara för den som är under 16. Rum som någon har skapat som är 16 år eller äldre är bara för den som är 16 år eller äldre. Till klassrum behövs en inbjudan, och där är läraren och eleverna tillsammans.

Självskada och självmord. Berättelser får utforska det med omsorg och rätt åldersgräns. Inget får uppmuntra till det eller visa hur man gör. Om någon berättar för dig att de är i fara, anmäl det så hjälper vi till. Om det är bråttom, ring det lokala nödnumret (112 i hela EU).

Bedrägerier och olagliga varor. Försök inte lura av människor pengar, lösenord eller personliga uppgifter. Sälj inte och gör inte reklam för något olagligt, till exempel droger eller vapen.

## 4. Dina egna verk, ärligt märkta

**I korthet**

- Kopiera inte andras texter.
- Fan fiction, parodi och berättelser om verkliga personer har egna regler.
- Sätt åldersgränsen efter den starkaste delen. En åldersgräns gör aldrig förbjudet innehåll tillåtet.

**Hela texten**

Publicera dina egna verk. Kopiera inte andras texter eller bilder och ge dig inte ut för att ha gjort dem. Korta citat går bra om du anger författaren och källan. Om en berättelse kopierar ett utgivet verk kan läsare anmäla den som ”Kopierat från ett utgivet verk”. Om vi bekräftar det lägger vi till en notering eller tar bort berättelsen.

Fan fiction och parodi är välkomna när texten är din egen, inte säljs och inte kopierar långa stycken ur originalet. Märk dem och låtsas inte att de är officiella.

Påhittade berättelser om verkliga offentliga personer är tillåtna när det tydligt står att de är påhittade. De får aldrig vara sexuella, sprida privata uppgifter eller rikta sig mot privatpersoner.

AI. Ange om AI har hjälpt till: ”Ingen AI”, ”AI för idéer eller disposition” eller ”Delvis skriven av AI”.

Åldersgränser. Sätt varje berättelses åldersgräns efter den starkaste delen. Om du är osäker, välj den högre. Om en åldersgräns är för låg kan vi höja den, och då berättar vi varför. Vi sänker aldrig din.

- **För alla.** Vem får läsa: alla som är gamla nog att gå med, och det passar i skolan. Får innehålla: lindrigt våld och fara, några svordomar, romantik utan sexuella detaljer, sorgliga eller läskiga teman.
- **Unga vuxna.** Vem får läsa och publicera: den som är 16 år eller äldre. Får innehålla: grova svordomar, mer intensivt våld, sex som nämns men inte skildras, droger och alkohol. Får också innehålla självskada som skildras med omsorg, med en innehållsvarning där det behövs.
- **Vuxna.** Vem får läsa och publicera: den som är 18 år eller äldre. Får innehålla: detaljerat sex mellan vuxna, grovt våld, genren Erotik (som alltid ger åldersgränsen Vuxna).
- **Aldrig, oavsett åldersgräns:** sexuellt innehåll med någon under 18 år, verkliga instruktioner för att skada, hat eller trakasserier mot verkliga människor, bilder med nakenhet eller sexuellt innehåll.

## 5. Spela rättvist

Fuska inte och skaffa inte falsk popularitet. Vi tillåter inte:

- botar eller extra konton;
- att byta läsningar, gilla-markeringar eller följare med varandra;
- att köpa eller sälja läsningar, följare eller konton;
- spam, kedjemeddelanden eller att följa massor av konton på en gång;
- att publicera samma berättelse många gånger;
- taggar som inte passar berättelsen;
- berättelser eller inlägg som bara finns för att skicka människor till en annan webbplats.

## 6. Om du ser något som är fel

**I korthet**

- Använd Anmäl. En människa läser varje anmälan.
- Blockera vem du vill, när du vill.

**Hela texten**

Varje berättelse, kapitel, kommentar, profil, rum, tråd, inlägg, bild och meddelande har knappen Anmäl. Har du inget konto? Använd det öppna anmälningsformuläret. Det tar emot alla slags anmälningar, även om upphovsrätt och ett barns säkerhet. Vi bekräftar att vi har fått din anmälan och berättar vad vi har beslutat.

Du kan blockera vem som helst från personens profil eller en konversation. Personen kan inte skicka meddelanden till dig, nämna dig eller följa dig. Vi berättar det inte för personen.

Vi berättar aldrig för den du anmäler vem som gjorde anmälan. Du kan anmäla något som gäller ett barns säkerhet utan att uppge ditt namn.

Om du tror att någon har brutit mot reglerna, anmäl det. Häng inte ut personen, skamma inte och få inte andra att ge sig på personen. Anmäl ärligt. Att anmäla samma person om och om igen utan skäl bryter också mot reglerna, och då kan vi pausa dina anmälningar ett tag.

## 7. Om du bryter mot reglerna

**I korthet**

- Om du bryter mot reglerna kan vi stänga kontot direkt, utan varning.
- Om du bryter mot lagen eller säkerhetsreglerna gör vi det alltid.
- För allt annat varnar vi oftast först. Efter tre anmärkningar stängs kontot vid nästa regelbrott.
- Vi berättar alltid varför, och du kan överklaga.

**Hela texten**

Stängs direkt. Det här gör att kontot stängs direkt, utan varning:

- sexuellt innehåll med ett barn, eller grooming;
- terrorisminnehåll;
- verkliga hot;
- att sprida intima bilder;
- ett falskt födelsedatum;
- att dölja var du är när du går med, till exempel med en VPN;
- att kringgå en ålderskontroll, en förälders eller vårdnadshavares samtycke eller en spärr;
- att använda någon annans konto eller identitet;
- att köpa eller sälja konton.

Om vi måste kontrollera något först, till exempel en översättning, stänger vi av kontot tillfälligt tills vi har kontrollerat det.

Vi kan informera polisen.

Varningar först. För resten av riktlinjerna försöker vi först förstå vad som har hänt. Vi tittar på hur allvarligt det är, om det har hänt förut, vilken skada det gjorde och om det verkar vara med avsikt. Om innehållet är okej gör vi ingenting.

Om det bryter mot reglerna kan vi lägga till en märkning eller en notering, höja åldersgränsen eller begränsa vem som ser det. Vi kan också ta bort det, eller just den del som bryter mot reglerna. Varje regelbrott ger också en anmärkning, och den ligger kvar på kontot i 12 månader:

1. Första anmärkningen: en varning, och vi förklarar vad du ska ändra.
1. Andra anmärkningen: en varning och en begränsning i 7 dagar, till exempel inga kommentarer eller meddelanden.
1. Tredje anmärkningen: en varning, och kontot är tillfälligt avstängt i 30 dagar. Du kan fortfarande logga in, läsa, överklaga och ladda ner dina uppgifter, men inte skriva inlägg, kommentarer eller meddelanden.
1. Efter tre anmärkningar stängs kontot vid nästa regelbrott. Du får inte öppna ett nytt så länge spärren gäller. Avsnitt 15 i villkoren säger hur länge.

Vid ett allvarligt regelbrott kan vi hoppa över steg.

Vi berättar alltid vad vi har gjort, varför och om ett automatiskt verktyg var inblandat. Du kan be oss att titta igen inom sex månader. När det är möjligt beslutar en annan moderator. Alla detaljer finns i avsnitt 8 och 9 i villkoren.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'nb', $legal_text$Retningslinjer for fellesskapet$legal_text$,
  $legal_text$## Kort sagt

- Skriv fritt, og behandle folk med omtanke.
- En fortelling kan vise alt en god fortelling trenger. Den kan ikke brukes til å skade virkelige mennesker.
- Hold alle trygge, særlig dem som er under 18 år.
- Legg ut dine egne verk, sett ærlige aldersgrenser, og merk fanfiksjon, parodi og hjelp fra KI.
- Rapporter det som er galt. Et menneske leser hver rapport.

## Hvorfor vi har regler

{{productName}} er et sted å skrive, og mørke, merkelige og vonde fortellinger er også velkomne. Folk legger bare ut tekster og sier det de mener, når de føler seg trygge. Derfor gir disse retningslinjene fortellingene dine stor frihet og ber deg behandle andre med omtanke.

De gjelder overalt: i fortellinger, kapitler, kommentarer, forum, rom, profiler, brukernavn, bilder og private meldinger. De gjelder på samme måte for det du har laget selv, og det som er laget med KI. De gjelder også for kontoene til teamet vårt.

## 1. Fiksjon er fri, mennesker er virkelige

**Kort sagt**

- Fortellinger kan utforske vold, grusomhet, sorg, overgrep og kriminalitet.
- En fortelling kan ikke seksualisere barn, lære bort hvordan man gjør virkelig skade, eller gå etter virkelige mennesker.

**Hele teksten**

Karakterer kan hate, og fortellere kan gjøre forferdelige ting. Et dikt kan handle om fortvilelse uten å gi noen trøst. Alt dette er velkomment her når du setter en ærlig aldersgrense og merker det ærlig.

Politiske ideer av alle slag er også velkomne. Du kan diskutere dem, kritisere dem eller vise dem i en fortelling, også gjennom karakterer som tror på dem. Den samme regelen gjelder for alle sider. Du kan ikke bruke en fortelling, et dikt eller et innlegg til å spre hat eller drive folk mot det.

Vi stiller ett spørsmål om mørkt innhold. Er det der for å fortelle noe, eller for å skade? Innhold er ikke tillatt, uansett aldersgrense, når det:

- seksualiserer noen under 18 år, på noen måte (punkt 3);
- gir virkelige, brukbare instruksjoner for å gjøre alvorlig skade. Eksempler er å lage våpen eller sprengstoff, metoder for selvmord eller selvskading eller å skjule overgrep;
- hyller eller rekrutterer til terrorgrupper, voldelige ekstremistiske grupper eller virkelige angrep;
- fremmer ekstremisme for dens egen skyld, fra hvilken som helst side;
- oppfordrer til hat, diskriminering eller vold mot folk på grunn av den de er, hatkriminalitet inkludert;
- angriper, truer eller seksualiserer en virkelig person, eller deler private opplysninger om dem;
- bare finnes for å sjokkere eller fornedre, uten noen fortelling rundt.

## 2. Vær snill mot folk

**Kort sagt**

- Snakk om teksten, ikke om skribenten.
- Ingen trakassering, trusler eller hat.

**Hele teksten**

Ærlige tilbakemeldinger hjelper skribenter med å utvikle seg. Si hva som fungerte, og hva som ikke gjorde det, og vær konkret. Ikke angrip personen.

Ikke tillatt:

- mobbing, trakassering, fornærmelser eller å få andre til å gå løs på noen;
- trusler av alle slag, også «vitser» som høres ut som trusler;
- hat, det vil si å angripe eller nedverdige folk på grunn av hudfarge eller etnisk opprinnelse, nasjonalitet, religion, funksjonsnedsettelse, kjønn, kjønnsidentitet, seksuell orientering, alder eller andre lignende egenskaper;
- å følge etter noen rundt på {{productName}} etter at de har blokkert deg, eller å bruke en annen konto for å nå dem;
- brukernavn, pseudonymer eller profilbilder som er hatefulle eller seksuelle, eller som gir seg ut for å være teamet vårt eller {{productName}}.

## 3. Hold folk trygge

**Kort sagt**

- Ikke noe seksuelt innhold som involverer noen under 18 år, virkelige eller oppdiktede.
- Ingen grooming. Voksne sender aldri meldinger til noen under 16 år.
- Ingen private opplysninger om noen uten at de har gitt lov.

**Hele teksten**

{{productName}} har både unge og voksne lesere og skribenter. Å holde unge trygge kommer først. Vi tillater aldri det som står nedenfor, og vi melder det til myndighetene der loven sier det:

- Seksuelt innhold som involverer noen under 18 år, virkelige eller oppdiktede, i ord eller bilder. Fortellinger kan handle om overgrep og tvang og hva det gjør med mennesker. Karakterer som er 16 eller 17 år, kan være kjærester, ha følelser og kysse. Fortellingen kan si at noe har skjedd mellom dem. Men ingen fortelling får skildre en seksuell handling som involverer noen under 18 år, ikke engang på en mild måte. Ingen fortelling får framstille noen under 18 år på en erotisk måte. Dette gjelder også fortellinger om overgrep: Si at det skjedde, men ikke skildre handlingen. Sett aldersgrensen Unge voksne eller Voksne på en fortelling hvis den handler om overgrep eller tvang, eller sier at noe seksuelt har skjedd. Legg også til en innholdsmerknad.
- Grooming: at en voksen prøver å bygge opp et privat forhold til noen under 18 år. For eksempel ber den voksne om bilder, personlige opplysninger eller hemmelighold, eller ber dem om å gå over til en annen app.
- Å dele eller true med å dele intime bilder av noen.
- Reelle trusler om å skade noen, eller planer om det.

Gamle klassikere. Det finnes ett eneste unntak, og bare teamet vårt kan bruke det. Noen gamle bøker i biblioteket vårt inneholder scener som disse retningslinjene ikke tillater i nye tekster. Vi beholder disse bøkene fordi de er en del av litteraturhistorien. De har alltid aldersgrensen Voksne, ingen under 18 år har lov til å åpne dem, og noen av dem er stengt i enkelte land på grunn av loven der. Unntaket gjelder bare selve den gamle boken. Det gjelder aldri en ny fortelling, fanfiksjon, en kommentar eller et bilde.

Bilder. Du kan laste opp alle bilder som ikke viser en virkelig person, og som aldri viser nakenhet eller noe seksuelt. Dette gjelder også fortellinger for Voksne og tegninger.

Private opplysninger. Ikke del adressen, telefonnummeret, e-postadressen, skolen, det ekte navnet eller bilder av noen uten at de har gitt lov. Hvis du er under 18 år, bør du holde dine egne unna profilen din og offentlige innlegg.

Meldinger. Voksne kan aldri sende meldinger til noen under 16 år. Hvis du er 16 eller 17 år, er meldinger fra voksne av hvis du ikke slår dem på. Ingen på {{productName}} kan se hvor gammel du er.

Rom. Rom som er laget av noen under 16 år, er bare for dem som er under 16 år. Rom som er laget av noen som er 16 år eller eldre, er bare for dem som er 16 år eller eldre. Klasserom er bare for inviterte, med læreren og elevene sammen.

Selvskading og selvmord. Fortellinger kan utforske dette med omtanke og riktig aldersgrense. Ingenting får oppfordre til det eller vise hvordan man gjør det. Hvis noen forteller deg at de er i fare, kan du rapportere det, så hjelper vi til. Hvis det haster: Ring nødnummeret der du er. I Norge er det 113 for ambulanse, 112 for politi og 110 for brann.

Svindel og ulovlige varer. Ikke prøv å få penger, passord eller personlige opplysninger fra folk. Ikke selg eller reklamer for noe ulovlig, for eksempel narkotika eller våpen.

## 4. Dine egne verk, ærlig merket

**Kort sagt**

- Ikke kopier det andre har skrevet.
- Fanfiksjon, parodi og fiksjon om virkelige personer har egne regler.
- Sett aldersgrensen ut fra den sterkeste delen. En aldersgrense gjør aldri forbudt innhold tillatt.

**Hele teksten**

Legg ut dine egne verk. Ikke kopier tekster eller bilder som andre har laget, og gi dem ut for å være dine. Korte sitater er greit hvis du oppgir forfatteren og kilden. Hvis en fortelling kopierer et utgitt verk, kan leserne rapportere den som «Kopiert fra et utgitt verk». Hvis vi bekrefter det, legger vi til en merknad eller fjerner fortellingen.

Fanfiksjon og parodi er velkomne når de er din egen tekst, ikke blir solgt og ikke kopierer lange utdrag av originalen. Merk dem, og ikke lat som om de er offisielle.

Fiksjon om virkelige offentlige personer er tillatt når den er tydelig merket som fiksjon. Den får aldri være seksuell, dele private opplysninger eller gå etter privatpersoner.

KI. Si om KI har hjulpet til: «Ingen KI», «KI til idémyldring eller disposisjon» eller «Delvis skrevet av KI».

Aldersgrenser. Sett aldersgrensen på hver fortelling ut fra den sterkeste delen. Hvis du er usikker, velger du den høyeste. Hvis en aldersgrense er for lav, kan vi heve den, og vi forteller deg hvorfor. Vi senker aldri din.

- **For alle.** Hvem som kan lese: alle som er gamle nok til å bli med, og fin å bruke i klassen. Kan inneholde: mild vold og fare, noe banning, romantikk uten seksuelle detaljer, triste eller skumle temaer.
- **Unge voksne.** Hvem som kan lese og publisere: de som er 16 år eller eldre. Kan inneholde: grov banning, mer intens vold, sex som nevnes, men ikke skildres, narkotika og alkohol. Kan også inneholde selvskading som er behandlet med omtanke, med en innholdsmerknad der det trengs.
- **Voksne.** Hvem som kan lese og publisere: de som er 18 år eller eldre. Kan inneholde: detaljert sex mellom voksne, grafisk vold, sjangeren Erotikk (som alltid gir aldersgrensen Voksne).
- **Aldri, uansett aldersgrense:** seksuelt innhold som involverer noen under 18 år, virkelige instruksjoner for å gjøre skade, hat mot eller trakassering av virkelige mennesker, bilder som viser nakenhet eller noe seksuelt.

## 5. Spill ærlig

Ikke lat som om du er populær, og ikke juks. Vi tillater ikke:

- roboter eller ekstra kontoer;
- å bytte lesninger, likerklikk eller følgere;
- å kjøpe eller selge lesninger, følgere eller kontoer;
- spam, kjedemeldinger eller å følge mange kontoer på én gang;
- å legge ut den samme fortellingen mange ganger;
- emneord som ikke passer til en fortelling;
- fortellinger eller innlegg som bare er laget for å sende folk til et annet nettsted.

## 6. Hvis du ser noe som er galt

**Kort sagt**

- Bruk Rapporter. Et menneske leser hver rapport.
- Blokker hvem som helst, når som helst.

**Hele teksten**

Alle fortellinger, kapitler, kommentarer, profiler, rom, tråder, innlegg, bilder og meldinger har en Rapporter-knapp. Har du ikke konto? Bruk det åpne rapportskjemaet. Det tar imot alle slags rapporter, også om opphavsrett og om sikkerheten til et barn. Vi bekrefter at vi har fått rapporten din, og forteller deg hva vi har bestemt.

Du kan blokkere hvem som helst fra profilen deres eller en samtale. De kan ikke sende deg meldinger, nevne deg eller følge deg. Vi forteller dem det ikke.

Vi forteller aldri den du rapporterer, hvem som rapporterte. Du kan rapportere noe om sikkerheten til et barn uten å oppgi navnet ditt.

Hvis du tror at noen har brutt reglene, kan du rapportere det. Ikke heng dem ut med navn, gjør dem til skamme eller få andre til å gå løs på dem. Rapporter ærlig. Å rapportere den samme personen gang på gang uten grunn er også et brudd på reglene, og vi kan sette rapporteringen din på pause en stund.

## 7. Hvis du bryter reglene

**Kort sagt**

- Regelbrudd kan føre til at en konto blir stengt med en gang, uten advarsel.
- Brudd på loven eller sikkerhetsreglene gjør det alltid.
- For alt annet gir vi vanligvis en advarsel først. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd.
- Vi forteller deg alltid hvorfor, og du kan klage.

**Hele teksten**

Stengt med en gang. Dette gjør at kontoen blir stengt med en gang, uten advarsel:

- seksuelt innhold som involverer et barn, eller grooming;
- terrorinnhold;
- reelle trusler;
- å dele intime bilder;
- en falsk fødselsdato;
- å skjule hvor du er når du blir med, for eksempel med en VPN;
- å omgå en alderskontroll, samtykket fra en forelder eller foresatt eller en utestengelse;
- å bruke kontoen eller identiteten til noen andre;
- å kjøpe eller selge kontoer.

Hvis vi må kontrollere noe først, for eksempel en oversettelse, stenger vi kontoen midlertidig til vi har kontrollert det.

Vi kan si fra til politiet.

Advarsler først. For resten av disse retningslinjene prøver vi først å forstå hva som har skjedd. Vi ser på hvor alvorlig det er, om det har skjedd før, hvilken skade det gjorde, og om det ser ut til å være med vilje. Hvis innholdet er greit, gjør vi ingenting.

Hvis det bryter reglene, kan vi legge til merking eller en merknad, heve aldersgrensen eller begrense hvem som ser det. Vi kan også fjerne det, eller akkurat den delen som bryter reglene. Hvert brudd er også en anmerkning, og en anmerkning blir stående på kontoen i 12 måneder:

1. Første anmerkning: en advarsel, og vi forklarer hva du må endre.
1. Andre anmerkning: en advarsel og en begrensning i 7 dager, for eksempel ingen kommentarer eller meldinger.
1. Tredje anmerkning: en advarsel, og kontoen er midlertidig stengt i 30 dager. Du kan fortsatt logge inn, lese, klage og laste ned opplysningene dine, men ikke skrive innlegg, kommentarer eller meldinger.
1. Etter tre anmerkninger blir kontoen stengt ved neste regelbrudd. Du har ikke lov til å åpne en ny så lenge utestengelsen varer. Punkt 15 i vilkårene sier hvor lenge det er.

Ved et alvorlig brudd kan vi hoppe over steg.

Vi forteller deg alltid hva vi gjorde, hvorfor, og om et automatisk verktøy var involvert. Du kan be oss se på saken igjen innen seks måneder. Når det er mulig, er det en annen moderator som avgjør. Punkt 8 og 9 i vilkårene har alle detaljene.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'da', $legal_text$Retningslinjer for fællesskabet$legal_text$,
  $legal_text$## Kort fortalt

- Skriv frit, og behandl mennesker med omtanke.
- En fortælling kan vise alt, hvad en god fortælling har brug for. Den må ikke bruges til at skade virkelige mennesker.
- Hold alle sikre, især alle under 18.
- Læg dit eget arbejde op, sæt en ærlig aldersgrænse på det, og mærk fanfiktion, parodi og hjælp fra AI.
- Rapportér det, der er forkert. Et menneske læser hver rapport.

## Derfor har vi regler

{{productName}} er et sted at skrive, og mørke, mærkelige og smertefulde fortællinger er også velkomne. Folk lægger kun noget op og siger, hvad de tænker, når de føler sig trygge. Derfor giver disse retningslinjer dine fortællinger stor frihed og beder dig om at behandle andre mennesker med omtanke.

De gælder overalt: fortællinger, kapitler, kommentarer, forummer, rum, profiler, brugernavne, billeder og private beskeder. De gælder på samme måde for det, du selv har lavet, og det, der er lavet med AI. De gælder også for medarbejderkonti.

## 1. Fiktion er fri, mennesker er virkelige

**Kort fortalt**

- Fortællinger må udforske vold, grusomhed, sorg, overgreb og forbrydelser.
- En fortælling må ikke seksualisere børn, lære folk at gøre virkelig skade eller rette sig mod virkelige mennesker.

**Hele teksten**

Karakterer kan hade, og fortællere kan gøre forfærdelige ting. Et digt kan handle om fortvivlelse og ikke give nogen trøst. Alt dette er velkomment her, når du giver det en ærlig aldersgrænse og mærkning.

Politiske idéer af enhver slags er også velkomne. Du må diskutere dem, kritisere dem eller vise dem i en fortælling, også gennem karakterer, der tror på dem. Den samme regel gælder for alle sider. Du må ikke bruge en fortælling, et digt eller et indlæg til at sprede had eller skubbe folk i retning af det.

Vi stiller ét spørgsmål til mørkt indhold. Er det der for at fortælle en historie eller for at skade? Indhold er ikke tilladt, uanset aldersgrænse, når det:

- seksualiserer nogen under 18 på nogen måde (afsnit 3);
- giver virkelige, brugbare anvisninger på alvorlig skade. Det er for eksempel at lave våben eller sprængstoffer, metoder til selvmord eller selvskade eller at skjule overgreb;
- hylder eller rekrutterer til terrorgrupper eller voldelige ekstremistiske grupper eller virkelige angreb;
- fremmer ekstremisme for dens egen skyld, uanset fra hvilken side;
- opfordrer til had, diskrimination eller vold mod mennesker for det, de er, også hadforbrydelser;
- angriber, truer eller seksualiserer en virkelig person eller deler personens private oplysninger;
- kun er der for at chokere eller nedværdige, uden en fortælling omkring det.

## 2. Vær god ved andre

**Kort fortalt**

- Tal om teksten, ikke om skribenten.
- Ingen chikane, trusler eller had.

**Hele teksten**

Ærlig feedback hjælper skribenter med at blive bedre. Sig, hvad der virkede, og hvad der ikke gjorde, og vær konkret. Angrib ikke personen.

Ikke tilladt:

- mobning, chikane, fornærmelser eller at få andre til at gå sammen mod nogen;
- trusler af enhver slags, også »vittigheder«, der lyder som trusler;
- had, det vil sige at angribe eller nedgøre mennesker på grund af hudfarve, etnisk oprindelse, nationalitet, religion, handicap, køn, kønsidentitet, seksuel orientering, alder eller et lignende træk;
- at følge efter nogen rundt på {{productName}}, efter at de har blokeret dig, eller at bruge en anden konto til at få fat i dem;
- brugernavne, pseudonymer eller avatarer, der er hadefulde eller seksuelle eller udgiver sig for at være vores medarbejdere eller {{productName}}.

## 3. Hold mennesker sikre

**Kort fortalt**

- Intet seksuelt indhold, der involverer nogen under 18, virkelig eller opdigtet.
- Ingen grooming. Voksne skriver aldrig til nogen under 16.
- Ingens private oplysninger uden deres tilladelse.

**Hele teksten**

{{productName}} har unge læsere og skribenter såvel som voksne. Unges sikkerhed kommer først. Vi tillader aldrig det, der står nedenfor, og vi anmelder det til myndighederne, hvor loven siger det:

- Seksuelt indhold, der involverer nogen under 18, virkelig eller opdigtet, i ord eller billeder. Fortællinger må fortælle om overgreb og tvang, og hvad det gør ved mennesker. Karakterer på 16 eller 17 år kan have forhold, følelser og kys. Fortællingen må sige, at der skete noget mellem dem. Men ingen fortælling må beskrive en seksuel handling, der involverer nogen under 18, heller ikke på en mild måde. Ingen fortælling må vise nogen under 18 på en erotisk måde. Det gælder også fortællinger om overgreb: Sig, at det skete, men beskriv ikke handlingen. Giv en fortælling aldersgrænsen Unge voksne eller Voksne, hvis den handler om overgreb eller tvang eller siger, at der skete noget seksuelt. Tilføj også en indholdsnote.
- Grooming: en voksen, der prøver at opbygge et privat forhold til nogen under 18. Den voksne beder for eksempel om billeder, personlige oplysninger eller hemmeligholdelse eller beder den anden om at gå over til en anden app.
- At dele eller true med at dele nogens intime billeder.
- Virkelige trusler om at skade nogen eller planer om det.

Gamle klassikere. Der er en enkelt undtagelse, og kun vores team kan bruge den. Nogle gamle bøger i vores bibliotek indeholder scener, som disse retningslinjer ikke tillader i nye tekster. Vi beholder bøgerne, fordi de er en del af litteraturhistorien. De har altid aldersgrænsen Voksne, ingen under 18 må åbne dem, og nogle af dem er lukket i nogle lande på grund af loven der. Undtagelsen gælder kun selve den gamle bog. Den gælder aldrig en ny fortælling, fanfiktion, en kommentar eller et billede.

Billeder. Du kan uploade ethvert billede, der ikke viser en virkelig person og aldrig viser nøgenhed eller noget seksuelt. Det gælder også fortællinger med aldersgrænsen Voksne og tegninger.

Private oplysninger. Del ikke nogens adresse, telefonnummer, e-mail, skole, rigtige navn eller fotos uden deres tilladelse. Hvis du er under 18, så hold dine egne væk fra din profil og dine offentlige indlæg.

Beskeder. Voksne kan aldrig skrive til nogen under 16. Hvis du er 16 eller 17, er beskeder fra voksne slået fra, medmindre du slår dem til. Ingen på {{productName}} kan se, hvor gammel du er.

Rum. Rum, der er oprettet af nogen under 16, er kun for personer under 16. Rum, der er oprettet af nogen på 16 år eller derover, er kun for personer på 16 år eller derover. Man kommer kun ind i et klasserum med en invitation, og der er læreren og eleverne sammen.

Selvskade og selvmord. Fortællinger må udforske det med omtanke og den rigtige aldersgrænse. Intet må opfordre til det eller vise, hvordan man gør. Hvis nogen fortæller dig, at de er i fare, så rapportér det, og vi hjælper. Hvis det haster, så ring til det lokale nødnummer (112 i hele EU).

Svindel og ulovlige varer. Prøv ikke at få penge, adgangskoder eller personlige oplysninger ud af folk. Sælg eller reklamér ikke for noget ulovligt, for eksempel stoffer eller våben.

## 4. Dit eget arbejde, ærligt mærket

**Kort fortalt**

- Kopiér ikke andres tekster.
- Fanfiktion, parodi og fiktion om virkelige personer har deres egne regler.
- Sæt aldersgrænsen ud fra den stærkeste del. En aldersgrænse gør aldrig forbudt indhold tilladt.

**Hele teksten**

Læg dit eget arbejde op. Kopiér ikke andres tekster eller billeder, og udgiv dem ikke for dine egne. Korte citater er i orden, hvis du nævner ophavsmanden og kilden. Hvis en fortælling kopierer et udgivet værk, kan læserne rapportere den som »Kopieret fra et udgivet værk«. Hvis vi bekræfter det, tilføjer vi en bemærkning eller fjerner fortællingen.

Fanfiktion og parodi er velkomne, når de er din egen tekst, ikke bliver solgt og ikke kopierer lange passager fra originalen. Mærk dem, og lad ikke, som om de er officielle.

Fiktion om virkelige offentlige personer er tilladt, når den er tydeligt mærket som fiktion. Den må aldrig være seksuel, dele private oplysninger eller rette sig mod privatpersoner.

AI. Sig, om AI har hjulpet: »Ingen AI«, »AI til idéer eller disposition« eller »Delvist skrevet af AI«.

Aldersgrænser. Sæt aldersgrænsen på hver fortælling ud fra dens stærkeste del. Hvis du er i tvivl, så vælg den højeste. Hvis en aldersgrænse er for lav, kan vi hæve den, og vi fortæller dig hvorfor. Vi sænker aldrig din.

- **For alle.** Hvem kan læse den: alle, der er gamle nok til at blive medlem, og den kan bruges i en klasse. Kan indeholde: mild vold og fare, nogle bandeord, romantik uden seksuelle detaljer, triste eller uhyggelige temaer.
- **Unge voksne.** Hvem kan læse og publicere den: 16 år og derover. Kan indeholde: grove bandeord, mere intens vold, sex, der bliver nævnt, men ikke beskrevet, stoffer og alkohol. Den kan også indeholde selvskade, der er behandlet med omtanke, med en indholdsnote, hvor der er brug for det.
- **Voksne.** Hvem kan læse og publicere den: 18 år og derover. Kan indeholde: udførligt beskrevet sex mellem voksne, grafisk vold, genren Erotik (som altid giver Voksne).
- **Aldrig, ved nogen aldersgrænse:** seksuelt indhold, der involverer nogen under 18, virkelige anvisninger på skade, had mod eller chikane af virkelige mennesker, billeder med nøgenhed eller seksuelt indhold.

## 5. Spil fair

Lad ikke, som om du er populær, og snyd ikke. Vi tillader ikke:

- bots eller ekstra konti;
- at bytte læsninger, likes eller følgere;
- at købe eller sælge læsninger, følgere eller konti;
- spam, kædebeskeder eller at følge folk i store mængder;
- at lægge den samme fortælling op mange gange;
- emneord, der ikke passer til en fortælling;
- fortællinger eller indlæg, der kun er lavet for at sende folk til et andet websted.

## 6. Hvis du ser noget forkert

**Kort fortalt**

- Brug Rapportér. Et menneske læser hver rapport.
- Bloker hvem som helst, når som helst.

**Hele teksten**

Alle fortællinger, kapitler, kommentarer, profiler, rum, tråde, indlæg, billeder og beskeder har en Rapportér-knap. Har du ingen konto? Brug den åbne rapportformular. Den tager imod alle slags rapporter, også om ophavsret og et barns sikkerhed. Vi bekræfter, at vi har fået din rapport, og fortæller dig, hvad vi har besluttet.

Du kan blokere hvem som helst fra deres profil eller en samtale. Så kan de ikke skrive til dig, nævne dig eller følge dig. Vi fortæller dem det ikke.

Vi fortæller aldrig den person, du rapporterer, hvem der har rapporteret dem. Du kan rapportere om et barns sikkerhed uden at oplyse dit navn.

Hvis du mener, at nogen har brudt reglerne, så rapportér det. Hæng dem ikke ud med navn, udskam dem ikke, og få ikke andre til at gå sammen mod dem. Rapportér ærligt. Det er også et brud på reglerne at rapportere den samme person igen og igen uden grund, og så kan vi sætte dine rapporter på pause i en periode.

## 7. Hvis du bryder reglerne

**Kort fortalt**

- Et brud på reglerne kan lukke en konto med det samme, uden en advarsel.
- Et brud på loven eller sikkerhedsreglerne gør det altid.
- Ved alt andet giver vi som regel en advarsel først. Efter tre anmærkninger lukker det næste brud kontoen.
- Vi fortæller dig altid hvorfor, og du kan klage.

**Hele teksten**

Lukket med det samme. Dette lukker kontoen med det samme, uden advarsel:

- seksuelt indhold, der involverer et barn, eller grooming;
- terrorindhold;
- virkelige trusler;
- deling af intime billeder;
- en falsk fødselsdato;
- at skjule, hvor du er, når du bliver medlem, for eksempel med en VPN;
- at omgå en alderskontrol, en forælders eller værges samtykke eller en udelukkelse;
- at bruge en andens konto eller identitet;
- at købe eller sælge konti.

Hvis vi først skal undersøge noget, for eksempel en oversættelse, lukker vi kontoen midlertidigt, indtil vi har undersøgt det.

Vi kan fortælle det til politiet.

Advarsler først. Ved resten af disse retningslinjer prøver vi først at forstå, hvad der skete. Vi ser på, hvor alvorligt det er, om det er sket før, hvilken skade det har gjort, og om det ser bevidst ud. Hvis indholdet er i orden, gør vi ingenting.

Hvis det bryder reglerne, kan vi tilføje en mærkning eller en bemærkning, hæve aldersgrænsen eller begrænse, hvem der ser det. Vi kan også fjerne det eller netop den del, der bryder reglerne. Hvert brud er også en anmærkning, og en anmærkning bliver på kontoen i 12 måneder:

1. Første anmærkning: en advarsel, og vi forklarer, hvad du skal ændre.
1. Anden anmærkning: en advarsel og en begrænsning i 7 dage, for eksempel ingen kommentarer eller beskeder.
1. Tredje anmærkning: en advarsel og en midlertidig lukning i 30 dage. Du kan stadig logge ind, læse, klage og downloade dine data, men du kan ikke publicere, kommentere eller sende beskeder.
1. Efter tre anmærkninger lukker det næste brud kontoen. Du må ikke åbne en ny, så længe udelukkelsen varer. Afsnit 15 i vilkårene siger hvor længe.

Et alvorligt brud kan springe trin over.

Vi fortæller dig altid, hvad vi har gjort, hvorfor, og om et automatisk værktøj var involveret. Du kan bede os se på sagen igen inden for seks måneder. Hvor det er muligt, afgør en anden moderator det. Afsnit 8 og 9 i vilkårene har alle detaljer.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'de', $legal_text$Community-Richtlinien$legal_text$,
  $legal_text$## Kurz gesagt

- Schreib frei und geh achtsam mit Menschen um.
- Eine Geschichte kann alles zeigen, was eine gute Geschichte braucht. Sie darf nicht genutzt werden, um realen Menschen zu schaden.
- Schütze alle, besonders alle unter 18.
- Poste deine eigenen Werke, gib ihnen eine ehrliche Altersfreigabe und kennzeichne Fanfiction, Parodie und Hilfe durch KI.
- Melde, was nicht stimmt. Ein Mensch liest jede Meldung.

## Warum wir Regeln haben

{{productName}} ist ein Ort zum Schreiben, und auch dunkle, seltsame und schmerzhafte Geschichten sind willkommen. Menschen posten und sagen nur dann, was sie denken, wenn sie sich sicher fühlen. Deshalb geben diese Richtlinien deinen Geschichten viel Freiheit und bitten dich, achtsam mit anderen Menschen umzugehen.

Sie gelten überall: in Geschichten, Kapiteln, Kommentaren, Foren, Räumen, Profilen, Benutzernamen, Bildern und privaten Nachrichten. Sie gelten gleich für alles, was du selbst gemacht hast, und alles, was mit KI gemacht wurde. Sie gelten auch für die Konten unseres Teams.

## 1. Fiktion ist frei, Menschen sind real

**Kurz gesagt**

- Geschichten dürfen Gewalt, Grausamkeit, Trauer, Missbrauch und Verbrechen erkunden.
- Eine Geschichte darf Kinder nicht sexualisieren, nicht zeigen, wie man echten Schaden anrichtet, und nicht auf reale Menschen zielen.

**Vollständiger Text**

Figuren können hassen, und Erzählstimmen können Schreckliches tun. Ein Gedicht kann von Verzweiflung handeln und keinen Trost anbieten. All das ist hier willkommen, wenn du die Altersfreigabe und die Hinweise ehrlich angibst.

Auch politische Ideen jeder Art sind willkommen. Du kannst über sie diskutieren, sie kritisieren oder sie in einer Geschichte zeigen, auch durch Figuren, die an sie glauben. Für jede Seite gilt dieselbe Regel. Du darfst eine Geschichte, ein Gedicht oder einen Beitrag nicht nutzen, um Hass zu verbreiten oder Menschen dazu zu drängen.

Bei dunklen Inhalten stellen wir eine Frage. Sind sie da, um eine Geschichte zu erzählen, oder um zu schaden? Inhalte sind nicht erlaubt, egal mit welcher Altersfreigabe, wenn sie:

- irgendjemanden unter 18 sexualisieren, auf welche Weise auch immer (Abschnitt 3);
- echte, brauchbare Anleitungen für schweren Schaden geben. Beispiele sind der Bau von Waffen oder Sprengstoff, Methoden für Suizid oder Selbstverletzung oder das Verbergen von Missbrauch;
- terroristische oder gewalttätige extremistische Gruppen oder reale Anschläge loben oder dafür anwerben;
- Extremismus um seiner selbst willen fördern, egal von welcher Seite;
- zu Hass, Diskriminierung oder Gewalt gegen Menschen aufrufen, weil sie sind, wer sie sind, auch zu Hassverbrechen;
- eine reale Person angreifen, bedrohen oder sexualisieren oder ihre privaten Angaben weitergeben;
- nur da sind, um zu schockieren oder zu erniedrigen, ohne eine Geschichte darum herum.

## 2. Sei freundlich zu Menschen

**Kurz gesagt**

- Rede über den Text, nicht über die Person, die ihn geschrieben hat.
- Keine Belästigung, keine Drohungen, kein Hass.

**Vollständiger Text**

Ehrliche Rückmeldungen helfen beim Besserwerden. Sag, was funktioniert hat und was nicht, und sei konkret. Greif nicht die Person an.

Nicht erlaubt sind:

- Mobbing, Belästigung, Beleidigungen oder andere dazu zu bringen, gemeinsam auf jemanden loszugehen;
- Drohungen jeder Art, auch „Witze“, die wie Drohungen klingen;
- Hass, das heißt Menschen anzugreifen oder herabzuwürdigen wegen Hautfarbe, ethnischer Herkunft, Nationalität, Religion, Behinderung, Geschlecht, Geschlechtsidentität, sexueller Orientierung, Alter oder eines ähnlichen Merkmals;
- jemandem auf {{productName}} nachzugehen, nachdem du blockiert wurdest, oder die Person über ein anderes Konto zu erreichen;
- Benutzernamen, Pseudonyme oder Avatare, die hasserfüllt oder sexuell sind oder vorgeben, unser Team oder {{productName}} zu sein.

## 3. Schütze Menschen

**Kurz gesagt**

- Keine sexuellen Inhalte mit irgendjemandem unter 18, real oder erfunden.
- Kein Grooming. Erwachsene schreiben nie Nachrichten an unter 16-Jährige.
- Keine privaten Angaben über jemanden ohne die Erlaubnis dieser Person.

**Vollständiger Text**

Auf {{productName}} lesen und schreiben junge Menschen ebenso wie Erwachsene. Junge Menschen zu schützen kommt zuerst. Das Folgende erlauben wir nie, und wir melden es den Behörden, wo das Gesetz es sagt:

- Sexuelle Inhalte mit irgendjemandem unter 18, real oder erfunden, in Worten oder Bildern. Geschichten dürfen von Missbrauch und Zwang erzählen und davon, was sie mit Menschen machen. Figuren, die 16 oder 17 sind, dürfen Beziehungen, Gefühle und Küsse haben. Die Geschichte darf sagen, dass etwas zwischen ihnen passiert ist. Aber keine Geschichte darf eine sexuelle Handlung mit irgendjemandem unter 18 beschreiben, auch nicht auf milde Weise. Keine Geschichte darf irgendjemanden unter 18 auf erotische Weise zeigen. Das gilt auch für Geschichten über Missbrauch: Sag, dass es passiert ist, aber beschreib die Handlung nicht. Gib einer Geschichte die Freigabe Junge Erwachsene oder Erwachsene, wenn sie von Missbrauch oder Zwang handelt oder sagt, dass etwas Sexuelles passiert ist. Füge auch einen Inhaltshinweis hinzu.
- Grooming: Eine erwachsene Person versucht, eine private Beziehung zu jemandem unter 18 aufzubauen. Sie bittet zum Beispiel um Bilder, persönliche Angaben oder Geheimhaltung oder darum, zu einer anderen App zu wechseln.
- Intime Bilder von jemandem zu teilen oder damit zu drohen.
- Echte Drohungen, jemanden zu verletzen, oder Pläne dafür.

Alte Klassiker. Es gibt eine einzige Ausnahme, und nur unser Team kann sie nutzen. Einige alte Bücher in unserer Bibliothek enthalten Szenen, die diese Richtlinien in neuen Texten nicht erlauben. Wir behalten diese Bücher, weil sie zur Literaturgeschichte gehören. Sie haben immer die Freigabe Erwachsene, niemand unter 18 darf sie öffnen, und einige bleiben in manchen Ländern wegen der dortigen Gesetze geschlossen. Die Ausnahme gilt nur für das alte Buch selbst. Sie gilt nie für eine neue Geschichte, Fanfiction, einen Kommentar oder ein Bild.

Bilder. Du kannst jedes Bild hochladen, das keine reale Person und nie Nacktheit oder etwas Sexuelles zeigt. Das gilt auch für Geschichten mit der Freigabe Erwachsene und für Zeichnungen.

Private Angaben. Teile von niemandem Adresse, Telefonnummer, E-Mail-Adresse, Schule, echten Namen oder Fotos ohne die Erlaubnis dieser Person. Wenn du unter 18 bist, lass auch deine eigenen aus deinem Profil und aus öffentlichen Beiträgen heraus.

Nachrichten. Erwachsene können nie jemandem unter 16 Nachrichten senden. Wenn du 16 oder 17 bist, sind Nachrichten von Erwachsenen aus, außer du schaltest sie ein. Niemand auf {{productName}} kann sehen, wie alt du bist.

Räume. Räume, die unter 16-Jährige eröffnen, sind nur für unter 16-Jährige. Räume, die Menschen ab 16 eröffnen, sind nur für Menschen ab 16. Klassenräume gibt es nur mit Einladung, und Lehrkraft und Lernende sind dort zusammen.

Selbstverletzung und Suizid. Geschichten dürfen davon erzählen, mit Sorgfalt und der richtigen Altersfreigabe. Nichts darf dazu ermutigen oder zeigen, wie es geht. Wenn dir jemand sagt, dass er oder sie in Gefahr ist, melde es, und wir helfen. Wenn es eilt, ruf den örtlichen Notruf an (112 in der ganzen EU).

Betrug und illegale Waren. Versuche nicht, von Menschen Geld, Passwörter oder persönliche Angaben zu bekommen. Verkaufe und bewirb nichts Illegales, zum Beispiel Drogen oder Waffen.

## 4. Dein eigenes Werk, ehrlich gekennzeichnet

**Kurz gesagt**

- Kopiere keine Texte von anderen.
- Für Fanfiction, Parodie und Fiktion über reale Personen gelten eigene Regeln.
- Richte die Freigabe nach der stärksten Stelle. Eine Altersfreigabe macht verbotene Inhalte nie erlaubt.

**Vollständiger Text**

Poste deine eigenen Werke. Kopiere keine Texte oder Bilder von anderen, um sie als deine auszugeben. Kurze Zitate sind in Ordnung, wenn du die Autorin oder den Autor und die Quelle nennst. Wenn eine Geschichte ein veröffentlichtes Werk kopiert, können Lesende sie als „Aus einem veröffentlichten Werk kopiert“ melden. Wenn wir das bestätigen, fügen wir einen Hinweis hinzu oder entfernen die Geschichte.

Fanfiction und Parodie sind willkommen, wenn du sie selbst geschrieben hast, sie nicht verkauft werden und keine langen Passagen aus dem Original kopieren. Kennzeichne sie und gib sie nicht als offiziell aus.

Fiktion über reale Personen des öffentlichen Lebens ist erlaubt, wenn sie deutlich als Fiktion gekennzeichnet ist. Sie darf nie sexuell sein, private Angaben weitergeben oder auf Privatpersonen zielen.

KI. Sag, ob eine KI geholfen hat: „Keine KI“, „KI für Ideen oder die Gliederung“ oder „Teilweise von KI geschrieben“.

Altersfreigaben. Richte die Freigabe jeder Geschichte nach ihrer stärksten Stelle. Wenn du unsicher bist, wähle die höhere. Wenn eine Freigabe zu niedrig ist, können wir sie heraufsetzen, und wir sagen dir, warum. Wir setzen deine nie herab.

- **Für alle.** Wer sie lesen kann: alle, die alt genug für eine Mitgliedschaft sind, auch für den Unterricht geeignet. Kann enthalten: milde Gewalt und Gefahr, einige Schimpfwörter, Romantik ohne sexuelle Einzelheiten, traurige oder unheimliche Themen.
- **Junge Erwachsene.** Wer sie lesen und veröffentlichen kann: ab 16. Kann enthalten: starke Schimpfwörter, heftigere Gewalt, Sex, der erwähnt, aber nicht beschrieben wird, Drogen und Alkohol. Sie kann auch Selbstverletzung enthalten, mit Sorgfalt behandelt und mit einem Inhaltshinweis, wo er nötig ist.
- **Erwachsene.** Wer sie lesen und veröffentlichen kann: ab 18. Kann enthalten: ausdrücklich beschriebenen Sex zwischen Erwachsenen, drastische Gewalt, das Genre Erotik (das immer die Freigabe Erwachsene setzt).
- **Nie, bei keiner Altersfreigabe:** sexuelle Inhalte mit irgendjemandem unter 18, echte Anleitungen, um Schaden anzurichten, Hass gegen reale Menschen oder ihre Belästigung, Bilder mit Nacktheit oder sexuellem Inhalt.

## 5. Spiel fair

Täusche keine Beliebtheit vor und schummle nicht. Nicht erlaubt sind:

- Bots oder zusätzliche Konten;
- Tauschgeschäfte mit Aufrufen, Likes oder Followern;
- das Kaufen oder Verkaufen von Aufrufen, Followern oder Konten;
- Spam, Kettennachrichten oder massenhaftes Folgen;
- dieselbe Geschichte viele Male zu posten;
- Schlagwörter, die nicht zu einer Geschichte passen;
- Geschichten oder Beiträge, die nur dazu da sind, Menschen auf eine andere Website zu schicken.

## 6. Wenn dir etwas auffällt

**Kurz gesagt**

- Nutze „Melden“. Ein Mensch liest jede Meldung.
- Blockiere, wen du möchtest, wann du möchtest.

**Vollständiger Text**

Jede Geschichte, jedes Kapitel, jeder Kommentar, jedes Profil, jeder Raum, jeder Thread, jeder Beitrag, jedes Bild und jede Nachricht hat einen Button „Melden“. Kein Konto? Nutze das öffentliche Meldeformular. Es nimmt jede Art von Meldung an, auch zum Urheberrecht und zur Sicherheit eines Kindes. Wir bestätigen, dass deine Meldung angekommen ist, und sagen dir, was wir entschieden haben.

Du kannst jede Person über ihr Profil oder eine Unterhaltung blockieren. Sie kann dir dann nicht schreiben, dich nicht erwähnen und dir nicht folgen. Wir sagen es ihr nicht.

Wir sagen der Person, die du meldest, nie, wer sie gemeldet hat. Du kannst eine Meldung zur Sicherheit eines Kindes machen, ohne deinen Namen zu nennen.

Wenn du glaubst, dass jemand gegen die Regeln verstoßen hat, melde es. Stell die Person nicht bloß, weder mit Namen noch durch Beschämen, und bring andere nicht dazu, auf sie loszugehen. Melde ehrlich. Dieselbe Person immer wieder ohne Grund zu melden verstößt auch gegen die Regeln, und dann können wir deine Möglichkeit zu melden eine Zeit lang aussetzen.

## 7. Wenn du gegen die Regeln verstößt

**Kurz gesagt**

- Ein Verstoß gegen die Regeln kann sofort zur Schließung eines Kontos führen, ohne Warnung.
- Ein Verstoß gegen das Gesetz oder die Sicherheitsregeln führt immer dazu.
- Bei allem anderen warnen wir normalerweise zuerst. Nach drei Verwarnungen schließt der nächste Verstoß das Konto.
- Wir sagen dir immer, warum, und du kannst Beschwerde einlegen.

**Vollständiger Text**

Sofort geschlossen. Das Folgende führt sofort zur Schließung des Kontos, ohne Warnung:

- sexuelle Inhalte mit einem Kind oder Grooming;
- terroristische Inhalte;
- echte Drohungen;
- das Teilen intimer Bilder;
- ein falsches Geburtsdatum;
- das Verbergen, wo du bist, wenn du Mitglied wirst, zum Beispiel mit einem VPN;
- das Umgehen einer Altersprüfung, der Einwilligung eines Elternteils oder einer sorgeberechtigten Person oder eines Ausschlusses;
- das Nutzen des Kontos oder der Identität einer anderen Person;
- das Kaufen oder Verkaufen von Konten.

Wenn wir vorher etwas prüfen müssen, zum Beispiel eine Übersetzung, sperren wir das Konto vorübergehend, bis wir es geprüft haben.

Wir können die Polizei informieren.

Erst Warnungen. Bei den übrigen Regeln in diesen Richtlinien versuchen wir zuerst zu verstehen, was passiert ist. Wir sehen uns an, wie schwer es ist, ob es schon vorgekommen ist, welchen Schaden es verursacht hat und ob es absichtlich aussieht. Wenn der Inhalt in Ordnung ist, tun wir nichts.

Wenn er gegen die Regeln verstößt, können wir eine Kennzeichnung oder einen Hinweis hinzufügen, die Altersfreigabe heraufsetzen oder einschränken, wer ihn sieht. Wir können ihn auch entfernen oder genau den Teil, der gegen die Regeln verstößt. Jeder Verstoß ist außerdem eine Verwarnung, und eine Verwarnung bleibt 12 Monate beim Konto:

1. Erste Verwarnung: Wir warnen dich und erklären, was du ändern sollst.
1. Zweite Verwarnung: Wir warnen dich und schränken dein Konto für 7 Tage ein. Du kannst dann zum Beispiel keine Kommentare oder Nachrichten schreiben.
1. Dritte Verwarnung: Wir warnen dich und sperren dein Konto vorübergehend für 30 Tage. Du kannst dich weiter einloggen, lesen, Beschwerde einlegen und deine Daten herunterladen, aber nicht posten, kommentieren oder Nachrichten schreiben.
1. Nach drei Verwarnungen schließt der nächste Verstoß das Konto. Du darfst kein anderes eröffnen, solange der Ausschluss dauert. Abschnitt 15 der Nutzungsbedingungen sagt, wie lange.

Ein schwerer Verstoß kann Schritte überspringen.

Wir sagen dir immer, was wir getan haben, warum, und ob ein automatisches Werkzeug beteiligt war. Du kannst uns innerhalb von sechs Monaten bitten, es noch einmal anzusehen. Wo es möglich ist, entscheidet dann jemand anderes aus dem Moderationsteam. Die Abschnitte 8 und 9 der Nutzungsbedingungen enthalten alle Einzelheiten.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'fr', $legal_text$Règles de la communauté$legal_text$,
  $legal_text$## En bref

- Écris librement et prends soin des autres.
- Une histoire peut montrer tout ce dont une bonne histoire a besoin. Elle ne peut pas servir à faire du mal à de vraies personnes.
- Protège tout le monde, surtout les moins de 18 ans.
- Publie ton propre travail, classe-le honnêtement et indique la fan fiction, la parodie et l’aide de l’IA.
- Signale ce qui ne va pas. Une personne lit chaque signalement.

## Pourquoi nous avons des règles

{{productName}} est un lieu pour écrire, et les histoires sombres, étranges et douloureuses y ont aussi leur place. On ne publie et on ne dit ce qu’on pense que quand on se sent en sécurité. C’est pourquoi ces règles donnent une grande liberté à tes histoires et te demandent de prendre soin des autres.

Elles s’appliquent partout : histoires, chapitres, commentaires, forums, espaces, profils, noms d’utilisateur, images et messages privés. Elles s’appliquent de la même façon à ce que tu as fait toi-même et à ce qui a été fait avec l’IA. Elles s’appliquent aussi aux comptes de notre équipe.

## 1. La fiction est libre, les personnes sont réelles

**En bref**

- Les histoires peuvent explorer la violence, la cruauté, le deuil, les abus et le crime.
- Une histoire ne peut pas sexualiser des enfants, enseigner comment faire réellement du mal ni s’en prendre à de vraies personnes.

**Texte complet**

Un personnage peut haïr, et un narrateur peut faire des choses terribles. Un poème peut parler de désespoir sans offrir de consolation. Tout cela a sa place ici si tu le classes et l’indiques honnêtement.

Les idées politiques de toutes sortes ont aussi leur place. Tu peux en discuter, les critiquer ou les montrer dans une histoire, y compris à travers des personnages qui y croient. La même règle s’applique à tous les camps. Tu ne peux pas te servir d’une histoire, d’un poème ou d’un message pour répandre la haine ou y pousser des gens.

Devant un contenu sombre, nous posons une seule question. Est-il là pour raconter une histoire, ou pour faire du mal ? Un contenu est interdit, quelle que soit sa classification, quand il :

- sexualise une personne de moins de 18 ans, de quelque façon que ce soit (section 3) ;
- donne des instructions réelles et utilisables pour causer un mal grave. Par exemple : fabriquer des armes ou des explosifs, des méthodes de suicide ou d’automutilation, ou cacher des abus ;
- fait l’éloge de groupes terroristes ou extrémistes violents ou de vrais attentats, ou recrute pour eux ;
- fait la promotion de l’extrémisme pour lui-même, de quelque camp que ce soit ;
- encourage la haine, la discrimination ou la violence contre des personnes pour ce qu’elles sont, y compris les crimes de haine ;
- attaque, menace ou sexualise une personne réelle, ou partage ses informations privées ;
- existe seulement pour choquer ou humilier, sans histoire autour.

## 2. Traite les gens avec bienveillance

**En bref**

- Parle du texte, pas de la personne qui l’a écrit.
- Pas de harcèlement, de menaces ni de haine.

**Texte complet**

Un avis honnête aide à progresser en écriture. Dis ce qui a marché et ce qui n’a pas marché, et sois précis. N’attaque pas la personne.

Interdit :

- l’intimidation, le harcèlement, les insultes ou le fait de pousser d’autres à s’en prendre à quelqu’un ;
- les menaces de toute sorte, y compris les « blagues » qui ressemblent à des menaces ;
- la haine, c’est-à-dire attaquer ou rabaisser des personnes en raison de leur couleur de peau, origine ethnique, nationalité, religion, handicap, sexe, identité de genre, orientation sexuelle, âge ou toute caractéristique semblable ;
- suivre quelqu’un partout sur {{productName}} après un blocage de sa part, ou utiliser un autre compte pour l’atteindre ;
- les noms d’utilisateur, noms de plume ou avatars haineux, sexuels ou qui se font passer pour notre équipe ou pour {{productName}}.

## 3. Protège les gens

**En bref**

- Aucun contenu sexuel impliquant une personne de moins de 18 ans, réelle ou fictive.
- Personne n’approche un mineur à des fins sexuelles. Un adulte n’envoie jamais de message à une personne de moins de 16 ans.
- Pas d’informations privées de quelqu’un sans sa permission.

**Texte complet**

Sur {{productName}}, des jeunes lisent et écrivent, et des adultes aussi. La sécurité des jeunes passe en premier. Nous ne permettons jamais ce qui suit, et nous le signalons aux autorités là où la loi le demande :

- Un contenu sexuel impliquant une personne de moins de 18 ans, réelle ou fictive, en mots ou en images. Une histoire peut parler de violences, d’abus et de contrainte, et de ce que cela fait aux gens. Des personnages de 16 ou 17 ans peuvent vivre une histoire d’amour, avoir des sentiments et s’embrasser. L’histoire peut dire qu’il s’est passé quelque chose entre eux. Mais aucune histoire ne peut décrire un acte sexuel impliquant une personne de moins de 18 ans, même de façon légère. Aucune histoire ne peut montrer une personne de moins de 18 ans de façon érotique. Cela vaut aussi pour les histoires sur des abus : dis que c’est arrivé, mais ne décris pas l’acte. Classe une histoire Jeunes adultes ou Adultes si elle parle de violences, d’abus ou de contrainte, ou si elle dit qu’il s’est passé quelque chose de sexuel. Ajoute aussi un avertissement sur le contenu.
- La sollicitation d’enfants à des fins sexuelles (grooming) : un adulte qui essaie de créer une relation privée avec une personne de moins de 18 ans. Par exemple, l’adulte demande des images, des détails personnels ou le secret, ou lui demande de passer sur une autre appli.
- Partager ou menacer de partager des images intimes de quelqu’un.
- De vraies menaces de faire du mal à quelqu’un, ou des projets pour le faire.

Classiques anciens. Il existe une seule exception, et seule notre équipe peut l’utiliser. Certains livres anciens de notre bibliothèque contiennent des scènes que ces règles ne permettent pas dans de nouveaux textes. Nous gardons ces livres, car ils font partie de l’histoire de la littérature. Ils sont toujours classés Adultes, aucune personne de moins de 18 ans n’a le droit de les ouvrir, et certains restent fermés dans certains pays à cause de la loi qui s’y applique. L’exception vaut seulement pour le livre ancien lui-même. Elle ne couvre jamais une nouvelle histoire, une fan fiction, un commentaire ou une image.

Images. Tu peux téléverser toute image qui ne montre aucune personne réelle et qui ne contient jamais de nudité ni de contenu sexuel. Cela vaut aussi pour les histoires Adultes et pour les dessins.

Informations privées. Ne partage pas l’adresse, le numéro de téléphone, l’e-mail, l’école, le vrai nom ou des photos de quelqu’un sans sa permission. Si tu as moins de 18 ans, ne mets pas les tiens sur ton profil ni dans tes messages publics.

Messages. Un adulte ne peut jamais envoyer de message à une personne de moins de 16 ans. Si tu as 16 ou 17 ans, les messages d’adultes sont désactivés sauf si tu les actives. Personne sur {{productName}} ne peut voir quel âge tu as.

Espaces. Les espaces créés par des personnes de moins de 16 ans sont réservés aux moins de 16 ans. Les espaces créés par des personnes de 16 ans ou plus sont réservés aux 16 ans ou plus. Les espaces de classe sont sur invitation, avec la personne qui enseigne et les élèves ensemble.

Automutilation et suicide. Les histoires peuvent en parler avec soin et avec la bonne classification. Rien ne peut les encourager ni montrer comment faire. Si quelqu’un te dit être en danger, signale-le et nous aiderons. Si c’est urgent, appelle le numéro d’urgence de ton pays (112 dans toute l’UE).

Arnaques et biens illégaux. N’essaie pas d’obtenir de l’argent, des mots de passe ou des détails personnels. Ne vends rien d’illégal et n’en fais pas la promotion, par exemple des drogues ou des armes.

## 4. Ton propre travail, indiqué honnêtement

**En bref**

- Ne copie pas les textes des autres.
- La fan fiction, la parodie et la fiction sur des personnes réelles ont leurs propres règles.
- Classe selon le passage le plus fort. Une classification ne rend jamais permis un contenu interdit.

**Texte complet**

Publie ton propre travail. Ne copie pas les textes ou les images des autres en les présentant comme les tiens. Les courtes citations sont permises si tu nommes l’auteur et la source. Si une histoire copie une œuvre publiée, on peut la signaler comme « Copié d’une œuvre publiée ». Si nous le confirmons, nous ajoutons une note ou retirons l’histoire.

La fan fiction et la parodie ont leur place quand c’est toi qui les as écrites, qu’elles ne sont pas vendues et qu’elles ne copient pas de longs passages de l’original. Indique-les et ne fais pas croire qu’elles sont officielles.

La fiction sur de vraies personnalités publiques est permise quand il est clairement indiqué que c’est de la fiction. Elle ne peut jamais être sexuelle, partager des informations privées ni s’en prendre à des personnes privées.

IA. Dis si l’IA a aidé : « Sans IA », « IA pour chercher des idées ou faire un plan » ou « Écrite en partie par l’IA ».

Classification. Classe chaque histoire selon son passage le plus fort. En cas de doute, choisis la classification la plus haute. Si une classification est trop basse, nous pouvons la relever, et nous te disons pourquoi. Nous n’abaissons jamais la tienne.

- **Tout public.** Qui peut la lire : toute personne qui a l’âge de s’inscrire, et elle convient en classe. Peut contenir : une violence légère et du danger, quelques gros mots, de l’amour sans détail sexuel, des thèmes tristes ou effrayants.
- **Jeunes adultes.** Qui peut la lire et la publier : à partir de 16 ans. Peut contenir : un langage grossier, une violence plus forte, du sexe mentionné mais pas décrit, des drogues et de l’alcool. Elle peut aussi contenir de l’automutilation traitée avec soin, avec un avertissement sur le contenu si nécessaire.
- **Adultes.** Qui peut la lire et la publier : à partir de 18 ans. Peut contenir : du sexe explicite entre adultes, une violence crue, le genre Érotique (qui entraîne toujours la classification Adultes).
- **Jamais, quelle que soit la classification :** un contenu sexuel impliquant une personne de moins de 18 ans, des instructions réelles pour faire du mal, la haine ou le harcèlement de vraies personnes, des images de nudité ou à caractère sexuel.

## 5. Joue franc jeu

Ne simule pas la popularité et ne triche pas. Nous n’autorisons pas :

- les robots ou les comptes en plus ;
- les échanges de lectures, de J’aime ou d’abonnements ;
- l’achat ou la vente de lectures, d’abonnés ou de comptes ;
- le spam, les chaînes de messages ou les abonnements en masse ;
- la publication de la même histoire de nombreuses fois ;
- les tags qui ne correspondent pas à une histoire ;
- les histoires ou les messages faits seulement pour envoyer les gens vers un autre site.

## 6. Si tu vois quelque chose qui ne va pas

**En bref**

- Utilise Signaler. Une personne lit chaque signalement.
- Bloque qui tu veux, quand tu veux.

**Texte complet**

Chaque histoire, chapitre, commentaire, profil, espace, discussion, message et image a un bouton Signaler, dans les forums comme dans les messages privés. Pas de compte ? Utilise le formulaire de signalement public. Il accepte tous les types de signalement, y compris le droit d’auteur et la sécurité d’un enfant. Nous confirmons que nous avons reçu ton signalement et te disons ce que nous avons décidé.

Tu peux bloquer n’importe qui depuis son profil ou une conversation. Cette personne ne peut plus t’envoyer de message, te mentionner ni s’abonner à toi. Nous ne le lui disons pas.

Nous ne disons jamais à la personne que tu signales qui l’a signalée. Tu peux signaler un danger pour un enfant sans donner ton nom.

Si tu penses que quelqu’un n’a pas respecté les règles, signale-le. Ne donne pas son nom en public, ne l’humilie pas et ne pousse pas d’autres à s’en prendre à cette personne. Signale honnêtement. Signaler la même personne encore et encore sans raison est aussi contraire aux règles, et nous pouvons suspendre tes signalements pendant un certain temps.

## 7. Si tu ne respectes pas les règles

**En bref**

- Ne pas respecter les règles peut fermer un compte immédiatement, sans avertissement.
- Enfreindre la loi ou les règles de sécurité le ferme toujours.
- Pour tout le reste, nous avertissons d’habitude d’abord. Après trois sanctions, le manquement suivant ferme le compte.
- Nous te disons toujours pourquoi, et tu peux faire une réclamation.

**Texte complet**

Fermé immédiatement. Ceci ferme le compte immédiatement, sans avertissement :

- un contenu sexuel impliquant un enfant, ou approcher un enfant à des fins sexuelles ;
- le contenu terroriste ;
- les vraies menaces ;
- le partage d’images intimes ;
- une fausse date de naissance ;
- cacher où tu te trouves à l’inscription, par exemple avec un VPN ;
- contourner une vérification de l’âge, le consentement d’un parent ou responsable légal, ou une exclusion ;
- utiliser le compte ou l’identité de quelqu’un d’autre ;
- acheter ou vendre des comptes.

Si nous devons d’abord vérifier quelque chose, par exemple une traduction, nous suspendons le compte jusqu’à la fin de la vérification.

Nous pouvons prévenir la police.

Des avertissements d’abord. Pour le reste de ces règles, nous essayons d’abord de comprendre ce qui s’est passé. Nous regardons si c’est grave, si c’est déjà arrivé, le mal que cela a causé et si cela semble volontaire. Si le contenu ne pose pas de problème, nous ne faisons rien.

S’il ne respecte pas les règles, nous pouvons ajouter une mention ou une note, relever la classification ou limiter les personnes qui le voient. Nous pouvons aussi le retirer, ou retirer exactement la partie qui ne respecte pas les règles. Chaque manquement est aussi une sanction, et une sanction reste sur le compte pendant 12 mois :

1. Première sanction : un avertissement, et nous expliquons ce qu’il faut changer.
1. Deuxième sanction : un avertissement et une limitation de 7 jours, par exemple pas de commentaires ni de messages.
1. Troisième sanction : un avertissement et une suspension de 30 jours. Tu peux toujours te connecter, lire, faire une réclamation et télécharger tes données, mais tu ne peux pas publier, commenter ni envoyer de messages.
1. Après trois sanctions, le manquement suivant ferme le compte. Tu ne peux pas en ouvrir un autre tant que l’exclusion dure. La section 15 des Conditions d’utilisation dit combien de temps.

Un manquement grave peut faire sauter des étapes.

Nous te disons toujours ce que nous avons fait, pourquoi, et si un outil automatique est intervenu. Tu peux nous demander de réexaminer la décision pendant six mois. Si possible, une autre personne de la modération décide. Les sections 8 et 9 des Conditions d’utilisation donnent tous les détails.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'es', $legal_text$Normas de la comunidad$legal_text$,
  $legal_text$## En resumen

- Escribe con libertad y trata a las personas con cuidado.
- Una historia puede mostrar todo lo que necesita una buena historia. No se puede usar para hacer daño a personas reales.
- Protege a todos, sobre todo a los menores de 18 años.
- Publica tu propia obra, clasifícala con honestidad e indica si es fan fiction o parodia y si te ayudó la IA.
- Denuncia lo que está mal. Una persona lee cada denuncia.

## Por qué tenemos normas

{{productName}} es un lugar para escribir, y también son bienvenidas las historias oscuras, extrañas y dolorosas. La gente solo publica y dice lo que piensa cuando siente que está a salvo. Por eso estas normas dan mucha libertad a tus historias y te piden que trates a las demás personas con cuidado.

Se aplican en todas partes: historias, capítulos, comentarios, foros, espacios, perfiles, nombres de usuario, imágenes y mensajes privados. Se aplican igual a todo lo que hiciste tú y a todo lo hecho con IA. También se aplican a las cuentas del equipo.

## 1. La ficción es libre, las personas son reales

**En resumen**

- Las historias pueden explorar la violencia, la crueldad, el duelo, el abuso y el crimen.
- Una historia no puede sexualizar a menores, enseñar a hacer daño real ni atacar a personas reales.

**Texto completo**

Los personajes pueden odiar, y quienes narran pueden hacer cosas terribles. Un poema puede hablar de la desesperación y no ofrecer consuelo. Todo esto es bienvenido aquí cuando lo clasificas y lo señalas con honestidad.

También son bienvenidas las ideas políticas de todo tipo. Puedes debatirlas, criticarlas o mostrarlas en una historia, también a través de personajes que creen en ellas. La misma norma vale para todos los lados. No puedes usar una historia, un poema o un mensaje para difundir odio ni para empujar a la gente hacia él.

Ante un contenido oscuro hacemos una sola pregunta. ¿Está ahí para contar una historia o para hacer daño? No se permite un contenido, sea cual sea su clasificación, cuando:

- sexualiza a alguien menor de 18 años, de cualquier forma (sección 3);
- da instrucciones reales y utilizables para causar un daño grave. Por ejemplo, fabricar armas o explosivos, métodos de suicidio o de autolesión, o cómo ocultar un abuso;
- elogia a grupos terroristas o extremistas violentos o ataques reales, o recluta para ellos;
- promueve el extremismo por sí mismo, de cualquier lado;
- fomenta el odio, la discriminación o la violencia contra personas por ser quienes son, incluidos los delitos de odio;
- ataca, amenaza o sexualiza a una persona real, o comparte su información privada;
- existe solo para impactar o degradar, sin ninguna historia alrededor.

## 2. Trata bien a las personas

**En resumen**

- Habla del texto, no de quien lo escribió.
- Nada de acoso, amenazas ni odio.

**Texto completo**

Las opiniones honestas ayudan a mejorar a quien escribe. Di qué funcionó y qué no, y da detalles. No ataques a la persona.

No se permite:

- intimidar, acosar o insultar a alguien, ni hacer que otros lo ataquen en grupo;
- hacer amenazas de ningún tipo, incluidas las “bromas” que suenan a amenaza;
- el odio, que significa atacar o humillar a personas por su color de piel, origen étnico, nacionalidad, religión, discapacidad, sexo, identidad de género, orientación sexual, edad o cualquier característica parecida;
- seguir a alguien por {{productName}} después de que te haya bloqueado, o usar otra cuenta para llegar a esa persona;
- usar nombres de usuario, seudónimos o avatares que expresen odio, sean sexuales o se hagan pasar por nuestro equipo o por {{productName}}.

## 3. Protege a las personas

**En resumen**

- Nada de contenido sexual con alguien menor de 18 años, real o ficticio.
- Nada de acercarse a menores con fines de abuso sexual (grooming). Los adultos nunca envían mensajes a menores de 16 años.
- Nada de información privada de otra persona sin su permiso.

**Texto completo**

En {{productName}} hay lectores y personas que escriben tanto jóvenes como adultos. Proteger a los jóvenes va primero. Nunca permitimos lo siguiente, y lo comunicamos a las autoridades donde la ley lo dice:

- Contenido sexual con alguien menor de 18 años, real o ficticio, en palabras o en imágenes. Las historias pueden hablar del abuso y la coacción y de lo que hacen a las personas. Los personajes de 16 o 17 años pueden tener una relación de pareja, sentimientos y besos. La historia puede decir que pasó algo entre ellos. Pero ninguna historia puede describir un acto sexual con alguien menor de 18 años, ni siquiera de forma suave. Ninguna historia puede mostrar a alguien menor de 18 años de forma erótica. Esto vale también para las historias sobre abusos: di que ocurrió, pero no describas el acto. Clasifica una historia como Jóvenes adultos o Adultos si trata de abuso o coacción, o si dice que pasó algo sexual. Agrega también un aviso de contenido.
- Grooming: una persona adulta que intenta crear una relación privada con alguien menor de 18 años. Por ejemplo, le pide imágenes, datos personales o que guarde un secreto, o le pide que pase a otra aplicación.
- Compartir imágenes íntimas de cualquier persona, o amenazar con compartirlas.
- Amenazas reales de hacer daño a alguien, o planes para hacerlo.

Clásicos antiguos. Hay una sola excepción, y solo nuestro equipo puede usarla. Algunos libros antiguos de nuestra biblioteca contienen escenas que estas normas no permiten en textos nuevos. Conservamos estos libros porque forman parte de la historia de la literatura. Siempre están clasificados como Adultos, nadie menor de 18 años tiene permiso para abrirlos, y algunos siguen cerrados en algunos países por la ley de esos países. La excepción es solo para el propio libro antiguo. Nunca vale para una historia nueva, una fan fiction, un comentario o una imagen.

Imágenes. Puedes subir cualquier imagen que no muestre a una persona real y que nunca contenga desnudos ni contenido sexual. Esto vale también para las historias para Adultos y para los dibujos.

Información privada. No compartas la dirección, el teléfono, el correo electrónico, la escuela, el nombre real ni las fotos de nadie sin su permiso. Si tienes menos de 18 años, no pongas los tuyos en tu perfil ni en mensajes públicos.

Mensajes. Los adultos nunca pueden enviar mensajes a nadie menor de 16 años. Si tienes 16 o 17 años, los mensajes de adultos están desactivados a menos que los actives. Nadie en {{productName}} puede ver qué edad tienes.

Espacios. Los espacios creados por menores de 16 años son solo para menores de 16 años. Los espacios creados por personas de 16 años o más son solo para personas de 16 años o más. A los espacios de clase se entra con invitación, y en ellos están juntos el docente y los estudiantes.

Autolesión y suicidio. Las historias pueden tratarlos con cuidado y con la clasificación adecuada. Nada puede fomentarlos ni mostrar cómo hacerlo. Si alguien te dice que está en peligro, denúncialo y ayudaremos. Si es urgente, llama al número de emergencias de tu país (112 en toda la UE).

Estafas y productos ilegales. No intentes conseguir dinero, contraseñas o datos personales de otras personas. No vendas ni promociones nada ilegal, como drogas o armas.

## 4. Tu propia obra, señalada con honestidad

**En resumen**

- No copies lo que escribieron otras personas.
- La fan fiction, la parodia y la ficción sobre personas reales tienen sus propias reglas.
- Clasifica según la parte más fuerte. Una clasificación nunca hace que se permita un contenido prohibido.

**Texto completo**

Publica tu propia obra. No copies textos o imágenes de otras personas para hacerlos pasar por tuyos. Las citas cortas están bien si nombras al autor y la fuente. Si una historia copia una obra publicada, los lectores pueden denunciarla como “Copiado de una obra publicada”. Si lo confirmamos, agregamos una nota o retiramos la historia.

La fan fiction y la parodia son bienvenidas cuando el texto es tuyo, no se venden y no copian fragmentos largos del original. Señálalas y no finjas que son oficiales.

La ficción sobre personas reales se permite con figuras públicas cuando se indica claramente que es ficción. Nunca puede ser sexual, compartir información privada ni atacar a particulares.

IA. Di si te ayudó la IA: “Sin IA”, “IA para buscar ideas o hacer el esquema” o “Escrita en parte con IA”.

Clasificaciones. Clasifica cada historia según su parte más fuerte. Si tienes dudas, elige la clasificación más alta. Si una clasificación es demasiado baja, podemos subirla, y te decimos por qué. Nunca bajamos la tuya.

- **Todo público.** Quién puede leerla: cualquiera con la edad para registrarse, y sirve para la clase. Puede incluir: violencia y peligro leves, algunas groserías, romance sin detalles sexuales, temas tristes o de miedo.
- **Jóvenes adultos.** Quién puede leerla y publicarla: a partir de 16 años. Puede incluir: groserías fuertes, violencia más intensa, sexo mencionado pero no descrito, drogas y alcohol. También puede incluir la autolesión tratada con cuidado, con un aviso de contenido donde haga falta.
- **Adultos.** Quién puede leerla y publicarla: a partir de 18 años. Puede incluir: sexo explícito entre adultos, violencia gráfica, el género Erótica (que siempre lleva la clasificación Adultos).
- **Nunca, en ninguna clasificación:** contenido sexual con alguien menor de 18 años, instrucciones reales para hacer daño, odio o acoso a personas reales, imágenes con desnudos o sexuales.

## 5. Juega limpio

No finjas popularidad ni hagas trampas. No permitimos:

- bots ni cuentas adicionales;
- intercambios de lecturas, me gusta o seguidores;
- comprar o vender lecturas, seguidores o cuentas;
- spam, mensajes en cadena ni seguir cuentas en masa;
- publicar la misma historia muchas veces;
- etiquetas que no corresponden a una historia;
- historias o mensajes hechos solo para llevar a la gente a otro sitio.

## 6. Si ves algo que está mal

**En resumen**

- Usa Denunciar. Una persona lee cada denuncia.
- Bloquea a quien quieras, cuando quieras.

**Texto completo**

Cada historia, capítulo, comentario, perfil, espacio, hilo, mensaje del foro, imagen y mensaje privado tiene un botón Denunciar. ¿No tienes cuenta? Usa el formulario público de denuncia. Admite todo tipo de denuncias, también sobre derechos de autor y sobre la seguridad de un menor. Confirmamos que recibimos tu denuncia y te decimos qué decidimos.

Puedes bloquear a cualquiera desde su perfil o desde una conversación. Esa persona no puede enviarte mensajes, mencionarte ni seguirte. No se lo decimos.

Nunca le decimos a la persona que denuncias quién la denunció. Puedes denunciar algo sobre la seguridad de un menor sin dar tu nombre.

Si crees que alguien incumplió las normas, denúncialo. No lo señales, no lo avergüences en público ni hagas que otros lo ataquen en grupo. Denuncia con honestidad. Denunciar a la misma persona una y otra vez sin motivo también incumple las normas, y podemos pausar tus denuncias por un tiempo.

## 7. Si incumples las normas

**En resumen**

- Incumplir las normas puede cerrar una cuenta de inmediato, sin advertencia.
- Incumplir la ley o las normas de seguridad la cierra siempre.
- Con todo lo demás, normalmente primero advertimos. Después de tres faltas, el siguiente incumplimiento cierra la cuenta.
- Siempre te decimos por qué, y puedes reclamar.

**Texto completo**

Cierre inmediato. Lo siguiente cierra la cuenta de inmediato, sin advertencia:

- contenido sexual con un menor, o grooming;
- contenido terrorista;
- amenazas reales;
- compartir imágenes íntimas;
- una fecha de nacimiento falsa;
- ocultar dónde estás al registrarte, por ejemplo con una VPN;
- saltarse una verificación de edad, el consentimiento de la madre, el padre o el tutor legal, o una expulsión;
- usar la cuenta o la identidad de otra persona;
- comprar o vender cuentas.

Si antes tenemos que comprobar algo, por ejemplo una traducción, suspendemos la cuenta hasta haberlo comprobado.

Podemos avisar a la policía.

Primero, advertencias. Con el resto de estas normas, primero intentamos entender qué pasó. Miramos qué gravedad tiene, si ya pasó antes, el daño que causó y si parece intencionado. Si el contenido está bien, no hacemos nada.

Si incumple las normas, podemos agregar un aviso o una nota, subir la clasificación o limitar quién lo ve. También podemos retirarlo, o quitar exactamente la parte que incumple las normas. Cada incumplimiento es además una falta, y una falta se queda en la cuenta durante 12 meses:

1. Primera falta: una advertencia, y te explicamos qué cambiar.
1. Segunda falta: una advertencia y un límite de 7 días, por ejemplo sin comentarios ni mensajes.
1. Tercera falta: una advertencia y una suspensión de 30 días. Todavía puedes iniciar sesión, leer, reclamar y descargar tus datos, pero no puedes publicar, comentar ni enviar mensajes.
1. Después de tres faltas, el siguiente incumplimiento cierra la cuenta. No puedes abrir otra mientras dure la expulsión. La sección 15 de las Condiciones de uso dice cuánto dura.

Un incumplimiento grave puede saltarse pasos.

Siempre te decimos qué hicimos, por qué y si intervino una herramienta automática. Puedes pedirnos que lo revisemos de nuevo en un plazo de seis meses. Cuando es posible, decide otra persona del equipo de moderación. Las secciones 8 y 9 de las Condiciones de uso tienen todos los detalles.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'it', $legal_text$Regole della community$legal_text$,
  $legal_text$## In breve

- Scrivi in libertà e tratta le persone con rispetto.
- Una storia può mostrare tutto quello che serve a una buona storia. Non si può usare per fare del male a persone reali.
- Proteggi tutti, soprattutto chi ha meno di 18 anni.
- Pubblica opere tue, classificale con onestà e segnala con un’etichetta fan fiction, parodia e aiuto dell’IA.
- Segnala quello che non va. Una persona legge ogni segnalazione.

## Perché abbiamo delle regole

{{productName}} è un posto per scrivere, e sono benvenute anche le storie cupe, strane e dolorose. Le persone pubblicano e dicono quello che pensano solo quando si sentono al sicuro. Per questo queste regole danno alle tue storie molta libertà e ti chiedono di trattare gli altri con rispetto.

Valgono ovunque: storie, capitoli, commenti, forum, spazi, profili, nomi utente, immagini e messaggi privati. Valgono allo stesso modo per tutto quello che hai fatto tu e per tutto quello che è fatto con l’IA. Valgono anche per gli account del team.

## 1. Le storie sono libere, le persone sono reali

**In breve**

- Le storie possono esplorare violenza, crudeltà, lutto, abusi e crimini.
- Una storia non può sessualizzare i minori, insegnare a fare del male davvero o prendere di mira persone reali.

**Testo completo**

I personaggi possono odiare, e chi narra può fare cose terribili. Una poesia può parlare di disperazione senza offrire conforto. Tutto questo è benvenuto qui, se lo classifichi e lo etichetti con onestà.

Sono benvenute anche idee politiche di ogni tipo. Puoi discuterle, criticarle o mostrarle in una storia, anche attraverso personaggi che ci credono. La stessa regola vale per ogni parte. Non puoi usare una storia, una poesia o un post per diffondere odio o spingere le persone verso l’odio.

Dei contenuti cupi ci chiediamo una cosa sola. Servono a raccontare una storia o a fare del male? Un contenuto non è ammesso, qualunque sia la sua classificazione, quando:

- sessualizza chi ha meno di 18 anni, in qualsiasi modo (sezione 3);
- dà istruzioni reali e utilizzabili per fare gravi danni. Per esempio costruire armi o esplosivi, metodi di suicidio o autolesionismo, o come nascondere abusi;
- elogia gruppi terroristici o di estremismo violento o attentati reali, o recluta per loro;
- promuove l’estremismo fine a sé stesso, da qualsiasi parte venga;
- incoraggia odio, discriminazione o violenza contro le persone per quello che sono, compresi i crimini d’odio;
- attacca, minaccia o sessualizza una persona reale, o ne condivide le informazioni private;
- esiste solo per scioccare o degradare, senza una storia intorno.

## 2. Tratta le persone con gentilezza

**In breve**

- Parla del testo, non di chi l’ha scritto.
- Niente molestie, minacce o odio.

**Testo completo**

Un parere onesto aiuta chi scrive a crescere. Di’ che cosa ha funzionato e che cosa no, e fallo in modo preciso. Non attaccare la persona.

Non sono ammessi:

- bullismo, molestie, insulti o spingere altri a prendersela in massa con qualcuno;
- minacce di qualsiasi tipo, compresi gli “scherzi” che suonano come minacce;
- odio, cioè attaccare o umiliare le persone per colore della pelle o origine etnica, nazionalità, religione, disabilità, sesso, identità di genere, orientamento sessuale, età o caratteristiche simili;
- seguire qualcuno in giro per {{productName}} dopo che ti ha bloccato, o usare un altro account per raggiungerlo;
- nomi utente, pseudonimi o avatar che esprimono odio, sono sessuali o si fanno passare per il nostro team o per {{productName}}.

## 3. Proteggi le persone

**In breve**

- Nessun contenuto sessuale che coinvolga chi ha meno di 18 anni, reale o inventato.
- Nessun adescamento. Gli adulti non mandano mai messaggi a chi ha meno di 16 anni.
- Nessuna informazione privata di altri senza il loro permesso.

**Testo completo**

{{productName}} ha lettori e autori giovani oltre che adulti. Proteggere i giovani viene prima di tutto. Non ammettiamo mai le cose qui sotto, e le segnaliamo alle autorità dove la legge lo prevede:

- Contenuti sessuali che coinvolgono chi ha meno di 18 anni, reale o inventato, a parole o in immagini. Le storie possono raccontare abusi e coercizione e che cosa fanno alle persone. I personaggi di 16 o 17 anni possono vivere una storia d’amore, provare sentimenti e baciarsi. La storia può dire che tra loro è successo qualcosa. Ma nessuna storia può descrivere un atto sessuale che coinvolga chi ha meno di 18 anni, nemmeno in modo attenuato. Nessuna storia può mostrare in modo erotico chi ha meno di 18 anni. Questo vale anche per le storie sugli abusi: di’ che è successo, ma non descrivere l’atto. Classifica una storia Giovani adulti o Adulti se parla di abusi o coercizione, o se dice che è successo qualcosa di sessuale. Aggiungi anche una nota sul contenuto.
- Adescamento: un adulto che cerca di costruire una relazione privata con chi ha meno di 18 anni. Per esempio, l’adulto chiede immagini, dati personali o segretezza, o chiede di spostarsi su un’altra app.
- Condividere o minacciare di condividere immagini intime di qualcuno.
- Minacce reali di fare del male a qualcuno, o progetti di farlo.

Vecchi classici. C’è una sola eccezione, e può usarla solo il nostro team. Alcuni vecchi libri della nostra biblioteca contengono scene che queste regole non ammettono nei testi nuovi. Teniamo questi libri perché fanno parte della storia della letteratura. Sono sempre classificati Adulti, chi ha meno di 18 anni non ha il permesso di aprirli, e alcuni restano chiusi in certi paesi a causa della legge di quei paesi. L’eccezione vale solo per il vecchio libro in sé. Non vale mai per una storia nuova, una fan fiction, un commento o un’immagine.

Immagini. Puoi caricare qualsiasi immagine che non mostri nessuna persona reale e che non contenga mai nudità o contenuti sessuali. Vale anche per le storie Adulti e per i disegni.

Informazioni private. Non condividere l’indirizzo, il numero di telefono, l’email, la scuola, il nome vero o le foto di nessuno senza il suo permesso. Se hai meno di 18 anni, non mettere i tuoi nel profilo e nei post pubblici.

Messaggi. Gli adulti non possono mai mandare messaggi a chi ha meno di 16 anni. Se hai 16 o 17 anni, i messaggi degli adulti sono disattivati a meno che tu non li attivi. Nessuno su {{productName}} può vedere quanti anni hai.

Spazi. Gli spazi creati da chi ha meno di 16 anni sono solo per chi ha meno di 16 anni. Gli spazi creati da chi ha 16 anni o più sono solo per chi ha 16 anni o più. Negli spazi classe si entra su invito, e ci sono insieme il docente e gli studenti.

Autolesionismo e suicidio. Le storie possono parlarne con cura e con la classificazione giusta. Niente può incoraggiarli o mostrare come si fa. Se qualcuno ti dice che è in pericolo, segnalalo e ti aiuteremo. Se è urgente, chiama il numero di emergenza locale (112 in tutta l’UE).

Truffe e merci illegali. Non cercare di ottenere soldi, password o dati personali dalle persone. Non vendere o promuovere niente di illegale, come droghe o armi.

## 4. Opere tue, etichettate con onestà

**In breve**

- Non copiare i testi degli altri.
- Fan fiction, parodia e storie inventate su persone reali hanno regole proprie.
- Classifica in base alla parte più forte. Una classificazione non rende mai ammessi i contenuti vietati.

**Testo completo**

Pubblica opere tue. Non copiare testi o immagini di altri facendoli passare per tuoi. Le citazioni brevi vanno bene, se indichi l’autore e la fonte. Se una storia copia un’opera pubblicata, i lettori possono segnalarla come “Copiato da un’opera pubblicata”. Se lo confermiamo, aggiungiamo una nota o rimuoviamo la storia.

Fan fiction e parodia sono benvenute quando sono scritte da te, non sono in vendita e non copiano lunghi passaggi dell’originale. Segnalale con un’etichetta e non farle passare per ufficiali.

Le storie inventate su personaggi pubblici reali sono ammesse se è indicato chiaramente che sono inventate. Non possono mai essere sessuali, condividere informazioni private o prendere di mira persone private.

IA. Di’ se l’IA ha aiutato: “Senza IA”, “IA per trovare idee o fare la scaletta” o “Scritta in parte con l’IA”.

Classificazioni. Classifica ogni storia in base alla sua parte più forte. Se hai dubbi, scegli la classificazione più alta. Se una classificazione è troppo bassa, possiamo alzarla, e ti diciamo perché. Non abbassiamo mai la tua.

- **Per tutti.** Chi può leggerla: chiunque abbia l’età per iscriversi, e va bene in classe. Può contenere: violenza e pericolo lievi, qualche parolaccia, amore senza dettagli sessuali, temi tristi o paurosi.
- **Giovani adulti.** Chi può leggerla e pubblicarla: chi ha 16 anni o più. Può contenere: linguaggio forte, violenza più intensa, sesso nominato ma non descritto, droghe e alcol. Può contenere anche autolesionismo trattato con cura, con una nota sul contenuto dove serve.
- **Adulti.** Chi può leggerla e pubblicarla: chi ha 18 anni o più. Può contenere: sesso esplicito tra adulti, violenza molto esplicita, il genere Erotica (che imposta sempre Adulti).
- **Mai, con nessuna classificazione:** contenuti sessuali che coinvolgono chi ha meno di 18 anni, istruzioni reali per fare del male, odio o molestie verso persone reali, immagini di nudo o sessuali.

## 5. Gioca pulito

Non fingere popolarità e non barare. Non ammettiamo:

- bot o account aggiuntivi;
- scambi di letture, mi piace o follower;
- comprare o vendere letture, follower o account;
- spam, catene di messaggi o seguire account in massa;
- pubblicare la stessa storia tante volte;
- tag che non c’entrano con la storia;
- storie o post fatti solo per mandare le persone su un altro sito.

## 6. Se vedi qualcosa che non va

**In breve**

- Usa Segnala. Una persona legge ogni segnalazione.
- Blocca chiunque, in qualsiasi momento.

**Testo completo**

Ogni storia, capitolo, commento, profilo, spazio, discussione, post, immagine e messaggio ha un pulsante Segnala. Non hai un account? Usa il modulo di segnalazione pubblico. Accetta ogni tipo di segnalazione, anche sul diritto d’autore e sulla sicurezza di un minore. Confermiamo di aver ricevuto la segnalazione e ti diciamo che cosa abbiamo deciso.

Puoi bloccare chiunque dal suo profilo o da una conversazione. Non potrà mandarti messaggi, menzionarti o seguirti. Non glielo diciamo.

Non diciamo mai alla persona che segnali chi l’ha segnalata. Puoi segnalare un problema di sicurezza di un minore senza dare il tuo nome.

Se pensi che qualcuno abbia violato le regole, segnalalo. Non farne il nome, non metterlo alla gogna e non spingere altri a prendersela con lui. Segnala con onestà. Anche segnalare più volte la stessa persona senza motivo viola le regole, e possiamo sospendere per un po’ la tua possibilità di segnalare.

## 7. Se violi le regole

**In breve**

- Violare le regole può chiudere subito un account, senza un avvertimento.
- Violare la legge o le regole di sicurezza lo fa sempre.
- Per tutto il resto di solito prima avvertiamo. Dopo tre ammonizioni, la violazione successiva chiude l’account.
- Ti diciamo sempre perché, e puoi presentare un reclamo.

**Testo completo**

Chiusura immediata. Queste cose chiudono subito l’account, senza avvertimento:

- contenuti sessuali che coinvolgono un minore, o adescamento;
- contenuti terroristici;
- minacce reali;
- condividere immagini intime;
- una data di nascita falsa;
- nascondere dove ti trovi quando ti iscrivi, per esempio con una VPN;
- aggirare una verifica dell’età, il consenso di un genitore o tutore o un’espulsione;
- usare l’account o l’identità di qualcun altro;
- comprare o vendere account.

Se prima dobbiamo controllare qualcosa, per esempio una traduzione, sospendiamo l’account finché non l’abbiamo controllata.

Possiamo informare la polizia.

Prima gli avvertimenti. Per il resto di queste regole cerchiamo prima di capire che cosa è successo. Guardiamo quanto è grave, se è già successo, il danno che ha causato e se sembra voluto. Se il contenuto va bene, non facciamo niente.

Se viola le regole, possiamo aggiungere un’etichetta o una nota, alzare la classificazione o limitare chi lo vede. Possiamo anche rimuoverlo, o rimuovere la parte esatta che viola le regole. Ogni violazione è anche un’ammonizione, e un’ammonizione resta sull’account per 12 mesi:

1. Prima ammonizione: un avvertimento, e spieghiamo che cosa cambiare.
1. Seconda ammonizione: un avvertimento e un limite per 7 giorni, per esempio niente commenti o messaggi.
1. Terza ammonizione: un avvertimento e una sospensione per 30 giorni. Puoi ancora accedere, leggere, presentare un reclamo e scaricare i tuoi dati, ma non puoi pubblicare, commentare o mandare messaggi.
1. Dopo tre ammonizioni, la violazione successiva chiude l’account. Non puoi aprirne un altro finché dura l’espulsione. La sezione 15 delle Condizioni d’uso dice quanto dura.

Una violazione grave può saltare dei passaggi.

Ti diciamo sempre che cosa abbiamo fatto, perché, e se è stato usato uno strumento automatico. Puoi chiederci di riesaminare la decisione entro sei mesi. Dove possibile, decide un altro moderatore. Le sezioni 8 e 9 delle Condizioni d’uso contengono ogni dettaglio.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.2', 'pt', $legal_text$Regras da comunidade$legal_text$,
  $legal_text$## Em resumo

- Escreva com liberdade e trate as pessoas com cuidado.
- Uma história pode mostrar tudo o que uma boa história precisa. Ela não pode ser usada para fazer mal a pessoas reais.
- Mantenha todos em segurança, sobretudo quem tem menos de 18 anos.
- Poste sua própria obra, classifique-a com honestidade e identifique fanfic, paródia e ajuda de IA.
- Denuncie o que está errado. Uma pessoa lê cada denúncia.

## Por que temos regras

O {{productName}} é um lugar para escrever, e histórias sombrias, estranhas e dolorosas também são bem-vindas. As pessoas só postam e dizem o que pensam quando se sentem seguras. Por isso estas regras dão uma liberdade ampla às suas histórias e pedem que você trate as outras pessoas com cuidado.

Elas valem em todo lugar: histórias, capítulos, comentários, fóruns, espaços, perfis, nomes de usuário, imagens e mensagens privadas. Valem da mesma forma para tudo o que você mesmo fez e para tudo o que foi feito com IA. Também valem para as contas da equipe.

## 1. A ficção é livre, as pessoas são reais

**Em resumo**

- As histórias podem explorar violência, crueldade, luto, abuso e crime.
- Uma história não pode sexualizar crianças ou adolescentes, ensinar a causar danos reais nem atacar pessoas reais.

**Texto completo**

Personagens podem odiar, e narradores podem fazer coisas terríveis. Um poema pode falar de desespero e não oferecer consolo. Tudo isso é bem-vindo aqui quando você classifica e identifica com honestidade.

Ideias políticas de todo tipo também são bem-vindas. Você pode discuti-las, criticá-las ou mostrá-las em uma história, também por meio de personagens que acreditam nelas. A mesma regra vale para todos os lados. Você não pode usar uma história, um poema ou um post para espalhar ódio nem para empurrar pessoas na direção dele.

Fazemos uma pergunta sobre conteúdo sombrio. Ele está ali para contar uma história ou para fazer mal? Um conteúdo não é permitido, seja qual for a classificação, quando:

- sexualiza alguém com menos de 18 anos, de qualquer forma (seção 3);
- dá instruções reais e utilizáveis para causar danos graves. São exemplos fabricar armas ou explosivos, métodos de suicídio ou de automutilação, ou esconder abuso;
- elogia grupos terroristas ou extremistas violentos ou ataques reais, ou recruta para eles;
- promove o extremismo pelo extremismo, de qualquer lado;
- incentiva ódio, discriminação ou violência contra pessoas por serem quem são, crimes de ódio incluídos;
- ataca, ameaça ou sexualiza uma pessoa real, ou compartilha informações privadas dela;
- existe só para chocar ou degradar, sem uma história em volta.

## 2. Seja gentil com as pessoas

**Em resumo**

- Fale do texto, não de quem o escreveu.
- Nada de assédio, ameaças ou ódio.

**Texto completo**

Opiniões honestas ajudam quem escreve a crescer. Diga o que funcionou e o que não funcionou, e seja específico. Não ataque a pessoa.

Não é permitido:

- intimidar, assediar, insultar ou juntar outras pessoas para atacar alguém;
- ameaças de qualquer tipo, também “piadas” que soam como ameaças;
- ódio, que quer dizer atacar ou humilhar pessoas por causa da cor da pele, da origem étnica, da nacionalidade, da religião, de uma deficiência, do sexo, da identidade de gênero, da orientação sexual, da idade ou de qualquer característica parecida;
- seguir alguém pelo {{productName}} depois que a pessoa bloqueou você, ou usar outra conta para chegar a ela;
- nomes de usuário, pseudônimos ou avatares que são de ódio, sexuais ou que fingem ser da nossa equipe ou do {{productName}}.

## 3. Mantenha as pessoas em segurança

**Em resumo**

- Nenhum conteúdo sexual que envolva alguém com menos de 18 anos, real ou fictício.
- Nada de aliciamento. Adultos nunca mandam mensagens a menores de 16 anos.
- Nada de informações privadas de alguém sem a permissão da pessoa.

**Texto completo**

O {{productName}} tem leitores e escritores jovens, além de adultos. Manter os jovens em segurança vem primeiro. Nunca permitimos as coisas abaixo, e as denunciamos às autoridades onde a lei manda:

- Conteúdo sexual que envolva alguém com menos de 18 anos, real ou fictício, em palavras ou imagens. As histórias podem falar de abuso ou coerção e do que eles causam às pessoas. Personagens de 16 ou 17 anos podem ter namoros, sentimentos e beijos. A história pode dizer que algo aconteceu entre eles. Mas nenhuma história pode descrever um ato sexual que envolva alguém com menos de 18 anos, nem de forma leve. Nenhuma história pode mostrar alguém com menos de 18 anos de forma erótica. Isso vale também para histórias sobre abuso: diga que aconteceu, mas não descreva o ato. Classifique uma história como Jovens adultos ou Adultos se ela trata de abuso ou coerção, ou diz que algo sexual aconteceu. Acrescente também uma nota de conteúdo.
- Aliciamento: um adulto que tenta construir uma relação privada com alguém com menos de 18 anos. Por exemplo, o adulto pede imagens, detalhes pessoais ou segredo, ou pede que a pessoa vá para outro aplicativo.
- Compartilhar ou ameaçar compartilhar imagens íntimas de alguém.
- Ameaças reais de machucar alguém, ou planos de fazer isso.

Clássicos antigos. Há uma única exceção, e só a nossa equipe pode usá-la. Alguns livros antigos da nossa biblioteca contêm cenas que estas regras não permitem em textos novos. Mantemos esses livros porque eles fazem parte da história da literatura. Eles são sempre classificados como Adultos, ninguém com menos de 18 anos tem permissão para abri-los, e alguns continuam fechados em certos países por causa da lei de lá. A exceção vale só para o próprio livro antigo. Ela nunca vale para uma história nova, uma fanfic, um comentário ou uma imagem.

Imagens. Você pode enviar qualquer imagem que não mostre nenhuma pessoa real e que nunca mostre nudez nem sexo. Isso vale também para histórias para Adultos e para desenhos.

Informações privadas. Não compartilhe o endereço, o telefone, o e-mail, a escola, o nome real ou as fotos de ninguém sem a permissão da pessoa. Se você tem menos de 18 anos, deixe os seus fora do seu perfil e dos posts públicos.

Mensagens. Adultos nunca podem mandar mensagens a quem tem menos de 16 anos. Se você tem 16 ou 17 anos, as mensagens de adultos ficam desativadas a menos que você as ative. Ninguém no {{productName}} pode ver quantos anos você tem.

Espaços. Os espaços criados por menores de 16 anos são só para menores de 16 anos. Os espaços criados por pessoas com 16 anos ou mais são só para pessoas com 16 anos ou mais. Os espaços de turma são por convite, com o docente e os estudantes juntos.

Automutilação e suicídio. As histórias podem tratar deles com cuidado e com a classificação certa. Nada pode incentivá-los nem mostrar como se faz. Se alguém disser a você que está em perigo, denuncie e vamos ajudar. Se for urgente, ligue para o número de emergência do lugar onde você está (112 em toda a UE).

Golpes e produtos ilegais. Não tente conseguir dinheiro, senhas ou dados pessoais das pessoas. Não venda nem promova nada ilegal, como drogas ou armas.

## 4. Sua própria obra, identificada com honestidade

**Em resumo**

- Não copie os textos de outras pessoas.
- Fanfic, paródia e ficção com pessoas reais têm regras próprias.
- Classifique pela parte mais forte. Uma classificação nunca torna permitido um conteúdo proibido.

**Texto completo**

Poste sua própria obra. Não copie textos nem imagens de outras pessoas para apresentá-los como seus. Citações curtas podem, se você disser o autor e a fonte. Se uma história copia uma obra publicada, os leitores podem denunciá-la como “Copiado de uma obra publicada”. Se confirmarmos, acrescentamos uma nota ou removemos a história.

Fanfic e paródia são bem-vindas quando o texto é seu, não é vendido e não copia trechos longos do original. Identifique-as e não finja que são oficiais.

Ficção com pessoas reais, sobre figuras públicas, é permitida quando está claramente marcada como ficção. Ela nunca pode ser sexual, compartilhar informações privadas nem ter como alvo pessoas que não são públicas.

IA. Diga se a IA ajudou: “Sem IA”, “IA para ideias ou para o esboço” ou “Escrita em parte por IA”.

Classificações. Classifique cada história pela parte mais forte dela. Se tiver dúvida, escolha a classificação mais alta. Se uma classificação for baixa demais, podemos subi-la, e dizemos por quê. Nunca baixamos a sua.

- **Para todos.** Quem pode ler: qualquer pessoa com idade para criar conta, e serve para a aula. Pode ter: violência leve e perigo, alguns palavrões, romance sem detalhes sexuais, temas tristes ou assustadores.
- **Jovens adultos.** Quem pode ler e publicar: quem tem 16 anos ou mais. Pode ter: palavrões fortes, violência mais intensa, sexo mencionado mas não descrito, drogas e álcool. Também pode ter automutilação tratada com cuidado, com uma nota de conteúdo onde for preciso.
- **Adultos.** Quem pode ler e publicar: quem tem 18 anos ou mais. Pode ter: sexo explícito entre adultos, violência gráfica, o gênero Erótico (que sempre define Adultos).
- **Nunca, em nenhuma classificação:** conteúdo sexual que envolva alguém com menos de 18 anos, instruções reais para causar dano, ódio ou assédio a pessoas reais, imagens com nudez ou sexo.

## 5. Jogue limpo

Não finja popularidade nem trapaceie. Não permitimos:

- robôs ou contas extras;
- trocas de leituras, curtidas ou seguidores;
- comprar ou vender leituras, seguidores ou contas;
- spam, correntes ou seguir contas em massa;
- postar a mesma história muitas vezes;
- tags que não combinam com uma história;
- histórias ou posts feitos só para mandar pessoas para outro site.

## 6. Se você vir algo errado

**Em resumo**

- Use Denunciar. Uma pessoa lê cada denúncia.
- Bloqueie qualquer pessoa, a qualquer momento.

**Texto completo**

Cada história, capítulo, comentário, perfil, espaço, tópico, post, imagem e mensagem tem um botão Denunciar. Não tem conta? Use o formulário público de denúncia. Ele recebe todo tipo de denúncia, também sobre direitos autorais e a segurança de uma criança ou adolescente. Confirmamos que recebemos sua denúncia e dizemos o que decidimos.

Você pode bloquear qualquer pessoa no perfil dela ou em uma conversa. Ela não pode mandar mensagens a você, mencionar você nem seguir você. Não contamos a ela.

Nunca dizemos à pessoa que você denuncia quem a denunciou. Você pode denunciar um caso de segurança de uma criança ou adolescente sem dar seu nome.

Se você acha que alguém quebrou as regras, denuncie. Não exponha a pessoa, não a humilhe e não junte outras para atacá-la. Denuncie com honestidade. Denunciar a mesma pessoa várias vezes sem motivo também quebra as regras, e podemos pausar suas denúncias por um tempo.

## 7. Se você quebrar as regras

**Em resumo**

- Quebrar as regras pode encerrar uma conta na hora, sem alerta.
- Quebrar a lei ou as regras de segurança sempre encerra.
- Para todo o resto, em geral alertamos primeiro. Depois de três advertências, a violação seguinte encerra a conta.
- Sempre dizemos por quê, e você pode contestar a decisão.

**Texto completo**

Encerramento na hora. Isto encerra a conta na hora, sem alerta:

- conteúdo sexual que envolva uma criança ou adolescente, ou aliciamento;
- conteúdo terrorista;
- ameaças reais;
- compartilhar imagens íntimas;
- uma data de nascimento falsa;
- esconder onde você está ao criar a conta, por exemplo com uma VPN;
- burlar uma verificação de idade, o consentimento da mãe, do pai ou do responsável legal ou um banimento;
- usar a conta ou a identidade de outra pessoa;
- comprar ou vender contas.

Se antes precisarmos verificar algo, por exemplo uma tradução, suspendemos a conta até terminar de verificar.

Podemos avisar a polícia.

Alertas primeiro. Para o resto destas regras, primeiro tentamos entender o que aconteceu. Olhamos se é grave, se já aconteceu antes, o dano que causou e se parece de propósito. Se o conteúdo estiver bem, não fazemos nada.

Se ele quebra as regras, podemos acrescentar uma etiqueta ou uma nota, subir a classificação ou limitar quem o vê. Também podemos removê-lo, ou remover exatamente a parte que quebra as regras. Cada violação é também uma advertência, e uma advertência fica na conta por 12 meses:

1. Primeira advertência: um alerta, e explicamos o que mudar.
1. Segunda advertência: um alerta e um limite por 7 dias, por exemplo sem comentários nem mensagens.
1. Terceira advertência: um alerta e uma suspensão por 30 dias. Você ainda pode entrar, ler, contestar a decisão e baixar seus dados, mas não pode postar, comentar nem mandar mensagens.
1. Depois de três advertências, a violação seguinte encerra a conta. Você não pode abrir outra enquanto o banimento durar. A seção 15 dos Termos diz por quanto tempo.

Uma violação grave pode pular passos.

Sempre dizemos o que fizemos, por quê e se uma ferramenta automática participou. Você pode pedir que olhemos de novo em até seis meses. Sempre que possível, quem decide é outro moderador. As seções 8 e 9 dos Termos têm todos os detalhes.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'guidelines';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'en', $legal_text$Contact and company details$legal_text$,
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

Within one hour. We remove the content within one hour of receiving a removal order, or we disable access to it in every EU country.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'ro', $legal_text$Contact și datele companiei$legal_text$,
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

În cel mult o oră. Eliminăm conținutul în cel mult o oră de la primirea unui ordin de eliminare sau blocăm accesul la el în toate țările UE.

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
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'sv', $legal_text$Kontakt och juridiska uppgifter$legal_text$,
  $legal_text$## I korthet

- Användare: {{contactEmail}} eller Kontakta oss i Inställningar.
- Myndigheter: en enda kontaktpunkt, via e-post eller anmälningsformuläret.
- Avlägsnandeordrar om terrorisminnehåll: via anmälningsformuläret. Vi agerar inom en timme.
- Dina uppgifter: {{privacyEmail}}.
- Alla kan anmäla olagligt innehåll, med eller utan konto.

## 1. För användare

**I korthet**

- Mejla {{contactEmail}} om du har en fråga, ett problem eller ett klagomål. En människa svarar inom en månad.
- Är du inloggad? Då kan du också använda Kontakta oss i Inställningar, Hjälp eller sidfoten.
- Språk: rumänska och engelska.

**Hela texten**

Alla som använder {{productName}} kan kontakta oss här.

Frågor, problem eller klagomål: mejla {{contactEmail}}. Du behöver inget konto.

Är du inloggad? Använd Kontakta oss i Inställningar, Hjälp eller sidfoten. Vi mejlar dig en bekräftelse på att vi har fått meddelandet och ger det ett referensnummer. Spara numret om du behöver skriva igen om samma sak.

En människa svarar. Vårt team läser och besvarar meddelandena, inte bara ett automatiskt system. Vi svarar inom en månad, oftast mycket snabbare.

Vill du anmäla innehåll? Använd knappen Anmäl eller det öppna anmälningsformuläret, för de går direkt till våra moderatorer.

Språk: rumänska och engelska.

## 2. För myndigheter

**I korthet**

- Kontaktpunkt för nationella myndigheter, Europeiska kommissionen och Europeiska nämnden för digitala tjänster: {{authoritiesEmail}}.
- Språk: rumänska, engelska och svenska.

**Hela texten**

Det här är vår gemensamma kontaktpunkt för myndigheter enligt förordningen om digitala tjänster (förordning (EU) 2022/2065, artikel 11). Den är till för EU-ländernas (medlemsstaternas) myndigheter, Europeiska kommissionen och Europeiska nämnden för digitala tjänster.

E-post: {{authoritiesEmail}}. Ni kan också använda vårt anmälningsformulär och välja ”Avlägsnandeorder från en myndighet” för att skicka en avlägsnandeorder.

Ni kan skicka två slags förelägganden till samma adress:

- förelägganden att agera mot olagligt innehåll (artikel 9);
- förelägganden att lämna information (artikel 10).

Vi bekräftar att vi har tagit emot föreläggandet och berättar vad vi har gjort och när.

Språk: rumänska, engelska och svenska.

Vem som driver {{productName}} och vår postadress står under ”Vem driver {{productName}}” på den här sidan.

## 3. Avlägsnandeordrar om terrorisminnehåll

**I korthet**

- Skicka avlägsnandeordrar via vårt anmälningsformulär. Välj ”Avlägsnandeorder från en myndighet”.
- Vi agerar på en avlägsnandeorder inom en timme från att vi har tagit emot den.
- Språk: rumänska, engelska och svenska.

**Hela texten**

Det här är vår kontaktpunkt för avlägsnandeordrar enligt förordning (EU) 2021/784, artikel 15. Den förordningen handlar om åtgärder mot spridning av terrorisminnehåll online.

Så skickar ni en avlägsnandeorder: använd vårt anmälningsformulär och välj ”Avlägsnandeorder från en myndighet”. Inget konto behövs. Formuläret bekräftar direkt att vi har tagit emot ordern, med tidpunkten. Om formuläret inte fungerar, mejla {{authoritiesEmail}}.

Inom en timme. Vi tar bort innehållet inom en timme från att vi har tagit emot en avlägsnandeorder, eller gör det oåtkomligt i alla EU-länder.

När innehållet är borttaget sparar vi det och tillhörande uppgifter i sex månader, som förordningen kräver. Vi berättar för personen som publicerade det, om ni inte säger att vi inte ska göra det.

Språk: rumänska, engelska och svenska.

## 4. Dina personuppgifter

**I korthet**

- Allt som gäller dina uppgifter: {{privacyEmail}}.

**Hela texten**

Mejla {{privacyEmail}} om allt som gäller dina personuppgifter. Du kan be om att få se, ladda ner, rätta eller radera dem.

Du kan också göra det mesta själv i Inställningar, eller använda Kontakta oss. Vi svarar inom en månad.

Med vår storlek behöver vi inte utse något dataskyddsombud. Frågor om dina uppgifter skickas till {{privacyEmail}}.

Läs mer i vår integritetspolicy.

## 5. Anmäl olagligt innehåll

**I korthet**

- Alla kan anmäla innehåll via det öppna anmälningsformuläret. Du behöver inget konto.

**Hela texten**

Använd det öppna anmälningsformuläret om du tror att innehåll är olagligt eller bryter mot våra regler. Du behöver inget konto. Är du inloggad? Använd knappen Anmäl bredvid innehållet.

När du anmäler olagligt innehåll ber formuläret om:

- den exakta länken;
- varför du tror att det är olagligt;
- ditt namn och din e-postadress;
- en försäkran om att du anmäler i god tro, alltså att du ärligt tror att anmälan stämmer.

Du behöver inte uppge ditt namn när du anmäler sexuella övergrepp mot barn.

Vi bekräftar att vi har fått din anmälan. En människa läser den och vi berättar vad vi har beslutat.

Om någon är i fara just nu, ring först det lokala nödnumret (112 i Rumänien och i hela EU). Anmälningsformuläret visar nödnummer och stödlinjer för ditt land.

I avsnitt 7, 8 och 9 i villkoren förklarar vi hur vi hanterar anmälningar.

## 6. Vem driver {{productName}}

**I korthet**

- {{operatorName}}, grundare, som privatperson.

**Hela texten**

- Drivs av: {{operatorName}}, grundare, som privatperson.
- Adress: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Sverige.
- E-post: {{contactEmail}}, eller Kontakta oss.

Inget företag driver {{productName}} i dag. Om ett företag tar över längre fram berättar vi det för dig innan det sker. Då står företagets namn, organisationsnummer, adress och momsregistreringsnummer här.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'nb', $legal_text$Kontakt og juridiske opplysninger$legal_text$,
  $legal_text$## Kort sagt

- Brukere: {{contactEmail}} eller Kontakt oss i Innstillinger.
- Myndigheter: ett kontaktpunkt på e-post eller gjennom rapportskjemaet.
- Pålegg om å fjerne terrorinnhold: gjennom rapportskjemaet; vi følger dem innen én time.
- Opplysningene dine: {{privacyEmail}}.
- Hvem som helst kan rapportere ulovlig innhold, med eller uten konto.

## 1. For brukere

**Kort sagt**

- Skriv til {{contactEmail}} med et spørsmål, et problem eller en klage. Et menneske svarer innen én måned.
- Er du logget inn? Da kan du også bruke Kontakt oss i Innstillinger, Hjelp eller bunnteksten.
- Språk: rumensk og engelsk.

**Hele teksten**

Alle som bruker {{productName}}, kan kontakte oss her.

Spørsmål, problemer eller klager: Skriv til {{contactEmail}}. Du trenger ikke en konto.

Er du logget inn? Bruk Kontakt oss i Innstillinger, Hjelp eller bunnteksten. Vi sender deg en e-post som bekrefter at vi har fått meldingen, og gir den et referansenummer. Ta vare på nummeret i tilfelle du skriver igjen om det samme.

Et menneske svarer. Teamet vårt leser og svarer på meldinger, ikke bare et automatisk system. Vi svarer innen én måned, som regel mye raskere.

Vil du rapportere innhold? Bruk Rapporter-knappen eller det åpne rapportskjemaet, for de når moderatorene våre med en gang.

Språk: rumensk og engelsk.

## 2. For myndigheter

**Kort sagt**

- Kontaktpunkt for nasjonale myndigheter, EU-kommisjonen og Det europeiske rådet for digitale tjenester: {{authoritiesEmail}}.
- Språk: rumensk, engelsk og svensk.

**Hele teksten**

Dette er det felles kontaktpunktet vårt for myndigheter etter forordningen om digitale tjenester (forordning (EU) 2022/2065, artikkel 11). Det er for myndighetene i EU-landene (medlemsstatene), EU-kommisjonen og Det europeiske rådet for digitale tjenester.

E-post: {{authoritiesEmail}}. Du kan også bruke rapportskjemaet vårt og velge «Pålegg om fjerning fra en myndighet» for å sende et pålegg om å fjerne innhold.

Du kan sende to slags pålegg til den samme adressen:

- pålegg om å gripe inn mot ulovlig innhold (artikkel 9);
- pålegg om å gi opplysninger (artikkel 10).

Vi bekrefter at vi har fått pålegget, og forteller deg hva vi gjorde, og når.

Språk: rumensk, engelsk og svensk.

Hvem som driver {{productName}}, og postadressen vår står under «Hvem som driver {{productName}}» på denne siden.

## 3. Pålegg om å fjerne terrorinnhold

**Kort sagt**

- Send pålegg om å fjerne innhold gjennom rapportskjemaet vårt. Velg «Pålegg om fjerning fra en myndighet».
- Vi følger et pålegg om å fjerne innhold innen én time etter at vi har fått det.
- Språk: rumensk, engelsk og svensk.

**Hele teksten**

Dette er kontaktpunktet vårt for pålegg om å fjerne innhold etter forordning (EU) 2021/784, artikkel 15. Den forordningen handler om å hindre spredning av terrorinnhold på nett.

Slik sender du et pålegg: Bruk rapportskjemaet vårt, og velg «Pålegg om fjerning fra en myndighet». Du trenger ikke en konto. Skjemaet bekrefter med en gang at vi har fått pålegget, med klokkeslettet vi fikk det. Hvis skjemaet er utilgjengelig, kan du skrive til {{authoritiesEmail}}.

Innen én time. Vi fjerner innholdet innen én time etter at vi har fått et pålegg om det, eller vi sperrer tilgangen til det i alle EU-land.

Etter fjerningen beholder vi det fjernede innholdet og data som hører til det, i seks måneder, slik forordningen krever. Vi sier fra til den som la det ut, med mindre dere ber oss om å la være.

Språk: rumensk, engelsk og svensk.

## 4. Personopplysningene dine

**Kort sagt**

- Alt om opplysningene dine: {{privacyEmail}}.

**Hele teksten**

Skriv til {{privacyEmail}} om alt som gjelder personopplysningene dine. Du kan be om å få se, laste ned, rette eller slette dem.

Du kan også gjøre det meste selv i Innstillinger, eller bruke Kontakt oss. Vi svarer innen én måned.

Med størrelsen vår trenger vi ikke å utnevne et personvernombud. Spørsmål om opplysningene dine går til {{privacyEmail}}.

Mer i personvernerklæringen vår.

## 5. Rapporter ulovlig innhold

**Kort sagt**

- Hvem som helst kan rapportere innhold gjennom det åpne rapportskjemaet. Du trenger ikke en konto.

**Hele teksten**

Bruk det åpne rapportskjemaet hvis du mener at innhold er ulovlig eller bryter reglene våre. Du trenger ikke en konto. Er du logget inn? Bruk Rapporter-knappen ved siden av innholdet.

For en rapport om ulovlig innhold ber skjemaet om:

- den nøyaktige lenken;
- hvorfor du mener at det er ulovlig;
- navnet og e-postadressen din;
- en erklæring om at du rapporterer i god tro, det vil si at du ærlig mener at rapporten er sann.

Du trenger ikke å oppgi navnet ditt når du rapporterer om seksuelle overgrep mot barn.

Vi bekrefter at vi har fått rapporten din. Et menneske leser den, og vi forteller deg hva vi har bestemt.

Er noen i fare akkurat nå? Ring først nødnummeret der du er. I Norge er det 113 for ambulanse, 112 for politi og 110 for brann. Rapportskjemaet viser nødnumrene og hjelpetelefonene i landet ditt.

Punkt 7, 8 og 9 i vilkårene forklarer hvordan vi behandler rapporter.

## 6. Hvem som driver {{productName}}

**Kort sagt**

- {{operatorName}}, grunnlegger, som privatperson.

**Hele teksten**

- Drives av: {{operatorName}}, grunnlegger, som privatperson.
- Adresse: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Sverige.
- E-post: {{contactEmail}}, eller Kontakt oss.

Ingen selskaper driver {{productName}} i dag. Hvis et selskap overtar senere, sier vi fra til deg før det skjer. Da vil navnet, organisasjonsnummeret, adressen og mva-nummeret stå her.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'da', $legal_text$Kontakt og juridiske oplysninger$legal_text$,
  $legal_text$## Kort fortalt

- Brugere: {{contactEmail}} eller Kontakt os under Indstillinger.
- Myndigheder: ét kontaktpunkt på e-mail eller via rapportformularen.
- Påbud om at fjerne terrorindhold: via rapportformularen; vi efterkommer dem inden for én time.
- Dine data: {{privacyEmail}}.
- Alle kan rapportere ulovligt indhold, med eller uden en konto.

## 1. For brugere

**Kort fortalt**

- Skriv til {{contactEmail}} med et spørgsmål, et problem eller en klage. Et menneske svarer inden for en måned.
- Er du logget ind? Så kan du også bruge Kontakt os under Indstillinger, i Hjælp eller nederst på siden.
- Sprog: rumænsk og engelsk.

**Hele teksten**

Alle, der bruger {{productName}}, kan kontakte os her.

Spørgsmål, problemer eller klager: Skriv til {{contactEmail}}. Du behøver ikke en konto.

Er du logget ind? Brug Kontakt os under Indstillinger, i Hjælp eller nederst på siden. Vi sender dig en e-mail, der bekræfter, at vi har fået beskeden, og giver den et referencenummer. Gem nummeret, hvis du nu skriver igen om det samme.

Et menneske svarer. Vores team læser og besvarer beskeder, ikke kun et automatisk system. Vi svarer inden for en måned, som regel meget hurtigere.

Vil du rapportere indhold? Brug Rapportér-knappen eller den åbne rapportformular, for de når vores moderatorer med det samme.

Sprog: rumænsk og engelsk.

## 2. For myndigheder

**Kort fortalt**

- Kontaktpunkt for nationale myndigheder, Europa-Kommissionen og Det Europæiske Råd for Digitale Tjenester: {{authoritiesEmail}}.
- Sprog: rumænsk, engelsk og svensk.

**Hele teksten**

Dette er vores centrale kontaktpunkt for myndigheder efter forordningen om digitale tjenester (forordning (EU) 2022/2065, artikel 11). Det er for myndighederne i EU-landene (medlemsstaterne), Europa-Kommissionen og Det Europæiske Råd for Digitale Tjenester.

E-mail: {{authoritiesEmail}}. Du kan også bruge vores rapportformular og vælge »Påbud om fjernelse fra en myndighed« for at sende et påbud om fjernelse.

Du kan sende to slags påbud til den samme adresse:

- påbud om at gribe ind over for ulovligt indhold (artikel 9);
- påbud om at give oplysninger (artikel 10).

Vi bekræfter modtagelsen og fortæller dig, hvad vi gjorde og hvornår.

Sprog: rumænsk, engelsk og svensk.

Hvem der driver {{productName}}, og vores postadresse står under »Hvem der driver {{productName}}« på denne side.

## 3. Påbud om at fjerne terrorindhold

**Kort fortalt**

- Send påbud om fjernelse via vores rapportformular. Vælg »Påbud om fjernelse fra en myndighed«.
- Vi efterkommer et påbud om fjernelse inden for én time, efter at vi har modtaget det.
- Sprog: rumænsk, engelsk og svensk.

**Hele teksten**

Dette er vores kontaktpunkt for påbud om fjernelse efter forordning (EU) 2021/784, artikel 15. Den forordning handler om håndtering af udbredelsen af terrorrelateret indhold online.

Sådan sender du et påbud: Brug vores rapportformular, og vælg »Påbud om fjernelse fra en myndighed«. Det kræver ingen konto. Formularen bekræfter modtagelsen med det samme med det tidspunkt, vi modtog det. Hvis formularen ikke er tilgængelig, så skriv til {{authoritiesEmail}}.

Inden for én time. Vi fjerner indholdet inden for én time, efter at vi har modtaget et påbud om fjernelse, eller vi spærrer adgangen til det i alle EU-lande.

Efter fjernelsen beholder vi det fjernede indhold og tilhørende data i seks måneder, som forordningen kræver. Vi fortæller det til den person, der lagde det op, medmindre I beder os lade være.

Sprog: rumænsk, engelsk og svensk.

## 4. Dine personoplysninger

**Kort fortalt**

- Alt om dine data: {{privacyEmail}}.

**Hele teksten**

Skriv til {{privacyEmail}} om alt, der har med dine personoplysninger at gøre. Du kan bede om at se, downloade, rette eller slette dem.

Du kan også gøre det meste selv under Indstillinger eller bruge Kontakt os. Vi svarer inden for en måned.

Med vores størrelse behøver vi ikke at udpege en databeskyttelsesrådgiver. Spørgsmål om dine data sendes til {{privacyEmail}}.

Læs mere i vores privatlivspolitik.

## 5. Rapportér ulovligt indhold

**Kort fortalt**

- Alle kan rapportere indhold via den åbne rapportformular. Du behøver ikke en konto.

**Hele teksten**

Brug den åbne rapportformular, hvis du mener, at indhold er ulovligt eller bryder vores regler. Du behøver ikke en konto. Er du logget ind? Brug Rapportér-knappen ved siden af indholdet.

Ved en rapport om ulovligt indhold beder formularen om:

- det præcise link;
- hvorfor du mener, at det er ulovligt;
- dit navn og din e-mail;
- en erklæring om, at du rapporterer i god tro, det vil sige, at du ærligt mener, at rapporten er sand.

Du behøver ikke at oplyse dit navn ved rapporter om seksuelt misbrug af børn.

Vi bekræfter, at vi har fået din rapport. Et menneske læser den, og vi fortæller dig, hvad vi har besluttet.

Hvis nogen er i fare lige nu, så ring først til det lokale nødnummer (112 i Rumænien og i hele EU). Rapportformularen viser nødnumre og hjælpelinjer i dit land.

Afsnit 7, 8 og 9 i vilkårene forklarer, hvordan vi behandler rapporter.

## 6. Hvem der driver {{productName}}

**Kort fortalt**

- {{operatorName}}, grundlægger, som privatperson.

**Hele teksten**

- Drives af: {{operatorName}}, grundlægger, som privatperson.
- Adresse: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Sverige.
- E-mail: {{contactEmail}} eller Kontakt os.

Intet selskab driver {{productName}} i dag. Hvis et selskab overtager senere, fortæller vi dig det, før det sker. Så kommer dets navn, registreringsnummer, adresse og momsnummer til at stå her.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'de', $legal_text$Kontakt und Impressum$legal_text$,
  $legal_text$## Kurz gesagt

- Für alle, die {{productName}} nutzen: {{contactEmail}} oder Kontakt in den Einstellungen.
- Behörden: eine Kontaktstelle per E-Mail oder über das Meldeformular.
- Anordnungen zur Entfernung terroristischer Inhalte: über das Meldeformular; wir handeln innerhalb einer Stunde.
- Deine Daten: {{privacyEmail}}.
- Alle können rechtswidrige Inhalte melden, mit oder ohne Konto.

## 1. Für alle, die {{productName}} nutzen

**Kurz gesagt**

- Schreib mit einer Frage, einem Problem oder einer Beschwerde an {{contactEmail}}. Ein Mensch antwortet innerhalb eines Monats.
- Eingeloggt? Du kannst auch Kontakt in den Einstellungen, in der Hilfe oder in der Fußzeile nutzen.
- Sprachen: Rumänisch und Englisch.

**Vollständiger Text**

Alle, die {{productName}} nutzen, können uns hier erreichen.

Fragen, Probleme oder Beschwerden: Schreib an {{contactEmail}}. Du brauchst kein Konto.

Eingeloggt? Nutze Kontakt in den Einstellungen, in der Hilfe oder in der Fußzeile. Wir bestätigen dir per E-Mail, dass die Nachricht angekommen ist, und geben ihr eine Referenznummer. Bewahre die Nummer auf, falls du noch einmal wegen derselben Sache schreibst.

Ein Mensch antwortet. Unser Team liest und beantwortet Nachrichten, nicht nur ein automatisches System. Wir antworten innerhalb eines Monats, meistens viel früher.

Möchtest du Inhalte melden? Nutze den Button „Melden“ oder das öffentliche Meldeformular, denn darüber erreichst du unser Moderationsteam sofort.

Sprachen: Rumänisch und Englisch.

## 2. Für Behörden

**Kurz gesagt**

- Kontaktstelle für nationale Behörden, die Europäische Kommission und das Europäische Gremium für digitale Dienste: {{authoritiesEmail}}.
- Sprachen: Rumänisch, Englisch und Schwedisch.

**Vollständiger Text**

Das ist unsere zentrale Kontaktstelle für Behörden nach dem Gesetz über digitale Dienste (Verordnung (EU) 2022/2065, Artikel 11). Sie ist für die Behörden der EU-Länder (Mitgliedstaaten), die Europäische Kommission und das Europäische Gremium für digitale Dienste.

E-Mail: {{authoritiesEmail}}. Sie können auch unser Meldeformular nutzen und „Entfernungsanordnung einer Behörde“ wählen, um eine Entfernungsanordnung zu senden.

Zwei Arten von Anordnungen können Sie an dieselbe Adresse senden:

- Anordnungen zum Vorgehen gegen rechtswidrige Inhalte (Artikel 9);
- Auskunftsanordnungen (Artikel 10).

Wir bestätigen den Eingang und teilen Ihnen mit, was wir wann getan haben.

Sprachen: Rumänisch, Englisch und Schwedisch.

Wer {{productName}} betreibt und unsere Postanschrift stehen unter „Wer {{productName}} betreibt“ auf dieser Seite.

## 3. Anordnungen zur Entfernung terroristischer Inhalte

**Kurz gesagt**

- Senden Sie Entfernungsanordnungen über unser Meldeformular. Wählen Sie „Entfernungsanordnung einer Behörde“.
- Wir führen eine Entfernungsanordnung innerhalb einer Stunde nach ihrem Eingang aus.
- Sprachen: Rumänisch, Englisch und Schwedisch.

**Vollständiger Text**

Das ist unsere Kontaktstelle für Entfernungsanordnungen nach der Verordnung (EU) 2021/784, Artikel 15. In dieser Verordnung geht es um die Bekämpfung der Verbreitung terroristischer Online-Inhalte.

So senden Sie eine Anordnung: Nutzen Sie unser Meldeformular und wählen Sie „Entfernungsanordnung einer Behörde“. Ein Konto ist nicht nötig. Das Formular bestätigt den Eingang sofort, mit der Uhrzeit. Wenn das Formular nicht erreichbar ist, schreiben Sie an {{authoritiesEmail}}.

Innerhalb einer Stunde. Wir entfernen die Inhalte innerhalb einer Stunde nach Eingang einer Entfernungsanordnung oder sperren den Zugang dazu in jedem EU-Land.

Nach dem Entfernen bewahren wir die entfernten Inhalte und die zugehörigen Daten sechs Monate auf, wie die Verordnung es verlangt. Wir sagen es der Person, die sie gepostet hat, außer Sie weisen uns an, das nicht zu tun.

Sprachen: Rumänisch, Englisch und Schwedisch.

## 4. Deine personenbezogenen Daten

**Kurz gesagt**

- Alles zu deinen Daten: {{privacyEmail}}.

**Vollständiger Text**

Schreib an {{privacyEmail}} zu allem, was deine personenbezogenen Daten betrifft. Du kannst verlangen, sie zu sehen, herunterzuladen, zu berichtigen oder zu löschen.

Das meiste davon kannst du auch selbst in den Einstellungen tun, oder du nutzt Kontakt. Wir antworten innerhalb eines Monats.

Bei unserer Größe müssen wir keine Datenschutzbeauftragte und keinen Datenschutzbeauftragten benennen. Fragen zu deinen Daten gehen an {{privacyEmail}}.

Mehr dazu in unserer Datenschutzerklärung.

## 5. Rechtswidrige Inhalte melden

**Kurz gesagt**

- Alle können Inhalte über das öffentliche Meldeformular melden. Du brauchst kein Konto.

**Vollständiger Text**

Nutze das öffentliche Meldeformular, wenn du glaubst, dass Inhalte rechtswidrig sind oder gegen unsere Regeln verstoßen. Du brauchst kein Konto. Eingeloggt? Nutze den Button „Melden“ neben dem Inhalt.

Bei einer Meldung über rechtswidrige Inhalte fragt das Formular nach:

- dem genauen Link;
- warum du glaubst, dass sie rechtswidrig sind;
- deinem Namen und deiner E-Mail-Adresse;
- einer Erklärung, dass du in gutem Glauben meldest, das heißt, dass du die Meldung ehrlich für wahr hältst.

Bei Meldungen über sexuellen Missbrauch von Kindern musst du deinen Namen nicht angeben.

Wir bestätigen, dass deine Meldung angekommen ist. Ein Mensch liest sie, und wir sagen dir, was wir entschieden haben.

Wenn gerade jemand in Gefahr ist, ruf zuerst den örtlichen Notruf an (112 in Rumänien und in der ganzen EU). Das Meldeformular zeigt die Nummern für Notruf und Hilfetelefone in deinem Land.

Die Abschnitte 7, 8 und 9 der Nutzungsbedingungen erklären, wie wir mit Meldungen umgehen.

## 6. Wer {{productName}} betreibt

**Kurz gesagt**

- {{operatorName}}, Gründer, als Privatperson.

**Vollständiger Text**

- Betrieben von: {{operatorName}}, Gründer, als Privatperson.
- Anschrift: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Schweden.
- E-Mail: {{contactEmail}} oder Kontakt.

Heute betreibt kein Unternehmen {{productName}}. Wenn später eines übernimmt, sagen wir es dir vorher. Dann stehen hier sein Name, seine Registernummer, seine Anschrift und seine Umsatzsteuer-Identifikationsnummer.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'fr', $legal_text$Contact et mentions légales$legal_text$,
  $legal_text$## En bref

- Pour les membres et les visiteurs : {{contactEmail}} ou Nous contacter dans les Paramètres.
- Autorités : un seul point de contact, par e-mail ou par le formulaire de signalement.
- Injonctions de retrait de contenu terroriste : par le formulaire de signalement ; nous agissons dans l’heure.
- Tes données : {{privacyEmail}}.
- Tout le monde peut signaler un contenu illégal, avec ou sans compte.

## 1. Pour les membres et les visiteurs

**En bref**

- Écris à {{contactEmail}} pour une question, un problème ou une réclamation. Une personne répond dans un délai d’un mois.
- Ta session est ouverte ? Tu peux aussi utiliser Nous contacter dans les Paramètres, l’Aide ou le bas de page.
- Langues : roumain et anglais.

**Texte complet**

Toute personne qui utilise {{productName}} peut nous contacter ici.

Questions, problèmes ou réclamations : écris à {{contactEmail}}. Il ne te faut pas de compte.

Ta session est ouverte ? Utilise Nous contacter dans les Paramètres, l’Aide ou le bas de page. Nous te confirmons par e-mail que nous avons reçu le message, avec un numéro de référence. Garde ce numéro au cas où tu nous écrirais à nouveau sur le même sujet.

Une personne répond. C’est notre équipe qui lit les messages et y répond, pas seulement un système automatique. Nous répondons dans un délai d’un mois, et en général bien plus vite.

Tu veux signaler un contenu ? Utilise le bouton Signaler ou le formulaire de signalement public, car ils arrivent tout de suite à notre équipe de modération.

Langues : roumain et anglais.

## 2. Pour les autorités

**En bref**

- Point de contact pour les autorités nationales, la Commission européenne et le comité européen des services numériques : {{authoritiesEmail}}.
- Langues : roumain, anglais et suédois.

**Texte complet**

Voici notre point de contact unique pour les autorités au titre du règlement sur les services numériques (règlement (UE) 2022/2065, article 11). Il s’adresse aux autorités des pays de l’UE (États membres), à la Commission européenne et au comité européen des services numériques.

E-mail : {{authoritiesEmail}}. Vous pouvez aussi utiliser notre formulaire de signalement et choisir « Injonction de retrait d’une autorité » pour envoyer une injonction de retrait.

Vous pouvez envoyer deux types d’injonctions à la même adresse :

- les injonctions d’agir contre des contenus illicites (article 9) ;
- les injonctions de fournir des informations (article 10).

Nous accusons réception et vous disons ce que nous avons fait et quand.

Langues : roumain, anglais et suédois.

La personne qui exploite {{productName}} et notre adresse postale sont indiquées sous « Qui exploite {{productName}} » sur cette page.

## 3. Injonctions de retrait de contenu terroriste

**En bref**

- Envoyez les injonctions de retrait par notre formulaire de signalement. Choisissez « Injonction de retrait d’une autorité ».
- Nous exécutons une injonction de retrait dans l’heure qui suit sa réception.
- Langues : roumain, anglais et suédois.

**Texte complet**

Voici notre point de contact pour les injonctions de retrait au titre du règlement (UE) 2021/784, article 15. Ce règlement porte sur la lutte contre la diffusion des contenus à caractère terroriste en ligne.

Comment envoyer une injonction : utilisez notre formulaire de signalement et choisissez « Injonction de retrait d’une autorité ». Il ne faut pas de compte. Le formulaire accuse réception tout de suite, avec l’heure à laquelle nous l’avons reçue. Si le formulaire n’est pas disponible, écrivez à {{authoritiesEmail}}.

Dans l’heure. Nous retirons le contenu dans l’heure qui suit la réception d’une injonction de retrait, ou nous en bloquons l’accès dans tous les pays de l’UE.

Après le retrait, nous conservons le contenu retiré et les données connexes pendant six mois, comme le règlement l’exige. Nous en informons la personne qui l’a publié, sauf si vous nous demandez de ne pas le faire.

Langues : roumain, anglais et suédois.

## 4. Tes données personnelles

**En bref**

- Tout ce qui concerne tes données : {{privacyEmail}}.

**Texte complet**

Écris à {{privacyEmail}} pour tout ce qui concerne tes données personnelles. Tu peux demander à les voir, à les télécharger, à les corriger ou à les supprimer.

Tu peux aussi faire l’essentiel toi-même dans les Paramètres, ou utiliser Nous contacter. Nous répondons dans un délai d’un mois.

Vu notre taille, nous n’avons pas à désigner de délégué à la protection des données. Les questions sur tes données vont à {{privacyEmail}}.

Tu en trouves plus dans notre Politique de confidentialité.

## 5. Signaler un contenu illégal

**En bref**

- Tout le monde peut signaler un contenu avec le formulaire de signalement public. Il ne te faut pas de compte.

**Texte complet**

Utilise le formulaire de signalement public si tu penses qu’un contenu est illégal ou contraire à nos règles. Il ne te faut pas de compte. Ta session est ouverte ? Utilise le bouton Signaler à côté du contenu.

Pour signaler un contenu illégal, le formulaire demande :

- le lien exact ;
- pourquoi tu penses qu’il est illégal ;
- ton nom et ton e-mail ;
- une déclaration selon laquelle tu signales de bonne foi, c’est-à-dire que tu crois honnêtement que le signalement est vrai.

Tu n’as pas à donner ton nom pour signaler des violences sexuelles sur un enfant.

Nous confirmons que nous avons reçu ton signalement. Une personne le lit et nous te disons ce que nous avons décidé.

Si quelqu’un est en danger en ce moment, appelle d’abord le numéro d’urgence de ton pays (112 en Roumanie et dans toute l’UE). Le formulaire de signalement montre les numéros d’urgence et d’écoute de ton pays.

Les sections 7, 8 et 9 des Conditions d’utilisation expliquent comment nous traitons les signalements.

## 6. Qui exploite {{productName}}

**En bref**

- {{operatorName}}, fondateur, en tant que personne privée.

**Texte complet**

- Exploité par : {{operatorName}}, fondateur, en tant que personne privée.
- Adresse : Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Suède.
- E-mail : {{contactEmail}}, ou Nous contacter.

Aucune société n’exploite {{productName}} aujourd’hui. Si une société le reprend plus tard, nous te le dirons avant. Son nom, son numéro d’immatriculation, son adresse et son numéro de TVA seront alors ici.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'es', $legal_text$Contacto e información legal$legal_text$,
  $legal_text$## En resumen

- Usuarios: {{contactEmail}} o Contáctanos en Configuración.
- Autoridades: un único punto de contacto por correo electrónico o con el formulario de denuncia.
- Órdenes de retirada de contenido terrorista: con el formulario de denuncia; actuamos en el plazo de una hora.
- Tus datos: {{privacyEmail}}.
- Cualquiera puede denunciar contenido ilegal, con o sin cuenta.

## 1. Para los usuarios

**En resumen**

- Escribe a {{contactEmail}} con una pregunta, un problema o una queja. Una persona responde en el plazo de un mes.
- ¿Tienes la sesión iniciada? También puedes usar Contáctanos en Configuración, en Ayuda o en el pie de página.
- Idiomas: rumano e inglés.

**Texto completo**

Todas las personas que usan {{productName}} pueden contactarnos aquí.

Preguntas, problemas o quejas: escribe a {{contactEmail}}. No necesitas una cuenta.

¿Tienes la sesión iniciada? Usa Contáctanos en Configuración, en Ayuda o en el pie de página. Te enviamos un correo para confirmar que recibimos el mensaje, con un número de referencia. Guarda el número por si vuelves a escribir sobre lo mismo.

Responde una persona. Nuestro equipo lee y responde los mensajes, no solo un sistema automático. Respondemos en el plazo de un mes, normalmente mucho antes.

¿Quieres denunciar contenido? Usa el botón Denunciar o el formulario público de denuncia, porque llegan de inmediato a nuestro equipo de moderación.

Idiomas: rumano e inglés.

## 2. Para las autoridades

**En resumen**

- Punto de contacto para las autoridades nacionales, la Comisión Europea y la Junta Europea de Servicios Digitales: {{authoritiesEmail}}.
- Idiomas: rumano, inglés y sueco.

**Texto completo**

Este es nuestro punto único de contacto para las autoridades según el Reglamento de Servicios Digitales (Reglamento (UE) 2022/2065, artículo 11). Es para las autoridades de los países de la UE (Estados miembros), la Comisión Europea y la Junta Europea de Servicios Digitales.

Correo electrónico: {{authoritiesEmail}}. También puede usar nuestro formulario de denuncia y elegir “Orden de retirada de una autoridad” para enviar una orden de retirada.

Puede enviar dos tipos de órdenes a la misma dirección:

- órdenes de actuación contra contenidos ilícitos (artículo 9);
- órdenes de entrega de información (artículo 10).

Confirmamos la recepción y le decimos qué hicimos y cuándo.

Idiomas: rumano, inglés y sueco.

Quién lleva {{productName}} y nuestra dirección postal están en “Quién lleva {{productName}}”, en esta página.

## 3. Órdenes de retirada de contenido terrorista

**En resumen**

- Envíe las órdenes de retirada con nuestro formulario de denuncia. Elija “Orden de retirada de una autoridad”.
- Cumplimos una orden de retirada en el plazo de una hora desde que la recibimos.
- Idiomas: rumano, inglés y sueco.

**Texto completo**

Este es nuestro punto de contacto para las órdenes de retirada según el Reglamento (UE) 2021/784, artículo 15. Ese Reglamento trata de la lucha contra la difusión de contenidos terroristas en línea.

Cómo enviar una orden: use nuestro formulario de denuncia y elija “Orden de retirada de una autoridad”. No hace falta una cuenta. El formulario confirma la recepción de inmediato, con la hora en que la recibimos. Si el formulario no está disponible, escriba a {{authoritiesEmail}}.

En el plazo de una hora. Retiramos el contenido en el plazo de una hora desde que recibimos una orden de retirada, o bloqueamos el acceso a él en todos los países de la UE.

Después de la retirada, conservamos el contenido retirado y los datos relacionados durante seis meses, como exige el Reglamento. Se lo decimos a la persona que lo publicó, a menos que usted nos diga que no lo hagamos.

Idiomas: rumano, inglés y sueco.

## 4. Tus datos personales

**En resumen**

- Todo lo relacionado con tus datos: {{privacyEmail}}.

**Texto completo**

Escribe a {{privacyEmail}} para cualquier cosa que tenga que ver con tus datos personales. Puedes pedir verlos, descargarlos, corregirlos o eliminarlos.

También puedes hacer casi todo esto tú en Configuración, o usar Contáctanos. Respondemos en el plazo de un mes.

Por nuestro tamaño, no estamos obligados a nombrar un delegado de protección de datos. Las preguntas sobre tus datos van a {{privacyEmail}}.

Más información en nuestra Política de privacidad.

## 5. Denunciar contenido ilegal

**En resumen**

- Cualquiera puede denunciar contenido con el formulario público de denuncia. No necesitas una cuenta.

**Texto completo**

Usa el formulario público de denuncia si crees que un contenido es ilegal o incumple nuestras normas. No necesitas una cuenta. ¿Tienes la sesión iniciada? Usa el botón Denunciar junto al contenido.

Para denunciar contenido ilegal, el formulario pide:

- el enlace exacto;
- por qué crees que es ilegal;
- tu nombre y tu correo electrónico;
- una declaración de que denuncias de buena fe, lo que significa que crees sinceramente que la denuncia es cierta.

No tienes que dar tu nombre para denunciar abuso sexual infantil.

Confirmamos que recibimos tu denuncia. Una persona la lee y te decimos qué decidimos.

Si alguien está en peligro ahora mismo, llama primero al número de emergencias de tu país (112 en Rumania y en toda la UE). El formulario de denuncia muestra los números de emergencia y las líneas de ayuda de tu país.

Las secciones 7, 8 y 9 de las Condiciones de uso explican cómo tratamos las denuncias.

## 6. Quién lleva {{productName}}

**En resumen**

- {{operatorName}}, fundador, como particular.

**Texto completo**

- Responsable: {{operatorName}}, fundador, como particular.
- Dirección: Skogängsvägen 9b Lgh 1117 16349 Spånga, Estocolmo, Suecia.
- Correo electrónico: {{contactEmail}}, o Contáctanos.

Hoy ninguna empresa lleva {{productName}}. Si más adelante una se hace cargo, te lo diremos antes de que lo haga. Su nombre, número de registro, dirección y número de IVA estarán entonces aquí.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'it', $legal_text$Contatti e informazioni legali$legal_text$,
  $legal_text$## In breve

- Utenti: {{contactEmail}} o Contattaci nelle Impostazioni.
- Autorità: un unico punto di contatto, per email o tramite il modulo di segnalazione.
- Ordini di rimozione di contenuti terroristici: tramite il modulo di segnalazione; agiamo entro un’ora.
- I tuoi dati: {{privacyEmail}}.
- Chiunque può segnalare contenuti illegali, con o senza un account.

## 1. Per gli utenti

**In breve**

- Scrivi a {{contactEmail}} per una domanda, un problema o un reclamo. Una persona risponde entro un mese.
- Hai effettuato l’accesso? Puoi anche usare Contattaci nelle Impostazioni, nell’Aiuto o a fondo pagina.
- Lingue: rumeno e inglese.

**Testo completo**

Chiunque usi {{productName}} può contattarci qui.

Domande, problemi o reclami: scrivi a {{contactEmail}}. Non serve un account.

Hai effettuato l’accesso? Usa Contattaci nelle Impostazioni, nell’Aiuto o a fondo pagina. Ti mandiamo un’email per confermare che abbiamo ricevuto il messaggio, con un numero di riferimento. Conserva il numero, nel caso tu debba scrivere di nuovo per la stessa cosa.

Risponde una persona. Il nostro team legge i messaggi e risponde, non solo un sistema automatico. Rispondiamo entro un mese, di solito molto prima.

Vuoi segnalare un contenuto? Usa il pulsante Segnala o il modulo di segnalazione pubblico, perché arrivano subito ai nostri moderatori.

Lingue: rumeno e inglese.

## 2. Per le autorità

**In breve**

- Punto di contatto per le autorità nazionali, la Commissione europea e il comitato europeo per i servizi digitali: {{authoritiesEmail}}.
- Lingue: rumeno, inglese e svedese.

**Testo completo**

Questo è il nostro punto di contatto unico per le autorità ai sensi del regolamento sui servizi digitali (regolamento (UE) 2022/2065, articolo 11). È per le autorità dei paesi dell’UE (Stati membri), la Commissione europea e il comitato europeo per i servizi digitali.

Email: {{authoritiesEmail}}. Potete anche usare il nostro modulo di segnalazione e scegliere “Ordine di rimozione di un’autorità” per inviare un ordine di rimozione.

Potete inviare due tipi di ordini allo stesso indirizzo:

- ordini di contrastare contenuti illegali (articolo 9);
- ordini di fornire informazioni (articolo 10).

Confermiamo la ricezione e vi diciamo che cosa abbiamo fatto e quando.

Lingue: rumeno, inglese e svedese.

Chi gestisce {{productName}} e il nostro indirizzo postale sono indicati in questa pagina sotto “Chi gestisce {{productName}}”.

## 3. Ordini di rimozione di contenuti terroristici

**In breve**

- Inviate gli ordini di rimozione tramite il nostro modulo di segnalazione. Scegliete “Ordine di rimozione di un’autorità”.
- Eseguiamo un ordine di rimozione entro un’ora dalla ricezione.
- Lingue: rumeno, inglese e svedese.

**Testo completo**

Questo è il nostro punto di contatto per gli ordini di rimozione ai sensi del regolamento (UE) 2021/784, articolo 15. Quel regolamento riguarda il contrasto della diffusione di contenuti terroristici online.

Come inviare un ordine: usate il nostro modulo di segnalazione e scegliete “Ordine di rimozione di un’autorità”. Non serve un account. Il modulo conferma subito la ricezione, con l’ora in cui abbiamo ricevuto l’ordine. Se il modulo non è disponibile, scrivete a {{authoritiesEmail}}.

Entro un’ora. Rimuoviamo il contenuto entro un’ora dalla ricezione di un ordine di rimozione, o disabilitiamo l’accesso al contenuto in ogni paese dell’UE.

Dopo la rimozione, conserviamo il contenuto rimosso e i dati collegati per sei mesi, come il regolamento richiede. Informiamo chi l’ha pubblicato, a meno che non ci chiediate di non farlo.

Lingue: rumeno, inglese e svedese.

## 4. I tuoi dati personali

**In breve**

- Per tutto quello che riguarda i tuoi dati: {{privacyEmail}}.

**Testo completo**

Scrivi a {{privacyEmail}} per qualsiasi cosa riguardi i tuoi dati personali. Puoi chiedere di vederli, scaricarli, correggerli o eliminarli.

Puoi anche fare da te la maggior parte di queste cose nelle Impostazioni, o usare Contattaci. Rispondiamo entro un mese.

Con le nostre dimensioni non siamo obbligati a nominare un responsabile della protezione dei dati. Le domande sui tuoi dati vanno a {{privacyEmail}}.

Trovi di più nella nostra Informativa sulla privacy.

## 5. Segnalare contenuti illegali

**In breve**

- Chiunque può segnalare contenuti con il modulo di segnalazione pubblico. Non serve un account.

**Testo completo**

Usa il modulo di segnalazione pubblico se pensi che un contenuto sia illegale o violi le nostre regole. Non serve un account. Hai effettuato l’accesso? Usa il pulsante Segnala accanto al contenuto.

Per una segnalazione di contenuti illegali, il modulo chiede:

- il link esatto;
- perché pensi che sia illegale;
- il tuo nome e la tua email;
- una dichiarazione che segnali in buona fede, cioè che credi onestamente che la segnalazione sia vera.

Non serve dare il tuo nome per segnalare abusi sessuali su minori.

Confermiamo di aver ricevuto la segnalazione. Una persona la legge e ti diciamo che cosa abbiamo deciso.

Se qualcuno è in pericolo in questo momento, chiama prima il numero di emergenza locale (112 in Romania e in tutta l’UE). Il modulo di segnalazione mostra i numeri di emergenza e di ascolto del tuo paese.

Le sezioni 7, 8 e 9 delle Condizioni d’uso spiegano come gestiamo le segnalazioni.

## 6. Chi gestisce {{productName}}

**In breve**

- {{operatorName}}, fondatore, come privato.

**Testo completo**

- Gestito da: {{operatorName}}, fondatore, come privato.
- Indirizzo: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Svezia.
- Email: {{contactEmail}}, o Contattaci.

Oggi nessuna società gestisce {{productName}}. Se in seguito una subentra, te lo diremo prima che lo faccia. Il suo nome, il numero di registrazione, l’indirizzo e la partita IVA saranno allora indicati qui.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

insert into public.legal_document_versions (
  document_id, version_label, language, title, body_markdown, is_material, is_lawyer_reviewed,
  published_at
)
select
  legal_documents.id, '1.3', 'pt', $legal_text$Contato e informações legais$legal_text$,
  $legal_text$## Em resumo

- Usuários: {{contactEmail}} ou Fale conosco em Configurações.
- Autoridades: um só ponto de contato, por e-mail ou pelo formulário de denúncia.
- Ordens de remoção de conteúdo terrorista: pelo formulário de denúncia; agimos em até uma hora.
- Seus dados: {{privacyEmail}}.
- Qualquer pessoa pode denunciar conteúdo ilegal, com ou sem conta.

## 1. Para usuários

**Em resumo**

- Escreva para {{contactEmail}} com uma pergunta, um problema ou uma reclamação. Uma pessoa responde em até um mês.
- Já entrou na conta? Você também pode usar Fale conosco em Configurações, na Ajuda ou no rodapé.
- Idiomas: romeno e inglês.

**Texto completo**

Todos os que usam o {{productName}} podem falar com a gente aqui.

Perguntas, problemas ou reclamações: escreva para {{contactEmail}}. Você não precisa de conta.

Já entrou na conta? Use Fale conosco em Configurações, na Ajuda ou no rodapé. Mandamos um e-mail para confirmar que recebemos a mensagem, com um número de referência. Guarde o número, caso escreva de novo sobre a mesma coisa.

Quem responde é uma pessoa. Nossa equipe lê e responde às mensagens, não só um sistema automático. Respondemos em até um mês, em geral bem antes.

Quer denunciar um conteúdo? Use o botão Denunciar ou o formulário público de denúncia, porque eles chegam na hora aos nossos moderadores.

Idiomas: romeno e inglês.

## 2. Para autoridades

**Em resumo**

- Ponto de contato para autoridades nacionais, a Comissão Europeia e o Comitê Europeu dos Serviços Digitais: {{authoritiesEmail}}.
- Idiomas: romeno, inglês e sueco.

**Texto completo**

Este é nosso ponto único de contato para autoridades segundo o Regulamento dos Serviços Digitais (Regulamento (UE) 2022/2065, artigo 11). Ele é para as autoridades dos países da UE (Estados-Membros), a Comissão Europeia e o Comitê Europeu dos Serviços Digitais.

E-mail: {{authoritiesEmail}}. Também é possível usar nosso formulário de denúncia e escolher “Ordem de remoção de uma autoridade” para enviar uma ordem de remoção.

Dois tipos de ordens podem ser enviados ao mesmo endereço:

- ordens de atuação contra conteúdo ilegal (artigo 9);
- ordens de prestação de informações (artigo 10).

Confirmamos o recebimento e dizemos o que fizemos e quando.

Idiomas: romeno, inglês e sueco.

Quem mantém o {{productName}}, e nosso endereço postal, está em “Quem mantém o {{productName}}” nesta página.

## 3. Ordens de remoção de conteúdo terrorista

**Em resumo**

- Envie ordens de remoção pelo nosso formulário de denúncia. Escolha “Ordem de remoção de uma autoridade”.
- Cumprimos uma ordem de remoção em até uma hora depois de recebê-la.
- Idiomas: romeno, inglês e sueco.

**Texto completo**

Este é nosso ponto de contato para ordens de remoção segundo o Regulamento (UE) 2021/784, artigo 15. Esse regulamento trata do combate à difusão de conteúdos terroristas online.

Como enviar uma ordem: use nosso formulário de denúncia e escolha “Ordem de remoção de uma autoridade”. Não é preciso ter conta. O formulário confirma o recebimento na hora, com o horário em que recebemos a ordem. Se o formulário não estiver disponível, escreva para {{authoritiesEmail}}.

Em até uma hora. Removemos o conteúdo em até uma hora depois de receber uma ordem de remoção, ou desativamos o acesso a ele em todos os países da UE.

Depois da remoção, guardamos o conteúdo removido e os dados ligados a ele por seis meses, como o regulamento exige. Avisamos a pessoa que o postou, a menos que a autoridade nos diga para não avisar.

Idiomas: romeno, inglês e sueco.

## 4. Seus dados pessoais

**Em resumo**

- Tudo sobre seus dados: {{privacyEmail}}.

**Texto completo**

Escreva para {{privacyEmail}} sobre tudo o que diz respeito aos seus dados pessoais. Você pode pedir para vê-los, baixá-los, corrigi-los ou excluí-los.

Você também pode fazer a maior parte disso por conta própria em Configurações, ou usar Fale conosco. Respondemos em até um mês.

Com o nosso tamanho, não somos obrigados a nomear um encarregado da proteção de dados. As perguntas sobre seus dados vão para {{privacyEmail}}.

Mais no nosso Aviso de privacidade.

## 5. Denunciar conteúdo ilegal

**Em resumo**

- Qualquer pessoa pode denunciar conteúdo pelo formulário público de denúncia. Você não precisa de conta.

**Texto completo**

Use o formulário público de denúncia se achar que um conteúdo é ilegal ou quebra nossas regras. Você não precisa de conta. Já entrou na conta? Use o botão Denunciar ao lado do conteúdo.

Para uma denúncia de conteúdo ilegal, o formulário pede:

- o link exato;
- por que você acha que é ilegal;
- seu nome e seu e-mail;
- uma declaração de que você denuncia de boa-fé, o que quer dizer que acredita com honestidade que a denúncia é verdadeira.

Você não precisa dar seu nome em denúncias de abuso sexual infantil.

Confirmamos que recebemos sua denúncia. Uma pessoa a lê, e dizemos o que decidimos.

Se alguém está em perigo agora, ligue primeiro para o número de emergência do lugar onde você está (112 na Romênia e em toda a UE). O formulário de denúncia mostra os números de emergência e de apoio do seu país.

As seções 7, 8 e 9 dos Termos explicam como tratamos denúncias.

## 6. Quem mantém o {{productName}}

**Em resumo**

- {{operatorName}}, fundador, como pessoa física.

**Texto completo**

- Mantido por: {{operatorName}}, fundador, como pessoa física.
- Endereço: Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Suécia.
- E-mail: {{contactEmail}}, ou Fale conosco.

Nenhuma empresa mantém o {{productName}} hoje. Se uma o assumir no futuro, avisaremos você antes que isso aconteça. O nome, o número de registro, o endereço e o número de IVA dela estarão então aqui.
$legal_text$,
  false, false, least(now() - interval '1 hour', timestamptz '2027-01-04T00:00:00Z')
from public.legal_documents where legal_documents.slug = 'contact';

-- What changed, one line in the member's own language (S1-E14-22).
update public.legal_document_versions as versions
set change_summary = new_lines.change_summary
from (values
  ('terms', '1.4', 'en',
   $words$We now explain the simple checks that run before something is posted, and that our apps will not show Adult works. Nothing changes on the website.$words$),
  ('terms', '1.4', 'ro',
   $words$Explicăm acum verificările simple care rulează înainte să postezi ceva și faptul că aplicațiile noastre nu vor arăta texte clasificate Adulți. Pe site nu se schimbă nimic.$words$),
  ('terms', '1.4', 'sv',
   $words$Nu förklarar vi de enkla kontroller som görs innan något publiceras, och att våra appar inte kommer att visa verk med åldersgränsen Vuxna. Inget ändras på webbplatsen.$words$),
  ('terms', '1.4', 'nb',
   $words$Nå forklarer vi de enkle kontrollene som blir gjort før noe legges ut, og at appene våre ikke kommer til å vise verk med aldersgrensen Voksne. Ingenting endres på nettstedet.$words$),
  ('terms', '1.4', 'da',
   $words$Vi forklarer nu de enkle kontroller, der bliver lavet, før noget bliver lagt op, og at vores apps ikke kommer til at vise værker med aldersgrænsen Voksne. Intet ændrer sig på webstedet.$words$),
  ('terms', '1.4', 'de',
   $words$Wir erklären jetzt die einfachen Prüfungen, die laufen, bevor etwas gepostet wird, und dass unsere Apps keine Werke mit der Freigabe Erwachsene zeigen werden. Auf der Website ändert sich nichts.$words$),
  ('terms', '1.4', 'fr',
   $words$Nous expliquons maintenant les vérifications simples qui se font avant toute publication, et le fait que nos applis ne montreront pas d’œuvres Adultes. Rien ne change sur le site.$words$),
  ('terms', '1.4', 'es',
   $words$Ahora explicamos las comprobaciones sencillas que se hacen antes de que algo se publique y que nuestras aplicaciones no mostrarán obras para Adultos. En el sitio web no cambia nada.$words$),
  ('terms', '1.4', 'it',
   $words$Ora spieghiamo i semplici controlli che facciamo prima che qualcosa venga pubblicato e che le nostre app non mostreranno opere Adulti. Sul sito non cambia nulla.$words$),
  ('terms', '1.4', 'pt',
   $words$Agora explicamos as verificações simples feitas antes que algo seja postado e que nossos aplicativos não vão mostrar obras para Adultos. Nada muda no site.$words$),
  ('guidelines', '1.2', 'en',
   $words$Section 3 now says that some old classics in our library are an exception. They are rated Adult. Nothing changes for your own writing.$words$),
  ('guidelines', '1.2', 'ro',
   $words$Secțiunea 3 spune acum că unii clasici vechi din biblioteca noastră sunt o excepție. Sunt clasificați Adulți. Pentru textele tale nu se schimbă nimic.$words$),
  ('guidelines', '1.2', 'sv',
   $words$Avsnitt 3 säger nu att några gamla klassiker i vårt bibliotek är ett undantag. De har åldersgränsen Vuxna. Ingenting ändras för det du själv skriver.$words$),
  ('guidelines', '1.2', 'nb',
   $words$Punkt 3 sier nå at noen gamle klassikere i biblioteket vårt er et unntak. De har aldersgrensen Voksne. Ingenting endres for det du skriver selv.$words$),
  ('guidelines', '1.2', 'da',
   $words$Afsnit 3 siger nu, at nogle gamle klassikere i vores bibliotek er en undtagelse. De har aldersgrænsen Voksne. Intet ændrer sig for det, du selv skriver.$words$),
  ('guidelines', '1.2', 'de',
   $words$Abschnitt 3 sagt jetzt, dass einige alte Klassiker in unserer Bibliothek eine Ausnahme sind. Sie haben die Freigabe Erwachsene. Für das, was du selbst schreibst, ändert sich nichts.$words$),
  ('guidelines', '1.2', 'fr',
   $words$La section 3 dit maintenant que certains classiques anciens de notre bibliothèque sont une exception. Ils sont classés Adultes. Rien ne change pour ce que tu écris.$words$),
  ('guidelines', '1.2', 'es',
   $words$La sección 3 dice ahora que algunos clásicos antiguos de nuestra biblioteca son una excepción. Están clasificados como Adultos. Nada cambia para lo que escribes.$words$),
  ('guidelines', '1.2', 'it',
   $words$La sezione 3 ora dice che alcuni vecchi classici della nostra biblioteca sono un’eccezione. Sono classificati Adulti. Per quello che scrivi tu non cambia niente.$words$),
  ('guidelines', '1.2', 'pt',
   $words$A seção 3 agora diz que alguns clássicos antigos da nossa biblioteca são uma exceção. Eles são classificados como Adultos. Nada muda para o que você escreve.$words$),
  ('contact', '1.3', 'en',
   $words$We removed the sentence that said somebody is on call at all times.$words$),
  ('contact', '1.3', 'ro',
   $words$Am scos propoziția în care scria că este cineva de serviciu în permanență.$words$),
  ('contact', '1.3', 'sv',
   $words$Vi har tagit bort meningen om att någon alltid har jour.$words$),
  ('contact', '1.3', 'nb',
   $words$Vi har fjernet setningen om at noen alltid har vakt.$words$),
  ('contact', '1.3', 'da',
   $words$Vi har fjernet sætningen om, at der altid er nogen på vagt.$words$),
  ('contact', '1.3', 'de',
   $words$Wir haben den Satz entfernt, dass jederzeit jemand in Bereitschaft ist.$words$),
  ('contact', '1.3', 'fr',
   $words$Nous avons retiré la phrase selon laquelle une personne est d’astreinte en permanence.$words$),
  ('contact', '1.3', 'es',
   $words$Hemos quitado la frase que decía que siempre hay una persona de guardia.$words$),
  ('contact', '1.3', 'it',
   $words$Abbiamo tolto la frase secondo cui una persona è sempre di turno.$words$),
  ('contact', '1.3', 'pt',
   $words$Retiramos a frase que dizia que alguém está sempre de plantão.$words$)
) as new_lines (slug, version_label, language, change_summary)
join public.legal_documents as documents on documents.slug = new_lines.slug
where versions.document_id = documents.id
  and versions.version_label = new_lines.version_label
  and versions.language = new_lines.language;
